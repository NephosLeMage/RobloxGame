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
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Inlet
	for key, value in props do
		(p :: any)[key] = value
	end
	if parent then
		p.Parent = parent
	end
	return p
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

local FLOWER_COLORS = {
	Color3.fromRGB(255, 120, 150),
	Color3.fromRGB(255, 220, 80),
	Color3.fromRGB(150, 130, 255),
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 150, 70),
}

-- Bloc simple (style "briques à picots").
local function block(
	cframe: CFrame,
	size: Vector3,
	color: Color3,
	parent: Instance,
	collide: boolean?
): Part
	return part(
		{ Size = size, CFrame = cframe, Color = color, CanCollide = collide ~= false },
		parent
	)
end

-- Feuillage en cubes : un gros bloc central, des blocs autour et quelques blocs qui pendent.
local function voxelCanopy(center: Vector3, size: number, color: Color3, parent: Instance)
	block(CFrame.new(center), Vector3.new(size, size * 0.6, size), color, parent)
	local h, s, v = color:ToHSV()
	local light = Color3.fromHSV(h, s * 0.85, math.min(v * 1.12, 1))
	local dark = Color3.fromHSV(h, s, v * 0.85)
	for _ = 1, random:NextInteger(5, 7) do
		local cube = size * random:NextNumber(0.35, 0.55)
		local offset = Vector3.new(
			random:NextNumber(-0.5, 0.5) * size,
			random:NextNumber(-0.15, 0.45) * size,
			random:NextNumber(-0.5, 0.5) * size
		)
		block(
			CFrame.new(center + offset),
			Vector3.one * cube,
			if random:NextNumber() < 0.5 then light else color,
			parent
		)
	end
	for _ = 1, random:NextInteger(2, 4) do
		local offset = Vector3.new(
			random:NextNumber(-0.45, 0.45) * size,
			-size * 0.45,
			random:NextNumber(-0.45, 0.45) * size
		)
		block(
			CFrame.new(center + offset),
			Vector3.new(size * 0.22, size * 0.4, size * 0.22),
			dark,
			parent,
			false
		)
	end
end

local TREE_COLORS = {
	Color3.fromRGB(100, 200, 70),
	Color3.fromRGB(80, 185, 80),
	Color3.fromRGB(130, 215, 70),
	Color3.fromRGB(255, 175, 210), -- cerisier rose
	Color3.fromRGB(150, 110, 230), -- arbre violet
}

local function roundTree(position: Vector3, parent: Instance)
	local height = random:NextInteger(8, 14)
	block(
		CFrame.new(position + Vector3.new(0, height / 2, 0)),
		Vector3.new(3, height, 3),
		Color3.fromRGB(125, 85, 55),
		parent
	)
	-- Surtout du vert, parfois un arbre rose ou violet.
	local roll = random:NextNumber()
	local color = if roll < 0.8
		then TREE_COLORS[random:NextInteger(1, 3)]
		elseif roll < 0.9 then TREE_COLORS[4]
		else TREE_COLORS[5]
	voxelCanopy(position + Vector3.new(0, height + 2, 0), random:NextNumber(10, 14), color, parent)
end

local function bush(position: Vector3, parent: Instance)
	local color = TREE_COLORS[random:NextInteger(1, 3)]
	block(CFrame.new(position + Vector3.new(0, 1.5, 0)), Vector3.new(4, 3, 4), color, parent)
	block(
		CFrame.new(position + Vector3.new(2, 1, 1)),
		Vector3.new(3, 2, 3),
		vary(color, 0.08),
		parent
	)
	block(
		CFrame.new(position + Vector3.new(-1.5, 1, -1.5)),
		Vector3.new(2.5, 2, 2.5),
		vary(color, 0.08),
		parent
	)
end

local function flower(position: Vector3, parent: Instance)
	block(
		CFrame.new(position + Vector3.new(0, 1, 0)),
		Vector3.new(0.4, 2, 0.4),
		Color3.fromRGB(80, 170, 70),
		parent,
		false
	)
	block(
		CFrame.new(position + Vector3.new(0, 2.3, 0)),
		Vector3.new(1.4, 1, 1.4),
		pick(FLOWER_COLORS),
		parent,
		false
	)
end

