--!strict
-- Les arches des mondes (23/12 : avant, la même arche rayée recolorée partout). Chaque monde a la
-- sienne, à son entrée (GateSystem) et en plus grand au milieu (Landmarks) : tronc fleuri,
-- champignon géant, gueule de volcan, totems, arc-en-ciel...
--
-- Repère : milieu du sol sous l'arche ; elle s'étend le long de X. L'avant (-Z) regarde vers les
-- joueurs qui arrivent. À l'échelle 1, les pieds sont à x = 14 et -14 : garder le passage libre
-- entre -11 et 11 jusqu'à 17 de haut (le cadenas de la barrière y dort). 45 à 75 pièces chacune.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local ArchModels = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local M = Enum.Material
local at, light, dark = Sculpt.at, Sculpt.light, Sculpt.dark
local rgb = Color3.fromRGB
local WHITE, INK, GOLD, BULB = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD, Sculpt.BULB
local NEON, METAL = Sculpt.NEON, Sculpt.METAL
local HARD: Look = { solid = true }
local SHINY: Look = { solid = true, shine = 0.28 }
local WOOD: Look = { solid = true, mat = M.Wood }
local STONE: Look = { solid = true, mat = M.Slate }
local LEAF: Look = { mat = M.LeafyGrass }
local SOFT: Look = { smooth = true }

local X = 14 -- place des pieds

-- Les deux côtés : side = -1 (gauche) puis 1 (droite).
local function both(draw: (side: number, x: number) -> ())
	draw(-1, -X)
	draw(1, X)
end

-- n places le long d'un demi-cercle. Dans chaque place, +X pointe vers l'extérieur et +Y suit
-- l'arc. t va de 0 (à droite) à 1 (à gauche).
local function arc(n: number, r: number, y: number, draw: (cf: CFrame, i: number, t: number) -> ())
	for i = 1, n do
		local t = (i - 0.5) / n
		draw(at(0, y, 0, 0, 0, t * 180) * at(r, 0, 0), i, t)
	end
end

-- Longueur d'un morceau pour que n morceaux fassent tout l'arc sans trou.
local function step(n: number, r: number): number
	return 2 * r * math.tan(math.pi / n / 2)
end

-- Une ampoule au sommet : la seule vraie lumière de l'arche.
local function topLight(part: BasePart, color: Color3)
	Build.light(part, color, 24, 1.2)
end

-- Chaque dessin renvoie la hauteur du milieu du panneau.
local styles: { [string]: (k: Kit, accent: Color3) -> number } = {}

-- Prairie : deux petits arbres dont les branches se rejoignent, avec des fleurs.
function styles.prairie(k)
	local bark, leaf = rgb(150, 104, 66), rgb(96, 190, 84)
	both(function(_, x)
		k:box(rgb(214, 204, 190), 6.4, 1.8, 6.4, at(x, 0.9, 0), STONE)
		k:oval(leaf, 7, 2.2, 7, at(x, 1.9, 0), LEAF)
		k:cyl(bark, 2.8, 10, at(x, 5.6, 0), WOOD)
	end)
	arc(11, X, 10.5, function(cf, i)
		local big = if i % 2 == 0 then 5.4 else 4.6
		k:oval(if i % 2 == 0 then light(leaf, 0.1) else leaf, big, 6.2, big, cf, LEAF)
	end)
	local petals =
		{ rgb(255, 150, 190), rgb(255, 226, 110), rgb(255, 255, 255), rgb(190, 150, 255) }
	for i, turn in { 14, 44, 68, 112, 136, 166 } do
		k:bloom(
			petals[(i - 1) % 4 + 1],
			4,
			at(0, 10.5, 0, 0, 0, turn)
				* at(X + 1.7, 0, if i % 2 == 0 then 1.2 else -1.2, 0, 0, -90)
				* at(0, 0, 0, if i % 2 == 0 then 26 else -26, 0, 0),
			nil,
			4
		)
	end
	-- Une coccinelle qui grimpe.
	k:oval(rgb(236, 64, 62), 2.2, 1.7, 1.7, at(-X, 7.4, -1.8, 0, 0, 70), SOFT)
	k:ball(INK, 1.1, at(-X + 0.35, 8.5, -1.9), SOFT)
	return 28.6
end

-- Forêt : un portique en rondins, de la mousse et deux lanternes.
function styles.foret(k)
	local bark, cut = rgb(116, 80, 54), rgb(226, 184, 128)
	both(function(side, x)
		k:cyl(bark, 4.2, 17, at(x, 8.5, 0), WOOD)
		k:cyl(dark(bark, 0.2), 5.4, 2.2, at(x, 1.1, 0), WOOD)
		k:oval(rgb(98, 160, 74), 5, 1.6, 3, at(x - side * 0.8, 2.4, -1.8), LEAF)
		k:box(dark(bark, 0.1), 1.8, 9.4, 1.8, at(x - side * 3.9, 15.4, 0, 0, 0, side * 45), WOOD)
		-- Le bout coupé de la grosse poutre.
		k:cyl(cut, 3.6, 0.5, at(side * 19.3, 19, 0, 0, 0, 90), WOOD)
		k:cyl(dark(cut, 0.25), 1.9, 0.5, at(side * 19.42, 19, 0, 0, 0, 90), WOOD)
		-- Champignons sur le tronc.
		for i = 0, 1 do
			k:oval(
				rgb(228, 72, 62),
				3 - i * 0.7,
				1.3,
				3 - i * 0.7,
				at(x + side * (1.9 - i * 3.4), 6 + i * 3, -1.4)
			)
		end
		-- La lanterne pendue.
		k:cyl(INK, 0.3, 2.4, at(side * 8, 16.6, 0))
		k:box(rgb(74, 58, 66), 2.4, 0.5, 2.4, at(side * 8, 15.4, 0))
		k:box(BULB, 1.7, 2, 1.7, at(side * 8, 14.2, 0), NEON)
		-- Un sapin au bout de la poutre.
		k:tri(rgb(52, 116, 68), 5, 5, 2.6, at(side * 14.4, 20.4, 0), LEAF)
		k:tri(rgb(66, 138, 80), 3.6, 4.2, 2.24, at(side * 14.4, 23.4, 0), LEAF)
	end)
	k:cyl(bark, 4.2, 38.4, at(0, 19, 0, 0, 0, 90), WOOD)
	for i, x in { -10.4, -3, 5.4, 11 } do
		k:oval(
			if i % 2 == 0 then rgb(98, 160, 74) else rgb(116, 178, 84),
			6.4,
			1.8,
			4,
			at(x, 21, 0),
			LEAF
		)
	end
	return 25
