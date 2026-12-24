--!strict
-- Les coffres dans le monde : ils apparaissent dans les zones, le joueur les ramasse
-- (touche E), les porte au-dessus de sa tête, et les ramène à sa base (voir BaseSystem).
-- S'il meurt en route, le coffre est perdu (un autre réapparaît ailleurs).
-- Un coffre porté peut être perdu : ennemi du monde (EnemySystem) ou coups d'un autre joueur
-- (CombatSystem). Un coffre posé sur un établi ne risque rien.
-- En portant un coffre, on marche un peu moins vite (sauf avec le pass "Porteur VIP").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local WorldSystem = require(script.Parent:WaitForChild("WorldSystem"))
local GateSystem = require(script.Parent:WaitForChild("GateSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))
local ChestModels =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("ChestModels"))
local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))

local RESPAWN_DELAY = 8 -- secondes avant qu'un nouveau coffre réapparaisse
local PICKUP_RANGE = 15 -- distance max (vérifiée par le serveur)
local CARRY_MAX_SIZE = 5.5 -- taille max (en studs) d'un coffre porté : un énorme coffre cacherait la vue

local ChestSystem = {}

type Carried = { chest: string, model: Model, size: number? }

local random = Random.new()
local carrying: { [Player]: Carried } = {}
local chestFolder: Folder

-- Fabrique le modèle 3D d'un coffre (son dessin est dans Modules/ChestModels). Utilisé aussi
-- par BaseSystem sur l'établi.
ChestSystem.buildChestModel = ChestModels.build

-- Hauteur du haut d'un coffre au-dessus du centre de son corps (pour placer un panneau).
local function topOffset(model: Model): number
	local value = model:GetAttribute("TopOffset")
	return if typeof(value) == "number" then value else 3
end

-- Le joueur a-t-il le niveau pour ce coffre (coffres Mythiques) ? tell = lui dire sinon.
function ChestSystem.levelOk(player: Player, chestId: string, tell: boolean?): boolean
	local info = GameData.Chests[chestId]
	local needed = info and info.minLevel
	if not needed then
		return true
	end
	local data = DataSystem.get(player)
	if data and data.level >= needed then
		return true
	end
	if tell then
		Remotes.Notify:FireClient(
			player,
			`You need level {needed} to crack this {info.name}! Level up by playing.`
		)
	end
	return false
end

