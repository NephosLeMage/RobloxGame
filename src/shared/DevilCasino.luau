--!strict
-- Le bâtiment du skin Devil Jackpot (id "inferno"), refait le 24/12 avec l'image envoyée par
-- Nephos comme inspiration, sans la copier (« Oui pas de soucis pour le casino, le copie pas
-- mais inspire-toi en »). C'est le seul skin qui garde du casino : dés, jetons, cartes,
-- machines à sous et roulette.
--
-- L'idée est à nous : le casino EST une tête de diable. Les fenêtres vert acide sont ses yeux,
-- un pique est son nez, l'enseigne à ampoules et ses crocs sont sa bouche, un tapis magenta sort
-- comme une langue, et ses cornes dépassent du toit entre deux tours à flèche rouge.
-- On prend seulement l'ambiance (briques violettes, or, ampoules jaunes, vert acide, magenta).
-- Ne PAS ajouter : enseigne en éclairs, porte ronde à pois, bande en zigzag au-dessus de la
-- porte, murs tordus, ni le nom BRULO. La plaque de crédit reste sur le côté droit.
--
-- Même repère et mêmes murs que HouseModels : les établis et la porte ne bougent pas.

local Sculpt = require(script.Parent:WaitForChild("Sculpt"))
local HouseModels = require(script.Parent:WaitForChild("HouseModels"))

local DevilCasino = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look
type House = HouseModels.House

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, GOLD = Sculpt.WHITE, Sculpt.GOLD
local NEON, METAL, WOOD = Sculpt.NEON, Sculpt.METAL, Sculpt.WOOD
local BRASS: Look = { mat = Enum.Material.Foil, shine = 0.1 }
local BRASS_HARD: Look = { mat = Enum.Material.Foil, shine = 0.1, solid = true }
local HARD: Look = { solid = true }
local SMOOTH: Look = { smooth = true, shadow = false }
local FABRIC: Look = { mat = Enum.Material.Fabric }

local BRICK = rgb(92, 42, 134)
local MORTAR = rgb(70, 28, 106)
local OUTLINE = rgb(30, 13, 42) -- gros traits sombres, comme dans un dessin animé
local ACID = rgb(150, 255, 80)
local MAGENTA = rgb(238, 44, 156)
local RED = rgb(218, 28, 58)
local YELLOW = rgb(255, 224, 92)
local TOOTH = rgb(255, 250, 236)
local BONE = rgb(250, 240, 214)

local HALF = 15
local FRONT, BACK = -1, 19
local WALL = 11
local TOP = 1 + WALL
local MID = (FRONT + BACK) / 2
local DOOR = 6
local ROOF = TOP + 1.2 -- dessus du toit plat

-- Couleurs du terrain et de la tour.
DevilCasino.Colors = {
	wall = BRICK,
	wallMaterial = Enum.Material.Brick,
	roof = RED,
	accent = MAGENTA,
	window = ACID,
	edge = rgb(58, 22, 88),
	top = rgb(150, 34, 116),
}

------------------------------------------------------------------------
-- Objets de casino
------------------------------------------------------------------------

-- Les quatre couleurs des cartes, vues de face (vers -Z) : diamond, heart, spade ou club.
local function suit(k: Kit, kind: string, s: number, color: Color3, cf: CFrame, look: Look?)
	local l: Look = look or NEON
	local function heart(frame: CFrame)
		local a = s * 0.56
		local e = a / (2 * math.sqrt(2))
		k:box(color, a, a, 0.3, frame * at(0, 0, 0, 0, 0, 45), l)
		k:disc(color, a, 0.36, frame * at(-e, e, 0), l)
		k:disc(color, a, 0.42, frame * at(e, e, 0), l)
	end
	if kind == "diamond" then
		k:box(color, s * 0.64, s * 0.64, 0.3, cf * at(0, 0, 0, 0, 0, 45), l)
	elseif kind == "heart" then
		heart(cf * at(0, -s * 0.06, 0))
	else
		if kind == "spade" then
			heart(cf * at(0, s * 0.08, 0, 0, 0, 180))
		else
			for i, spot in { { 0, 0.22 }, { -0.23, -0.1 }, { 0.23, -0.1 } } do
				k:disc(color, s * 0.44, 0.24 + i * 0.06, cf * at(spot[1] * s, spot[2] * s, 0), l)
			end
		end
		k:tri(color, s * 0.36, s * 0.52, 0.24, cf * at(0, -s * 0.5, 0), l)
	end
