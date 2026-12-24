--!strict
-- Les temples et les rochers sculptés (demande de Nephos du 24/12 : plus de pyramide ailleurs
-- que dans le désert) :
--   canyon = le Temple de Midas, une façade taillée dans une falaise rouge. La salle garde
--            exactement les mêmes mesures qu'avant : TempleSystem y pose la porte, l'autel et
--            le présentoir (sol à y = 0,4, plafond à y = 20, couloir de z = -41,5 à -33, large
--            de 10 et haut de 11,4, estrade à z = 20 dont le dessus est à y = 1,6).
--   ruines = un temple rond au dôme écroulé, envahi par les plantes.
--   jungle = le temple du tigre : on entre par la gueule d'une tête de pierre.
--   arch, mine = arche naturelle et vieille mine d'or du Red Canyon.
-- Tout est en Parts (shared/Sculpt), dessins originaux. L'avant regarde -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local Temples = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD
local NEON, METAL = Sculpt.NEON, Sculpt.METAL
local HARD: Look = { solid = true }
local SOFT: Look = { solid = false }
local STONE: Look = { mat = Enum.Material.Slate, solid = true }
local ROCK: Look = { mat = Enum.Material.Sandstone, solid = true }
local WOOD: Look = { mat = Enum.Material.Wood, solid = true }
local PLANK: Look = { mat = Enum.Material.WoodPlanks, solid = true }
local GOLD_HARD: Look = { shine = 0.28, solid = true }

local function torch(k: Kit, cf: CFrame, range: number?)
	k:cyl(rgb(104, 70, 50), 1, 5.4, cf * at(0, 2.7, 0), WOOD)
	k:cyl(GOLD, 2, 0.9, cf * at(0, 5.6, 0), METAL)
	k:flame(3, cf * at(0, 5.8, 0))
	if range then
		local fire = k:ball(rgb(255, 214, 110), 0.8, cf * at(0, 6.8, 0), NEON)
		Build.light(fire, rgb(255, 180, 90), range, 1.5)
	end
end

------------------------------------------------------------------------
-- Red Canyon : la roche en couches
------------------------------------------------------------------------

-- Les couches de la roche, partout les mêmes : elles se suivent d'un rocher à l'autre.
local LAYERS = { 0, 6.2, 11.4, 20, 27, 33, 39 }
local TONES = {
	rgb(186, 84, 58),
	rgb(226, 124, 78),
	rgb(204, 98, 64),
	rgb(244, 172, 118),
	rgb(214, 110, 70),
	rgb(236, 146, 94),
}

-- Pilier de roche rond : une couche par étage, jamais deux fois la même largeur.
local function stack(k: Kit, x: number, z: number, d: number, layers: number, turn: number)
	for i = 1, layers do
		local low, high = LAYERS[i], LAYERS[i + 1]
		local wide = d * (1 - i * 0.035) * (if (i + turn) % 2 == 0 then 1 else 0.88)
		k:cyl(
			TONES[i],
			wide,
			high - low + 0.05,
			at(x, (low + high) / 2, z, (i % 2) * 2 - 1, turn * 20, 0),
			ROCK
		)
	end
end

local function cactus(k: Kit, cf: CFrame, s: number)
	local green = rgb(94, 176, 100)
	k:oval(green, 1.8 * s, 6 * s, 1.8 * s, cf * at(0, 2.6 * s, 0), SOFT)
	for _, side in { -1, 1 } do
		k:oval(
			green,
			2 * s,
			0.9 * s,
			0.9 * s,
			cf * at(side * 1.2 * s, (2.6 + side * 0.5) * s, 0),
			SOFT
		)
		k:oval(
			green,
			0.9 * s,
			2.2 * s,
			0.9 * s,
			cf * at(side * 2 * s, (3.4 + side * 0.5) * s, 0),
			SOFT
		)
	end
	k:oval(rgb(255, 130, 170), 1.1 * s, 0.8 * s, 1.1 * s, cf * at(0, 5.7 * s, 0), SOFT)
end