-- Pose un coffre ramassable par terre. onTaken est appelé quand quelqu'un le prend.
-- canTake permet de refuser (ex. monde pas débloqué).
local function makePickup(
	chestId: string,
	cframe: CFrame,
	canTake: (Player) -> boolean,
	onTaken: () -> (),
	size: number?
): Model
	local sizeInfo = GameData.getChestSize(size)
	local displayName = GameData.chestDisplayName(chestId, size)
	local model = ChestSystem.buildChestModel(chestId, nil, sizeInfo.scale)
	model:PivotTo(cframe)
	model:SetAttribute("Chest", chestId)

	local body = model.PrimaryPart :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = displayName
	-- Plus il est gros, plus il est long à soulever.
	prompt.HoldDuration = 0.4 * sizeInfo.weight
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	-- Étincelles et lumière de la couleur du coffre, pour le repérer de loin.
	Build.particles(
		body,
		GameData.Chests[chestId].color,
		{ Rate = 3, Speed = NumberRange.new(0.5, 2) }
	)
	local light = Instance.new("PointLight")
	light.Color = GameData.Chests[chestId].color
	light.Range = 14 * (GameData.Chests[chestId].scale or 1)
	light.Brightness = 2
	light.Parent = body

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(160, 36)
	billboard.StudsOffset = Vector3.new(0, topOffset(model) + 1.5, 0)
	-- 60 studs (contrôle du 20/12 : de loin, les noms s'empilaient en un pâté illisible).
	billboard.MaxDistance = 60
	billboard.Parent = body
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = displayName
	label.Parent = billboard
	-- Gros coffres : le mot « Big » ou « Huge » en couleur, et la récompense.
	if sizeInfo.name ~= "" then
		label.Text = `{displayName}  x{sizeInfo.reward}`
		label.TextColor3 = sizeInfo.color
		billboard.Size = UDim2.fromOffset(220, 36)
	end

	local taken = false
	prompt.Triggered:Connect(function(player: Player)
		if taken then
			return
		end
		if carrying[player] then
			Remotes.Notify:FireClient(
				player,
				"You are already carrying a chest! Bring it back to your base."
			)
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			return
		end
		if (root.Position - body.Position).Magnitude > PICKUP_RANGE or not canTake(player) then
			return
		end
		-- Coffre Blunder : seuls les admins peuvent l'avoir (même tombé par terre).
		local info = GameData.Chests[chestId]
		if info and info.adminOnly and player:GetAttribute("IsAdmin") ~= true then
			Remotes.Notify:FireClient(player, "Only admins can take this chest!")
			return
		end
		if not ChestSystem.levelOk(player, chestId, true) then
			return
		end
		taken = true
		model:Destroy()
		ChestSystem.giveCarried(player, chestId, size)
		onTaken()
	end)

	model.Parent = chestFolder
	return model
end

-- Coffres posés dans chaque monde, pour les étaler (pas de paquet de coffres au même endroit).
local CHEST_SPACING = 45
local placedChests: { [string]: { [Model]: Vector3 } } = {}

-- Une place pour un coffre : pas sur la route, ni dans un arbre, un monument ou l'eau,
-- et à au moins CHEST_SPACING des autres coffres du monde (sinon la place la plus éloignée).
local function pickChestSpot(
	world: GameData.WorldInfo,
	placed: { [Model]: Vector3 },
	radius: number
): Vector3
	local best: Vector3? = nil
	local bestGap = -1
	for _ = 1, 12 do
		local candidate = WorldSystem.randomOffRoad(world, 20, random, math.max(5, radius))
		local gap = math.huge
		for _, other in placed do
			gap = math.min(gap, (other - candidate).Magnitude)
		end
		if gap >= CHEST_SPACING then
			return candidate
		end
		if gap > bestGap then
			best, bestGap = candidate, gap
		end
	end
	return best or WorldSystem.randomOffRoad(world, 20, random, math.max(5, radius))
end

local function spawnChest(world: GameData.WorldInfo, zone: GameData.ZoneInfo)
	local placed = placedChests[world.id]
	if not placed then
		placed = {}
		placedChests[world.id] = placed
	end
	local size = GameData.rollChestSize(random)
	local position = pickChestSpot(
		world,
		placed,
		3 * (GameData.Chests[zone.chest].scale or 1) * GameData.getChestSize(size).scale
	)
	local model: Model? = nil
	model = makePickup(
		zone.chest,
		CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0),
		function(player)
			return GateSystem.canEnter(player, world)
		end,
		function()
			if model then
				(placed :: any)[model] = nil -- ce coffre n'est plus là
			end
			task.delay(RESPAWN_DELAY, spawnChest, world, zone)
		end,
		size
	)
	if model then
		placed[model] = position
	end
end

------------------------------------------------------------------------
-- Coffre Mythique : un seul à la fois, sur un monde au hasard
------------------------------------------------------------------------
-- Demande de Nephos du 15/12 : « beaucoup plus rare plus il y a de joueurs ». Toutes les
-- 30 s, une chance qu'il apparaisse : en moyenne toutes les 10 min seul, toutes les 28 min
-- à 2, 1 h 30 à 5 et plus de 5 h à 10 (10 min x joueurs^1,5).
-- Le monde est tiré au hasard parmi ceux qu'au moins un joueur du serveur a ouverts (un
-- coffre dans un monde où personne ne peut aller ne servirait à rien). Il disparaît au bout
-- de 5 minutes si personne ne le prend.
local MYTHIC_CHECK = 30
local MYTHIC_MEAN_SOLO = 10 * 60
local MYTHIC_LIFETIME = 5 * 60
local mythicModel: Model? = nil

