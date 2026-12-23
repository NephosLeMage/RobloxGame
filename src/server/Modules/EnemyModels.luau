--!strict
-- Le dessin des ennemis des mondes (demande de Nephos du 20/12), tout en Parts (aucune image).
-- Un ennemi par monde, chacun avec son dessin (redessinés le 23/12 avec shared/Sculpt) :
-- abeille, souche, requin des sables, momie, scorpion, bonhomme de neige, golems de glace, de
-- cristal et de pierre, slimes du marais, de gomme et de magma, champignon, spectre, étoile,
-- tiki, poisson-globe, nuage d'orage, robot et œil du vide. Ils sont tous en colère.
--
-- Chaque modèle a une pièce invisible « Root » au centre du corps. EnemySystem la déplace ;
-- les autres pièces y sont soudées et suivent. Rien ne touche ni ne bloque les joueurs.
-- L'avant du modèle est -Z (il regarde son joueur).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local EnemyModels = {}

export type Built = {
	model: Model,
	root: Part,
	height: number, -- hauteur du centre (Root) au-dessus du sol
	flying: boolean, -- vole et flotte (abeille, fantôme...) au lieu de sautiller
	radius: number, -- rayon du corps (pour le toucher avec le marteau)
	status: TextLabel, -- petite ligne sous le nom (« Stunned! »...)
	stars: ParticleEmitter, -- étoiles quand il est assommé
	smoke: ParticleEmitter, -- fumée quand il apparaît ou disparaît
}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD
local NEON, METAL, WOOD, STONE = Sculpt.NEON, Sculpt.METAL, Sculpt.WOOD, Sculpt.STONE
local RED = rgb(255, 60, 60)
-- Peau lisse (pas de picots sur un visage), ailes transparentes et glace.
local SMOOTH: Look = { smooth = true }
local GLASSY: Look = { alpha = 0.3, smooth = true, shadow = false }
local ICE: Look = { glass = true, alpha = 0.12, shine = 0.2 }

-- Un dessin par sorte d'ennemi. Renvoie (hauteur du centre, vole ?, rayon).
type Drawer = (k: Kit, color: Color3, accent: Color3) -> (number, boolean, number)

local DRAWERS: { [string]: Drawer } = {}

-- Antennes, pattes et tentacules : une tige souple et une boule au bout.
local function feeler(
	k: Kit,
	cf: CFrame,
	length: number,
	bend: number,
	r: number,
	c: Color3,
	tip: Color3,
	look: Look?
)
	local tail = k:tube({ c }, { r, r * 0.9, r * 0.8 }, length, bend, cf)
	k:ball(tip, r * 3.4, tail, look)
end

-- Gouttes ou bave qui coulent d'un bord rond de rayon r, à la hauteur y.
local function drips(k: Kit, color: Color3, r: number, y: number, n: number, w: number, look: Look?)
	around(n, r, y, function(cf, i)
		local long = 0.8 + (i * 5 % 3) * 0.5
		k:oval(color, w, long * 1.3, w * 0.7, cf * at(0, -long * 0.3, 0), look)
	end)
end

-- Abeille en colère : grosse boule rayée, collier de duvet, quatre ailes et un dard.
DRAWERS.bee = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	k:oval(color, 3.1, 2.8, 3.7, at(0, -0.1, 0.7))
	for _, z in { 0.55, 1.35, 2.05 } do
		local r = math.sqrt(1 - ((z - 0.7) / 1.85) ^ 2)
		k:oval(accent, 3.1 * r + 0.14, 2.8 * r + 0.14, 0.62, at(0, -0.1, z), SMOOTH)
	end
	around(9, 1.05, 0, function(cf, i)
		k:ball(
			if i % 2 == 0 then rgb(255, 250, 225) else rgb(255, 238, 190),
			0.95,
			at(0, 0.05, -0.85, 90, 0, 0) * cf
		)
	end)
	k:ball(color, 2.5, at(0, 0.25, -1.7), SMOOTH)
	k:eyes(0.52, 0.82, at(0, 0.45, -2.78), RED, true)
	k:fangs(0.95, 0.42, at(0, -0.36, -2.76), 3)
	for _, side in { -1, 1 } do
		k:oval(
			rgb(255, 140, 90),
			0.42,
			0.28,
			0.16,
			at(side * 0.92, -0.08, -2.5, 0, side * -34, 0),
			SMOOTH
		)
		feeler(k, at(side * 0.45, 1.3, -1.9, -14, 0, side * -22), 1.1, 60, 0.09, accent, accent)
		k:oval(
			rgb(225, 245, 255),
			2.7,
			0.2,
			1.5,
			at(side * 1.95, 1.5, 0.35, 12, side * 22, side * 28),
			GLASSY
		)
		k:oval(
			rgb(225, 245, 255),
			1.9,
			0.18,
			1.1,
			at(side * 1.7, 1.15, 1.45, 10, side * -14, side * 20),
			GLASSY
		)
		for i = 0, 2 do
			k:oval(
				accent,
				0.26,
				0.85,
				0.26,
				at(side * 0.75, -1.45, -0.1 + i * 0.8, 24, 0, side * 14)
			)
		end
	end
	k:cone(accent, 0.75, 1.15, at(0, -0.15, 2.42, 90, 0, 0), 5)
	return 4.2, true, 1.8
end

