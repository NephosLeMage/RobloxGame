--!strict
-- Où vont les monuments de chaque monde. Leur dessin est ailleurs :
--   Wonders = la grande construction de chaque monde (ferme, phare, chalet, fusée...),
--   Temples = Temple de Midas (canyon), temple rond (ruines), temple du tigre (jungle),
--   Monuments = moulin, pyramide du désert, château de glace, volcan, arc-en-ciel...,
--   Curios = une petite curiosité par monde et les jouets géants de la ville,
--   TownModels = la ville, Nature = plantes et rochers.
-- Demande de Nephos du 24/12 : une seule pyramide (le désert), une construction différente et
-- dans le thème pour chaque autre monde, et plus aucun dé ni jeton de casino.
-- Tout est construit en Parts (aucune image), avec des particules et des animations
-- (étiquettes "Spin" et "Float" animées par le client, voir AmbientController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArchModels = require(script.Parent:WaitForChild("ArchModels"))
local Build = require(script.Parent:WaitForChild("Build"))
local Curios = require(script.Parent:WaitForChild("Curios"))
local Lamps = require(script.Parent:WaitForChild("Lamps"))
local Monuments = require(script.Parent:WaitForChild("Monuments"))
local Nature = require(script.Parent:WaitForChild("Nature"))
local Temples = require(script.Parent:WaitForChild("Temples"))
local TownModels = require(script.Parent:WaitForChild("TownModels"))
local Wonders = require(script.Parent:WaitForChild("Wonders"))
local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))

local Landmarks = {}

local random = Random.new(77)
local rgb = Color3.fromRGB

-- Trous à creuser dans le sol du monde en cours (étangs), lus par WorldSystem.
type Hole = { center: Vector3, half: number }
local holes: { Hole } = {}

local function pond(position: Vector3, size: number, parent: Instance, shore: Color3?)
	local half = Monuments.pond(position, size, parent, shore)
	table.insert(holes, { center = position, half = half })
end

-- Oasis : un étang entouré de palmiers.
local function oasis(position: Vector3, parent: Instance)
	pond(position, 30, parent)
	for i = 0, 5 do
		local angle = i / 6 * math.pi * 2 + 0.3
		Nature.palm(position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 21, parent)
	end
end

-- Îles volantes aux couleurs du sol de leur monde.
local ISLANDS: { [string]: Monuments.IslandStyle } = {
	etoiles = { top = rgb(100, 85, 170), soil = rgb(60, 50, 115), rim = rgb(255, 225, 120) },
	galaxie = {
		top = rgb(72, 42, 120),
		soil = rgb(42, 28, 74),
		rim = rgb(160, 90, 255),
		crystals = true,
	},
	vip = { top = rgb(255, 245, 215), soil = rgb(255, 225, 150), rim = rgb(255, 205, 70) },
}

------------------------------------------------------------------------
-- Ville
------------------------------------------------------------------------

type ShopInfo = { angle: number, title: string, panel: string, wall: Color3, roof: Color3 }
local SHOPS: { ShopInfo } = {
	{
		angle = 67.5,
		title = "SHOP",
		panel = "shop",
		wall = rgb(255, 225, 150),
		roof = rgb(80, 200, 110),
	},
	{
		angle = 247.5,
		title = "UPGRADES",
		panel = "upgrades",
		wall = rgb(190, 220, 255),
		roof = rgb(255, 150, 50),
	},
	{
		angle = 292.5,
		title = "MY PETS",
		panel = "pets",
		wall = rgb(255, 210, 230),
		roof = rgb(255, 110, 170),
	},
}

