--!strict
-- Construit tous les mondes au démarrage du serveur, uniquement avec des Parts
-- (aucun modèle importé). Style cartoon : couleurs vives, blocs avec les textures du « Stud
-- pack » (shared/TexturePack).
--
-- La Ville des bases est au centre. Une longue route part vers +Z et traverse les 20 mondes,
-- chacun 250 studs de large et 300 de long (voir GameData.Worlds). Les barrières entre les
-- mondes sont construites par GateSystem. La zone VIP est de l'autre côté de la ville (-Z).
-- Entre deux mondes, le sol, les falaises, la route et le décor se mélangent sur une bande,
-- comme entre deux biomes de Minecraft (voir « Transitions entre les mondes »).
--
-- Ordre de construction d'un monde : sol, bords, monuments (avec les étangs creusés), puis
-- collines, décors et détails du sol, chacun sur une place libre (rien ne se superpose).
-- Le monde est le même à chaque partie (graine aléatoire fixe).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local FreeChests = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FreeChests"))
local TexturePack = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TexturePack"))
local Landmarks = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Landmarks"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))
local TownModels = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("TownModels"))
local Nature = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Nature"))
local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local SEED = 2026
local GROUND_THICKNESS = 4

local WorldSystem = {}

local random = Random.new(SEED)
local groundFolder: Folder -- sol et collines : sert à trouver la hauteur du sol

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

-- Matière d'une pièce du décor : texture du « Stud pack V1 » si la matière en a une
-- (herbe, terre, roche, bois), sinon la matière lisse du pack de textures.
local function styled(p: BasePart, material: Enum.Material)
	local variant = TexturePack.VARIANTS[material]
	if variant then
		TexturePack.stud(p, variant)
	else
		p.Material = TexturePack.material(material)
	end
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
	-- Les mondes sont moins larges que longs : même marge sur les côtés que devant/derrière.
	local maxX = math.max(1, math.min(maxDistance, world.halfWidth - (world.half - maxDistance)))
	for _ = 1, 50 do
		local x = r:NextNumber(-maxX, maxX)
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
-- Décors (dessinés dans Modules/Nature)
------------------------------------------------------------------------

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

local lighter, darker = Sculpt.light, Sculpt.dark

-- Quels décors dans quel monde (dessins dans Modules/Nature) : constructeur, nombre, et rayon
-- vu de dessus (pour leur trouver une place libre).
type Decor = { builder: Nature.Builder, count: number, radius: number }
local function decor(builder: Nature.Builder, count: number, radius: number): Decor
	return { builder = builder, count = count, radius = radius }
end

local lollipop: Nature.Builder = function(position, parent)
	Nature.lollipop(position, parent)
end

local DECOR: { [string]: { Decor } } = {
	ville = {
		decor(Nature.oak, 14, 5.8),
		decor(Nature.blossom, 5, 5.8),
		decor(Nature.mound, 5, 6.5),
		decor(Nature.flower, 60, 1.3),
	},
	prairie = {
		decor(Nature.oak, 11, 5.8),
		decor(Nature.blossom, 5, 5.8),
		decor(Nature.mound, 5, 6.5),
		decor(Nature.flower, 70, 1.3),
		decor(Nature.bush, 14, 3),
		decor(Nature.mossRock, 4, 4.2),
	},
	foret = {
		decor(Nature.forestTree, 30, 5.8),
		decor(Nature.pine, 22, 6),
		decor(Nature.mound, 5, 6.5),
		decor(Nature.fern, 24, 3),
		decor(Nature.bush, 8, 3),
		decor(Nature.mossRock, 9, 4.2),
	},
	plage = {
		decor(Nature.palm, 8, 6),
		decor(Nature.beachRock, 9, 4.2),
		decor(Nature.duneGrass, 12, 2.8),
		decor(Nature.parasol, 5, 5),
		decor(Nature.sandCastle, 4, 4.2),
		decor(Nature.beachFlower, 20, 1.3),
	},
	desert = { decor(Nature.cactus, 30, 3.8), decor(Nature.sandRock, 15, 4.6) },
	canyon = { decor(Nature.canyonRock, 32, 5), decor(Nature.cactus, 12, 3.8) },
	neige = {
		decor(Nature.snowPine, 28, 6),
		decor(Nature.snowman, 6, 4),
		decor(Nature.snowRock, 10, 4.2),
	},
	glacier = {
		decor(Nature.iceCrystal, 24, 4),
		decor(Nature.snowman, 4, 4),
		decor(Nature.snowRock, 12, 4.2),
	},
	marais = {
		decor(Nature.reeds, 32, 3),
		decor(Nature.mushroomCluster, 9, 5),
		decor(Nature.willow, 15, 5.8),
		decor(Nature.mossRock, 5, 4.2),
	},
	champignons = {
		decor(Nature.mushroom, 24, 5.8),
		decor(Nature.mushroomCluster, 16, 5),
		decor(Nature.glowFlower, 40, 1.3),
	},
	cristaux = { decor(Nature.crystal, 34, 4), decor(Nature.crystalRock, 14, 4.2) },
	bonbons = {
		decor(lollipop, 14, 4),
		decor(Nature.gumdrop, 14, 3),
		decor(Nature.cupcake, 8, 3.8),
		decor(Nature.donut, 6, 5.4),
		decor(Nature.candyCane, 12, 3.6),
		decor(Nature.candyFlower, 25, 1.3),
	},
	ruines = {
		decor(Nature.brokenColumn, 14, 4.6),
		decor(Nature.mossRock, 12, 4.2),
		decor(Nature.cypress, 14, 3.4),
		decor(Nature.oldBush, 15, 3),
	},
	cendres = {
		decor(Nature.burntTree, 14, 4.6),
		decor(Nature.volcanicRock, 12, 4.4),
		decor(Nature.magmaRock, 12, 4.8),
		decor(Nature.lavaPool, 10, 11),
	},
	volcan = {
		decor(Nature.volcanicRock, 15, 4.4),
		decor(Nature.magmaRock, 15, 4.8),
		decor(Nature.lavaPool, 18, 11),
	},
	etoiles = {
		decor(Nature.crystal, 14, 4),
		decor(Nature.starLamp, 10, 3.5),
		decor(Nature.cloud, 11, 8),
		decor(Nature.starTree, 8, 5.8),
	},
	jungle = {
		decor(Nature.jungleTree, 44, 6.2),
		decor(Nature.palm, 8, 6),
		decor(Nature.bigLeaf, 38, 3.2),
		decor(Nature.flower, 30, 1.3),
	},
	recif = {
		decor(Nature.coral, 26, 3.4),
		decor(Nature.reefRock, 13, 4.2),
		decor(Nature.anemone, 30, 1.6),
	},
	arcenciel = {
		decor(Nature.cloud, 14, 8),
		decor(Nature.flower, 60, 1.3),
		decor(Nature.cottonTree, 13, 5.8),
	},
	neon = { decor(Nature.neonPylon, 22, 3.2), decor(Nature.neonCubes, 14, 4) },
	galaxie = {
		decor(Nature.spaceCrystal, 22, 4),
		decor(Nature.planet, 10, 5.5),
		decor(Nature.meteor, 14, 5),
	},
	vip = {
		decor(Nature.cloud, 16, 8),
		decor(Nature.goldenTree, 14, 5.8),
		decor(Nature.goldFlower, 40, 1.3),
	},
}

-- Collines en blocs selon le monde (couleur du sol un peu plus foncée).
local HILLS: { [string]: number } = {
	neige = 10,
	desert = 8,
	canyon = 10,
	glacier = 8,
	cristaux = 6,
	volcan = 6,
	champignons = 5,
	jungle = 6,
	arcenciel = 5,
}