-- Souche grognon : écorce, cernes, houppette de feuilles, bras en branches.
DRAWERS.stump = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local bark = dark(color, 0.22)
	local ring = rgb(236, 198, 138)
	k:cyl(color, 3.2, 3.4, at(0, 0.1, 0), WOOD)
	around(11, 1.6, 0.1, function(cf, i)
		if i ~= 0 and i ~= 1 and i ~= 10 then
			k:box(
				if i % 2 == 0 then bark else light(color, 0.1),
				0.66,
				3.2 + (i % 3) * 0.16,
				0.3,
				cf * at(0, 0, 0, 0, 0, (i % 3 - 1) * 3),
				WOOD
			)
		end
	end)
	k:cyl(ring, 2.9, 0.3, at(0, 1.8, 0))
	k:cyl(dark(ring, 0.25), 2, 0.4, at(0, 1.8, 0))
	k:cyl(ring, 1.4, 0.5, at(0, 1.8, 0))
	for i = 0, 4 do
		k:oval(
			if i % 2 == 0 then accent else light(accent, 0.2),
			0.5,
			1.7,
			0.4,
			at(0, 2, 0.2, 0, i * 72, 0) * at(0, 0.45, -0.35, -28, 0, 0)
		)
	end
	for i = 0, 4 do
		k:oval(bark, 0.9, 0.8, 1.7, at(0, 0, 0, 0, i * 72 + 36, 0) * at(0, -1.45, -1.55, -14, 0, 0))
	end
	-- Sourcil en branche, nez, bouche creuse et crocs.
	k:eyes(0.66, 0.9, at(0, 0.6, -1.62), rgb(255, 205, 60), true)
	k:oval(bark, 0.42, 0.42, 1.2, at(0, 0.12, -2, 12, 0, 0), WOOD)
	k:oval(accent, 0.55, 0.16, 0.34, at(0.22, 0.42, -2.3, 0, 0, 24))
	k:fangs(1.7, 0.72, at(0, -0.68, -1.6), 5)
	for _, side in { -1, 1 } do
		local hand = k:tube(
			{ bark },
			{ 0.26, 0.23, 0.2 },
			1.7,
			-70,
			at(side * 1.6, 0.3, -0.1, 0, 0, side * -62)
		)
		for f = -1, 1 do
			k:oval(bark, 0.16, 0.7, 0.16, hand * at(f * 0.12, 0.25, 0, 0, 0, f * -32))
		end
		k:oval(accent, 0.6, 0.16, 0.36, hand * at(0, -0.4, 0.3, 30, 0, 0))
	end
	k:cyl(rgb(250, 238, 215), 0.3, 0.6, at(1.25, 1.5, 0.95, 0, 0, -30))
	k:oval(rgb(240, 80, 70), 1, 0.6, 1, at(1.45, 1.85, 0.95, 0, 0, -30))
	return 1.8, false, 1.8
end

-- Requin des sables : il nage dans le sable, qui gicle tout autour de lui.
DRAWERS.shark = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local sand = rgb(250, 224, 160)
	k:oval(color, 2.7, 2.5, 5.2, at(0, 0.15, 0.3), SMOOTH)
	k:oval(color, 2.2, 1.7, 3, at(0, 0.45, -2.1, 8, 0, 0), SMOOTH)
	k:oval(accent, 2.35, 1.6, 4.7, at(0, -0.4, 0.1), SMOOTH)
	k:oval(accent, 1.9, 0.8, 2.4, at(0, -0.28, -2.05, -6, 0, 0), SMOOTH)
	k:fangs(1.75, 0.62, at(0, 0.05, -3.12, 10, 0, 0), 5)
	k:eyes(0.82, 0.62, at(0, 0.95, -2.75, 0, 0, 0), RED, true)
	k:tri(color, 2, 2, 0.34, at(0, 1.25, 0.5, 0, 90, 0) * at(0, 0, 0, 0, 0, 14))
	k:oval(color, 0.9, 1, 1.9, at(0, 0.45, 2.9, 10, 0, 0))
	k:tri(color, 1.1, 2, 0.28, at(0, 0.55, 3.5, 34, 0, 0) * at(0, 0, 0, 0, 90, 0))
	k:tri(color, 0.9, 1.2, 0.26, at(0, 0.45, 3.5, 140, 0, 0) * at(0, 0, 0, 0, 90, 0))
	for _, side in { -1, 1 } do
		k:oval(color, 2, 0.26, 1, at(side * 1.75, -0.35, -0.2, 0, side * -26, side * -22))
		for i = 0, 2 do
			k:box(
				dark(color, 0.35),
				0.1,
				0.8 - i * 0.12,
				0.1,
				at(side * (1.17 + i * 0.05), 0.35, -0.95 + i * 0.32, 12, 0, side * 8)
			)
		end
	end
	around(10, 1.9, -0.85, function(cf, i)
		k:oval(
			if i % 2 == 0 then sand else light(sand, 0.3),
			1.6,
			0.9 + (i % 3) * 0.24,
			1.3,
			cf * at(0, 0, -0.5 * math.abs(math.cos(math.rad(i * 36))) * 1.6)
		)
	end)
	return 1.3, false, 2.4
end

-- Momie : bandelettes enroulées, collier de pharaon, bras tendus et yeux qui brillent.
DRAWERS.mummy = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local band = dark(color, 0.16)
	for i = 0, 3 do
		k:box(
			if i % 2 == 0 then color else band,
			2.3 - i * 0.08,
			0.74,
			1.45 - i * 0.04,
			at(0, -0.95 + i * 0.62, 0, 0, i * 3 - 4, (i % 2) * 8 - 4)
		)
	end
	k:cyl(rgb(45, 130, 220), 2.1, 0.24, at(0, 1.22, 0))
	k:cyl(GOLD, 1.75, 0.3, at(0, 1.3, 0), METAL)
	k:oval(INK, 1.7, 1.8, 1.7, at(0, 2.2, 0), SMOOTH)
	for i, y in { 1.62, 2.78, 3.12 } do
		k:cyl(
			if i % 2 == 0 then color else band,
			1.7 - math.max(0, y - 2.3) * 0.45,
			0.62,
			at(0, y, 0, 6, 0, (i % 2) * 14 - 7)
		)
	end
	k:cyl(color, 1.86, 0.46, at(0, 2.08, 0.14, 0, 0, 5))
	for _, side in { -1, 1 } do
		k:ball(accent, 0.42, at(side * 0.36, 2.46, -0.74), NEON)
		k:box(color, 0.75, 0.2, 0.3, at(side * 0.38, 2.74, -0.74, 0, 0, side * 22))
		-- Jambes et pieds.
		k:cyl(band, 0.95, 1, at(side * 0.58, -1.7, 0))
		k:cyl(color, 1.02, 0.4, at(side * 0.58, -1.95, 0, 0, 0, side * 9))
		k:oval(color, 1, 0.66, 1.35, at(side * 0.58, -2.45, -0.18))
		-- Bras tendus : trois tours de bandelette et une main.
		for i = 0, 2 do
			k:disc(
				if i % 2 == 0 then color else band,
				0.78 - i * 0.04,
				0.72,
				at(side * 1.42, 0.62 + side * 0.08, -0.35 - i * 0.62, i * 5 - 4, 0, 0)
			)
		end
		k:ball(color, 0.86, at(side * 1.42, 0.62 + side * 0.08, -2.25))
		k:ball(color, 1, at(side * 1.3, 0.75, 0))
		-- Bouts de bandelette qui pendent.
		k:box(color, 0.3, 1.1, 0.1, at(side * 1.5, -0.1, -1.4 + side * 0.4, 0, 0, side * 8))
	end
	k:box(color, 0.34, 1.7, 0.1, at(0.5, 2.1, 0.95, -18, 0, 10))
	k:gem(accent, 0.6, at(0, 0.95, -0.92))
	return 2.8, false, 1.5
end

