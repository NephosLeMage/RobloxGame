--!strict
-- Le dessin de tous les coffres (redessinés le 23/12, demande de Nephos : « refais ça avec
-- toutes les textures du jeu »). Chaque monde a un coffre de FORME unique : souche, bénitier,
-- igloo, tonneau, œuf de dragon..., toujours avec un cadenas devant (côté -Z) pour qu'on voie
-- que c'est un coffre. Tout est en Parts (voir shared/Sculpt), rien n'est solide.
--
-- Utilisé par ChestSystem (coffres dans les mondes et portés), BaseSystem (établis) et
-- FreeChestSystem.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local TexturePack = require(Shared:WaitForChild("TexturePack"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))

local ChestModels = {}

local CHEST_BASE_SIZE = 4.4 -- plus grande dimension (en studs) d'un coffre de rareté x1

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD
local NEON, METAL, WOOD, STONE = Sculpt.NEON, Sculpt.METAL, Sculpt.WOOD, Sculpt.STONE
local IRON = rgb(112, 116, 134)
local LEAF = rgb(95, 190, 80)

------------------------------------------------------------------------
-- Pièces communes
------------------------------------------------------------------------

-- Cadenas : corps arrondi, anse et trou de serrure. cf = son milieu, il regarde vers -Z.
local function lock(k: Kit, cf: CFrame, color: Color3?, size: number?)
	local c = color or GOLD
	k:group(cf * CFrame.new(), function()
		local s = size or 1
		local shade = dark(c, 0.3)
		k:box(c, 0.92 * s, 0.62 * s, 0.34 * s, at(0, 0.06 * s, 0), METAL)
		k:disc(c, 0.92 * s, 0.26 * s, at(0, -0.22 * s, 0), METAL)
		k:box(light(c, 0.4), 0.8 * s, 0.1 * s, 0.38 * s, at(0, 0.27 * s, 0), METAL)
		for _, x in { -0.27, 0.27 } do
			k:box(shade, 0.15 * s, 0.42 * s, 0.17 * s, at(x * s, 0.52 * s, 0), METAL)
		end
		k:box(shade, 0.69 * s, 0.16 * s, 0.19 * s, at(0, 0.77 * s, 0), METAL)
		k:disc(INK, 0.26 * s, 0.4 * s, at(0, -0.02 * s, 0))
		k:box(INK, 0.12 * s, 0.32 * s, 0.4 * s, at(0, -0.2 * s, 0))
	end)
end

-- Coffre classique : caisse en planches, couvercle bombé, bandes et coins en métal.
-- Le bas est à y = -1.3, le dessus du couvercle à y = 2.55.
local function classic(k: Kit, wood: Color3, lid: Color3, metal: Color3, look: Look?)
	local plank = look or WOOD
	k:box(wood, 4, 2.2, 2.8, at(0, 0, 0), {
		mat = plank.mat,
		shine = plank.shine,
		shadow = true,
		name = "Corps",
	})
	k:box(metal, 4.3, 0.36, 3.1, at(0, -1.12, 0), METAL)
	-- Joints entre les planches.
	for _, y in { -0.42, 0.24 } do
		k:box(dark(wood, 0.45), 4.11, 0.09, 2.88, at(0, y, 0))
	end
	-- Couvercle bombé et ses planches.
	k:cyl(lid, 2.86, 4.07, at(0, 1.1, 0, 0, 0, 90), plank)
	for _, tilt in { -52, -18, 18, 52 } do
		k:box(dark(lid, 0.4), 4.14, 0.07, 0.09, at(0, 1.1, 0, tilt, 0, 0) * at(0, 1.43, 0))
	end
	k:box(metal, 4.32, 0.3, 3.12, at(0, 1.02, 0), METAL)
	-- Deux bandes de métal, avec leurs clous.
	for _, x in { -1.2, 1.2 } do
		k:box(metal, 0.52, 2.16, 2.98, at(x, 0.02, 0), METAL)
		k:cyl(metal, 3.06, 0.56, at(x, 1.1, 0, 0, 0, 90), METAL)
		for _, y in { -0.7, 0.55 } do
			k:ball(light(metal, 0.55), 0.24, at(x, y, -1.49), METAL)
		end
	end
	-- Coins.
	for _, x in { -1.86, 1.86 } do
		for _, z in { -1.27, 1.27 } do
			k:box(light(metal, 0.12), 0.5, 2.1, 0.5, at(x, -0.02, z), METAL)
		end
	end
	k:box(light(metal, 0.2), 1.15, 0.95, 0.16, at(0, 0.98, -1.58), METAL)
end

-- Petit champignon rouge à pois.
local function mushroom(k: Kit, cf: CFrame, s: number, cap: Color3)
	k:cyl(rgb(250, 238, 215), 0.34 * s, 0.7 * s, cf * at(0, 0.35 * s, 0))
	k:oval(cap, 1.1 * s, 0.62 * s, 1.1 * s, cf * at(0, 0.78 * s, 0))
	for i = 0, 2 do
		k:ball(WHITE, 0.22 * s, cf * at(0, 0, 0, 0, i * 120 + 20, 0) * at(0, 0.98 * s, -0.33 * s))
	end
end

-- Touffe de feuilles pointues.
local function tuft(k: Kit, cf: CFrame, s: number, color: Color3)
	for i, lean in { -24, 4, 28 } do
		k:oval(
			if i == 2 then light(color, 0.2) else color,
			0.26 * s,
			1.1 * s,
			0.2 * s,
			cf * at((i - 2) * 0.16 * s, 0.4 * s, i * 0.04 * s, 0, 0, -lean)
		)
	end
end

------------------------------------------------------------------------
-- Un dessin par monde
------------------------------------------------------------------------

local SHAPES: { [string]: (k: Kit, color: Color3) -> () } = {}

-- Prairie : le coffre au trésor en bois, avec des pièces d'or et des fleurs à ses pieds.
SHAPES.prairie = function(k: Kit, c: Color3)
	classic(k, c, light(c, 0.12), IRON)
	k:coins(0.5, 4, 0.62, at(1.75, -1.3, -1.95))
	k:bloom(rgb(255, 255, 255), 0.95, at(-1.85, -0.75, -1.85, -25, 0, 10))
	k:bloom(rgb(255, 130, 170), 0.75, at(-1.2, -0.95, -2, -30, 0, 0))
	tuft(k, at(-2.05, -1.3, -1.35), 0.9, LEAF)
	tuft(k, at(2.1, -1.3, 1.1), 0.9, LEAF)
	lock(k, at(0, 0.62, -1.78))
end

-- Forêt : une souche creuse avec ses cernes, de la mousse, du lierre et des champignons.
SHAPES.foret = function(k: Kit, _c: Color3)
	local bark = rgb(122, 82, 48)
	local ring = rgb(232, 194, 132)
	k:cyl(bark, 3.5, 2.6, at(0, 0, 0), { mat = Enum.Material.Wood, shadow = true, name = "Corps" })
	-- Écorce en côtes, une sur deux plus foncée.
	around(12, 1.72, 0, function(cf, i)
		k:box(
			if i % 2 == 0 then dark(bark, 0.28) else light(bark, 0.08),
			0.56,
			2.45 + (i % 3) * 0.12,
			0.3,
			cf * at(0, 0, 0, 0, 0, (i % 3 - 1) * 3)
		)
	end)
	k:cyl(ring, 3.1, 0.3, at(0, 1.3, 0))
	k:cyl(dark(ring, 0.22), 2.2, 0.38, at(0, 1.3, 0))
	k:cyl(ring, 1.7, 0.46, at(0, 1.3, 0))
	k:cyl(dark(ring, 0.22), 0.8, 0.54, at(0, 1.3, 0))
	-- Racines.
	around(5, 1.95, -1.12, function(cf, i)
		k:oval(dark(bark, 0.12), 0.8, 0.8, 1.9, cf * at(0, 0, 0, -14, i * 7 - 14, 0))
	end, 36)
	-- Mousse et lierre.
	for _, a in { 60, 175, 290 } do
		k:oval(LEAF, 1.6, 0.42, 1, at(0, 0, 0, 0, a, 0) * at(0, 1.42, -1.3))
		k:oval(light(LEAF, 0.15), 0.7, 0.9, 0.3, at(0, 0, 0, 0, a + 12, 0) * at(0, 1.05, -1.78))
	end
	mushroom(k, at(0.75, 1.42, 0.35), 1.25, rgb(240, 70, 65))
	mushroom(k, at(-0.55, 1.42, 0.75, 0, 0, 8), 0.8, rgb(255, 150, 60))
	lock(k, at(0, 0.05, -2.05))
end