end

-- Un dé aux bords adoucis, posé sur cf (milieu du dessous).
local function die(k: Kit, s: number, cf: CFrame, color: Color3, dot: Color3)
	k:group(cf * at(0, s / 2, 0), function()
		local soft = s * 0.86
		local look: Look = { solid = true, shine = 0.1, smooth = true }
		k:box(color, s, soft, soft, at(0, 0, 0), look)
		k:box(color, soft, s, soft, at(0, 0, 0), look)
		k:box(color, soft, soft, s, at(0, 0, 0), look)
		local far = s * 0.25
		for _, face in
			{
				{ turn = at(0, 0, 0, 90, 0, 0), dots = { { -1, -1 }, { 0, 0 }, { 1, 1 } } },
				{ turn = at(0, 0, 0), dots = { { -1, 1 }, { 1, -1 } } },
				{ turn = at(0, 0, 0, 0, 90, 0), dots = { { 0, 0 } } },
				{ turn = at(0, 0, 0, 0, -90, 0), dots = { { -1, 1 }, { 1, -1 } } },
			}
		do
			for _, spot in face.dots do
				k:disc(
					dot,
					s * 0.22,
					0.2,
					face.turn * at(spot[1] * far, spot[2] * far, -s / 2),
					SMOOTH
				)
			end
		end
	end)
end

-- Un jeton couché, avec ses bandes blanches sur le bord. cf = son milieu.
local function chip(k: Kit, color: Color3, d: number, h: number, cf: CFrame, top: boolean?)
	k:cyl(color, d, h, cf, { solid = true, shine = 0.1 })
	k:box(WHITE, d * 0.17, h * 0.8, d + 0.12, cf)
	k:box(WHITE, d + 0.12, h * 0.84, d * 0.17, cf)
	if top then
		k:cyl(WHITE, d * 0.66, h + 0.1, cf)
		k:cyl(color, d * 0.52, h + 0.18, cf)
	end
end

-- Machine à sous à tête ronde et petites cornes. cf = au sol, l'écran regarde vers -Z.
local function slotMachine(k: Kit, cf: CFrame, color: Color3)
	k:group(cf, function()
		k:box(GOLD, 2.9, 0.4, 2.3, at(0, 0.2, 0), BRASS_HARD)
		k:box(
			color,
			2.6,
			3.3,
			2,
			at(0, 2, 0),
			{ solid = true, shine = 0.08, name = "MachineASous" }
		)
		k:disc(GOLD, 2.96, 1.5, at(0, 3.62, 0), BRASS)
		k:disc(light(color, 0.12), 2.58, 1.94, at(0, 3.62, 0), { shine = 0.08 })
		suit(k, "diamond", 0.9, YELLOW, at(0, 4.2, -1), NEON)
		for _, side in { -1, 1 } do
			k:tri(TOOTH, 0.6, 1, 0.5, at(side * 1.1, 4.6, 0, 0, 0, side * -28), SMOOTH)
		end
		-- Écran et ses trois images.
		k:box(GOLD, 2.3, 1.3, 0.24, at(0, 2.9, -1), BRASS)
		k:box(ACID, 2.02, 1.02, 0.2, at(0, 2.9, -1.08), { neon = true, name = "Ecran" })
		for i = -1, 1 do
			suit(
				k,
				"diamond",
				0.72,
				if i == 0 then OUTLINE else RED,
				at(i * 0.64, 2.9, -1.1),
				SMOOTH
			)
		end
		-- Tablette, bac à pièces et levier.
		k:box(dark(color, 0.45), 2.5, 0.3, 1, at(0, 1.86, -1.2, 14, 0, 0))
		k:box(GOLD, 1.5, 0.5, 0.6, at(0, 0.86, -1.16), BRASS)
		k:cyl(rgb(220, 224, 234), 0.24, 1.8, at(1.52, 3.2, 0), METAL)
		k:ball(RED, 0.7, at(1.52, 4.2, 0), { shine = 0.15 })
	end)