-- Couleur du dessus des falaises.
local BORDER_TOPS: { [string]: Color3 } = {
	ville = Color3.fromRGB(110, 200, 80),
	prairie = Color3.fromRGB(110, 200, 80),
	foret = Color3.fromRGB(70, 160, 70),
	plage = Color3.fromRGB(250, 230, 160),
	desert = Color3.fromRGB(245, 210, 130),
	canyon = Color3.fromRGB(230, 140, 90),
	neige = Color3.fromRGB(250, 252, 255),
	glacier = Color3.fromRGB(200, 240, 255),
	marais = Color3.fromRGB(90, 130, 70),
	champignons = Color3.fromRGB(255, 150, 210),
	cristaux = Color3.fromRGB(190, 130, 255),
	bonbons = Color3.fromRGB(255, 255, 255),
	ruines = Color3.fromRGB(120, 160, 90),
	cendres = Color3.fromRGB(70, 60, 60),
	volcan = Color3.fromRGB(255, 110, 40),
	etoiles = Color3.fromRGB(200, 180, 255),
	jungle = Color3.fromRGB(60, 150, 60),
	recif = Color3.fromRGB(255, 160, 190),
	arcenciel = Color3.fromRGB(255, 255, 255),
	neon = Color3.fromRGB(0, 255, 220),
	galaxie = Color3.fromRGB(150, 80, 255),
	vip = Color3.fromRGB(255, 220, 110),
}

-- Couleur des bords du monde (falaises en blocs).
local BORDER_COLORS: { [string]: Color3 } = {
	ville = Color3.fromRGB(140, 105, 75),
	prairie = Color3.fromRGB(140, 105, 75),
	foret = Color3.fromRGB(120, 90, 65),
	plage = Color3.fromRGB(200, 170, 120),
	desert = Color3.fromRGB(210, 160, 100),
	canyon = Color3.fromRGB(180, 90, 60),
	neige = Color3.fromRGB(150, 160, 180),
	glacier = Color3.fromRGB(140, 190, 230),
	marais = Color3.fromRGB(90, 80, 60),
	champignons = Color3.fromRGB(170, 120, 200),
	cristaux = Color3.fromRGB(100, 70, 150),
	bonbons = Color3.fromRGB(255, 160, 200),
	ruines = Color3.fromRGB(150, 150, 140),
	cendres = Color3.fromRGB(50, 40, 45),
	volcan = Color3.fromRGB(40, 30, 32),
	etoiles = Color3.fromRGB(60, 50, 110),
	jungle = Color3.fromRGB(100, 75, 50),
	recif = Color3.fromRGB(230, 200, 170),
	arcenciel = Color3.fromRGB(200, 160, 255),
	neon = Color3.fromRGB(30, 25, 50),
	galaxie = Color3.fromRGB(55, 40, 90),
	vip = Color3.fromRGB(255, 255, 255),
}

------------------------------------------------------------------------
-- Places prises : rien ne se superpose
------------------------------------------------------------------------
-- Tout ce qui est posé au sol (monuments, étangs, présentoirs d'œufs, collines, décors,
-- détails du sol) réserve sa place : un rectangle vu de dessus. Ensuite, chaque nouvel objet
-- cherche une place libre. Plus d'arbre dans un monument, de coffre dans un arbre, ni de
-- rocher sur l'eau. Les places sont rangées par cases de 16 studs pour chercher vite.

type Spot = { x0: number, x1: number, z0: number, z1: number }
local CELL = 16
local taken: { [string]: { [number]: { Spot } } } = {} -- monde -> case -> places

local function cellsOf(x0: number, x1: number, z0: number, z1: number, visit: (number) -> boolean?)
	for cx = math.floor(x0 / CELL), math.floor(x1 / CELL) do
		for cz = math.floor(z0 / CELL), math.floor(z1 / CELL) do
			if visit(cx * 100000 + cz) then
				return
			end
		end
	end
end

local function reserveBox(world: GameData.WorldInfo, x0: number, x1: number, z0: number, z1: number)
	local cells = taken[world.id]
	if not cells then
		cells = {}
		taken[world.id] = cells
	end
	local spot: Spot = { x0 = x0, x1 = x1, z0 = z0, z1 = z1 }
	cellsOf(x0, x1, z0, z1, function(key)
		local list = cells[key]
		if list then
			table.insert(list, spot)
		else
			cells[key] = { spot }
		end
		return nil
	end)
end

-- Réserve un rond (vu de dessus) autour d'une position.
function WorldSystem.reserve(world: GameData.WorldInfo, position: Vector3, radius: number)
	reserveBox(
		world,
		position.X - radius,
		position.X + radius,
		position.Z - radius,
		position.Z + radius
	)
end

-- Vrai si rien n'est encore posé dans ce rond.
function WorldSystem.isFree(world: GameData.WorldInfo, position: Vector3, radius: number): boolean
	local cells = taken[world.id]
	if not cells then
		return true
	end
	local px, pz = position.X, position.Z
	local free = true
	cellsOf(px - radius, px + radius, pz - radius, pz + radius, function(key)
		local list = cells[key]
		if list then
			for _, spot in list do
				local dx = math.max(spot.x0 - px, 0, px - spot.x1)
				local dz = math.max(spot.z0 - pz, 0, pz - spot.z1)
				if dx * dx + dz * dz < radius * radius then
					free = false
					return true
				end
			end
		end
		return nil
	end)
	return free
end

-- Réserve la place de toutes les pièces qui touchent le sol sous `root` (monuments...).
local function reserveParts(world: GameData.WorldInfo, root: Instance, padding: number)
	for _, descendant in root:GetDescendants() do
		-- Monument où l'on entre : la place devant sa porte reste libre.
		local front = descendant:GetAttribute("Devant")
		if typeof(front) == "Vector3" then
			WorldSystem.reserve(world, front, 11)
		end
		if descendant:IsA("BasePart") then
			local cf, half = descendant.CFrame, descendant.Size / 2
			local rx, ry, rz = cf.XVector, cf.YVector, cf.ZVector
			-- Demi-taille de la boîte alignée sur les axes qui contient la pièce.
			local ex = math.abs(rx.X) * half.X + math.abs(ry.X) * half.Y + math.abs(rz.X) * half.Z
			local ey = math.abs(rx.Y) * half.X + math.abs(ry.Y) * half.Y + math.abs(rz.Y) * half.Z
			local ez = math.abs(rx.Z) * half.X + math.abs(ry.Z) * half.Y + math.abs(rz.Z) * half.Z
			if cf.Y - ey < 3 then
				local p = cf.Position
				reserveBox(
					world,
					p.X - ex - padding,
					p.X + ex + padding,
					p.Z - ez - padding,
					p.Z + ez + padding
				)
			end
		end
	end
end

-- Une place libre au hasard dans un monde (pas sur la route, pas sur la place de la ville),
-- ou nil s'il n'y en a plus. margin = distance minimale au bord du monde.
local ROAD_CLEARANCE = 18
function WorldSystem.findFreeSpot(
	world: GameData.WorldInfo,
	margin: number,
	radius: number,
	rng: Random?
): Vector3?
	local r = rng or random
	local limitX = world.halfWidth - margin
	local limitZ = world.half - margin
	if limitX <= 0 or limitZ <= 0 then
		return nil
	end
	for _ = 1, 40 do
		local x = r:NextNumber(-limitX, limitX)
		local z = r:NextNumber(-limitZ, limitZ)
		local nearCity = world.index == 0 and math.sqrt(x * x + z * z) < 215 -- place et bases
		if math.abs(x) > ROAD_CLEARANCE + radius and not nearCity then
			local p = world.origin + Vector3.new(x, 0, z)
			if WorldSystem.isFree(world, p, radius) then
				return Vector3.new(p.X, WorldSystem.groundHeight(p.X, p.Z), p.Z)
			end
		end
	end
	return nil
end