end

-- Plage : deux palmiers et une planche de surf posée entre les deux.
function styles.plage(k)
	local trunk, palm = rgb(180, 134, 88), rgb(76, 178, 92)
	both(function(side, x)
		k:oval(rgb(244, 216, 150), 9, 2.4, 8, at(x, 0.3, 0), { mat = M.Sand })
		for i = 0, 4 do
			k:cyl(
				if i % 2 == 0 then trunk else light(trunk, 0.12),
				3.3 - i * 0.25,
				5,
				at(x + side * (i * i * 0.16), 2.4 + i * 4.5, 0, 0, 0, -side * i * 4),
				WOOD
			)
		end
		local top = at(x + side * 3.7, 23, 0)
		for i = 0, 5 do
			k:oval(
				if i % 2 == 0 then palm else light(palm, 0.12),
				3.4,
				1.1,
				10,
				top * at(0, 0, 0, 0, i * 60 + 15, 0) * at(0, -0.6, -4.4, -20, 0, 0),
				LEAF
			)
		end
		k:ball(rgb(124, 82, 52), 1.9, at(x + side * 2.4, 21.6, -1.5), WOOD)
		k:ball(rgb(140, 94, 60), 1.8, at(x + side * 4.6, 21.4, -1.4), WOOD)
		-- Les cordes qui tiennent la planche.
		k:cyl(rgb(240, 226, 190), 3.6, 1.1, at(x + side * 1.5, 18.9, 0, 0, 0, -side * 13))
	end)
	k:oval(rgb(64, 196, 214), 34, 5.4, 1.8, at(0, 19, -2), SOFT)
	k:oval(rgb(255, 250, 238), 30, 2.4, 2, at(0, 19, -2), SOFT)
	k:oval(rgb(255, 122, 96), 28, 0.9, 2.2, at(0, 19, -2), SOFT)
	k:star(rgb(255, 150, 90), 3.6, 1, at(-X - 0.4, 3, -3.6, -20, 0, 12))
	return 25
end

-- Désert : une porte de temple égyptien, avec un soleil ailé.
function styles.desert(k)
	local sand, blue, red = rgb(226, 184, 112), rgb(52, 178, 190), rgb(206, 84, 62)
	both(function(side, x)
		k:box(dark(sand, 0.14), 6.4, 2, 6.4, at(x + side * 0.4, 1, 0), STONE)
		k:box(sand, 5.6, 8, 5.6, at(x + side * 0.3, 6, 0), STONE)
		k:box(blue, 5.7, 1, 5.7, at(x + side * 0.3, 10.4, 0), SOFT)
		k:box(light(sand, 0.1), 5, 7, 5, at(x + side * 0.3, 14.4, 0), STONE)
		k:box(GOLD, 5.3, 0.9, 5.3, at(x + side * 0.3, 18.1, 0), METAL)
		-- Un œil peint et des signes.
		k:oval(WHITE, 2.8, 1.3, 0.4, at(x + side * 0.3, 7.6, -2.8), SOFT)
		k:ball(INK, 1, at(x + side * 0.3, 7.6, -2.7), SOFT)
		k:box(blue, 3.4, 0.4, 0.4, at(x + side * 0.3, 8.9, -2.8, 0, 0, side * 6), SOFT)
		k:tri(red, 2, 1.7, 0.5, at(x + side * 0.3, 3.6, -2.8), SOFT)
		k:disc(GOLD, 1.8, 0.5, at(x + side * 0.3, 14.6, -2.5), METAL)
	end)
	k:box(sand, 36, 4, 4.6, at(0, 20.4, 0), STONE)
	k:box(light(sand, 0.12), 38.6, 1.5, 6, at(0, 23.1, 0), STONE)
	for i = -4, 4 do
		if math.abs(i) > 2 then
			k:box(if i % 2 == 0 then blue else red, 2, 2.6, 5, at(i * 3.9, 20.4, 0), SOFT)
		end
	end
	for _, z in { -1, 1 } do
		k:group(at(0, 19.6, 0, 0, if z < 0 then 0 else 180, 0) * at(0, 0, -2.6), function()
			k:disc(rgb(255, 150, 50), 5, 0.9, at(0, 0, 0), NEON)
			k:disc(GOLD, 3.6, 1.2, at(0, 0, 0), METAL)
			for _, side in { -1, 1 } do
				k:box(blue, 6.6, 1.5, 0.6, at(side * 5.4, 0.7, 0, 0, 0, side * 8), SOFT)
				k:box(GOLD, 4.8, 1.1, 0.7, at(side * 4.6, -0.6, 0, 0, 0, side * 8), METAL)
			end
		end)
	end
	return 26.9
end

-- Canyon : un pont de roche naturel, en couches, avec deux cactus.
function styles.canyon(k)
	local reds = { rgb(198, 96, 62), rgb(224, 128, 82), rgb(170, 76, 54), rgb(236, 160, 108) }
	both(function(side, x)
		local shape = {
			{ 7.4, 3.4, 0.6 },
			{ 6, 3.2, 0.9 },
			{ 5, 4, 0.4 },
			{ 6.2, 2.8, 0.8 },
			{ 7.2, 3.6, 0 },
		}
		local y = 0
		for i, s in shape do
			k:box(
				reds[(i + (if side > 0 then 1 else 0)) % 4 + 1],
				s[1],
				s[2],
				s[1] - 0.6,
				at(x + side * s[3], y + s[2] / 2, 0, 0, side * (i * 5 - 14), 0),
				STONE
			)
			y += s[2] - 0.05
		end
		-- Le cactus, avec sa fleur.
		local green = rgb(92, 164, 84)
		k:cyl(green, 1.7, 6, at(x + side * 6, 3, -2), HARD)
		k:ball(green, 1.7, at(x + side * 6, 6, -2))
		k:cyl(green, 1.1, 2, at(x + side * 7.4, 3.4, -2, 0, 0, 90))
		k:cyl(light(green, 0.1), 1.2, 2.6, at(x + side * 8.2, 4.5, -2))
		k:oval(rgb(255, 130, 170), 1.8, 1, 1.8, at(x + side * 6, 7, -2), SOFT)
	end)
	k:box(reds[4], 31, 3, 5.8, at(0.6, 18.3, 0, 0, 2, 0), STONE)
	k:box(reds[1], 36, 2.8, 6.8, at(-0.6, 21, 0, 0, -1.5, 0), STONE)
	k:box(reds[3], 27, 1.8, 5.4, at(0.8, 23.2, 0, 0, 2.5, 0), STONE)
	k:box(reds[2], 9, 2.6, 4.6, at(-8.4, 16, 0, 0, 0, 14), STONE)
	k:box(reds[2], 8, 2.4, 4.4, at(8.8, 16.1, 0, 0, 0, -16), STONE)
	return 27.2