local function city(origin: Vector3, folder: Instance)
	for i = 0, 3 do
		local angle = math.rad(45 + 90 * i)
		Monuments.townLamp(origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 58, folder)
	end
	for _, building in SHOPS do
		local angle = math.rad(building.angle)
		TownModels.shop(
			origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 95,
			origin,
			building.title,
			building.panel,
			building.wall,
			building.roof,
			folder
		)
	end
	-- Machine de fusion, sur le même cercle que les boutiques (place libre entre SHOP et la
	-- route du VIP). Le serveur vérifie qu'on est près d'elle pour fusionner (PetSystem).
	TownModels.fusionMachine(origin + GameData.FUSION_MACHINE, origin, folder)
	-- Nid du phénix (Rebirth), entre UPGRADES et MY PETS.
	TownModels.phoenixNest(origin + Vector3.new(-93, 0, 0), origin, folder)
	-- Boutique des traînées, près du point d'apparition (côté opposé à la fontaine).
	TownModels.trailStand(origin + Vector3.new(-32, 0, -28), origin, folder)
	-- Jouets géants autour de la ville, derrière les bases.
	Curios.toys(origin, {
		Vector3.new(221, 0, 195),
		Vector3.new(-228, 0, 214),
		Vector3.new(-214, 0, -208),
		Vector3.new(228, 0, -78),
		Vector3.new(-234, 0, 52),
		Vector3.new(234, 0, 78),
		Vector3.new(195, 0, -228),
	}, folder)
	-- Arches aux deux sorties de la ville (route des mondes et zone VIP).
	-- Entrée de la route des mondes (liste de Nephos du 15/12 : « entrée à refaire ») : une
	-- grande porte en blocs avec un portail qui tourne et un fanion par monde.
	local worldColors = {}
	for _, world in GameData.Worlds do
		if world.index > 0 and not world.vip then
			table.insert(worldColors, world.portalColor)
		end
	end
	TownModels.worldsGate(
		CFrame.lookAt(origin + Vector3.new(0, 0, 228), origin),
		worldColors,
		folder
	)
	Build.arch(
		CFrame.lookAt(origin + Vector3.new(0, 0, -228), origin),
		22,
		rgb(255, 205, 50),
		rgb(255, 110, 180),
		folder,
		"VIP GARDEN"
	)
	Monuments.balloon(origin + Vector3.new(208, 70, -182), Color3.fromRGB(255, 110, 110), folder)
	Monuments.balloon(origin + Vector3.new(-195, 85, 156), Color3.fromRGB(110, 180, 255), folder)
	Monuments.balloon(origin + Vector3.new(78, 95, 221), Color3.fromRGB(255, 210, 80), folder)
end

-- Mondes moins larges (demande de Nephos du 20/12) : dans les mondes de la route, les
-- monuments sont rapprochés de la route (x multiplié par GameData.ROAD_X_SCALE). La ville et
-- le Jardin VIP gardent leur taille. Depuis le 20/12 au soir, les mondes sont aussi plus
-- courts : z multiplié par GameData.ROAD_Z_SCALE. Réglés par Landmarks.build.
local xScale = 1
local zScale = 1
local function at(origin: Vector3, x: number, y: number, z: number): Vector3
	return origin + Vector3.new(x * xScale, y, z * zScale)
end
-- Même place, tournée vers la route et vers ceux qui arrivent (ils viennent du côté -Z).
local function facing(origin: Vector3, x: number, z: number): CFrame
	local position = at(origin, x, 0, z)
	return CFrame.lookAt(position, Vector3.new(origin.X, position.Y, position.Z - 30))
end

