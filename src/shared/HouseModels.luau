--!strict
-- Le dessin de la maison des bases (refait le 24/12). Demande de Nephos : « à part pour un seul
-- skin (Devil Casino), rien de casino ne doit rester sur les bases ». Les bases sont donc une
-- maison d'artisan où l'on ouvre des coffres : poutres, toit de tuiles, cheminée, porche,
-- volets, et une porte de coffre-fort au fond de l'atelier. Devil Jackpot a son bâtiment à lui
-- (shared/DevilCasino).
--
-- Ce fichier est dans « shared » pour que l'image du menu Skins (client/Modules/SkinPreview) et
-- la vraie base (server/Modules/BaseModels) soient le même dessin.
--
-- Repère : le centre du terrain au sol, -Z vers la ville. Le dessus du terrain est à y = 1,05.
-- La maison va de x = -15 à 15 et de z = -1 à 19, avec des murs jusqu'à y = 12.

local Sculpt = require(script.Parent:WaitForChild("Sculpt"))
local GameData = require(script.Parent:WaitForChild("GameData"))

local HouseModels = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD
local NEON, METAL, WOOD = Sculpt.NEON, Sculpt.METAL, Sculpt.WOOD
local CREAM = rgb(255, 248, 232)
local STONE = rgb(178, 172, 190)
local GREEN = rgb(82, 178, 78)
local BRASS: Look = { mat = Enum.Material.Foil, shine = 0.1 }
local HARD: Look = { solid = true }
local SMOOTH: Look = { smooth = true, shadow = false }
local PLANKS: Look = { mat = Enum.Material.WoodPlanks }
local FLOWERS = {
	rgb(255, 100, 120),
	rgb(255, 205, 70),
	rgb(120, 170, 255),
	rgb(255, 140, 205),
	rgb(190, 130, 250),
}

local HALF = 15 -- demi-largeur de la maison
local FRONT, BACK = -1, 19 -- murs de devant et du fond
local WALL = 11 -- hauteur des murs
local TOP = 1 + WALL
local MID = (FRONT + BACK) / 2
local DOOR = 6 -- demi-largeur de la porte
local RIDGE = 24 -- hauteur du faîte du toit
local SLOPE = 37 -- pente du toit, en degrés

-- Les couleurs d'une base. Un skin change seulement les couleurs et les matières.
export type Palette = {
	wall: Color3,
	wallMaterial: Enum.Material,
	roof: Color3,
	roofMaterial: Enum.Material,
	beam: Color3, -- poutres
	beamLook: Look,
	trim: Color3, -- cadres et rebords
	shutter: Color3, -- volets et fleurs des décorations
	window: Color3, -- vitres éclairées
	edge: Color3, -- bord du terrain
	top: Color3, -- dessus du terrain
}

export type House = {
	sign: Part, -- panneau du porche (texte « BASE »)
	plate: Part, -- panneau du nom du propriétaire
	lamp: Part?, -- lampe du plafond (porte la lumière)
	spins: { { model: Model, speed: number, wheel: boolean } }, -- ce qui tourne
	fires: { CFrame }, -- où mettre du feu (Devil Jackpot)
}

-- Poutres, cadres, volets et vitres de chaque skin (sinon : bois, crème, couleur du toit).
type Extra = { beam: Color3?, trim: Color3?, shutter: Color3?, window: Color3?, look: Look? }
local EXTRAS: { [string]: Extra } = {
	candy = {
		beam = rgb(255, 250, 253),
		trim = rgb(255, 250, 253),
		shutter = rgb(110, 214, 232),
		look = { mat = Enum.Material.Fabric },
	},
	cabin = { beam = rgb(98, 60, 36), trim = rgb(222, 180, 118), shutter = rgb(196, 78, 54) },
	ice = {
		beam = rgb(110, 172, 232),
		trim = WHITE,
		shutter = rgb(70, 140, 220),
		look = { mat = Enum.Material.Fabric },
	},
	gold = { beam = GOLD, trim = WHITE, shutter = rgb(255, 214, 90), look = BRASS },
	neon = {
		beam = rgb(255, 60, 200),
		trim = rgb(72, 58, 120),
		shutter = rgb(120, 70, 230),
		window = rgb(120, 255, 235),
		look = NEON,
	},
	levy = {
		beam = rgb(35, 35, 40),
		trim = WHITE,
		shutter = rgb(60, 60, 70),
		look = { mat = Enum.Material.Fabric },
	},
}