end

-- Neige : deux bonshommes de neige portent une guirlande de sapin.
function styles.neige(k)
	local snow, pine = rgb(246, 250, 255), rgb(46, 118, 82)
	local bulbs = { rgb(255, 84, 84), rgb(255, 210, 80), rgb(96, 200, 255), rgb(130, 232, 120) }
	both(function(side, x)
		k:cyl(rgb(196, 214, 236), 6.6, 1.6, at(x, 0.8, 0), HARD)
		k:ball(snow, 7.4, at(x, 4.4, 0), HARD)
		k:ball(snow, 5.8, at(x, 9.6, 0), HARD)
		k:ball(snow, 4.8, at(x, 14, 0), HARD)
		for i = 0, 1 do
			k:ball(INK, 0.8, at(x, 8.8 + i * 1.7, -2.8), SOFT)
		end
		for _, e in { -1, 1 } do
			k:oval(INK, 0.6, 0.9, 0.5, at(x + e * 0.95, 14.7, -2.15), SOFT)
		end
		k:tube({ rgb(255, 140, 50) }, { 0.45, 0.28 }, 1.8, 0, at(x, 13.8, -2.2, -90, 0, 0), SOFT)
		local scarf = if side < 0 then rgb(226, 62, 72) else rgb(60, 130, 226)
		k:cyl(scarf, 5, 1.1, at(x, 11.9, 0))
		k:box(scarf, 1.4, 3.2, 0.7, at(x + 1.5, 10.5, -2.7, -8, 0, 8))
		k:cyl(INK, 5.2, 0.6, at(x, 16, 0, 0, 0, side * -6))
		k:cyl(INK, 3.6, 3.4, at(x, 17.8, 0, 0, 0, side * -6))
		k:cyl(scarf, 3.75, 0.8, at(x, 16.8, 0, 0, 0, side * -6))
	end)
	arc(9, 11.8, 12.2, function(cf, i, t)
		if t < 0.1 or t > 0.9 then
			return
		end
		k:oval(if i % 2 == 0 then pine else light(pine, 0.1), 3.6, 5.6, 3.4, cf, LEAF)
		k:oval(snow, 1.6, 4, 2.4, cf * at(1.3, 0, 0))
		k:ball(bulbs[i % 4 + 1], 1.5, cf * at(-1.3, 1.6, -1.2), NEON)
	end)
	return 27
end

-- Glacier : de grands cristaux de glace penchés l'un vers l'autre.
function styles.glacier(k)
	local ice, deep = rgb(170, 226, 255), rgb(104, 184, 236)
	local clear: Look = { glass = true, alpha = 0.12, solid = true, shine = 0.1 }
	local glow: Look = { neon = true, alpha = 0.2 }
	both(function(side, x)
		k:oval(rgb(240, 248, 255), 12, 3, 9, at(x + side * 1.4, 0.4, 0), { mat = M.Snow })
		k:crystal(deep, 5, 27, at(x + side * 1.6, -0.6, 0.5, 0, side * 14, side * 21), clear)
		k:crystal(ice, 4, 18, at(x + side * 0.6, 0, -1.8, 4, side * 40, side * 8), clear)
		k:crystal(light(ice, 0.3), 3.2, 13, at(x + side * 4.4, 0, 0.8, 0, 20, side * -14), clear)
		k:crystal(deep, 2.4, 8, at(x + side * 6.6, 0, -1.6, -8, 50, side * -30), glow)
		k:crystal(ice, 2, 5.6, at(x - side * 0.4, 0, -4, -24, 10, side * -6), glow)
	end)
	-- La poutre de glace et ses stalactites.
	k:box(ice, 20, 3, 4, at(0, 21.6, 0), { glass = true, alpha = 0.1, shine = 0.1 })
	k:box(WHITE, 21.4, 1.1, 4.8, at(0, 23.4, 0), { mat = M.Snow })
	for i, x in { -8, -4.8, 4.4, 7.6 } do
		k:tri(light(ice, 0.35), 1.5, 2.6 + i % 2, 1.3, at(x, 20.4, 0, 0, 0, 180), SOFT)
	end
	return 26.6
end

-- Marais : deux racines tordues qui se rejoignent, des lianes et une grenouille.
function styles.marais(k)
	local bark, moss = rgb(92, 78, 58), rgb(112, 150, 66)
	both(function(side, x)
		k:cyl(bark, 4, 10, at(x, 5, 0), WOOD)
		for i = 0, 2 do
			k:oval(
				dark(bark, 0.1),
				2,
				6.4,
				2,
				at(x, 1, 0, 0, i * 120 + 30, 0) * at(0, 0.6, -2.6, 52, 0, 0),
				WOOD
			)
		end
		k:tube(
			{ bark, light(bark, 0.08) },
			{ 2, 1.9, 1.7, 1.6, 1.4, 1.2 },
			22,
			84,
			at(x, 9.4, side * 0.5, 0, side * -90, 0),
			WOOD
		)
		k:oval(moss, 5, 2, 4, at(x, 10, -0.6), LEAF)
		k:oval(light(moss, 0.1), 6, 1.8, 3.4, at(side * 11, 19.4, 0, 0, 0, side * -38), LEAF)
		for i, v in { { 12.4, 5 }, { 9.6, 3.4 }, { 6.4, 4 } } do
			k:cyl(
				dark(moss, 0.08 * i),
				0.7,
				v[2] :: number,
				at(side * (v[1] :: number), 18.6 - i * 0.2, 1.4),
				LEAF
			)
		end
		-- Lanterne aux lucioles.
		k:cyl(INK, 0.25, 2, at(side * 8, 18, -0.8))
		k:ball(rgb(190, 255, 110), 2, at(side * 8, 16.2, -0.8), NEON)
		k:cyl(rgb(74, 62, 50), 2, 0.6, at(side * 8, 17.2, -0.8))
		for i = 0, 1 do
			k:oval(rgb(222, 150, 80), 3.2 - i, 0.9, 2.6, at(x + side * 1.8, 4 + i * 2, -1.2))
		end
	end)
	-- La grenouille, assise sur le panneau.
	local green = rgb(120, 200, 90)
	k:group(at(4, 29.4, 0), function()
		k:oval(green, 3.6, 2.6, 3, at(0, 1.2, 0), SOFT)
		k:oval(light(green, 0.35), 2.6, 1.5, 1.6, at(0, 0.8, -0.95), SOFT)
		k:eyes(0.95, 1.2, at(0, 2.6, -0.7))
		k:smile(1.6, at(0, 1.5, -1.5))
	end)
	return 26.2