local BUILDERS: { [string]: (Vector3, Instance) -> () } = {
	ville = city,
	prairie = function(o, f)
		Monuments.windmill(at(o, 95, 0, 40), f)
		Wonders.build("prairie", facing(o, -98, -56), f, 1.25)

		Monuments.balloon(at(o, -60, 80, 80), rgb(255, 150, 80), f)
	end,
	foret = function(o, f)
		Monuments.ancientTree(at(o, -90, 0, 30), f)
		pond(at(o, 90, 0, -60), 26, f, rgb(215, 200, 145))
		Wonders.build("foret", facing(o, 92, 62), f, 1.12)
	end,
	plage = function(o, f)
		oasis(at(o, 90, 0, 0), f)
		pond(at(o, -90, 0, 40), 40, f)
		Wonders.build("plage", facing(o, -92, -58), f, 1.1)
	end,
	desert = function(o, f)
		-- Pyramide avec sa salle et son sarcophage (les œufs admin sont retirés le 20/12).
		Monuments.pyramid(o + GameData.DESERT_PYRAMID, f)
		oasis(at(o, 90, 0, 70), f)
	end,
	canyon = function(o, f)
		Temples.arch(facing(o, 94, -62), f)
		Temples.mine(facing(o, -100, 74), f, 0.9)
		-- Le Temple de Midas, taillé dans la falaise (la porte et les autels : TempleSystem).
		Temples.canyon(o + GameData.CANYON_TEMPLE, f)
	end,
	neige = function(o, f)
		Monuments.igloo(at(o, 80, 0, 40), f)
		Monuments.igloo(at(o, -80, 0, -50), f)
		Wonders.build("neige", facing(o, -92, 62), f, 1.25)
	end,
	glacier = function(o, f)
		Monuments.iceCastle(at(o, -90, 0, 20), f)
		Monuments.igloo(at(o, 85, 0, -70), f)
	end,
	marais = function(o, f)
		pond(at(o, 80, 0, 50), 40, f, rgb(150, 140, 100))
		pond(at(o, -80, 0, -60), 34, f, rgb(150, 140, 100))
		Monuments.ancientTree(at(o, -90, 0, 70), f)
		Wonders.build("marais", facing(o, 90, -56), f, 1.25)
	end,
	champignons = function(o, f)
		-- Maisons champignons en blocs (liste de Nephos du 15/12 : « champi pas cool »).
		Nature.giantMushroom(at(o, 90, 0, -50), f, 8)
		Nature.giantMushroom(at(o, -90, 0, 60), f, 6.5)
		Nature.giantMushroom(at(o, -100, 0, -90), f, 4)
	end,
	cristaux = function(o, f)
		Monuments.crystalArch(at(o, -80, 0, -30), f)
		Monuments.crystalArch(at(o, 80, 0, 60), f)
		Wonders.build("cristaux", facing(o, 92, -54), f, 1.15)
	end,
	bonbons = function(o, f)
		-- Liste de Nephos du 15/12 : « l'île des bonbons à fix ». Avant, il n'y avait que des
		-- boules de spores et des champignons : maintenant une maison en pain d'épices, des
		-- sucettes géantes et des beignets.
		Monuments.candyHouse(at(o, -90, 0, -40), f)
		Nature.lollipop(at(o, 90, 0, 60), f, 3)
		Nature.lollipop(at(o, 85, 0, -80), f, 2.4)
		Nature.lollipop(at(o, -95, 0, 85), f, 2.8)
		Nature.donut(at(o, 60, 0, -10), f)
		Monuments.balloon(at(o, 80, 70, 0), rgb(255, 120, 200), f)
		Monuments.balloon(at(o, -80, 80, -60), rgb(130, 230, 255), f)
	end,
	ruines = function(o, f)
		Temples.ruins(facing(o, 98, 40), f)

		for i = 0, 3 do
			Monuments.brazier(at(o, if i < 2 then 20 else -20, 0, -60 + (i % 2) * 120), f)
		end
	end,
	cendres = function(o, f)
		Wonders.build("cendres", facing(o, 92, 12), f, 1.25)
		-- Pics d'obsidienne au hasard, loin de la forge et du crâne de dragon.
		local avoid = {
			Vector3.new(-120, 0, -110),
			Vector3.new(76, 0, -14),
			Vector3.new(92, 0, 12),
			Vector3.new(96, 0, 34),
		}
		local placed = 0
		for _ = 1, 40 do
			local side = if random:NextNumber() < 0.5 then 1 else -1
			local offset =
				Vector3.new(side * random:NextNumber(30, 130), 0, random:NextNumber(-130, 130))
			local free = true
			for _, spot in avoid do
				if (spot - offset).Magnitude < 26 then
					free = false
				end
			end
			if free then
				Monuments.obsidianSpike(at(o, offset.X, 0, offset.Z), f)
				placed += 1
				if placed >= 12 then
					break
				end
			end
		end
	end,
	volcan = function(o, f)
		-- Mondes moins larges (20/12) : le volcan (72 de rayon) reste loin de la route.
		-- x fixe (pas de xScale) : loin de la route.
		Monuments.volcano(o + Vector3.new(100, 0, 45 * GameData.ROAD_Z_SCALE), f)
		for i = 0, 3 do
			Monuments.brazier(at(o, if i < 2 then 20 else -20, 0, -60 + (i % 2) * 120), f)
		end
	end,
	etoiles = function(o, f)
		for i = 1, 4 do
			local side = if i % 2 == 0 then 1 else -1
			Monuments.floatingIsland(
				at(o, side * 90, 40 + i * 8, -110 + i * 50),
				f,
				ISLANDS.etoiles
			)
		end
		Monuments.rainbow(at(o, -90, 0, 0), f)
		Wonders.build("etoiles", facing(o, 92, 36), f, 1.2)
	end,
	jungle = function(o, f)
		Monuments.ancientTree(at(o, -90, 0, 60), f)
		Monuments.ancientTree(at(o, 95, 0, -70), f)
		pond(at(o, 85, 0, 60), 36, f, rgb(215, 200, 145))
		Temples.tiger(facing(o, -98, -40), f)

		for i = 1, 6 do
			Nature.palm(at(o, if i % 2 == 0 then 45 else -45, 0, -120 + i * 38), f)
		end
	end,
	recif = function(o, f)
		Monuments.coralGarden(at(o, -85, 0, -40), f)
		Monuments.coralGarden(at(o, 90, 0, 50), f)
		Wonders.build("recif", facing(o, 92, -58), f)

		for i = 1, 6 do
			local side = if i % 2 == 0 then 1 else -1
			Monuments.jellyfish(
				at(
					o,
					side * random:NextNumber(30, 120),
					random:NextNumber(8, 30),
					random:NextNumber(-130, 130)
				),
				f
			)
		end
	end,
	arcenciel = function(o, f)
		Monuments.rainbow(at(o, -90, 0, -40), f)
		Monuments.rainbow(at(o, 90, 0, 60), f)
		Monuments.balloon(at(o, 70, 75, -60), rgb(255, 140, 220), f)
		Monuments.balloon(at(o, -70, 85, 80), rgb(140, 220, 255), f)
		Wonders.build("arcenciel", facing(o, 94, -52), f, 1.1)
	end,
	neon = function(o, f)
		local colors = { rgb(0, 255, 220), rgb(255, 60, 200), rgb(255, 230, 60), rgb(120, 90, 255) }
		local spots = {
			Vector2.new(-70, -100),
			Vector2.new(80, -95),
			Vector2.new(-95, -40),
			Vector2.new(110, -20),
			Vector2.new(-70, 20),

			Vector2.new(-100, 100),
			Vector2.new(90, 120),
		}
		for i, spot in spots do
			Monuments.neonTower(
				at(o, spot.X, 0, spot.Y),
				random:NextNumber(30, 70),
				colors[(i - 1) % #colors + 1],
				f
			)
		end
		Wonders.build("neon", facing(o, 88, 44), f)
	end,
	galaxie = function(o, f)
		Monuments.blackHole(at(o, 95, 45, 0), f)
		for i = 1, 3 do
			Monuments.floatingIsland(at(o, -90, 40 + i * 10, -100 + i * 55), f, ISLANDS.galaxie)
		end
		Wonders.build("galaxie", facing(o, 92, -72), f, 1.12)
	end,
	vip = function(o, f)
		Monuments.rainbow(at(o, -90, 0, 0), f)
		Monuments.goldenFountain(at(o, 80, 0, 50), f)
		-- Entrée du Jardin refaite le 19/12 : une arche dorée « VIP LOUNGE » juste après
		-- l'œuf VIP et le coffre VIP gratuit, et des couronnes dorées sur des colonnes.
		Build.arch(
			CFrame.lookAt(at(o, 0, 0, 105), at(o, 0, 0, 200)),
			20,
			rgb(255, 205, 60),
			rgb(255, 255, 255),
			f,
			"VIP LOUNGE"
		)
		for _, x in { -34, 34 } do
			for _, z in { 70, 20 } do
				Monuments.crownColumn(at(o, x, 0, z), f)
			end
		end
		for i = 1, 3 do
			Monuments.floatingIsland(
				at(o, if i % 2 == 0 then 90 else -90, 45 + i * 6, -100 + i * 50),
				f,
				ISLANDS.vip
			)
		end
	end,
}

-- Places des curiosités qui ne vont pas à l'endroit habituel (trop près d'un monument).
local CURIO_SPOTS: { [string]: Vector2 } = {
	canyon = Vector2.new(92, 66),
}