-- Scorpion : carapace en segments, grosses pinces, queue en boucle et dard brillant.
DRAWERS.scorpion = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local shell = dark(color, 0.22)
	for i = 0, 3 do
		k:oval(
			if i % 2 == 0 then color else shell,
			2.7 - i * 0.32,
			1.35 - i * 0.12,
			1.35,
			at(0, 0.05, -0.75 + i * 0.75)
		)
	end
	k:oval(color, 2.35, 1.35, 1.9, at(0, 0.1, -1.55), SMOOTH)
	k:eyes(0.48, 0.68, at(0, 0.42, -2.3), rgb(255, 215, 70), true)
	k:fangs(0.9, 0.36, at(0, -0.16, -2.44), 3)
	for _, side in { -1, 1 } do
		for i = -1, 1 do
			k:oval(
				shell,
				1.5,
				0.3,
				0.34,
				at(side * 1.55, 0.05, 0.25 + i * 0.72, 0, side * i * -18, side * 24)
			)
			k:oval(color, 0.28, 1.4, 0.3, at(side * 2.25, -0.4, 0.25 + i * 0.95, 0, 0, side * 16))
		end
		-- Pinces.
		k:oval(shell, 0.6, 0.55, 1.4, at(side * 1.35, 0.05, -2.15, 0, side * -36, 0))
		k:oval(color, 1.35, 1, 1.6, at(side * 1.95, 0.15, -3.1, 0, side * 8, 0))
		k:oval(color, 0.5, 0.55, 1.4, at(side * 2.3, 0.15, -4.05, 0, side * 16, 0))
		k:oval(accent, 0.38, 0.45, 1.1, at(side * 1.55, 0.15, -3.95, 0, side * -14, 0))
	end
	-- Queue : elle monte derrière et revient au-dessus de la tête.
	for i = 0, 6 do
		local a = math.rad(-30 + i * 31)
		k:ball(
			if i % 2 == 0 then color else shell,
			1.05 - i * 0.07,
			at(0, 1.75 + math.sin(a) * 1.5, 1.35 + math.cos(a) * 1.35)
		)
	end
	k:oval(accent, 0.62, 0.9, 0.62, at(0, 2.35, -0.05, 24, 0, 0), NEON)
	k:cone(rgb(255, 240, 190), 0.42, 0.85, at(0, 2.05, -0.22, 156, 0, 0), 5)
	return 1.1, false, 2
end

-- Méchant bonhomme de neige : haut-de-forme, écharpe, carotte, sourire de charbon.
DRAWERS.snowman = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local wool = rgb(228, 60, 78)
	local twig = rgb(110, 75, 45)
	k:ball(color, 3.5, at(0, 0, 0))
	k:ball(color, 2.75, at(0, 2.2, 0))
	k:ball(color, 2.2, at(0, 4.05, 0), SMOOTH)
	k:eyes(0.44, 0.62, at(0, 4.35, -0.95), RED, true)
	k:cone(accent, 0.46, 1.5, at(0, 4, -1, -90, 0, 0), 6)
	for i = -2, 2 do
		k:ball(INK, 0.22, at(i * 0.27, 3.5 + math.abs(i) * 0.09 - 0.05, -0.98 + math.abs(i) * 0.08))
	end
	-- Haut-de-forme avec son ruban et une plume de glace.
	k:cyl(INK, 2.3, 0.2, at(0, 4.92, 0.1, 6, 0, 5))
	k:cyl(INK, 1.5, 1.3, at(-0.05, 5.6, 0.18, 6, 0, 5))
	k:cyl(wool, 1.58, 0.34, at(0, 5.18, 0.14, 6, 0, 5))
	k:crystal(rgb(150, 225, 255), 0.26, 1, at(0.75, 5.15, -0.1, 0, 0, -18))
	k:ring({ wool, light(wool, 0.3) }, 1, 0.55, 0.5, 9, at(0, 3.12, 0))
	k:box(wool, 0.62, 1.5, 0.26, at(-0.7, 2.45, -1.36, 10, 0, -8))
	k:box(light(wool, 0.3), 0.68, 0.3, 0.36, at(-0.78, 2.05, -1.42, 10, 0, -8))
	for i = 0, 2 do
		k:ball(INK, 0.36, at(0, 2.6 - i * 0.58, -1.32 - math.sin(i * 1.4) * 0.06))
	end
	for _, side in { -1, 1 } do
		k:oval(twig, 1.9, 0.24, 0.24, at(side * 2.05, 2.75, -0.2, 0, side * -14, side * 32), WOOD)
		k:ball(wool, 0.8, at(side * 2.95, 3.35, 0))
		k:oval(wool, 0.3, 0.6, 0.34, at(side * 2.75, 3.75, -0.1, 0, 0, side * 24))
	end
	around(7, 1.75, -1.4, function(cf, i)
		k:oval(rgb(225, 240, 252), 1.3 + (i % 2) * 0.4, 0.7, 1, cf)
	end)
	return 1.7, false, 1.8
end

-- Corps commun des trois golems : jambes, torse, poings et tête. Les détails changent.
local function golem(k: Kit, color: Color3, accent: Color3, look: Look)
	local shade = dark(color, 0.22)
	k:box(color, 3.3, 1.9, 2.3, at(0, 0.7, 0, 0, 0, 0), look)
	k:box(shade, 2.4, 1.3, 1.9, at(0, -0.65, 0, 0, 8, 0), look)
	k:box(light(color, 0.12), 1.4, 0.8, 0.5, at(-0.75, 1.1, -1.05, 0, 0, 6), look)
	k:box(light(color, 0.12), 1.3, 0.7, 0.5, at(0.8, 1.05, -1.05, 0, 0, -8), look)
	k:box(color, 1.9, 1.5, 1.7, at(0, 2.35, -0.35), look)
	k:box(shade, 2.1, 0.5, 0.6, at(0, 2.75, -1.12, 8, 0, 0), look)
	k:box(shade, 1.5, 0.5, 0.7, at(0, 1.72, -1.02), look)
	k:gem(accent, 1.1, at(0, 0.25, -1.2))
	for _, side in { -1, 1 } do
		k:box(accent, 0.5, 0.24, 0.16, at(side * 0.42, 2.35, -1.22, 0, 0, side * 16), NEON)
		k:box(color, 1.5, 1.3, 1.6, at(side * 2.15, 1.25, 0, 0, 0, side * -14), look)
		k:box(shade, 0.95, 1.5, 0.95, at(side * 2.45, 0, -0.1, 0, 0, side * 6), look)
		k:box(color, 1.5, 1.5, 1.6, at(side * 2.6, -1.35, -0.25, 6, side * 8, 0), look)
		k:box(
			light(color, 0.12),
			1.2,
			0.36,
			0.42,
			at(side * 2.6, -1.35, -1.12, 6, side * 8, 0),
			look
		)
		k:box(shade, 1.05, 1, 1.1, at(side * 0.85, -1.75, 0), look)
		k:box(color, 1.3, 0.75, 1.7, at(side * 0.9, -2.72, -0.15), look)
		k:box(accent, 0.12, 0.8, 0.12, at(side * 2.45, 0, -0.6, 0, 0, side * 20), NEON)
	end