-- Plage : un bénitier entrouvert, avec ses côtes, une grosse perle et du corail.
SHAPES.plage = function(k: Kit, c: Color3)
	local inside = rgb(255, 228, 220)
	local rim = light(c, 0.35)
	k:oval(c, 4.2, 1.5, 3.4, at(0, -0.55, 0), { shadow = true, name = "Corps" })
	k:oval(inside, 3.7, 0.6, 2.9, at(0, -0.12, 0))
	-- Côtes de la coquille du bas, en éventail.
	for i = -3, 3 do
		k:oval(
			if i % 2 == 0 then rim else c,
			0.78,
			0.95,
			1.5,
			at(0, -0.35, 0.9, 0, -i * 24, 0) * at(0, 0, -2.05, 12, 0, 0)
		)
	end
	-- Coquille du haut, ouverte, avec les mêmes côtes.
	k:group(at(0, -0.15, 1.45, 48, 0, 0), function()
		k:oval(light(c, 0.08), 4.2, 1.2, 3.3, at(0, 0.35, -1.6))
		k:oval(inside, 3.6, 0.7, 2.8, at(0, 0.02, -1.6))
		for i = -3, 3 do
			k:oval(
				if i % 2 == 0 then rim else c,
				0.74,
				0.8,
				2.6,
				at(0, 0.55, 0, 0, -i * 17, 0) * at(0, 0, -2, -8, 0, 0)
			)
		end
	end)
	k:ball(rgb(255, 250, 252), 1.5, at(0, 0.55, -0.35), { shine = 0.35 })
	k:ball(WHITE, 0.3, at(-0.32, 0.95, -0.95), NEON)
	-- Corail et étoile de mer.
	local coral = rgb(255, 105, 125)
	for i, lean in { 32, -6, -40 } do
		k:tube(
			{ coral, light(coral, 0.15) },
			{ 0.2, 0.17, 0.15 },
			1.5 - i * 0.12,
			20,
			at(-1.75, -0.5, -0.9, -10, 0, lean)
		)
	end
	k:star(rgb(255, 170, 60), 1.3, 0.2, at(1.75, -0.95, -1.35, 38, -30, 0))
	lock(k, at(0, -0.42, -2.05), rgb(255, 215, 110))
end

-- Désert : un coffre de pharaon en or, rayé de bleu, avec un scarabée ailé.
SHAPES.desert = function(k: Kit, c: Color3)
	local blue = rgb(40, 130, 220)
	local turquoise = rgb(60, 215, 210)
	k:box(
		c,
		3.9,
		2.1,
		2.8,
		at(0, 0, 0),
		{ mat = Enum.Material.Foil, shine = 0.3, shadow = true, name = "Corps" }
	)
	k:box(dark(c, 0.2), 4.4, 0.4, 3.3, at(0, -1.15, 0), METAL)
	k:box(turquoise, 4.12, 0.22, 3.02, at(0, -0.82, 0))
	-- Couvercle à pans, rayé comme la coiffe d'un pharaon.
	k:box(dark(c, 0.12), 4.3, 0.38, 3.2, at(0, 1.14, 0), METAL)
	for i = -3, 3 do
		local color = if i % 2 == 0 then c else blue
		k:group(at(i * 0.57, 1.32, 0, 0, 90, 0), function()
			k:tri(color, 3 + (i % 2) * 0.08, 1.05 + (i % 2) * 0.05, 0.57, at(0, 0, 0), METAL)
		end)
	end
	k:gem(turquoise, 0.95, at(0, 2.75, 0))
	-- Colonnes aux coins.
	for _, x in { -1.88, 1.88 } do
		for _, z in { -1.34, 1.34 } do
			k:cyl(light(c, 0.2), 0.5, 1.95, at(x, 0.02, z), METAL)
			k:cyl(blue, 0.58, 0.26, at(x, 0.5, z))
			k:cyl(blue, 0.58, 0.26, at(x, -0.35, z))
		end
	end
	-- Scarabée ailé sur le devant.
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			k:oval(
				if i == 1 then blue else turquoise,
				1.15 - i * 0.18,
				0.26,
				0.16,
				at(side * (0.92 - i * 0.05), 0.55 - i * 0.24, -1.44, 0, 0, side * (18 - i * 14))
			)
		end
	end
	k:oval(rgb(255, 90, 60), 0.5, 0.5, 0.3, at(0, 0.82, -1.45), NEON)
	lock(k, at(0, 0.02, -1.62), light(c, 0.15))
end

-- Canyon : un coffre taillé dans la roche rouge, fissures de braise et petit cactus fleuri.
SHAPES.canyon = function(k: Kit, c: Color3)
	local deep = dark(c, 0.3)
	local pale = light(c, 0.22)
	local ember = rgb(255, 150, 50)
	k:box(
		c,
		3.9,
		2.2,
		2.9,
		at(0, 0, 0),
		{ mat = Enum.Material.Sandstone, shadow = true, name = "Corps" }
	)
	-- Couches de pierre, chacune sa largeur.
	k:box(deep, 4.4, 0.6, 3.4, at(0, -1.05, 0, 0, 2, 0), STONE)
	k:box(pale, 4.05, 0.34, 3.06, at(0, -0.35, 0, 0, -1, 0), STONE)
	k:box(deep, 4.02, 0.24, 3.02, at(0, 0.42, 0), STONE)
	-- Couvercle : trois dalles empilées, un peu de travers.
	k:box(pale, 4.5, 0.55, 3.5, at(0, 1.3, 0, 0, 3, 1.5), STONE)
	k:box(c, 3.7, 0.55, 2.8, at(-0.1, 1.82, 0.05, 0, -5, -2), STONE)
	k:box(pale, 2.4, 0.42, 1.8, at(-0.35, 2.26, 0.1, 0, 9, 1), STONE)
	-- Gros cailloux au pied.
	for _, r in
		{
			{ -2.1, -1.35, 1, 35 },
			{ 2.15, -0.75, 1.2, 20 },
			{ 1.9, 1.45, 0.95, 60 },
			{ -1.9, 1.5, 1.1, 10 },
		}
	do
		k:box(
			if r[4] > 30 then deep else c,
			r[3] * 1.15,
			r[3] * 0.95,
			r[3],
			at(r[1], -1.05, r[2], 12, r[4], 8),
			STONE
		)
	end
	-- Fissures qui brillent.
	for _, side in { -1, 1 } do
		k:box(ember, 0.13, 0.75, 0.08, at(side * 1.35, 0.05, -1.5, 0, 0, side * 24), NEON)
		k:box(ember, 0.13, 0.6, 0.08, at(side * 1.36, -0.55, -1.52, 0, 0, side * -30), NEON)
		k:box(ember, 0.11, 0.4, 0.08, at(side * 1.62, 0.02, -1.51, 0, 0, side * 62), NEON)
	end
	-- Petit cactus fleuri sur le couvercle.
	local green = rgb(80, 175, 95)
	k:oval(green, 0.75, 1.5, 0.75, at(0.95, 2.6, 0.15))
	k:oval(light(green, 0.1), 0.42, 0.8, 0.42, at(1.42, 2.75, 0.15, 0, 0, -28))
	k:oval(light(green, 0.1), 0.38, 0.65, 0.38, at(0.5, 2.55, 0.12, 0, 0, 32))
	k:bloom(rgb(255, 120, 175), 0.62, at(0.95, 3.35, 0.15))
	lock(k, at(0, 0.1, -1.72), rgb(225, 150, 70))
end

-- Neige : un igloo en blocs de neige, avec son tunnel, des stalactites et un pingouin.
SHAPES.neige = function(k: Kit, c: Color3)
	local snow = rgb(246, 250, 255)
	local seam = rgb(188, 214, 244)
	k:oval(snow, 4.2, 3.7, 4.2, at(0, -0.6, 0), { shadow = true, name = "Corps" })
	k:cyl(snow, 4.18, 0.9, at(0, -1.05, 0))
	k:cyl(rgb(228, 240, 255), 4.9, 0.36, at(0, -1.52, 0))
	k:cyl(rgb(228, 240, 255), 3.6, 0.94, at(0, -2.0, 0), { name = "Dessous" })
	-- Joints des blocs de neige : trois anneaux et des traits décalés.
	for _, y in { -0.62, 0.05, 0.68 } do
		local r = 2.1 * math.sqrt(1 - ((y + 0.6) / 1.85) ^ 2)
		k:cyl(seam, r * 2 + 0.07, 0.09, at(0, y, 0))
	end
	for row, y in { -0.98, -0.28, 0.37 } do
		local r = 2.1 * math.sqrt(1 - (math.max(0, y + 0.6) / 1.85) ^ 2)
		around(6, r - 0.02, y, function(cf, i)
			if row == 3 or i ~= 0 then
				k:box(seam, 0.09, 0.62, 0.14, cf * at(0, 0, 0, (row - 1) * 18, 0, 0))
			end
		end, row * 30)
	end
	-- Tunnel : arche de neige et porte sombre.
	k:disc(snow, 2.05, 1.5, at(0, -0.45, -1.95))
	k:box(snow, 2.05, 0.95, 1.46, at(0, -0.92, -1.95))
	k:disc(rgb(48, 74, 128), 1.4, 0.1, at(0, -0.45, -2.72))
	k:box(rgb(48, 74, 128), 1.4, 0.92, 0.08, at(0, -0.92, -2.72))
	for i, x in { -0.62, -0.2, 0.28, 0.66 } do
		k:tri(
			rgb(150, 215, 255),
			0.26,
			0.45 + (i % 2) * 0.25,
			0.14,
			at(x, 0.35 - math.abs(x) * 0.45, -2.74, 0, 0, 180),
			{ glass = true, alpha = 0.15 }
		)
	end
	-- Flocon lumineux au sommet.
	for i = 0, 2 do
		k:box(light(c, 0.25), 0.16, 1.5, 0.16 + i * 0.04, at(0, 1.95, 0, 0, 0, i * 60), NEON)
	end
	k:gem(WHITE, 0.45, at(0, 1.95, 0))
	-- Petit pingouin qui garde l'entrée.
	local ink = rgb(52, 62, 92)
	k:oval(ink, 0.95, 1.2, 0.85, at(1.85, -0.8, -1.85, 0, 18, 0))
	k:oval(WHITE, 0.7, 0.95, 0.4, at(1.93, -0.86, -2.12, 0, 18, 0))
	for _, side in { -1, 1 } do
		k:ball(
			INK,
			0.13,
			at(1.94, -0.5, -2.22, 0, 18, 0) * at(side * 0.17, 0, 0),
			{ smooth = true }
		)
		k:oval(
			rgb(255, 160, 50),
			0.32,
			0.12,
			0.42,
			at(1.94, -1.36, -2.2, 0, 18, 0) * at(side * 0.2, 0, 0)
		)
	end
	k:oval(rgb(255, 160, 50), 0.24, 0.14, 0.3, at(1.97, -0.62, -2.32, 0, 18, 0))
	lock(k, at(0, -0.72, -2.95))