local function reachableWorlds(): { number }
	local open: { [number]: boolean } = {}
	for _, player in Players:GetPlayers() do
		for k = 1, #GameData.Worlds do
			local world = GameData.Worlds[k]
			if world.index >= 1 and not world.vip and GateSystem.canEnter(player, world) then
				open[world.index] = true
			end
		end
	end
	local list = {}
	for index in open do
		table.insert(list, index)
	end
	return list
end

-- Fait apparaître le coffre Mythique (k = monde voulu, sinon au hasard). Renvoie le monde.
function ChestSystem.spawnMythic(k: number?): GameData.WorldInfo?
	if mythicModel and mythicModel.Parent then
		mythicModel:Destroy()
	end
	local index = k
	if not index then
		local choices = reachableWorlds()
		if #choices == 0 then
			return nil
		end
		index = choices[random:NextInteger(1, #choices)]
	end
	local world: GameData.WorldInfo? = nil
	for _, candidate in GameData.Worlds do
		if candidate.index == index then
			world = candidate
		end
	end
	if not world or not index then
		return nil
	end
	local chest = GameData.getMythicChest(index)
	local placed = placedChests[world.id] or {}
	local position = pickChestSpot(world, placed, 7)
	local target = world
	local model = makePickup(
		chest.id,
		CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0),
		function(player)
			return GateSystem.canEnter(player, target)
		end,
		function()
			mythicModel = nil
			for _, player in Players:GetPlayers() do
				Remotes.Notify:FireClient(player, "Someone grabbed the Mythic Chest!")
			end
		end
	)
	-- Colonne de lumière pour le repérer de très loin, et nom visible à travers les murs.
	local beam = Instance.new("Part")
	beam.Name = "Colonne"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = chest.color
	beam.Transparency = 0.55
	beam.Size = Vector3.new(2, 180, 2)
	beam.CFrame = CFrame.new(position + Vector3.new(0, 90, 0))
	beam.Parent = model
	local billboard = model:FindFirstChildWhichIsA("BillboardGui", true)
	if billboard then
		billboard.AlwaysOnTop = true
		billboard.MaxDistance = 400 -- le coffre Mythique se voit de loin
		local text = billboard:FindFirstChildOfClass("TextLabel")
		if text then
			text.Text = `Mythic Chest x{GameData.MYTHIC_INCOME} (level {chest.minLevel}+)`
			text.TextColor3 = Color3.fromRGB(220, 190, 255)
		end
	end
	mythicModel = model
	Remotes.Announce:FireAllClients(
		`A MYTHIC CHEST appeared in World {index} ({world.name})! The best chest: x{GameData.MYTHIC_INCOME} coins. Level {chest.minLevel}+ to crack it.`,
		chest.color
	)
	task.delay(MYTHIC_LIFETIME, function()
		if mythicModel == model and model.Parent then
			model:Destroy()
			mythicModel = nil
			Remotes.Announce:FireAllClients("The Mythic Chest vanished...", chest.color)
		end
	end)
	return world
end

local function mythicLoop()
	while true do
		task.wait(MYTHIC_CHECK)
		local players = #Players:GetPlayers()
		local current = mythicModel
		local present = current ~= nil and current.Parent ~= nil
		if players > 0 and not present then
			local chance = MYTHIC_CHECK / (MYTHIC_MEAN_SOLO * players ^ 1.5)
			if random:NextNumber() < chance then
				ChestSystem.spawnMythic()
			end
		end
	end
end

local function clearCarried(player: Player)
	local carried = carrying[player]
	if carried then
		carried.model:Destroy()
		carrying[player] = nil
	end
	player:SetAttribute("Carrying", nil)
	player:SetAttribute("CarrySpeed", nil)
	DataSystem.applyWalkSpeed(player)
end

-- Place un coffre au-dessus de la tête du joueur (size = GameData.ChestSizes).
function ChestSystem.giveCarried(player: Player, chestId: string, size: number?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	local sizeInfo = GameData.getChestSize(size)
	local model = ChestSystem.buildChestModel(
		chestId,
		CARRY_MAX_SIZE, -- même un Huge reste à 5,5 studs : sinon il cache la vue devant
		sizeInfo.scale
	)
	model.Name = "CoffrePorté"
	model:PivotTo(root.CFrame * CFrame.new(0, 3.7, 0)) -- le bas du coffre juste au-dessus de la tête
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = descendant
			weld.Parent = descendant
		end
	end
	model.Parent = character
	carrying[player] = { chest = chestId, model = model, size = size }
	-- Poids : ralenti selon le monde du coffre et sa taille (sauf pass Porteur VIP).
	local data = DataSystem.get(player)
	local strength = if data then DataSystem.getUpgradeLevel(data, "strength") else 0
	local factor = GameData.getCarrySpeedFactor(chestId, size, strength)
	player:SetAttribute("CarrySpeed", factor)
	player:SetAttribute("Carrying", GameData.chestDisplayName(chestId, size))
	DataSystem.applyWalkSpeed(player)
	if factor < 0.7 and not PassSystem.owns(player, "carrier") then
		Remotes.Notify:FireClient(
			player,
			"This chest is heavy! Strong Arms upgrades help you run faster."
		)
	end
	Remotes.Notify:FireClient(
		player,
		"Chest picked up! Bring it back to your base to crack its code."
	)
end

-- Renvoie le coffre porté (et l'enlève de la tête du joueur), ou nil.
-- Renvoie aussi sa taille (GameData.ChestSizes).
function ChestSystem.takeCarried(player: Player): (string?, number?)
	local carried = carrying[player]
	if not carried then
		return nil, nil
	end
	clearCarried(player)
	return carried.chest, carried.size
end

-- Le coffre porté, sans l'enlever : (id, taille), ou nil.
function ChestSystem.getCarried(player: Player): (string?, number?)
	local carried = carrying[player]
	if not carried then
		return nil, nil
	end
	return carried.chest, carried.size
end

function ChestSystem.isCarrying(player: Player): boolean
	return carrying[player] ~= nil
end

-- Le joueur lâche son coffre (frappé 3 fois en PvP) : il tombe par terre et n'importe qui
-- peut le ramasser (30 s).
function ChestSystem.dropCarried(player: Player)
	local carried = carrying[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not carried or not root then
		return
	end
	clearCarried(player)
	Remotes.Notify:FireClient(player, "You dropped your chest! Grab it again quick!")
	local behind = root.Position + root.CFrame.LookVector * -4
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { chestFolder, character :: Instance }
	local hit = Workspace:Raycast(behind + Vector3.new(0, 3, 0), Vector3.new(0, -20, 0), params)
	local position = if hit then hit.Position else behind - Vector3.new(0, 3, 0)
	local pickup = makePickup(carried.chest, CFrame.new(position), function()
		return true
	end, function() end, carried.size)
	task.delay(30, function()
		if pickup.Parent then
			pickup:Destroy()
		end
	end)
end

-- Le coffre porté est pris par l'ennemi du joueur (EnemySystem, 20/12) : il disparaît.
-- Renvoie true si un coffre a été pris.
function ChestSystem.loseCarried(player: Player): boolean
	if not carrying[player] then
		return false
	end
	clearCarried(player)
	return true
end

-- Un personnage qui meurt perd le coffre qu'il portait.
local function watchCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			if carrying[player] then
				clearCarried(player)
				Remotes.Notify:FireClient(player, "Oh no, you lost your chest!")
			end
		end)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		watchCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		clearCarried(player)
	end)
	-- Le personnage est parfois déjà là quand le serveur démarre.
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end

function ChestSystem.start()
	chestFolder = Instance.new("Folder")
	chestFolder.Name = "Coffres"
	chestFolder.Parent = Workspace

	for _, world in GameData.Worlds do
		for _, zone in world.zones do
			for _ = 1, zone.chestCount do
				spawnChest(world, zone)
			end
		end
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(clearCarried)

	task.spawn(mythicLoop)
end

return ChestSystem