-- La salle au trésor : tout ce que Midas a touché est devenu de l'or.
local function treasury(k: Kit)
	local dusk, tile = rgb(120, 50, 48), rgb(156, 70, 58)
	k:box(dusk, 54, 0.4, 60, at(0, 0.2, -3), ROCK)
	for ix = -2, 2 do
		for iz = -2, 2 do
			if (ix + iz) % 2 == 0 then
				k:box(tile, 10, 0.4, 10, at(ix * 10, 0.25, iz * 10), ROCK)
			end
		end
	end
	k:box(rgb(126, 32, 66), 7, 0.2, 47, at(0, 0.56, -10.5), SOFT)
	for _, x in { -3.8, 3.8 } do
		k:box(GOLD, 0.6, 0.24, 47, at(x, 0.57, -10.5), { shine = 0.28, solid = false })
	end
	-- Colonnes de roche cerclées d'or.
	for _, z in { -22, -8, 6 } do
		for _, x in { -12, 12 } do
			k:group(at(x, 0.4, z), function()
				k:box(GOLD, 4.6, 1.2, 4.6, at(0, 0.6, 0), GOLD_HARD)
				k:cyl(TONES[2], 3.2, 17.6, at(0, 9.4, 0), ROCK)
				k:cyl(GOLD, 3.6, 0.9, at(0, 6, 0), METAL)
				k:cyl(GOLD, 3.6, 0.9, at(0, 13, 0), METAL)
				k:cyl(TONES[4], 4.8, 1.6, at(0, 18.4, 0), ROCK)
			end)
		end
	end
	k:box(TONES[1], 14, 1.2, 10, at(0, 1, 20), ROCK)
	k:box(GOLD, 14.6, 0.5, 10.6, at(0, 0.75, 20), METAL)
	-- Montagnes d'or dans les coins du fond.
	for _, x in { -19, 19 } do
		k:group(at(x, 0.4, 19), function()
			k:oval(GOLD, 11, 6, 10, at(0, 0.4, 0), GOLD_HARD)
			k:coins(5, 8, 2, at(0, 1.4, -2))
			for i, c in { rgb(255, 60, 90), rgb(60, 200, 255), rgb(120, 255, 120) } do
				k:gem(c, 1.6, at(-3.4 + i * 1.6, 3.6 - (i % 2) * 0.4, -2))
			end
			k:cyl(GOLD, 1.9, 1.8, at(2.6, 3.8, 0, 14, 0, 10), METAL)
			k:cyl(GOLD, 1.2, 0.6, at(2.3, 2.6, 0.3), METAL)
		end)
	end
	-- Une pomme, une rose et un canard en or, sur des socles.
	for i, spot in { { -21, -18 }, { 21, -18 }, { -21, -2 }, { 21, -2 } } do
		k:group(at(spot[1], 0.4, spot[2], 0, if spot[1] < 0 then -90 else 90, 0), function()
			k:box(TONES[3], 4, 3.4, 4, at(0, 1.7, 0), ROCK)
			k:box(GOLD, 4.4, 0.5, 4.4, at(0, 3.5, 0), METAL)
			if i == 1 then
				k:ball(GOLD, 2.8, at(0, 5, 0), METAL)
				k:cyl(GOLD, 0.3, 1, at(0.1, 6.7, 0, 0, 0, -14), METAL)
				k:oval(GOLD, 1.4, 0.3, 0.8, at(0.8, 6.8, 0, 0, 0, 20), METAL)
			elseif i == 2 then
				k:cyl(GOLD, 0.4, 3, at(0, 5.2, 0), METAL)
				k:bloom(GOLD, 3, at(0, 6.8, 0, -30, 0, 0), light(GOLD, 0.4))
			elseif i == 3 then
				k:oval(GOLD, 2, 1.7, 3, at(0, 4.7, 0.2), METAL)
				k:ball(GOLD, 1.5, at(0, 6, -0.9), METAL)
				k:oval(dark(GOLD, 0.2), 0.8, 0.3, 0.9, at(0, 5.9, -1.8), METAL)
			else
				k:box(GOLD, 2.6, 2, 2, at(0, 4.7, 0), METAL)
				k:gem(rgb(255, 60, 90), 1, at(0, 5, -1.1))
			end
		end)
	end
	for _, x in { -25, 25 } do
		for _, z in { -25, 10 } do
			torch(k, at(x, 0.4, z), 24)
		end
	end
	-- Veines d'or dans les murs et grand lustre.
	for _, side in { -1, 1 } do
		for i, spot in
			{ { -20, 6, 8 }, { -12, 12, -10 }, { 0, 8, 14 }, { 9, 14, -8 }, { 18, 7, 10 } }
		do
			k:box(
				if i % 2 == 0 then GOLD else rgb(255, 226, 130),
				0.4,
				0.7,
				7.4,
				at(side * 26.95, spot[2], spot[1], spot[3], 0, 0),
				NEON
			)
		end
	end
	k:cyl(GOLD, 0.5, 3, at(0, 18.6, 0), METAL)
	k:ring({ GOLD }, 3.4, 0.8, 0.8, 8, at(0, 16.8, 0), METAL)
	local lamp = k:ball(rgb(255, 224, 130), 2.6, at(0, 16.8, 0), NEON)
	Build.light(lamp, rgb(255, 214, 140), 45, 1.4)
end