end

-- Glacier : un bloc de glace où dort une étoile, hérissé de grands cristaux.
SHAPES.glacier = function(k: Kit, c: Color3)
	local shine = rgb(170, 240, 255)
	k:box(
		c,
		3.6,
		2.4,
		3,
		at(0, 0, 0),
		{ mat = Enum.Material.Ice, alpha = 0.35, shadow = true, name = "Corps" }
	)
	k:box(light(c, 0.55), 4, 0.5, 3.4, at(0, -1.2, 0))
	k:star(rgb(255, 225, 110), 1.7, 0.4, at(0, -0.1, 0, 0, 0, 8), NEON)
	-- Couvercle de glace et neige qui déborde.
	k:box(light(c, 0.3), 3.95, 0.55, 3.35, at(0, 1.3, 0), { mat = Enum.Material.Ice })
	k:box(WHITE, 3.5, 0.3, 2.9, at(0, 1.62, 0))
	for i, x in { -1.45, -0.75, 0.8, 1.5 } do
		k:oval(WHITE, 0.75, 0.55 + (i % 2) * 0.35, 0.35, at(x, 1.36, -1.66))
	end
	-- Arêtes claires.
	for _, x in { -1.8, 1.8 } do
		for _, z in { -1.5, 1.5 } do
			k:box(light(c, 0.65), 0.22, 2, 0.22, at(x, 0.02, z), { neon = true, alpha = 0.25 })
		end
	end
	k:crystal(shine, 1.05, 2.9, at(0, 1.5, 0.35, 0, 30, 0))
	k:crystal(c, 0.8, 2.1, at(-0.95, 1.45, 0.5, 6, 10, 24))
	k:crystal(light(c, 0.2), 0.75, 1.9, at(0.95, 1.45, 0.1, -4, 50, -25))
	k:crystal(shine, 0.6, 1.4, at(0.5, 1.45, 1.05, 28, 20, -8))
	k:crystal(shine, 0.55, 1.5, at(-2.05, -1.1, -0.6, 0, 20, 32))
	k:crystal(c, 0.55, 1.3, at(2.05, -1.1, 0.7, 0, 40, -34))
	lock(k, at(0, 0.12, -1.76), rgb(190, 235, 255))
end

-- Marais : un vieux tonneau cerclé de fer ; une grenouille se repose sur son nénuphar.
SHAPES.marais = function(k: Kit, _c: Color3)
	local wood = rgb(132, 96, 58)
	local metal = rgb(86, 94, 100)
	local green = rgb(95, 190, 75)
	k:cyl(wood, 3.2, 2.9, at(0, 0, 0), { mat = Enum.Material.Wood, shadow = true, name = "Corps" })
	-- Douves bombées.
	around(10, 1.5, 0, function(cf, i)
		k:oval(if i % 2 == 0 then wood else dark(wood, 0.2), 1.02, 3.1, 0.72, cf, WOOD)
	end)
	for _, hoop in { { -1.12, 3.42 }, { -0.5, 3.86 }, { 0.5, 3.86 }, { 1.12, 3.42 } } do
		k:cyl(metal, hoop[2], 0.24, at(0, hoop[1], 0), METAL)
	end
	k:cyl(dark(wood, 0.45), 2.75, 0.2, at(0, 1.42, 0))
	-- Nénuphar, fleur et grenouille.
	k:cyl(rgb(70, 150, 70), 2.5, 0.16, at(0, 1.58, 0))
	k:bloom(rgb(255, 165, 215), 0.95, at(-0.85, 1.8, 0.45))
	k:oval(green, 1.35, 0.95, 1.2, at(0.2, 2.05, -0.1))
	k:oval(light(green, 0.45), 1.05, 0.55, 0.4, at(0.2, 1.92, -0.56))
	for _, side in { -1, 1 } do
		k:ball(green, 0.52, at(0.2 + side * 0.38, 2.5, -0.3))
		k:oval(green, 0.42, 0.36, 0.95, at(0.2 + side * 0.66, 1.82, -0.05, 0, side * 14, 0))
	end
	k:eyes(0.38, 0.34, at(0.2, 2.53, -0.5))
	k:smile(0.7, at(0.2, 2.08, -0.72))
	-- Algues et racines au pied.
	for _, a in { 38, 160, 322 } do
		tuft(k, at(0, 0, 0, 0, a, 0) * at(0, -1.45, -1.95), 1.05, rgb(88, 158, 74))
	end
	lock(k, at(0, 0, -2.06))
end

-- Champignons : une maison champignon, porte ronde, fenêtre allumée et petits champignons.
SHAPES.champignons = function(k: Kit, c: Color3)
	local stem = rgb(250, 236, 210)
	k:cyl(stem, 2.5, 2.4, at(0, -0.2, 0), { shadow = true, name = "Corps" })
	k:oval(stem, 3.1, 1.3, 3.1, at(0, -1.05, 0))
	-- Lamelles, puis chapeau en deux tons.
	k:cyl(light(c, 0.65), 4, 0.3, at(0, 0.92, 0))
	k:oval(dark(c, 0.14), 4.9, 1.7, 4.9, at(0, 1.3, 0))
	k:oval(c, 4.5, 2.7, 4.5, at(0, 1.55, 0))
	for i, spot in
		{
			{ 12, 0.9, 0.95 },
			{ 78, 1.55, 0.75 },
			{ 140, 1, 1 },
			{ 205, 1.6, 0.7 },
			{ 262, 0.95, 0.9 },
			{ 322, 1.6, 0.65 },
		}
	do
		-- Pois posés sur la boule du chapeau.
		local r = spot[2]
		local y = 1.55 + 1.35 * math.sqrt(1 - (r / 2.25) ^ 2)
		k:oval(
			if i % 2 == 0 then rgb(255, 246, 232) else WHITE,
			spot[3],
			0.3,
			spot[3],
			at(0, 0, 0, 0, spot[1], 0) * at(0, y, -r, -math.deg(math.asin(r / 2.25)) * 0.62, 0, 0)
		)
	end
	k:oval(WHITE, 1, 0.32, 1, at(0, 2.86, 0))
	-- Porte ronde, avec son cadre, et fenêtre allumée.
	k:disc(rgb(120, 74, 44), 1.7, 0.3, at(0, -0.62, -1.3), WOOD)
	k:disc(rgb(176, 112, 66), 1.4, 0.4, at(0, -0.62, -1.3), WOOD)
	for _, side in { -1, 1 } do
		k:group(at(0, 0, 0, 0, side * 62, 0), function()
			k:disc(rgb(150, 96, 56), 0.85, 0.3, at(0, -0.1, -1.24))
			k:disc(rgb(255, 224, 120), 0.6, 0.38, at(0, -0.1, -1.24), NEON)
		end)
	end
	mushroom(k, at(-1.75, -1.4, -0.85), 1, light(c, 0.25))
	mushroom(k, at(1.8, -1.4, -0.5), 0.75, rgb(255, 170, 70))
	tuft(k, at(1.35, -1.4, -1.3), 0.8, LEAF)
	lock(k, at(0, -0.55, -1.68))
end