local function cactus(position: Vector3, parent: Instance)
	local color = Color3.fromRGB(90, 185, 95)
	local height = random:NextInteger(7, 11)
	block(
		CFrame.new(position + Vector3.new(0, height / 2, 0)),
		Vector3.new(3, height, 3),
		color,
		parent
	)
	for _, side in { -1, 1 } do
		if random:NextNumber() < 0.7 then
			local y = random:NextNumber(height * 0.35, height * 0.6)
			block(
				CFrame.new(position + Vector3.new(side * 2.5, y, 0)),
				Vector3.new(2, 2, 2),
				color,
				parent
			)
			block(
				CFrame.new(position + Vector3.new(side * 3.5, y + 2, 0)),
				Vector3.new(2, 4, 2),
				color,
				parent
			)
		end
	end
	block(
		CFrame.new(position + Vector3.new(0, height + 0.6, 0)),
		Vector3.new(1.4, 1.2, 1.4),
		Color3.fromRGB(255, 120, 170),
		parent,
		false
	)
end

local function pine(position: Vector3, parent: Instance)
	block(
		CFrame.new(position + Vector3.new(0, 3, 0)),
		Vector3.new(2, 6, 2),
		Color3.fromRGB(120, 80, 55),
		parent
	)
	for level = 0, 3 do
		local size = 12 - level * 3
		block(
			CFrame.new(position + Vector3.new(0, 6.5 + level * 3, 0)),
			Vector3.new(size, 3, size),
			Color3.fromRGB(60, 140, 100),
			parent
		)
		block(
			CFrame.new(position + Vector3.new(0, 8.2 + level * 3, 0)),
			Vector3.new(size - 1, 0.6, size - 1),
			Color3.fromRGB(250, 252, 255),
			parent
		)
	end
end

local function snowman(position: Vector3, parent: Instance)
	local white = Color3.fromRGB(250, 252, 255)
	block(CFrame.new(position + Vector3.new(0, 2, 0)), Vector3.new(5, 4, 5), white, parent)
	block(CFrame.new(position + Vector3.new(0, 5.5, 0)), Vector3.new(3.6, 3, 3.6), white, parent)
	block(CFrame.new(position + Vector3.new(0, 8.2, 0)), Vector3.new(2.6, 2.4, 2.6), white, parent)
	block(
		CFrame.new(position + Vector3.new(0, 8.2, -1.8)),
		Vector3.new(0.6, 0.6, 1.4),
		Color3.fromRGB(255, 140, 40),
		parent
	)
	block(
		CFrame.new(position + Vector3.new(0, 9.8, 0)),
		Vector3.new(3, 0.6, 3),
		Color3.fromRGB(60, 60, 70),
		parent
	)
end

local function rock(position: Vector3, parent: Instance)
	local color = Color3.fromRGB(150, 150, 160)
	local size = random:NextInteger(3, 6)
	block(
		CFrame.new(position + Vector3.new(0, size / 2, 0)),
		Vector3.new(size * 1.3, size, size),
		vary(color, 0.06),
		parent
	)
	block(
		CFrame.new(position + Vector3.new(size * 0.6, size * 0.3, size * 0.3)),
		Vector3.one * size * 0.6,
		vary(color, 0.06),
		parent
	)
end