end

-- Une carte à jouer debout, base en cf.
local function card(k: Kit, kind: string, cf: CFrame)
	k:group(cf * at(0, 3.4, 0), function()
		k:box(GOLD, 5, 7.1, 0.4, at(0, 0, 0), BRASS)
		k:box(TOOTH, 4.6, 6.7, 0.5, at(0, 0, 0), SMOOTH)
		local color = if kind == "heart" then RED else OUTLINE
		suit(k, kind, 3, color, at(0, 0, -0.3), SMOOTH)
		suit(k, kind, 0.9, color, at(1.7, 2.6, -0.3), SMOOTH)
		suit(k, kind, 0.9, color, at(-1.7, -2.6, -0.3, 0, 0, 180), SMOOTH)
	end)
end

------------------------------------------------------------------------
-- Le bâtiment
------------------------------------------------------------------------

-- Quelques briques plus claires qui dépassent du mur (repère du mur, dehors vers -Z).
local function bricks(k: Kit, spots: { { number } }, cf: CFrame)
	for i, spot in spots do
		k:box(
			if i % 3 == 0
				then light(BRICK, 0.16)
				elseif i % 3 == 1 then MORTAR
				else light(BRICK, 0.07),
			2.1,
			0.85,
			0.24,
			cf * at(spot[1], spot[2], -0.02),
			SMOOTH
		)
	end
end

-- Fenêtre en arc, allumée en vert acide. cf = milieu, dehors vers -Z.
local function window(k: Kit, w: number, h: number, cf: CFrame)
	k:group(cf, function()
		for i, spec in { { OUTLINE, 1.1, 0.3 }, { GOLD, 0.6, 0.42 }, { ACID, 0, 0.54 } } do
			local color, more, t = spec[1] :: Color3, spec[2] :: number, spec[3] :: number
			local look: Look = if i == 3 then NEON elseif i == 2 then BRASS else SMOOTH
			k:box(color, w + more, h + more / 2, t, at(0, -more / 4, 0), look)
			k:disc(color, w + more, t + 0.02, at(0, h / 2, 0), look)
		end
		k:box(OUTLINE, 0.3, h + w / 2, 0.66, at(0, w / 4, 0), SMOOTH)
		k:box(OUTLINE, w, 0.3, 0.64, at(0, h * 0.18, 0), SMOOTH)
	end)
end