-- Cristaux : une géode ouverte, tapissée de cristaux violets qui jaillissent.
SHAPES.cristaux = function(k: Kit, c: Color3)
	local rock = rgb(92, 82, 108)
	local pink = rgb(255, 140, 245)
	k:oval(
		rock,
		4,
		2.7,
		3.5,
		at(0, -0.15, 0),
		{ mat = Enum.Material.Slate, shadow = true, name = "Corps" }
	)
	-- Bord cassé de la géode, clair à l'intérieur.
	around(9, 1.62, 0.72, function(cf, i)
		k:box(
			if i % 2 == 0 then light(rock, 0.18) else rock,
			1.15,
			0.8 + (i % 3) * 0.2,
			0.55,
			cf * at(0, 0, 0, -16, 0, (i % 3 - 1) * 8),
			STONE
		)
	end)
	k:cyl(light(c, 0.35), 2.9, 0.3, at(0, 0.82, 0), NEON)
	for _, r in
		{
			{ -1.7, -1.1, 0.9, 1 },
			{ 1.75, -1.15, 0.7, 0.85 },
			{ 1.4, -1.1, -1.35, 0.7 },
			{ -1.5, -1.15, -1.2, 0.75 },
		}
	do
		k:box(
			dark(rock, 0.15),
			r[4] * 1.3,
			r[4],
			r[4] * 1.1,
			at(r[1], r[2], r[3], 10, r[1] * 40, 14),
			STONE
		)
	end
	k:crystal(c, 1.05, 2.9, at(0, 0.75, 0.1, 0, 25, 0))
	k:crystal(light(c, 0.25), 0.8, 2.2, at(-0.75, 0.75, 0.3, 8, 10, 24))
	k:crystal(pink, 0.72, 1.95, at(0.8, 0.75, -0.05, -6, 45, -26))
	k:crystal(c, 0.65, 1.7, at(0.3, 0.75, 0.85, 26, 0, -10))
	k:crystal(pink, 0.58, 1.45, at(-0.35, 0.75, -0.75, -28, 20, 10))
	k:crystal(light(c, 0.25), 0.5, 1.2, at(1.35, 0.55, 0.65, 20, 30, -40))
	k:crystal(c, 0.5, 1.2, at(-1.4, 0.55, -0.35, -10, 0, 42))
	k:crystal(pink, 0.45, 1, at(-1.95, -1.1, -0.3, 0, 30, 30))
	lock(k, at(0, -0.3, -1.86), rgb(255, 150, 245))
end

-- Bonbons : un cupcake géant, papier plissé, crème en spirale, cerise et vermicelles.
SHAPES.bonbons = function(k: Kit, c: Color3)
	local cream = rgb(255, 240, 248)
	k:cyl(c, 3, 2, at(0, -0.35, 0), { shadow = true, name = "Corps" })
	-- Plis du papier, un sur deux blanc.
	around(14, 1.5, -0.35, function(cf, i)
		k:box(
			if i % 2 == 0 then WHITE else light(c, 0.15),
			0.62,
			2.02,
			0.32,
			cf * at(0, 0, 0, -9, 0, 0)
		)
	end)
	k:cyl(light(c, 0.5), 3.6, 0.24, at(0, 0.62, 0))
	-- Crème en spirale : des boules qui montent en rétrécissant.
	local n = 14
	for i = 0, n - 1 do
		local t = i / (n - 1)
		local a = t * math.pi * 5.2
		local r = 1.38 * (1 - t) ^ 0.85
		k:ball(
			if i % 2 == 0 then cream else light(c, 0.55),
			1.5 - t * 0.72,
			at(math.cos(a) * r, 0.88 + t * 1.75, math.sin(a) * r)
		)
	end
	k:oval(cream, 2.4, 1.9, 2.4, at(0, 1.2, 0))
	-- Cerise.
	k:ball(rgb(232, 32, 62), 0.95, at(0, 3.02, 0), { shine = 0.18 })
	k:ball(WHITE, 0.2, at(-0.2, 3.25, -0.36), NEON)
	k:tube({ rgb(92, 150, 62) }, { 0.07, 0.06, 0.06 }, 0.8, 50, at(0, 3.4, 0, 0, 60, -10))
	-- Vermicelles.
	for i, color in
		{
			rgb(255, 90, 90),
			rgb(90, 200, 255),
			rgb(255, 220, 60),
			rgb(120, 230, 120),
			rgb(200, 120, 255),
			rgb(255, 150, 60),
			rgb(90, 200, 255),
		}
	do
		k:box(
			color,
			0.15,
			0.15,
			0.48,
			at(0, 0, 0, 0, i * 51, 0)
				* at(0, 1.34 + (i % 2) * 0.5, -1.78 + (i % 2) * 0.42, 40, i * 40, 0),
			NEON
		)
	end
	-- Un sucre d'orge planté dans la crème.
	for i = 0, 4 do
		k:cyl(
			if i % 2 == 0 then rgb(235, 45, 65) else WHITE,
			0.3,
			0.42,
			at(1.15, 1.5, 0.75, 14, 0, -20) * at(0, i * 0.41, 0)
		)
	end
	lock(k, at(0, -0.45, -1.92), rgb(255, 205, 90))
end

-- Ruines : une amphore antique, frises, runes lumineuses, anses courbes et lierre.
SHAPES.ruines = function(k: Kit, c: Color3)
	local deep = dark(c, 0.28)
	local clay = light(c, 0.12)
	local rune = rgb(90, 255, 205)
	k:oval(
		clay,
		3.3,
		3.1,
		3.3,
		at(0, 0, 0),
		{ mat = Enum.Material.Sandstone, shadow = true, name = "Corps" }
	)
	k:cyl(deep, 1.9, 0.5, at(0, -1.5, 0), STONE)
	k:cyl(clay, 2.4, 0.3, at(0, -1.75, 0), STONE)
	-- Frises.
	k:cyl(deep, 3.28, 0.2, at(0, 0.52, 0))
	k:cyl(deep, 3.28, 0.2, at(0, -0.5, 0))
	around(8, 1.58, 0, function(cf, i)
		if i ~= 0 then
			k:box(rune, 0.42, 0.42, 0.18, cf * at(0, 0, 0, 0, 0, 45), NEON)
		end
	end)
	-- Col, lèvre et couvercle.
	k:cyl(clay, 1.45, 0.9, at(0, 1.65, 0), STONE)
	k:cyl(deep, 1.6, 0.16, at(0, 1.5, 0))
	k:cyl(deep, 2, 0.3, at(0, 2.15, 0), STONE)
	k:oval(clay, 1.7, 0.7, 1.7, at(0, 2.32, 0), STONE)
	k:ball(rune, 0.5, at(0, 2.82, 0), NEON)
	-- Anses courbes.
	for _, side in { -1, 1 } do
		k:tube(
			{ deep },
			{ 0.2, 0.2, 0.2, 0.2, 0.2 },
			2.7,
			165,
			at(side * 0.7, 1.75, 0, 0, side * 90, 0) * at(0, 0, 0, 65, 0, 0),
			STONE
		)
	end
	-- Lierre et cailloux au pied.
	for i = 0, 4 do
		k:oval(
			if i % 2 == 0 then LEAF else light(LEAF, 0.2),
			0.62,
			0.52,
			0.22,
			at(0, 0, 0, 0, -38 - i * 9, 0)
				* at(0, 1.05 - i * 0.5, -1.36 - math.sin(i * 0.8) * 0.3, 0, 0, i * 40)
		)
	end
	for _, r in { { -1.5, -1.2, 0.7 }, { 1.6, -0.9, 0.85 }, { 1.2, 1.3, 0.75 } } do
		k:box(c, r[3] * 1.3, r[3] * 0.8, r[3], at(r[1], -1.65, r[2], 8, r[1] * 30, 10), STONE)
	end
	lock(k, at(0, 0.02, -1.88), rgb(120, 245, 205))
end

-- Cendres : un chaudron de fonte plein de lave qui bouillonne, sur des braises.
SHAPES.cendres = function(k: Kit, c: Color3)
	local iron = rgb(62, 56, 68)
	local hot = rgb(255, 190, 70)
	k:oval(iron, 3.9, 3.1, 3.9, at(0, 0, 0), { shadow = true, name = "Corps" })
	k:cyl(light(iron, 0.14), 3.75, 0.42, at(0, 1.08, 0), METAL)
	k:cyl(dark(iron, 0.3), 3.25, 0.5, at(0, 1.1, 0))
	k:cyl(light(iron, 0.1), 3.98, 0.2, at(0, 0.1, 0), METAL)
	around(8, 1.97, 0.1, function(cf, i)
		if i ~= 0 then
			k:ball(light(iron, 0.4), 0.26, cf, METAL)
		end
	end)
	-- Lave, bulles et coulures.
	k:oval(c, 3.05, 0.9, 3.05, at(0, 1.25, 0), NEON)
	for _, b in
		{ { -0.65, 0.35, 0.8 }, { 0.75, -0.35, 0.62 }, { 0.25, 0.85, 0.5 }, { -0.25, -0.75, 0.42 } }
	do
		k:ball(hot, b[3], at(b[1], 1.62, b[2]), NEON)
	end
	for i, a in { 32, 118, 205, 300 } do
		k:group(at(0, 0, 0, 0, a, 0), function()
			k:oval(c, 0.55, 1 + (i % 2) * 0.5, 0.34, at(0, 0.72 - (i % 2) * 0.2, -1.9), NEON)
			k:ball(hot, 0.3, at(0, 0.2 - (i % 2) * 0.42, -1.99), NEON)
		end)
	end
	-- Pieds, anses et braises dessous.
	around(3, 1.35, -1.45, function(cf)
		k:oval(iron, 0.62, 1.1, 0.62, cf * at(0, 0, 0, 14, 0, 0))
	end, 60)
	for _, side in { -1, 1 } do
		k:tube(
			{ light(iron, 0.25) },
			{ 0.13, 0.13, 0.13, 0.13 },
			1.7,
			190,
			at(side * 1.85, 0.95, 0, 0, side * 90, 0) * at(0, 0, 0, 70, 0, 0),
			METAL
		)
	end
	around(6, 0.95, -1.75, function(cf, i)
		k:box(
			if i % 2 == 0 then rgb(255, 120, 40) else rgb(80, 62, 66),
			0.75,
			0.4,
			0.62,
			cf * at(0, 0, 0, 0, i * 25, 10),
			if i % 2 == 0 then NEON else STONE
		)
	end)
	lock(k, at(0, -0.15, -2.08), rgb(255, 170, 60))