end

DRAWERS.iceGolem = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	golem(k, color, accent, { shine = 0.18 })
	-- Pics de glace sur les épaules et la tête, barbe de givre.
	for _, side in { -1, 1 } do
		k:crystal(rgb(205, 242, 255), 0.7, 1.9, at(side * 2.2, 1.7, 0.1, 0, 20, side * -20), ICE)
		k:crystal(rgb(205, 242, 255), 0.5, 1.2, at(side * 1.6, 1.6, 0.6, 24, 40, side * -8), ICE)
		k:crystal(WHITE, 0.4, 1, at(side * 0.6, 3, -0.2, 0, 0, side * -18), ICE)
	end
	k:crystal(WHITE, 0.55, 1.5, at(0, 3, -0.2, 0, 45, 0), ICE)
	for i = -2, 2 do
		k:oval(WHITE, 0.4, 0.95 - math.abs(i) * 0.14, 0.34, at(i * 0.3, 1.35, -1.32))
	end
	k:oval(WHITE, 3.2, 0.5, 2.2, at(0, 1.66, 0.15))
	return 3.1, false, 2.2
end

DRAWERS.crystalGolem = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	golem(k, rgb(104, 88, 132), accent, STONE)
	-- Des grappes de cristaux lui poussent dans le dos.
	for _, side in { -1, 1 } do
		k:crystal(color, 0.8, 2.3, at(side * 2.15, 1.7, 0.2, 10, 20, side * -24))
		k:crystal(light(color, 0.25), 0.55, 1.5, at(side * 1.45, 1.6, 0.5, 26, 0, side * -6))
		k:crystal(accent, 0.46, 1.1, at(side * 2.75, -1.1, 0.5, 40, 0, side * -34))
	end
	k:crystal(color, 1, 2.6, at(0, 1.5, 0.95, 32, 30, 0))
	k:crystal(accent, 0.6, 1.4, at(0, 3.05, -0.3, 0, 45, 0))
	k:crystal(light(color, 0.2), 0.45, 1, at(0.55, 3, -0.2, 0, 10, -26))
	k:crystal(light(color, 0.2), 0.45, 1, at(-0.55, 3, -0.2, 0, 10, 26))
	return 3.1, false, 2.2
end

DRAWERS.stoneGolem = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	golem(k, color, accent, STONE)
	-- Gardien de temple : coiffe en or, plumes de pierre, runes et mousse.
	local moss = rgb(100, 180, 80)
	k:box(GOLD, 2.2, 0.34, 1.95, at(0, 3.15, -0.35), METAL)
	for i = -2, 2 do
		k:box(
			if i % 2 == 0 then color else rgb(60, 170, 175),
			0.44,
			1.5 - math.abs(i) * 0.18,
			0.4,
			at(i * 0.44, 3.8, -0.1, 10, 0, i * -13),
			STONE
		)
	end
	for _, side in { -1, 1 } do
		k:oval(moss, 1.6, 0.4, 1.5, at(side * 2.25, 1.95, 0.1, 0, 0, side * -14))
		k:oval(light(moss, 0.15), 0.5, 1.1, 0.3, at(side * 1.75, 1.35, -0.86))
		k:box(GOLD, 1.1, 0.3, 1.1, at(side * 2.5, -0.5, -0.1, 0, 0, side * 6), METAL)
		k:box(accent, 0.5, 0.12, 0.12, at(side * 0.9, -1.7, -0.6), NEON)
	end
	return 3.1, false, 2.2
end

-- Slime du marais : bave, bulles, roseaux et un nénuphar sur la tête.
DRAWERS.bogBlob = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	k:oval(color, 4, 2.9, 3.9, at(0, 0, 0), SMOOTH)
	k:oval(color, 3, 2.2, 3, at(0, 1, 0.1), SMOOTH)
	around(9, 1.8, -1.2, function(cf, i)
		k:oval(
			if i % 2 == 0 then dark(color, 0.18) else light(color, 0.12),
			1.5,
			0.8,
			1.2 + (i % 3) * 0.3,
			cf
		)
	end)
	for _, side in { -1, 1 } do
		k:ball(color, 1.25, at(side * 0.72, 1.75, -0.85), SMOOTH)
		k:ball(
			light(accent, 0.2),
			0.5,
			at(side * 1.5, 0.75 - side * 0.3, -1.15),
			{ glass = true, alpha = 0.2 }
		)
	end
	k:eyes(0.72, 0.95, at(0, 1.85, -1.35), rgb(255, 215, 70), true)
	k:fangs(2, 0.85, at(0, 0.2, -1.85), 5)
	k:cyl(rgb(60, 140, 80), 1.7, 0.18, at(0.1, 2.15, 0.35, -8, 0, 6))
	k:bloom(rgb(255, 160, 210), 1.1, at(0.1, 2.32, 0.35))
	for i, x in { -1.3, -1.6, 1.45 } do
		k:cyl(rgb(100, 165, 75), 0.14, 2.6, at(x, 1.3, 0.7 + i * 0.15, 10, 0, x * -6))
		k:cyl(
			rgb(120, 74, 44),
			0.38,
			0.85,
			at(x, 1.3, 0.7 + i * 0.15, 10, 0, x * -6) * at(0, 1.35, 0)
		)
	end
	k:ball(accent, 0.62, at(-1.2, 0.4, -1.45), NEON)
	k:ball(accent, 0.42, at(1.55, -0.2, -1.2), NEON)
	return 1.6, false, 1.9
end