end

-- Champignons : un champignon géant à deux pieds.
function styles.champignons(k, accent)
	local cream = rgb(250, 232, 206)
	both(function(side, x)
		k:oval(rgb(126, 190, 92), 8.4, 2.4, 7.6, at(x, 0.3, 0), LEAF)
		k:cyl(cream, 4.4, 9, at(x, 4.6, 0), HARD)
		k:cyl(dark(cream, 0.05), 4, 9.6, at(x - side * 0.6, 13, 0, 0, 0, side * 8), HARD)
		k:cyl(light(accent, 0.45), 6.2, 0.9, at(x, 9.2, 0, 0, 0, side * 5))
		-- Un petit champignon au pied, avec un sourire.
		k:cyl(cream, 2, 3, at(x + side * 5.6, 1.5, -1.4), HARD)
		k:oval(rgb(255, 170, 60), 5, 3, 5, at(x + side * 5.6, 3.6, -1.4))
		k:oval(INK, 0.3, 0.6, 0.3, at(x + side * 5.6 - 0.45, 1.7, -2.4), SOFT)
		k:oval(INK, 0.3, 0.6, 0.3, at(x + side * 5.6 + 0.45, 1.7, -2.4), SOFT)
	end)
	-- Le chapeau : lamelles dessous, dôme en deux étages dessus, gros pois.
	k:box(dark(cream, 0.12), 30, 0.6, 7.4, at(0, 16.1, 0), SOFT)
	k:oval(light(cream, 0.2), 36, 5, 11, at(0, 17.6, 0), SOFT)
	k:oval(accent, 42, 9, 14, at(0, 20, 0), SOFT)
	k:oval(light(accent, 0.08), 31, 13, 11.4, at(0, 21.6, 0), SOFT)
	for _, z in { -1, 1 } do
		for _, p in
			{
				{ -14, 20.6, 4.4, 4.7 },
				{ 14.2, 20.4, 3.8, 4.7 },
				{ -6.6, 20, 3, 6.4 },
				{ 5.6, 20.6, 4, 6.4 },
			}
		do
			k:oval(WHITE, p[3], p[3] * 0.9, 1.6, at(p[1], p[2], z * p[4], z * 10, 0, 0), SOFT)
		end
	end
	return 30
end

-- Cristaux : une couronne de cristaux sur un arc de roche sombre.
function styles.cristaux(k)
	local rock = rgb(84, 66, 118)
	local tones = { rgb(196, 120, 255), rgb(255, 128, 214), rgb(126, 214, 255) }
	both(function(side, x)
		k:box(dark(rock, 0.2), 6.6, 2, 6.6, at(x, 1, 0, 0, 8, 0), STONE)
		k:box(rock, 4.8, 9.6, 4.8, at(x, 6, 0, 0, side * 6, 0), STONE)
		k:crystal(tones[1], 2, 6, at(x + side * 3, 1, -1.6, -8, 30, side * -26))
		k:crystal(tones[2], 1.5, 4.4, at(x + side * 1, 1.4, -3, -28, 10, 0))
		k:crystal(tones[3], 1.4, 3.6, at(x + side * 2.2, 8.6, -1.4, -14, 30, side * -44))
	end)
	arc(9, X, 10.4, function(cf, i)
		local w = 4 + (i % 2) * 0.5
		k:box(if i % 2 == 0 then rock else light(rock, 0.08), w, step(9, X + 2.2), w, cf, STONE)
		if i ~= 5 then
			local long = if i % 2 == 0 then 6.4 else 4.6
			k:crystal(
				tones[i % 3 + 1],
				if i % 2 == 0 then 2.1 else 1.6,
				long,
				cf * at(1, 0, 0, 0, 0, -90) * at(0, 0, 0, 0, i * 25, 0)
			)
		end
		if i % 2 == 0 then
			k:gem(tones[(i + 1) % 3 + 1], 1.8, cf * at(-0.4, 0, -2.4))
		end
	end)
	return 29.4
end

-- Bonbons : sucre d'orge, sucettes tournantes et une cerise.
function styles.bonbons(k)
	local red, pink = rgb(238, 62, 84), rgb(255, 170, 206)
	both(function(side, x)
		k:oval(pink, 8, 3.4, 8, at(x, 0.6, 0), SOFT)
		k:oval(WHITE, 5.4, 2, 5.4, at(x, 2.2, 0), SOFT)
		k:cyl(WHITE, 3.8, 11, at(x, 5.8, 0), HARD)
		for i = 0, 2 do
			k:cyl(red, 4.1, 1.5, at(x, 4 + i * 3, 0, 0, 0, side * 18))
		end
		-- La sucette.
		k:cyl(WHITE, 0.9, 9, at(x + side * 5.6, 4.5, -0.6), HARD)
		for i, d in { 6.4, 4.4, 2.2 } do
			k:disc(
				({ rgb(96, 210, 230), WHITE, rgb(255, 210, 80) })[i],
				d,
				1.1 + i * 0.25,
				at(x + side * 5.6, 11, -0.6),
				SOFT
			)
		end
		k:oval(rgb(120, 220, 140), 3, 2.8, 3, at(x - side * 0.4, 1.4, -4.6), SOFT)
	end)
	arc(13, X, 11, function(cf, i)
		local w = 3.8 + (i % 2) * 0.12
		k:box(if i % 2 == 0 then red else WHITE, w, step(13, X + 1.9), w, cf, SOFT)
	end)
	-- Le glaçage qui coule, et la cerise.
	for i, x in { -5.4, -1.9, 1.8, 5.2 } do
		k:oval(WHITE, 4.2, 2.6 + i % 2 * 0.8, 4.6, at(x, 26.4 - math.abs(x) * 0.16, 0), SOFT)
	end
	k:ball(red, 3.2, at(0, 33.6, 0), { smooth = true, shine = 0.12 })
	k:cyl(rgb(104, 160, 70), 0.4, 2.6, at(0.5, 36, 0, 0, 0, -16))
	return 29.4
