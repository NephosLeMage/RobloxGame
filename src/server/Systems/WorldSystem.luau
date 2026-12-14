--!strict
-- Construit tous les mondes au démarrage du serveur, uniquement avec des Parts
-- (aucune image, aucun modèle importé). Style cartoon : couleurs vives, formes rondes,
-- matériau lisse (SmoothPlastic).
--
-- Chaque monde est fait de carrés emboîtés autour de son centre (voir GameData.Worlds).
-- Les mondes sont très loin les uns des autres ; on passe de l'un à l'autre par des portails
-- (voir PortalSystem).
--
-- Le monde est le même à chaque partie (graine aléatoire fixe).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local Landmarks = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Landmarks"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local SEED = 2026
local TILE = 100 -- taille des dalles du sol
local GROUND_THICKNESS = 4

local WorldSystem = {}

local random = Random.new(SEED)
local groundFolder: Folder -- sol et collines : sert à trouver la hauteur du sol

type Builder = (Vector3, Instance) -> ()

------------------------------------------------------------------------
-- Petits outils
------------------------------------------------------------------------

local function part(props: { [string]: any }, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	if parent then
		p.Parent = parent
	end
	return p
end

local function ball(
	position: Vector3,
	diameter: number,
	color: Color3,
	parent: Instance,
	collide: boolean?
): Part
	return part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * diameter,
		Position = position,
		Color = color,
		CanCollide = collide ~= false,
	}, parent)
end

-- Cylindre vertical (dans Roblox, les cylindres sont couchés : on les tourne).
local function cylinder(
	position: Vector3,
	height: number,
	diameter: number,
	color: Color3,
	parent: Instance
): Part
	return part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
	}, parent)
end

-- Boule aplatie (chapeau de champignon, nuage...) grâce à un maillage "Sphere" intégré à Roblox.
local function squashedBall(position: Vector3, size: Vector3, color: Color3, parent: Instance): Part
	local p = part({ Size = size, Position = position, Color = color }, parent)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function vary(color: Color3, amount: number): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v + random:NextNumber(-amount, amount), 0, 1))
end