-- Brute en gomme : un ourson en bonbon tout en colère, couvert de sucre.
DRAWERS.gummy = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local jelly: Look = { alpha = 0.08, shine = 0.12, smooth = true }
	k:oval(color, 3.5, 3, 3, at(0, -0.1, 0), jelly)
	k:oval(light(color, 0.4), 2.2, 2, 0.8, at(0, -0.25, -1.2), jelly)
	k:oval(color, 2.9, 2.4, 2.6, at(0, 1.85, -0.2), jelly)
	k:oval(light(color, 0.4), 1.4, 0.95, 0.9, at(0, 1.45, -1.25), jelly)
	k:oval(INK, 0.5, 0.34, 0.3, at(0, 1.75, -1.68), SMOOTH)
	k:fangs(0.9, 0.32, at(0, 1.2, -1.68), 3)
	k:eyes(0.66, 0.68, at(0, 2.2, -1.38), INK, true)
	for _, side in { -1, 1 } do
		k:ball(color, 1.05, at(side * 1.05, 2.85, -0.1), jelly)
		k:oval(light(color, 0.4), 0.62, 0.62, 0.4, at(side * 1.05, 2.85, -0.52), jelly)
		k:oval(color, 1.15, 1.7, 1.2, at(side * 1.75, 0.45, -0.55, -50, 0, side * 24), jelly)
		k:oval(color, 1.35, 1, 1.7, at(side * 0.95, -1.15, -0.75), jelly)
		k:disc(light(color, 0.4), 0.75, 0.2, at(side * 0.95, -1.05, -1.62))
	end
	-- Grains de sucre et bonbon papillote sur la tête.
	for i = 0, 9 do
		local a = i * 137.5
		k:box(
			if i % 2 == 0 then WHITE else accent,
			0.24,
			0.24,
			0.24,
			at(0, 0.6, 0, 0, a, 0) * at(0, (i % 5) * 0.55 - 1, -1.5 + (i % 5) * 0.06, 30, 40, 0),
			NEON
		)
	end
	k:ball(accent, 0.95, at(0, 3.35, -0.1))
	for _, side in { -1, 1 } do
		k:tri(light(accent, 0.3), 0.8, 0.6, 0.3, at(side * 0.95, 3.35, -0.1, 0, 0, side * 90))
	end
	return 1.6, false, 1.9
end

-- Slime de magma : lave qui brille sous une croûte de roche, flammes sur la tête.
DRAWERS.magmaBlob = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local crust = light(color, 0.08)
	k:oval(accent, 3.9, 3.1, 3.8, at(0, 0, 0), NEON)
	for row, y in { -0.75, 0.25, 1.05 } do
		local r = 1.95 * math.sqrt(1 - (y / 1.55) ^ 2)
		local n = if row == 3 then 5 else 8
		around(n, r, y, function(cf, i)
			-- La bouche et les yeux restent dégagés.
			if not (row == 2 and i == 0) then
				k:box(
					if (i + row) % 2 == 0 then crust else dark(color, 0.1),
					1.25,
					0.9,
					0.5,
					cf * at(0, 0, 0, y * 34, 0, (i % 3 - 1) * 10),
					STONE
				)
			end
		end, row * 22 - 22)
	end
	k:box(crust, 1.5, 0.6, 1.4, at(0, 1.5, 0.2, 0, 30, 0), STONE)
	drips(k, accent, 1.8, -1.2, 7, 0.9, NEON)
	k:eyes(0.68, 0.95, at(0, 0.78, -1.82), rgb(255, 220, 60), true)
	k:fangs(1.7, 0.62, at(0, -0.12, -2.08), 5, rgb(255, 205, 80))
	k:flame(1.9, at(0, 1.65, 0.1))
	k:flame(1.1, at(0.85, 1.4, 0.3, 0, 0, -18))
	k:flame(1.1, at(-0.85, 1.4, 0.3, 0, 0, 18))
	return 1.6, false, 1.9
end

-- Champignon toxique : grand chapeau à pois, bave verte et petits bras.
DRAWERS.shroom = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local poison = rgb(150, 235, 80)
	k:oval(accent, 2.5, 2.9, 2.4, at(0, -0.1, 0), SMOOTH)
	k:cyl(dark(accent, 0.1), 4, 0.24, at(0, 1.1, 0))
	k:oval(color, 5, 3, 5, at(0, 1.45, 0))
	k:oval(dark(color, 0.18), 5.1, 0.95, 5.1, at(0, 1.35, 0))
	for i, p in
		{
			{ 20, 1.35, 1.1 },
			{ 95, 1.6, 0.85 },
			{ 165, 1.3, 1.15 },
			{ 240, 1.65, 0.8 },
			{ 310, 1.4, 1 },
		}
	do
		local y = 1.45 + 1.5 * math.sqrt(1 - (p[2] / 2.5) ^ 2)
		k:oval(
			if i % 2 == 0 then WHITE else accent,
			p[3],
			0.3,
			p[3],
			at(0, 0, 0, 0, p[1], 0) * at(0, y, -p[2], -30, 0, 0)
		)
	end
	k:oval(WHITE, 1.1, 0.3, 1.1, at(0, 2.93, 0))
	k:group(at(0, 0, 0, 0, 22, 0), function()
		-- Tournées d'un cran : aucune goutte devant le visage.
		drips(k, poison, 2.25, 0.95, 8, 0.5, NEON)
	end)
	k:eyes(0.52, 0.72, at(0, 0.28, -1.12), rgb(150, 60, 200), true)
	k:fangs(1.15, 0.5, at(0, -0.5, -1.13), 4)
	for _, side in { -1, 1 } do
		k:oval(accent, 0.5, 1.2, 0.5, at(side * 1.4, -0.2, -0.45, -40, 0, side * 38), SMOOTH)
		k:oval(dark(color, 0.3), 0.95, 0.66, 1.3, at(side * 0.6, -1.2, -0.25))
	end
	k:ball(poison, 0.42, at(1.75, 0.1, -1.05), NEON)
	k:ball(poison, 0.3, at(-1.7, -0.35, -1.2), NEON)
	return 1.45, false, 2.3
end