local function mushroom(position: Vector3, parent: Instance)
	local height = random:NextInteger(8, 16)
	local stem = height * 0.22
	block(
		CFrame.new(position + Vector3.new(0, height / 2, 0)),
		Vector3.new(stem, height, stem),
		Color3.fromRGB(255, 240, 220),
		parent
	)
	local capColor = pick({
		Color3.fromRGB(240, 70, 100),
		Color3.fromRGB(180, 100, 255),
		Color3.fromRGB(255, 130, 200),
	})
	-- Chapeau en marches (2 étages) avec des taches blanches carrées.
	local capSize = height * 1.1
	block(
		CFrame.new(position + Vector3.new(0, height, 0)),
		Vector3.new(capSize, capSize * 0.22, capSize),
		capColor,
		parent
	)
	block(
		CFrame.new(position + Vector3.new(0, height + capSize * 0.2, 0)),
		Vector3.new(capSize * 0.65, capSize * 0.2, capSize * 0.65),
		capColor,
		parent
	)
	for _ = 1, 4 do
		local offset = Vector3.new(
			random:NextNumber(-0.3, 0.3) * capSize,
			height + capSize * 0.12,
			random:NextNumber(-0.3, 0.3) * capSize
		)
		block(
			CFrame.new(position + offset),
			Vector3.new(capSize * 0.14, capSize * 0.08, capSize * 0.14),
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
	local size = random:NextInteger(5, 10)
	local color = Color3.fromRGB(60, 50, 55)
	block(
		CFrame.new(position + Vector3.new(0, size / 2, 0))
			* CFrame.Angles(0, random:NextNumber(0, 6), 0),
		Vector3.new(size * 1.2, size, size),
		vary(color, 0.05),
		parent
	)
	block(
		CFrame.new(position + Vector3.new(0, size + 0.3, 0)),
		Vector3.new(size * 0.6, 0.6, size * 0.6),
		Color3.fromRGB(255, 120, 40),
		parent,
		false
	).Material =
		Enum.Material.Neon
end

local function lavaPool(position: Vector3, parent: Instance)
	local size = random:NextInteger(10, 20)
	block(
		CFrame.new(position + Vector3.new(0, 0.2, 0)),
		Vector3.new(size + 3, 0.4, size + 3),
		Color3.fromRGB(50, 40, 45),
		parent,
		false
	)
	local pool = block(
		CFrame.new(position + Vector3.new(0, 0.35, 0)),
		Vector3.new(size, 0.4, size),
		Color3.fromRGB(255, 110, 30),
		parent,
		false
	)
	pool.Material = Enum.Material.Neon
	-- Braises qui montent (une mare sur trois, pour rester léger).
	if random:NextNumber() < 0.35 then
		Build.particles(pool, Color3.fromRGB(255, 150, 50), {
			Rate = 3,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(3, 6),
			SpreadAngle = Vector2.new(30, 30),
		})
	end
end

local function cloud(position: Vector3, parent: Instance)
	local white = Color3.fromRGB(255, 255, 255)
	local y = random:NextNumber(2, 5)
	for i = 0, 3 do
		local size = random:NextInteger(4, 7)
		block(
			CFrame.new(
				position
					+ Vector3.new(
						i * 4 - 6,
						y + random:NextNumber(0, 2),
						random:NextNumber(-1.5, 1.5)
					)
			),
			Vector3.new(size + 2, size, size),
			white,
			parent
		)
	end
end

local function goldenTree(position: Vector3, parent: Instance)
	local height = random:NextInteger(9, 13)
	block(
		CFrame.new(position + Vector3.new(0, height / 2, 0)),
		Vector3.new(2.6, height, 2.6),
		Color3.fromRGB(255, 250, 240),
		parent
	)
	voxelCanopy(
		position + Vector3.new(0, height + 2, 0),
		random:NextNumber(10, 13),
		Color3.fromRGB(255, 210, 80),
		parent
	)
end

-- Quels décors dans quelle zone : { constructeur, nombre }.
local DECOR: { [string]: { { builder: Builder, count: number } } } = {
	prairie = {
		{ builder = roundTree, count = 30 },
		{ builder = flower, count = 150 },
		{ builder = bush, count = 30 },
	},
	foret = {
		{ builder = roundTree, count = 120 },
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

-- Couleur du dessus des falaises.
local BORDER_TOPS: { [string]: Color3 } = {
	principal = Color3.fromRGB(110, 200, 80),
	champignons = Color3.fromRGB(255, 150, 210),
	lave = Color3.fromRGB(255, 110, 40),
	vip = Color3.fromRGB(255, 220, 110),
}

-- Couleur des bords du monde (falaises en blocs).
local BORDER_COLORS: { [string]: Color3 } = {
	principal = Color3.fromRGB(140, 105, 75),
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
	local topColor = BORDER_TOPS[world.id] or Color3.fromRGB(110, 200, 80)
	local edge = world.half + 20
	local gates = GameData.getGates(world)
	local GAP = 30 -- demi-largeur du passage dans les falaises
	local function isGateSide(direction: Vector3): boolean
		for _, gate in gates do
			if gate.direction == direction then
				return true
			end
		end
		return false
	end

	-- Falaises en gros blocs, avec un dessus coloré (herbe, neige, lave...).
	local function cliff(base: Vector3, width: number, height: number)
		block(
			CFrame.new(base + Vector3.new(0, height / 2, 0)),
			Vector3.new(width, height, width),
			vary(color, 0.05),
			parent
		).Name =
			"Falaise"
		block(
			CFrame.new(base + Vector3.new(0, height + 1.5, 0)),
			Vector3.new(width + 1, 3, width + 1),
			vary(topColor, 0.05),
			parent
		).Name =
			"Falaise"
	end
	local step = 34
	for along = -world.half - step, world.half + step, step do
		for _, side in { -1, 1 } do
			for _, onX in { true, false } do
				local direction = if onX then Vector3.new(side, 0, 0) else Vector3.new(0, 0, side)
				local width = random:NextNumber(34, 48)
				-- On laisse un trou au milieu du côté qui a un passage.
				if not (isGateSide(direction) and math.abs(along) - width / 2 < GAP + 4) then
					local offset = if onX
						then Vector3.new(side * edge, 0, along)
						else Vector3.new(along, 0, side * edge)
					cliff(world.origin + offset, width, random:NextNumber(30, 80))
				end
			end
		end
	end

	-- Murs invisibles pour ne pas sortir (avec un trou devant chaque passage).
	local wallHeight = 300
	local function invisibleWall(center: Vector3, size: Vector3)
		part({
			Name = "MurInvisible",
			Size = size,
			Position = center + Vector3.new(0, wallHeight / 2, 0),
			Transparency = 1,
		}, parent)
	end
	for _, direction in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		local side = Vector3.new(direction.Z, 0, direction.X) -- axe le long du bord
		local thick = Vector3.new(math.abs(direction.X), 0, math.abs(direction.Z)) * 4
		local center = world.origin + direction * (world.half + 5)
		local fullLength = world.half * 2 + 100
		if isGateSide(direction) then
			local pieceLength = (fullLength / 2) - GAP
			for _, sign in { -1, 1 } do
				invisibleWall(
					center + side * sign * (GAP + pieceLength / 2),
					thick + side * pieceLength + Vector3.new(0, wallHeight, 0)
				)
			end
		else
			invisibleWall(center, thick + side * fullLength + Vector3.new(0, wallHeight, 0))
		end
	end

	-- Chaque passage : un couloir pavé entre deux falaises, une grande arche, et le
	-- portail au bout (construit par PortalSystem).
	for _, gate in gates do
		local direction = gate.direction
		local side = Vector3.new(direction.Z, 0, direction.X)
		local mouth = world.origin + direction * world.half
		-- Sol du couloir.
		part({
			Name = "SolPassage",
			Size = Vector3.new(math.abs(direction.X), 0, math.abs(direction.Z)) * 70
				+ Vector3.new(math.abs(side.X), 0, math.abs(side.Z)) * (GAP * 2 + 6)
				+ Vector3.new(0, GROUND_THICKNESS, 0),
			Position = mouth + direction * 35 - Vector3.new(0, GROUND_THICKNESS / 2, 0),
			Color = vary(color, 0.02),
			Material = Enum.Material.Plastic,
		}, parent)
		-- Falaises des deux côtés du couloir, et une au fond.
		for _, sign in { -1, 1 } do
			for _, depth in { 0, 34, 62 } do
				cliff(
					mouth + direction * (depth + 6) + side * sign * (GAP + 20),
					40,
					random:NextNumber(45, 70)
				)
			end
			invisibleWall(
				mouth + direction * 35 + side * sign * (GAP + 2),
				Vector3.new(math.abs(direction.X), 0, math.abs(direction.Z)) * 70
					+ Vector3.new(math.abs(side.X), 0, math.abs(side.Z)) * 4
					+ Vector3.new(0, wallHeight, 0)
			)
		end
		cliff(mouth + direction * 110, GAP * 2 + 40, 90)
		invisibleWall(
			mouth + direction * 66,
			Vector3.new(math.abs(direction.X), 0, math.abs(direction.Z)) * 4
				+ Vector3.new(math.abs(side.X), 0, math.abs(side.Z)) * (GAP * 2 + 10)
				+ Vector3.new(0, wallHeight, 0)
		)
		-- Grande arche en blocs à l'entrée du passage.
		for _, sign in { -1, 1 } do
			block(
				CFrame.new(mouth + side * sign * (GAP - 3) + Vector3.new(0, 14, 0)),
				Vector3.new(6, 28, 6),
				gate.target.portalColor,
				parent
			)
		end
		block(
			CFrame.new(mouth + Vector3.new(0, 30, 0)),
			Vector3.new(math.abs(side.X), 0, math.abs(side.Z)) * (GAP * 2 + 2)
				+ Vector3.new(math.abs(direction.X), 0, math.abs(direction.Z)) * 7
				+ Vector3.new(0, 5, 0),
			gate.target.portalColor,
			parent
		)
	end

	-- Nuages en blocs dans le ciel.
	for _ = 1, math.floor(world.half / 40) do
		local p = world.origin
			+ Vector3.new(
				random:NextNumber(-world.half, world.half),
				random:NextNumber(110, 170),
				random:NextNumber(-world.half, world.half)
			)
		local m = Instance.new("Model")
		m.Name = "NuageCiel"
		for i = 0, random:NextInteger(3, 5) do
			local size = random:NextNumber(10, 18)
			block(
				CFrame.new(
					p + Vector3.new(i * 9, random:NextNumber(-2, 3), random:NextNumber(-4, 4))
				),
				Vector3.new(size * 1.4, size * 0.7, size),
				Color3.new(1, 1, 1),
				m,
				false
			)
		end
		m.Parent = parent
		Build.float(m, 4)
	end
end

local function buildPlaza(world: GameData.WorldInfo, parent: Instance)
	local radius = if world.id == "principal" then 50 else 32
	-- Place octogonale en dalles (deux carrés tournés de 45°), avec un bord plus foncé.
	for _, angle in { 0, 45 } do
		local rotation = CFrame.Angles(0, math.rad(angle), 0)
		block(
			CFrame.new(world.origin + Vector3.new(0, 0.3, 0)) * rotation,
			Vector3.new(radius * 1.7 + 4, 0.6, radius * 1.7 + 4),
			Color3.fromRGB(200, 175, 140),
			parent
		).Name =
			"BordPlace"
		block(
			CFrame.new(world.origin + Vector3.new(0, 0.5, 0)) * rotation,
			Vector3.new(radius * 1.7, 0.6, radius * 1.7),
			Color3.fromRGB(240, 225, 195),
			parent
		).Name =
			"Place"
	end

	-- Fontaine au centre.
	local stone = Color3.fromRGB(170, 175, 190)
	local o = world.origin
	for _, angle in { 0, 45 } do
		block(
			CFrame.new(o + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, math.rad(angle), 0),
			Vector3.new(16, 2, 16),
			stone,
			parent
		)
	end
	for _, angle in { 0, 45 } do
		local water = block(
			CFrame.new(o + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, math.rad(angle), 0),
			Vector3.new(13, 1.2, 13),
			Color3.fromRGB(90, 190, 255),
			parent,
			false
		)
		water.Material = Enum.Material.Glass
		water.Transparency = 0.15
	end
	block(CFrame.new(o + Vector3.new(0, 4.5, 0)), Vector3.new(3, 5, 3), stone, parent)
	block(CFrame.new(o + Vector3.new(0, 7.3, 0)), Vector3.new(7, 1, 7), stone, parent)
	local spout =
		block(CFrame.new(o + Vector3.new(0, 8.6, 0)), Vector3.new(1.6, 1.6, 1.6), stone, parent)
	Build.particles(spout, Color3.fromRGB(150, 220, 255), {
		Rate = 35,
		Speed = NumberRange.new(9, 12),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -30, 0),
		Lifetime = NumberRange.new(0.7, 1),
	})

	if world.id == "principal" then
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "SpawnCentre"
		spawn.Anchored = true
		spawn.Size = Vector3.new(8, 1, 8)
		spawn.Position = world.origin + Vector3.new(14, 1.2, 14)
		spawn.Material = Enum.Material.Plastic
		spawn.TopSurface = Enum.SurfaceType.Studs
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
	prairie = Color3.fromRGB(240, 225, 190),
	foret = Color3.fromRGB(225, 200, 160),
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
	local color = PATH_COLORS[zone.id] or Color3.fromRGB(235, 215, 170)
	local h, sat, v = color:ToHSV()
	-- Bordure plus foncée, puis le dallage clair par-dessus.
	part({
		Name = "BordChemin",
		Size = Vector3.new(width + 3, 0.3, length + 3),
		CFrame = CFrame.lookAt(mid + Vector3.new(0, 0.1, 0), b + Vector3.new(0, 0.1, 0)),
		Color = Color3.fromHSV(h, sat, v * 0.8),
		CanCollide = false,
		CastShadow = false,
	}, parent)
	part({
		Name = "Chemin",
		Size = Vector3.new(width, 0.3, length + 0.5),
		CFrame = CFrame.lookAt(mid + Vector3.new(0, 0.2, 0), b + Vector3.new(0, 0.2, 0)),
		Color = color,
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
	-- Lumière chaude et douce, ombres légères, couleurs vives : rendu cartoon ensoleillé.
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