end

-- Ruines : des colonnes antiques, une cassée, et une poutre fendue.
function styles.ruines(k)
	local stone, ivy = rgb(206, 200, 180), rgb(104, 152, 80)
	both(function(side, x)
		k:box(dark(stone, 0.16), 7, 1.4, 7, at(x, 0.7, 0), STONE)
		k:box(dark(stone, 0.06), 5.8, 1.4, 5.8, at(x, 2.1, 0), STONE)
		local tilt = if side > 0 then 4 else 0
		k:cyl(stone, 4.2, 6.6, at(x, 6, 0), STONE)
		k:cyl(
			light(stone, 0.12),
			4.1,
			6.4,
			at(x + (if side > 0 then 0.4 else 0), 12.4, 0, 0, 0, tilt),
			STONE
		)
		k:cyl(dark(stone, 0.12), 4.7, 0.6, at(x, 9.3, 0))
		k:cyl(dark(stone, 0.06), 5.4, 1, at(x, 16, 0), STONE)
		k:box(stone, 6.2, 1.4, 6.2, at(x, 17.1, 0), STONE)
		-- Du lierre.
		for i = 0, 3 do
			k:oval(
				if i % 2 == 0 then ivy else light(ivy, 0.12),
				2.8,
				2.4,
				1.4,
				at(x - side * (1 - i * 0.6), 15.4 - i * 2.4, -2 - (i % 2) * 0.2),
				LEAF
			)
		end
	end)
	k:box(light(stone, 0.08), 21, 3.6, 5, at(-7.4, 19.5, 0), STONE)
	k:box(stone, 14.4, 3.5, 4.8, at(10.9, 19.4, 0, 0, 0, -3), STONE)
	k:box(dark(stone, 0.05), 24, 1.3, 6, at(-6.6, 21.9, 0), STONE)
	k:box(dark(stone, 0.05), 9.4, 1.3, 5.9, at(13.4, 21.7, 0, 0, 0, -3), STONE)
	-- Des carrés gravés dans la poutre, et le morceau tombé.
	for _, x in { -14, -9.4, 9.4, 14 } do
		k:box(dark(stone, 0.2), 2.2, 2.2, 5.3, at(x, 19.5, 0), STONE)
	end
	k:cyl(light(stone, 0.05), 4.1, 5, at(X + 7, 2, -1, 0, 24, 90), STONE)
	k:box(stone, 3.4, 2, 3, at(-X - 5.6, 0.8, -1, 8, 30, 6), STONE)
	return 25.8
end

-- Cendres : des colonnes de basalte et un arc de roches fendues par la braise.
function styles.cendres(k)
	local ash, ember = rgb(92, 86, 92), rgb(255, 112, 40)
	both(function(side, x)
		for i, c in
			{
				{ 0, 0, 14, 3.4 },
				{ 2.7, 0.6, 10, 2.8 },
				{ 1.2, -2.5, 7, 2.6 },
				{ 4.4, -1.6, 4.6, 2.4 },
			}
		do
			k:cyl(
				if i % 2 == 0 then light(ash, 0.08) else dark(ash, 0.1),
				c[4] + 0.6,
				c[3],
				at(x + side * c[1], c[3] / 2, c[2]),
				STONE
			)
			if i > 1 then
				k:cyl(light(ash, 0.2), c[4] - 0.3, 0.4, at(x + side * c[1], c[3], c[2]), STONE)
			end
		end
		k:box(ember, 0.7, 5, 0.6, at(x - side * 0.4, 5, -1.9, 0, 0, side * 16), NEON)
		k:box(ember, 0.6, 3.4, 0.6, at(x + side * 0.4, 8.8, -1.9, 0, 0, side * -24), NEON)
		k:flame(3.6, at(x + side * 2.7, 10.2, 0.6))
	end)
	arc(9, X, 12.4, function(cf, i)
		local w = ({ 4.6, 3.8, 5 })[i % 3 + 1]
		k:box(
			if i % 2 == 0 then ash else dark(ash, 0.14),
			w,
			step(9, X + 2) - 0.7,
			w - 0.3,
			cf * at(0, 0, 0, 0, (i % 3 - 1) * 9, 0),
			STONE
		)
		if i < 9 then
			k:box(ember, 3, 1.2, 3, at(0, 12.4, 0, 0, 0, i / 9 * 180) * at(X, 0, 0), NEON)
		end
	end)
	return 30.4
end

