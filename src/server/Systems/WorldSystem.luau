--!strict
-- Construit le grand monde au démarrage du serveur, uniquement avec du terrain et des Parts
-- (aucune image) : 4 zones en carrés emboîtés autour du centre, des décors, des montagnes
-- tout autour pour fermer la carte.
--
--   Prairie (centre, bases des joueurs) -> Forêt -> Désert -> Montagnes enneigées
--
-- Le monde est le même à chaque partie (graine aléatoire fixe).

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))

local SEED = 2026
local WORLD_HALF = 1200 -- le monde va de -1200 à +1200 en X et en Z
local GROUND_DEPTH = 8

local WorldSystem = {}

-- Dossier qui contient tous les décors (pratique pour les ignorer dans les raycasts).
WorldSystem.decorFolder = nil :: Folder?

local random = Random.new(SEED)
local terrain = Workspace.Terrain

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

-- Hauteur du sol (terrain) à une position X/Z.
function WorldSystem.groundHeight(x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { terrain }
	local result = Workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), params)
	return if result then result.Position.Y else 0
end

-- Position au hasard dans une zone (entre minDistance et maxDistance du centre).
function WorldSystem.randomPointInZone(
	minDistance: number,
	maxDistance: number,
	rng: Random?
): Vector3
	local r = rng or random
	for _ = 1, 50 do
		local x = r:NextNumber(-maxDistance, maxDistance)
		local z = r:NextNumber(-maxDistance, maxDistance)
		local distance = math.max(math.abs(x), math.abs(z))
		if distance >= minDistance and distance < maxDistance then
			return Vector3.new(x, WorldSystem.groundHeight(x, z), z)
		end
	end
	return Vector3.new(minDistance, 0, 0)
end

local function buildGround()
	-- Du plus grand au plus petit : chaque carré recouvre le centre du précédent.
	local layers = {
		{ size = WORLD_HALF * 2, material = Enum.Material.Snow },
		{ size = 1800, material = Enum.Material.Sand },
		{ size = 1200, material = Enum.Material.LeafyGrass },
		{ size = 600, material = Enum.Material.Grass },
	}
	for _, layer in layers do
		terrain:FillBlock(
			CFrame.new(0, -GROUND_DEPTH / 2, 0),
			Vector3.new(layer.size, GROUND_DEPTH, layer.size),
			layer.material
		)
	end

	-- Collines de neige et dunes de sable (la moitié est sous le sol).
	for _ = 1, 40 do
		local p = WorldSystem.randomPointInZone(940, 1150)
		terrain:FillBall(Vector3.new(p.X, -10, p.Z), random:NextNumber(25, 60), Enum.Material.Snow)
	end
	for _ = 1, 30 do
		local p = WorldSystem.randomPointInZone(640, 860)
		terrain:FillBall(Vector3.new(p.X, -18, p.Z), random:NextNumber(20, 35), Enum.Material.Sand)
	end

	-- Montagnes de roche tout autour pour fermer la carte.
	for _, side in { -1, 1 } do
		local offset = side * (WORLD_HALF + 20)
		terrain:FillBlock(
			CFrame.new(offset, 40, 0),
			Vector3.new(60, 100, WORLD_HALF * 2 + 120),
			Enum.Material.Rock
		)
		terrain:FillBlock(
			CFrame.new(0, 40, offset),
			Vector3.new(WORLD_HALF * 2 + 120, 100, 60),
			Enum.Material.Rock
		)
	end
	for _ = 1, 60 do
		local along = random:NextNumber(-WORLD_HALF, WORLD_HALF)
		local edge = (if random:NextNumber() < 0.5 then -1 else 1) * (WORLD_HALF + 10)
		local center = if random:NextNumber() < 0.5
			then Vector3.new(edge, 60, along)
			else Vector3.new(along, 60, edge)
		terrain:FillBall(center, random:NextNumber(50, 90), Enum.Material.Rock)
	end
end

local function makeTree(position: Vector3, parent: Instance)
	local height = random:NextNumber(14, 22)
	local trunk = part({
		Name = "Tronc",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, 3, 3),
		CFrame = CFrame.new(position + Vector3.new(0, height / 2, 0))
			* CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(110, 75, 45),
	})
	trunk.Parent = parent
	local leavesSize = random:NextNumber(12, 18)
	local leaves = part({
		Name = "Feuilles",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * leavesSize,
		Position = position + Vector3.new(0, height + leavesSize * 0.3, 0),
		Material = Enum.Material.Grass,
		Color = Color3.fromRGB(60, random:NextInteger(130, 170), 60),
	})
	leaves.Parent = parent
end