-- Murs du bas : mêmes murs et même porte que la maison, en briques à gros traits sombres.
local function walls(k: Kit, full: boolean)
	local brick: Look = { solid = true, mat = Enum.Material.Brick }
	local y = 1 + WALL / 2
	local depth = BACK - FRONT
	k:box(BRICK, HALF * 2, WALL, 1.2, at(0, y, BACK), brick)
	for _, side in { -1, 1 } do
		local x = side * (DOOR + HALF) / 2
		k:box(BRICK, 1.2, WALL, depth, at(side * HALF, y, MID), brick)
		k:box(BRICK, HALF - DOOR, WALL, 1.2, at(x, y, FRONT), brick)
		-- Soubassement sombre et rang de losanges dorés.
		k:box(OUTLINE, 1.9, 1.9, depth, at(side * HALF, 1.9, MID), HARD)
		k:box(OUTLINE, HALF - DOOR, 1.9, 1.9, at(x, 1.88, FRONT), HARD)
		for i = -1, 1 do
			k:box(
				GOLD,
				0.95,
				0.95,
				0.3,
				at(side * 10 + i * 2.1, 1.95, FRONT - 0.95, 0, 0, 45),
				BRASS
			)
		end
		-- Montants de la porte.
		k:box(OUTLINE, 1.5, 8.6, 1.9, at(side * (DOOR - 0.2), 5.2, FRONT), HARD)
		k:box(GOLD, 0.5, 8.2, 2.1, at(side * (DOOR - 0.75), 5.1, FRONT), BRASS)
		k:box(OUTLINE, 2, WALL, 2, at(side * HALF, y, BACK), HARD)
		window(k, 3, 2.6, at(side * 10.2, 5.4, FRONT - 0.7))
		suit(k, "diamond", 1.5, MAGENTA, at(side * 10.2, 10, FRONT - 0.75))
	end
	k:box(OUTLINE, HALF * 2, 1.9, 1.9, at(0, 1.88, BACK), HARD)
	k:box(BRICK, DOOR * 2, 3, 1.2, at(0, 10.5, FRONT), brick)
	k:box(OUTLINE, DOOR * 2, 0.7, 1.5, at(0, 9.28, FRONT), HARD)
	-- Toit plat, avec un parapet à créneaux.
	k:box(OUTLINE, HALF * 2 + 1.6, 1.2, depth + 1.6, at(0, TOP + 0.6, MID), HARD)
	k:box(GOLD, HALF * 2 + 1.9, 0.4, depth + 1.9, at(0, TOP + 0.45, MID), BRASS)
	for _, side in { -1, 1 } do
		k:box(BRICK, 1, 1.6, depth - 2, at(side * HALF, ROOF + 0.8, MID + 1), brick)
		for i = 0, 2 do
			k:box(BRICK, 1.2, 1.1, 2.6, at(side * HALF, ROOF + 2.1, 5.4 + i * 5.4), brick)
		end
	end
	if full then
		k:box(BRICK, HALF * 2 - 1, 1.6, 1, at(0, ROOF + 0.8, BACK), brick)
		for i = -2, 2 do
			k:box(BRICK, 2.8, 1.1, 1.2, at(i * 5.6, ROOF + 2.1, BACK), brick)
		end
		for _, side in { -1, 1 } do
			local face = at(side * (HALF + 0.6), 0, MID, 0, -side * 90, 0)
			window(k, 3, 3, face * at(-4.6, 6.4, -0.1))
			bricks(k, {
				{ -8.2, 9.6 },
				{ -0.6, 10.3 },
				{ 1.7, 4.4 },
				{ -7.8, 4.1 },
				{ 0.4, 7.2 },
				{ 7.6, 10 },
				{ 8, 6.8 },
				{ 4.4, 9.4 },
			}, face)
			-- Bande magenta en haut et en bas du mur.
			for _, y2 in { 3.05, 11.4 } do
				k:box(MAGENTA, depth - 3, 0.35, 0.3, face * at(0, y2, -0.1), NEON)
			end
		end
		k:box(MAGENTA, HALF * 2 - 3, 0.35, 0.3, at(0, 11.4, BACK + 0.7), NEON)
	end
	bricks(k, { { 7.6, 9.4 }, { 12.8, 8.4 }, { 7.9, 3.6 }, { 13, 4.2 } }, at(0, 0, FRONT - 0.6))
	bricks(
		k,
		{ { -7.7, 8.2 }, { -12.9, 9.5 }, { -7.8, 4.4 }, { -12.6, 3.7 } },
		at(0, 0, FRONT - 0.6)
	)
end