-- Le Temple de Midas : façade à colonnes et masque du roi, taillés dans la falaise.
function Temples.canyon(position: Vector3, parent: Instance)
	local model = Sculpt.model("TempleCanyon", parent)
	-- Place à garder libre devant la porte (WorldSystem).
	model:SetAttribute("Devant", position + Vector3.new(0, 0, -52))
	local k = Sculpt.new(model, CFrame.new(position), 1, { shine = 0.04, solid = true })
	-- Murs de la salle, en trois couches (jamais la même épaisseur : la roche a du relief).
	for i, thick in { 11, 9.4, 10.4 } do
		local low, high = LAYERS[i], LAYERS[i + 1]
		local h, y = high - low + 0.04, (low + high) / 2
		local gap = i * 0.05 -- les couches se touchent : jamais deux faces au même niveau
		for _, side in { -1, 1 } do
			k:box(TONES[i], thick, h, 57 + i, at(side * (27 + gap + thick / 2), y, 0), ROCK)
			if i < 3 then
				k:box(
					TONES[i],
					22 + thick * 0.7,
					h,
					7.4 + i * 0.5,
					at(side * (5 + gap + (22 + thick * 0.7) / 2), y, -30.8),
					ROCK
				)
			end
		end
		k:box(TONES[i], 54 + thick, h, thick, at(0, y, 27 + gap + thick / 2), ROCK)
		if i == 3 then
			k:box(TONES[i], 54 + thick * 1.4, h, 8.6, at(0, y, -30.9), ROCK)
		end
	end
	-- Le dessus de la falaise : plateaux de travers, de plus en plus petits.
	k:box(TONES[4], 72, 7.04, 66, at(0, 23.53, 1, 0, 1.5, 0), ROCK)
	k:box(TONES[5], 60, 6.04, 54, at(-3, 30, 4, 0, -4, 0), ROCK)
	k:box(TONES[6], 34, 6.04, 38, at(-9, 36, 6, 0, 7, 0), ROCK)
	k:box(TONES[2], 22, 5, 24, at(-12, 41.4, 8, 0, 18, 0), ROCK)
	for i, spot in
		{
			{ -37, -22, 17, 5 },
			{ 38, -20, 15, 4 },
			{ 39, 12, 18, 6 },
			{ -39, 16, 17, 3 },
			{ 23, 36, 19, 5 },
			{ -20, 38, 18, 4 },
			{ 27, -33, 12, 3 },
			{ -28, -34, 13, 4 },
		}
	do
		stack(k, spot[1], spot[2], spot[3], spot[4], i)
	end
	-- Couloir d'entrée et grande poutre de pierre.
	local pale = rgb(250, 190, 138)
	for _, side in { -1, 1 } do
		k:box(pale, 2, 11.5, 8.5, at(side * 6.02, 5.75, -37.25), ROCK)
		for i, x in { 11.4, 17 } do
			k:group(at(side * x, 0, -39.4), function()
				k:box(TONES[4], 3.8, 1.2, 3.8, at(0, 0.6, 0), ROCK)
				k:cyl(pale, 2.7, 10, at(0, 6, 0), ROCK)
				k:cyl(GOLD, 3, 0.6, at(0, 2, 0), METAL)
				k:cyl(GOLD, 3, 0.6, at(0, 9.6, 0), METAL)
				k:box(TONES[4], 4, 1.1, 4, at(0, 11, 0), ROCK)
			end)
			-- Niches entre les colonnes : urnes en or.
			if i == 1 then
				k:box(dark(TONES[1], 0.45), 4.4, 8, 0.6, at(side * 14.2, 5.4, -35.4), SOFT)
				k:disc(dark(TONES[1], 0.45), 4.4, 0.64, at(side * 14.2, 9.4, -35.4), SOFT)
				k:oval(GOLD, 2.4, 3, 2.4, at(side * 14.2, 3.6, -36), METAL)
				k:cyl(GOLD, 1.7, 0.5, at(side * 14.2, 5.3, -36), METAL)
				k:box(TONES[4], 3, 2, 3, at(side * 14.2, 1, -36), ROCK)
			end
		end
	end
	k:box(pale, 40, 3.4, 9, at(0, 13.2, -36.9), ROCK)
	k:box(TONES[4], 41.4, 1, 10, at(0, 15.3, -36.7), ROCK)
	for i = -7, 7 do
		if math.abs(i) > 2 then
			k:disc(GOLD, 1.5, 0.5, at(i * 2.6, 13.2, -41.4), METAL)
		end
	end
	k:tri(pale, 37, 5.6, 7, at(0, 15.8, -37.6), ROCK)
	k:tri(TONES[3], 29, 4, 7.4, at(0, 16.2, -37.6), SOFT)
	k:box(GOLD, 14.6, 1.2, 1.5, at(0, 11.5, -42.2), GOLD_HARD)
	-- Masque du roi : couronne, yeux qui brillent, barbe en or.
	k:group(at(0, 28.4, -36.4), function()
		k:disc(dark(TONES[1], 0.4), 17, 3, at(0, 0, 1.07), ROCK)
		k:disc(TONES[4], 18.6, 2.4, at(0, 0, 1.4), ROCK)
		k:oval(GOLD, 9, 10.6, 5, at(0, -0.4, -1), { shine = 0.24, solid = true, smooth = true })
		k:oval(dark(GOLD, 0.16), 7.4, 6, 4.6, at(0, -4.6, -1.4), METAL)
		for i = -2, 2 do
			k:oval(
				dark(GOLD, 0.16),
				1.5,
				4.6 - math.abs(i) * 0.7,
				1.6,
				at(i * 1.4, -6.4 + math.abs(i) * 0.5, -2.6),
				METAL
			)
		end
		for _, side in { -1, 1 } do
			k:oval(INK, 2.3, 1.5, 0.8, at(side * 1.9, 0.6, -3.2, 0, side * -16, 0), SOFT)
			k:oval(
				rgb(255, 240, 150),
				1.5,
				0.9,
				0.9,
				at(side * 1.9, 0.6, -3.4, 0, side * -16, 0),
				NEON
			)
			k:box(
				dark(GOLD, 0.24),
				2.9,
				0.7,
				1,
				at(side * 1.9, 2, -3.2, 0, side * -16, side * -12),
				METAL
			)
		end
		k:tri(light(GOLD, 0.2), 1.6, 3, 1.4, at(0, -1.8, -3.4), METAL)
		k:oval(INK, 2.6, 0.6, 0.6, at(0, -3, -3.6), SOFT)
		k:box(GOLD, 9.4, 1.8, 5.4, at(0, 4.4, -0.8), GOLD_HARD)
		for i = -2, 2 do
			k:tri(GOLD, 2, 3 + (2 - math.abs(i)) * 0.7, 1, at(i * 1.85, 5.2, -3), METAL)
			k:gem(
				if i % 2 == 0 then rgb(255, 60, 100) else rgb(80, 210, 255),
				1,
				at(i * 1.85, 4.4, -3.7)
			)
		end
	end)
	-- Cactus sur les plateaux, éboulis au pied.
	cactus(k, at(24, 27, -14), 1.4)
	cactus(k, at(-28, 33, -8), 1.2)
	cactus(k, at(8, 33, 12), 1.5)
	for i, spot in
		{ { -24, -43, 5 }, { 25, -42, 6 }, { -44, -6, 6 }, { 46, -4, 5 }, { 31, -40, 3.6 } }
	do
		k:oval(
			TONES[i % 5 + 1],
			spot[3] * 1.3,
			spot[3],
			spot[3] * 1.1,
			at(spot[1], spot[3] * 0.24, spot[2], 0, i * 40, 10),
			ROCK
		)
	end
	treasury(k)