-- accent : la couleur de cette base (sert quand le skin n'impose rien).
function HouseModels.palette(skin: GameData.HouseSkin?, accent: Color3): Palette
	local h, s, v = accent:ToHSV()
	local extra: Extra = EXTRAS[if skin then skin.id else ""] or {} :: Extra
	local wall = if skin and skin.wall then skin.wall else Color3.fromHSV(h, s * 0.3, 1)
	local roof = if skin and skin.roof then skin.roof else accent
	return {
		wall = wall,
		wallMaterial = if skin and skin.wallMaterial
			then skin.wallMaterial
			else Enum.Material.Plaster,
		roof = roof,
		roofMaterial = if skin and skin.roofMaterial
			then skin.roofMaterial
			else Enum.Material.RoofShingles,
		beam = extra.beam or rgb(146, 92, 58),
		beamLook = extra.look or WOOD,
		trim = extra.trim or CREAM,
		shutter = extra.shutter or Color3.fromHSV((h + 0.04) % 1, math.min(1, s * 1.05), v * 0.82),
		window = extra.window or rgb(255, 232, 160),
		edge = if skin and skin.roof
			then skin.roof:Lerp(Color3.new(), 0.25)
			else Color3.fromHSV(h, s, v * 0.7),
		top = if skin and skin.wall
			then skin.wall:Lerp(WHITE, 0.3)
			else Color3.fromHSV(h, s * 0.35, 1),
	}
end

-- Le même aspect, en solide.
local function hard(look: Look): Look
	local copy = table.clone(look)
	copy.solid = true
	return copy
end

-- Écrit un gros texte sur une face d'une pièce (face avant, sauf avis contraire).
function HouseModels.write(
	target: BasePart,
	text: string,
	color: Color3,
	stroke: Color3,
	face: Enum.NormalId?
)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = target
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.9, 0.84)
	label.Position = UDim2.fromScale(0.05, 0.08)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.Parent = gui
	local outline = Instance.new("UIStroke")
	outline.Color = stroke
	outline.Thickness = 3
	outline.Parent = label
end

-- Une fleur : tige, pétales et cœur. cf = au sol.
function HouseModels.flower(k: Kit, color: Color3, h: number, cf: CFrame)
	k:box(rgb(70, 160, 65), 0.2, h, 0.2, cf * at(0, h / 2, 0))
	k:cyl(color, 1.1, 0.26, cf * at(0, h, 0, 8, 0, 0))
	k:ball(rgb(255, 220, 80), 0.5, cf * at(0, h + 0.14, 0))
end
local flower = HouseModels.flower

-- Un tonneau debout, cerclé de fer. cf = au sol.
local function barrel(k: Kit, h: number, cf: CFrame)
	local wood = rgb(172, 108, 62)
	k:cyl(wood, h * 0.72, h, cf * at(0, h / 2, 0), { solid = true, mat = Enum.Material.Wood })
	k:cyl(light(wood, 0.12), h * 0.82, h * 0.5, cf * at(0, h / 2, 0), WOOD)
	for _, y in { 0.2, 0.8 } do
		k:cyl(rgb(92, 96, 116), h * 0.85, h * 0.09, cf * at(0, h * y, 0), METAL)
	end
end

-- Une caisse en bois, avec ses renforts. cf = au sol.
local function crate(k: Kit, s: number, cf: CFrame)
	local wood = rgb(206, 148, 88)
	k:box(wood, s, s, s, cf * at(0, s / 2, 0), { solid = true, mat = Enum.Material.WoodPlanks })
	for _, x in { -1, 1 } do
		k:box(dark(wood, 0.3), s * 0.16, s * 1.04, s * 1.05, cf * at(x * s * 0.44, s / 2, 0), WOOD)
	end
	k:box(dark(wood, 0.3), s * 0.16, s * 1.05, s * 1.08, cf * at(0, s / 2, 0, 0, 0, 45), WOOD)
end

------------------------------------------------------------------------
-- La maison
------------------------------------------------------------------------