-- La tête : un grand bloc de briques en façade, les yeux, le nez, le front et les cornes.
local function head(k: Kit, full: boolean): Part
	local brick: Look = { solid = true, mat = Enum.Material.Brick }
	local face = FRONT - 1.2
	local z, depth = FRONT + 2.4, 7.2
	k:box(OUTLINE, 24.8, 0.9, depth + 0.6, at(0, 13.3, z), HARD)
	k:box(BRICK, 23.6, 10, depth, at(0, 18.2, z), brick)
	k:box(BRICK, 18, 2.6, depth - 0.6, at(0, 24.2, z), brick)
	k:box(OUTLINE, 24.8, 0.9, depth + 0.6, at(0, 23.2, z), HARD)
	k:box(OUTLINE, 19, 0.9, depth, at(0, 25.7, z), HARD)
	k:box(GOLD, 25.2, 0.35, depth + 1, at(0, 23.2, z), BRASS)
	k:box(GOLD, 19.4, 0.35, depth + 0.4, at(0, 25.7, z), BRASS)
	for _, side in { -1, 1 } do
		k:box(OUTLINE, 0.9, 9.4, depth + 0.4, at(side * 11.9, 18.2, z), HARD)
		bricks(k, {
			{ side * 10.2, 22.2 },
			{ side * 1.6, 21.9 },
			{ side * 10, 16.4 },
			{ side * 8.9, 14.6 },
			{ side * 7.6, 24.3 },
			{ side * 2.4, 24.6 },
		}, at(0, 0, face))
		-- L'œil : un ovale vert acide, une pupille fendue et une paupière en colère.
		k:group(at(side * 6.2, 19.6, face - 0.2), function()
			k:oval(OUTLINE, 7.6, 6, 1, at(0, 0, 0.1), SMOOTH)
			k:oval(GOLD, 6.9, 5.3, 1.2, at(0, 0, 0), SMOOTH)
			k:oval(ACID, 6, 4.5, 1.4, at(0, 0, -0.1), NEON)
			k:oval(light(ACID, 0.55), 3.4, 3.6, 1.5, at(-side * 0.5, -0.1, -0.2), NEON)
			k:oval(OUTLINE, 1, 3.4, 1.4, at(-side * 0.5, -0.1, -0.45), SMOOTH)
			k:ball(WHITE, 0.7, at(-side * 0.5 + 0.9, 0.9, -0.9), NEON)
			k:box(OUTLINE, 8.4, 1.7, 1.8, at(0, 2.5, -0.5, 0, 0, side * 17), SMOOTH)
			k:box(RED, 7.8, 0.7, 1.9, at(side * 0.1, 2.75, -0.55, 0, 0, side * 17), SMOOTH)
		end)
		-- Corne : elle part vers l'extérieur puis remonte, avec deux bagues dorées.
		k:tube(
			{ BONE, dark(BONE, 0.16) },
			{ 1.9, 1.75, 1.5, 1.25, 0.95, 0.62, 0.34 },
			11.5,
			-74,
			at(side * 8.6, 23.6, z, 0, side * 90, 0) * at(0, 0, 0, 62, 0, 0),
			{ smooth = true }
		)
		k:group(at(side * 8.6, 23.6, z, 0, side * 90, 0) * at(0, 0, 0, 62, 0, 0), function()
			k:cyl(GOLD, 4.1, 0.8, at(0, 1.5, 0), BRASS)
			k:cyl(OUTLINE, 4.3, 0.4, at(0, 0.7, 0), SMOOTH)
		end)
	end
	-- Le nez : un pique.
	suit(k, "spade", 2.4, RED, at(0, 18.5, face - 0.2), { shine = 0.1, smooth = true })

	-- Trois rouleaux « 7 » sur le front, sous un arc d'ampoules.
	k:box(OUTLINE, 11.4, 5, 2.4, at(0, 28.1, z - 1.6), HARD)
	k:disc(OUTLINE, 11.4, 2.36, at(0, 30.2, z - 1.6), SMOOTH)
	k:disc(GOLD, 10.4, 2.56, at(0, 30.2, z - 1.6), BRASS)
	k:disc(RED, 9.4, 2.76, at(0, 30.2, z - 1.6), { shine = 0.08 })
	k:box(GOLD, 10.8, 4.3, 2.7, at(0, 28.1, z - 1.6), BRASS)
	for i = -1, 1 do
		local reel = k:box(TOOTH, 2.9, 3.4, 0.5, at(i * 3.3, 28.1, z - 2.9), {
			smooth = true,
			name = "Rouleau",
		})
		HouseModels.write(reel, "7", RED, rgb(90, 10, 24))
	end
	suit(k, "diamond", 2, YELLOW, at(0, 32.7, z - 3), NEON)
	for i = 0, 6 do
		local a = math.rad(i * 30)
		k:ball(
			if i % 2 == 0 then YELLOW else WHITE,
			0.8,
			at(math.cos(a) * 4.95, 30.4 + math.sin(a) * 4.95, z - 2.9),
			NEON
		)
	end

	-- Panneau du nom, comme une moustache dorée sous le nez.
	k:box(OUTLINE, 13.6, 4.6, 0.5, at(0, 15.6, face - 0.1), SMOOTH)
	k:box(GOLD, 12.9, 4.2, 0.6, at(0, 15.6, face - 0.15), BRASS)
	local plate = k:box(rgb(112, 24, 92), 12, 3.4, 0.7, at(0, 15.6, face - 0.25), {
		name = "Panneau",
		smooth = true,
	})
	if full then
		for _, side in { -1, 1 } do
			window(k, 2.4, 2.4, at(side * 12, 18.4, z + 0.4, 0, -side * 90, 0))
		end
	end
	return plate