end

-- Arche naturelle : deux piliers de roche et un pont usé par le vent.
function Temples.arch(frame: CFrame, parent: Instance, scale: number?)
	local k = Sculpt.new(
		Sculpt.model("ArcheRouge", parent),
		frame,
		scale or 1,
		{ shine = 0.04, solid = true }
	)
	stack(k, -15, 0, 14, 4, 1)
	stack(k, 16, 1, 12, 4, 2)
	stack(k, -23, 5, 10, 2, 2)
	stack(k, 24, -3, 8, 1, 1)
	-- Le pont : cinq gros blocs en arc.
	for i = -2, 2 do
		local lean = i * -13
		k:box(
			TONES[4],
			9.6,
			5.6,
			10 - math.abs(i) * 0.6,
			at(i * 7, 30 - i * i * 0.9, 0.4, 0, 0, lean),
			ROCK
		)
		k:box(
			TONES[5],
			9.2,
			3.6,
			8.6 - math.abs(i) * 0.6,
			at(i * 7, 34 - i * i * 0.9, 0.4, 0, i * 6, lean),
			ROCK
		)
	end
	k:oval(TONES[6], 12, 4, 9, at(3, 36.4, 0.4), ROCK)
	k:cyl(rgb(196, 170, 92), 7, 0.6, at(-4, 35.7, 0.4), SOFT)
	cactus(k, at(-4, 35.6, 0.4), 0.9)
	-- Rocher en équilibre et éboulis.
	k:cyl(TONES[1], 4, 7, at(3, 3.5, -10), ROCK)
	k:oval(TONES[4], 8, 5, 7, at(3.4, 9, -10, 0, 0, 8), ROCK)
	for i, spot in { { -8, -7, 4 }, { 9, 8, 5 }, { -26, -5, 4 }, { 28, 5, 3.6 } } do
		k:oval(
			TONES[i + 1],
			spot[3] * 1.4,
			spot[3],
			spot[3] * 1.1,
			at(spot[1], spot[3] * 0.25, spot[2], 0, i * 50, 8),
			ROCK
		)
	end
	cactus(k, at(-17, 0, -9), 1.1)
