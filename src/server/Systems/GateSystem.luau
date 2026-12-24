--!strict
-- Les barrières entre les mondes de la route (et devant la zone VIP).
-- Chaque monde (sauf le premier) est fermé par une barrière lumineuse : on la débloque
-- une fois pour toutes avec des pièces (touche E devant). Il faut avoir ouvert la barrière
-- d'avant pour pouvoir ouvrir la suivante.
-- La zone VIP demande le Game Pass "Monde VIP" (voir shared/Monetization.luau).
--
-- Une barrière ouverte devient traversable chez le joueur (c'est le client qui l'ouvre,
-- voir UIController). Le serveur vérifie quand même : un joueur dans un monde qu'il n'a pas
-- débloqué est renvoyé devant la barrière.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local QuestEvents =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("QuestEvents"))
local Format = require(Shared:WaitForChild("Format"))
local Monetization = require(Shared:WaitForChild("Monetization"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))
local ArchModels = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("ArchModels"))
local GateModels = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("GateModels"))
local Shade = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Shade"))

local VIP_PASS = Monetization.getPass("vipWorld")
local VIP_PASS_ID = if VIP_PASS then VIP_PASS.id else 0
local CHECK_INTERVAL = 1 -- secondes entre deux vérifications des positions

local GateSystem = {}

------------------------------------------------------------------------
-- Accès aux mondes
------------------------------------------------------------------------

function GateSystem.canEnter(player: Player, world: GameData.WorldInfo): boolean
	if world.vip then
		return PassSystem.owns(player, "vipWorld")
	end
	if world.unlockPrice <= 0 then
		return true
	end
	local data = DataSystem.get(player)
	return data ~= nil and data.worlds[world.id] == true
end

-- Devant la barrière d'un monde, côté du monde précédent (là où on renvoie les tricheurs).
local function gateFront(world: GameData.WorldInfo): CFrame
	local previous = GameData.getPrevious(world)
	local toPrevious = if previous then (previous.origin - world.origin).Unit else -Vector3.zAxis
	local position = world.origin + toPrevious * (world.half + 12) + Vector3.new(0, 4, 0)
	return CFrame.lookAt(position, world.origin + Vector3.new(0, 4, 0))
end

------------------------------------------------------------------------
-- Construction d'une barrière
------------------------------------------------------------------------

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function tryUnlock(player: Player, world: GameData.WorldInfo)
	if GateSystem.canEnter(player, world) then
		Remotes.Notify:FireClient(player, "Already open: go ahead!")
		return
	end
	if world.vip then
		if VIP_PASS_ID == 0 then
			Remotes.Notify:FireClient(player, "The VIP pass is not on sale yet.")
		else
			MarketplaceService:PromptGamePassPurchase(player, VIP_PASS_ID)
		end
		return
	end
	local previous = GameData.getPrevious(world)
	if previous and not GateSystem.canEnter(player, previous) then
		Remotes.Notify:FireClient(player, `Unlock {previous.name} first!`)
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	if data.coins < world.unlockPrice then
		Remotes.Notify:FireClient(player, `You need {Format.number(world.unlockPrice)} coins.`)
		Remotes.Offer:FireClient(player, "coins", world.unlockPrice - data.coins)
		return
	end
	data.coins -= world.unlockPrice
	data.worlds[world.id] = true
	QuestEvents.fire(player, "world")
	DataSystem.replicate(player)
	Remotes.Notify:FireClient(player, `{world.name} is open! Go find its chests.`)
end