end

-- Volcan : un œuf de dragon à écailles, cornes et fissures de lave, tenu par des griffes.
SHAPES.volcan = function(k: Kit, c: Color3)
	c = c:Lerp(rgb(225, 60, 60), 0.3) -- la couleur du monde, un peu plus vive
	local plate = light(c, 0.22)
	local bone = rgb(255, 236, 200)
	local lava = rgb(255, 150, 40)
	local stone = rgb(70, 54, 62)
	k:oval(c, 3.1, 4, 3.1, at(0, 0.45, 0), { shadow = true, name = "Corps" })
	-- Rangées d'écailles posées sur l'œuf.
	for row, y in { -0.35, 0.45, 1.25, 1.9 } do
		local r = 1.55 * math.sqrt(1 - ((y - 0.45) / 2) ^ 2)
		local n = if row == 4 then 5 else 7
		around(n, r - 0.02, y, function(cf, i)
			if not (i == 0 and row <= 2) then
				k:oval(
					if (i + row) % 2 == 0 then plate else dark(c, 0.16),
					0.98,
					0.8,
					0.26,
					cf * at(0, 0, 0, (y - 0.45) * -24, 0, 0)
				)
			end
		end, if row % 2 == 0 then 180 / n else 0)
	end
	-- Fissure qui laisse voir la lave.
	for _, z in { { 0.12, 1.62, 22, 0.62 }, { -0.06, 1.18, -32, 0.55 }, { 0.2, 0.82, 38, 0.5 } } do
		local r = 1.6 * math.sqrt(1 - ((z[2] - 0.45) / 2.05) ^ 2)
		k:box(lava, 0.17, z[4], 0.2, at(z[1], z[2], -r - 0.05, (z[2] - 0.45) * -26, 0, z[3]), NEON)
	end
	-- Cornes et crête.
	for _, side in { -1, 1 } do
		k:tube(
			{ bone, light(bone, 0.4) },
			{ 0.3, 0.24, 0.17, 0.1 },
			1.7,
			40,
			at(side * 0.62, 2, 0.1, 0, side * 90, 0) * at(0, 0, 0, 18, 0, 0)
		)
	end
	for i, y in { 1.95, 1.3, 0.6 } do
		k:tri(
			lava,
			0.7,
			0.62,
			0.22,
			at(0, y, 1.5 - (i == 1 and 0.4 or 0), 62 - i * 6, 0, 0) * at(0, 0.05, 0, 0, 90, 0),
			NEON
		)
	end
	-- Socle de roche et griffes.
	k:cyl(stone, 3.4, 0.6, at(0, -1.6, 0), STONE)
	k:cyl(lava, 2.7, 0.7, at(0, -1.58, 0), NEON)
	around(4, 1.62, -1.35, function(cf)
		k:tube(
			{ dark(stone, 0.2) },
			{ 0.38, 0.32, 0.2 },
			1.9,
			62,
			cf * at(0, 0, 0, -28, 0, 0),
			STONE
		)
	end, 45)
	lock(k, at(0, 0.05, -1.86), rgb(255, 180, 60))
end

-- Étoiles : une lanterne dorée où brille une étoile, sous un toit de nuit étoilée.
SHAPES.etoiles = function(k: Kit, c: Color3)
	local night = dark(c, 0.35)
	k:box(
		light(c, 0.45),
		2.8,
		2.7,
		2.8,
		at(0, 0, 0),
		{ glass = true, alpha = 0.6, name = "Corps", shadow = true }
	)
	k:box(GOLD, 3.6, 0.4, 3.6, at(0, -1.52, 0), METAL)
	k:box(night, 3, 0.36, 3, at(0, -1.84, 0))
	k:box(GOLD, 3.5, 0.36, 3.5, at(0, 1.5, 0), METAL)
	for _, x in { -1.5, 1.5 } do
		for _, z in { -1.5, 1.5 } do
			k:cyl(GOLD, 0.34, 2.7, at(x, 0, z), METAL)
			k:ball(light(GOLD, 0.3), 0.55, at(x, 1.85, z), METAL)
		end
	end
	-- Toit bombé couleur nuit, avec des étoiles.
	k:oval(night, 3.1, 2.1, 3.1, at(0, 1.62, 0))
	around(5, 1.1, 2.18, function(cf, i)
		k:gem(rgb(255, 235, 130), if i % 2 == 0 then 0.42 else 0.3, cf * at(0, -0.05, -0.1))
	end, 18)
	k:cyl(GOLD, 0.7, 0.3, at(0, 2.72, 0), METAL)
	k:tube({ GOLD }, { 0.12, 0.12, 0.12, 0.12 }, 2, 250, at(0, 2.8, 0.2, 60, 0, 0), METAL)
	-- Étoile et petite lune dans la lanterne.
	k:star(rgb(255, 232, 110), 2, 0.5, at(0, 0.02, 0), NEON)
	k:ball(rgb(255, 252, 225), 0.4, at(0.95, 0.85, 0.35), NEON)
	k:ball(rgb(200, 220, 255), 0.26, at(-0.95, 0.9, -0.3), NEON)
	k:ball(rgb(255, 200, 250), 0.26, at(0.9, -0.95, -0.5), NEON)
	lock(k, at(0, -1.05, -1.76))
end

-- Jungle : un totem sculpté, regard lumineux, couronne de palmes, lianes et fleurs.
SHAPES.jungle = function(k: Kit, c: Color3)
	local deep = dark(c, 0.38)
	local pale = light(c, 0.22)
	local glow = rgb(255, 215, 80)
	k:box(
		c,
		3,
		3.6,
		2.8,
		at(0, 0.35, 0),
		{ mat = Enum.Material.Wood, shadow = true, name = "Corps" }
	)
	k:box(deep, 3.5, 0.5, 3.3, at(0, -1.5, 0), WOOD)
	k:box(pale, 3.3, 0.42, 3.1, at(0, 2.2, 0), WOOD)
	k:box(rgb(220, 70, 60), 3.12, 0.26, 2.92, at(0, 1.86, 0))
	k:box(rgb(60, 180, 190), 3.1, 0.2, 2.9, at(0, -1.02, 0))
	-- Visage : sourcils, yeux, nez, joues, oreilles.
	for _, side in { -1, 1 } do
		k:oval(pale, 1.15, 0.95, 0.3, at(side * 0.72, 1.12, -1.42), WOOD)
		k:oval(INK, 0.86, 0.66, 0.3, at(side * 0.72, 1.12, -1.48), { smooth = true })
		k:oval(glow, 0.46, 0.46, 0.3, at(side * 0.66, 1.1, -1.55), NEON)
		k:box(deep, 1.25, 0.3, 0.45, at(side * 0.68, 1.62, -1.5, 0, 0, side * 14), WOOD)
		k:disc(rgb(220, 70, 60), 0.5, 0.16, at(side * 1.12, 0.35, -1.42))
		k:oval(deep, 0.42, 1.2, 0.8, at(side * 1.62, 0.95, -0.3), WOOD)
		k:ball(glow, 0.36, at(side * 1.72, 0.25, -0.35), METAL)
		-- Lianes fleuries sur les côtés.
		k:tube(
			{ LEAF, light(LEAF, 0.2) },
			{ 0.14, 0.14, 0.14 },
			2.6,
			25,
			at(side * 1.42, 2.1, -1.42, 0, side * 90, 180)
		)
	end
	k:bloom(rgb(255, 110, 170), 0.8, at(-1.42, 1.95, -1.6, -70, 0, 0))
	k:bloom(rgb(255, 175, 60), 0.62, at(1.4, -0.75, -1.55, -80, 0, 0))
	k:oval(deep, 0.72, 0.95, 0.6, at(0, 0.72, -1.5), WOOD)
	k:fangs(1.7, 0.62, at(0, -0.02, -1.44), 5)
	-- Couronne de palmes.
	around(8, 0.2, 2.5, function(cf, i)
		k:oval(
			if i % 2 == 0 then LEAF else dark(LEAF, 0.18),
			0.85,
			0.2,
			2.5,
			cf * at(0, 0.15 + (i % 2) * 0.12, -0.95, if i % 2 == 0 then 26 else 48, 0, 0)
		)
	end)
	k:ball(rgb(150, 95, 55), 0.7, at(0.25, 2.65, -0.2), WOOD)
	k:ball(rgb(150, 95, 55), 0.62, at(-0.35, 2.62, 0.15), WOOD)
	lock(k, at(0, -0.72, -1.62))
end