-- Un point au hasard dans un monde, pas sur la route ni devant les barrières. Avec un rayon,
-- le point évite aussi tout ce qui est déjà posé (s'il reste de la place).
function WorldSystem.randomOffRoad(
	world: GameData.WorldInfo,
	margin: number,
	rng: Random?,
	radius: number?
): Vector3
	local spot = WorldSystem.findFreeSpot(world, margin, radius or 0, rng)
	if spot then
		return spot
	end
	return WorldSystem.findFreeSpot(world, margin, 0, rng)
		or WorldSystem.randomPoint(world, ROAD_CLEARANCE, world.half - margin, rng)
end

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

-- Motif du sol de chaque monde. Le sol est fait de dalles carrées ; la couleur de chaque
-- dalle dépend du motif. Les détails (touffes, pois, fissures...) sont posés par-dessus.
type GroundStyle = {
	cell: number, -- taille d'une dalle
	pattern: string, -- "damier", "mosaique", "bandes", "losanges"
	second: Color3?, -- 2e couleur du damier
	contrast: number?, -- force des variations de couleur
}

local GROUND_STYLES: { [string]: GroundStyle } = {
	ville = { cell = 50, pattern = "bandes", contrast = 0.06 },
	prairie = { cell = 20, pattern = "damier", second = Color3.fromRGB(95, 190, 75) },
	foret = { cell = 25, pattern = "mosaique", contrast = 0.06 },
	plage = { cell = 15, pattern = "bandes", contrast = 0.04 },
	desert = { cell = 15, pattern = "bandes", contrast = 0.05 },
	canyon = { cell = 25, pattern = "mosaique", contrast = 0.07 },
	neige = { cell = 25, pattern = "mosaique", contrast = 0.03 },
	glacier = { cell = 25, pattern = "losanges", second = Color3.fromRGB(160, 215, 245) },
	marais = { cell = 25, pattern = "mosaique", contrast = 0.07 },
	champignons = { cell = 25, pattern = "mosaique", contrast = 0.05 },
	cristaux = { cell = 25, pattern = "losanges", second = Color3.fromRGB(125, 90, 200) },
	bonbons = { cell = 20, pattern = "damier", second = Color3.fromRGB(255, 250, 252) },
	ruines = { cell = 20, pattern = "mosaique", contrast = 0.06 },
	cendres = { cell = 25, pattern = "mosaique", contrast = 0.05 },
	volcan = { cell = 25, pattern = "mosaique", contrast = 0.05 },
	etoiles = { cell = 25, pattern = "losanges", second = Color3.fromRGB(55, 45, 110) },
	jungle = { cell = 25, pattern = "mosaique", contrast = 0.07 },
	recif = { cell = 15, pattern = "bandes", contrast = 0.05 },
	arcenciel = { cell = 20, pattern = "damier", second = Color3.fromRGB(215, 240, 255) },
	neon = { cell = 20, pattern = "damier", second = Color3.fromRGB(70, 30, 110) },
	galaxie = { cell = 25, pattern = "losanges", second = Color3.fromRGB(95, 60, 160) },
	vip = { cell = 20, pattern = "damier", second = Color3.fromRGB(255, 225, 150) },
}

-- Matières Roblox intégrées (texture d'herbe, de sable, de neige...) : pas d'image à envoyer.
local M = Enum.Material
local GROUND_MATERIALS: { [string]: Enum.Material } = {
	ville = M.Sand,
	prairie = M.Grass,
	foret = M.LeafyGrass,
	plage = M.Sand,
	desert = M.Sand,
	canyon = M.Sandstone,
	neige = M.Snow,
	glacier = M.Glacier,
	marais = M.Mud,
	champignons = M.Grass,
	cristaux = M.Slate,
	bonbons = M.SmoothPlastic,
	ruines = M.Cobblestone,
	cendres = M.Basalt,
	volcan = M.CrackedLava,
	etoiles = M.Pebble,
	jungle = M.LeafyGrass,
	recif = M.Sand,
	arcenciel = M.SmoothPlastic,
	neon = M.DiamondPlate,
	galaxie = M.Slate,
	vip = M.Marble,
}
-- Matière des falaises au bord des mondes.
local CLIFF_MATERIALS: { [string]: Enum.Material } = {
	neige = M.Glacier,
	glacier = M.Glacier,
	bonbons = M.SmoothPlastic,
	arcenciel = M.SmoothPlastic,
	neon = M.Metal,
	cendres = M.Basalt,
	volcan = M.Basalt,
	desert = M.Sandstone,
	canyon = M.Sandstone,
	vip = M.Marble,
}
-- Mondes "bonbon" où la route reste lisse.
local SMOOTH_PATHS: { [string]: boolean } =
	{ bonbons = true, arcenciel = true, neon = true, vip = true }

local function shadeColor(color: Color3, amount: number): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v + amount, 0, 1))
end