-- Spectre de cendres : capuche, manteau déchiré, griffes et braises.
DRAWERS.ghost = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local cloth = light(color, 0.1)
	k:oval(color, 2.9, 3.3, 2.8, at(0, 0.25, 0.1))
	k:oval(cloth, 2.6, 2.5, 2.5, at(0, 1.35, 0.1))
	k:tri(cloth, 1.7, 1.5, 0.9, at(0, 2.1, 0.5, 34, 0, 0))
	k:oval(INK, 1.8, 1.7, 0.7, at(0, 1.3, -0.92), SMOOTH)
	k:ring({ dark(cloth, 0.12) }, 0.86, 0.26, 0.44, 11, at(0, 1.3, -1.02, 90, 0, 0))
	for _, side in { -1, 1 } do
		k:oval(accent, 0.55, 0.34, 0.2, at(side * 0.38, 1.5, -1.25, 0, 0, side * 24), NEON)
		-- Manches et griffes.
		k:oval(cloth, 1, 0.95, 2, at(side * 1.55, 0.35, -0.75, 14, side * -16, 0))
		for f = -1, 1 do
			k:oval(
				rgb(235, 225, 215),
				0.16,
				0.18,
				0.75,
				at(side * 1.75 + f * 0.24, 0.1, -1.95, -16, f * -14, 0)
			)
		end
	end
	for i = -1, 1 do
		k:oval(accent, 0.22, 0.3 + (1 - math.abs(i)) * 0.16, 0.16, at(i * 0.28, 0.92, -1.24), NEON)
	end
	-- Bas du manteau en lambeaux.
	around(8, 0.95, -1.35, function(cf, i)
		k:oval(
			if i % 2 == 0 then color else cloth,
			0.95,
			1.9 + (i % 3) * 0.55,
			0.5,
			cf * at(0, -0.2, 0, -12, 0, 0)
		)
	end)
	k:cyl(accent, 2.1, 0.2, at(0, -0.15, 0.1), { neon = true, alpha = 0.35 })
	for i = 0, 5 do
		k:ball(
			if i % 2 == 0 then accent else rgb(255, 220, 110),
			0.3 + (i % 3) * 0.1,
			at(0, 0, 0, 0, i * 60 + 20, 0) * at(0, 1.6 - i * 0.6, -1.95),
			NEON
		)
	end
	return 4, true, 1.5
end

-- Étoile de l'ombre : une grande étoile noire bordée de lumière, et sa traînée.
DRAWERS.star = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	k:star(accent, 6.3, 0.5, at(0, 0, 0.24), NEON)
	k:star(color, 5.5, 0.9, at(0, 0, 0))
	k:ball(color, 2.7, at(0, 0, 0), SMOOTH)
	k:eyes(0.55, 0.85, at(0, 0.3, -1.22), accent, true)
	k:fangs(1.15, 0.45, at(0, -0.5, -1.2), 4)
	for i = 0, 4 do
		k:gem(light(accent, 0.3), 0.42, at(0, 0, 0, 0, 0, i * 72) * at(0, 2.1, -0.55))
	end
	-- Traînée de comète.
	for i = 0, 3 do
		k:oval(
			accent:Lerp(color, i * 0.28),
			1.3 - i * 0.24,
			1.3 - i * 0.24,
			1.2,
			at((i % 2) * 0.5 - 0.25, 0.2 * i, 1 + i * 0.8),
			{ neon = true, alpha = 0.15 + i * 0.16 }
		)
	end
	for i = 0, 2 do
		k:ball(WHITE, 0.3, at(0, 0, 0, 0, 0, i * 120 + 30) * at(0, 2.7, 0.2), NEON)
	end
	return 4.5, true, 2
end

-- Tiki : un totem sculpté avec des plumes, des bras, un bouclier et une jupe d'herbe.
DRAWERS.tiki = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local shade = dark(color, 0.32)
	local paint = rgb(255, 215, 80)
	k:box(color, 2.7, 2.4, 1.8, at(0, 0.75, 0), WOOD)
	k:box(shade, 2.95, 0.4, 2, at(0, 2, 0), WOOD)
	k:box(shade, 2.3, 1.2, 1.5, at(0, -0.95, 0), WOOD)
	for i = -3, 3 do
		k:oval(
			if i % 2 == 0
				then accent
				else (if i % 4 == 1 or i % 4 == -3 then rgb(235, 70, 70) else paint),
			0.5,
			2.2 - math.abs(i) * 0.2,
			0.3,
			at(i * 0.4, 2.95 - math.abs(i) * 0.12, 0.15, 6, 0, i * -13)
		)
	end
	k:eyes(0.68, 0.95, at(0, 1.25, -0.95), RED, true)
	k:oval(shade, 0.6, 0.95, 0.8, at(0, 0.72, -1.05), WOOD)
	k:fangs(2.1, 0.75, at(0, -0.02, -0.92), 5)
	for _, side in { -1, 1 } do
		for i = 0, 1 do
			k:box(
				if i == 0 then paint else accent,
				0.62,
				0.14,
				0.12,
				at(side * 0.98, 0.72 - i * 0.24, -0.92, 0, 0, side * -14)
			)
		end
		k:disc(GOLD, 0.7, 0.24, at(side * 1.5, 0.6, -0.1, 0, 90, 0), METAL)
		k:oval(color, 0.55, 1.6, 0.55, at(side * 1.6, -0.25, -0.35, -30, 0, side * 34), WOOD)
		k:oval(shade, 0.9, 0.7, 1.15, at(side * 0.65, -2.45, -0.2), WOOD)
		k:cyl(color, 0.7, 0.9, at(side * 0.65, -1.95, 0), WOOD)
	end
	around(12, 1.1, -1.5, function(cf, i)
		k:oval(
			if i % 2 == 0 then accent else light(accent, 0.25),
			0.62,
			1.4,
			0.24,
			cf * at(0, 0, 0, -16, 0, 0)
		)
	end)
	-- Lance.
	k:cyl(shade, 0.2, 5, at(-2.05, 0.1, -0.95, 0, 0, 0), WOOD)
	k:tri(rgb(215, 222, 235), 0.7, 1.1, 0.2, at(-2.05, 2.55, -0.95), METAL)
	k:cyl(rgb(235, 70, 70), 0.42, 0.34, at(-2.05, 2.4, -0.95))
	return 2.8, false, 1.6
end

-- Poisson-globe : tout gonflé, avec des pointes partout.
DRAWERS.puffer = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local belly = light(color, 0.7)
	k:ball(color, 3.4, at(0, 0, 0), SMOOTH)
	k:oval(belly, 3, 2.2, 3.1, at(0, -0.66, -0.08), SMOOTH)
	local count = 26
	for i = 0, count - 1 do
		local y = 1 - (i + 0.5) / count * 2
		local r = math.sqrt(1 - y * y)
		local a = i * 2.39996
		local dir = Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
		-- Rien devant les yeux et la bouche.
		if not (dir.Z < -0.62 and math.abs(dir.Y) < 0.62) then
			local pos = dir * 1.62
			k:tri(
				if y > -0.1 then accent else dark(belly, 0.12),
				0.5,
				0.95,
				0.3,
				CFrame.lookAt(pos, pos * 2) * at(0, 0, 0, -90, 0, 0)
			)
		end
	end
	k:eyes(0.78, 0.95, at(0, 0.5, -1.45), rgb(60, 170, 235), true)
	k:oval(rgb(255, 120, 110), 0.95, 0.66, 0.5, at(0, -0.38, -1.66), SMOOTH)
	k:oval(rgb(110, 25, 50), 0.6, 0.34, 0.3, at(0, -0.38, -1.84), SMOOTH)
	k:box(WHITE, 0.34, 0.24, 0.14, at(0, -0.24, -1.97), SMOOTH)
	for _, side in { -1, 1 } do
		for i = -1, 1 do
			k:oval(
				if i == 0 then rgb(255, 140, 70) else dark(color, 0.12),
				1.2,
				0.42,
				0.18,
				at(side * 1.6, -0.1, 0.1, 0, side * -24, side * i * 24)
					* at(side * 0.45, 0, i * 0.05)
			)
		end
		k:oval(
			rgb(255, 150, 110),
			0.5,
			0.3,
			0.2,
			at(side * 1.22, -0.12, -1.28, 0, side * -42, 0),
			SMOOTH
		)
	end
	for i = -1, 1 do
		k:oval(
			if i == 0 then rgb(255, 140, 70) else dark(color, 0.12),
			0.24,
			0.55,
			1.4,
			at(0, 0, 1.6, i * -28, 0, 0) * at(0, 0, 0.55)
		)
		k:oval(
			dark(color, 0.15),
			0.4,
			0.9,
			0.62,
			at(i * 0.5, 0.35 + (1 - math.abs(i)) * 0.15, -0.35, 0, 0, i * -18) * at(0, 1.45, 0)
		)
	end
	return 3, true, 1.9