-- Récif : une grosse perle dans une coupe d'or, gardée par une petite pieuvre.
SHAPES.recif = function(k: Kit, c: Color3)
	local octo = rgb(255, 130, 165)
	k:ball(c, 2.9, at(0, 0.3, 0.1), { shine = 0.4, shadow = true, name = "Corps" })
	k:ball(WHITE, 0.45, at(-0.85, 1.05, -0.95), NEON)
	-- Coupe dorée à godrons.
	k:oval(GOLD, 3.6, 1.6, 3.6, at(0, -0.75, 0), METAL)
	k:cyl(light(GOLD, 0.25), 3.5, 0.26, at(0, -0.5, 0), METAL)
	k:cyl(GOLD, 2.4, 0.3, at(0, -1.62, 0), METAL)
	around(8, 1.72, -0.85, function(cf, i)
		if i ~= 0 then
			k:oval(
				if i % 2 == 0 then rgb(60, 200, 210) else light(GOLD, 0.2),
				0.55,
				0.75,
				0.35,
				cf * at(0, 0, 0, 20, 0, 0),
				METAL
			)
		end
	end)
	-- La pieuvre, posée sur la perle : ses bras retombent tout autour.
	k:oval(octo, 1.75, 1.55, 1.65, at(0, 2.15, 0))
	k:ball(light(octo, 0.35), 0.34, at(0.55, 2.62, -0.35))
	k:ball(light(octo, 0.35), 0.24, at(0.28, 2.82, -0.2))
	k:eyes(0.36, 0.46, at(0, 2.08, -0.74))
	k:smile(0.42, at(0, 1.72, -0.79))
	around(6, 0.55, 1.62, function(cf, i)
		k:tube(
			{ octo, light(octo, 0.12) },
			{ 0.33, 0.27, 0.18 },
			2.3,
			if i % 2 == 0 then 70 else 45,
			cf * at(0, 0, 0, -118, 180, 0) * at(0, 0, 0, 0, 180, 0)
		)
	end, 30)
	-- Coquillages et étoile de mer.
	k:star(rgb(255, 165, 60), 1.05, 0.2, at(1.5, -1.45, -1.1, 50, -35, 0))
	k:oval(rgb(255, 215, 200), 0.8, 0.4, 0.7, at(-1.5, -1.55, -0.9))
	lock(k, at(0, -0.85, -1.98), rgb(110, 225, 230))
end

-- Arc-en-ciel : un nuage qui sourit, un arc-en-ciel derrière lui, des étoiles suspendues.
SHAPES.arcenciel = function(k: Kit, _c: Color3)
	local cloud = rgb(250, 251, 255)
	k:oval(cloud, 3.8, 2.4, 2.6, at(0, -0.35, 0), { shadow = true, name = "Corps" })
	for _, p in
		{
			{ -1.65, -0.35, 1.7, 0 },
			{ 1.65, -0.35, 1.7, 0 },
			{ -0.85, 0.35, 1.6, 0.15 },
			{ 0.9, 0.4, 1.5, 0.1 },
			{ -2.3, -0.75, 1.1, 0.2 },
			{ 2.3, -0.75, 1.1, -0.1 },
			{ 0, -0.95, 1.5, 0.9 },
		}
	do
		k:ball(cloud, p[3], at(p[1], p[2], p[4]))
	end
	-- Arc-en-ciel : des ronds de plus en plus petits et épais ; le bas est caché par le nuage.
	local colors = {
		rgb(255, 82, 88),
		rgb(255, 160, 55),
		rgb(255, 228, 72),
		rgb(95, 215, 105),
		rgb(82, 165, 255),
		rgb(176, 112, 255),
	}
	for i, color in colors do
		k:disc(color, 4.5 - (i - 1) * 0.5, 0.3 + (i - 1) * 0.1, at(0, 0.45, 0.62))
	end
	k:disc(rgb(196, 232, 255), 1.5, 1, at(0, 0.45, 0.62))
	-- Visage endormi.
	for _, side in { -1, 1 } do
		for _, tilt in { -1, 1 } do
			k:box(
				INK,
				0.3,
				0.1,
				0.12,
				at(side * 0.72 + tilt * 0.12, 0, -1.28, 0, 0, tilt * 28),
				{ smooth = true }
			)
		end
		k:oval(rgb(255, 165, 190), 0.42, 0.26, 0.16, at(side * 1.15, -0.28, -1.17))
	end
	k:smile(0.4, at(0, -0.12, -1.31))
	-- Étoiles et cœur suspendus sous le nuage.
	for i, x in { -1.55, 1.55 } do
		k:cyl(rgb(225, 225, 245), 0.06, 0.62, at(x, -1.45, -0.3))
		k:star(
			if i == 1 then rgb(255, 225, 95) else rgb(150, 235, 255),
			0.75,
			0.16,
			at(x, -1.95, -0.3),
			NEON
		)
	end
	lock(k, at(0, -0.95, -1.42))
end

-- Néon : un coffre-robot à six côtés, visage d'écran, circuits et hologramme.
SHAPES.neon = function(k: Kit, _c: Color3)
	local cyan = rgb(0, 255, 225)
	local pink = rgb(255, 60, 200)
	local shell = rgb(56, 50, 88)
	local w = 1.9
	local flat = w * math.sqrt(3)
	-- Un hexagone = trois blocs tournés de 60°, chacun un peu plus bas (ils ne clignotent pas).
	for i = 0, 2 do
		k:box(
			shell,
			w,
			2.6 - i * 0.07,
			flat,
			at(0, 0, 0, 0, i * 60, 0),
			{ name = if i == 0 then "Corps" else nil, shadow = i == 0 }
		)
		k:box(
			dark(shell, 0.35),
			w * 1.12,
			0.42 - i * 0.07,
			flat * 1.12,
			at(0, 1.42, 0, 0, i * 60, 0)
		)
		k:box(
			light(shell, 0.12),
			w * 1.12,
			0.4 - i * 0.07,
			flat * 1.12,
			at(0, -1.38, 0, 0, i * 60, 0)
		)
	end
	around(6, flat * 0.56, 1.42, function(cf, i)
		k:box(if i % 2 == 0 then cyan else pink, w * 1.13, 0.16, 0.14, cf, NEON)
	end)
	around(6, w * 1.01, 0, function(cf)
		k:box(cyan, 0.16, 2.3, 0.16, cf, NEON)
	end, 30)
	-- Circuits sur les côtés.
	for side = 1, 5 do
		k:group(at(0, 0, 0, 0, side * 60, 0), function()
			local color = if side % 2 == 0 then cyan else pink
			k:box(color, 0.1, 1.1, 0.08, at(-0.35, 0.25, -flat / 2 - 0.02), NEON)
			k:box(color, 0.75, 0.1, 0.08, at(0, -0.32, -flat / 2 - 0.02), NEON)
			k:disc(color, 0.3, 0.1, at(0.42, -0.32, -flat / 2 - 0.02), NEON)
		end)
	end
	-- Écran avec un visage content.
	k:box(INK, 1.62, 0.95, 0.12, at(0, 0.62, -flat / 2 - 0.02))
	for _, side in { -1, 1 } do
		k:box(cyan, 0.24, 0.36, 0.1, at(side * 0.42, 0.7, -flat / 2 - 0.08), NEON)
		k:box(cyan, 0.16, 0.14, 0.1, at(side * 0.2, 0.4, -flat / 2 - 0.08), NEON)
	end
	k:box(cyan, 0.3, 0.12, 0.1, at(0, 0.33, -flat / 2 - 0.08), NEON)
	-- Hologramme et antennes.
	k:cyl(cyan, 1.3, 0.2, at(0, 1.68, 0), NEON)
	k:cyl(cyan, 0.95, 1.1, at(0, 2.25, 0), { neon = true, alpha = 0.75 })
	k:gem(pink, 1.05, at(0, 2.75, 0))
	for _, side in { -1, 1 } do
		k:cyl(light(shell, 0.4), 0.12, 1, at(side * 1.35, 2.05, 0.5, 0, 0, side * -14), METAL)
		k:ball(pink, 0.32, at(side * 1.48, 2.58, 0.5), NEON)
	end
	lock(k, at(0, -0.52, -1.84), cyan)
end