end

-- L'entrée : la grande enseigne à ampoules, ses crocs, deux piles de jetons et la langue.
local function mouth(k: Kit): Part
	k:box(OUTLINE, 17.4, 3.9, 4.6, at(0, 11.4, -4), HARD)
	for _, y in { 9.6, 13.2 } do
		k:box(GOLD, 17.8, 0.5, 5, at(0, y, -4), BRASS)
	end
	for i = 0, 8 do
		local x = -8 + i * 2
		k:ball(if i % 2 == 0 then YELLOW else WHITE, 0.8, at(x, 13.2, -6.6), NEON)
		k:ball(if i % 2 == 1 then YELLOW else WHITE, 0.8, at(x, 9.6, -6.6), NEON)
	end
	for _, side in { -1, 1 } do
		k:ball(YELLOW, 0.8, at(side * 8.4, 11.4, -6.4), NEON)
		-- Colonnes : des piles de jetons.
		for i = 0, 7 do
			local tint = ({ RED, rgb(130, 60, 210), rgb(40, 34, 52), MAGENTA })[i % 4 + 1]
			chip(k, tint, 2.3, 1, at(side * 7.4, 1.55 + i * 1.02, -4.8, 0, i * 25, 0))
		end
		k:cyl(GOLD, 2.8, 0.5, at(side * 7.4, 1.25, -4.8), BRASS)
		-- Crocs du bas.
		k:tri(TOOTH, 1.5, 2, 0.6, at(side * 5, 1, -4.8), SMOOTH)
	end
	for i, tooth in { 2.9, 1.7, 1.2, 1.2, 1.7, 2.9 } do
		local x = ({ -5.6, -3.4, -1.3, 1.3, 3.4, 5.6 })[i]
		k:tri(TOOTH, 1.6, tooth, 0.7, at(x, 9.5, -5.6, 0, 0, 180), SMOOTH)
	end
	-- La langue : un tapis magenta au bout arrondi.
	k:box(MAGENTA, 6, 0.22, 11, at(0, 1.18, -6.8), { smooth = true, mat = Enum.Material.Fabric })
	k:cyl(MAGENTA, 6, 0.2, at(0, 1.18, -12.3), { smooth = true, mat = Enum.Material.Fabric })
	k:box(dark(MAGENTA, 0.35), 0.5, 0.28, 11.4, at(0, 1.18, -7.2), SMOOTH)
	-- Grande porte rouge à deux battants, ouverts vers l'extérieur.
	for _, side in { -1, 1 } do
		k:group(at(side * 5.4, 5, -2.9), function()
			k:box(RED, 0.5, 7.7, 2.5, at(0, 0, 0), { shine = 0.1 })
			for _, y in { -3.5, 3.5 } do
				k:box(GOLD, 0.66, 0.4, 2.56, at(0, y, 0), BRASS)
			end
			k:box(GOLD, 0.72, 1.3, 1.3, at(0, 1, 0, 45, 0, 0), NEON)
		end)
	end
	return k:box(OUTLINE, 14.6, 2.7, 0.5, at(0, 11.4, -6.4), {
		name = "Enseigne",
		smooth = true,
	})
end

-- Deux tours rondes aux coins de la façade, avec une flèche rouge.
local function turrets(k: Kit)
	for _, side in { -1, 1 } do
		k:group(at(side * 15.4, 1, FRONT + 0.6), function()
			k:cyl(OUTLINE, 5.8, 1.6, at(0, 0.8, 0), HARD)
			k:cyl(light(BRICK, 0.06), 5, 18, at(0, 9.5, 0), {
				solid = true,
				mat = Enum.Material.Brick,
			})
			for _, y in { 6, 12.4, 18.2 } do
				k:cyl(GOLD, 5.5, 0.5, at(0, y, 0), BRASS)
			end
			k:cyl(OUTLINE, 6, 0.8, at(0, 18.9, 0), HARD)
			for i, y in { 9.2, 15.2 } do
				k:box(OUTLINE, 1.9, 2.9 - i * 0.3, 0.6, at(0, y, -2.4), SMOOTH)
				k:box(ACID, 1.2, 2.2 - i * 0.3, 0.7, at(0, y, -2.44), NEON)
			end
			k:cone(RED, 6.6, 8, at(0, 19.2, 0), 8, { solid = true })
			k:cyl(GOLD, 6.9, 0.4, at(0, 19.4, 0), BRASS)
			k:ball(YELLOW, 1.2, at(0, 27.6, 0), NEON)
		end)
	end