end

-- Vieille mine d'or creusée dans une butte : étais en bois, rails et wagonnet plein.
function Temples.mine(frame: CFrame, parent: Instance, scale: number?)
	local k = Sculpt.new(
		Sculpt.model("MineOr", parent),
		frame,
		scale or 1,
		{ shine = 0.04, solid = true }
	)
	local wood, old = rgb(176, 118, 72), rgb(122, 78, 54)
	k:box(TONES[1], 36, 6.24, 24, at(0, 3.1, 6), ROCK)
	k:box(TONES[2], 33, 5.24, 21, at(0, 8.8, 6.4, 0, 3, 0), ROCK)
	k:box(TONES[3], 29, 8.64, 19, at(-1, 15.7, 7, 0, -4, 0), ROCK)
	k:box(TONES[4], 22, 7.04, 16, at(-3, 23.5, 7, 0, 8, 0), ROCK)
	k:box(TONES[5], 14, 6, 12, at(-5, 30, 7, 0, -10, 0), ROCK)
	stack(k, 17, 2, 13, 4, 1)
	stack(k, -18, 0, 12, 5, 2)
	stack(k, 10, 17, 14, 5, 1)
	cactus(k, at(4, 27, 3), 1.2)
	cactus(k, at(17, 27, 2), 1)
	-- Entrée : trou noir, étais, panneau pioche.
	k:box(rgb(44, 26, 32), 9, 9.4, 0.8, at(0, 4.7, -6), SOFT)
	for _, side in { -1, 1 } do
		k:box(wood, 1.8, 10, 1.8, at(side * 5, 5, -6.8, 0, 0, side * 3), PLANK)
		torch(k, at(side * 8.4, 0, -9), if side == 1 then 24 else nil)
	end
	k:box(wood, 14, 1.9, 2, at(0, 10.6, -6.8), PLANK)
	k:box(old, 7, 4, 0.8, at(0, 13.8, -7.2), PLANK)
	for _, side in { -1, 1 } do
		k:box(
			rgb(236, 196, 130),
			0.6,
			4.6,
			0.5,
			at(0, 13.8, -7.7 - side * 0.1, 0, 0, side * 45),
			WOOD
		)
		k:oval(
			rgb(170, 176, 196),
			3,
			0.8,
			0.6,
			at(side * 1.4, 15.2, -7.8 - side * 0.1, 0, 0, side * -45 + (if side == 1 then 0 else 0)),
			METAL
		)
	end
	k:cyl(rgb(255, 214, 110), 1.2, 1.4, at(0, 8.9, -7.2), NEON)
	-- Rails et wagonnet débordant d'or.
	for _, side in { -1, 1 } do
		k:box(rgb(150, 152, 172), 0.5, 0.5, 20, at(side * 1.9, 0.7, -14), METAL)
	end
	for i = 0, 6 do
		k:box(old, 6, 0.5, 1.2, at(0, 0.28, -6 - i * 2.8), WOOD)
	end
	k:group(at(0, 0.9, -15), function()
		k:box(rgb(104, 108, 132), 5, 3.4, 6.4, at(0, 2.7, 0), HARD)
		k:box(rgb(150, 152, 172), 5.6, 0.7, 7, at(0, 4.5, 0), METAL)
		for _, x in { -2.3, 2.3 } do
			for _, z in { -2, 2 } do
				k:disc(INK, 1.7, 0.7, at(x, 0.7, z, 0, 90, 0), SOFT)
				k:disc(GOLD, 0.8, 0.84, at(x, 0.7, z, 0, 90, 0), METAL)
			end
		end
		k:oval(GOLD, 4.6, 3, 5.8, at(0, 4.8, 0), GOLD_HARD)
		for i, spot in
			{ { -1.2, 5.9, -1.4 }, { 1.1, 6.1, -0.6 }, { 0, 6.3, 1.2 }, { -0.4, 5.8, -2.4 } }
		do
			k:gem(
				if i == 2 then rgb(120, 230, 255) else rgb(255, 224, 120),
				1.4,
				at(spot[1], spot[2], spot[3], i * 20, i * 50, 0),
				METAL
			)
		end
	end)
	for i, spot in { { -9.6, -13, 2.6 }, { 9.4, -15, 3 }, { 12, -11, 2 } } do
		k:oval(
			if i == 2 then GOLD else TONES[i + 1],
			spot[3] * 1.4,
			spot[3],
			spot[3] * 1.2,
			at(spot[1], spot[3] * 0.3, spot[2]),
			ROCK
		)
	end