local function buildGate(world: GameData.WorldInfo, parent: Instance)
	local previous = GameData.getPrevious(world)
	if not previous then
		return
	end
	local toPrevious = (previous.origin - world.origin).Unit
	local width = math.min(world.halfWidth, previous.halfWidth) * 2
	local center = world.origin + toPrevious * world.half
	local base = CFrame.lookAt(center, center - toPrevious) -- regarde vers l'intérieur du monde
	local color = world.portalColor

	local model = Instance.new("Model")
	model.Name = `Barriere_{world.id}`
	model:SetAttribute("World", world.id)

	-- Le mur lumineux (bloquant tant que le monde n'est pas ouvert pour ce joueur).
	local wall = part({
		Name = "Mur",
		Size = Vector3.new(width, 40, 2),
		CFrame = base * CFrame.new(0, 20, 0),
		Color = color,
		Material = Enum.Material.ForceField,
		Transparency = 0.1,
		CastShadow = false,
	}, model)

	-- Arche d'entrée au-dessus de la route : une par monde, qui regarde le monde d'avant.
	ArchModels.build(
		world.id,
		base * CFrame.Angles(0, math.pi, 0),
		14,
		color,
		model,
		if world.vip then "VIP" else `WORLD {world.index}`
	)

	-- Cadenas, chaînes et bornes : cachés chez le joueur quand il a ouvert ce monde.
	GateModels.lock(base, 14, width, color, model)

	-- Panneau : nom du monde et prix (le client affiche "Ouvert" si c'est débloqué).
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Panneau"
	billboard.Size = UDim2.fromOffset(260, 80)
	-- Au-dessus du panneau de l'arche (derrière lui, « Open » dépassait à moitié).
	-- (Contrôle du 20/12 : la boule d'un lampadaire cachait le « p » de « Open » : plus haut.)
	billboard.StudsOffset = Vector3.new(0, 23, 0)
	billboard.MaxDistance = 140
	billboard.Adornee = wall
	billboard.Parent = wall
	local title = Instance.new("TextLabel")
	title.Name = "Titre"
	title.Size = UDim2.fromScale(1, 0.55)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.2
	title.Text = if world.index > 0 then `World {world.index}: {world.name}` else world.name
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
	status.Text = if world.vip then "VIP" else `{Format.number(world.unlockPrice)} coins`
	status.Parent = billboard

	-- Touche E : débloquer (pièces) ou acheter le pass VIP. Une invite de chaque côté du mur
	-- n'est pas utile : on ne peut pas être de l'autre côté sans l'avoir ouvert.
	local anchor = part({
		Name = "Invite",
		Size = Vector3.new(2, 2, 2),
		CFrame = base * CFrame.new(0, 3, -3),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	}, model)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Debloquer"
	prompt.ActionText = if world.vip
		then "Get the VIP pass"
		else `Unlock ({Format.number(world.unlockPrice)})`
	prompt.ObjectText = world.name
	prompt.HoldDuration = if world.vip then 0 else 0.6
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(player)
		tryUnlock(player, world)
	end)

	local arch = model:FindFirstChild("Arche")
	if arch then
		Shade.trim(arch)
	end
	model.PrimaryPart = wall
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = parent
end

------------------------------------------------------------------------
-- Vérification des positions (anti-triche)
------------------------------------------------------------------------

local function checkPlayers()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and root and DataSystem.get(player) then
			local world = GameData.getZoneAt(root.Position)
			if world and not GateSystem.canEnter(player, world) then
				-- On recule jusqu'au premier monde ouvert.
				local target: GameData.WorldInfo = world
				while not GateSystem.canEnter(player, target) do
					local previous = GameData.getPrevious(target)
					if not previous then
						break
					end
					if GateSystem.canEnter(player, previous) then
						break
					end
					target = previous
				end
				character:PivotTo(gateFront(target))
				Remotes.Notify:FireClient(player, `{target.name} is locked: unlock the barrier!`)
			end
		end
	end
end

function GateSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "Barrieres"
	for _, world in GameData.Worlds do
		if world.vip or world.unlockPrice > 0 then
			buildGate(world, folder)
		end
	end
	folder.Parent = Workspace

	PassSystem.onGranted(function(player, key)
		if key == "vipWorld" then
			Remotes.Notify:FireClient(player, "Thank you! The VIP Sky Garden is open")
		end
	end)

	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			checkPlayers()
		end
	end)
end

return GateSystem