-- Fenêtre à volets dans le repère du mur (z = 0 = face extérieure du mur, dehors vers -Z).
local function window(
	k: Kit,
	p: Palette,
	cf: CFrame,
	w: number,
	h: number,
	full: boolean,
	i: number
)
	k:group(cf, function()
		k:box(p.trim, w + 0.7, h + 0.7, 0.5, at(0, 0, -0.1))
		k:box(p.window, w, h, 0.5, at(0, 0, -0.2), NEON)
		k:box(p.trim, 0.3, h + 0.2, 0.5, at(0, 0, -0.28))
		k:box(p.trim, w + 0.2, 0.3, 0.5, at(0, h * 0.12, -0.25))
		for _, side in { -1, 1 } do
			local x = side * (w / 2 + 1.05)
			k:box(p.shutter, 1.5, h + 0.5, 0.34, at(x, 0, -0.2, 0, side * 9, 0), WOOD)
			if full then
				for _, y in { -0.28, 0.28 } do
					k:box(
						light(p.shutter, 0.25),
						1.04,
						h * 0.38,
						0.34,
						at(x, y * h, -0.28, 0, side * 9, 0),
						SMOOTH
					)
				end
			end
		end
		-- Jardinière fleurie.
		k:box(p.beam, w + 1.4, 0.9, 1.2, at(0, -h / 2 - 0.75, -0.7), p.beamLook)
		for n = -1, 1 do
			local tint = FLOWERS[(i + n + 4) % #FLOWERS + 1]
			k:oval(GREEN, 1.3, 0.9, 1.1, at(n * w * 0.36, -h / 2 - 0.2, -0.75))
			k:ball(tint, 0.8, at(n * w * 0.36, -h / 2 + 0.3, -0.9))
		end
	end)
end

-- Murs, soubassement en pierre, poutres et porte. full = false : seulement ce qu'on voit de loin.
local function walls(k: Kit, p: Palette, full: boolean)
	local wall: Look = { solid = true, mat = p.wallMaterial }
	local beam = hard(p.beamLook)
	local stone: Look = { solid = true, mat = Enum.Material.Cobblestone }
	local y = 1 + WALL / 2
	local depth = BACK - FRONT
	k:box(p.wall, HALF * 2, WALL, 1.2, at(0, y, BACK), wall)
	k:box(STONE, HALF * 2, 1.5, 1.9, at(0, 1.65, BACK), stone)
	for _, side in { -1, 1 } do
		local x = side * (DOOR + HALF) / 2
		k:box(p.wall, 1.2, WALL, depth, at(side * HALF, y, MID), wall)
		k:box(STONE, 1.9, 1.5, depth, at(side * HALF, 1.67, MID), stone)
		k:box(p.wall, HALF - DOOR, WALL, 1.2, at(x, y, FRONT), wall)
		k:box(STONE, HALF - DOOR, 1.5, 1.9, at(x, 1.65, FRONT), stone)
		-- Montants de la porte et poteaux des coins.
		k:box(p.beam, 1.1, 8.4, 2, at(side * (DOOR - 0.45), 5.1, FRONT), beam)
		for _, z in { FRONT, BACK } do
			k:box(p.beam, 1.9, WALL - 0.1, 1.9, at(side * HALF, y, z), beam)
			k:box(STONE, 2.6, 2.2, 2.6, at(side * HALF, 2, z), stone)
		end
	end
	k:box(p.wall, DOOR * 2, 3, 1.2, at(0, 10.5, FRONT), wall)
	k:box(p.beam, DOOR * 2 + 1.4, 1, 2.1, at(0, 9.4, FRONT), beam)
	-- Pignons (le triangle sous le toit), devant et derrière, et leurs poutres.
	local rise = math.tan(math.rad(SLOPE))
	local gable = HALF * rise - 0.2
	for _, z in { FRONT, BACK } do
		k:tri(p.wall, HALF * 2, gable, 1.2, at(0, RIDGE - HALF * rise - 0.5, z), wall)
		k:box(p.beam, HALF * 2 + 1.6, 1, 1.7, at(0, TOP, z), beam)
	end
	if full then
		for _, side in { -1, 1 } do
			-- Colombages : des poutres en biais de chaque côté du nom et sur les murs.
			k:box(p.beam, 0.8, 5, 1.5, at(side * 8.4, 14.6, FRONT, 0, 0, side * 28), p.beamLook)
			k:box(p.beam, 0.7, 8.6, 1.5, at(side * 7.4, 6.6, BACK, 0, 0, side * 24), p.beamLook)
			for _, z in { MID - 9 + 0.6, MID + 9 - 0.6 } do
				k:box(p.beam, 1.6, 0.8, 2.6, at(side * HALF, TOP - 0.9, z), p.beamLook)
			end
			k:box(p.beam, 1.6, 0.9, depth - 1.8, at(side * HALF, TOP - 0.2, MID), p.beamLook)
		end
	end
end

-- Toit de tuiles à deux pans : quatre rangées par côté, chacune posée un peu sur la suivante.
local function roof(k: Kit, p: Palette, full: boolean)
	local neon = p.roofMaterial == Enum.Material.Neon
	local depth = 24.4
	local middle = FRONT - 2.4 + depth / 2
	local rows = 4
	local step = 5.55
	for _, side in { -1, 1 } do
		k:group(at(0, RIDGE, middle, 0, 0, -side * SLOPE), function()
			for i = 0, rows - 1 do
				local odd = i % 2 == 1
				-- Toit néon : une rangée lumineuse sur deux, sinon il éblouit.
				local color = if odd
					then (if neon then rgb(54, 42, 96) else dark(p.roof, 0.12))
					else p.roof
				k:box(
					color,
					step + 0.9,
					0.75,
					depth - (i % 2) * 0.1,
					at(side * (i + 0.5) * step, 0, 0, 0, 0, side * 4.5),
					{
						solid = true,
						mat = if odd and neon then Enum.Material.Fabric else p.roofMaterial,
						shadow = true,
					}
				)
			end
			-- Planche de rive : le bord du toit, devant et derrière.
			for _, z in { -depth / 2 - 0.1, depth / 2 + 0.1 } do
				k:box(p.trim, rows * step + 0.3, 1.15, 0.5, at(side * rows * step / 2, -0.35, z))
			end
		end)
	end
	k:box(p.beam, 1.3, 0.9, depth + 0.9, at(0, RIDGE + 0.45, middle), p.beamLook)
	for _, z in { -1, 1 } do
		k:ball(GOLD, 1.5, at(0, RIDGE + 1.1, middle + z * (depth / 2 + 0.2)), BRASS)
	end
	-- Lucarne ronde du pignon, avec une clé : ici, on ouvre des coffres.
	k:disc(GOLD, 3.5, 0.5, at(0, 20, FRONT - 0.6), BRASS)
	k:disc(rgb(64, 48, 96), 2.9, 0.5, at(0, 20, FRONT - 0.7), SMOOTH)
	k:disc(GOLD, 1.3, 0.3, at(0, 20.55, FRONT - 0.9), SMOOTH)
	k:disc(rgb(64, 48, 96), 0.55, 0.34, at(0, 20.55, FRONT - 0.92), SMOOTH)
	k:box(GOLD, 0.36, 1.6, 0.3, at(0, 19.4, FRONT - 0.9), SMOOTH)
	k:box(GOLD, 0.8, 0.3, 0.28, at(0.4, 18.85, FRONT - 0.9), SMOOTH)

	-- Cheminée de pierre, à droite.
	local stone: Look = { solid = true, mat = Enum.Material.Cobblestone }
	k:box(STONE, 2.6, 22.4, 3.6, at(HALF + 1.6, 12.2, MID), stone)
	k:box(dark(STONE, 0.16), 3.6, 4.4, 4.6, at(HALF + 1.6, 3.2, MID), stone)
	k:box(p.trim, 3.4, 0.8, 4.4, at(HALF + 1.6, 23.7, MID))
	for _, z in { -0.9, 0.9 } do
		k:cyl(rgb(206, 104, 78), 1.3, 1.5, at(HALF + 1.6, 24.8, MID + z))
	end
	if full then
		for i, spot in
			{ { 7, -1.31, 0.6 }, { 10.4, -1.31, -0.7 }, { 16.4, -1.31, 0.5 }, { 19, 1.31, 0 } }
		do
			k:box(
				light(STONE, 0.2),
				0.2,
				1,
				1.5 + (i % 2) * 0.4,
				at(HALF + 1.6 - spot[2], spot[1], MID + spot[3])
			)
		end
	end
end

-- Porche : deux poteaux, un petit toit et le grand panneau de bois (texte « BASE »).
local function porch(k: Kit, p: Palette, board: Color3): Part
	local beam = hard(p.beamLook)
	for _, side in { -1, 1 } do
		k:box(p.beam, 1, 9.2, 1, at(side * 7.6, 5.6, -5), beam)
		k:box(STONE, 1.9, 1.3, 1.9, at(side * 7.6, 1.6, -5), { mat = Enum.Material.Cobblestone })
		k:box(p.beam, 0.7, 2.6, 0.7, at(side * 6.7, 9, -5, 0, 0, side * 45), p.beamLook)
		k:box(p.beam, 0.9, 0.9, 4, at(side * 7.6, 9.9, -3.2), p.beamLook)
	end
	k:wedge(p.roof, 17.4, 2, 4.9, at(0, 11.4, -3.9), {
		solid = true,
		mat = if p.roofMaterial == Enum.Material.Neon then Enum.Material.Fabric else p.roofMaterial,
	})
	k:box(p.trim, 17.7, 0.5, 5, at(0, 10.2, -3.9))
	-- Le panneau, tenu par deux chaînes.
	k:box(p.beam, 14.9, 3.3, 0.5, at(0, 11.35, -6.55), p.beamLook)
	for _, x in { -7, 7 } do
		for _, y in { 10.05, 12.65 } do
			k:ball(GOLD, 0.7, at(x, y, -6.85), BRASS)
		end
	end
	return k:box(board, 13.6, 2.5, 0.5, at(0, 11.35, -6.7), { name = "Enseigne", smooth = true })
end

-- Le panneau du nom du propriétaire, dans le pignon.
local function nameBoard(k: Kit, p: Palette): Part
	k:box(p.beam, 12.9, 4.5, 0.5, at(0, 15.6, FRONT - 0.75), p.beamLook)
	return k:box(rgb(255, 170, 70), 12, 3.7, 0.6, at(0, 15.6, FRONT - 0.95), {
		name = "Panneau",
		smooth = true,
	})
end

-- Jardin : chemin de dalles, lanternes, clôture, fleurs, boîte aux lettres, tonneaux et brouette
-- pleine d'or. Les places des décorations (BaseSystem, DECO_SPOTS) doivent rester libres.
local function garden(k: Kit, p: Palette, index: number)
	for i = 0, 7 do
		local z = -18.6 + i * 1.95
		local shift = if i % 2 == 0 then 0.5 else -0.5
		for _, side in { -1, 1 } do
			k:box(
				if (i + side) % 3 == 0 then light(STONE, 0.42) else light(STONE, 0.25),
				2.9 - side * shift,
				0.24,
				1.7,
				at(side * 1.55 + shift * 0.5, 1.13 + (i % 2) * 0.03, z),
				{ mat = Enum.Material.Slate }
			)
		end
	end
	for _, side in { -1, 1 } do
		-- Lanterne à l'entrée.
		k:group(at(side * 4.6, 1, -19), function()
			k:box(STONE, 1.4, 0.7, 1.4, at(0, 0.35, 0), { mat = Enum.Material.Cobblestone })
			k:box(p.beam, 0.55, 5, 0.55, at(0, 3, 0), p.beamLook)
			k:box(p.beam, 2, 0.4, 0.4, at(-side * 0.7, 5.3, 0), p.beamLook)
			k:box(rgb(255, 226, 140), 0.95, 1.2, 0.95, at(-side * 1.4, 4.2, 0), NEON)
			k:box(INK, 1.25, 0.25, 1.25, at(-side * 1.4, 4.95, 0))
			k:box(INK, 1.15, 0.2, 1.15, at(-side * 1.4, 3.55, 0))
		end)
		-- Clôture à piquets pointus et massif de fleurs.
		for i = 0, 4 do
			local z = -19 + i * 4
			k:box(p.trim, 0.6, 2.3, 0.6, at(side * 19, 2.2, z), HARD)
			k:box(p.trim, 0.42, 0.42, 0.42, at(side * 19, 3.34, z, 45, 0, 45))
		end
		for _, y in { 1.9, 2.9 } do
			k:box(p.trim, 0.3, 0.4, 16.4, at(side * 19, y, -11), HARD)
		end
		for i = 0, 2 do
			flower(
				k,
				FLOWERS[(index + i + side) % #FLOWERS + 1],
				1.2 + (i % 2) * 0.4,
				at(side * 18, 1, -16.6 + i * 5)
			)
		end
	end
	-- Boîte aux lettres.
	k:group(at(7.2, 1, -18.6, 0, -12, 0), function()
		k:box(p.beam, 0.45, 2.4, 0.45, at(0, 1.2, 0), p.beamLook)
		k:box(p.shutter, 1.3, 0.9, 2, at(0, 2.7, 0))
		k:cyl(p.shutter, 1.3, 2, at(0, 3.15, 0, 90, 0, 0))
		k:box(rgb(255, 80, 80), 0.16, 1, 0.4, at(0.75, 3.7, 0.3))
	end)
	-- Tonneaux d'un côté de la porte, caisses de l'autre.
	barrel(k, 3, at(-13.2, 1.05, -3.1))
	barrel(k, 2.3, at(-10.6, 1.05, -3.4))
	crate(k, 2.6, at(13, 1.05, -3.4, 0, 8, 0))
	crate(k, 1.8, at(12.7, 3.65, -3.4, 0, -14, 0))
	-- Brouette pleine de pièces et tas de bûches, près de la rue.
	k:group(at(-12, 1, -17.6, 0, 24, 0), function()
		local wood = rgb(196, 128, 74)
		k:box(wood, 3.4, 0.35, 2.4, at(0, 1.3, 0), PLANKS)
		for _, z in { -1.2, 1.2 } do
			k:box(wood, 3.9, 1.3, 0.3, at(0, 1.95, z, z * 10, 0, 0), PLANKS)
			k:box(dark(wood, 0.3), 5, 0.3, 0.3, at(1.4, 1.35, z * 0.8, 0, 0, 6), WOOD)
			k:box(dark(wood, 0.3), 0.3, 1.3, 0.3, at(1.3, 0.6, z * 0.8), WOOD)
		end
		k:disc(rgb(84, 88, 108), 1.7, 0.4, at(-2.2, 0.85, 0), METAL)
		k:disc(GOLD, 0.7, 0.5, at(-2.2, 0.85, 0), BRASS)
		k:oval(GOLD, 3.3, 1.7, 2.1, at(0, 2.1, 0), BRASS)
		k:coins(1.2, 6, 0.95, at(0, 2.75, 0))
		k:gem(rgb(255, 80, 120), 0.9, at(0.9, 3.1, -0.3))
	end)
	k:group(at(12.4, 1, -17.8, 0, -10, 0), function()
		for i, spot in
			{ { -1.4, 0.7 }, { 0, 0.7 }, { 1.4, 0.7 }, { -0.7, 1.9 }, { 0.7, 1.9 }, { 0, 3.1 } }
		do
			local cf = at(spot[1], spot[2], 0, 90, 0, 0)
			k:cyl(rgb(150, 96, 58), 1.36, 3.4 + (i % 3) * 0.14, cf, WOOD)
			k:cyl(rgb(240, 200, 142), 1.06, 3.5 + (i % 3) * 0.14, cf, SMOOTH)
		end
	end)
end

-- L'atelier : tapis, lanternes au plafond, outils aux murs, tonneaux de cartes et, au fond, une
-- grosse porte de coffre-fort dont le volant tourne.
local function workshop(k: Kit, p: Palette, house: House)
	local depth = BACK - FRONT
	local wood = rgb(176, 114, 66)
	k:box(p.shutter, 5.4, 0.12, 15, at(0, 1.12, 7), { mat = Enum.Material.Fabric })
	k:box(light(p.shutter, 0.4), 4.4, 0.16, 14, at(0, 1.12, 7), { mat = Enum.Material.Fabric })
	k:box(p.trim, HALF * 2 - 1.2, 0.5, depth - 1.2, at(0, TOP + 0.2, MID), {
		solid = true,
		mat = Enum.Material.WoodPlanks,
	})
	for _, z in { 4.5, 9, 13.5 } do
		k:box(p.beam, HALF * 2 - 1.2, 0.7, 0.9, at(0, TOP - 0.3, z), p.beamLook)
	end
	for _, side in { -1, 1 } do
		k:box(wood, 0.3, 3, depth - 1.4, at(side * 14.3, 3.8, MID), PLANKS)
		k:box(dark(wood, 0.3), 0.4, 0.3, depth - 1.4, at(side * 14.3, 5.4, MID), WOOD)
	end
	-- Tableau à outils (mur de gauche) : marteau, scie et clé.
	k:group(at(-14.3, 7.6, 7.5, 0, -90, 0), function()
		k:box(rgb(226, 184, 126), 7, 3.2, 0.3, at(0, 0, 0), PLANKS)
		k:box(rgb(214, 160, 96), 0.35, 2, 0.3, at(-2.2, -0.2, -0.25, 0, 0, 12), WOOD)
		k:box(rgb(120, 128, 150), 1.5, 0.6, 0.5, at(-2.4, 0.8, -0.3, 0, 0, 12), METAL)
		k:box(rgb(206, 212, 226), 1.9, 0.7, 0.16, at(0.1, 0.1, -0.24, 0, 0, -20), METAL)
		k:box(rgb(220, 70, 70), 0.8, 0.9, 0.3, at(1.2, -0.3, -0.24, 0, 0, -20))
		k:disc(GOLD, 1, 0.24, at(2.6, 0.7, -0.24), BRASS)
		k:box(GOLD, 0.3, 1.6, 0.24, at(2.6, -0.4, -0.24), BRASS)
		k:box(GOLD, 0.7, 0.28, 0.24, at(2.9, -1, -0.24), BRASS)
	end)
	-- Étagère (mur de droite) : potions, pièces et un petit coffre.
	k:group(at(14.2, 6.6, 7.5, 0, 90, 0), function()
		for _, y in { 0, 2 } do
			k:box(wood, 7, 0.3, 1.4, at(0, y, -0.4), PLANKS)
		end
		for i, tint in { rgb(120, 230, 140), rgb(255, 120, 180), rgb(120, 190, 255) } do
			k:ball(tint, 0.9, at(-3.6 + i * 1.1, 0.6, -0.4), { shine = 0.15, smooth = true })
			k:cyl(rgb(236, 230, 214), 0.36, 0.6, at(-3.6 + i * 1.1, 1.15, -0.4))
		end
		k:box(rgb(186, 106, 56), 1.6, 0.8, 1.02, at(1.8, 0.55, -0.4), WOOD)
		k:cyl(rgb(206, 124, 68), 1.1, 1.72, at(1.8, 0.95, -0.4, 0, 0, 90), WOOD)
		k:box(GOLD, 0.4, 0.5, 1.2, at(1.8, 0.9, -0.42), BRASS)
		for i = 0, 2 do
			k:cyl(GOLD, 0.9, 0.24, at(-1.8, 2.28 + i * 0.25, -0.4), BRASS)
			k:cyl(GOLD, 0.9, 0.24, at(0.4 + i * 1, 2.28, -0.4), BRASS)
		end
	end)
	-- Tonneaux remplis de cartes au trésor.
	for _, side in { -1, 1 } do
		k:group(at(side * 13, 1.05, 1.9), function()
			barrel(k, 2.5, at(0, 0, 0))
			for i = -1, 1 do
				k:cyl(
					if i == 0 then rgb(255, 238, 200) else rgb(238, 210, 156),
					0.5,
					2,
					at(i * 0.45, 3, 0.1 * i, 6 * i, 0, i * -12)
				)
			end
		end)
	end

	-- Lustre : une roue de chariot et ses lampes.
	k:cyl(INK, 0.24, 1.6, at(0, 11.1, MID))
	k:ring({ p.beam }, 2, 0.5, 0.4, 8, at(0, 10.3, MID), p.beamLook)
	for i = 0, 1 do
		k:box(p.beam, 4.4, 0.3 + i * 0.04, 0.4, at(0, 10.3, MID, 0, i * 90, 0), p.beamLook)
	end
	around(4, 2.2, 10.75, function(piece)
		k:oval(rgb(255, 238, 180), 0.6, 0.9, 0.6, at(0, 0, MID) * piece, NEON)
	end)
	house.lamp = k:ball(rgb(255, 230, 160), 1.3, at(0, 9.7, MID), { neon = true, name = "Lampe" })

	-- Porte de coffre-fort.
	k:group(at(0, 5.7, BACK - 0.6), function()
		local steel = rgb(150, 160, 186)
		k:disc(dark(steel, 0.45), 9.2, 0.5, at(0, 0, -0.1), METAL)
		k:disc(steel, 8, 0.9, at(0, 0, -0.2), METAL)
		k:disc(light(steel, 0.25), 6.4, 1.1, at(0, 0, -0.25), METAL)
		for i = 0, 7 do
			local a = math.rad(i * 45 + 22.5)
			k:ball(GOLD, 0.7, at(math.cos(a) * 3.6, math.sin(a) * 3.6, -0.65), BRASS)
		end
		for _, y in { -2, 2 } do
			k:box(dark(steel, 0.3), 1.8, 1.1, 1.3, at(-4.4, y, -0.3), METAL)
		end
		local wheel = Instance.new("Model")
		wheel.Name = "Volant"
		wheel.Parent = k.parent
		k:into(wheel, function()
			for i = 0, 2 do
				k:box(GOLD, 0.5, 4.6, 0.4 + i * 0.05, at(0, 0, -1.1, 0, 0, i * 60), BRASS)
			end
			for i = 0, 5 do
				local a = math.rad(i * 60 + 90)
				k:ball(
					rgb(240, 80, 80),
					0.85,
					at(math.cos(a) * 2.3, math.sin(a) * 2.3, -1.1),
					SMOOTH
				)
			end
			wheel.PrimaryPart = k:disc(GOLD, 1.5, 0.9, at(0, 0, -1.1), BRASS)
		end)
		table.insert(house.spins, { model = wheel, speed = 0.7, wheel = true })
	end)
	-- Un peu d'or devant.
	for _, side in { -1, 1 } do
		k:oval(GOLD, 2.4, 1.3, 1.8, at(side * 2.2, 1.3, BACK - 1.6), BRASS)
		k:coins(0.9, 4, 0.9, at(side * 2.2, 1.85, BACK - 1.7))
	end
end

-- La maison avec les couleurs `p`. full = false : l'image du menu (sans jardin ni intérieur).
function HouseModels.build(k: Kit, p: Palette, board: Color3, index: number, full: boolean): House
	walls(k, p, full)
	roof(k, p, full)
	local house: House = {
		sign = porch(k, p, board),
		plate = nameBoard(k, p),
		lamp = nil,
		spins = {},
		fires = {},
	}
	for _, side in { -1, 1 } do
		window(k, p, at(side * 10.7, 6.9, FRONT - 0.6), 3, 3.8, full, index + side)
	end
	if full then
		for _, side in { -1, 1 } do
			for _, x in { -5.2, 5.2 } do
				-- Dans ce repère, le mur est à z = 0 et l'extérieur est vers -Z.
				local face = at(side * (HALF + 0.6), 0, MID, 0, -side * 90, 0)
				window(k, p, face * at(x, 6.9, 0), 3, 3.8, true, index + math.round(x))
			end
		end
		garden(k, p, index)
		workshop(k, p, house)
	else
		k:box(rgb(74, 48, 40), DOOR * 2 - 1, 8, 0.6, at(0, 5, FRONT + 0.2))
		k:box(light(STONE, 0.35), 5.6, 0.3, 9, at(0, 1.15, -9))
	end
	return house
end

------------------------------------------------------------------------
-- Skin Levy : les échecs (Nephos, 15/12 : « tu peux garder les pièces d'échecs au-dessus »)
------------------------------------------------------------------------

local CHESS_BLACK = rgb(34, 33, 42)
local CHESS_WHITE = rgb(248, 246, 238)
local PIECE: Look = { shine = 0.18, smooth = true, solid = true }

-- Pied commun à toutes les pièces d'échecs.
local function chessFoot(k: Kit, color: Color3)
	k:cyl(color, 4.6, 0.8, at(0, 0.4, 0), PIECE)
	k:cyl(color, 4, 0.5, at(0, 1, 0), PIECE)
	k:oval(color, 3.6, 2, 3.6, at(0, 1.5, 0), PIECE)
end

local function chessKing(k: Kit, color: Color3)
	chessFoot(k, color)
	k:cyl(color, 2.1, 4.8, at(0, 4.2, 0), PIECE)
	k:cyl(color, 3.3, 0.5, at(0, 6.6, 0), PIECE)
	k:cyl(color, 2.6, 0.5, at(0, 7, 0), PIECE)
	k:cyl(color, 2.3, 1.6, at(0, 7.9, 0), PIECE)
	k:cyl(color, 3, 0.6, at(0, 8.9, 0), PIECE)
	k:oval(color, 2.5, 1.7, 2.5, at(0, 9.2, 0), PIECE)
	k:box(GOLD, 0.6, 2.2, 0.6, at(0, 10.9, 0), METAL)
	k:box(GOLD, 1.7, 0.6, 0.66, at(0, 11.1, 0), METAL)
end

local function chessRook(k: Kit, color: Color3)
	chessFoot(k, color)
	k:cyl(color, 2.7, 4, at(0, 3.8, 0), PIECE)
	k:cyl(color, 3.6, 0.5, at(0, 5.8, 0), PIECE)
	k:cyl(color, 3.3, 1, at(0, 6.5, 0), PIECE)
	around(5, 1.4, 7.4, function(piece)
		k:box(color, 1.15, 1, 0.8, piece, PIECE)
	end)
end

-- Roi noir et tour blanche à cheval sur le toit, damier autour du nom, pions sur le porche.
function HouseModels.chess(k: Kit)
	for i, z in { 15, 3.4 } do
		k:box(CHESS_WHITE, 5.4, 1.6, 5.4, at(0, RIDGE + 0.4, z), PIECE)
		k:box(CHESS_BLACK, 5.8, 0.5, 5.8, at(0, RIDGE + 1.2, z), PIECE)
		k:group(at(0, RIDGE + 1.45, z), function()
			if i == 1 then
				chessKing(k, CHESS_BLACK)
			else
				chessRook(k, CHESS_WHITE)
			end
		end)
	end
	for _, side in { -1, 1 } do
		for col = 0, 2 do
			for row = 0, 1 do
				if (col + row) % 2 == 0 then
					k:box(
						CHESS_BLACK,
						1.3,
						1.3,
						0.2,
						at(side * (7.4 + col * 1.34), 13.4 + row * 1.34, FRONT - 0.95),
						SMOOTH
					)
				end
			end
		end
		k:group(at(side * 7.6, 12.3, -3.6), function()
			k:cyl(CHESS_BLACK, 2.4, 0.5, at(0, 0.2, 0), PIECE)
			k:cyl(CHESS_WHITE, 1.3, 1.9, at(0, 1.3, 0), PIECE)
			k:cyl(CHESS_WHITE, 1.9, 0.3, at(0, 2.2, 0), PIECE)
			k:ball(CHESS_WHITE, 1.7, at(0, 2.9, 0), PIECE)
		end)
	end
end

return HouseModels
