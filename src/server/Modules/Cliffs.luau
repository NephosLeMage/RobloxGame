--!strict
-- Les falaises qui entourent chaque monde (redessinées le 23/12 : avant, c'était la même
-- forme recolorée dans les 20 mondes). Chaque monde a maintenant son propre bord : terrasses
-- d'herbe, montagnes enneigées, gâteau à étages, immeubles néon, colonnes de basalte...
--
-- WorldSystem décide où est chaque falaise, sa largeur, sa hauteur et ses couleurs (elles se
-- mélangent près d'un monde voisin). Ici, seulement le dessin.
--
-- Repère d'une falaise : (0, 0, 0) est au sol, au milieu de sa face avant ; -Z regarde vers le
-- monde, +Z s'enfonce dans la roche, X suit le bord. Rien ne dépasse de plus de 5,5 studs vers
-- le monde (les décors commencent plus loin). Une dizaine de pièces par falaise, pas plus : il
-- y en a presque 500.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local Cliffs = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark = Sculpt.at, Sculpt.light, Sculpt.dark
local rgb = Color3.fromRGB
local WHITE, GOLD, NEON = Sculpt.WHITE, Sculpt.GOLD, Sculpt.NEON
local M = Enum.Material

export type Colors = {
	rock: Color3,
	top: Color3,
	rockMaterial: Enum.Material,
	topMaterial: Enum.Material,
}

-- Tout ce qu'il faut pour dessiner une falaise.
type Cliff = {
	k: Kit,
	w: number, -- largeur (la profondeur de la roche est la même)
	h: number, -- hauteur
	c: Colors,
	rock: Look,
	soft: Look, -- la même roche, sans collision (détails)
	top: Look,
	side: number, -- 1 ou -1 : de quel côté est le gros détail
	pick: (a: number, b: number) -> number, -- nombre au hasard entre a et b
	chance: (part: number) -> boolean,
}

------------------------------------------------------------------------
-- Morceaux communs
------------------------------------------------------------------------

-- Le corps : un seul gros bloc qui bouche la vue, et son chapeau (herbe, neige...).
local function body(f: Cliff, h: number, cap: number?)
	f.k:box(f.c.rock, f.w, h, f.w, at(0, h / 2, f.w / 2), f.rock)
	if cap then
		f.k:box(f.c.top, f.w + 1.4, cap, f.w + 1.4, at(0, h + cap / 2, f.w / 2), f.top)
	end
end

-- Une marche devant la falaise : largeur, hauteur, avancée. z d'arrière enterré dans la roche.
local function step(f: Cliff, x: number, w: number, h: number, out: number, color: Color3)
	f.k:box(color, w, h, out + 1, at(x, h / 2, 0.5 - out / 2), f.rock)
end

-- Tapis d'herbe (ou de neige...) posé sur une marche, avec un bord rond qui retombe.
local function carpet(f: Cliff, x: number, w: number, h: number, out: number, color: Color3)
	f.k:box(color, w + 1.35, 1.6, out + 1.7, at(x, h + 0.5, 0.3 - out / 2), f.top)
	for i = -1, 1, 2 do
		local d = w * (0.36 + i * 0.07)
		f.k:disc(
			if i == 1 then dark(color, 0.08) else color,
			d,
			1.3 + i * 0.15,
			at(x + i * f.side * w * 0.24, h + 1.2 - d / 2, -out - 0.1),
			{ mat = f.c.topMaterial }
		)
	end
end

-- Bords ronds qui retombent du sommet (n ronds d'herbe). y = haut des ronds.
local function scallops(f: Cliff, y: number, n: number, color: Color3)
	for i = 1, n do
		local d = f.w / n * f.pick(0.72, 0.95)
		f.k:disc(
			if i % 2 == 0 then dark(color, 0.07) else light(color, 0.06),
			d,
			1.4 + (i % 2) * 0.25,
			at((i - 0.5) / n * f.w - f.w / 2, y - d / 2, -0.75),
			{ mat = f.c.topMaterial }
		)
	end
end

-- Arbre rond (deux boules) posé sur le sommet : il casse la ligne droite de l'horizon.
local function roundTree(f: Cliff, x: number, y: number, z: number, s: number, color: Color3)
	f.k:cyl(rgb(120, 82, 54), 1.6 * s, 5 * s, at(x, y + 2.4 * s, z), { mat = M.Wood })
	f.k:oval(color, 9 * s, 7.5 * s, 9 * s, at(x, y + 7 * s, z), { mat = M.LeafyGrass })
	f.k:oval(
		light(color, 0.14),
		5.6 * s,
		4.6 * s,
		5.6 * s,
		at(x + 1.4 * s, y + 10.4 * s, z - 0.6 * s),
		{ mat = M.LeafyGrass }
	)
end

-- Sapin pointu (deux étages en triangle).
local function pine(f: Cliff, x: number, y: number, z: number, s: number, color: Color3)
	f.k:tri(color, 8.5 * s, 10 * s, 3.4 * s, at(x, y, z))
	f.k:tri(light(color, 0.1), 6 * s, 8.5 * s, 2.8 * s, at(x, y + 6 * s, z))
end

-- Grand cristal lumineux planté de travers.
local function shard(
	f: Cliff,
	color: Color3,
	w: number,
	h: number,
	x: number,
	y: number,
	z: number,
	lean: number
)
	f.k:crystal(color, w, h, at(x, y, z, 0, f.pick(10, 60), lean))
end

------------------------------------------------------------------------
-- Un dessin par monde
------------------------------------------------------------------------

local styles: { [string]: (f: Cliff) -> () } = {}

-- Prairie et ville : trois terrasses d'herbe en escalier, un arbre rond au sommet.
function styles.terrasses(f: Cliff)
	local s = f.side
	body(f, f.h, 2.6)
	scallops(f, f.h + 2.3, 3, f.c.top)
	local h1, h2 = f.h * f.pick(0.48, 0.6), f.h * f.pick(0.2, 0.3)
	local x1, x2 = s * f.w * 0.16, -s * f.w * 0.2
	local w1, w2 = f.w * 0.56, f.w * 0.41
	step(f, x1, w1, h1, 2.4 + f.pick(0, 0.4), light(f.c.rock, 0.07))
	carpet(f, x1, w1, h1, 2.88, light(f.c.top, 0.05))
	step(f, x2, w2, h2, 4.35 + f.pick(0, 0.4), dark(f.c.rock, 0.08))
	carpet(f, x2, w2, h2, 4.75, f.c.top)
	if f.chance(0.55) then
		roundTree(f, -s * f.w * 0.2, f.h + 2, 6, f.pick(0.9, 1.3), dark(f.c.top, 0.05))
	end
end

-- Forêt : terrasses moussues, coiffées de sapins.
function styles.sapins(f: Cliff)
	local s = f.side
	body(f, f.h, 2.8)
	scallops(f, f.h + 2.5, 3, dark(f.c.top, 0.06))
	local h1, w1 = f.h * f.pick(0.3, 0.45), f.w * 0.5
	step(f, s * f.w * 0.2, w1, h1, 3.6 + f.pick(0, 0.6), dark(f.c.rock, 0.1))
	carpet(f, s * f.w * 0.2, w1, h1, 4, f.c.top)
	f.k:oval(rgb(110, 116, 112), 9, 6, 6, at(-s * f.w * 0.26, 1.8, -1.6), f.rock)
	pine(f, -s * f.w * 0.22, f.h + 2, 5, f.pick(1.1, 1.5), dark(f.c.top, 0.18))
	if f.chance(0.6) then
		pine(f, s * f.w * 0.2, f.h + 2, 8, f.pick(0.9, 1.2), dark(f.c.top, 0.08))
	end
end

-- Plage : roche en couches bien rondes, une grotte ou des rochers, un palmier penché.
function styles.plage(f: Cliff)
	local s = f.side
	body(f, f.h, 2.2)
	f.k:box(light(f.c.rock, 0.2), f.w - 1, f.h * 0.14, 2, at(0, f.h * 0.62, 0), f.soft)
	f.k:box(dark(f.c.rock, 0.1), f.w - 2, f.h * 0.1, 1.4, at(0, f.h * 0.4, 0), f.soft)
	f.k:oval(light(f.c.rock, 0.08), f.w * 0.5, 13, 9, at(s * f.w * 0.22, 3.4, -0.4), f.rock)
	if f.chance(0.4) then
		-- Une grotte.
		f.k:disc(dark(f.c.rock, 0.35), 12, 1.2, at(-s * f.w * 0.22, 3, -0.2), f.soft)
		f.k:disc(rgb(52, 40, 52), 9, 1.2, at(-s * f.w * 0.22, 2.6, -0.5), f.soft)
	else
		f.k:oval(dark(f.c.rock, 0.12), f.w * 0.3, 8, 7, at(-s * f.w * 0.26, 2, -1.2), f.rock)
	end
	if f.chance(0.6) then
		local lean = s * f.pick(8, 16)
		local x, y = -s * f.w * 0.15, f.h + 2
		f.k:cyl(rgb(168, 122, 78), 1.7, 13, at(x, y + 6, 5, 0, 0, lean), { mat = M.Wood })
		local crown = at(x - math.sin(math.rad(lean)) * 6.6, y + 12.3, 5)
		for i = 0, 4 do
			f.k:oval(
				rgb(70 + i * 10, 176, 88),
				4.4,
				1.8,
				11,
				crown * at(0, 0, 0, 0, i * 72 + 12, 0) * at(0, -1, -5, -24, 0, 0),
				{ mat = M.LeafyGrass }
			)
		end
	end
end

-- Désert : gradins de grès, et parfois l'entrée d'un tombeau avec ses colonnes et son linteau.
function styles.desert(f: Cliff)
	local s = f.side
	body(f, f.h * 0.7, nil)
	f.k:box(
		light(f.c.rock, 0.1),
		f.w * 0.8,
		f.h * 0.3,
		f.w - 4,
		at(s * f.w * 0.06, f.h * 0.85, f.w / 2 + 2),
		f.rock
	)
	f.k:box(f.c.top, f.w * 0.84, 1.8, f.w - 3, at(s * f.w * 0.06, f.h + 0.9, f.w / 2 + 2), f.top)
	f.k:box(f.c.top, f.w + 1.32, 1.7, f.w + 1.6, at(0, f.h * 0.7 + 0.4, f.w / 2), f.top)
	if f.chance(0.45) then
		f.k:box(rgb(64, 44, 40), 8, 13, 1.6, at(0, 6.5, -0.2), f.soft)
		for _, side in { -1, 1 } do
			f.k:cyl(light(f.c.rock, 0.25), 3.4, 14, at(side * 6.4, 7, -1.4), f.rock)
			f.k:box(rgb(64, 190, 190), 4.4, 1.5, 4.4, at(side * 6.4, 14.4, -1.4), f.soft)
		end
		f.k:box(light(f.c.rock, 0.16), 20, 3.4, 5, at(0, 16.7, -0.8), f.soft)
		f.k:oval(GOLD, 5, 3, 1.4, at(0, 16.8, -3.2), Sculpt.METAL)
	else
		step(f, -s * f.w * 0.18, f.w * 0.5, f.h * 0.3, 3.4, light(f.c.rock, 0.05))
		step(f, s * f.w * 0.24, f.w * 0.34, f.h * 0.16, 4.8, dark(f.c.rock, 0.07))
		f.k:oval(f.c.top, f.w * 0.6, 5, 9, at(0, 0, -1), f.top)
	end
end

-- Canyon : des couches de roche de toutes les largeurs, et une cheminée de fée devant.
function styles.canyon(f: Cliff)
	local s = f.side
	local y = 0
	local parts = { 0.2, 0.12, 0.26, 0.1, 0.22, 0.1 }
	local tones = { 0.12, -0.22, 0, -0.3, 0.08, -0.12 }
	for i, part in parts do
		local high = f.h * part
		local tone = tones[i]
		-- Une couche sur deux rentre un peu : les bandes se lisent de loin.
		local inset = if tone < 0 then 1.5 else -f.pick(0, 0.8)
		f.k:box(
			if tone < 0 then light(f.c.rock, -tone) else dark(f.c.rock, tone),
			f.w - inset,
			high,
			f.w - inset,
			at(0, y + high / 2, f.w / 2),
			f.rock
		)
		y += high
	end
	f.k:box(f.c.top, f.w + 2.6, 2.4, f.w + 2.6, at(0, y + 1.2, f.w / 2), f.top)
	if f.chance(0.6) then
		local x, high = s * f.w * 0.25, f.pick(13, 20)
		f.k:cyl(dark(f.c.rock, 0.08), 6.4, high * 0.55, at(x, high * 0.27, -1.4), f.rock)
		f.k:cyl(light(f.c.rock, 0.14), 4.4, high * 0.5, at(x, high * 0.75, -1.4), f.rock)
		f.k:oval(dark(f.c.rock, 0.2), 8, 4, 7.4, at(x, high + 0.8, -1.4), f.soft)
	end
end

-- Neige : de vraies montagnes pointues avec leur bonnet blanc.
function styles.montagnes(f: Cliff)
	local s = f.side
	local low = f.h * 0.42
	body(f, low, 1.8)
	local function peak(x: number, z: number, w: number, h: number, deep: number, color: Color3)
		f.k:tri(color, w, h, deep, at(x, low, z), f.soft)
		-- Même pente que la montagne, un peu plus épais : le bonnet recouvre la pointe.
		f.k:tri(f.c.top, w * 0.46, h * 0.46, deep + 1.2, at(x, low + h * 0.56, z), f.top)
	end
	peak(-s * f.w * 0.1, 13, f.w * 1.15, f.h * 0.95, 8, dark(f.c.rock, 0.06))
	peak(s * f.w * 0.26, 6, f.w * 0.7, f.h * 0.55, 6, light(f.c.rock, 0.1))
	f.k:oval(f.c.top, f.w * 0.62, 8, 9, at(-s * f.w * 0.2, 0.6, -0.8), f.top)
	f.k:oval(dark(f.c.top, 0.06), f.w * 0.4, 5, 8, at(s * f.w * 0.26, 0.4, -1.2), f.top)
end

-- Glacier : un mur de glace, de grandes lames taillées et des stalactites.
function styles.glace(f: Cliff)
	local s = f.side
	local ice: Look = { shine = 0.16, smooth = true, solid = true }
	f.k:box(f.c.rock, f.w, f.h * 0.86, f.w, at(0, f.h * 0.43, f.w / 2), ice)
	f.k:box(f.c.top, f.w + 1, 2.4, f.w + 1, at(0, f.h * 0.86 + 1.2, f.w / 2), f.top)
	for i, blade in { { 0.3, 0.8, 11 }, { -0.12, 1.12, 13 }, { -0.36, 0.55, 8 } } do
		local w, h = blade[3], f.h * blade[2]
		f.k:crystal(
			if i == 2 then light(f.c.rock, 0.3) else light(f.c.rock, 0.12 * i),
			w,
			h,
			at(s * f.w * blade[1], -1, 3.4, 0, f.pick(20, 65), s * (i - 2) * 7),
			{ shine = 0.2, smooth = true }
		)
	end
	for i = -1, 1, 2 do
		f.k:tri(WHITE, 4.4, 9 + i, 1.4, at(i * f.w * 0.3 + 2, f.h * 0.86 + 0.6, -0.5, 0, 0, 180))
	end
end

-- Marais : de vieux troncs tordus, des rideaux de mousse et des champignons sur la roche.
function styles.marais(f: Cliff)
	local s = f.side
	local bark = rgb(92, 72, 56)
	body(f, f.h, 2.6)
	f.k:cyl(
		bark,
		6.4,
		f.h * 0.98,
		at(s * f.w * 0.3, f.h * 0.46, -0.4, 0, 0, s * 6),
		{ mat = M.Wood }
	)
	f.k:cyl(
		dark(bark, 0.15),
		4.6,
		f.h * 0.9,
		at(-s * f.w * 0.12, f.h * 0.42, 0.2, 0, 0, -s * 12),
		{ mat = M.Wood }
	)
	f.k:oval(bark, 15, 5, 8, at(s * f.w * 0.3 - s * 1.5, 0.6, -0.8), { mat = M.Wood })
	for i = 0, 2 do
		local long = f.h * f.pick(0.2, 0.42)
		f.k:oval(
			if i == 1 then light(f.c.top, 0.1) else dark(f.c.top, 0.06),
			f.pick(6, 9),
			long,
			2.6,
			at((i - 1) * f.w * 0.32, f.h + 1 - long * 0.32, -0.7 - i * 0.1),
			{ mat = M.LeafyGrass }
		)
	end
	f.k:oval(rgb(226, 160, 92), 7, 1.8, 5.4, at(s * f.w * 0.3 + 2, f.h * 0.3, -3), f.soft)
	f.k:oval(rgb(240, 188, 120), 5, 1.5, 4.4, at(s * f.w * 0.3 + 1, f.h * 0.3 + 3, -3.2), f.soft)
	if f.chance(0.5) then
		f.k:oval(
			dark(f.c.top, 0.12),
			20,
			9,
			14,
			at(s * f.w * 0.2, f.h + 6, 7),
			{ mat = M.LeafyGrass }
		)
	end
end

-- Champignons : falaise toute ronde, étagères de champignons et un géant à pois au sommet.
function styles.champignons(f: Cliff)
	local s = f.side
	body(f, f.h, 2.8)
	scallops(f, f.h + 2.5, 4, f.c.top)
	local caps = { rgb(255, 98, 122), rgb(255, 178, 88), rgb(150, 130, 255) }
	local color = caps[math.floor(f.pick(1, 3.99))]
	f.k:oval(color, f.w * 0.42, 5, 9, at(s * f.w * 0.24, f.h * 0.34, -0.4), f.soft)
	f.k:oval(light(color, 0.25), f.w * 0.3, 4, 8, at(-s * f.w * 0.26, f.h * 0.56, -0.4), f.soft)
	if f.chance(0.6) then
		local x, big = -s * f.w * 0.12, f.pick(0.9, 1.4)
		f.k:cyl(rgb(255, 240, 222), 4.6 * big, 12 * big, at(x, f.h + 6 * big, 7), f.soft)
		f.k:oval(color, 20 * big, 10 * big, 18 * big, at(x, f.h + 13 * big, 7), f.soft)
		for i = -1, 1 do
			f.k:oval(
				WHITE,
				4 * big,
				3.4 * big,
				2 * big,
				at(
					x + i * 5.4 * big,
					f.h + (15 - math.abs(i) * 1.7) * big,
					7 - 7.4 * big,
					-28,
					-i * 26,
					0
				),
				{ smooth = true }
			)
		end
	end
end

-- Grotte d'améthyste : roche sombre crevée par de grands cristaux qui brillent.
function styles.cristaux(f: Cliff)
	local s = f.side
	body(f, f.h, 2)
	step(f, s * f.w * 0.22, f.w * 0.46, f.h * 0.36, 3 + f.pick(0, 0.5), light(f.c.rock, 0.1))
	step(f, -s * f.w * 0.24, f.w * 0.34, f.h * 0.18, 4.2 + f.pick(0, 0.5), dark(f.c.rock, 0.12))
	local tones = { f.c.top, rgb(255, 150, 235), rgb(130, 200, 255) }
	for i, gem in
		{ { 0.2, 0.36, 6, 0.42, 14 }, { -0.24, 0.18, 4.6, 0.34, -16 }, { 0.02, 1, 7, 0.4, 5 } }
	do
		shard(
			f,
			tones[i],
			gem[3],
			f.h * gem[4],
			s * f.w * gem[1],
			f.h * gem[2] - 1,
			if i == 3 then 6 else -0.6,
			s * gem[5]
		)
	end
end

-- Bonbons : un énorme gâteau à étages, le glaçage coule et une cerise trône dessus.
function styles.gateau(f: Cliff)
	local s = f.side
	local cream = rgb(255, 246, 236)
	local sponge = { f.c.rock, light(f.c.rock, 0.32) }
	local third = f.h / 3
	for i = 0, 2 do
		f.k:box(
			sponge[i % 2 + 1],
			f.w - i * 0.4,
			third - 2.4,
			f.w - i * 1.2,
			at(0, third * i + (third - 2.4) / 2, f.w / 2 + i * 0.2),
			f.rock
		)
		f.k:box(
			if i == 1 then rgb(232, 70, 104) else cream,
			f.w + 0.9,
			2.6,
			f.w + 1.8 - i * 0.6,
			at(0, third * (i + 1) - 1.2, f.w / 2),
			f.soft
		)
	end
	for i = 0, 3 do
		local long = f.pick(8, 17)
		f.k:oval(
			f.c.top,
			f.w * 0.19,
			long,
			3,
			at((i - 1.5) * f.w * 0.25, f.h - long * 0.3, -0.7 - (i % 2) * 0.2),
			f.soft
		)
	end
	if f.chance(0.6) then
		local x = s * f.w * 0.12
		f.k:oval(cream, 19, 8, 17, at(x, f.h + 2.4, 9), f.soft)
		f.k:ball(rgb(226, 34, 66), 10, at(x, f.h + 9.4, 9), { shine = 0.14 })
		f.k:cyl(rgb(96, 150, 66), 0.9, 8, at(x + 1.4, f.h + 17, 9, 0, 0, -20))
	else
		for i = -1, 1 do
			f.k:cyl(
				if i == 0 then rgb(120, 200, 255) else rgb(255, 220, 110),
				2.4,
				11,
				at(i * f.w * 0.26, f.h + 5.4, 7)
			)
			f.k:oval(rgb(255, 170, 60), 2.2, 4, 2.2, at(i * f.w * 0.26, f.h + 12.6, 7), NEON)
		end
	end
end

-- Ruines : un vieux rempart en pierre, créneaux cassés, arche murée et lierre.
function styles.rempart(f: Cliff)
	local s = f.side
	local ivy: Look = { mat = M.LeafyGrass }
	body(f, f.h, nil)
	f.k:box(light(f.c.rock, 0.14), f.w + 1, 2.4, f.w + 1.6, at(0, f.h - 5, f.w / 2), f.soft)
	for i = -1, 1 do
		if i ~= s then
			local high = f.pick(4, 7)
			f.k:box(f.c.rock, f.w * 0.2, high, 5, at(i * f.w * 0.36, f.h + high / 2, 2.6), f.rock)
		end
	end
	local x = s * f.w * 0.22
	f.k:box(dark(f.c.rock, 0.42), 9, 14, 1.4, at(x, 7, -0.1), f.soft)
	f.k:disc(dark(f.c.rock, 0.42), 9, 1.2, at(x, 14, -0.15), f.soft)
	for _, side in { -1, 1 } do
		f.k:box(light(f.c.rock, 0.12), 2.6, 15, 3, at(x + side * 5.8, 7.5, -0.6), f.rock)
	end
	f.k:box(light(f.c.rock, 0.2), 4, 4.4, 3.4, at(x, 19.4, -0.5), f.soft)
	for i = 0, 2 do
		local long = f.h * f.pick(0.24, 0.3) * (1 + (i % 2) * 0.7)
		f.k:box(
			if i == 1 then f.c.top else dark(f.c.top, 0.05 + i * 0.05),
			f.w * 0.15,
			long,
			1.5 + i * 0.12,
			at(-s * f.w * (0.36 - i * 0.14), f.h + 0.5 - long / 2, -0.7),
			ivy
		)
	end
	f.k:oval(f.c.top, f.w * 0.44, 4.4, 5, at(-s * f.w * 0.22, f.h + 0.8, 0), ivy)
	f.k:box(dark(f.c.rock, 0.06), 6, 4.4, 5, at(-s * f.w * 0.3, 1.6, -2.4, 0, 25, 10), f.rock)
end

-- Cendres et volcan : de hautes colonnes de basalte serrées. Au volcan, la lave coule entre.
local function basalt(f: Cliff, lava: boolean)
	local s = f.side
	body(f, f.h * 0.9, nil)
	f.k:box(f.c.top, f.w + 1, 1.8, f.w + 1, at(0, f.h * 0.9 + 0.6, f.w / 2), f.top)
	local heights = { 0.55, 0.95, 1.06, 0.72, 0.34 }
	local x = -f.w / 2 + 3
	for i, part in heights do
		local d = f.w * (if i % 2 == 0 then 0.24 else 0.2)
		x += d / 2 - 0.6
		-- Une colonne sur deux avance : on voit bien chaque fût.
		f.k:cyl(
			if i % 2 == 0 then light(f.c.rock, 0.09) else dark(f.c.rock, 0.15),
			d,
			f.h * part,
			at(s * x, f.h * part / 2, if i % 2 == 0 then 1.6 else 3.2),
			f.rock
		)
		x += d / 2 - 0.6
	end
	local glow = rgb(255, 116, 32)
	if lava then
		local fall = s * f.w * 0.02
		f.k:box(glow, 4.4, f.h * 0.9, 2, at(fall - s * 1.4, f.h * 0.46, -1.9), NEON)
		f.k:box(rgb(255, 208, 90), 1.7, f.h * 0.9, 2, at(fall - s * 1.4, f.h * 0.455, -2.05), NEON)
		f.k:oval(glow, 13, 1.6, 7, at(fall - s * 1.4, 0.2, -1.6), NEON)
	else
		f.k:box(glow, 0.7, f.h * 0.3, 0.7, at(s * f.w * 0.06, f.h * 0.3, -1.6, 0, 0, 14), NEON)
		f.k:box(glow, 0.7, f.h * 0.2, 0.7, at(s * f.w * 0.1, f.h * 0.5, -1.6, 0, 0, -22), NEON)
		f.k:oval(dark(f.c.rock, 0.1), 12, 6, 8, at(-s * f.w * 0.3, 1.2, -1.4), f.rock)
	end
end
function styles.basalte(f: Cliff)
	basalt(f, false)
end
function styles.volcan(f: Cliff)
	basalt(f, f.chance(0.5))
end

-- Royaume des étoiles : un château de nuit posé sur les nuages, fenêtres allumées, dômes d'or.
function styles.chateau(f: Cliff)
	local s = f.side
	body(f, f.h * 0.72, nil)
	f.k:box(f.c.top, f.w + 1.6, 2.2, f.w + 1.6, at(0, f.h * 0.72 + 0.4, f.w / 2), f.top)
	local d = f.w * 0.36
	local x = s * f.w * 0.25
	f.k:cyl(light(f.c.rock, 0.12), d, f.h, at(x, f.h / 2, 3.4), f.rock)
	f.k:cyl(f.c.top, d + 2, 2, at(x, f.h + 0.6, 3.4), f.soft)
	f.k:oval(GOLD, d * 1.02, d * 1.1, d * 1.02, at(x, f.h + 3, 3.4), Sculpt.METAL)
	f.k:oval(GOLD, 1.8, d * 0.9, 1.8, at(x, f.h + 3 + d * 0.7, 3.4), Sculpt.METAL)
	f.k:box(rgb(255, 232, 140), 3, 6, 1, at(x, f.h * 0.72, 3.5 - d / 2), NEON)
	f.k:box(rgb(255, 232, 140), 3, 6, 1, at(-s * f.w * 0.2, f.h * 0.44, -0.1), NEON)
	f.k:oval(light(f.c.top, 0.5), f.w * 0.6, 9, 9, at(-s * f.w * 0.18, 1.4, 0), { smooth = true })
	f.k:oval(light(f.c.top, 0.3), f.w * 0.42, 7, 8, at(s * f.w * 0.2, 0.8, -0.8), { smooth = true })
	if f.chance(0.5) then
		f.k:star(rgb(255, 226, 110), 11, 1.6, at(-s * f.w * 0.22, f.h * 0.72 + 9, 4), NEON)
	end
end

-- Jungle : roche mangée par les plantes, lianes, grandes feuilles, et parfois une cascade.
function styles.jungle(f: Cliff)
	local s = f.side
	local leaf: Look = { mat = M.LeafyGrass }
	body(f, f.h, 2.8)
	scallops(f, f.h + 2.5, 3, f.c.top)
	local h1, w1 = f.h * f.pick(0.4, 0.55), f.w * 0.44
	step(f, s * f.w * 0.24, w1, h1, 3 + f.pick(0, 0.6), light(f.c.rock, 0.08))
	carpet(f, s * f.w * 0.24, w1, h1, 3.4, light(f.c.top, 0.08))
	if f.chance(0.4) then
		local x = -s * f.w * 0.16
		f.k:box(
			rgb(110, 200, 240),
			8,
			f.h,
			1.8,
			at(x, f.h / 2 + 1, -0.3),
			{ shine = 0.1, smooth = true }
		)
		f.k:box(
			rgb(214, 244, 255),
			2.4,
			f.h - 1,
			1.8,
			at(x + 1.6, f.h / 2, -0.66),
			{ smooth = true }
		)
		f.k:oval(WHITE, 13, 4, 7, at(x, 0.6, -1.2), { smooth = true })
	else
		for i = 0, 1 do
			local long = f.h * f.pick(0.45, 0.75)
			f.k:cyl(
				dark(f.c.top, 0.2),
				0.9,
				long,
				at(-s * (4 + i * 7), f.h + 1 - long / 2, -0.9),
				leaf
			)
			f.k:oval(
				light(f.c.top, 0.12),
				4.6,
				3,
				2.4,
				at(-s * (4 + i * 7), f.h + 1 - long, -1),
				leaf
			)
		end
		f.k:oval(dark(f.c.top, 0.06), 15, 9, 8, at(-s * f.w * 0.26, 2.4, -0.6), leaf)
	end
	if f.chance(0.6) then
		roundTree(f, -s * f.w * 0.1, f.h + 2, 7, f.pick(1.2, 1.7), dark(f.c.top, 0.1))
	end
end

-- Récif : roche rose pleine de trous, tubes, éventails et coraux ronds.
function styles.recif(f: Cliff)
	local s = f.side
	body(f, f.h, 2.4)
	f.k:oval(
		light(f.c.rock, 0.12),
		f.w * 0.56,
		f.h * 0.5,
		8,
		at(s * f.w * 0.2, f.h * 0.16, 0.4),
		f.rock
	)
	f.k:disc(dark(f.c.rock, 0.4), 7, 1.2, at(-s * f.w * 0.24, f.h * 0.6, -0.1), f.soft)
	f.k:disc(dark(f.c.rock, 0.4), 4.6, 1.2, at(-s * f.w * 0.08, f.h * 0.74, -0.15), f.soft)
	local tones = { rgb(255, 120, 150), rgb(255, 190, 80), rgb(120, 220, 210), rgb(190, 130, 255) }
	local color = tones[math.floor(f.pick(1, 4.99))]
	for i = 0, 2 do
		local high = f.h * (0.3 - i * 0.07)
		local x = -s * (f.w * 0.36 - i * 5)
		f.k:cyl(color, 5 - i * 0.6, high, at(x, high / 2, -1.6 + i * 0.4), f.rock)
		f.k:cyl(dark(color, 0.4), 3 - i * 0.4, 0.5, at(x, high + 0.1, -1.6 + i * 0.4))
	end
	f.k:disc(light(color, 0.2), f.w * 0.4, 1.4, at(s * f.w * 0.16, f.h + 5, 3), f.soft)
	f.k:disc(color, f.w * 0.26, 1.6, at(s * f.w * 0.16 - 6, f.h + 3.4, 2.2), f.soft)
end

-- Arc-en-ciel : des bancs de nuages, et parfois un ruban de couleurs qui descend du sommet.
function styles.nuages(f: Cliff)
	local s = f.side
	local puffy: Look = { smooth = true }
	body(f, f.h * 0.9, nil)
	for _, puff in
		{
			{ 0.25, 0.92, 0.7, 14 },
			{ -0.28, 0.9, 0.62, 12 },
			{ 0, 1.06, 0.5, 13 },
			{ -0.22, 0.02, 0.66, 13 },
			{ 0.3, 0.05, 0.54, 11 },
		}
	do
		f.k:oval(
			if puff[2] < 0.1 then rgb(240, 232, 255) else WHITE,
			f.w * puff[3],
			puff[4],
			puff[4] * 0.85,
			at(s * f.w * puff[1], f.h * puff[2], 3 - puff[4] * 0.12),
			puffy
		)
	end
	if f.chance(0.5) then
		for i, color in
			{
				rgb(255, 108, 120),
				rgb(255, 178, 84),
				rgb(255, 232, 110),
				rgb(126, 220, 134),
				rgb(112, 184, 255),
			}
		do
			f.k:box(
				color,
				2.8,
				f.h * 0.92,
				1.4 + i * 0.12,
				at(s * f.w * 0.05 + (i - 3) * 2.75, f.h * 0.45, -0.2),
				{ smooth = true }
			)
		end
	else
		f.k:star(rgb(255, 224, 110), 9, 1.4, at(s * f.w * 0.04, f.h * 0.5, -0.6), NEON)
	end
end

-- Neon City : des immeubles la nuit, avec arêtes lumineuses, étages allumés et antenne.
function styles.immeubles(f: Cliff)
	local s = f.side
	local tones = { f.c.top, rgb(255, 60, 190), rgb(90, 150, 255), rgb(255, 220, 80) }
	local color = tones[math.floor(f.pick(1, 4.99))]
	local other = tones[math.floor(f.pick(1, 4.99))]
	body(f, f.h * 0.8, nil)
	f.k:box(other, f.w + 0.6, 0.9, f.w + 0.6, at(0, f.h * 0.8, f.w / 2), NEON)
	local w, x = f.w * 0.52, s * f.w * 0.18
	local h = f.h * 1.08
	f.k:box(light(f.c.rock, 0.1), w, h, 14, at(x, h / 2, 4.2), f.rock)
	for _, side in { -1, 1 } do
		f.k:box(color, 0.8, h, 0.8, at(x + side * w / 2, h / 2, -2.7), NEON)
	end
	for i = 1, 3 do
		f.k:box(
			if i == 2 then rgb(255, 236, 170) else light(color, 0.35),
			w * 0.7,
			2.4,
			0.6,
			at(x, h * (0.22 + i * 0.19), -2.9),
			NEON
		)
	end
	f.k:box(color, w + 0.8, 1, 14.8, at(x, h, 4.2), NEON)
	if f.chance(0.5) then
		f.k:cyl(rgb(70, 66, 90), 1, 14, at(x, h + 7, 4.2))
		f.k:ball(rgb(255, 70, 90), 2.2, at(x, h + 14.4, 4.2), NEON)
	else
		-- Un panneau publicitaire sur le toit.
		f.k:box(rgb(30, 26, 48), w * 0.8, 9, 1.4, at(x, h + 6, 3), f.soft)
		f.k:box(other, w * 0.7, 6.6, 0.5, at(x, h + 6, 2.2), NEON)
	end
end

-- Trou noir : des blocs d'astéroïdes empilés de travers, des cratères et des cristaux violets.
function styles.asteroides(f: Cliff)
	local s = f.side
	body(f, f.h * 0.86, nil)
	f.k:box(
		light(f.c.rock, 0.08),
		f.w * 0.6,
		f.h * 0.5,
		16,
		at(s * f.w * 0.16, f.h * 0.7, 8, 5, 10, s * 9),
		f.soft
	)
	f.k:box(
		dark(f.c.rock, 0.16),
		f.w * 0.46,
		f.h * 0.34,
		12,
		at(-s * f.w * 0.22, f.h * 0.2, 4.6, -4, -8, -s * 7),
		f.rock
	)
	for i, hole in { { 0.2, 0.5, 9 }, { -0.1, 0.62, 5 } } do
		f.k:disc(
			f.c.top,
			hole[3],
			1.2,
			at(s * f.w * hole[1], f.h * hole[2], -0.3 - i * 0.12),
			{ neon = true, alpha = 0.15 }
		)
		f.k:disc(
			dark(f.c.rock, 0.5),
			hole[3] * 0.74,
			1.2,
			at(s * f.w * hole[1], f.h * hole[2], -0.65 - i * 0.12),
			f.soft
		)
	end
	shard(f, rgb(255, 130, 240), 5.4, f.h * 0.34, s * f.w * 0.3, -1, -0.4, s * 14)
	shard(f, light(f.c.top, 0.15), 6.4, f.h * 0.36, -s * f.w * 0.16, f.h * 0.84, 5, -s * 9)
end

-- Jardin VIP : une colonnade de marbre blanc et d'or, les pieds dans les nuages.
function styles.colonnade(f: Cliff)
	local gold: Look = { mat = M.Foil, shine = 0.12 }
	body(f, f.h, nil)
	f.k:box(f.c.top, f.w + 1.4, 3, f.w + 5, at(0, f.h + 1, f.w / 2 - 1), gold)
	f.k:box(light(f.c.rock, 0.3), f.w + 0.6, 4, f.w + 3.6, at(0, f.h - 2.4, f.w / 2 - 1), f.soft)
	f.k:box(rgb(236, 224, 250), f.w * 0.8, f.h - 12, 1, at(0, f.h / 2, -0.1), f.soft)
	for i = -1, 1, 2 do
		f.k:cyl(WHITE, 4.6, f.h - 5, at(i * f.w * 0.36, (f.h - 5) / 2, -1.2), f.rock)
		f.k:cyl(f.c.top, 6, 1.6, at(i * f.w * 0.36, f.h - 5.4, -1.2), gold)
	end
	f.k:oval(WHITE, f.w * 0.5, 8, 9, at(f.side * f.w * 0.2, 1.2, -0.6), { smooth = true })
	f.k:oval(
		rgb(255, 246, 226),
		f.w * 0.4,
		6,
		8,
		at(-f.side * f.w * 0.26, 0.8, -1),
		{ smooth = true }
	)
	if f.chance(0.6) then
		f.k:star(GOLD, 11, 1.6, at(0, f.h * 0.56, -0.9), Sculpt.METAL)
	else
		f.k:disc(rgb(150, 205, 255), 12, 1, at(0, f.h * 0.56, -0.5), { neon = true, alpha = 0.25 })
	end
end

local STYLE_OF: { [string]: string } = {
	ville = "terrasses",
	prairie = "terrasses",
	foret = "sapins",
	plage = "plage",
	desert = "desert",
	canyon = "canyon",
	neige = "montagnes",
	glacier = "glace",
	marais = "marais",
	champignons = "champignons",
	cristaux = "cristaux",
	bonbons = "gateau",
	ruines = "rempart",
	cendres = "basalte",
	volcan = "volcan",
	etoiles = "chateau",
	jungle = "jungle",
	recif = "recif",
	arcenciel = "nuages",
	neon = "immeubles",
	galaxie = "asteroides",
	vip = "colonnade",
}

-- Construit une falaise. face = pied de sa face avant, tourné vers le monde (-Z).
function Cliffs.build(
	worldId: string,
	face: CFrame,
	width: number,
	height: number,
	colors: Colors,
	random: Random,
	parent: Instance
)
	local model = Instance.new("Model")
	model.Name = "Falaise"
	local rock: Look = { mat = colors.rockMaterial, solid = true }
	local cliff: Cliff = {
		k = Sculpt.new(model, face, 1, { shadows = false }),
		w = width,
		h = height,
		c = colors,
		rock = rock,
		soft = { mat = colors.rockMaterial },
		top = { mat = colors.topMaterial, solid = true },
		side = if random:NextNumber() < 0.5 then -1 else 1,
		pick = function(a: number, b: number): number
			return random:NextNumber(a, b)
		end,
		chance = function(part: number): boolean
			return random:NextNumber() < part
		end,
	}
	styles[STYLE_OF[worldId] or "terrasses"](cliff)
	-- Seuls les gros blocs font une ombre : elle couvre celle des détails (moins de calcul).
	for _, piece in model:GetChildren() do
		if piece:IsA("BasePart") and piece.CanCollide then
			local size = piece.Size
			local big = math.max(size.X, size.Z) > width * 0.6
			piece.CastShadow = big and size.Y > 6
		end
	end
	model.Parent = parent
end

return Cliffs