local function pick<T>(list: { T }): T
	return list[random:NextInteger(1, #list)]
end

------------------------------------------------------------------------
-- Hauteur du sol et positions au hasard
------------------------------------------------------------------------

-- Hauteur du sol à une position X/Z (sans compter les décors).
function WorldSystem.groundHeight(x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { groundFolder }
	local result = Workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), params)
	return if result then result.Position.Y else 0
end

-- Position au hasard dans un monde, entre minDistance et maxDistance de son centre.
function WorldSystem.randomPoint(
	world: GameData.WorldInfo,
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
			local gx, gz = world.origin.X + x, world.origin.Z + z
			return Vector3.new(gx, WorldSystem.groundHeight(gx, gz), gz)
		end
	end
	return world.origin + Vector3.new(minDistance, 0, 0)
end

------------------------------------------------------------------------
-- Décors (tous en Parts)
------------------------------------------------------------------------

local LEAF_COLORS =
	{ Color3.fromRGB(90, 200, 90), Color3.fromRGB(120, 215, 80), Color3.fromRGB(70, 180, 110) }
local FLOWER_COLORS = {
	Color3.fromRGB(255, 120, 150),
	Color3.fromRGB(255, 220, 80),
	Color3.fromRGB(150, 130, 255),
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 150, 70),
}

local function roundTree(position: Vector3, parent: Instance)
	local height = random:NextNumber(10, 16)
	cylinder(
		position + Vector3.new(0, height / 2, 0),
		height,
		2.6,
		Color3.fromRGB(140, 95, 60),
		parent
	)
	local color = pick(LEAF_COLORS)
	local size = random:NextNumber(10, 14)
	ball(position + Vector3.new(0, height + 2, 0), size, color, parent)
	ball(position + Vector3.new(size * 0.35, height - 1, 0), size * 0.7, vary(color, 0.08), parent)
	ball(
		position + Vector3.new(-size * 0.3, height, size * 0.25),
		size * 0.65,
		vary(color, 0.08),
		parent
	)
end

local function bush(position: Vector3, parent: Instance)
	local color = pick(LEAF_COLORS)
	ball(position + Vector3.new(0, 1.5, 0), 5, color, parent)
	ball(position + Vector3.new(2, 1, 1), 3.5, vary(color, 0.1), parent)
end

local function flower(position: Vector3, parent: Instance)
	part({
		Size = Vector3.new(0.3, 2, 0.3),
		Position = position + Vector3.new(0, 1, 0),
		Color = Color3.fromRGB(80, 170, 70),
		CanCollide = false,
	}, parent)
	ball(position + Vector3.new(0, 2.2, 0), 1.3, pick(FLOWER_COLORS), parent, false)
end

local function cactus(position: Vector3, parent: Instance)
	local color = Color3.fromRGB(90, 185, 95)
	local height = random:NextNumber(7, 11)
	cylinder(position + Vector3.new(0, height / 2, 0), height, 3, color, parent)
	ball(position + Vector3.new(0, height, 0), 3, color, parent)
	for _, side in { -1, 1 } do
		if random:NextNumber() < 0.7 then
			local y = random:NextNumber(height * 0.4, height * 0.65)
			ball(position + Vector3.new(side * 2.2, y, 0), 2.2, color, parent)
			cylinder(position + Vector3.new(side * 2.6, y + 1.5, 0), 3, 2, color, parent)
			ball(position + Vector3.new(side * 2.6, y + 3, 0), 2, color, parent)
		end
	end
	ball(
		position + Vector3.new(0, height + 1.6, 0),
		1.2,
		Color3.fromRGB(255, 120, 170),
		parent,
		false
	)
end

local function pine(position: Vector3, parent: Instance)
	cylinder(position + Vector3.new(0, 3, 0), 6, 2, Color3.fromRGB(120, 80, 55), parent)
	for level = 0, 2 do
		local size = 11 - level * 3
		part({
			Size = Vector3.new(size, 3.5, size),
			CFrame = CFrame.new(position + Vector3.new(0, 6 + level * 3.5, 0))
				* CFrame.Angles(0, math.rad(30 * level), 0),
			Color = Color3.fromRGB(60, 140, 100),
		}, parent)
		part({
			Size = Vector3.new(size + 0.2, 0.8, size + 0.2),
			CFrame = CFrame.new(position + Vector3.new(0, 7.6 + level * 3.5, 0))
				* CFrame.Angles(0, math.rad(30 * level), 0),
			Color = Color3.fromRGB(250, 252, 255),
		}, parent)
	end
end

local function snowman(position: Vector3, parent: Instance)
	local white = Color3.fromRGB(250, 252, 255)
	ball(position + Vector3.new(0, 2.5, 0), 5, white, parent)
	ball(position + Vector3.new(0, 6, 0), 3.6, white, parent)
	ball(position + Vector3.new(0, 8.6, 0), 2.6, white, parent)
	part({
		Size = Vector3.new(0.5, 0.5, 1.6),
		Position = position + Vector3.new(0, 8.6, -1.6),
		Color = Color3.fromRGB(255, 140, 40),
	}, parent)
end

local function rock(position: Vector3, parent: Instance)
	local color = Color3.fromRGB(150, 150, 160)
	local size = random:NextNumber(4, 8)
	ball(position + Vector3.new(0, size * 0.2, 0), size, vary(color, 0.06), parent)
	ball(position + Vector3.new(size * 0.4, 0, size * 0.2), size * 0.6, vary(color, 0.06), parent)
end

local function mushroom(position: Vector3, parent: Instance)
	local height = random:NextNumber(8, 18)
	cylinder(
		position + Vector3.new(0, height / 2, 0),
		height,
		height * 0.22,
		Color3.fromRGB(255, 240, 220),
		parent
	)
	local capColor = pick({
		Color3.fromRGB(240, 70, 100),
		Color3.fromRGB(180, 100, 255),
		Color3.fromRGB(255, 130, 200),
	})
	local capSize = height * 1.1
	squashedBall(
		position + Vector3.new(0, height, 0),
		Vector3.new(capSize, capSize * 0.5, capSize),
		capColor,
		parent
	)
	for _ = 1, 4 do
		local angle = random:NextNumber(0, math.pi * 2)
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * capSize * 0.28
		ball(
			position + Vector3.new(0, height + capSize * 0.18, 0) + offset,
			capSize * 0.14,
			Color3.new(1, 1, 1),
			parent,
			false
		)
	end
end

local function crystal(position: Vector3, parent: Instance)
	local color = pick({
		Color3.fromRGB(190, 120, 255),
		Color3.fromRGB(130, 220, 255),
		Color3.fromRGB(255, 140, 230),
	})
	for _ = 1, random:NextInteger(2, 4) do
		local height = random:NextNumber(4, 10)
		part({
			Size = Vector3.new(1.6, height, 1.6),
			CFrame = CFrame.new(
				position
					+ Vector3.new(
						random:NextNumber(-2, 2),
						height / 2 - 0.5,
						random:NextNumber(-2, 2)
					)
			) * CFrame.Angles(
				random:NextNumber(-0.4, 0.4),
				random:NextNumber(0, 6.28),
				random:NextNumber(-0.4, 0.4)
			),
			Color = color,
			Material = Enum.Material.Neon,
			Transparency = 0.15,
		}, parent)
	end
end

local function volcanicRock(position: Vector3, parent: Instance)
	local size = random:NextNumber(5, 12)
	local color = Color3.fromRGB(60, 50, 55)
	ball(position + Vector3.new(0, size * 0.2, 0), size, vary(color, 0.05), parent)
	-- Fissure lumineuse.
	part({
		Size = Vector3.new(size * 0.8, 0.4, 0.6),
		CFrame = CFrame.new(position + Vector3.new(0, size * 0.55, 0))
			* CFrame.Angles(0, random:NextNumber(0, 6.28), 0.3),
		Color = Color3.fromRGB(255, 120, 40),
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, parent)
end

local function lavaPool(position: Vector3, parent: Instance)
	local size = random:NextNumber(10, 22)
	local pool = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, size, size),
		CFrame = CFrame.new(position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 110, 30),
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, parent)
	-- Braises qui montent (une mare sur trois, pour rester léger).
	if random:NextNumber() < 0.35 then
		Build.particles(pool, Color3.fromRGB(255, 150, 50), {
			Rate = 3,
			EmissionDirection = Enum.NormalId.Right,
			Speed = NumberRange.new(3, 6),
			SpreadAngle = Vector2.new(30, 30),
		})
	end