------------------------------------------------------------------------
-- Transitions entre les mondes (demande de Nephos du 20/12 : « une transition entre les
-- mondes, genre comme les biomes Minecraft »)
------------------------------------------------------------------------
-- Entre deux mondes de la route, plus de coupure toute droite : la frontière ondule, et sur
-- une bande de chaque côté le sol est fait de petits blocs mélangés (de plus en plus de blocs
-- du voisin en s'approchant de la frontière), les couleurs se rapprochent, les falaises et la
-- route changent de couleur petit à petit, et le décor du voisin déborde un peu. Les deux
-- mondes calculent la même frontière : elle se raccorde parfaitement.
local BLEND = 64 -- largeur du mélange (de 0 % à 100 % du voisin)
local WAVE = 14 -- la frontière ondule de ±14 studs
local BLEND_CELL = 8 -- taille des petits blocs du sol près de la frontière

type BlendSide = { neighbor: GameData.WorldInfo, direction: number } -- direction : +1 ou -1 (Z)
local blendCache: { [string]: { BlendSide } } = {}

-- Les voisins avec qui un monde de la route se mélange (pas la ville ni le Jardin VIP).
local function blendSides(world: GameData.WorldInfo): { BlendSide }
	local cached = blendCache[world.id]
	if cached then
		return cached
	end
	local sides: { BlendSide } = {}
	if world.index >= 1 and not world.vip then
		for _, neighbor in GameData.getNeighbors(world) do
			if neighbor.world.index >= 1 and not neighbor.world.vip then
				table.insert(sides, { neighbor = neighbor.world, direction = neighbor.direction.Z })
			end
		end
	end
	blendCache[world.id] = sides
	return sides
end

-- Nombre entre 0 et 1, toujours le même pour une position (le mélange ne change pas).
local function hash01(x: number, z: number): number
	local n = math.sin(x * 12.9898 + z * 78.233) * 43758.5453
	return n - math.floor(n)
end

-- Part du voisin (0 à 1) en un point (coordonnées du jeu) : 0,5 sur la frontière ondulée,
-- 0 à BLEND/2 de là dans le monde, 1 à BLEND/2 de l'autre côté.
local function neighborShare(
	world: GameData.WorldInfo,
	side: BlendSide,
	x: number,
	z: number
): number
	local edgeZ = world.origin.Z + side.direction * world.half
	local seed = math.min(world.index, side.neighbor.index) * 1.37
	local wave = (math.sin(x * 0.045 + seed) * 0.6 + math.sin(x * 0.11 + seed * 2.3) * 0.4) * WAVE
	local past = (z - (edgeZ + wave)) * side.direction
	return math.clamp(0.5 + past / BLEND, 0, 1)
end

-- Le voisin qui déborde le plus en ce point (coordonnées du jeu), et sa part (0 à 1).
local function strongestNeighbor(
	world: GameData.WorldInfo,
	x: number,
	z: number
): (GameData.WorldInfo?, number)
	local best: GameData.WorldInfo? = nil
	local bestShare = 0
	for _, side in blendSides(world) do
		local share = neighborShare(world, side, x, z)
		if share > bestShare then
			best, bestShare = side.neighbor, share
		end
	end
	return best, bestShare
end

local function groundStyle(world: GameData.WorldInfo): GroundStyle
	return GROUND_STYLES[world.zones[1].id]
		or { cell = 50, pattern = "bandes", contrast = 0.03 } :: GroundStyle
end

-- Couleur d'un petit bloc du sol du monde voisin (avec son motif : damier, losanges...).
local function neighborBlockColor(neighbor: GameData.WorldInfo, x: number, z: number): Color3
	local style = groundStyle(neighbor)
	local base = neighbor.zones[1].groundColor
	local roll = hash01(z * 0.37, x * 0.61)
	local second = style.second
	if second and (style.pattern == "damier" or style.pattern == "losanges") and roll < 0.5 then
		return second
	end
	return shadeColor(base, (roll - 0.5) * (style.contrast or 0.04) * 3)
end

local function buildGround(world: GameData.WorldInfo, parent: Instance)
	local groundZone = world.zones[1]
	local style = groundStyle(world)
	-- La taille des dalles est ajustée pour tomber pile sur le bord du monde : sinon le sol
	-- dépasse chez le voisin et les deux sols se chevauchent (bords en dents de scie).
	-- Les mondes de la route sont moins larges que longs : un compte en X, un autre en Z.
	local countX = math.max(1, math.floor(world.halfWidth * 2 / style.cell + 0.5))
	local countZ = math.max(1, math.floor(world.half * 2 / style.cell + 0.5))
	local cellX = world.halfWidth * 2 / countX
	local cellZ = world.half * 2 / countZ
	local base = groundZone.groundColor
	local second = style.second or base
	-- Un peu plus de contraste entre les dalles : le sol ne fait plus une grande plaque unie.
	local contrast = (style.contrast or 0.04) * 1.6
	local material = GROUND_MATERIALS[groundZone.id] or M.Grass
	local sides = blendSides(world)

	local function tile(
		x: number,
		z: number,
		sizeX: number,
		sizeZ: number,
		color: Color3,
		mat: Enum.Material
	)
		part({
			Name = "Sol",
			Size = Vector3.new(sizeX, GROUND_THICKNESS, sizeZ),
			Position = world.origin + Vector3.new(x, -GROUND_THICKNESS / 2, z),
			Color = color,
			Material = mat,
		}, parent)
	end

	for ix = 0, countX - 1 do
		local runFrom: number?, runTo: number = nil, 0 -- bande en cours (voir plus bas)
		for iz = 0, countZ - 1 do
			local x = -world.halfWidth + (ix + 0.5) * cellX
			local z = -world.half + (iz + 0.5) * cellZ
			local color
			if style.pattern == "damier" then
				color = if (ix + iz) % 2 == 0 then base else second
			elseif style.pattern == "losanges" then
				-- Damier en diagonale : on dirait des losanges vus de loin.
				color = if math.floor((ix + iz) / 2) % 2 == 0
						and math.floor((ix - iz + 100) / 2) % 2 == 0
					then second
					else base
			elseif style.pattern == "bandes" then
				color = shadeColor(base, if ix % 2 == 0 then contrast else -contrast * 0.6)
			else
				color = shadeColor(base, random:NextNumber(-contrast, contrast))
			end
			-- Près d'un monde voisin : la dalle est coupée en petits blocs mélangés.
			local near = false
			for _, side in sides do
				if math.abs(side.direction * world.half - z) < BLEND / 2 + WAVE + cellZ / 2 then
					near = true
				end
			end
			if not near then
				if style.pattern == "bandes" then
					-- Bandes de sable : les dalles de la même bande se suivent et ont la même
					-- couleur, une seule longue pièce suffit (moins de pièces dans le jeu).
					runFrom = runFrom or z - cellZ / 2
					runTo = z + cellZ / 2
				else
					tile(x, z, cellX, cellZ, color, material)
				end
				continue
			end
			local subX = math.max(1, math.floor(cellX / BLEND_CELL + 0.5))
			local subZ = math.max(1, math.floor(cellZ / BLEND_CELL + 0.5))
			local sizeX, sizeZ = cellX / subX, cellZ / subZ
			-- Dalle encore loin de la frontière ondulée (rien du voisin) : une seule pièce,
			-- pas de petits blocs (moins de pièces dans le jeu).
			local touched = false
			for jx = 0, subX - 1 do
				for jz = 0, subZ - 1 do
					local gx = world.origin.X + x - cellX / 2 + (jx + 0.5) * sizeX
					local gz = world.origin.Z + z - cellZ / 2 + (jz + 0.5) * sizeZ
					local _, share = strongestNeighbor(world, gx, gz)
					if share > 0 then
						touched = true
					end
				end
			end
			if not touched then
				tile(x, z, cellX, cellZ, color, material)
				continue
			end
			for jx = 0, subX - 1 do
				for jz = 0, subZ - 1 do
					local px = x - cellX / 2 + (jx + 0.5) * sizeX
					local pz = z - cellZ / 2 + (jz + 0.5) * sizeZ
					local gx, gz = world.origin.X + px, world.origin.Z + pz
					local neighbor, share = strongestNeighbor(world, gx, gz)
					local blockColor, blockMaterial = color, material
					if neighbor and share > 0 then
						local other = neighborBlockColor(neighbor, gx, gz)
						if hash01(gx, gz) < share then
							-- Un bloc du monde voisin (sa couleur et sa matière).
							blockColor = other:Lerp(color, 0.2 * (1 - share))
							blockMaterial = GROUND_MATERIALS[neighbor.zones[1].id] or M.Grass
						else
							-- Un bloc d'ici, un peu teinté par le voisin.
							blockColor = color:Lerp(other, 0.45 * share)
						end
					end
					tile(px, pz, sizeX, sizeZ, blockColor, blockMaterial)
				end
			end
		end
		if runFrom then
			local x = -world.halfWidth + (ix + 0.5) * cellX
			local color = shadeColor(base, if ix % 2 == 0 then contrast else -contrast * 0.6)
			tile(x, (runFrom + runTo) / 2, cellX, runTo - runFrom, color, material)
		end
	end
end

local function buildBorder(world: GameData.WorldInfo, parent: Instance): Part
	local color = BORDER_COLORS[world.id] or Color3.fromRGB(150, 150, 160)
	local topColor = BORDER_TOPS[world.id] or Color3.fromRGB(110, 200, 80)
	local neighbors = GameData.getNeighbors(world)
	-- Grande dalle sous tout le monde et ses falaises : plus aucun trou sur les côtés. Elle
	-- déborde chez le voisin : un monde sur deux la pose 0,05 plus bas, sinon les deux dalles
	-- sont à la même hauteur et clignotent.
	local sunk = if (table.find(GameData.Worlds, world) or 0) % 2 == 0 then 0.05 else 0
	local underground = part({
		Name = "SousSol",
		Size = Vector3.new(world.halfWidth * 2 + 140 - sunk * 4, 4, world.half * 2 + 140),
		Position = world.origin + Vector3.new(0, -GROUND_THICKNESS - 1.5 - sunk, 0),
		Color = color,
		Material = CLIFF_MATERIALS[world.id] or M.Rock,
	}, parent)

	-- Demi-largeur du passage vers le voisin de ce côté (0 = pas de voisin, mur plein).
	local function gapOn(direction: Vector3): number
		for _, neighbor in neighbors do
			if neighbor.direction == direction then
				return math.min(world.halfWidth, neighbor.world.halfWidth)
			end
		end
		return 0
	end
	-- Voisin aussi large ou plus large de ce côté : les falaises et les murs des côtés
	-- s'arrêtent à la frontière, les siens prennent la suite. (Contrôle du 21/12 : avant, les
	-- falaises des deux mondes étaient en double sur 60 studs, l'une dans l'autre.)
	local function continuesOn(direction: Vector3): boolean
		for _, neighbor in neighbors do
			if neighbor.direction == direction then
				return neighbor.world.halfWidth >= world.halfWidth
			end
		end
		return false
	end

	-- Falaises en gros blocs, avec un dessus coloré (herbe, neige, lave...).
	-- Demande de Nephos du 15/12 : des textures comme les props en blocs de sa capture. Sur la
	-- face tournée vers le monde : des carrés de terre plus clairs ou plus foncés, et l'herbe
	-- (ou la neige...) qui coule un peu sur le bord.
	type CliffLook = {
		rock: Color3,
		top: Color3,
		rockMaterial: Enum.Material,
		topMaterial: Enum.Material,
	}
	local ownLook: CliffLook = {
		rock = color,
		top = topColor,
		rockMaterial = CLIFF_MATERIALS[world.id] or M.Rock,
		topMaterial = GROUND_MATERIALS[world.id] or M.Grass,
	}
	-- Près d'un monde voisin, les falaises prennent petit à petit ses couleurs (transition).
	local function lookAt(position: Vector3): CliffLook
		local neighbor, share = strongestNeighbor(world, position.X, position.Z)
		if not neighbor or share <= 0 then
			return ownLook
		end
		local id = neighbor.zones[1].id
		local mix = share * share * (3 - 2 * share) -- mélange doux
		return {
			rock = color:Lerp(BORDER_COLORS[id] or color, mix),
			top = topColor:Lerp(BORDER_TOPS[id] or topColor, mix),
			rockMaterial = if share >= 0.5
				then CLIFF_MATERIALS[id] or M.Rock
				else ownLook.rockMaterial,
			topMaterial = if share >= 0.5
				then GROUND_MATERIALS[id] or M.Grass
				else ownLook.topMaterial,
		}
	end

	-- Relief d'une falaise, sur la face tournée vers le monde : deux contreforts plus bas avec
	-- leur propre tapis d'herbe (ou de neige...), une bande de roche plus foncée et des pans
	-- d'herbe qui débordent du sommet.
	local function cliffDetails(
		base: Vector3,
		width: number,
		height: number,
		inward: Vector3,
		look: CliffLook
	)
		local face = CFrame.lookAt(base + inward * (width / 2), base + inward * (width / 2 + 1))
		local folder = Instance.new("Model")
		folder.Name = "DetailsFalaise"
		local band = block(
			face * CFrame.new(0, height * random:NextNumber(0.5, 0.64), 0),
			Vector3.new(width - 2, random:NextNumber(3, 5), 0.9),
			darker(look.rock, 0.16),
			folder,
			false
		)
		band.CastShadow = false
		styled(band, look.rockMaterial)
		local side = if random:NextNumber() < 0.5 then -1 else 1
		for i = 0, 1 do
			-- Un grand contrefort d'un côté, un petit de l'autre. Chacun a sa profondeur : leurs
			-- faces ne sont jamais au même niveau.
			local w = random:NextNumber(9, 13) - i * 2
			local h = height * random:NextNumber(0.3, 0.42) * (1 - i * 0.45)
			-- Les falaises sont calées au quart de stud, leurs contreforts entre deux.
			local out = 3.625 - i * 1.31 + random:NextInteger(0, 2) * 0.25
			local x = side * (if i == 0 then 1 else -1) * width * random:NextNumber(0.18, 0.28)
			local step = block(
				face * CFrame.new(x, h / 2, -out / 2 + 0.5),
				Vector3.new(w, h, out + 1),
				if i == 0 then lighter(look.rock, 0.1) else darker(look.rock, 0.1),
				folder
			)
			styled(step, look.rockMaterial)
			local top = block(
				face * CFrame.new(x, h + 0.55, -out / 2 + 0.3),
				Vector3.new(w + 0.9, 1.5, out + 1.5),
				vary(look.top, 0.04),
				folder
			)
			styled(top, look.topMaterial)
		end
		-- Pans d'herbe (ou de neige, de lave...) qui débordent du sommet, un large et un étroit.
		local kit = Sculpt.new(folder, face, 1, { shadows = false })
		for i = -1, 1, 2 do
			local h = random:NextNumber(5, 9) + i
			local drip = kit:box(
				if i == 1 then lighter(look.top, 0.08) else darker(look.top, 0.06),
				(if i == 1 then random:NextNumber(4, 6) else random:NextNumber(8, 12)),
				h,
				1.5 + i * 0.1,
				CFrame.new(i * width * 0.25 + random:NextNumber(-3, 3), height + 2.2 - h / 2, -0.1)
			)
			styled(drip, look.topMaterial)
		end
		folder.Parent = parent
	end

	local function cliff(base: Vector3, width: number, height: number, inward: Vector3?)
		local look = lookAt(base)
		local rockPart = block(
			CFrame.new(base + Vector3.new(0, height / 2, 0)),
			Vector3.new(width, height, width),
			vary(look.rock, 0.05),
			parent
		)
		rockPart.Name = "Falaise"
		styled(rockPart, look.rockMaterial)
		local topPart = block(
			CFrame.new(base + Vector3.new(0, height + 1.5, 0)),
			Vector3.new(width + 1, 3, width + 1),
			vary(look.top, 0.05),
			parent
		)
		topPart.Name = "Falaise"
		styled(topPart, look.topMaterial)
		if inward then
			cliffDetails(base, width, height, inward, look)
		end
	end

	local wallHeight = 300
	local function invisibleWall(center: Vector3, size: Vector3)
		part({
			Name = "MurInvisible",
			Size = size,
			Position = center + Vector3.new(0, wallHeight / 2, 0),
			Transparency = 1,
		}, parent)
	end

	local step = 34
	for _, direction in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		local side = Vector3.new(math.abs(direction.Z), 0, math.abs(direction.X)) -- le long du bord
		local frontBack = direction.Z ~= 0 -- bord avant/arrière (il s'étend le long de X)
		local reach = if frontBack then world.halfWidth else world.half -- demi-longueur du bord
		local depth = if frontBack then world.half else world.halfWidth -- du centre au bord
		local gap = gapOn(direction)
		if gap < reach then
			-- Les falaises mordent un peu sur le sol (pas de fente entre le sol et la falaise).
			local edge = depth + 14
			local from, to = -reach - step, reach + step
			local wallFrom, wallTo = -reach - 50, reach + 50
			if not frontBack then
				if continuesOn(-Vector3.zAxis) then
					from, wallFrom = -reach, -reach
				end
				if continuesOn(Vector3.zAxis) then
					to, wallTo = reach, reach
				end
			end
			-- Falaises (sauf devant le passage vers le monde voisin). Une étroite, une large, et
			-- jamais deux hauteurs égales à la suite : les faces de deux falaises voisines ne
			-- tombent jamais au même endroit (sinon elles clignotent). Un monde sur deux commence
			-- par une large, pour la même raison à la frontière.
			local wide = sunk > 0
			local lastHeight = 0
			for along = from, to, step do
				local width = if wide
					then random:NextInteger(86, 96) / 2
					else random:NextInteger(72, 82) / 2
				local height = random:NextNumber(30, 80)
				if math.abs(height - lastHeight) < 1 then
					height = lastHeight + 1
				end
				wide = not wide
				lastHeight = height
				if math.abs(along) - width / 2 >= gap - 4 or gap == 0 then
					cliff(world.origin + direction * edge + side * along, width, height, -direction)
				end
			end
			-- Murs invisibles pour ne pas sortir.
			local thick = Vector3.new(math.abs(direction.X), 0, math.abs(direction.Z)) * 4
			local center = world.origin + direction * (depth + 5)
			if gap == 0 then
				invisibleWall(
					center + side * ((wallFrom + wallTo) / 2),
					thick + side * (wallTo - wallFrom) + Vector3.new(0, wallHeight, 0)
				)
			else
				local pieceLength = (wallTo - wallFrom) / 2 - gap
				for _, sign in { -1, 1 } do
					invisibleWall(
						center + side * sign * (gap + pieceLength / 2),
						thick + side * pieceLength + Vector3.new(0, wallHeight, 0)
					)
				end
			end
		end
	end

	return underground
end

-- Collines rondes et lisses : une très grosse boule presque toute enterrée, dont on ne voit
-- que le dessus (couleur du sol un peu plus foncée). On peut marcher dessus.
local function buildHills(world: GameData.WorldInfo, parent: Instance)
	local zone = world.zones[1]
	local hills = HILLS[zone.id]
	if not hills then
		return
	end
	local h, s, v = zone.groundColor:ToHSV()
	local color = Color3.fromHSV(h, s, math.clamp(v - 0.06, 0, 1))
	local count = math.floor(hills * world.halfWidth * world.half / 150 ^ 2 + 0.5)
	for _ = 1, count do
		local diameter = random:NextNumber(50, 90)
		local height = random:NextNumber(5, 10)
		local footprint = math.sqrt((diameter / 2) ^ 2 - (diameter / 2 - height) ^ 2)
		local p = WorldSystem.findFreeSpot(world, 20 + footprint, footprint)
		if p then
			local hill = part({
				Name = "Colline",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * diameter,
				Position = Vector3.new(p.X, height - diameter / 2, p.Z),
				Color = color,
			}, parent)
			Build.gloss(hill, 0.04)
			WorldSystem.reserve(world, p, footprint)
		end
	end
end

-- Creuse un trou carré dans les dalles du sol (pour un étang) : chaque dalle touchée est
-- remplacée par les morceaux qui restent autour du trou.
local function cutHole(tiles: { BasePart }, center: Vector3, half: number): { BasePart }
	local kept: { BasePart } = {}
	for _, tile in tiles do
		-- Le trou du sous-sol est un peu plus grand que celui du sol : leurs parois ne sont
		-- pas au même endroit (elles clignotaient autour des étangs).
		local grow = if tile.Name == "SousSol" then 0.1 else 0
		local hx0, hx1 = center.X - half - grow, center.X + half + grow
		local hz0, hz1 = center.Z - half - grow, center.Z + half + grow
		local p, size = tile.Position, tile.Size
		local x0, x1 = p.X - size.X / 2, p.X + size.X / 2
		local z0, z1 = p.Z - size.Z / 2, p.Z + size.Z / 2
		local ix0, ix1 = math.max(x0, hx0), math.min(x1, hx1)
		local iz0, iz1 = math.max(z0, hz0), math.min(z1, hz1)
		if ix0 >= ix1 or iz0 >= iz1 then
			table.insert(kept, tile)
			continue
		end
		local pieces = {
			{ x0, ix0, z0, z1 }, -- à gauche du trou
			{ ix1, x1, z0, z1 }, -- à droite
			{ ix0, ix1, z0, iz0 }, -- devant
			{ ix0, ix1, iz1, z1 }, -- derrière
		}
		for _, piece in pieces do
			local w, d = piece[2] - piece[1], piece[4] - piece[3]
			if w > 0.05 and d > 0.05 then
				local copy = tile:Clone()
				copy.Size = Vector3.new(w, size.Y, d)
				copy.Position =
					Vector3.new((piece[1] + piece[2]) / 2, p.Y, (piece[3] + piece[4]) / 2)
				copy.Parent = tile.Parent
				table.insert(kept, copy)
			end
		end
		tile:Destroy()
	end
	return kept
end

-- Les présentoirs d'œufs (construits plus tard par EggSystem) gardent leur place.
local function reserveEggStands(world: GameData.WorldInfo)
	for _, egg in GameData.Eggs do
		if egg.world == world.id then
			local stand = GameData.getEggStand(egg)
			if stand then
				WorldSystem.reserve(world, stand.Position, 9)
			end
		end
	end
	-- Temple de Midas (TempleSystem), dans la pyramide du Red Canyon : l'autel des coffres
	-- devant l'entrée (la pyramide est un monument, sa place est déjà prise).
	if world.index == GameData.TEMPLE_WORLD then
		WorldSystem.reserve(world, GameData.getTemplePosition() + GameData.TEMPLE_ALTAR, 9)
	end
	-- Coffres gratuits (FreeChestSystem) : leur place aussi.
	for _, info in FreeChests.List do
		local zone = GameData.getZoneAt(info.position)
		if zone == world then
			-- Large : les étiquettes des coffres du monde cachaient le panneau (test du 19/12).
			WorldSystem.reserve(world, info.position, 16)
		end
	end
end

local function buildPlaza(world: GameData.WorldInfo, parent: Instance)
	if world.index ~= 0 then
		return
	end
	local radius = 65
	-- Place octogonale en dalles (deux carrés tournés de 45°), avec un bord plus foncé.
	-- Le carré tourné est un poil plus haut : deux dessus au même niveau clignotent
	-- (« texture buggée » de la liste de Nephos du 15/12).
	for _, angle in { 0, 45 } do
		local rotation = CFrame.Angles(0, math.rad(angle), 0)
		local lift = angle * 0.0006
		block(
			CFrame.new(world.origin + Vector3.new(0, 0.3 + lift, 0)) * rotation,
			Vector3.new(radius * 1.7 + 4, 0.6, radius * 1.7 + 4),
			Color3.fromRGB(215, 150, 90),
			parent
		).Name =
			"BordPlace"
		block(
			CFrame.new(world.origin + Vector3.new(0, 0.5 + lift, 0)) * rotation,
			Vector3.new(radius * 1.7, 0.6, radius * 1.7),
			Color3.fromRGB(255, 215, 150),
			parent
		).Name =
			"Place"
	end

	-- Fontaine au centre.
	TownModels.fountain(world.origin, parent)
	TownModels.plaza(world.origin, 0.86, parent)

	do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "SpawnCentre"
		spawn.Anchored = true
		spawn.Size = Vector3.new(8, 1, 8)
		spawn.Position = world.origin + Vector3.new(14, 1.2, 14)
		spawn.Material = Enum.Material.SmoothPlastic
		spawn.TopSurface = Enum.SurfaceType.Smooth
		spawn.Color = Color3.fromRGB(120, 200, 255)
		-- Invisible (Nephos, 21/12 : « une plaque bleue près de la fontaine qui sert à rien ») :
		-- on apparaît toujours ici, mais on ne voit plus la plaque.
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.CastShadow = false
		spawn.Duration = 0 -- pas de bouclier
		spawn.Parent = parent
	end
end

-- Petits détails posés sur le sol (sans collision) pour qu'il ait l'air plus riche.
local function flat(
	position: Vector3,
	size: Vector3,
	color: Color3,
	parent: Instance,
	neon: boolean?
): Part
	local p = part({
		Name = "Detail",
		Size = size,
		-- Hauteur un peu aléatoire : deux taches qui se chevauchent ne clignotent plus.
		CFrame = CFrame.new(
			position + Vector3.new(0, size.Y / 2 + random:NextNumber(0.1, 0.16), 0)
		) * CFrame.Angles(0, random:NextNumber(0, math.pi), 0),
		Color = color,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	}, parent)
	if neon then
		p.Material = Enum.Material.Neon
	end
	return p
end

local function disc(
	position: Vector3,
	diameter: number,
	color: Color3,
	parent: Instance,
	neon: boolean?
): Part
	local p = part({
		Name = "Detail",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.12, diameter, diameter),
		CFrame = CFrame.new(position + Vector3.new(0, random:NextNumber(0.18, 0.24), 0))
			* CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	}, parent)
	if neon then
		p.Material = Enum.Material.Neon
	end
	return p
