--!strict
-- Les bases des joueurs. Chaque joueur reçoit une base en arrivant (8 places autour du centre).
-- Sur la base, l'établi sert à craquer le code des coffres :
--   1. le joueur arrive avec un coffre sur la tête et appuie sur E -> le craquage commence ;
--   2. il attend (le temps dépend du coffre et de l'amélioration "Craquage rapide") ;
--   3. il appuie sur E pour récupérer : beaucoup de pièces OU un pet rare.
-- Le craquage continue même si le joueur se déconnecte (c'est sauvegardé).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local Format = require(Shared:WaitForChild("Format"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local ChestSystem = require(Systems:WaitForChild("ChestSystem"))
local PassSystem = require(Systems:WaitForChild("PassSystem"))
local PortalSystem = require(Systems:WaitForChild("PortalSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local BASE_COUNT = 8
local BASE_RADIUS = 120 -- distance des bases au centre
local BASE_SIZE = 40

local BaseSystem = {}

type Base = {
	model: Model,
	center: CFrame, -- centre du sol, tourné vers la place centrale
	owner: Player?,
	sign: TextLabel,
	status: TextLabel,
	prompt: ProximityPrompt,
	display: Model?, -- coffre posé sur l'établi
	displayedChest: string?,
}

local bases: { Base } = {}

-- Couleurs des auvents et des fleurs, une par base.
local BASE_COLORS = {
	Color3.fromRGB(255, 100, 110),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(255, 180, 60),
	Color3.fromRGB(150, 110, 240),
	Color3.fromRGB(80, 200, 140),
	Color3.fromRGB(255, 130, 200),
	Color3.fromRGB(60, 200, 220),
	Color3.fromRGB(240, 220, 70),
}
local random = Random.new()

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

local function makeBillboard(
	parent: Instance,
	size: UDim2,
	offset: Vector3,
	maxDistance: number
): TextLabel
	local billboard = Instance.new("BillboardGui")
	billboard.Size = size
	billboard.StudsOffset = offset
	billboard.MaxDistance = maxDistance
	billboard.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = ""
	label.Parent = billboard
	return label
end

local function buildBase(index: number, folder: Folder): Base
	local angle = (index - 1) / BASE_COUNT * math.pi * 2
	local position = Vector3.new(math.sin(angle) * BASE_RADIUS, 0, math.cos(angle) * BASE_RADIUS)
	-- La base "regarde" vers le centre.
	local center = CFrame.lookAt(position, Vector3.zero)

	local model = Instance.new("Model")
	model.Name = `Base{index}`

	-- Chaque base a sa couleur (auvent, fleurs).
	local accent = BASE_COLORS[(index - 1) % #BASE_COLORS + 1]

	-- Sol : une pelouse avec un bord en planches.
	local floor = part({
		Name = "Sol",
		Size = Vector3.new(BASE_SIZE, 1, BASE_SIZE),
		CFrame = center * CFrame.new(0, 0.4, 0),
		Color = Color3.fromRGB(205, 160, 110),
	})
	floor.Parent = model
	part({
		Name = "Pelouse",
		Size = Vector3.new(BASE_SIZE - 4, 1, BASE_SIZE - 4),
		CFrame = center * CFrame.new(0, 0.55, 0),
		Color = Color3.fromRGB(140, 220, 100),
	}).Parent =
		model
	-- Allée en pierres jusqu'à l'établi.
	for i = 0, 4 do
		part({
			Name = "Dalle",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 3.2, 3.2),
			CFrame = center
				* CFrame.new(if i % 2 == 0 then 0.6 else -0.6, 1.1, -16 + i * 5)
				* CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(225, 220, 210),
		}).Parent =
			model
	end

	-- Clôture en bois sur 3 côtés (le côté vers le centre reste ouvert).
	local fenceColor = Color3.fromRGB(255, 250, 240)
	local half = BASE_SIZE / 2
	local sides: { { from: Vector3, to: Vector3 } } = {
		{ from = Vector3.new(-half, 0, half), to = Vector3.new(half, 0, half) },
		{ from = Vector3.new(half, 0, -half), to = Vector3.new(half, 0, half) },
		{ from = Vector3.new(-half, 0, -half), to = Vector3.new(-half, 0, half) },
	}
	for _, side in sides do
		local length = (side.to - side.from).Magnitude
		local direction = (side.to - side.from).Unit
		for i = 0, math.floor(length / 4) do
			local p = side.from + direction * i * 4
			part({
				Name = "Piquet",
				Size = Vector3.new(0.8, 3.6, 0.8),
				CFrame = center * CFrame.new(p + Vector3.new(0, 2.6, 0)),
				Color = fenceColor,
			}).Parent =
				model
		end
		for _, y in { 2, 3.4 } do
			local mid = (side.from + side.to) / 2
			part({
				Name = "Traverse",
				Size = Vector3.new(0.4, 0.5, length),
				CFrame = center
					* CFrame.lookAt(mid + Vector3.new(0, y, 0), side.to + Vector3.new(0, y, 0)),
				Color = fenceColor,
			}).Parent =
				model
		end
	end

	-- Bacs à fleurs devant.
	for _, x in { -14, 14 } do
		part({
			Name = "Bac",
			Size = Vector3.new(8, 1.6, 3),
			CFrame = center * CFrame.new(x, 1.6, -17),
			Color = Color3.fromRGB(170, 115, 70),
		}).Parent =
			model
		for i = 0, 3 do
			local flowerBall = part({
				Name = "Fleur",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 1.6,
				CFrame = center * CFrame.new(x - 3 + i * 2, 2.9, -17),
				Color = if i % 2 == 0 then accent else Color3.fromRGB(255, 240, 120),
				CanCollide = false,
			})
			flowerBall.Parent = model
		end
	end

	-- Auvent rayé au-dessus de l'établi (comme un petit étal de marché).
	for _, x in { -6, 6 } do
		for _, z in { 8.5, 15.5 } do
			part({
				Name = "Poteau",
				Size = Vector3.new(0.8, 10, 0.8),
				CFrame = center * CFrame.new(x, 5.5, z),
				Color = Color3.fromRGB(255, 250, 240),
			}).Parent =
				model
		end
	end
	for i = 0, 6 do
		part({
			Name = "Auvent",
			Size = Vector3.new(14 / 7 + 0.05, 0.5, 9),
			CFrame = center
				* CFrame.new(-7 + (i + 0.5) * 2, 11, 12)
				* CFrame.Angles(math.rad(12), 0, 0),
			Color = if i % 2 == 0 then accent else Color3.fromRGB(255, 255, 255),
		}).Parent =
			model
	end

	-- L'établi à coffres, au fond de la base.
	local bench = part({
		Name = "Etabli",
		Size = Vector3.new(10, 3, 6),
		CFrame = center * CFrame.new(0, 2.5, 12),
		Color = Color3.fromRGB(90, 110, 160),
	})
	bench.Parent = model
	part({
		Name = "Lumiere",
		Size = Vector3.new(10.4, 0.4, 6.4),
		CFrame = bench.CFrame * CFrame.new(0, 1.6, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(80, 220, 255),
	}).Parent =
		model

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Déposer le coffre"
	prompt.ObjectText = "Établi"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = bench

	local status = makeBillboard(bench, UDim2.fromOffset(220, 46), Vector3.new(0, 5, 0), 45)

	-- Panneau avec le nom du propriétaire.
	local post = part({
		Name = "Panneau",
		Size = Vector3.new(12, 4, 0.6),
		CFrame = center * CFrame.new(0, 8, BASE_SIZE / 2) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(255, 170, 70),
	})
	post.Parent = model
	local sign = makeBillboard(post, UDim2.fromOffset(300, 50), Vector3.new(0, 4, 0), 250)
	sign.Text = "Base libre"

	model.PrimaryPart = floor
	-- Toujours chargée chez les joueurs, même de loin (pour le marqueur "TA BASE").
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = folder

	return {
		model = model,
		center = center,
		owner = nil,
		sign = sign,
		status = status,
		prompt = prompt,
		display = nil,
		displayedChest = nil,
	}
end

function BaseSystem.getBase(player: Player): Base?
	for _, base in bases do
		if base.owner == player then
			return base
		end
	end
	return nil
end

local function teleportToBase(player: Player)
	local base = BaseSystem.getBase(player)
	local character = player.Character
	if base and character then
		character:PivotTo(base.center * CFrame.new(0, 5, 0) * CFrame.Angles(0, math.pi, 0))
	end
end

-- Temps de craquage avec l'amélioration et le pass "Crack rapide".
local function crackTimeFor(player: Player, data: Types.PlayerData, chestId: string): number
	local seconds =
		GameData.getCrackTime(GameData.Chests[chestId], DataSystem.getUpgradeLevel(data, "crack"))
	if PassSystem.owns(player, "fastCrack") then
		seconds = math.ceil(seconds / 2)
	end
	return seconds
end

-- Affiche (ou enlève) le coffre posé sur l'établi.
local function setDisplay(base: Base, chestId: string?)
	if base.displayedChest == chestId then
		return
	end
	if base.display then
		base.display:Destroy()
		base.display = nil
	end
	base.displayedChest = chestId
	if chestId then
		local model = ChestSystem.buildChestModel(chestId)
		model:PivotTo(base.center * CFrame.new(0, 5.6, 12))
		-- Étincelles pendant le craquage.
		local body = model.PrimaryPart
		if body then
			Build.particles(
				body,
				GameData.Chests[chestId].color,
				{ Rate = 8, Speed = NumberRange.new(2, 4) }
			)
		end
		model.Parent = base.model
		base.display = model
	end
end

-- Met à jour le texte de l'établi selon l'état du craquage.
local function refreshBase(base: Base)
	local owner = base.owner
	local data = owner and DataSystem.get(owner)
	if not owner or not data then
		base.status.Text = ""
		base.prompt.Enabled = false
		setDisplay(base, nil)
		return
	end
	base.prompt.Enabled = true
	-- Un coffre légendaire acheté attend : il se pose tout seul sur l'établi libre.
	if not data.cracking and data.pendingChests > 0 then
		data.pendingChests -= 1
		data.cracking =
			{ chest = "legendaire", finishAt = os.time() + crackTimeFor(owner, data, "legendaire") }
		DataSystem.replicate(owner)
	end
	local cracking = data.cracking
	if cracking then
		setDisplay(base, cracking.chest)
		local remaining = cracking.finishAt - os.time()
		if remaining > 0 then
			base.status.Text = `Craquage du code... {remaining} s`
			base.status.TextColor3 = Color3.fromRGB(255, 230, 120)
			base.prompt.ActionText = "Patiente..."
		else
			base.status.Text = "Code craqué ! Appuie sur E"
			base.status.TextColor3 = Color3.fromRGB(120, 255, 140)
			base.prompt.ActionText = "Ouvrir le coffre"
		end
	else
		setDisplay(base, nil)
		base.status.Text = "Dépose un coffre ici"
		base.status.TextColor3 = Color3.new(1, 1, 1)
		base.prompt.ActionText = "Déposer le coffre"
	end
end

-- Tire au sort la récompense d'un coffre et la donne au joueur.
local function giveReward(player: Player, data: Types.PlayerData, chestId: string): Types.Reward
	local chest = GameData.Chests[chestId]
	if random:NextNumber() < chest.itemChance and #data.pets < GameData.MAX_INVENTORY then
		local drops = chest.drops
		if chest.dynamic then
			local bestEgg = GameData.getBestEgg(function(world)
				return PortalSystem.canEnter(player, world)
			end)
			drops = GameData.getBoostedDrops(bestEgg.drops, "big")
		end
		local petId = GameData.roll(drops, random)
		DataSystem.addPet(player, data, petId)
		return { chest = chestId, pet = petId }
	end
	local coins = random:NextInteger(chest.coinsMin, chest.coinsMax)
	if chest.incomeSeconds then
		coins = math.max(coins, DataSystem.getIncome(data) * chest.incomeSeconds)
	end
	local multiplier = GameData.getCoinMultiplier(DataSystem.getUpgradeLevel(data, "treasure"))
		* DataSystem.getCoinMultiplier(player, data)
	coins = math.floor(coins * multiplier)
	data.coins += coins
	data.totalEarned += coins
	return { chest = chestId, coins = coins }
end

local function onPromptTriggered(base: Base, player: Player)
	if base.owner ~= player then
		Remotes.Notify:FireClient(player, "Ce n'est pas ta base !")
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end

	local cracking = data.cracking
	if cracking then
		local remaining = cracking.finishAt - os.time()
		if remaining > 0 then
			Remotes.Notify:FireClient(player, `Encore {remaining} secondes de craquage...`)
			return
		end
		data.cracking = nil
		local reward = giveReward(player, data, cracking.chest)
		DataSystem.replicate(player)
		Remotes.RewardGiven:FireClient(player, reward)
		if reward.coins then
			print(`[BaseSystem] {player.Name} gagne {Format.number(reward.coins)} pièces`)
		end
		refreshBase(base)
		return
	end

	local chestId = ChestSystem.takeCarried(player)
	if not chestId then
		Remotes.Notify:FireClient(
			player,
			"Va chercher un coffre dans le monde ! Plus loin = meilleur."
		)
		return
	end
	data.cracking = { chest = chestId, finishAt = os.time() + crackTimeFor(player, data, chestId) }
	refreshBase(base)
end

local function assignBase(player: Player)
	if BaseSystem.getBase(player) then
		return
	end
	for _, base in bases do
		if base.owner == nil then
			base.owner = player
			base.sign.Text = `Base de {player.DisplayName}`
			base.model:SetAttribute("OwnerUserId", player.UserId)
			refreshBase(base)
			teleportToBase(player)
			return
		end
	end
	warn(`[BaseSystem] Plus de base libre pour {player.Name}`)
end

local function releaseBase(player: Player)
	local base = BaseSystem.getBase(player)
	if base then
		base.owner = nil
		base.sign.Text = "Base libre"
		base.model:SetAttribute("OwnerUserId", nil)
		refreshBase(base)
	end
end

local function onPlayerAdded(player: Player)
	assignBase(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		task.wait() -- laisse Roblox finir de placer le personnage
		teleportToBase(player)
	end)
end

function BaseSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "Bases"
	for index = 1, BASE_COUNT do
		local base = buildBase(index, folder)
		base.prompt.Triggered:Connect(function(player)
			onPromptTriggered(base, player)
		end)
		table.insert(bases, base)
	end
	folder.Parent = Workspace

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(releaseBase)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Quand les données arrivent, on affiche l'état du craquage sauvegardé.
	DataSystem.onLoaded(function(player)
		local base = BaseSystem.getBase(player)
		if base then
			refreshBase(base)
		end
	end)

	-- Mise à jour des compteurs de toutes les bases.
	while true do
		task.wait(0.5)
		for _, base in bases do
			refreshBase(base)
		end
	end
end

return BaseSystem