end

local function cloud(position: Vector3, parent: Instance)
	local white = Color3.fromRGB(255, 255, 255)
	local y = random:NextNumber(2, 6)
	for i = 0, 3 do
		ball(
			position
				+ Vector3.new(
					i * 3.5 - 5,
					y + random:NextNumber(0, 2),
					random:NextNumber(-1.5, 1.5)
				),
			random:NextNumber(5, 8),
			white,
			parent
		)
	end
end

local function goldenTree(position: Vector3, parent: Instance)
	local height = random:NextNumber(10, 14)
	cylinder(
		position + Vector3.new(0, height / 2, 0),
		height,
		2.4,
		Color3.fromRGB(255, 250, 240),
		parent
	)
	local gold = Color3.fromRGB(255, 210, 80)
	ball(position + Vector3.new(0, height + 2, 0), 11, gold, parent)
	ball(position + Vector3.new(3.5, height, 1), 7, vary(gold, 0.08), parent)
	ball(position + Vector3.new(-3, height + 0.5, -1.5), 7, vary(gold, 0.08), parent)
end

-- Quels décors dans quelle zone : { constructeur, nombre }.
local DECOR: { [string]: { { builder: Builder, count: number } } } = {
	prairie = {
		{ builder = roundTree, count = 30 },
		{ builder = flower, count = 150 },
		{ builder = bush, count = 30 },
	},
	foret = {
		{ builder = roundTree, count = 170 },
		{ builder = bush, count = 80 },
		{ builder = rock, count = 25 },
	},
	desert = { { builder = cactus, count = 70 }, { builder = rock, count = 40 } },
	neige = {
		{ builder = pine, count = 100 },
		{ builder = snowman, count = 12 },
		{ builder = rock, count = 25 },
	},
	clairiere = { { builder = mushroom, count = 60 }, { builder = flower, count = 120 } },
	grotte = { { builder = crystal, count = 80 }, { builder = mushroom, count = 25 } },
	cendres = { { builder = volcanicRock, count = 60 }, { builder = lavaPool, count = 25 } },
	volcan = { { builder = volcanicRock, count = 80 }, { builder = lavaPool, count = 40 } },
	nuages = {
		{ builder = cloud, count = 45 },
		{ builder = goldenTree, count = 30 },
		{ builder = flower, count = 80 },
	},
}

-- Collines arrondies selon la zone (couleur du sol un peu plus foncée).
local HILLS: { [string]: number } =
	{ neige = 35, desert = 25, grotte = 15, volcan = 20, clairiere = 10 }

-- Couleur des bords du monde (falaises arrondies).
local BORDER_COLORS: { [string]: Color3 } = {
	principal = Color3.fromRGB(150, 150, 165),
	champignons = Color3.fromRGB(170, 120, 200),
	lave = Color3.fromRGB(50, 40, 45),
	vip = Color3.fromRGB(255, 255, 255),
}

------------------------------------------------------------------------
-- Construction d'un monde
------------------------------------------------------------------------

