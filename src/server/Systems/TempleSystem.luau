--!strict
-- Temple de Midas (demandes de Nephos du 19/12), dans le monde 20 (Galaxy), à gauche de la
-- route : une pyramide noire et or (ce n'est pas la salle de Levy, dans la pyramide du désert).
--
-- 1. Devant l'entrée, un autel : on y porte un coffre du monde 20 (normal ou Mythique) et on
--    le sacrifie. Ça ouvre la porte pour toujours (le coffre sert seulement à l'activer).
-- 2. Dedans, on voit la rareté Midas Cursed (un pet exposé, fait par le client) et l'autel du
--    rituel : on sacrifie 1 à 20 pets Soulbound (1 = 1 chance sur 1000, 20 = 100 %).
--    Réussi : le meilleur des pets sacrifiés revient en Midas Cursed. Raté : ils sont perdus.
-- Le serveur vérifie tout (distance, coffre porté, pets Soulbound).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local ChestSystem = require(Systems:WaitForChild("ChestSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local RITUAL_RANGE = 16 -- distance max à l'autel du rituel (vérifiée par le serveur)
local COOLDOWN = 1

local TempleSystem = {}

local lastAction: { [Player]: number } = {}
local ritualAltar: BasePart? = nil

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local BLACK = rgb(30, 25, 38)
local STONE = rgb(48, 40, 58)
local GOLD = rgb(255, 195, 50)
local GLOW = rgb(255, 180, 40)

-- Montre au client si la porte est ouverte (TempleController la rend traversable).
local function publish(player: Player, data: any)
	player:SetAttribute("TempleOpen", data.templeOpen == true)
end

local function allowed(player: Player): boolean
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < COOLDOWN then
		return false
	end
	lastAction[player] = now
	return true
end

-- Construction (en Parts, aucune image) : une pyramide à étages noire et or (demande de
-- Nephos du 19/12, 19 h 22 : « il doit être dans une pyramide »), avec une salle au milieu.
local function build(): BasePart
	local center = GameData.getTemplePosition()
	-- L'entrée regarde la route (x = 0 du monde) : -Z local = vers +X du monde.
	local cf = CFrame.lookAt(center, center + Vector3.xAxis)
	local folder = Instance.new("Model")
	folder.Name = "TempleMidas"

	local function block(x: number, y: number, z: number, size: Vector3, color: Color3): Part
		return Build.part({
			Size = size,
			CFrame = cf * CFrame.new(x, y + size.Y / 2, z),
			Color = color,
		}, folder)
	end
	local function gold(p: Part): Part
		p.Material = Enum.Material.Metal
		p.Reflectance = 0.35
		return p
	end
	local function neon(p: Part): Part
		p.Material = Enum.Material.Neon
		p.CastShadow = false
		return p
	end

	-- Socle.
	block(0, 0, 0, Vector3.new(62, 1, 62), BLACK)
	local floorY = 1
	gold(block(0, floorY - 0.05, 0, Vector3.new(26, 0.1, 26), GOLD)).Name = "Sol"

	-- 10 étages de 3 studs, de plus en plus petits. Les 4 premiers sont creux (la salle fait
	-- 26 x 26 et 12 de haut) ; les 3 premiers ont une porte de 8 de large devant.
	local LAYER = 3
	local ROOM = 13 -- demi-largeur de la salle
	local DOOR = 4 -- demi-largeur de la porte
	for i = 0, 9 do
		local h = 28 - 2.5 * i
		local y = floorY + LAYER * i
		local color = if i % 2 == 0 then BLACK else STONE
		if i <= 3 then
			local depth = h - ROOM
			local mid = (ROOM + h) / 2
			block(0, y, mid, Vector3.new(2 * h, LAYER, depth), color)
			for _, side in { -1, 1 } do
				block(side * mid, y, 0, Vector3.new(depth, LAYER, 2 * ROOM), color)
			end
			if i <= 2 then
				for _, side in { -1, 1 } do
					block(
						side * (h + DOOR) / 2,
						y,
						-mid,
						Vector3.new(h - DOOR, LAYER, depth),
						color
					)
				end
			else
				block(0, y, -mid, Vector3.new(2 * h, LAYER, depth), color)
			end
		else
			block(0, y, 0, Vector3.new(2 * h, LAYER, 2 * h), color)
		end
		-- Liseré doré sur le bord de chaque étage.
		for _, side in { -1, 1 } do
			gold(block(0, y + LAYER - 0.3, side * (h - 0.3), Vector3.new(2 * h, 0.35, 0.7), GOLD))
			gold(block(side * (h - 0.3), y + LAYER - 0.3, 0, Vector3.new(0.7, 0.35, 2 * h), GOLD))
		end
	end
	-- Pointe dorée et gemme qui brille.
	local top = floorY + LAYER * 10
	gold(block(0, top, 0, Vector3.new(6, 2, 6), GOLD))
	gold(block(0, top + 2, 0, Vector3.new(3, 2, 3), GOLD))
	local gem = neon(block(0, top + 4.5, 0, Vector3.new(2.6, 2.6, 2.6), GLOW))
	gem.CFrame = gem.CFrame * CFrame.Angles(math.rad(45), 0, math.rad(45))
	Build.light(gem, GLOW, 40, 2)

	-- Enseigne au-dessus de la porte (sur la face du 4e étage).
	local sign = block(0, floorY + 9.3, -20.8, Vector3.new(14, 2.4, 0.4), BLACK)
	Build.label(sign, "MIDAS TEMPLE", { Enum.NormalId.Front }, GOLD, rgb(60, 30, 0))
	-- Deux colonnes dorées de chaque côté de l'entrée.
	for _, side in { -1, 1 } do
		local base = (cf * CFrame.new(side * 6.5, floorY, -29.5)).Position
		Build.gloss(Build.cylinder(base + Vector3.new(0, 5, 0), 10, 2, BLACK, folder))
		gold(Build.cylinder(base + Vector3.new(0, 10.4, 0), 0.8, 2.8, GOLD, folder))
		local flame = neon(Build.cylinder(base + Vector3.new(0, 11.3, 0), 1, 1.6, GLOW, folder))
		Build.light(flame, GLOW, 18, 1.4)
	end

	-- La porte : un voile doré. Le client la rend traversable quand le joueur l'a ouverte
	-- (attribut TempleOpen) ; pour les autres, elle reste un mur.
	local door = neon(block(0, floorY, -ROOM - 0.4, Vector3.new(8, 9, 0.6), GLOW))
	door.Name = "PorteTemple"
	door.Transparency = 0.45
	CollectionService:AddTag(door, "TempleDoor")

	-- Torches dorées sur les murs intérieurs.
	for _, z in { -7, 0, 7 } do
		for _, side in { -1, 1 } do
			local torch = gold(block(side * 12.4, floorY + 5, z, Vector3.new(1, 2, 1), GOLD))
			local flame = neon(block(side * 12.4, floorY + 7, z, Vector3.new(0.8, 1, 0.8), GLOW))
			Build.light(flame, GLOW, 16, 1.2)
			Build.particles(flame, GLOW, {
				Rate = 6,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(1, 2),
				Lifetime = NumberRange.new(0.4, 0.8),
			})
			torch.Name = "Torche"
		end
	end

	-- Présentoir du pet Midas Cursed, au fond (le client pose le pet sur « MidasShowcase »).
	block(0, floorY, 8, Vector3.new(7, 0.6, 7), BLACK)
	gold(Build.cylinder((cf * CFrame.new(0, floorY + 1.3, 8)).Position, 1.4, 4.5, GOLD, folder))
	neon(Build.cylinder((cf * CFrame.new(0, floorY + 2.05, 8)).Position, 0.1, 4.6, GLOW, folder))
	local showcase = Build.part({
		Name = "PresentoirMidas",
		Size = Vector3.one,
		CFrame = cf * CFrame.new(0, floorY + 2.1, 8) * CFrame.Angles(0, math.pi, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	}, folder)
	CollectionService:AddTag(showcase, "MidasShowcase")
	Build.particles(showcase, GOLD, { Rate = 8, Speed = NumberRange.new(0.5, 1.5) })
	local showcaseBoard = Instance.new("BillboardGui")
	showcaseBoard.Size = UDim2.fromOffset(260, 60)
	showcaseBoard.StudsOffset = Vector3.new(0, 8.5, 0)
	showcaseBoard.AlwaysOnTop = true -- les cornes du pet le cachaient (test du 19/12)
	showcaseBoard.MaxDistance = 60
	showcaseBoard.LightInfluence = 0
	showcaseBoard.Parent = showcase
	local showcaseText = Instance.new("TextLabel")
	showcaseText.Size = UDim2.fromScale(1, 1)
	showcaseText.BackgroundTransparency = 1
	showcaseText.Font = Enum.Font.FredokaOne
	showcaseText.TextScaled = true
	showcaseText.TextColor3 = GOLD
	showcaseText.Text = "MIDAS CURSED\nAbove Soulbound"
	showcaseText.Parent = showcaseBoard
	local showcaseStroke = Instance.new("UIStroke")
	showcaseStroke.Color = rgb(60, 30, 0)
	showcaseStroke.Thickness = 3
	showcaseStroke.Parent = showcaseText

	-- Autel du rituel, au milieu : ouvre la fenêtre « temple » (TempleRitual côté serveur).
	local altar = block(0, floorY, -2, Vector3.new(7, 3, 4), BLACK)
	altar.Name = "AutelRituel"
	gold(block(0, floorY + 3, -2, Vector3.new(7.4, 0.4, 4.4), GOLD))
	local bowl = neon(block(0, floorY + 3.4, -2, Vector3.new(2, 0.6, 2), GLOW))
	Build.particles(bowl, GLOW, {
		Rate = 14,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(2, 4),
		Lifetime = NumberRange.new(0.6, 1),
		SpreadAngle = Vector2.new(20, 20),
	})
	local ritualPrompt = Instance.new("ProximityPrompt")
	ritualPrompt.ActionText = "Ritual"
	ritualPrompt.ObjectText = "Midas Altar"
	ritualPrompt.MaxActivationDistance = 10
	ritualPrompt.RequiresLineOfSight = false
	ritualPrompt:SetAttribute("OpenPanel", "temple")
	ritualPrompt.Parent = altar

	-- Autel des coffres, devant les marches : on y sacrifie les coffres Galaxy portés.
	local offering = block(0, 0, -37, Vector3.new(6, 3, 6), BLACK)
	offering.Name = "AutelCoffres"
	gold(block(0, 3, -37, Vector3.new(6.4, 0.4, 6.4), GOLD))
	local fire = neon(block(0, 3.4, -37, Vector3.new(3, 0.6, 3), GLOW))
	Build.light(fire, GLOW, 18, 1.5)
	Build.particles(fire, GLOW, {
		Rate = 18,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(3, 5),
		Lifetime = NumberRange.new(0.6, 1),
		SpreadAngle = Vector2.new(15, 15),
	})
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(300, 80)
	board.StudsOffset = Vector3.new(0, 7, 0)
	board.MaxDistance = 90
	board.LightInfluence = 0
	board.Parent = offering
	local boardText = Instance.new("TextLabel")
	boardText.Size = UDim2.fromScale(1, 1)
	boardText.BackgroundTransparency = 1
	boardText.Font = Enum.Font.FredokaOne
	boardText.TextScaled = true
	boardText.TextColor3 = Color3.new(1, 1, 1)
	boardText.Text = "CHEST ALTAR\nSacrifice a Galaxy chest to open the pyramid"
	boardText.Parent = board
	local boardStroke = Instance.new("UIStroke")
	boardStroke.Color = rgb(60, 30, 0)
	boardStroke.Thickness = 3
	boardStroke.Parent = boardText
	local chestPrompt = Instance.new("ProximityPrompt")
	chestPrompt.Name = "SacrificeCoffre"
	chestPrompt.ActionText = "Sacrifice chest"
	chestPrompt.ObjectText = "Chest Altar"
	chestPrompt.HoldDuration = 0.5
	chestPrompt.MaxActivationDistance = 12
	chestPrompt.RequiresLineOfSight = false
	chestPrompt.Parent = offering
	CollectionService:AddTag(chestPrompt, "TempleChestPrompt")
	chestPrompt.Triggered:Connect(function(player)
		TempleSystem.sacrificeChest(player)
	end)

	folder.Parent = Workspace
	return altar
end

-- Sacrifier le coffre porté sur l'autel devant la porte : il ouvre la pyramide pour toujours.
function TempleSystem.sacrificeChest(player: Player)
	local data = DataSystem.get(player)
	if not data or not allowed(player) then
		return
	end
	if data.templeOpen then
		Remotes.Notify:FireClient(player, "The Midas Temple is already open for you. Go inside!")
		return
	end
	local chestId, _, stolen = ChestSystem.getCarried(player)
	if not chestId then
		Remotes.Notify:FireClient(player, "Carry a Galaxy chest here to open the temple!")
		return
	end
	if stolen then
		Remotes.Notify:FireClient(player, "You can't sacrifice a stolen chest!")
		return
	end
	if not GameData.isTempleChest(chestId) then
		Remotes.Notify:FireClient(player, "Only chests from the Galaxy world (world 20) work here!")
		return
	end
	ChestSystem.takeCarried(player)
	data.templeOpen = true
	publish(player, data)
	Remotes.Notify:FireClient(
		player,
		"The Midas Temple is open for you! Sacrifice Soulbound pets inside."
	)
	DataSystem.replicate(player)
end

-- Le rituel : la liste des uid des pets Soulbound à sacrifier (1 à 20, tous différents).
-- Réussi : le meilleur d'entre eux revient en Midas Cursed. Raté : ils sont tous perdus.
local function onRitual(player: Player, uids: any)
	if typeof(uids) ~= "table" then
		return
	end
	local data = DataSystem.get(player)
	if not data or not allowed(player) then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local altar = ritualAltar
	if not root or not altar or (root.Position - altar.Position).Magnitude > RITUAL_RANGE then
		Remotes.Notify:FireClient(player, "Go to the altar inside the Midas Temple!")
		return
	end
	if not data.templeOpen then
		return
	end
	-- Vérifie la liste : des nombres, sans doublon, 20 au plus, tous des pets Soulbound.
	local chosen: { any } = {}
	local seen: { [number]: boolean } = {}
	for key, uid in uids do
		if typeof(key) ~= "number" or typeof(uid) ~= "number" or seen[uid] then
			return
		end
		seen[uid] = true
		if #chosen >= GameData.TEMPLE_MAX_SACRIFICE then
			return
		end
		local found: any = nil
		for _, owned in data.pets do
			if owned.uid == uid then
				found = owned
				break
			end
		end
		if not found or (found.tier or 0) ~= GameData.FUSE_MAX_TIER then
			Remotes.Notify:FireClient(player, "Only Soulbound pets can be sacrificed to Midas.")
			return
		end
		table.insert(chosen, found)
	end
	if #chosen == 0 then
		return
	end
	-- Le meilleur pet choisi (le plus de chance) : c'est lui qui devient Midas Cursed.
	local best = chosen[1]
	local wasEquipped = false
	for _, owned in chosen do
		wasEquipped = wasEquipped or owned.equipped
		if GameData.getPetLuck(owned.id, owned.tier) > GameData.getPetLuck(best.id, best.tier) then
			best = owned
		end
	end
	for _, owned in chosen do
		for index, other in data.pets do
			if other.uid == owned.uid then
				table.remove(data.pets, index)
				break
			end
		end
	end
	local count = #chosen
	local chance = GameData.getMidasChance(count)
	local info = GameData.Pets[best.id]
	if math.random() < chance then
		table.insert(data.pets, {
			uid = data.nextUid,
			id = best.id,
			equipped = wasEquipped,
			tier = GameData.MIDAS_TIER,
		})
		data.nextUid += 1
		local tierInfo = GameData.PetTiers[GameData.MIDAS_TIER]
		Remotes.RewardGiven:FireClient(player, { pet = best.id, source = tierInfo.name })
		Remotes.Announce:FireAllClients(
			`{player.DisplayName} got a Midas Cursed {info.name}!`,
			tierInfo.color
		)
	else
		Remotes.Notify:FireClient(
			player,
			`Midas refused... {count} Soulbound pet{if count > 1 then "s" else ""} lost.`
		)
	end
	DataSystem.replicate(player)
end

-- Commande admin (!temple) : ouvrir la pyramide sans coffre, pour tester.
function TempleSystem.open(player: Player)
	local data = DataSystem.get(player)
	if not data then
		return
	end
	data.templeOpen = true
	publish(player, data)
	DataSystem.replicate(player)
end

function TempleSystem.start()
	ritualAltar = build()
	Remotes.TempleRitual.OnServerEvent:Connect(onRitual)
	local function onPlayer(player: Player)
		task.spawn(function()
			for _ = 1, 60 do
				local data = DataSystem.get(player)
				if data then
					publish(player, data)
					return
				end
				if not player.Parent then
					return
				end
				task.wait(1)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return TempleSystem
