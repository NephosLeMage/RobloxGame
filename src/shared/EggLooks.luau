--!strict
-- Le dessin de chaque œuf (19/12, « rendre chaque œuf unique » ; redessinés le 23/12, « refais
-- ça avec toutes les textures du jeu »). Chaque œuf a sa coquille décorée tout autour et son
-- chapeau : bonnet de laine, chapeau de champignon, glaçage, cornes de dragon, couronne...
--
-- Utilisé par le serveur (œufs posés dans le monde, EggSystem) et par le client (animation
-- d'éclosion, HatchController) : le même œuf aux deux endroits. Tout est fait en Parts
-- (shared/Sculpt).

local Sculpt = require(script.Parent:WaitForChild("Sculpt"))

local EggLooks = {}

type Kit = Sculpt.Kit

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD
local NEON, METAL = Sculpt.NEON, Sculpt.METAL
local GLOW_GLASS: Sculpt.Look = { neon = true, alpha = 0.3 }
local LEAF = rgb(96, 196, 84)

------------------------------------------------------------------------
-- La coquille
------------------------------------------------------------------------
-- On dessine toujours un œuf de demi-largeur 2,6 et de demi-hauteur 3,4 (la taille d'un œuf du
-- monde) ; le kit le ramène à la vraie taille. La coquille vient de l'appelant ; on lui ajoute
-- un ventre plus large en bas, pour une vraie forme d'œuf.
local A, B = 2.6, 3.4
local BELLY_A, BELLY_B, BELLY_Y = 2.74, 2.72, -0.62

-- Rayon de l'œuf à la hauteur y, et inclinaison de sa surface (en degrés).
local function radius(y: number): (number, number)
	local shell = A * math.sqrt(math.max(0, 1 - (y / B) ^ 2))
	local belly = BELLY_A * math.sqrt(math.max(0, 1 - ((y - BELLY_Y) / BELLY_B) ^ 2))
	local r, a, b, dy = shell, A, B, y
	if belly > shell then
		r, a, b, dy = belly, BELLY_A, BELLY_B, y - BELLY_Y
	end
	return r, math.deg(math.atan2(dy / (b * b), math.max(r, 0.01) / (a * a)))
end

-- Un point de la coquille : angle autour de l'œuf (en degrés) et hauteur. -Z y pointe vers
-- l'extérieur, +Y vers le haut de l'œuf.
local function on(angle: number, y: number): CFrame
	local r, tilt = radius(y)
	return at(0, 0, 0, 0, angle, 0) * at(0, y, -r, tilt, 0, 0)
end

-- n fois le même dessin tout autour, à la hauteur y.
local function belt(n: number, y: number, draw: (cf: CFrame, i: number) -> (), turn: number?)
	for i = 0, n - 1 do
		draw(on((turn or 0) + i / n * 360, y), i)
	end
end

-- Bande pleine autour de l'œuf.
local function band(k: Kit, color: Color3, y: number, h: number, look: Sculpt.Look?, out: number?)
	local r = radius(y)
	k:cyl(color, r * 2 + (out or 0.16), h, at(0, y, 0), look)
end

-- Tache ronde posée sur la coquille.
local function spot(k: Kit, color: Color3, d: number, cf: CFrame, look: Sculpt.Look?)
	k:oval(color, d, d, d * 0.26, cf, look)
end

-- Goutte (glaçage, bave, neige) qui coule de la bande du haut.
local function drips(k: Kit, color: Color3, y: number, n: number, w: number, look: Sculpt.Look?)
	belt(n, y, function(cf, i)
		local long = 1 + (i * 5 % 3) * 0.42
		k:oval(color, w, long * 1.5, 0.46, cf * at(0, -long * 0.28, 0.02), look)
	end)
end

local function wings(k: Kit, color: Color3, tip: Color3, s: number)
	for _, side in { -1, 1 } do
		k:group(at(side * 2.55, 0.35, 0.3, 0, side * -18, 0), function()
			for i = 0, 3 do
				k:oval(
					if i == 3 then tip else color:Lerp(tip, i * 0.18),
					(2.7 - i * 0.42) * s,
					0.68 * s,
					0.32,
					at(
						side * (1.05 - i * 0.14) * s,
						(0.95 - i * 0.56) * s,
						i * 0.06,
						0,
						0,
						side * (36 - i * 20)
					)
				)
			end
		end)
	end
end

------------------------------------------------------------------------
-- Un dessin par œuf
------------------------------------------------------------------------

local LOOKS: { [string]: (k: Kit, color: Color3) -> () } = {}

-- Prairie : des marguerites tout autour, un col d'herbe et une petite pousse.
LOOKS.prairie = function(k: Kit, c: Color3)
	belt(4, 0.55, function(cf, i)
		k:bloom(if i % 2 == 0 then WHITE else rgb(255, 170, 200), 1.7, cf * at(0, 0, 0, -90, 0, 0))
	end, 20)
	belt(4, -1.1, function(cf)
		spot(k, light(c, 0.5), 0.8, cf)
	end, 65)
	belt(12, -2.35, function(cf, i)
		k:oval(
			if i % 2 == 0 then LEAF else dark(LEAF, 0.18),
			0.62,
			1.7 + (i % 3) * 0.3,
			0.3,
			cf * at(0, 0.25, -0.06, -6, 0, (i % 3 - 1) * 9)
		)
	end)
	k:tube({ rgb(86, 176, 70) }, { 0.13, 0.12, 0.11 }, 1.1, 14, at(0, 3.35, 0))
	for _, side in { -1, 1 } do
		k:oval(light(LEAF, 0.15), 1.3, 0.2, 0.72, at(side * 0.62, 4.45, 0.12, 0, 0, side * 26))
	end
end

-- Forêt : une coquille d'écailles de feuilles et un chapeau de gland.
LOOKS.foret = function(k: Kit, c: Color3)
	for row, y in { -2.1, -1.05, 0 } do
		belt(9, y, function(cf, i)
			k:oval(
				if (i + row) % 2 == 0 then light(c, 0.2) else dark(c, 0.12),
				1.7,
				2,
				0.34,
				cf * at(0, -0.15, -0.05, 9, 0, 0)
			)
			if row == 3 and i % 3 == 0 then
				spot(k, rgb(255, 214, 110), 0.5, cf * at(0, 1.55, 0.12))
			end
		end, row * 20)
	end
	local cap = rgb(142, 92, 52)
	k:oval(cap, 4.9, 2.7, 4.9, at(0, 2.05, 0), { mat = Enum.Material.Wood })
	band(k, dark(cap, 0.25), 1.7, 0.45, nil, 0.75)
	belt(8, 2.55, function(cf, i)
		k:oval(
			if i % 2 == 0 then light(cap, 0.15) else dark(cap, 0.1),
			1,
			0.7,
			0.36,
			cf * at(0, 0.15, -0.4)
		)
	end)
	k:tube({ dark(cap, 0.3) }, { 0.22, 0.17, 0.15 }, 1.2, 35, at(0, 3.3, 0))
	k:oval(LEAF, 1.4, 0.2, 0.75, at(0.75, 3.6, 0.1, 0, 0, 18))
end

-- Plage : sable en bas, vagues d'écume, coquillage et étoile de mer.
LOOKS.plage = function(k: Kit, c: Color3)
	local sand = rgb(250, 224, 160)
	k:oval(sand, 5.62, 3.4, 5.62, at(0, -1.72, 0))
	belt(11, -1.15, function(cf, i)
		k:oval(WHITE, 1.65, 0.9 + (i % 2) * 0.2, 0.42, cf * at(0, 0.1, -0.02))
	end)
	belt(6, 0.75, function(cf, i)
		k:oval(light(c, 0.5), 1.5, 0.36, 0.24, cf * at(0, (i % 2) * 0.7, 0, 0, 0, 12))
	end, 15)
	k:star(rgb(255, 138, 92), 1.9, 0.34, on(-30, -0.1) * at(0, 0, -0.1, 0, 0, 14))
	k:star(rgb(255, 196, 80), 1.5, 0.34, on(150, 0.3) * at(0, 0, -0.1, 0, 0, -20))
	-- Coquillage sur le dessus.
	for i = -2, 2 do
		k:oval(
			if i % 2 == 0 then rgb(255, 178, 190) else rgb(255, 225, 225),
			0.62,
			1.7,
			0.5,
			at(0, 3.25, 0, 0, 0, i * 24) * at(0, 0.7, 0)
		)
	end
	k:ball(rgb(255, 178, 190), 0.75, at(0, 3.35, 0))
end

-- Désert : colliers de pharaon, joyaux et un petit cactus fleuri.
LOOKS.desert = function(k: Kit, c: Color3)
	local blue = rgb(45, 135, 225)
	band(k, blue, 0.95, 0.5)
	band(k, GOLD, 0.55, 0.34, METAL, 0.3)
	band(k, blue, -1.2, 0.5)
	band(k, GOLD, -1.6, 0.34, METAL, 0.3)
	belt(8, -0.32, function(cf, i)
		k:tri(
			if i % 2 == 0 then rgb(60, 215, 205) else light(c, 0.35),
			1.7,
			1.15,
			0.26,
			cf
				* at(
					0,
					if i % 2 == 0 then -0.62 else 0.55,
					0.02,
					0,
					0,
					if i % 2 == 0 then 0 else 180
				)
		)
	end)
	k:gem(rgb(255, 80, 80), 0.95, on(0, 0.75) * at(0, 0, -0.1))
	k:gem(rgb(255, 80, 80), 0.95, on(180, 0.75) * at(0, 0, -0.1))
	local green = rgb(84, 180, 96)
	k:oval(green, 1.15, 2, 1.15, at(0, 4.05, 0))
	k:oval(light(green, 0.12), 0.55, 1, 0.55, at(0.78, 4.2, 0, 0, 0, -30))
	k:oval(light(green, 0.12), 0.5, 0.85, 0.5, at(-0.72, 3.95, 0, 0, 0, 34))
	k:bloom(rgb(255, 125, 180), 1, at(0, 5.02, 0))
end

-- Canyon : des couches de roche de toutes les couleurs et des dalles en équilibre.
LOOKS.canyon = function(k: Kit, c: Color3)
	local tones = { dark(c, 0.3), light(c, 0.3), dark(c, 0.12), rgb(250, 190, 120), dark(c, 0.3) }
	for i, y in { -2.15, -1.25, -0.3, 0.6, 1.5 } do
		band(k, tones[i], y, 0.42 + (i % 2) * 0.18, { mat = Enum.Material.Sandstone }, 0.2)
	end
	belt(6, 0.15, function(cf, i)
		k:box(
			dark(c, 0.35),
			0.75,
			0.6,
			0.4,
			cf * at(0, (i % 3) * 0.75 - 1.1, 0.04, 0, 0, i * 25),
			Sculpt.STONE
		)
	end)
	k:box(light(c, 0.2), 2.4, 0.6, 2.1, at(0, 3.3, 0, 0, 20, 3), Sculpt.STONE)
	k:box(dark(c, 0.15), 1.7, 0.55, 1.5, at(0.1, 3.85, 0, 0, -15, -4), Sculpt.STONE)
	k:box(light(c, 0.3), 1, 0.5, 0.95, at(-0.05, 4.35, 0, 0, 40, 2), Sculpt.STONE)
	for _, side in { -1, 1 } do
		k:oval(rgb(120, 190, 90), 0.3, 1, 0.2, at(side * 0.95, 3.8, -0.5, 0, 0, side * -30))
	end
end

-- Neige : un bonnet et une écharpe de laine, des flocons.
LOOKS.neige = function(k: Kit, _c: Color3)
	local wool = rgb(238, 70, 88)
	local cream = rgb(255, 250, 245)
	k:oval(wool, 5.1, 3.7, 5.1, at(0, 1.75, 0))
	for i = 0, 2 do
		belt(10 - i * 2, 2.1 + i * 0.55, function(cf, j)
			if (i + j) % 2 == 0 then
				k:box(cream, 0.42, 0.42, 0.16, cf * at(0, 0.05, -0.36, 0, 0, 45))
			end
		end)
	end
	k:ring({ cream, rgb(236, 230, 228) }, 2.5, 0.55, 0.95, 12, at(0, 1.35, 0))
	k:ball(cream, 1.6, at(0, 4.05, 0))
	-- Écharpe et ses deux bouts.
	k:ring({ wool, light(wool, 0.35) }, 2.72, 0.5, 0.85, 12, at(0, -1.35, 0, 4, 0, 0))
	k:box(wool, 0.95, 2, 0.4, on(-24, -2.1) * at(0, 0, -0.3, 0, 0, 8))
	k:box(light(wool, 0.35), 0.97, 0.4, 0.44, on(-24, -2.6) * at(0.05, 0, -0.32, 0, 0, 8))
	belt(5, 0, function(cf)
		for turn = 0, 2 do
			k:box(WHITE, 0.15, 1.05, 0.16 + turn * 0.05, cf * at(0, 0, 0, 0, 0, turn * 60), NEON)
		end
	end, 25)
end

-- Glacier : l'œuf est pris dans une couronne de cristaux de glace.
LOOKS.glacier = function(k: Kit, c: Color3)
	local ice = rgb(178, 236, 255)
	for i = 0, 8 do
		local far = 2.35 + (i % 2) * 0.25
		k:crystal(
			if i % 3 == 0 then WHITE else ice,
			0.95 - (i % 2) * 0.2,
			2.6 + (i * 7 % 4) * 0.45,
			at(0, 0, 0, 0, i * 40, 0) * at(0, -3.2, -far, -20 - (i % 3) * 5, 25, 0),
			{ glass = true, alpha = 0.12, shine = 0.2 }
		)
	end
	belt(5, 0.75, function(cf, i)
		spot(
			k,
			if i % 2 == 0 then WHITE else light(c, 0.55),
			1.15 - (i % 2) * 0.45,
			cf * at(0, (i % 2) * 0.7, 0, 0, 0, 45)
		)
	end)
	k:crystal(ice, 0.9, 2.3, at(0, 3.05, 0, 0, 30, 0), GLOW_GLASS)
	k:crystal(WHITE, 0.62, 1.6, at(0.5, 3, 0.1, 0, 10, -28), GLOW_GLASS)
	k:crystal(WHITE, 0.62, 1.5, at(-0.5, 3, -0.05, 0, 50, 28), GLOW_GLASS)
end

-- Marais : de la bave verte coule sur la coquille, deux yeux de grenouille dépassent.
LOOKS.marais = function(k: Kit, c: Color3)
	local slime = rgb(158, 232, 72)
	k:oval(slime, 4.7, 3.1, 4.7, at(0, 1.95, 0))
	drips(k, slime, 1.15, 9, 1.35)
	belt(5, -1, function(cf, i)
		spot(k, if i % 2 == 0 then dark(c, 0.3) else light(c, 0.25), 1.1 - (i % 2) * 0.4, cf)
	end, 30)
	belt(4, 0.2, function(cf)
		k:ball(light(slime, 0.45), 0.42, cf)
	end, 50)
	for _, side in { -1, 1 } do
		k:ball(slime, 1.5, at(side * 0.95, 3.35, -0.5))
	end
	k:eyes(0.95, 1.05, at(0, 3.5, -1.08))
	k:smile(1.5, at(0, 2.1, -2.02))
	k:cyl(rgb(70, 150, 74), 1.9, 0.18, at(0.2, 3.62, 0.85, 8, 0, 0))
	k:bloom(rgb(255, 165, 215), 1.15, at(0.2, 3.85, 0.85))
end

-- Champignons : un grand chapeau à pois et ses petits frères sur la coquille.
LOOKS.champignons = function(k: Kit, c: Color3)
	local cap = rgb(236, 62, 82)
	k:cyl(rgb(255, 232, 214), 5.3, 0.34, at(0, 1.72, 0))
	k:oval(cap, 6.5, 4.1, 6.5, at(0, 2.05, 0))
	k:oval(dark(cap, 0.14), 6.62, 1.3, 6.62, at(0, 1.95, 0))
	for i, p in
		{
			{ 20, 1.7, 1.25 },
			{ 92, 2.1, 0.95 },
			{ 160, 1.6, 1.3 },
			{ 232, 2.2, 0.9 },
			{ 300, 1.75, 1.15 },
		}
	do
		local y = 2.05 + 2.05 * math.sqrt(1 - (p[2] / 3.25) ^ 2)
		k:oval(
			if i % 2 == 0 then rgb(255, 246, 232) else WHITE,
			p[3],
			0.34,
			p[3],
			at(0, 0, 0, 0, p[1], 0) * at(0, y, -p[2], -26, 0, 0)
		)
	end
	k:oval(WHITE, 1.3, 0.36, 1.3, at(0, 4.08, 0))
	belt(5, -0.75, function(cf, i)
		k:group(cf * at(0, (i % 2) * 0.9 - 0.4, 0.1, -58, 0, 0), function()
			k:cyl(rgb(255, 240, 218), 0.42, 0.9, at(0, 0.35, 0))
			k:oval(
				if i % 2 == 0 then rgb(255, 170, 70) else light(c, 0.4),
				1.15,
				0.7,
				1.15,
				at(0, 0.85, 0)
			)
		end)
	end, 15)
end

-- Cristaux : des grappes d'améthyste percent la coquille.
LOOKS.cristaux = function(k: Kit, c: Color3)
	local pink = rgb(255, 150, 245)
	belt(5, -0.35, function(cf, i)
		local y = (i % 2) * 1.5 - 0.7
		k:group(cf * at(0, y, 0.35 + math.abs(y) * 0.2), function()
			k:oval(dark(c, 0.35), 1.5, 1.3, 0.7, at(0, 0, -0.1))
			k:crystal(if i % 2 == 0 then pink else light(c, 0.3), 0.55, 1.5, at(0, 0, 0, -90, 0, 0))
			k:crystal(light(c, 0.15), 0.42, 1.1, at(0.3, 0.2, 0, -62, 0, -25))
		end)
	end)
	for i = 0, 4 do
		k:crystal(
			if i % 2 == 0 then pink else light(c, 0.25),
			0.62,
			1.7,
			at(0, 0, 0, 0, i * 72, 0) * at(0, 2.7, -1.15, -26, 0, 0)
		)
	end
	k:crystal(light(c, 0.35), 0.95, 2.7, at(0, 2.9, 0, 0, 20, 0))
end

-- Bonbons : glaçage qui coule, vermicelles, papier rayé et une sucette.
LOOKS.bonbons = function(k: Kit, _c: Color3)
	local icing = rgb(255, 250, 252)
	k:oval(icing, 4.9, 3.2, 4.9, at(0, 1.8, 0))
	drips(k, icing, 1.05, 10, 1.3)
	belt(12, -2.25, function(cf, i)
		k:box(
			if i % 2 == 0 then WHITE else rgb(120, 214, 255),
			1.36,
			1.7,
			0.26,
			cf * at(0, 0.1, -0.04)
		)
	end)
	for i, color in
		{
			rgb(255, 92, 92),
			rgb(96, 205, 255),
			rgb(255, 220, 70),
			rgb(130, 232, 130),
			rgb(205, 130, 255),
			rgb(255, 160, 70),
			rgb(96, 205, 255),
			rgb(255, 92, 92),
		}
	do
		k:box(
			color,
			0.24,
			0.72,
			0.24,
			on(i * 47, 1.95 + (i % 3) * 0.4) * at(0, 0, -0.16, 0, 0, i * 50),
			NEON
		)
	end
	k:cyl(WHITE, 0.24, 1.5, at(0, 4, 0, 0, 0, 8))
	k:group(at(-0.2, 5.35, 0, 0, 0, 8), function()
		k:disc(rgb(255, 104, 168), 2, 0.4, at(0, 0, 0))
		k:disc(WHITE, 1.45, 0.48, at(0, 0, 0))
		k:disc(rgb(255, 104, 168), 0.95, 0.56, at(0, 0, 0))
		k:disc(WHITE, 0.45, 0.64, at(0, 0, 0))
	end)
end

-- Ruines : une pierre sculptée, runes qui brillent, mousse et petite pyramide.
LOOKS.ruines = function(k: Kit, c: Color3)
	local rune = rgb(90, 255, 205)
	band(k, dark(c, 0.3), 1.05, 0.34, Sculpt.STONE)
	band(k, dark(c, 0.3), -0.95, 0.34, Sculpt.STONE)
	belt(6, 0.05, function(cf, i)
		if i % 3 == 0 then
			k:box(rune, 0.78, 0.78, 0.2, cf * at(0, 0, 0, 0, 0, 45), NEON)
			k:box(dark(c, 0.3), 0.36, 0.36, 0.28, cf * at(0, 0, 0, 0, 0, 45))
		elseif i % 3 == 1 then
			k:box(rune, 0.2, 1.1, 0.2, cf * at(-0.2, 0, 0), NEON)
			k:box(rune, 0.62, 0.2, 0.19, cf * at(0.12, 0.3, 0), NEON)
			k:box(rune, 0.62, 0.2, 0.19, cf * at(0.12, -0.3, 0), NEON)
		else
			k:disc(rune, 0.9, 0.2, cf, NEON)
			k:disc(dark(c, 0.3), 0.55, 0.28, cf)
		end
	end)
	belt(5, -2, function(cf, i)
		k:oval(if i % 2 == 0 then LEAF else dark(LEAF, 0.2), 1.7, 1 + (i % 2) * 0.4, 0.36, cf)
	end, 30)
	k:oval(LEAF, 1.8, 0.9, 0.36, on(40, 1.75))
	for i, w in { 2.3, 1.7, 1.1, 0.55 } do
		k:box(
			if i % 2 == 0 then light(c, 0.25) else GOLD,
			w,
			0.45,
			w,
			at(0, 2.95 + i * 0.43, 0),
			Sculpt.STONE
		)
	end
end

-- Cendres : des plaques de charbon sur un cœur de braise, et trois volutes de fumée.
LOOKS.cendres = function(k: Kit, _c: Color3)
	local coal = rgb(66, 58, 68)
	for row, y in { -2, -0.85, 0.35, 1.5 } do
		belt(if row == 4 then 5 else 7, y, function(cf, i)
			k:box(
				if (i + row) % 3 == 0 then light(coal, 0.12) else coal,
				if row == 4 then 1.7 else 1.95,
				0.92,
				0.36,
				cf * at(0, 0, -0.02, 0, 0, (i % 3 - 1) * 9),
				Sculpt.STONE
			)
		end, row * 26)
	end
	k:oval(rgb(255, 205, 90), 1.7, 0.7, 1.7, at(0, 3.25, 0), NEON)
	k:oval(coal, 2.3, 0.62, 2.3, at(0, 3, 0), Sculpt.STONE)
	for i, p in { { 0.1, 4, 1.25 }, { -0.35, 4.85, 1 }, { 0.2, 5.55, 0.72 } } do
		k:ball(rgb(168 + i * 16, 162 + i * 16, 172 + i * 16), p[3], at(p[1], p[2], 0))
	end
end

-- Volcan : écailles et cornes de dragon, avec une crête de flammes.
LOOKS.volcan = function(k: Kit, c: Color3)
	for row, y in { -1.95, -0.85, 0.3 } do
		belt(7, y, function(cf, i)
			k:oval(
				if (i + row) % 2 == 0 then light(c, 0.22) else dark(c, 0.2),
				1.95,
				1.5,
				0.42,
				cf * at(0, 0, -0.02, 10, 0, 0)
			)
		end, row * 25.7)
	end
	band(k, rgb(255, 205, 80), 1.32, 0.3, NEON)
	local bone = rgb(255, 238, 205)
	for _, side in { -1, 1 } do
		k:tube(
			{ bone, light(bone, 0.4) },
			{ 0.52, 0.42, 0.3, 0.17 },
			2.6,
			55,
			at(side * 1.35, 2.35, 0, 0, side * 90, 0) * at(0, 0, 0, 34, 0, 0)
		)
	end
	k:flame(2.5, at(0, 2.95, 0))
	belt(2, 1.95, function(cf)
		k:box(rgb(255, 205, 80), 0.24, 0.95, 0.2, cf * at(0, 0, 0, 0, 0, 20), NEON)
	end)
end

-- Étoiles : la nuit, des étoiles, une lune et un ruban doré.
LOOKS.etoiles = function(k: Kit, c: Color3)
	local night = dark(c, 0.45)
	k:oval(night, 5.62, 3.6, 5.62, at(0, -1.62, 0))
	band(k, GOLD, -0.45, 0.4, METAL, 0.3)
	belt(5, 0.75, function(cf, i)
		if i % 2 == 0 then
			k:star(rgb(255, 238, 125), 1.45, 0.24, cf * at(0, 0, -0.04, 0, 0, i * 13), NEON)
		else
			k:gem(WHITE, 0.6, cf)
		end
	end)
	belt(6, -1.65, function(cf, i)
		k:ball(
			if i % 2 == 0 then WHITE else rgb(170, 215, 255),
			0.34 + (i % 3) * 0.12,
			cf * at(0, (i % 3) * 0.5 - 0.4, 0.02),
			NEON
		)
	end, 12)
	-- Croissant de lune : une ronde claire, une ronde couleur nuit qui la mange.
	k:cyl(GOLD, 1.1, 0.34, at(0, 3.42, 0), METAL)
	for i = -3, 3 do
		k:ball(
			rgb(255, 240, 150),
			0.72 - math.abs(i) * 0.12,
			at(0, 4.55, 0, 0, 0, 90 + i * 31) * at(0, 0.88, 0),
			NEON
		)
	end
	k:star(rgb(255, 250, 215), 0.85, 0.2, at(-0.25, 4.6, 0), NEON)
end

-- Jungle : taches de léopard, oreilles rondes et plumet de palmes.
LOOKS.jungle = function(k: Kit, c: Color3)
	local brown = rgb(110, 66, 36)
	belt(5, 0.6, function(cf, i)
		spot(k, brown, 1.35, cf * at(0, (i % 2) * 0.5, 0))
		spot(k, dark(c, 0.12), 0.72, cf * at(0.06, (i % 2) * 0.5, -0.12))
	end)
	belt(6, -1.15, function(cf, i)
		spot(k, brown, 1.1 + (i % 2) * 0.4, cf * at(0, (i % 2) * 0.4, 0))
		if i % 2 == 0 then
			spot(k, dark(c, 0.12), 0.5, cf * at(0, 0, -0.12))
		end
	end, 20)
	for _, side in { -1, 1 } do
		k:oval(c, 1.5, 1.5, 0.7, at(side * 1.75, 2.75, 0, 0, 0, side * -30))
		k:oval(rgb(255, 205, 190), 0.9, 0.9, 0.6, at(side * 1.78, 2.75, -0.12, 0, 0, side * -30))
	end
	around(7, 0.1, 3.3, function(cf, i)
		k:oval(
			if i % 2 == 0 then LEAF else dark(LEAF, 0.2),
			0.95,
			0.24,
			2.6,
			cf * at(0, 0.2 + (i % 2) * 0.3, -1.05, if i % 2 == 0 then 18 else 42, 0, 0)
		)
	end)
	k:bloom(rgb(255, 95, 130), 1.4, at(0, 3.85, 0))
	belt(9, -2.5, function(cf, i)
		k:oval(
			if i % 2 == 0 then LEAF else dark(LEAF, 0.2),
			1.1,
			1.5,
			0.3,
			cf * at(0, 0.1, -0.05, 0, 0, (i % 3 - 1) * 14)
		)
	end)
end

-- Récif : écailles de poisson, nageoires, corail et bulles.
LOOKS.recif = function(k: Kit, c: Color3)
	for row, y in { -2, -1.1, -0.2 } do
		belt(9, y, function(cf, i)
			k:oval(
				if row == 2
					then rgb(120, 225, 235)
					else (if i % 2 == 0 then light(c, 0.35) else light(c, 0.12)),
				1.8,
				1.35,
				0.3,
				cf * at(0, 0, -0.02, 8, 0, 0)
			)
		end, row * 20)
	end
	for _, side in { -1, 1 } do
		for i = -1, 1 do
			k:oval(
				if i == 0 then rgb(120, 225, 235) else rgb(255, 205, 110),
				1.7,
				0.62,
				0.26,
				at(side * 2.7, 0.2, 0.15)
					* at(0, 0, 0, 0, side * -18, i * 24 * side)
					* at(side * 0.7, 0, i * 0.05)
			)
		end
	end
	local coral = rgb(255, 98, 122)
	k:tube({ coral }, { 0.36, 0.32, 0.27 }, 2, 0, at(0, 3.05, 0))
	for i = 0, 3 do
		local tip = k:tube(
			{ coral },
			{ 0.26, 0.22 },
			1.15,
			35,
			at(0, 3.55 + (i % 2) * 0.5, 0, 0, i * 90 + 30, 0) * at(0, 0, 0, 38, 0, 0)
		)
		k:ball(rgb(255, 215, 220), 0.5, tip)
	end
	for _, p in { { 50, 1.3, 0.6 }, { 170, 1.6, 0.45 }, { 290, 1.2, 0.7 }, { 10, 1.9, 0.38 } } do
		k:ball(
			rgb(210, 245, 255),
			p[3],
			on(p[1], p[2]) * at(0, 0, -0.2),
			{ glass = true, alpha = 0.25, shine = 0.3 }
		)
	end
end

-- Arc-en-ciel : bandes de toutes les couleurs entre deux nuages.
LOOKS.arcenciel = function(k: Kit, _c: Color3)
	local colors = {
		rgb(255, 92, 96),
		rgb(255, 168, 66),
		rgb(255, 232, 84),
		rgb(112, 222, 116),
		rgb(94, 176, 255),
		rgb(178, 118, 255),
	}
	for i, color in colors do
		band(k, color, 1.85 - (i - 1) * 0.6, 0.62, nil, 0.14 + (i % 2) * 0.06)
	end
	belt(9, -2.2, function(cf, i)
		k:ball(rgb(252, 253, 255), 1.7 + (i % 2) * 0.5, cf * at(0, -0.1, 0.35))
	end)
	for _, p in
		{
			{ 0, 3.55, 0, 2 },
			{ -1.05, 3.2, 0, 1.4 },
			{ 1.05, 3.2, 0, 1.4 },
			{ 0, 3.2, 0.9, 1.3 },
			{ 0, 3.2, -0.9, 1.3 },
		}
	do
		k:ball(rgb(252, 253, 255), p[4], at(p[1], p[2], p[3]))
	end
	k:star(rgb(255, 230, 95), 1.6, 0.4, at(0, 5.2, 0, 0, 0, 10), NEON)
end

-- Néon : un œuf robot, plaques sombres, circuits et visage d'écran.
LOOKS.neon = function(k: Kit, _c: Color3)
	local shell = rgb(52, 46, 84)
	local cyan, pink = rgb(0, 255, 225), rgb(255, 60, 200)
	k:oval(shell, 5.32, 6.86, 5.32, at(0, 0.04, 0))
	k:oval(shell, 5.6, 5.56, 5.6, at(0, -0.6, 0))
	band(k, cyan, -1.35, 0.24, NEON, 0.34)
	band(k, pink, 1.72, 0.24, NEON, 0.34)
	-- Écran devant et derrière.
	for _, turn in { 0, 180 } do
		k:group(on(turn, 0.3) * at(0, 0, -0.05), function()
			k:box(light(shell, 0.2), 3, 1.75, 0.4, at(0, 0, 0))
			k:box(INK, 2.65, 1.4, 0.5, at(0, 0, 0))
			for _, side in { -1, 1 } do
				k:box(cyan, 0.38, 0.62, 0.12, at(side * 0.68, 0.18, -0.25), NEON)
				k:box(cyan, 0.24, 0.2, 0.12, at(side * 0.34, -0.36, -0.25), NEON)
			end
			k:box(cyan, 0.5, 0.18, 0.12, at(0, -0.46, -0.25), NEON)
		end)
	end
	for _, turn in { 90, 270 } do
		k:disc(light(shell, 0.25), 1.5, 0.5, on(turn, 0.2))
		k:disc(pink, 0.95, 0.62, on(turn, 0.2), NEON)
		k:box(cyan, 0.16, 1, 0.16, on(turn, -0.75) * at(0, 0, -0.1), NEON)
	end
	belt(6, -2, function(cf, i)
		k:box(if i % 2 == 0 then pink else cyan, 0.7, 0.2, 0.2, cf * at(0, 0, -0.08), NEON)
	end)
	for _, side in { -1, 1 } do
		k:cyl(rgb(190, 192, 215), 0.18, 1.7, at(side * 0.75, 3.9, 0, 0, 0, side * -18), METAL)
		k:ball(if side < 0 then cyan else pink, 0.62, at(side * 1.02, 4.75, 0), NEON)
	end
end

-- Galaxie : nébuleuses, étoiles, un double anneau et ses petites planètes.
LOOKS.galaxie = function(k: Kit, c: Color3)
	belt(5, -0.9, function(cf, i)
		k:oval(
			if i % 2 == 0 then rgb(235, 110, 235) else rgb(90, 130, 255),
			2.3,
			1,
			0.3,
			cf * at(0, (i % 3) * 0.7 - 0.2, 0.02, 0, 0, 24)
		)
	end)
	for i = 1, 11 do
		k:ball(
			if i % 3 == 0 then rgb(255, 235, 140) else WHITE,
			0.22 + (i % 3) * 0.13,
			on(i * 137.5, math.sin(i * 1.7) * 2.3),
			NEON
		)
	end
	k:group(at(0, -0.1, 0, 17, 0, 9), function()
		k:cyl(rgb(200, 150, 255), 8.7, 0.12, at(0, 0, 0), { neon = true, alpha = 0.35 })
		k:cyl(rgb(255, 200, 120), 7.6, 0.24, at(0, 0, 0))
		k:cyl(c, 6.6, 0.36, at(0, 0, 0))
		k:ball(rgb(120, 230, 255), 0.95, at(0, 0, 0, 0, 40, 0) * at(0, 0.1, -4.1))
		k:ball(rgb(255, 130, 120), 0.7, at(0, 0, 0, 0, 190, 0) * at(0, 0.1, -4.2))
		k:ball(rgb(255, 235, 150), 0.55, at(0, 0, 0, 0, 290, 0) * at(0, 0.1, -4), NEON)
	end)
	k:cyl(dark(c, 0.4), 1.4, 0.4, at(0, 3.35, 0))
	k:star(rgb(255, 238, 150), 1.7, 0.4, at(0, 4.35, 0, 0, 0, 8), NEON)
end

-- Levy (admins) : damier et couronne du roi.
LOOKS.levy = function(k: Kit, _c: Color3)
	for row = 0, 3 do
		belt(12, 1.5 - row * 1.05, function(cf, i)
			k:box(
				if (i + row) % 2 == 0 then rgb(34, 32, 40) else WHITE,
				1.45 - math.abs(row - 1.6) * 0.12,
				1.02,
				0.24,
				cf
			)
		end)
	end
	k:cyl(rgb(34, 32, 40), 1.9, 0.5, at(0, 3.35, 0))
	k:cyl(GOLD, 2, 0.2, at(0, 3.2, 0), METAL)
	k:box(GOLD, 0.4, 1.5, 0.4, at(0, 4.3, 0), METAL)
	k:box(GOLD, 1.15, 0.4, 0.46, at(0, 4.45, 0), METAL)
end

-- Ciel (VIP) : ailes, auréole, col de nuages et étoiles d'or.
LOOKS.celeste = function(k: Kit, _c: Color3)
	wings(k, WHITE, rgb(255, 226, 140), 1)
	k:ring(
		{ rgb(255, 236, 130), rgb(255, 247, 185) },
		1.45,
		0.34,
		0.32,
		12,
		at(0, 4.5, 0, 8, 0, 6),
		NEON
	)
	belt(9, -2.25, function(cf, i)
		k:ball(rgb(255, 253, 248), 1.55 + (i % 2) * 0.45, cf * at(0, -0.1, 0.35))
	end)
	band(k, WHITE, 0.9, 0.42)
	belt(6, 0.9, function(cf, i)
		if i % 2 == 0 then
			k:star(rgb(255, 214, 90), 1.35, 0.36, cf * at(0, 0, -0.05), METAL)
		else
			k:gem(rgb(130, 215, 255), 0.75, cf * at(0, 0, -0.02))
		end
	end)
end

-- Small Robux Egg : ruban d'or, gemmes bleues et une grosse pièce sur le dessus.
LOOKS.robuxSmall = function(k: Kit, c: Color3)
	band(k, GOLD, 0.2, 0.75, METAL, 0.3)
	band(k, light(GOLD, 0.45), 0.2, 0.28, METAL, 0.42)
	for _, y in { 1.15, 1.95, 2.65, -0.7, -1.6 } do
		belt(4, y, function(cf)
			k:box(GOLD, 0.62, if y > 2 then 1 else 0.95, 0.24, cf * at(0, 0, 0.02), METAL)
		end)
	end
	belt(4, 0.2, function(cf)
		k:gem(WHITE, 1.25, cf * at(0, 0, -0.12))
	end)
	belt(8, -1.7, function(cf, i)
		k:gem(if i % 2 == 0 then light(c, 0.45) else GOLD, 0.6, cf)
	end, 22)
	k:cyl(GOLD, 1.5, 0.4, at(0, 3.4, 0), METAL)
	k:disc(GOLD, 2.3, 0.45, at(0, 4.7, 0), METAL)
	k:disc(light(GOLD, 0.4), 1.7, 0.55, at(0, 4.7, 0), METAL)
	k:star(rgb(235, 160, 30), 1.15, 0.62, at(0, 4.68, 0), METAL)
end

-- Big Robux Egg : le plus précieux. Ailes d'or, spirale de perles et couronne violette (en or,
-- elle disparaissait sur cet œuf doré).
LOOKS.robuxBig = function(k: Kit, c: Color3)
	local royal = rgb(150, 62, 232)
	wings(k, light(c, 0.5), WHITE, 1.05)
	for i = 0, 21 do
		local t = i / 21
		k:ball(
			if i % 4 == 0 then rgb(255, 110, 200) else WHITE,
			0.62,
			on(t * 760, 1.7 - t * 4),
			if i % 4 == 0 then NEON else METAL
		)
	end
	k:cyl(royal, 3, 0.95, at(0, 3.05, 0), METAL)
	k:cyl(GOLD, 3.2, 0.3, at(0, 2.68, 0), METAL)
	k:oval(rgb(255, 95, 140), 2.5, 1.5, 2.5, at(0, 3.5, 0))
	around(6, 1.42, 3.35, function(cf, i)
		k:tri(royal, 1.15, 1.7, 0.32, cf, METAL)
		k:ball(
			if i % 2 == 0 then rgb(255, 205, 60) else rgb(100, 215, 255),
			0.5,
			cf * at(0, 1.8, 0),
			NEON
		)
		k:gem(
			if i % 2 == 0 then rgb(100, 215, 255) else rgb(255, 90, 130),
			0.5,
			cf * at(0, -0.2, -0.1)
		)
	end)