-- Volcan : la gueule d'un monstre de lave. On passe entre ses dents.
function styles.volcan(k)
	local rock, lava, tooth = rgb(70, 52, 58), rgb(255, 106, 30), rgb(255, 240, 214)
	both(function(side, x)
		k:box(dark(rock, 0.2), 7.6, 3, 7, at(x + side * 0.8, 1.5, 0, 0, side * 8, 0), STONE)
		k:box(rock, 5.4, 9.4, 5.4, at(x + side * 0.2, 7, 0), STONE)
		k:box(lava, 0.9, 7, 0.6, at(x + side * 1, 6.4, -2.8, 0, 0, side * 10), NEON)
		k:box(lava, 0.7, 3, 0.6, at(x - side * 0.4, 5, -2.8, 0, 0, side * -34), NEON)
		-- Les dents du bas, de chaque côté du chemin.
		k:tri(tooth, 2, 3.6, 1.8, at(x - side * 1.6, 3, -2.4), SOFT)
		-- Les cornes.
		k:tube(
			{ rgb(244, 214, 170), rgb(226, 180, 130) },
			{ 1.7, 1.4, 1, 0.6 },
			10,
			70,
			at(side * 11.6, 22, 0, 0, side * -90, side * -46),
			SOFT
		)
	end)
	arc(11, X, 11.2, function(cf, i)
		local w = 5 + (i % 2) * 0.6
		k:box(if i % 2 == 0 then rock else light(rock, 0.07), w, step(11, X + 2.6), w, cf, STONE)
		if i > 1 and i < 11 and i ~= 6 then
			local big = if i % 2 == 0 then 3.4 else 2.4
			k:tri(tooth, 2, big, 1.6, cf * at(-2.2, 0, -1.4, 0, 0, 90), SOFT)
		end
	end)
	-- Les yeux, en colère, de chaque côté du panneau.
	for _, side in { -1, 1 } do
		k:group(at(side * 8.2, 21.6, -2.9, 0, 0, side * -12), function()
			k:oval(rgb(255, 214, 70), 4.4, 3.2, 1.2, at(0, 0, 0), NEON)
			k:oval(INK, 1.1, 2.7, 0.8, at(-side * 0.5, -0.1, -0.5), SOFT)
			k:box(dark(rock, 0.25), 5.6, 1.6, 1.6, at(0, 1.5, -0.3, 0, 0, side * 24), STONE)
		end)
	end
	return 30.4
end

-- Étoiles : un ruban de nuit, cinq grandes étoiles et la lune.
function styles.etoiles(k)
	local night, gold = rgb(66, 62, 142), rgb(255, 222, 96)
	both(function(side, x)
		k:cyl(dark(night, 0.25), 6.6, 1.4, at(x, 0.7, 0), HARD)
		k:cyl(gold, 5.4, 0.8, at(x, 1.8, 0), SHINY)
		k:cyl(night, 3.8, 9, at(x, 6.4, 0), HARD)
		k:cyl(gold, 4.6, 0.9, at(x, 10.8, 0), SHINY)
		for i = 0, 2 do
			k:ball(BULB, 0.9, at(x + ({ -0.8, 0.7, -0.2 })[i + 1], 4 + i * 2.2, -1.75), NEON)
		end
		k:star(gold, 4.6, 1.3, at(x + side * 5, 3.6, -1, 0, 0, side * 12), METAL)
		k:cyl(gold, 0.5, 2.4, at(x + side * 5, 1.2, -1), METAL)
	end)
	arc(11, X, 11, function(cf, i)
		local w = 3 + (i % 2) * 0.12
		k:box(if i % 2 == 0 then night else light(night, 0.1), w, step(11, X + 1.6), w, cf)
	end)
	for i, turn in { 22, 52, 128, 158 } do
		local d = if i == 2 or i == 3 then 6 else 5
		k:star(
			gold,
			d,
			4.2,
			at(0, 11, 0, 0, 0, turn) * at(X + 0.6, 0, 0, 0, 0, -90),
			{ neon = true }
		)
	end
	-- La lune couchée sur le panneau.
	k:disc(rgb(255, 244, 196), 6.4, 1.6, at(0, 34.2, 0), NEON)
	k:disc(rgb(228, 210, 150), 1.5, 1.9, at(-1.4, 34.8, 0), SOFT)
	k:disc(rgb(228, 210, 150), 1, 1.9, at(1, 33.2, 0), SOFT)
	k:disc(rgb(228, 210, 150), 0.8, 1.9, at(1.2, 35.6, 0), SOFT)
	return 29
end

-- Jungle : deux totems à trois têtes, des bambous et des lianes.
function styles.jungle(k)
	local woods = { rgb(178, 112, 64), rgb(92, 160, 92), rgb(214, 90, 68) }
	local bamboo, leaf = rgb(196, 202, 104), rgb(70, 164, 84)
	both(function(side, x)
		k:box(rgb(134, 138, 122), 7, 1.4, 7, at(x, 0.7, 0), STONE)
		for i = 0, 2 do
			local color = woods[(i + (if side > 0 then 1 else 0)) % 3 + 1]
			local y = 3.9 + i * 5.3
			local w = 5 - i * 0.3
			k:box(color, w, 5, w, at(x, y, 0), WOOD)
			k:box(dark(color, 0.3), w + 0.5, 0.6, w + 0.5, at(x, y + 2.6, 0), WOOD)
			for _, e in { -1, 1 } do
				k:box(WHITE, 1.4, 1.2, 0.5, at(x + e * 1.15, y + 0.9, -w / 2, 0, 0, e * 10), SOFT)
				k:box(INK, 0.6, 0.7, 0.4, at(x + e * 1, y + 0.8, -w / 2 - 0.2), SOFT)
			end
			k:box(light(color, 0.25), 0.9, 1.5, 1, at(x, y - 0.1, -w / 2 - 0.2), SOFT)
			k:box(INK, 3, 0.9, 0.4, at(x, y - 1.5, -w / 2 - 0.02), SOFT)
			k:box(WHITE, 2.4, 0.4, 0.4, at(x, y - 1.3, -w / 2 - 0.12), SOFT)
		end
		-- Les ailes du totem.
		k:box(rgb(255, 196, 72), 5, 2.2, 0.8, at(x + side * 4.6, 15.6, 0, 0, 0, side * 24), WOOD)
		k:box(rgb(240, 120, 70), 3.6, 1.4, 0.9, at(x + side * 4.2, 13.9, 0, 0, 0, side * 16), WOOD)
		k:oval(leaf, 6, 1.4, 3, at(side * 9, 22, -1.6, 20, 0, side * -14), LEAF)
		k:oval(light(leaf, 0.1), 3, 1.2, 6, at(side * 16.4, 22, -1, 18, side * 40, 0), LEAF)
		for i = 0, 1 do
			k:cyl(
				dark(leaf, 0.1),
				0.6,
				4 + i * 1.6,
				at(side * (10.2 - i * 3), 17.4 - i * 0.6, 0.6),
				LEAF
			)
		end
	end)
	k:cyl(bamboo, 1.9, 38, at(0, 19.8, 0.4, 0, 0, 90), WOOD)
	k:cyl(light(bamboo, 0.12), 1.7, 35, at(0, 21.5, -0.4, 0, 0, 90.6), WOOD)
	for _, x in { -7, 0, 7 } do
		k:cyl(dark(bamboo, 0.2), 2.2, 0.5, at(x, 19.8, 0.4, 0, 0, 90))
	end
	k:bloom(rgb(255, 110, 150), 4.4, at(-9.6, 21.6, -2, -80, 0, 0))
	return 25.6