local function makePine(position: Vector3, parent: Instance)
	local trunk = part({
		Name = "Tronc",
		Size = Vector3.new(2, 8, 2),
		Position = position + Vector3.new(0, 4, 0),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(90, 60, 40),
	})
	trunk.Parent = parent
	-- Trois étages de plus en plus petits, avec un peu de neige.
	for level = 0, 2 do
		local size = 12 - level * 3.5
		local layer = part({
			Name = "Branches",
			Size = Vector3.new(size, 4, size),
			CFrame = CFrame.new(position + Vector3.new(0, 8 + level * 4, 0))
				* CFrame.Angles(0, math.rad(45 * level), 0),
			Material = Enum.Material.Grass,
			Color = Color3.fromRGB(40, 100, 60),
		})
		layer.Parent = parent
	end
	local snowTop = part({
		Name = "Neige",
		Size = Vector3.new(3, 2, 3),
		Position = position + Vector3.new(0, 18, 0),
		Material = Enum.Material.Snow,
		Color = Color3.fromRGB(240, 245, 255),
	})
	snowTop.Parent = parent
end

local function makeCactus(position: Vector3, parent: Instance)
	local color = Color3.fromRGB(70, 140, 70)
	local height = random:NextNumber(8, 14)
	part({
		Name = "Cactus",
		Size = Vector3.new(2.5, height, 2.5),
		Position = position + Vector3.new(0, height / 2, 0),
		Material = Enum.Material.Grass,
		Color = color,
	}).Parent =
		parent
	for _, side in { -1, 1 } do
		if random:NextNumber() < 0.7 then
			local armY = random:NextNumber(height * 0.4, height * 0.7)
			part({
				Name = "Bras",
				Size = Vector3.new(3, 1.6, 1.6),
				Position = position + Vector3.new(side * 2.2, armY, 0),
				Material = Enum.Material.Grass,
				Color = color,
			}).Parent =
				parent
			part({
				Name = "Bras",
				Size = Vector3.new(1.6, 4, 1.6),
				Position = position + Vector3.new(side * 3, armY + 2, 0),
				Material = Enum.Material.Grass,
				Color = color,
			}).Parent =
				parent
		end
	end
end

local function makeRock(position: Vector3, parent: Instance)
	local size = random:NextNumber(4, 10)
	part({
		Name = "Rocher",
		Size = Vector3.new(size, size * 0.7, size * random:NextNumber(0.8, 1.3)),
		CFrame = CFrame.new(position + Vector3.new(0, size * 0.25, 0)) * CFrame.Angles(
			random:NextNumber(0, 0.4),
			random:NextNumber(0, 6.28),
			random:NextNumber(0, 0.4)
		),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(120, 120, 125),
	}).Parent =
		parent
end

local function scatter(
	count: number,
	minDistance: number,
	maxDistance: number,
	builder: (Vector3, Instance) -> (),
	parent: Instance
)
	for _ = 1, count do
		builder(WorldSystem.randomPointInZone(minDistance, maxDistance), parent)
	end
end

local function buildDecor(folder: Folder)
	-- La prairie garde un grand espace libre au centre pour les bases.
	scatter(30, 190, 300, makeTree, folder)
	scatter(160, 300, 600, makeTree, folder)
	scatter(60, 600, 900, makeCactus, folder)
	scatter(90, 900, 1180, makePine, folder)
	scatter(25, 190, 300, makeRock, folder)
	scatter(25, 300, 600, makeRock, folder)
	scatter(40, 600, 900, makeRock, folder)
	scatter(40, 900, 1180, makeRock, folder)
end

local function buildPlaza(folder: Folder)
	local plaza = part({
		Name = "Place",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 50, 50),
		CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Cobblestone,
		Color = Color3.fromRGB(170, 165, 155),
	})
	plaza.Parent = folder

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnCentre"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.Position = Vector3.new(0, 1.5, 0)
	spawn.Material = Enum.Material.Marble
	spawn.Duration = 0 -- pas de bouclier
	spawn.Parent = folder

	-- Panneaux qui indiquent les zones (dans les 4 directions).
	for i = 0, 3 do
		local angle = math.rad(90 * i)
		local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local post = part({
			Name = "Panneau",
			Size = Vector3.new(1, 8, 1),
			Position = direction * 22 + Vector3.new(0, 4, 0),
			Material = Enum.Material.Wood,
			Color = Color3.fromRGB(110, 75, 45),
		})
		post.Parent = folder
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(220, 60)
		billboard.StudsOffset = Vector3.new(0, 5, 0)
		billboard.MaxDistance = 80
		billboard.Parent = post
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 0.3
		label.BackgroundColor3 = Color3.fromRGB(60, 40, 25)
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.Text = "Plus loin = meilleurs coffres !"
		label.Parent = billboard
	end
end

function WorldSystem.init()
	-- Le modèle "Baseplate" de Studio a une plaque grise et un spawn : on les enlève,
	-- notre monde les remplace.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	for _, child in Workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	Lighting.ClockTime = 14
	Lighting.Brightness = 2

	buildGround()

	local folder = Instance.new("Folder")
	folder.Name = "Monde"
	buildPlaza(folder)
	buildDecor(folder)
	folder.Parent = Workspace
	WorldSystem.decorFolder = folder

	print(`[WorldSystem] Monde construit ({#GameData.Zones} zones)`)
end

return WorldSystem