end

------------------------------------------------------------------------
-- Ruines : le temple rond au dôme écroulé
------------------------------------------------------------------------

function Temples.ruins(frame: CFrame, parent: Instance, scale: number?)
	local model = Sculpt.model("TempleRond", parent)
	model:SetAttribute("Devant", (frame * CFrame.new(0, 0, -26)).Position)
	local k = Sculpt.new(model, frame, scale or 1, { shine = 0.03, solid = true })
	local marble, old = rgb(232, 226, 208), rgb(186, 184, 172)
	local moss, leaf = rgb(118, 160, 84), rgb(86, 156, 78)
	local rune = rgb(110, 255, 214)
	for i = 0, 2 do
		k:cyl(if i % 2 == 0 then old else marble, 42 - i * 4, 1.3, at(0, 0.6 + i * 1.2, 0), STONE)
	end
	k:cyl(light(old, 0.1), 24, 0.3, at(0, 3.7, 0), STONE)
	-- Dix colonnes : six entières, quatre cassées.
	local heights = { 14, 5.6, 3.4, 8, 10.6, 14, 14, 14, 14, 14 }
	local whole = function(i: number): boolean
		return heights[i % 10 + 1] == 14
	end
	around(10, 14, 3.6, function(cf, i)
		local h = heights[i + 1]
		k:group(cf, function()
			k:box(old, 4, 1, 4, at(0, 0.5, 0), STONE)
			k:cyl(marble, 2.7, h, at(0, 1 + h / 2, 0), STONE)
			k:cyl(light(marble, 0.3), 3, 0.7, at(0, 2, 0), SOFT)
			if h == 14 then
				k:box(old, 3.8, 1.2, 3.8, at(0, 15.5, 0), STONE)
			else
				k:wedge(marble, 2.2, 1.2, 2.2, at(0, 1.5 + h, 0, 0, i * 70, 0), STONE)
				k:oval(moss, 3, 0.9, 3, at(0, 1 + h, 0), SOFT)
			end
			-- Lierre enroulé.
			if i % 2 == 0 then
				for j = 0, 3 do
					if j * 2.8 < h - 2 then
						k:oval(
							if j % 2 == 0 then leaf else moss,
							1.7,
							1.1,
							0.7,
							at(0, 3 + j * 2.8, 0, 0, j * 70, 0) * at(0, 0, -1.4, 0, 0, 24),
							SOFT
						)
					end
				end
			end
		end)
	end)
	-- Couronne de pierre et trois rangs du dôme, seulement au-dessus des colonnes entières.
	around(10, 14, 20.6, function(cf, i)
		if whole(i) and whole(i + 9) then
			k:box(marble, 9.6, 2, 3.8, cf * at(0, 0, 0), STONE)
			k:box(old, 10.2, 0.8, 4.6, cf * at(0, 1.3, 0), STONE)
		end
	end, -18)
	for tier, spec in { { 12.6, 23.4, 16, 5.4 }, { 9.6, 27.2, 40, 5.2 }, { 5.2, 29.6, 64, 5 } } do
		around(10, spec[1], spec[2], function(cf, i)
			local inside = whole(i) and whole(i + 9)
			-- Le bord du trou est en dents de scie.
			if inside and not (tier >= 2 and i == 0) and not (tier == 3 and i == 6) then
				k:box(
					if (tier + i) % 2 == 0 then marble else old,
					spec[1] * 0.66 + 0.4,
					spec[4],
					1.3 + (i % 2) * 0.12,
					cf * at(0, 0, 0, spec[3], 0, 0),
					STONE
				)
			end
		end, -18)
	end
	-- Autel des runes et cristal qui flotte au milieu.
	k:cyl(old, 7, 1.4, at(0, 4.4, 0), STONE)
	k:cyl(marble, 4.6, 2.6, at(0, 5.8, 0), STONE)
	around(6, 2.34, 5.9, function(cf, i)
		k:box(rune, 0.4 + (i % 2) * 0.7, 1.4, 0.2, cf, NEON)
	end)
	k:ring({ rune }, 9, 0.4, 0.2, 14, at(0, 3.9, 0), NEON)
	local crystal = Sculpt.model("CristalRunes", model)
	k:into(crystal, function()
		local heart =
			k:box(rune, 2.2, 2.2, 2.2, at(0, 11, 0, 45, 0, 35), { neon = true, alpha = 0.1 })
		crystal.PrimaryPart = heart
		k:box(light(rune, 0.4), 2, 2, 2, at(0, 11, 0, 45, 60, 35), { neon = true, alpha = 0.1 })
		Build.light(heart, rune, 34, 1.5)
		Build.particles(heart, rune, { Rate = 5, Speed = NumberRange.new(1, 3) })
	end)
	Build.spin(crystal, 0.8)
	-- Morceaux tombés du côté cassé (à droite, vu de devant) : tambours, chapiteau, bloc du dôme.
	for i, spot in { { -16, -15.4, 2.7, 6 }, { -9.6, -20.4, 2.6, 4 }, { -19, -4, 2.6, 5 } } do
		k:disc(
			if i == 2 then old else marble,
			spot[3],
			spot[4],
			at(spot[1], if i == 3 then 2.2 else 1.5, spot[2], 0, i * 57, 0),
			STONE
		)
	end
	k:box(marble, 7, 1.4, 5, at(-22.6, 1.2, -11, 20, 34, 12), STONE)
	k:box(old, 3.8, 1.2, 3.8, at(-14, 0.8, -21.6, 14, 20, 0), STONE)
	-- Jeune arbre qui a poussé entre les pierres, buissons et fleurs.
	k:tube({ rgb(134, 96, 68) }, { 1.3, 1.1, 0.9, 0.8 }, 15, 26, at(9, 3, 8.6, 0, 30, 0))
	for i, spot in { { 10, 20, 12.4, 10 }, { 14, 17.6, 11, 7 }, { 7, 17, 14.6, 7.6 } } do
		k:oval(
			if i == 2 then moss else leaf,
			spot[4],
			spot[4] * 0.66,
			spot[4],
			at(spot[1], spot[2], spot[3]),
			SOFT
		)
	end
	for i = 0, 6 do
		local cf = at(0, 0, 0, 0, i * 51 + 10, 0) * at(0, 0.5, -20.6)
		k:oval(if i % 2 == 0 then moss else leaf, 5, 2.6, 3.4, cf, SOFT)
		if i % 2 == 0 then
			k:bloom(
				if i % 4 == 0 then rgb(255, 170, 200) else WHITE,
				1.8,
				cf * at(0, 1.4, -0.6, -20, 0, 0)
			)
		end
	end
	for _, side in { -1, 1 } do
		torch(k, at(side * 5, 0, -23), if side == 1 then 24 else nil)
	end
