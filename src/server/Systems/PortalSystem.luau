--!strict
-- Les portails entre les mondes.
--   - Sur la place du monde principal : un portail par autre monde.
--   - Dans chaque autre monde : un portail de retour.
--   - Au bout des passages dans les falaises au bord des mondes (voir GameData.getGates).
-- Un monde se débloque une fois pour toutes avec des pièces (touche E devant le portail).
-- Le Jardin céleste demande le Game Pass "Monde VIP" (voir shared/Monetization.luau).
-- Ensuite, il suffit de marcher dans le portail.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))
local Monetization = require(Shared:WaitForChild("Monetization"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local VIP_PASS = Monetization.getPass("vipWorld")
local VIP_PASS_ID = if VIP_PASS then VIP_PASS.id else 0
local TOUCH_COOLDOWN = 2

local PortalSystem = {}

local lastTouch: { [Player]: number } = {}

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Inlet
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

------------------------------------------------------------------------
-- Accès aux mondes
------------------------------------------------------------------------

local function ownsVip(player: Player): boolean
	return PassSystem.owns(player, "vipWorld")
end

function PortalSystem.canEnter(player: Player, world: GameData.WorldInfo): boolean
	if world.vip then
		return ownsVip(player)
	end
	if world.unlockPrice <= 0 then
		return true
	end
	local data = DataSystem.get(player)
	return data ~= nil and data.worlds[world.id] == true
end

local function teleport(player: Player, destination: CFrame)
	local character = player.Character
	if not character then
		return
	end
	-- Demande au jeu de charger le décor d'arrivée avant de déplacer le joueur.
	pcall(function()
		player:RequestStreamAroundAsync(destination.Position, 5)
	end)
	character:PivotTo(destination)
end

------------------------------------------------------------------------
-- Construction d'un portail
------------------------------------------------------------------------

-- target : monde où mène le portail. destination : où le joueur arrive.
local function buildPortal(
	parent: Instance,
	position: Vector3,
	lookAt: Vector3,
	target: GameData.WorldInfo,
	destination: CFrame,
	isReturn: boolean
)
	local base = CFrame.lookAt(position, Vector3.new(lookAt.X, position.Y, lookAt.Z))
	local color = target.portalColor
	local model = Instance.new("Model")
	model.Name = `Portail_{target.id}`
	model:SetAttribute("World", target.id)
	model:SetAttribute("IsReturn", isReturn)

	-- Deux piliers ronds et une arche.
	for _, x in { -6, 6 } do
		part({
			Name = "Pilier",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(14, 2.4, 2.4),
			CFrame = base * CFrame.new(x, 7, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.new(1, 1, 1),
		}, model)
		part({
			Name = "Boule",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 3.4,
			CFrame = base * CFrame.new(x, 14.5, 0),
			Color = color,
			Material = Enum.Material.Neon,
		}, model)
	end
	part({
		Name = "Arche",
		Size = Vector3.new(12, 1.6, 2.4),
		CFrame = base * CFrame.new(0, 14.2, 0),
		Color = Color3.new(1, 1, 1),
	}, model)

	-- Le disque lumineux qu'on traverse.
	local disc = part({
		Name = "Disque",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 11, 11),
		CFrame = base * CFrame.new(0, 7, 0) * CFrame.Angles(0, math.rad(90), 0),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.35,
		CanCollide = false,
	}, model)

	-- Tourbillon de particules dans le portail.
	Build.particles(disc, color, {
		Rate = 20,
		Speed = NumberRange.new(0.5, 1.5),
		Lifetime = NumberRange.new(1.5, 2.5),
		RotSpeed = NumberRange.new(90, 180),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.8),
			NumberSequenceKeypoint.new(1, 0),
		}),
	})
	-- Les boules en haut des piliers tournent doucement.
	for _, child in model:GetChildren() do
		if child.Name == "Boule" then
			Build.float(child, 0.5)
		end
	end

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 18
	light.Brightness = 2
	light.Parent = disc

	-- Texte au-dessus : nom du monde et état (le client le met à jour pour chaque joueur).
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Panneau"
	billboard.Size = UDim2.fromOffset(240, 70)
	billboard.StudsOffset = Vector3.new(0, 10, 0)
	billboard.MaxDistance = 75
	billboard.Parent = disc
	local title = Instance.new("TextLabel")
	title.Name = "Titre"
	title.Size = UDim2.fromScale(1, 0.55)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.2
	title.Text = if isReturn then "Retour" else target.name
	title.Parent = billboard
	local status = Instance.new("TextLabel")
	status.Name = "Etat"
	status.Position = UDim2.fromScale(0, 0.55)
	status.Size = UDim2.fromScale(1, 0.45)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.FredokaOne
	status.TextScaled = true
	status.TextColor3 = color
	status.TextStrokeTransparency = 0.2
	status.Text = if isReturn
		then ""
		elseif target.vip then "⭐ VIP"
		elseif target.unlockPrice > 0 then `🔒 {Format.number(target.unlockPrice)} pièces`
		else ""
	status.Parent = billboard

	-- Touche E : débloquer (pièces) ou acheter le pass VIP.
	if not isReturn and (target.vip or target.unlockPrice > 0) then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Debloquer"
		prompt.ActionText = if target.vip
			then "Obtenir le pass VIP"
			else `Débloquer ({Format.number(target.unlockPrice)})`
		prompt.ObjectText = target.name
		prompt.HoldDuration = if target.vip then 0 else 0.6
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = disc
		prompt.Triggered:Connect(function(player)
			if PortalSystem.canEnter(player, target) then
				Remotes.Notify:FireClient(player, "Tu as déjà accès : traverse le portail !")
				return
			end
			if target.vip then
				if VIP_PASS_ID == 0 then
					Remotes.Notify:FireClient(player, "Le pass VIP n'est pas encore en vente.")
				else
					MarketplaceService:PromptGamePassPurchase(player, VIP_PASS_ID)
				end
				return
			end
			local data = DataSystem.get(player)
			if not data then
				return
			end
			if data.coins < target.unlockPrice then
				Remotes.Notify:FireClient(
					player,
					`Il te faut {Format.number(target.unlockPrice)} pièces.`
				)
				return
			end
			data.coins -= target.unlockPrice
			data.worlds[target.id] = true
			DataSystem.replicate(player)
			Remotes.Notify:FireClient(player, `{target.name} débloqué ! Traverse le portail.`)
		end)
	end

	-- Traverser le portail.
	disc.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		local now = os.clock()
		if lastTouch[player] and now - lastTouch[player] < TOUCH_COOLDOWN then
			return
		end
		lastTouch[player] = now
		if isReturn or PortalSystem.canEnter(player, target) then
			teleport(player, destination)
		elseif target.vip then
			Remotes.Notify:FireClient(player, "Ce monde est réservé aux joueurs VIP ⭐")
		else
			Remotes.Notify:FireClient(
				player,
				`Monde verrouillé : appuie sur E pour le débloquer ({Format.number(
					target.unlockPrice
				)} pièces).`
			)
		end
	end)

	model.PrimaryPart = disc
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = parent
end

function PortalSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "Portails"

	local main = GameData.Worlds[1]
	local others = {}
	for _, world in GameData.Worlds do
		if world ~= main then
			table.insert(others, world)
		end
	end

	for index, world in others do
		-- Portail aller, sur la place du monde principal.
		local angle = math.rad(22.5 + (index - 1) * 360 / #others)
		local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local position = main.origin + direction * 42 + Vector3.new(0, 1, 0)
		-- On arrive à côté de la fontaine centrale.
		local arrival = CFrame.new(world.origin + Vector3.new(14, 4, 0))
		buildPortal(folder, position, main.origin, world, arrival, false)

		-- Portail retour, dans le monde visité : on revient devant le portail aller.
		local returnPosition = world.origin + Vector3.new(0, 1, 22)
		local back = CFrame.lookAt(
			position - direction * 10 + Vector3.new(0, 3, 0),
			main.origin + Vector3.new(0, 3, 0)
		)
		buildPortal(folder, returnPosition, world.origin, main, back, true)
	end
	-- Portails au bout des passages dans les falaises : on marche jusqu'au bord du monde
	-- et on arrive au passage d'en face, dans l'autre monde.
	for _, world in GameData.Worlds do
		for _, gate in GameData.getGates(world) do
			local target = gate.target
			local position = world.origin
				+ gate.direction * (world.half + 45)
				+ Vector3.new(0, 1, 0)
			local arrival: CFrame? = nil
			for _, back in GameData.getGates(target) do
				if back.target == world then
					local spot = target.origin
						+ back.direction * (target.half - 25)
						+ Vector3.new(0, 4, 0)
					arrival = CFrame.lookAt(spot, target.origin + Vector3.new(0, 4, 0))
				end
			end
			if arrival then
				buildPortal(folder, position, world.origin, target, arrival, target == main)
			end
		end
	end
	folder.Parent = Workspace

	PassSystem.onGranted(function(player, key)
		if key == "vipWorld" then
			Remotes.Notify:FireClient(player, "Merci ! Le Jardin céleste VIP est ouvert ⭐")
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastTouch[player] = nil
	end)
end

return PortalSystem