end

-- Nuage d'orage : gros nuage gonflé, éclairs et gouttes de pluie.
DRAWERS.cloud = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local top = light(color, 0.22)
	for i, p in
		{
			{ 0, 0.1, 0, 3 },
			{ -1.7, -0.15, 0.1, 2.2 },
			{ 1.7, -0.15, 0.1, 2.2 },
			{ -0.85, 1.05, 0.25, 2.1 },
			{ 0.95, 1, 0.3, 2 },
			{ 0.05, 1.5, 0.45, 1.7 },
			{ -2.6, -0.4, 0.2, 1.4 },
			{ 2.6, -0.4, 0.2, 1.4 },
			{ -0.9, -0.2, 1, 2 },
			{ 0.9, -0.2, 1, 2 },
		}
	do
		k:ball(if i >= 4 and i <= 6 then top else color, p[4], at(p[1], p[2], p[3]), SMOOTH)
	end
	k:eyes(0.62, 0.9, at(0, 0.35, -1.38), rgb(255, 215, 60), true)
	k:fangs(1.4, 0.52, at(0, -0.55, -1.36), 4)
	-- Trois éclairs en zigzag.
	for i, x in { -1.6, 0.15, 1.7 } do
		local s = if i == 2 then 1.15 else 0.85
		k:group(at(x, -1.35, 0.1), function()
			k:box(accent, 0.5 * s, 1.3 * s, 0.34, at(0, -0.35 * s, 0, 0, 0, -28), NEON)
			k:box(accent, 0.95 * s, 0.34 * s, 0.4, at(0, -0.9 * s, 0, 0, 0, 10), NEON)
			k:tri(accent, 0.55 * s, 1.5 * s, 0.34, at(0.15 * s, -1 * s, 0, 0, 0, 160), NEON)
		end)
	end
	for i = 0, 4 do
		k:oval(
			rgb(110, 190, 255),
			0.26,
			0.6,
			0.26,
			at(i * 0.95 - 1.9, -1.9 - (i % 2) * 0.8, 0.85, 0, 0, 10),
			NEON
		)
	end
	for _, side in { -1, 1 } do
		k:ball(top, 0.95, at(side * 2.55, 0.45, -0.85))
	end
	return 5.5, true, 2.3
end

-- Robot bugué : écran, pinces, chenilles et cubes de bug qui flottent autour de lui.
DRAWERS.robot = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local metal = light(color, 0.35)
	local pink = rgb(255, 60, 200)
	k:box(color, 2.7, 1.9, 2.1, at(0, 0.05, 0))
	k:box(metal, 2.85, 0.4, 2.25, at(0, 0.85, 0))
	k:box(INK, 1.7, 0.95, 0.2, at(0, -0.05, -1.05), SMOOTH)
	for i = -2, 2 do
		k:box(
			if i % 2 == 0 then accent else pink,
			0.2,
			0.28 + (i + 2) * 7 % 4 * 0.13,
			0.14,
			at(i * 0.29, -0.05, -1.15),
			NEON
		)
	end
	k:cyl(metal, 0.9, 0.5, at(0, 1.2, 0))
	k:box(metal, 2.6, 1.7, 2, at(0, 2.15, 0, 0, 0, 3))
	k:box(INK, 2.2, 1.25, 0.2, at(0, 2.15, -0.98, 0, 0, 3), SMOOTH)
	-- Un œil carré, un œil en croix : il est bugué.
	k:box(RED, 0.6, 0.34, 0.14, at(0.52, 2.3, -1.1, 0, 0, 20), NEON)
	k:box(accent, 0.62, 0.16, 0.14, at(-0.52, 2.3, -1.1, 0, 0, 45), NEON)
	k:box(accent, 0.62, 0.16, 0.18, at(-0.52, 2.3, -1.1, 0, 0, -45), NEON)
	for i = -2, 2 do
		k:box(accent, 0.26, 0.14, 0.14, at(i * 0.26, 1.82 + (i % 2) * 0.12, -1.1), NEON)
	end
	k:cyl(metal, 0.16, 0.9, at(0.5, 3.4, 0, 0, 0, -12), METAL)
	k:ball(pink, 0.5, at(0.6, 3.95, 0), NEON)
	k:disc(metal, 0.75, 0.3, at(-1.42, 2.15, 0, 0, 90, 0))
	k:disc(accent, 0.45, 0.4, at(-1.42, 2.15, 0, 0, 90, 0), NEON)
	k:disc(metal, 0.75, 0.3, at(1.42, 2.25, 0, 0, 90, 0))
	k:disc(pink, 0.45, 0.4, at(1.42, 2.25, 0, 0, 90, 0), NEON)
	for _, side in { -1, 1 } do
		k:ball(metal, 0.95, at(side * 1.6, 0.6, 0))
		k:oval(color, 0.55, 1.2, 0.55, at(side * 1.95, 0, -0.35, -30, 0, side * 18))
		k:ball(metal, 0.7, at(side * 2.1, -0.5, -0.8))
		for f = -1, 1, 2 do
			k:box(accent, 0.2, 0.34, 0.85, at(side * 2.1 + f * 0.28, -0.55, -1.35, 0, f * 12, 0))
		end
		-- Chenilles.
		k:box(INK, 0.95, 0.95, 2.5, at(side * 0.95, -1.9, 0))
		for i = -1, 1 do
			k:disc(metal, 0.72, 0.16, at(side * 1.46, -1.9, i * 0.8, 0, 90, 0))
		end
		k:box(accent, 1, 0.14, 2.56, at(side * 0.95, -1.45, 0), NEON)
	end
	k:box(metal, 1.6, 0.6, 1.5, at(0, -1.15, 0))
	for i, p in { { -1.9, 1.6, 0.6 }, { 2, 2.7, 0.3 }, { -1.7, 3.3, -0.2 }, { 2.4, 1.4, 0.8 } } do
		k:box(
			if i % 2 == 0 then accent else pink,
			0.34,
			0.34,
			0.34,
			at(p[1], p[2], p[3], 0, i * 20, 0),
			NEON
		)
	end
	return 2.5, false, 1.6