end

-- Construit la décoration de l'œuf `eggId` dans `parent`.
-- center = centre de l'œuf ; a = demi-largeur (la demi-hauteur suit, voir A et B).
function EggLooks.decorate(
	eggId: string,
	color: Color3,
	center: CFrame,
	a: number,
	parent: Instance
)
	local k = Sculpt.new(parent, center, a / A, { shine = 0.06, shadows = false })
	k:oval(color, BELLY_A * 2, BELLY_B * 2, BELLY_A * 2, at(0, BELLY_Y, 0), { shine = 0.18 })
	local look = LOOKS[eggId] or LOOKS.prairie
	look(k, color)
end

-- Hauteur du chapeau au-dessus du centre de l'œuf, pour poser le panneau plus haut que lui.
-- half = demi-hauteur de l'œuf.
local TOPS: { [string]: number } = {
	prairie = 4.8,
	foret = 4.6,
	plage = 4.8,
	desert = 5.2,
	canyon = 4.7,
	neige = 4.9,
	glacier = 5.4,
	marais = 4.1,
	champignons = 4.3,
	cristaux = 5.7,
	bonbons = 6.5,
	ruines = 4.9,
	cendres = 6,
	volcan = 5.4,
	etoiles = 5.7,
	jungle = 4.7,
	recif = 5.3,
	arcenciel = 6,
	neon = 5.1,
	galaxie = 5.2,
	levy = 5.1,
	celeste = 5,
	robuxSmall = 5.9,
	robuxBig = 5.4,
}

function EggLooks.top(eggId: string, half: number): number
	return (TOPS[eggId] or B) * half / B
end

-- Socle de l'œuf (EggSystem) : marche ronde, gemmes tout autour et coupe de pétales où l'œuf
-- est posé. ground = centre du socle au sol ; s = taille de l'œuf (1 par défaut).
function EggLooks.pedestal(color: Color3, ground: CFrame, s: number, parent: Instance)
	local k = Sculpt.new(parent, ground, 1, { shine = 0.06, shadows = false })
	k:cyl(light(color, 0.35), 10.6 * s, 0.6, at(0, 0.3, 0), { solid = true })
	around(8, 4.5 * s, 1.18, function(cf, i)
		k:gem(if i % 2 == 0 then color else light(color, 0.55), 0.95, cf)
	end, 22.5)
	around(10, 3.2 * s, 2.45, function(cf, i)
		k:oval(
			if i % 2 == 0 then light(color, 0.55) else light(color, 0.18),
			2.1 * s,
			0.42,
			2 * s,
			cf * at(0, 0.1, 0, 24, 0, 0)
		)
	end)
	k:cyl(light(color, 0.75), 5.6 * s, 0.4, at(0, 2.3, 0))
end

return EggLooks