end

-- Récif : un arc de corail, des bulles et un grand coquillage.
function styles.recif(k)
	local pink, orange, teal = rgb(255, 116, 150), rgb(255, 168, 84), rgb(94, 214, 206)
	both(function(side, x)
		k:oval(rgb(236, 208, 160), 9.6, 3, 8.6, at(x, 0.4, 0), { mat = M.Sand })
		k:cyl(pink, 4, 10, at(x, 5.4, 0), HARD)
		-- Des branches de corail et un corail tube.
		for i, b in { { 34, 7 }, { 58, 5 } } do
			local place = at(x + side * 1, 3 + i * 2.6, -0.4, 0, 0, side * -b[1])
			k:cyl(orange, 1.4, b[2], place * at(0, b[2] / 2, 0))
			k:ball(light(orange, 0.25), 2, place * at(0, b[2], 0))
		end
		for i = 0, 2 do
			k:cyl(teal, 1.7, 5 - i * 1.3, at(x + side * (i * 1.7 - 1.6), 2.6 - i * 0.6, -3.2), HARD)
			k:cyl(
				dark(teal, 0.45),
				1,
				0.3,
				at(x + side * (i * 1.7 - 1.6), 5.1 - i * 1.25, -3.2),
				SOFT
			)
		end
		k:ball(
			rgb(190, 240, 255),
			2.2,
			at(x + side * 5, 14, -1),
			{ glass = true, alpha = 0.55, smooth = true }
		)
		k:ball(
			rgb(190, 240, 255),
			1.4,
			at(x + side * 4, 17.4, -1.4),
			{ glass = true, alpha = 0.55, smooth = true }
		)
	end)
	arc(9, X, 10.6, function(cf, i)
		k:oval(if i % 2 == 0 then light(pink, 0.12) else pink, 4.4 - (i % 2) * 0.5, 6.8, 4.2, cf)
		if i % 2 == 0 then
			k:cyl(orange, 1.4, 3.4, cf * at(3, 0, 0, 0, 0, 74))
			k:ball(light(orange, 0.25), 2.1, cf * at(4.7, 0.4, 0))
		else
			k:oval(WHITE, 1, 1.4, 5, cf * at(0.4, 0.6, 0))
		end
	end)
	-- Le coquillage, avec sa perle.
	for i = -2, 2 do
		k:oval(
			if i % 2 == 0 then rgb(255, 224, 206) else rgb(255, 176, 168),
			2.4,
			7,
			2 + (i % 2) * 0.3,
			at(0, 31, 0, 0, 0, i * -26) * at(0, 3, 0),
			SOFT
		)
	end
	k:ball(rgb(255, 250, 240), 2, at(0, 32, -1.6), { smooth = true, shine = 0.2 })
	return 28.8
end

-- Arc-en-ciel : cinq bandes de couleur posées sur des nuages.
function styles.arcenciel(k)
	local bands = {
		rgb(178, 112, 240),
		rgb(84, 158, 255),
		rgb(96, 214, 110),
		rgb(255, 214, 72),
		rgb(255, 92, 96),
	}
	for b, color in bands do
		local r = 11.4 + b * 1.25
		arc(11, r, 8.6, function(cf)
			k:box(color, 1.25, step(11, r + 0.625), 2.2 + b * 0.3, cf, SOFT)
		end)
	end
	both(function(side, x)
		k:box(rgb(178, 112, 240), 1.4, 6, 2.4, at(side * 12.7, 6, 0), SOFT)
		for i, c in
			{
				{ 0, 2.6, 0, 9 },
				{ 4, 1.8, -1, 6.4 },
				{ -3, 1.6, -1.4, 5 },
				{ 1, 5.4, 0.4, 7 },
				{ 1.4, 1.6, 2, 6 },
			}
		do
			k:oval(
				if i % 2 == 0 then WHITE else rgb(238, 244, 255),
				c[4],
				c[4] * 0.72,
				c[4] * 0.8,
				at(x + side * c[1], c[2], c[3]),
				if i <= 2 then { solid = true, smooth = true } else SOFT
			)
		end
		-- Un visage de nuage content.
		for _, e in { -1, 1 } do
			k:oval(INK, 0.6, 1, 0.4, at(x + e * 1.2, 3.4, -3.62), SOFT)
			k:oval(rgb(255, 170, 190), 1, 0.6, 0.4, at(x + e * 2.2, 2.6, -3.45), SOFT)
		end
		k:smile(1.4, at(x, 2.6, -3.7))
	end)
	k:star(rgb(255, 226, 100), 4.6, 1.5, at(0, 33.6, 0), NEON)
	return 28.6
end

-- Ville néon : un portique noir plein de tubes lumineux.
function styles.neon(k)
	local steel = rgb(44, 42, 66)
	local cyan, pink, lime = rgb(60, 236, 255), rgb(255, 74, 198), rgb(190, 255, 80)
	both(function(side, x)
		k:box(dark(steel, 0.25), 6.4, 1.6, 6, at(x, 0.8, 0), HARD)
		k:box(steel, 3.8, 19, 3.8, at(x, 10.4, 0), HARD)
		for _, z in { -1, 1 } do
			k:box(cyan, 0.5, 17, 0.4, at(x - side * 1.2, 10.4, z * 1.95), NEON)
			k:box(pink, 0.5, 14, 0.4, at(x - side * 0.2, 9.2, z * 1.95), NEON)
			k:box(lime, 0.5, 9, 0.4, at(x + side * 0.8, 7, z * 1.95), NEON)
		end
		-- Un égaliseur sur le côté.
		for i, h in { 7, 4.4, 9.6 } do
			k:box(
				({ pink, cyan, lime })[i],
				1.2,
				h,
				1.2,
				at(x + side * (2.6 + i * 1.6), h / 2 + 0.2, 0),
				{ neon = true, solid = true }
			)
		end
		k:cyl(steel, 0.5, 6, at(x, 24, 0))
		k:ball(if side < 0 then pink else cyan, 1.4, at(x, 27.2, 0), NEON)
	end)
	k:box(steel, 33, 3.4, 4.2, at(0, 20.4, 0), HARD)
	for _, z in { -1, 1 } do
		k:box(cyan, 31, 0.5, 0.4, at(0, 21.4, z * 2.15), NEON)
		k:box(pink, 27, 0.5, 0.4, at(0, 19.4, z * 2.15), NEON)
	end
	-- Des flèches qui montrent le passage.
	for _, side in { -1, 1 } do
		for i = 0, 1 do
			k:tri(lime, 2, 1.4, 0.6, at(side * (4 + i * 3), 18.4 - 0.2, 0, 0, 0, 180), NEON)
		end
	end
	return 25.2