local function zoneAtDistance(world: GameData.WorldInfo, distance: number): GameData.ZoneInfo
	for _, zone in world.zones do
		if distance < zone.maxDistance then
			return zone
		end
	end
	return world.zones[#world.zones]
end

local function buildGround(world: GameData.WorldInfo, parent: Instance)
	local count = math.ceil(world.half * 2 / TILE)
	for ix = 0, count - 1 do
		for iz = 0, count - 1 do
			local x = -world.half + (ix + 0.5) * TILE
			local z = -world.half + (iz + 0.5) * TILE
			local zone = zoneAtDistance(world, math.max(math.abs(x), math.abs(z)))
			-- Bandes claires / foncées, comme une pelouse tondue.
			local h, s, v = zone.groundColor:ToHSV()
			local shade = if ix % 2 == 0 then 0.035 else -0.02
			part({
				Name = "Sol",
				Size = Vector3.new(TILE, GROUND_THICKNESS, TILE),
				Position = world.origin + Vector3.new(x, -GROUND_THICKNESS / 2, z),
				Color = Color3.fromHSV(h, s, math.clamp(v + shade, 0, 1)),
			}, parent)
		end
	end

	for _, zone in world.zones do
		local hills = HILLS[zone.id]
		if hills then
			local h, s, v = zone.groundColor:ToHSV()
			for _ = 1, hills do
				local p = WorldSystem.randomPoint(
					world,
					math.max(zone.minDistance + 40, 60),
					zone.maxDistance - 30
				)
				local size = random:NextNumber(30, 70)
				squashedBall(
					Vector3.new(p.X, 0, p.Z),
					Vector3.new(size, size * random:NextNumber(0.4, 0.7), size),
					Color3.fromHSV(h, s, math.clamp(v - 0.06, 0, 1)),
					parent
				).Name =
					"Colline"
			end
		end
	end
end

local function buildBorder(world: GameData.WorldInfo, parent: Instance)
	local color = BORDER_COLORS[world.id] or Color3.fromRGB(150, 150, 160)
	local edge = world.half + 15
	-- Falaises arrondies tout autour.
	local step = 40
	for along = -world.half, world.half, step do
		for _, side in { -1, 1 } do
			for _, onX in { true, false } do
				local offset = if onX
					then Vector3.new(side * edge, 0, along)
					else Vector3.new(along, 0, side * edge)
				local size = random:NextNumber(60, 95)
				ball(
					world.origin + offset + Vector3.new(0, size * 0.2, 0),
					size,
					vary(color, 0.05),
					parent
				).Name =
					"Falaise"
			end
		end
	end
	-- Murs invisibles pour ne pas sortir.
	for _, side in { -1, 1 } do
		part({
			Name = "MurInvisible",
			Size = Vector3.new(4, 300, world.half * 2 + 100),
			Position = world.origin + Vector3.new(side * (world.half + 5), 150, 0),
			Transparency = 1,
		}, parent)
		part({
			Name = "MurInvisible",
			Size = Vector3.new(world.half * 2 + 100, 300, 4),
			Position = world.origin + Vector3.new(0, 150, side * (world.half + 5)),
			Transparency = 1,
		}, parent)
	end
end

local function buildPlaza(world: GameData.WorldInfo, parent: Instance)
	local radius = if world.id == "principal" then 50 else 32
	part({
		Name = "Place",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, radius * 2, radius * 2),
		CFrame = CFrame.new(world.origin + Vector3.new(0, 0.5, 0))
			* CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(235, 225, 210),
	}, parent)
	part({
		Name = "BordPlace",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, radius * 2 + 4, radius * 2 + 4),
		CFrame = CFrame.new(world.origin + Vector3.new(0, 0.4, 0))
			* CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(200, 185, 165),
	}, parent)

	if world.id == "principal" then
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "SpawnCentre"
		spawn.Anchored = true
		spawn.Size = Vector3.new(10, 1, 10)
		spawn.Position = world.origin + Vector3.new(0, 1.5, 0)
		spawn.Material = Enum.Material.SmoothPlastic
		spawn.Color = Color3.fromRGB(120, 200, 255)
		spawn.Duration = 0 -- pas de bouclier
		spawn.Parent = parent
	end
end

local function buildDecor(world: GameData.WorldInfo, parent: Instance)
	local safe = if world.id == "principal" then 190 else 45 -- espace libre autour de la place
	for _, zone in world.zones do
		local list = DECOR[zone.id]
		if list then
			for _, entry in list do
				for _ = 1, entry.count do
					local position = WorldSystem.randomPoint(
						world,
						math.max(zone.minDistance, safe),
						zone.maxDistance - 20
					)
					entry.builder(position, parent)
				end
			end
		end
	end