-- Galaxie : une planète à double anneau, des lunes et une petite fusée en orbite.
SHAPES.galaxie = function(k: Kit, c: Color3)
	local cy = 0.55
	k:ball(c, 3.1, at(0, cy, 0), { shine = 0.12, shadow = true, name = "Corps" })
	for i, y in { 0.95, 0.35, -0.3, -0.9 } do
		local r = math.sqrt(1.55 ^ 2 - y ^ 2)
		k:cyl(
			if i % 2 == 0 then rgb(232, 128, 255) else light(c, 0.3),
			r * 2 + 0.08,
			0.2 + (i % 2) * 0.14,
			at(0, cy + y, 0)
		)
	end
	for _, spot in { { 28, 30, 0.62 }, { 160, 12, 0.72 }, { 250, -28, 0.5 }, { 95, 35, 0.45 } } do
		k:oval(
			dark(c, 0.3),
			spot[3],
			spot[3],
			0.2,
			at(0, cy, 0, 0, spot[1], 0) * at(0, 0, 0, spot[2], 0, 0) * at(0, 0, -1.52)
		)
	end
	-- Anneaux inclinés.
	k:group(at(0, cy, 0, 12, 0, 14), function()
		k:cyl(rgb(200, 130, 255), 5.7, 0.08, at(0, 0, 0), { neon = true, alpha = 0.25 })
		k:cyl(rgb(255, 195, 100), 5, 0.16, at(0, 0, 0))
		k:cyl(rgb(255, 225, 150), 4.2, 0.24, at(0, 0, 0))
		-- Fusée.
		k:group(at(0, 0, 0, 0, 128, 0) * at(0, 0.32, -2.65, 0, 90, 90), function()
			k:oval(WHITE, 0.5, 1.15, 0.5, at(0, 0, 0))
			k:oval(rgb(255, 80, 90), 0.38, 0.5, 0.38, at(0, 0.45, 0))
			k:ball(rgb(110, 210, 255), 0.22, at(0, 0.08, -0.2), NEON)
			for _, side in { -1, 1 } do
				k:oval(rgb(255, 80, 90), 0.2, 0.5, 0.14, at(side * 0.27, -0.38, 0, 0, 0, side * 22))
			end
			k:flame(0.55, at(0, -0.55, 0, 180, 0, 0))
		end)
	end)
	k:ball(rgb(235, 235, 255), 0.62, at(1.75, 2.15, -0.5))
	k:ball(rgb(140, 225, 255), 0.36, at(-1.9, 1.95, 0.4), NEON)
	-- Socle de poussière d'étoiles.
	local base = rgb(66, 48, 104)
	k:cyl(base, 2.2, 0.4, at(0, -1.6, 0))
	k:cyl(rgb(200, 130, 255), 1.7, 0.5, at(0, -1.58, 0), NEON)
	k:cyl(dark(base, 0.2), 1, 0.8, at(0, -1.2, 0))
	k:star(rgb(255, 235, 140), 0.55, 0.14, at(-0.95, -1.05, -0.95, 20, 25, 0), NEON)
	k:star(rgb(255, 235, 140), 0.42, 0.14, at(1, -1.15, -0.9, 20, -30, 10), NEON)
	lock(k, at(0, 0.2, -1.78), rgb(215, 165, 255))
end