-- Construit les monuments d'un monde. Renvoie leur dossier et les trous d'eau à creuser.
function Landmarks.build(worldId: string, origin: Vector3, parent: Instance): (Folder, { Hole })
	local folder = Instance.new("Folder")
	folder.Name = "Monuments"
	folder.Parent = parent
	holes = {}
	local info = GameData.getWorld(worldId)
	local road = info ~= nil and info.index >= 1 and not info.vip
	xScale = if road then GameData.ROAD_X_SCALE else 1
	zScale = if road then GameData.ROAD_Z_SCALE else 1
	local builder = BUILDERS[worldId]
	if builder then
		builder(origin, folder)
	end
	-- Dans chaque monde : ses lampadaires le long de la route, des parterres de fleurs,
	-- une arche au-dessus de la route avec le nom du monde, et sa petite curiosité.
	if info and info.index ~= 0 then
		local accent = info.portalColor
		for z = -info.half + 30, info.half - 30, 40 do
			local side = if (z // 40) % 2 == 0 then 1 else -1
			-- Pas de lampadaire devant le panneau de l'œuf du monde (x = 20, à 30 studs du
			-- bord) : il en cachait le milieu (test du 16/12, mondes 1 et 20).
			if side == 1 and math.abs(math.abs(z) - (info.half - 30)) < 12 then
				continue
			end
			local base = origin + Vector3.new(side * 11, 0, z)
			Lamps.road(worldId, base, Vector3.new(-side, 0, 0), accent, folder)
		end
		-- (Les parterres de fleurs ronds sont retirés : demande de Nephos du 19/12.)
		ArchModels.build(
			worldId,
			CFrame.lookAt(origin, origin - Vector3.zAxis),
			20,
			accent,
			folder,
			info.name
		)
		local spot = CURIO_SPOTS[worldId] or Vector2.new(-116, -110)
		Curios.world(worldId, facing(origin, spot.X, spot.Y), folder)
	end
	local result = holes
	holes = {}
	xScale = 1
	zScale = 1
	return folder, result
end

return Landmarks