end

-- Touffe d'herbe : deux brins arrondis en éventail.
local function tuft(position: Vector3, color: Color3, parent: Instance)
	local kit = Sculpt.new(
		parent,
		CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, math.pi), 0),
		random:NextNumber(0.9, 1.3),
		{ shadows = false }
	)
	for i = -1, 1, 2 do
		kit:oval(
			if i == 1 then lighter(color, 0.12) else color,
			0.5,
			1.5 + i * 0.25,
			0.3,
			Sculpt.at(i * 0.26, 0.55, i * 0.08, 0, 0, i * -22),
			{ name = "Detail" }
		)
	end
end

local function buildGroundDetails(world: GameData.WorldInfo, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "DetailsSol"
	folder.Parent = parent
	local id = world.id
	local ground = world.zones[1].groundColor
	-- Une place libre pour un détail de ce rayon (réservée tout de suite), ou nil.
	local function spot(radius: number): Vector3?
		local p = WorldSystem.findFreeSpot(world, 8, radius)
		if p then
			WorldSystem.reserve(world, p, radius)
		end
		return p
	end
	local function scatter(count: number, radius: number, make: (Vector3) -> ())
		for _ = 1, count do
			local p = spot(radius)
			if p then
				make(p)
			end
		end
	end
	if id == "prairie" or id == "foret" or id == "marais" or id == "ruines" then
		scatter(140, 0.8, function(p)
			tuft(p, shadeColor(ground, -0.12), folder)
		end)
	end
	if id == "plage" or id == "desert" then
		-- Ondulations du sable.
		scatter(60, 7, function(p)
			flat(
				p,
				Vector3.new(random:NextNumber(6, 14), 0.1, 0.6),
				shadeColor(ground, 0.06),
				folder
			)
		end)
	end
	if id == "plage" then
		scatter(25, 1, function(p)
			disc(
				p,
				random:NextNumber(1, 1.8),
				pick({
					Color3.fromRGB(255, 190, 200),
					Color3.fromRGB(255, 255, 255),
					Color3.fromRGB(255, 160, 120),
				}),
				folder
			)
		end)
	end
	if id == "canyon" or id == "ruines" then
		-- Fissures.
		scatter(40, 5, function(p)
			flat(
				p,
				Vector3.new(random:NextNumber(4, 10), 0.1, 0.4),
				shadeColor(ground, -0.2),
				folder
			)
		end)
	end
	if id == "neige" or id == "glacier" then
		scatter(60, 0.5, function(p)
			disc(p, random:NextNumber(0.4, 0.8), Color3.fromRGB(220, 245, 255), folder, true)
		end)
	end
	if id == "marais" then
		scatter(15, 6, function(p)
			local puddle = disc(p, random:NextNumber(6, 12), Color3.fromRGB(80, 140, 120), folder)
			puddle.Material = Enum.Material.Glass
			puddle.Transparency = 0.2
		end)
	end
	if id == "champignons" or id == "bonbons" then
		-- Gros pois de couleur, comme du papier de bonbon.
		scatter(50, 3, function(p)
			disc(
				p,
				random:NextNumber(3, 6),
				pick({
					Color3.fromRGB(255, 255, 255),
					shadeColor(ground, 0.12),
					Color3.fromRGB(255, 220, 120),
				}),
				folder
			)
		end)
	end
	if id == "cristaux" or id == "etoiles" or id == "galaxie" or id == "neon" then
		scatter(70, 0.5, function(p)
			disc(
				p,
				random:NextNumber(0.4, 1),
				pick({
					Color3.fromRGB(255, 255, 255),
					Color3.fromRGB(255, 230, 120),
					Color3.fromRGB(190, 160, 255),
				}),
				folder,
				true
			)
		end)
	end
	if id == "cendres" or id == "volcan" then
		-- Fissures de lave qui brillent.
		scatter(if id == "volcan" then 60 else 30, 6, function(p)
			flat(
				p,
				Vector3.new(random:NextNumber(4, 12), 0.1, 0.5),
				Color3.fromRGB(255, 110, 30),
				folder,
				true
			)
		end)
	end
	if id == "vip" or id == "ville" then
		scatter(30, 0.5, function(p)
			disc(p, random:NextNumber(0.5, 1), Color3.fromRGB(255, 235, 150), folder, true)
		end)
	end
end

-- Plus de décor dans les grands mondes (les nombres sont prévus pour 300 x 300).
local function decorScale(world: GameData.WorldInfo): number
	return if world.index == 0 then 1 else world.halfWidth * world.half / 150 ^ 2
end

local function buildDecor(world: GameData.WorldInfo, parent: Instance)
	local list = DECOR[world.id]
	if list then
		local scale = decorScale(world)
		for _, entry in list do
			local radius = entry.radius
			for _ = 1, math.floor(entry.count * scale) do
				local p = WorldSystem.findFreeSpot(world, 20, radius)
				if p then
					-- Transition : près d'un monde voisin, le décor d'ici se fait plus rare...
					local _, share = strongestNeighbor(world, p.X, p.Z)
					if random:NextNumber() >= share then
						WorldSystem.reserve(world, p, radius)
						entry.builder(p, parent)
					end
				end
			end
		end
	end
	-- ... et celui du voisin déborde un peu chez nous (des sapins qui arrivent dans la neige,
	-- des cactus au bord de la plage...), de plus en plus près de la frontière.
	local depth = BLEND / 2 + WAVE
	for _, side in blendSides(world) do
		local otherList = DECOR[side.neighbor.id]
		if otherList then
			-- Nombre d'essais : deux fois la part du décor du voisin qui tiendrait dans la bande.
			local bandPart = 2 * depth / (side.neighbor.half * 2)
			for _, entry in otherList do
				local radius = entry.radius
				local tries = math.floor(entry.count * decorScale(side.neighbor) * bandPart + 0.5)
				for _ = 1, tries do
					local limitX = world.halfWidth - 20
					local x = random:NextNumber(-limitX, limitX)
					local z = side.direction * (world.half - random:NextNumber(4, depth))
					local p = world.origin + Vector3.new(x, 0, z)
					local _, there = strongestNeighbor(world, p.X, p.Z)
					if
						math.abs(x) > ROAD_CLEARANCE + radius
						and random:NextNumber() < there * 1.6
						and WorldSystem.isFree(world, p, radius)
					then
						local spot = Vector3.new(p.X, WorldSystem.groundHeight(p.X, p.Z), p.Z)
						WorldSystem.reserve(world, spot, radius)
						entry.builder(spot, parent)
					end
				end
			end
		end
	end
end

-- Gros nuages cartoon dans le ciel (liste du 15/12 : « jeu plus cartoon »). Des boules
-- blanches collées, qui flottent doucement. Pas dans les mondes sombres ou de l'espace.
local NO_SKY_CLOUDS: { [string]: boolean } =
	{ etoiles = true, galaxie = true, neon = true, volcan = true, cendres = true }
local function skyClouds(world: GameData.WorldInfo, parent: Instance)
	if NO_SKY_CLOUDS[world.id] then
		return
	end
	local count = if world.index == 0 then 6 else 4
	for _ = 1, count do
		local model = Instance.new("Model")
		model.Name = "Nuage"
		local center = world.origin
			+ Vector3.new(
				random:NextNumber(-world.halfWidth, world.halfWidth),
				random:NextNumber(70, 100),
				random:NextNumber(-world.half, world.half)
			)
		local size = random:NextNumber(14, 22)
		-- Gros flocons blancs, dessous un peu bleuté : le nuage a du volume.
		local kit = Sculpt.new(model, CFrame.new(center), size, { shadows = false, smooth = true })
		local shade = Color3.fromRGB(222, 235, 252)
		for _, puff in
			{
				{ 0, 0.3, 0, 1.35, 1.1 },
				{ -0.85, 0.08, 0.1, 1.05, 0.85 },
				{ 0.9, 0.12, -0.1, 1.1, 0.9 },
				{ -1.6, -0.12, 0, 0.8, 0.6 },
				{ 1.65, -0.12, 0.1, 0.85, 0.62 },
				{ 0.35, 0.62, 0.15, 0.85, 0.75 },
			}
		do
			kit:oval(
				Color3.new(1, 1, 1),
				puff[4],
				puff[5],
				puff[4] * 0.9,
				CFrame.new(puff[1], puff[2], puff[3])
			)
		end
		kit:oval(shade, 3.5, 0.5, 1.1, CFrame.new(0, -0.24, 0))
		model.Parent = parent
		Build.float(model, random:NextNumber(1.5, 3))
	end
end

-- La route : une grande allée pavée qui traverse tous les mondes, plus un anneau autour
-- de la place de la ville. Couleur selon le monde.
local PATH_COLORS: { [string]: Color3 } = {
	ville = Color3.fromRGB(255, 225, 170),
	foret = Color3.fromRGB(225, 200, 160),
	plage = Color3.fromRGB(255, 245, 215),
	desert = Color3.fromRGB(230, 195, 135),
	canyon = Color3.fromRGB(240, 190, 150),
	neige = Color3.fromRGB(200, 215, 235),
	glacier = Color3.fromRGB(230, 245, 255),
	marais = Color3.fromRGB(160, 140, 100),
	champignons = Color3.fromRGB(220, 170, 200),
	cristaux = Color3.fromRGB(130, 100, 170),
	bonbons = Color3.fromRGB(255, 240, 250),
	ruines = Color3.fromRGB(200, 195, 175),
	cendres = Color3.fromRGB(60, 50, 50),
	volcan = Color3.fromRGB(45, 35, 35),
	etoiles = Color3.fromRGB(230, 220, 255),
	jungle = Color3.fromRGB(170, 130, 80),
	recif = Color3.fromRGB(255, 240, 210),
	arcenciel = Color3.fromRGB(255, 250, 200),
	neon = Color3.fromRGB(0, 200, 200),
	galaxie = Color3.fromRGB(110, 70, 200),
	vip = Color3.fromRGB(255, 225, 150),
}

local pathLayer = 0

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
	-- Transition : la route prend petit à petit la couleur du monde voisin.
	local neighbor, share = strongestNeighbor(world, mid.X, mid.Z)
	if neighbor and share > 0 then
		color = color:Lerp(PATH_COLORS[neighbor.zones[1].id] or color, share)
	end
	local h, sat, v = color:ToHSV()
	-- Chaque morceau est un poil plus haut que le précédent : là où deux morceaux se
	-- croisent, l'un passe au-dessus au lieu de clignoter (bords en dents de scie).
	pathLayer = (pathLayer + 1) % 6
	local lift = pathLayer * 0.02
	-- Bordure plus foncée, puis le dallage clair par-dessus.
	part({
		Name = "BordChemin",
		Size = Vector3.new(width + 3 + pathLayer * 0.05, 0.3, length + 3),
		CFrame = CFrame.lookAt(
			mid + Vector3.new(0, 0.1 + lift, 0),
			b + Vector3.new(0, 0.1 + lift, 0)
		),
		Color = Color3.fromHSV(h, sat, v * 0.8),
		CanCollide = false,
		CastShadow = false,
	}, parent)
	part({
		Name = "Chemin",
		Size = Vector3.new(width, 0.3, length + 0.5),
		CFrame = CFrame.lookAt(
			mid + Vector3.new(0, 0.25 + lift, 0),
			b + Vector3.new(0, 0.25 + lift, 0)
		),
		Color = color,
		Material = if SMOOTH_PATHS[zone.id] then M.SmoothPlastic else M.Cobblestone,
		CanCollide = false,
		CastShadow = false,
	}, parent)
end

local function buildPaths(world: GameData.WorldInfo, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Chemins"
	folder.Parent = parent
	local step = 50
	-- Allée le long de Z, d'un bord à l'autre (dans la ville : de la place vers les 2 bords).
	local runs = if world.index == 0
		then {
			{ from = 50, to = world.half, dir = Vector3.zAxis },
			{ from = 50, to = world.half, dir = -Vector3.zAxis },
		}
		else { { from = -world.half, to = world.half, dir = Vector3.zAxis } }
	for _, run in runs do
		local distance = run.from
		while distance < run.to do
			local nextDistance = math.min(distance + step, run.to)
			-- Léger zigzag pour un chemin plus naturel (droit aux bords pour bien se raccorder).
			local wobbleA = if math.abs(distance) < world.half - 1
				then math.sin(distance * 0.05) * 4
				else 0
			local wobbleB = if math.abs(nextDistance) < world.half - 1
				then math.sin(nextDistance * 0.05) * 4
				else 0
			pathSegment(
				world,
				world.origin + run.dir * distance + Vector3.xAxis * wobbleA,
				world.origin + run.dir * nextDistance + Vector3.xAxis * wobbleB,
				12,
				folder
			)
			distance = nextDistance
		end
	end
	if world.index == 0 then
		local segments = 40
		local radius = 120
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
	-- Demande de Nephos du 15/12 (18 h 46) : « C TROP LUMINEUX ». Lumière plus douce, moins
	-- de saturation et de halo, ombres plus marquées pour que les blocs se lisent bien.
	-- 16/12 (8 h 22) : « la lumière un peu forte, sans enlever l'effet brillant des objets ».
	-- Soleil et ambiance plus bas ; le seuil du bloom baisse avec, pour que le néon brille
	-- toujours autant.
	Lighting.ClockTime = 13.5
	-- 8 h 24 : « toujours comme ça, un peu moins » : encore un cran plus bas.
	Lighting.Brightness = 1.05
	Lighting.ExposureCompensation = -0.45
	Lighting.Ambient = Color3.fromRGB(88, 88, 95)
	Lighting.OutdoorAmbient = Color3.fromRGB(100, 100, 110)
	Lighting.ShadowSoftness = 0.45
	Lighting.EnvironmentDiffuseScale = 0.3
	Lighting.EnvironmentSpecularScale = 0.1

	local correction = Instance.new("ColorCorrectionEffect")
	correction.Saturation = 0.12
	correction.Contrast = 0.12
	correction.Brightness = -0.04
	correction.TintColor = Color3.fromRGB(255, 250, 240)
	correction.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.25
	bloom.Parent = Lighting

	-- Eau des étangs (eau du terrain Roblox) : bleu vif, petites vagues.
	local terrain = Workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(45, 185, 235)
	terrain.WaterTransparency = 0.6
	terrain.WaterReflectance = 0.35
	terrain.WaterWaveSize = 0.06
	terrain.WaterWaveSpeed = 6

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.18
	atmosphere.Color = Color3.fromRGB(210, 235, 255)
	atmosphere.Decay = Color3.fromRGB(170, 210, 255)
	atmosphere.Glare = 0
	atmosphere.Haze = 0.2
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
		local underground = buildBorder(world, worldFolder)
		-- Les monuments d'abord (avec les trous des étangs), tout le reste se place autour.
		local monuments, holes = Landmarks.build(world.id, world.origin, worldFolder)
		if #holes > 0 then
			local tiles: { BasePart } = { underground }
			for _, child in ground:GetChildren() do
				if child:IsA("BasePart") and child.Name == "Sol" then
					table.insert(tiles, child)
				end
			end
			for _, hole in holes do
				tiles = cutHole(tiles, hole.center, hole.half)
			end
		end
		reserveParts(world, monuments, 2)
		reserveEggStands(world)
		buildHills(world, ground)
		buildDecor(world, worldFolder)
		skyClouds(world, worldFolder)
		buildGroundDetails(world, worldFolder)
		buildPaths(world, worldFolder)
		worldFolder.Parent = root
	end

	-- Les tout petits objets (fleurs, fruits, mousse, détails au sol) ne font pas d'ombre :
	-- ça ne se voit pas et ça allège le jeu sur les petits appareils.
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			local size = descendant.Size
			if math.max(size.X, size.Y, size.Z) < 3 then
				descendant.CastShadow = false
			end
		end
	end

	print(`[WorldSystem] {#GameData.Worlds} mondes construits`)
end

return WorldSystem
