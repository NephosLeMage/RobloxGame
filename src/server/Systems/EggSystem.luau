--!strict
-- Les œufs : posés sur la place de chaque monde. On s'approche, on appuie sur E,
-- et si on a assez de pièces, un pet sort au hasard (chances affichées au-dessus de l'œuf).
-- Le tirage est fait par le serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local COOLDOWN = 0.6 -- secondes entre deux œufs (le temps de voir l'animation)

local EggSystem = {}

local random = Random.new()
local lastHatch: { [Player]: number } = {}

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

local function hatch(player: Player, egg: GameData.EggInfo)
	local now = os.clock()
	if lastHatch[player] and now - lastHatch[player] < COOLDOWN then
		return
	end
	lastHatch[player] = now

	local data = DataSystem.get(player)
	if not data then
		return
	end
	if data.coins < egg.price then
		Remotes.Notify:FireClient(
			player,
			`Il te faut {Format.number(egg.price)} pièces pour cet œuf.`
		)
		return
	end
	if #data.pets >= GameData.MAX_INVENTORY then
		Remotes.Notify:FireClient(player, "Inventaire plein ! Vends des pets.")
		return
	end
	data.coins -= egg.price
	local petId = GameData.roll(egg.drops, random)
	DataSystem.addPet(player, data, petId)
	DataSystem.replicate(player)
	local reward: Types.Reward = { egg = egg.id, pet = petId }
	Remotes.RewardGiven:FireClient(player, reward)
end

local function buildStand(egg: GameData.EggInfo, cframe: CFrame, parent: Instance)
	local model = Instance.new("Model")
	model.Name = egg.name

	local pedestal = part({
		Name = "Socle",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 9, 9),
		CFrame = cframe * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 255, 255),
	}, model)
	part({
		Name = "Anneau",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 9.6, 9.6),
		CFrame = cframe * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = egg.color,
		Material = Enum.Material.Neon,
	}, model)

	-- L'œuf : une boule étirée en hauteur, avec des taches. Il flotte et tourne (animé par le client).
	local eggVisual = Instance.new("Model")
	eggVisual.Name = "OeufVisuel"
	eggVisual.Parent = model
	local shell = part({
		Name = "Oeuf",
		Size = Vector3.new(5, 6.5, 5),
		CFrame = cframe * CFrame.new(0, 5.3, 0),
		Color = egg.color,
	}, eggVisual)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = shell
	for i = 1, 5 do
		local angle = i / 5 * math.pi * 2
		local spot = part({
			Name = "Tache",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 1.2,
			CFrame = cframe
				* CFrame.new(math.cos(angle) * 2.3, 5 + (i % 2) * 1.6, math.sin(angle) * 2.3),
			Color = egg.color:Lerp(Color3.new(1, 1, 1), 0.6),
			CanCollide = false,
		}, eggVisual)
		spot.CastShadow = false
	end
	eggVisual.PrimaryPart = shell
	Build.float(eggVisual, 0.6)
	Build.spin(eggVisual, 0.5)
	Build.particles(shell, egg.color:Lerp(Color3.new(1, 1, 1), 0.3), { Rate = 4 })

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = `Ouvrir ({Format.number(egg.price)} pièces)`
	prompt.ObjectText = egg.name
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = pedestal
	prompt.Triggered:Connect(function(player)
		hatch(player, egg)
	end)

	-- Panneau avec le prix et les chances.
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(200, 170)
	billboard.StudsOffset = Vector3.new(0, 7, 0)
	billboard.MaxDistance = 70
	billboard.Parent = shell
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(40, 42, 60)
	frame.BackgroundTransparency = 0.15
	frame.Parent = billboard
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 12)
	round.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = frame

	local function line(text: string, color: Color3, height: number)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -10, 0, height)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		label.Parent = frame
	end
	line(egg.name, Color3.new(1, 1, 1), 26)
	line(`💰 {Format.number(egg.price)}`, Color3.fromRGB(255, 215, 70), 24)
	for _, odd in GameData.getOdds(egg.drops) do
		local info = GameData.Pets[odd.pet]
		local percent = if odd.percent < 1
			then string.format("%.1f", odd.percent)
			else tostring(math.floor(odd.percent + 0.5))
		line(`{info.name} : {percent} %`, GameData.Rarities[info.rarity].color, 22)
	end

	model.PrimaryPart = pedestal
	model.Parent = parent
end

function EggSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "Oeufs"
	for _, world in GameData.Worlds do
		local eggs = {}
		for _, egg in GameData.Eggs do
			if egg.world == world.id then
				table.insert(eggs, egg)
			end
		end
		for index, egg in eggs do
			local angle, radius
			if world.id == "principal" then
				-- Sur les diagonales de la place centrale.
				angle = math.rad(45 + 90 * (index - 1))
				radius = 34
			else
				-- Sur la moitié arrière de la place (le portail de retour est devant).
				angle = math.rad(150 + (index - 1) * 60 / math.max(#eggs - 1, 1))
				radius = 18
			end
			local position = world.origin
				+ Vector3.new(math.sin(angle) * radius, 1, math.cos(angle) * radius)
			buildStand(egg, CFrame.lookAt(position, world.origin + Vector3.new(0, 1, 0)), folder)
		end
	end
	folder.Parent = Workspace

	Players.PlayerRemoving:Connect(function(player)
		lastHatch[player] = nil
	end)
end

return EggSystem