end

-- Sur le toit : deux dés, une pile de jetons, deux cartes géantes et deux feux.
local function rooftop(k: Kit, house: House)
	die(k, 4.6, at(-9.4, ROOF, 11.6, 0, 24, 0), TOOTH, OUTLINE)
	die(k, 3.4, at(-4.6, ROOF, 15, 0, -18, 0), RED, WHITE)
	for i = 0, 3 do
		chip(
			k,
			({ RED, rgb(130, 60, 210), rgb(40, 34, 52), MAGENTA })[i + 1],
			5.2,
			0.95,
			at(9.4 + (i % 2) * 0.3, ROOF + 0.48 + i * 0.97, 14 - (i % 3) * 0.2, 0, i * 28, 0),
			i == 3
		)
	end
	card(k, "spade", at(1.6, ROOF - 0.2, 12, -12, 14, 8))
	card(k, "heart", at(4.8, ROOF - 0.2, 12.8, -12, -10, -10))
	for _, side in { -1, 1 } do
		k:cyl(OUTLINE, 2.8, 0.7, at(side * 12.2, ROOF + 0.35, 8.4))
		k:flame(4.4, at(side * 12.2, ROOF + 0.6, 8.4), nil, YELLOW)
		table.insert(house.fires, at(side * 12.2, ROOF + 1.4, 8.4))
	end
end

-- Devant : cordons de velours, lampadaires à flamme, grille noire et machines à sous.
local function garden(k: Kit, house: House)
	-- Losanges plus foncés sur le sol magenta.
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			k:box(
				rgb(112, 22, 92),
				4.2,
				0.1,
				4.2,
				at(side * 12, 1.06, -16.4 + i * 5.6, 0, 45, 0),
				SMOOTH
			)
		end
		for z = -15, -3, 6 do
			k:cyl(GOLD, 1.3, 0.3, at(side * 4.4, 1.2, z), BRASS)
			k:cyl(GOLD, 0.36, 3, at(side * 4.4, 2.7, z), BRASS)
			k:ball(GOLD, 0.8, at(side * 4.4, 4.3, z), BRASS)
		end
		for _, z in { -12, -6 } do
			for _, half in { -1, 1 } do
				k:cyl(
					RED,
					0.42,
					3.16,
					at(side * 4.4, 3.42, z + half * 1.5, 90 - half * 17, 0, 0),
					FABRIC
				)
			end
		end
		k:group(at(side * 4.6, 1, -19), function()
			k:cyl(OUTLINE, 1.5, 0.6, at(0, 0.3, 0))
			k:cyl(OUTLINE, 0.6, 4.4, at(0, 2.5, 0))
			k:cyl(GOLD, 2, 0.5, at(0, 4.8, 0), BRASS)
			k:flame(2.2, at(0, 5, 0), nil, YELLOW)
		end)
		for i = 0, 4 do
			local z = -19 + i * 4
			k:box(OUTLINE, 0.6, 2.5, 0.6, at(side * 19, 2.2, z), HARD)
			k:box(GOLD, 0.62, 0.62, 0.62, at(side * 19, 3.7, z, 45, 0, 45), BRASS)
		end
		for _, y in { 1.9, 2.9 } do
			k:box(OUTLINE, 0.3, 0.4, 16.4, at(side * 19, y, -11), HARD)
		end
		slotMachine(k, at(side * 12, 1, -17.7), if side < 0 then RED else rgb(130, 60, 210))
	end
end