end

------------------------------------------------------------------------
-- Jungle : le temple du tigre
------------------------------------------------------------------------

function Temples.tiger(frame: CFrame, parent: Instance, scale: number?)
	local model = Sculpt.model("TempleTigre", parent)
	model:SetAttribute("Devant", (frame * CFrame.new(0, 0, -28)).Position)
	local k = Sculpt.new(model, frame, scale or 1, { shine = 0.03, solid = true })
	local stone, deep = rgb(168, 164, 142), rgb(128, 128, 112)
	local fur, stripe, cream = rgb(244, 150, 60), rgb(62, 44, 48), rgb(255, 236, 200)
	local moss, leaf = rgb(104, 164, 72), rgb(66, 146, 74)
	k:box(deep, 46, 2, 28, at(0, 0.9, 2), STONE)
	k:box(stone, 42, 1.4, 24, at(0, 2.4, 2), STONE)
	-- Corps du temple et grande frise.
	k:box(stone, 34, 14, 16, at(0, 9.6, 5), STONE)
	k:box(deep, 36, 2, 18, at(0, 17.4, 5), STONE)
	k:box(rgb(60, 180, 150), 34.4, 1.2, 16.4, at(0, 14.8, 5), SOFT)
	for i = -6, 6 do
		if math.abs(i) > 2 then
			k:box(GOLD, 1.3, 1.3, 0.5, at(i * 2.5, 14.8, -3.3, 0, 0, 45), METAL)
		end
	end
	-- Deux tours carrées coiffées de feuilles de pierre.
	for _, side in { -1, 1 } do
		k:group(at(side * 17, 3, -1), function()
			k:box(light(stone, 0.08), 8.1, 18, 8, at(0, 9, 0), STONE)
			k:box(deep, 9.4, 1.6, 9.4, at(0, 18.4, 0), STONE)
			k:box(stripe, 3, 5, 0.6, at(0, 11, -4), SOFT)
			k:box(rgb(255, 206, 110), 2.2, 4.2, 0.8, at(0, 11, -4), NEON)
			for i = 0, 3 do
				k:tri(
					rgb(60, 180, 150),
					7,
					6,
					1.2,
					at(0, 19.2, 0, 0, i * 90, 0) * at(0, 0, -3.6, -14, 0, 0),
					HARD
				)
			end
			k:ball(GOLD, 2.6, at(0, 22, 0), METAL)
			k:oval(moss, 8.4, 1.4, 5, at(-side * 1, 0.6, -4), SOFT)
			-- Lianes.
			for i = 0, 2 do
				k:oval(
					if i % 2 == 0 then leaf else moss,
					1.2,
					7 - i,
					0.8,
					at(-3 + i * 2.2, 14.4 - i, -4.2),
					SOFT
				)
			end
		end)
	end
	-- Tête de tigre : la gueule ouverte est la porte.
	k:group(at(0, 3, -5), function()
		k:oval(fur, 21, 17, 13, at(0, 12, 2), { mat = Enum.Material.Slate, solid = true })
		for _, side in { -1, 1 } do
			-- Oreilles, joues, rayures.
			k:oval(fur, 6, 6.6, 3, at(side * 7.6, 20, 1.6, 0, 0, side * -18), HARD)
			k:oval(rgb(255, 176, 170), 3.4, 4, 2.4, at(side * 7.5, 20, 0.6, 0, 0, side * -18), SOFT)
			k:oval(cream, 9, 7, 7, at(side * 3.6, 8.4, -3.6), HARD)
			for i = 0, 2 do
				k:oval(
					stripe,
					5 - i * 0.6,
					1.3,
					1.6,
					at(
						side * (9 - i * 0.1),
						13.4 - i * 2.6,
						-1.2 - i * 0.4,
						0,
						side * -50,
						side * (18 - i * 10)
					),
					SOFT
				)
			end
			-- Yeux verts qui brillent, sourcils.
			k:oval(stripe, 5, 3.4, 2, at(side * 4.6, 13.8, -3.4, 0, side * -18, side * 14), SOFT)
			k:oval(
				rgb(150, 255, 120),
				3.8,
				2.4,
				2,
				at(side * 4.6, 13.8, -3.8, 0, side * -18, side * 14),
				NEON
			)
			k:oval(INK, 0.9, 2.3, 0.9, at(side * 4.4, 13.8, -4.7), SOFT)
			k:oval(cream, 4.4, 1.6, 2, at(side * 4.8, 16.4, -3.2, 0, side * -18, side * 14), SOFT)
			-- Grands crocs.
			k:tri(WHITE, 1.9, 4.6, 1.5, at(side * 3.7, 6.6, -6.2, 0, 0, 180), HARD)
			k:tri(WHITE, 1.5, 2.6, 1.2, at(side * 3.4, 0.6, -7.6), HARD)
			for i = 0, 1 do
				k:cyl(
					cream,
					0.2,
					7,
					at(side * 9.6, 9 - i * 1.6, -6, 0, side * 20, 90 + side * (8 - i * 14)),
					SOFT
				)
			end
		end
		for i = -1, 1 do
			k:oval(
				stripe,
				1.4,
				5 - math.abs(i),
				1.4,
				at(i * 2.4, 19, -1.9 + math.abs(i) * 0.3, -34, 0, i * -8),
				SOFT
			)
		end
		k:oval(rgb(230, 100, 110), 4, 2.4, 2.4, at(0, 11, -6.4), SOFT)
		-- Gueule : trou sombre, mâchoire et langue-tapis.
		k:box(rgb(54, 26, 36), 8.4, 7, 1.4, at(0, 3.6, -4.8), SOFT)
		k:box(rgb(255, 150, 70), 5.4, 4.6, 1.5, at(0, 2.6, -4.8), { neon = true, alpha = 0.25 })
		k:oval(cream, 12, 3.4, 8, at(0, -0.6, -5), HARD)
		k:box(rgb(236, 92, 112), 4.8, 0.5, 9, at(0, 0.9, -8.6, -9, 0, 0), HARD)
		k:cyl(rgb(236, 92, 112), 4.8, 0.52, at(0, 0.2, -13), HARD)
	end)
	local glow = k:box(
		rgb(255, 180, 90),
		1,
		1,
		1,
		at(0, 6, -11),
		{ alpha = 1, solid = false, shadow = false }
	)
	Build.light(glow, rgb(255, 180, 90), 28, 1.4)
	-- Escalier, torches, mousse et feuilles géantes.
	for i = 0, 1 do
		k:box(if i == 0 then deep else stone, 14, 1, 3, at(0, 0.5 + i, -17 + i * 2.6), STONE)
	end
	for _, side in { -1, 1 } do
		torch(k, at(side * 9, 0, -15.4), if side == 1 then 22 else nil)
		for i = 0, 3 do
			k:oval(
				if i % 2 == 0 then leaf else moss,
				2.4,
				0.6,
				8,
				at(side * 23, 1.6, -7, -30, side * (-30 + i * 34), 0) * at(0, 0, -3.4),
				SOFT
			)
		end
		k:oval(moss, 9, 1.6, 7, at(side * 10, 18.6, 7), SOFT)
	end
	k:oval(leaf, 14, 2, 8, at(3, 18.8, 9), SOFT)
end

return Temples