end

-- Œil du vide : paupières de pierre, iris en anneaux, tentacules et couronne d'épines.
DRAWERS.eye = function(k: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local skin = light(color, 0.16)
	k:ball(skin, 3.7, at(0, 0, 0.1))
	k:oval(rgb(255, 246, 250), 2.95, 2.95, 1.2, at(0, 0, -1.35), SMOOTH)
	k:oval(accent, 1.75, 1.75, 0.5, at(0, -0.05, -1.86), NEON)
	k:oval(dark(accent, 0.5), 1.3, 1.3, 0.4, at(0, -0.05, -1.98), SMOOTH)
	k:oval(INK, 0.5, 1.15, 0.3, at(0, -0.05, -2.12), SMOOTH)
	k:ball(WHITE, 0.36, at(0.36, 0.4, -2.12), NEON)
	-- Paupières lourdes : il est fâché.
	for _, side in { -1, 1 } do
		k:oval(skin, 2.2, 0.95, 1.3, at(side * 0.72, 1.28, -1.3, 0, side * -16, side * 24), SMOOTH)
	end
	k:oval(skin, 2.9, 0.7, 1.1, at(0, -1.4, -1.15), SMOOTH)
	for i = -2, 2 do
		k:tri(
			accent,
			0.62,
			1.3 - math.abs(i) * 0.16,
			0.4,
			at(0, 0, 0.1, 0, 0, i * -28) * at(0, 1.72, 0),
			NEON
		)
	end
	for i = 0, 5 do
		local tip = k:tube(
			{ skin, color },
			{ 0.36, 0.32, 0.26, 0.2 },
			2.3,
			if i % 2 == 0 then 60 else -40,
			at(0, 0, 0.1, 0, i * 60 + 30, 0) * at(0, -1.25, -1, -150, 0, 0)
		)
		k:ball(accent, 0.46, tip, NEON)
	end
	k:group(at(0, 0, 0.1, 16, 0, 10), function()
		k:cyl(accent, 5.4, 0.1, at(0, 0, 0), { neon = true, alpha = 0.45 })
		for i = 0, 2 do
			k:gem(light(accent, 0.4), 0.55, at(0, 0, 0, 0, i * 120 + 60, 0) * at(0, 0, -2.6))
		end
	end)
	return 4.5, true, 1.9
end

-- Construit l'ennemi `info` à `cframe` (au sol), à la taille `scale`.
function EnemyModels.build(
	name: string,
	kind: string,
	color: Color3,
	accent: Color3,
	scale: number,
	cframe: CFrame
): Built
	local model = Instance.new("Model")
	model.Name = name
	local drawer = DRAWERS[kind] or DRAWERS.bogBlob

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 2 * scale
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Anchored = false
	root.Parent = model
	model.PrimaryPart = root

	-- On dessine à l'endroit final : le centre est posé plus haut une fois la hauteur connue.
	-- (Les pièces sont placées par rapport à Root, puis tout monte ensemble.)
	root.CFrame = cframe
	local kit = Sculpt.new(model, root.CFrame, scale, { weld = root, shine = 0.06 })
	local height, flying, radius = drawer(kit, color, accent)
	height *= scale
	radius *= scale
	model:PivotTo(cframe * CFrame.new(0, height, 0))

	-- Nom au-dessus (seul son joueur le voit : EnemyController cache les autres ennemis).
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Etiquette"
	billboard.Size = UDim2.fromOffset(220, 46)
	billboard.StudsOffset = Vector3.new(0, 4 * scale, 0)
	billboard.MaxDistance = 120
	billboard.Parent = root
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0.6, 0)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = name
	title.TextColor3 = Color3.fromRGB(255, 90, 80)
	title.TextStrokeTransparency = 0.2
	title.Parent = billboard
	local status = Instance.new("TextLabel")
	status.Name = "Etat"
	status.BackgroundTransparency = 1
	status.Position = UDim2.fromScale(0, 0.6)
	status.Size = UDim2.new(1, 0, 0.4, 0)
	status.Font = Enum.Font.FredokaOne
	status.TextScaled = true
	status.Text = "is chasing you!"
	status.TextColor3 = Color3.fromRGB(255, 255, 255)
	status.TextStrokeTransparency = 0.3
	status.Parent = billboard

	-- Petites étincelles de sa couleur, et des étoiles quand il est assommé.
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(accent)
	sparks.LightEmission = 0.6
	sparks.Rate = 3
	sparks.Lifetime = NumberRange.new(0.6, 1.2)
	sparks.Speed = NumberRange.new(0.5, 1.5)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = NumberSequence.new(0.35 * scale, 0)
	sparks.Parent = root
	local stars = Instance.new("ParticleEmitter")
	stars.Name = "Etoiles"
	stars.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90))
	stars.LightEmission = 1
	stars.Enabled = false
	stars.Speed = NumberRange.new(4, 8)
	stars.Lifetime = NumberRange.new(0.4, 0.7)
	stars.SpreadAngle = Vector2.new(180, 180)
	stars.Size = NumberSequence.new(0.7, 0)
	stars.Parent = root
	-- Contour sombre : il ne se fond plus dans le sol de son monde (contrôle du 20/12 : le
	-- scorpion rouge sur le sol rouge du canyon).
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(25, 15, 30)
	outline.OutlineTransparency = 0
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model
	-- Nuage de fumée quand il apparaît ou disparaît (20/12, « plus d'effets »).
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Fumee"
	smoke.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5))
	smoke.Enabled = false
	smoke.Speed = NumberRange.new(3, 7)
	smoke.Lifetime = NumberRange.new(0.5, 0.9)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-90, 90)
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2 * scale),
		NumberSequenceKeypoint.new(1, 3 * scale),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Parent = root

	return {
		model = model,
		root = root,
		height = height,
		flying = flying,
		radius = radius,
		status = status,
		stars = stars,
		smoke = smoke,
	}
end

return EnemyModels