-- Dedans : tapis, lustre, roulette qui tourne, cartes au mur et machines à sous.
local function hall(k: Kit, house: House)
	local depth = BACK - FRONT
	k:box(MAGENTA, 4, 0.12, 14.4, at(0, 1.12, 6.8), FABRIC)
	for _, side in { -1, 1 } do
		k:box(GOLD, 0.4, 0.18, 14.4, at(side * 2.1, 1.12, 6.8), BRASS)
		k:box(rgb(120, 22, 52), 0.3, 3, depth - 1.4, at(side * 14.3, 3.8, MID), WOOD)
		k:box(GOLD, 0.4, 0.3, depth - 1.4, at(side * 14.3, 5.4, MID), BRASS)
		slotMachine(k, at(side * 12.4, 1.02, 3, 0, side * 90, 0), if side < 0 then MAGENTA else RED)
		k:group(at(side * 6.5, 3.6, 18.1), function()
			card(k, if side < 0 then "heart" else "spade", at(0, 0, 0))
		end)
	end
	k:cyl(GOLD, 0.3, 1.4, at(0, 11.4, MID), BRASS)
	k:cyl(GOLD, 4.8, 0.36, at(0, 10.5, MID), BRASS)
	k:cyl(GOLD, 2.6, 0.36, at(0, 11, MID), BRASS)
	around(6, 2.1, 0, function(piece)
		k:oval(ACID, 0.6, 1, 0.6, at(0, 10, MID) * piece, NEON)
	end)
	house.lamp = k:ball(YELLOW, 1.5, at(0, 9.8, MID), { neon = true, name = "Lampe" })

	-- Table de roulette : le plateau tourne.
	k:group(at(0, 1, 16.4), function()
		k:cyl(rgb(74, 30, 48), 1.3, 2.4, at(0, 1.2, 0), HARD)
		k:cyl(rgb(74, 30, 48), 2.4, 0.4, at(0, 0.2, 0), WOOD)
		k:cyl(rgb(120, 40, 62), 4, 0.5, at(0, 2.6, 0), { solid = true, mat = Enum.Material.Wood })
		k:cyl(rgb(30, 130, 70), 3.6, 0.56, at(0, 2.6, 0))
		local wheel = Instance.new("Model")
		wheel.Name = "Roulette"
		wheel.Parent = k.parent
		k:into(wheel, function()
			k:cyl(GOLD, 2.9, 0.3, at(0, 3, 0), BRASS)
			around(8, 0.95, 3.14, function(piece, i)
				k:box(
					if i == 0 then rgb(30, 160, 80) elseif i % 2 == 0 then RED else OUTLINE,
					0.62,
					0.08 + (i % 2) * 0.03,
					0.86,
					piece,
					SMOOTH
				)
			end)
			wheel.PrimaryPart = k:cyl(GOLD, 0.8, 0.5, at(0, 3.2, 0), BRASS)
			k:ball(WHITE, 0.3, at(0.95, 3.32, 0), SMOOTH)
		end)
		table.insert(house.spins, { model = wheel, speed = 1.6, wheel = false })
	end)
end

-- Tout le casino. full = false : l'image du menu (sans jardin ni intérieur).
function DevilCasino.build(k: Kit, full: boolean): House
	walls(k, full)
	local plate = head(k, full)
	turrets(k)
	local house: House = { sign = mouth(k), plate = plate, lamp = nil, spins = {}, fires = {} }
	rooftop(k, house)
	if full then
		garden(k, house)
		hall(k, house)
		-- Plaque de crédit sur le côté droit (voulue par Nephos).
		k:box(GOLD, 0.3, 2.2, 6.5, at(15.72, 6.5, 14.4), BRASS)
		local plaque = k:box(OUTLINE, 0.4, 1.9, 6.2, at(15.78, 6.5, 14.4), SMOOTH)
		HouseModels.write(
			plaque,
			"Inspired by ANTONBLAST\nby Summitsphere",
			WHITE,
			rgb(20, 5, 30),
			Enum.NormalId.Right
		)
	else
		k:box(rgb(64, 12, 44), DOOR * 2 - 1, 8, 0.6, at(0, 5, FRONT + 0.2))
	end
	return house
end

return DevilCasino