end

-- Chemins de terre : de la place vers les 4 côtés du monde, et un anneau autour des bases.
local PATH_COLORS: { [string]: Color3 } = {
	prairie = Color3.fromRGB(205, 165, 110),
	foret = Color3.fromRGB(180, 140, 95),
	desert = Color3.fromRGB(230, 195, 135),
	neige = Color3.fromRGB(200, 215, 235),
	clairiere = Color3.fromRGB(220, 170, 200),
	grotte = Color3.fromRGB(130, 100, 170),
	cendres = Color3.fromRGB(60, 50, 50),
	volcan = Color3.fromRGB(45, 35, 35),
	nuages = Color3.fromRGB(255, 225, 150),
}

local function pathSegment(
	world: GameData.WorldInfo,
	a: Vector3,
	b: Vector3,
	width: number,
	parent: Instance
)
	local mid = (a + b) / 2
	local zone = zoneAtDistance(world, GameData.distanceFromCenter(world, mid))
	local length = (b - a).Magnitude
	part({
		Name = "Chemin",
		Size = Vector3.new(width, 0.2, length + 0.5),
		CFrame = CFrame.lookAt(mid + Vector3.new(0, 0.1, 0), b + Vector3.new(0, 0.1, 0)),
		Color = PATH_COLORS[zone.id] or Color3.fromRGB(205, 165, 110),
		CanCollide = false,
		CastShadow = false,
	}, parent)
end

local function buildPaths(world: GameData.WorldInfo, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Chemins"
	folder.Parent = parent
	local start = if world.id == "principal" then 50 else 32
	local step = 50
	for _, direction in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		local distance = start
		while distance < world.half - 30 do
			local nextDistance = math.min(distance + step, world.half - 30)
			-- Léger zigzag pour un chemin plus naturel.
			local wobbleA = math.sin(distance * 0.05) * 4
			local wobbleB = math.sin(nextDistance * 0.05) * 4
			local side = Vector3.new(direction.Z, 0, -direction.X)
			pathSegment(
				world,
				world.origin + direction * distance + side * wobbleA,
				world.origin + direction * nextDistance + side * wobbleB,
				12,
				folder
			)
			distance = nextDistance
		end
	end
	if world.id == "principal" then
		local segments = 40
		local radius = 92
		for i = 0, segments - 1 do
			local a1 = i / segments * math.pi * 2
			local a2 = (i + 1) / segments * math.pi * 2
			pathSegment(
				world,
				world.origin + Vector3.new(math.sin(a1), 0, math.cos(a1)) * radius,
				world.origin + Vector3.new(math.sin(a2), 0, math.cos(a2)) * radius,
				9,
				folder
			)
		end
	end
end

local function setupLighting()
	-- Lumière chaude et douce, ombres légères, couleurs vives : ambiance "jardin ensoleillé".
	Lighting.ClockTime = 13.5
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(140, 135, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(175, 170, 165)
	Lighting.ShadowSoftness = 0.6
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.1

	local correction = Instance.new("ColorCorrectionEffect")
	correction.Saturation = 0.3
	correction.Contrast = 0.08
	correction.Brightness = 0.03
	correction.TintColor = Color3.fromRGB(255, 250, 240)
	correction.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.6
	bloom.Parent = Lighting

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.18
	atmosphere.Color = Color3.fromRGB(210, 235, 255)
	atmosphere.Decay = Color3.fromRGB(170, 210, 255)
	atmosphere.Glare = 0
	atmosphere.Haze = 0.5
	atmosphere.Parent = Lighting
end

function WorldSystem.init()
	-- Le modèle "Baseplate" de Studio a une plaque grise et un spawn : on les enlève,
	-- nos mondes les remplacent.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	for _, child in Workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	setupLighting()

	local root = Instance.new("Folder")
	root.Name = "Mondes"
	groundFolder = Instance.new("Folder")
	groundFolder.Name = "Sols"
	groundFolder.Parent = root
	root.Parent = Workspace

	for _, world in GameData.Worlds do
		local worldFolder = Instance.new("Folder")
		worldFolder.Name = world.name
		local ground = Instance.new("Folder")
		ground.Name = world.id
		ground.Parent = groundFolder
		buildGround(world, ground)
		buildPlaza(world, ground)
		buildBorder(world, worldFolder)
		buildDecor(world, worldFolder)
		buildPaths(world, worldFolder)
		Landmarks.build(world.id, world.origin, worldFolder)
		worldFolder.Parent = root
	end

	print(`[WorldSystem] {#GameData.Worlds} mondes construits`)
end

return WorldSystem