end

-- Galaxie : un portail en anneau et deux planètes.
function styles.galaxie(k)
	local metal, violet = rgb(58, 50, 92), rgb(186, 110, 255)
	local planets = { rgb(255, 156, 90), rgb(96, 196, 255) }
	both(function(side, x)
		k:box(dark(metal, 0.2), 6.6, 1.6, 6, at(x, 0.8, 0), HARD)
		k:box(metal, 4.2, 9.6, 4.2, at(x, 6.2, 0), HARD)
		k:box(violet, 4.4, 0.6, 4.4, at(x, 4, 0), NEON)
		k:box(violet, 4.4, 0.6, 4.4, at(x, 8.6, 0), NEON)
		-- La planète sur son support, avec son anneau.
		local color = if side < 0 then planets[1] else planets[2]
		local home = at(x + side * 6.4, 8, 0)
		k:cyl(metal, 1.4, 5, at(x + side * 6.4, 2.5, 0), HARD)
		k:ball(color, 5, home, { smooth = true, solid = true })
		k:oval(light(color, 0.25), 4.6, 1.2, 5.12, home * at(0, 0.9, 0, 0, 0, 8), SOFT)
		k:cyl(
			rgb(255, 232, 180),
			8.4,
			0.35,
			home * at(0, 0, 0, 12, 0, side * 16),
			{ alpha = 0.15, smooth = true }
		)
	end)
	arc(11, X, 11, function(cf, i)
		local w = 3.8 + (i % 2) * 0.5
		k:box(if i % 2 == 0 then metal else light(metal, 0.12), w, step(11, X + 2.1) - 0.4, w, cf)
		if i % 2 == 0 then
			k:ball(BULB, 1.1, cf * at(0, 0, -2), NEON)
		end
	end)
	-- Le tube lumineux au cœur de l'anneau, visible entre les morceaux.
	arc(11, X, 11, function(cf)
		k:box(violet, 1.4, step(11, X + 0.7), 1.4, cf * at(-1.6, 0, 0), NEON)
	end)
	-- Une petite fusée qui part au-dessus du panneau.
	k:group(at(0, 35, 0, 0, 0, -38), function()
		k:oval(WHITE, 2.4, 6, 2.4, at(0, 0, 0), SOFT)
		k:ball(rgb(110, 214, 255), 1.1, at(0, 0.6, -0.85), NEON)
		k:tri(rgb(240, 72, 92), 4.6, 2, 0.6, at(0, -2.6, 0), SOFT)
		k:oval(rgb(255, 170, 60), 1.4, 2.8, 1.4, at(0, -3.6, 0), NEON)
	end)
	return 29.4
end

-- Jardin VIP : colonnes de marbre, arc doré et couronne.
function styles.vip(k)
	local marble, purple = rgb(252, 248, 240), rgb(150, 84, 220)
	both(function(side, x)
		k:box(GOLD, 6.8, 1.2, 6.8, at(x, 0.6, 0), SHINY)
		k:box(marble, 5.8, 1.4, 5.8, at(x, 1.8, 0), HARD)
		k:cyl(marble, 4, 9, at(x, 6.8, 0), HARD)
		k:cyl(GOLD, 4.6, 0.8, at(x, 3, 0), SHINY)
		k:cyl(GOLD, 4.3, 0.5, at(x, 7, 0, 0, 0, side * 12), SHINY)
		k:box(GOLD, 5.6, 1.3, 5.6, at(x, 11.2, 0), SHINY)
		k:gem(purple, 2.2, at(x, 7.2, -2.3))
		-- Un drapeau violet et or.
		k:box(purple, 3, 7, 0.4, at(x + side * 4.4, 7.6, 0), SOFT)
		k:tri(purple, 3, 2, 0.4, at(x + side * 4.4, 4.1, 0, 0, 0, 180), SOFT)
		k:star(GOLD, 2, 0.8, at(x + side * 4.4, 8.4, 0), METAL)
		k:cyl(GOLD, 0.6, 4.6, at(x + side * 4, 11.3, 0, 0, 0, 90), METAL)
	end)
	arc(13, X, 11.6, function(cf, i)
		local w = 3.4 + (i % 2) * 0.4
		k:box(
			if i % 2 == 0 then GOLD else marble,
			w,
			step(13, X + 1.9),
			w,
			cf,
			if i % 2 == 0 then METAL else nil
		)
	end)
	-- La couronne.
	k:group(at(0, 33.3, 0), function()
		k:box(GOLD, 8, 1.8, 3, at(0, 0.6, 0), METAL)
		for i = -2, 2 do
			local h = if i == 0 then 4 elseif i % 2 == 0 then 3.4 else 2.6
			k:tri(GOLD, 1.9, h, 2.4 + (i % 2) * 0.2, at(i * 1.55, 1.4, 0, 0, 0, i * -5), METAL)
			k:ball(
				if i % 2 == 0 then rgb(255, 84, 120) else rgb(110, 220, 255),
				1,
				at(i * 1.75, 1.6 + h, 0),
				NEON
			)
		end
	end)
	return 29.8
end

-- base = milieu du sol, -Z vers les joueurs qui arrivent ; radius = demi-largeur du passage.
function ArchModels.build(
	worldId: string,
	base: CFrame,
	radius: number,
	accent: Color3,
	parent: Instance,
	title: string
)
	local draw = styles[worldId]
	if not draw then
		Build.arch(base, radius, accent, WHITE, parent, title)
		return
	end
	local model = Sculpt.model("Arche")
	local k = Sculpt.new(model, base, radius / X)
	local y = draw(k, accent)
	Build.archSign(k, y, X * 1.25, accent, WHITE, title)
	local lamp = k:ball(BULB, 1.2, at(0, y - 3.4, 0), NEON)
	topLight(lamp, accent)
	model.Parent = parent
end

return ArchModels