-- Ciel (zone VIP) : un coffre blanc et or qui a de vraies ailes, une auréole et des nuages.
SHAPES.celeste = function(k: Kit, c: Color3)
	classic(k, light(c, 0.35), WHITE, GOLD, { shine = 0.1 })
	-- Ailes : trois rangées de plumes.
	for _, side in { -1, 1 } do
		k:group(at(side * 2.05, 0.55, 0.45, 0, side * -20, 0), function()
			for row = 0, 2 do
				for i = 0, 2 - (row // 2) do
					k:oval(
						if row == 2
							then light(GOLD, 0.35)
							else rgb(255, 255 - row * 6, 255 - row * 18),
						1.9 - i * 0.28 - row * 0.32,
						0.52,
						0.24 + row * 0.12,
						at(
							side * (0.75 - row * 0.22),
							0.9 - i * 0.5 - row * 0.12,
							-row * 0.1,
							0,
							0,
							side * (38 - i * 24)
						)
					)
				end
			end
		end)
	end
	-- Auréole.
	k:ring(
		{ rgb(255, 232, 120), rgb(255, 245, 170) },
		0.95,
		0.22,
		0.2,
		12,
		at(0, 3.45, 0, 10, 0, 6),
		NEON
	)
	for _, p in
		{
			{ -1.5, -1.3, 1.3 },
			{ 1.5, -1.3, 1.3 },
			{ 0, -1.35, 1.2 },
			{ -1.5, 1.2, 1.4 },
			{ 1.5, 1.2, 1.4 },
			{ -2.2, 0, 1.2 },
			{ 2.2, 0, 1.2 },
		}
	do
		k:ball(WHITE, p[3], at(p[1], -1.5, p[2]))
	end
	k:gem(rgb(130, 215, 255), 0.6, at(-1.2, 1.55, -1.52))
	k:gem(rgb(130, 215, 255), 0.6, at(1.2, 1.55, -1.52))
	lock(k, at(0, 0.62, -1.78))
end

-- Légendaire (acheté en Robux) : tout en or, gemmes, couronne et pièces qui débordent.
SHAPES.legendaire = function(k: Kit, c: Color3)
	local gems = { rgb(255, 60, 90), rgb(60, 160, 255), rgb(80, 230, 120) }
	classic(k, c, light(c, 0.12), rgb(165, 40, 80), { mat = Enum.Material.Foil, shine = 0.3 })
	for _, x in { -1.2, 1.2 } do
		for i, tilt in { 62, 22, -18 } do
			k:gem(gems[i], 0.5, at(x, 1.1, 0, -tilt, 0, 0) * at(0, 0, -1.56))
		end
	end
	for i, x in { -1.86, 1.86 } do
		k:gem(gems[i], 0.55, at(x, -0.1, -1.55))
	end
	-- Couronne.
	k:cyl(GOLD, 1.9, 0.5, at(0, 2.75, 0), METAL)
	k:cyl(rgb(170, 30, 70), 1.6, 0.6, at(0, 2.76, 0))
	k:cyl(light(GOLD, 0.3), 2.02, 0.16, at(0, 2.55, 0), METAL)
	around(6, 0.86, 2.95, function(cf, i)
		k:tri(GOLD, 0.72, 0.85, 0.2, cf, METAL)
		k:ball(gems[i % 3 + 1], 0.3, cf * at(0, 0.95, 0), NEON)
	end)
	-- Pièces autour.
	k:coins(0.75, 6, 0.72, at(-1.6, -1.3, -1.95))
	k:coins(0.6, 4, 0.72, at(1.8, -1.3, -1.8))
	lock(k, at(0, 0.62, -1.78), rgb(255, 75, 105))
end

-- Mythique (rare, sur un monde au hasard) : coffre de nuit, runes, œil doré et éclats de
-- cristal qui flottent autour.
SHAPES.mythique = function(k: Kit, c: Color3)
	local glow = rgb(120, 255, 240)
	classic(k, dark(c, 0.55), c, GOLD, { shine = 0.12 })
	-- Runes sur le devant et les côtés.
	for _, x in { -0.62, 0.62 } do
		k:box(glow, 0.13, 0.85, 0.08, at(x, -0.35, -1.45), NEON)
		k:box(glow, 0.13, 0.42, 0.08, at(x * 1.02 + 0.15, -0.18, -1.46, 0, 0, 45), NEON)
	end
	for _, side in { -1, 1 } do
		for _, z in { -0.45, 0.45 } do
			k:box(glow, 0.08, 0.95, 0.14, at(side * 2.04, 0.05, z), NEON)
			k:box(glow, 0.08, 0.14, 0.5, at(side * 2.05, 0.05 + z * 0.4, z), NEON)
		end
	end
	-- Œil sur le couvercle.
	k:oval(GOLD, 1.7, 0.95, 0.3, at(0, 1.95, -1.12, 40, 0, 0), METAL)
	k:oval(INK, 1.3, 0.66, 0.36, at(0, 1.96, -1.14, 40, 0, 0), { smooth = true })
	k:ball(glow, 0.55, at(0, 2, -1.18), NEON)
	-- Étoile et éclats qui flottent.
	k:star(rgb(255, 225, 90), 1.35, 0.3, at(0, 3.45, 0), NEON)
	around(6, 2.75, 0.3, function(cf, i)
		k:crystal(
			if i % 2 == 0 then glow else light(c, 0.35),
			0.42,
			1.25,
			cf * at(0, -0.6 + (i % 3) * 0.55, 0, 0, 0, 14),
			{ neon = true, alpha = 0.1 }
		)
	end, 30)
	k:cyl(glow, 5, 0.08, at(0, -1.34, 0), { neon = true, alpha = 0.55 })
	lock(k, at(0, 0.62, -1.78), glow)
end

-- Coffre Blunder (réservé aux admins, demande du 20/12) : une boîte en damier noir et blanc,
-- le rond rouge « ?? » des échecs (l'erreur grave) sur le devant, et des pièces d'échecs.
SHAPES.blunder = function(k: Kit, c: Color3)
	local black = rgb(38, 35, 46)
	local white = rgb(244, 240, 230)
	k:box(black, 4, 2.4, 3, at(0, 0, 0), { shadow = true, name = "Corps" })
	k:box(c, 4.3, 0.34, 3.3, at(0, -1.2, 0))
	k:box(black, 4.2, 0.8, 3.2, at(0, 1.6, 0))
	k:box(c, 4.3, 0.2, 3.3, at(0, 1.2, 0))
	-- Damier sur le couvercle et sur les côtés.
	for ix = 0, 3 do
		for iz = 0, 2 do
			if (ix + iz) % 2 == 0 then
				k:box(white, 1, 0.1, 1, at(-1.5 + ix, 2.01, -1 + iz))
			end
		end
	end
	for _, side in { -1, 1 } do
		for iy = 0, 1 do
			for iz = 0, 2 do
				if (iy + iz) % 2 == 0 then
					k:box(white, 0.1, 1, 1, at(side * 2, -0.5 + iy, -1 + iz))
				end
			end
		end
	end
	-- Un pion blanc, et un roi noir couché (la partie est perdue).
	k:cyl(white, 1.2, 0.24, at(-0.8, 2.16, 0))
	k:cyl(white, 0.9, 0.22, at(-0.8, 2.36, 0))
	k:cone(white, 0.85, 1.25, at(-0.8, 2.45, 0), 6)
	k:cyl(white, 0.8, 0.16, at(-0.8, 3.05, 0))
	k:ball(white, 0.85, at(-0.8, 3.45, 0))
	k:group(at(0.55, 2.5, 0.55, 0, 35, 90), function()
		k:cyl(black, 0.95, 0.26, at(0, 0.45, 0))
		k:cyl(light(black, 0.12), 0.55, 1.1, at(0, -0.2, 0))
		k:cyl(black, 0.8, 0.22, at(0, -0.8, 0))
		k:box(GOLD, 0.16, 0.5, 0.16, at(0, -1.15, 0), METAL)
		k:box(GOLD, 0.4, 0.15, 0.19, at(0, -1.15, 0), METAL)
	end)
	-- Rond rouge « ?? » (fait en pièces, aucune image). Vu de devant, +X est à gauche.
	k:disc(white, 2.15, 0.1, at(0, -0.02, -1.52))
	k:disc(c, 1.92, 0.18, at(0, -0.02, -1.53))
	for _, x in { -0.36, 0.36 } do
		for _, bar in
			{
				{ 0, 0.52, 0.42, 0.13 },
				{ -0.17, 0.44, 0.1, 0.16 },
				{ 0.17, 0.35, 0.13, 0.34 },
				{ 0.05, 0.17, 0.3, 0.13 },
				{ 0, 0, 0.13, 0.24 },
				{ 0, -0.34, 0.16, 0.16 },
			}
		do
			k:box(WHITE, bar[3], bar[4], 0.08, at(x - bar[1], -0.08 + bar[2], -1.64), NEON)
		end
	end
	lock(k, at(0, 1.3, -1.82), c, 0.7)
end

------------------------------------------------------------------------
-- Coffres gratuits (FreeChestSystem) : ancrés au sol, sur un grand socle
------------------------------------------------------------------------

-- Pose le coffre gratuit : socle à deux marches bordé de lumière, coffre ouvert sur ses pièces.
-- ground = centre du socle au sol, l'avant est -Z. crown : couronne (coffre VIP), sinon des
-- étoiles (coffre du groupe). Renvoie le corps (invite) et la serrure (panneau).
function ChestModels.free(
	color: Color3,
	ground: CFrame,
	crown: boolean,
	parent: Instance
): (BasePart, BasePart)
	local k = Sculpt.new(parent, ground, 1, { shine = 0.08, shadows = false })
	k:cyl(light(color, 0.6), 12.4, 0.6, at(0, 0.3, 0), { solid = true })
	k:cyl(WHITE, 10.6, 1.2, at(0, 0.6, 0), { solid = true })
	k:cyl(color, 11.1, 0.22, at(0, 0.98, 0), NEON)
	around(10, 5.6, 0.62, function(cf, i)
		k:gem(if i % 2 == 0 then GOLD else light(color, 0.4), 0.8, cf)
	end)
	local body: BasePart
	k:group(at(0, 3.05, 0), function()
		local big = Sculpt.new(parent, k.frame, 1.42, { shine = 0.08, shadows = false })
		classic(
			big,
			color,
			light(color, 0.18),
			if crown then rgb(255, 250, 238) else GOLD,
			{ shine = 0.12 }
		)
		body = big.root :: BasePart
		-- Joyaux sur les bandes du couvercle et liseré clair.
		for _, x in { -1.2, 1.2 } do
			big:gem(WHITE, 0.55, at(x, 2.3, -0.95))
			big:gem(light(color, 0.55), 0.55, at(x, 2.62, 0))
		end
		big:coins(0.75, 7, 0.66, at(2.35, -1.29, -1.5))
		big:coins(0.6, 5, 0.6, at(-2.4, -1.29, -1.35))
		if crown then
			-- Couronne posée sur le couvercle.
			big:cyl(GOLD, 1.7, 0.42, at(0, 2.72, 0), METAL)
			around(5, 0.72, 2.8, function(cf, i)
				big:tri(GOLD, 0.82, 1.05, 0.2, cf, METAL)
				big:ball(
					if i % 2 == 0 then rgb(255, 90, 110) else rgb(110, 210, 255),
					0.3,
					cf * at(0, 1.1, 0),
					NEON
				)
			end)
			big:ball(rgb(235, 60, 85), 1.3, at(0, 2.95, 0))
		else
			big:star(GOLD, 1.5, 0.3, at(0, 3.35, 0), METAL)
			for _, side in { -1, 1 } do
				big:star(WHITE, 0.85, 0.24, at(side * 1.05, 3, 0, 0, 0, side * -12), NEON)
			end
		end
	end)
	body.CanCollide = true
	body.CanQuery = true
	-- Serrure : la pièce qui porte le panneau, au milieu du cadenas.
	local plate = k:box(GOLD, 1.7, 1.5, 0.24, at(0, 4.05, -2.44), METAL)
	plate.Name = "Serrure"
	lock(k, at(0, 3.9, -2.78), light(GOLD, 0.15), 1.3)
	return body, plate
end

------------------------------------------------------------------------
-- Montage
------------------------------------------------------------------------

-- Boîte englobante (alignée sur les axes du monde) de toutes les pièces d'un modèle.
local function bounds(model: Model): (Vector3, Vector3)
	local low = Vector3.one * math.huge
	local high = -low
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local cframe, half = p.CFrame, p.Size / 2
			local right, up, back = cframe.XVector, cframe.YVector, cframe.ZVector
			local mesh = p:FindFirstChildOfClass("SpecialMesh")
			local extent: Vector3
			if mesh or (p:IsA("Part") and p.Shape == Enum.PartType.Ball) then
				-- Boule étirée : sa vraie largeur, plus petite que celle de sa boîte.
				extent = Vector3.new(
					math.sqrt((right.X * half.X) ^ 2 + (up.X * half.Y) ^ 2 + (back.X * half.Z) ^ 2),
					math.sqrt((right.Y * half.X) ^ 2 + (up.Y * half.Y) ^ 2 + (back.Y * half.Z) ^ 2),
					math.sqrt((right.Z * half.X) ^ 2 + (up.Z * half.Y) ^ 2 + (back.Z * half.Z) ^ 2)
				)
			else
				extent = Vector3.new(
					math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(back.X) * half.Z,
					math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(back.Y) * half.Z,
					math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(back.Z) * half.Z
				)
			end
			low = low:Min(cframe.Position - extent)
			high = high:Max(cframe.Position + extent)
		end
	end
	return low, high
end

-- Fabrique le modèle 3D d'un coffre.
-- Taille : chaque forme est d'abord ramenée à la même taille (sa plus grande dimension vaut
-- CHEST_BASE_SIZE), puis grossie selon la rareté (champ scale de GameData.Chests : plus le
-- monde est loin, plus le coffre est gros) et sizeScale (GameData.ChestSizes, 1 = normale).
-- maxSize limite la taille réelle en studs (sur l'établi ou au-dessus de la tête).
-- Le pivot du modèle est EN BAS du coffre : model:PivotTo(cframe) pose le coffre sur cframe.
-- L'attribut "TopOffset" donne la hauteur du haut du coffre au-dessus du centre du corps.
function ChestModels.build(chestId: string, maxSize: number?, sizeScale: number?): Model
	local info = GameData.Chests[chestId]
	local model = Instance.new("Model")
	model.Name = info.name
	local kit = Sculpt.new(model, CFrame.new(), 1, { shine = 0.06, shadows = false })
	local shape = SHAPES[chestId] or (info.shape and SHAPES[info.shape]) or SHAPES.prairie
	shape(kit, info.color)
	-- Coffre Blunder : invisible pour ceux qui ne sont pas admins (demande du 21/12 : « rien
	-- des items admin », AdminController).
	if info.adminOnly then
		CollectionService:AddTag(model, "AdminOnly")
	end
	local primary = kit.root :: BasePart
	model.PrimaryPart = primary

	-- On agrandit (ou rétrécit) toutes les pièces autour de l'origine.
	local low, high = bounds(model)
	local span = high - low
	local largest = math.max(span.X, span.Y, span.Z)
	local wanted =
		math.min(CHEST_BASE_SIZE * (info.scale or 1) * (sizeScale or 1), maxSize or math.huge)
	local scale = wanted / largest
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local cframe = p.CFrame
			p.Size *= scale
			p.CFrame = cframe.Rotation + cframe.Position * scale
		end
	end

	-- Le pivot va tout en bas du coffre (pour le poser par terre ou sur l'établi).
	primary.PivotOffset = primary.CFrame:ToObjectSpace(CFrame.new(0, low.Y * scale, 0))
	model:SetAttribute("TopOffset", high.Y * scale - primary.Position.Y)

	-- Textures (le coffre porté au-dessus de la tête n'est pas vu par TextureSystem).
	TexturePack.apply(model)
	return model
end

return ChestModels
