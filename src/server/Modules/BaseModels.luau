--!strict
-- Le dessin des bases des joueurs (refait le 23/12, demande de Nephos : « refais ça avec toutes
-- les textures du jeu ») : le casino et son jardin, les établis, les kiosques du jardin, les
-- socles des décorations et le décor des skins Levy (échecs) et Devil Jackpot. Tout est en Parts
-- (shared/Sculpt). La tour d'hôtel est dans CasinoTower. Les règles du jeu (à qui est la base,
-- craquage, skins...) restent dans systems/BaseSystem.
--
-- Repère : le centre du terrain au sol, -Z vers la ville. Le dessus du terrain est à y = 1,05.
--
-- Attention aux noms : BaseSystem.applySkin repeint les pièces selon leur nom.
--   Mur, Facade, Linteau, Pignon = murs ; Toit = toit ; CadrePorte, Coin = blancs ;
--   Sol, Dessus = terrain. Une pièce qui doit changer avec le skin doit porter un de ces noms et
--   être posée directement dans le modèle de la base.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sculpt = require(Shared:WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local BaseModels = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD, BULB = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD, Sculpt.BULB
local NEON, METAL, WOOD = Sculpt.NEON, Sculpt.METAL, Sculpt.WOOD
local CREAM = rgb(255, 248, 232)
local RED = rgb(205, 28, 48)
local GREEN = rgb(82, 178, 78)
local BRASS: Look = { mat = Enum.Material.Foil, shine = 0.1 }
local BRASS_HARD: Look = { mat = Enum.Material.Foil, shine = 0.1, solid = true }
local HARD: Look = { solid = true }
local SMOOTH: Look = { smooth = true, shadow = false }
local PLANKS: Look = { mat = Enum.Material.WoodPlanks }

BaseModels.ROOF_TOP = 15.55 -- dessus du toit de la maison
local ROOF_TOP = BaseModels.ROOF_TOP

------------------------------------------------------------------------
-- Petits dessins qui reviennent souvent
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
		k:box(color, s, soft, soft, at(0, 0, 0), { solid = true, shine = 0.1, smooth = true })
		k:box(color, soft, s, soft, at(0, 0, 0), { solid = true, shine = 0.1, smooth = true })
		k:box(color, soft, soft, s, at(0, 0, 0), { solid = true, shine = 0.1, smooth = true })
		local far = s * 0.25
		for _, face in
			{
				{ turn = at(0, 0, 0, 90, 0, 0), dots = { { -1, -1 }, { 0, 0 }, { 1, 1 } } },
				{ turn = at(0, 0, 0), dots = { { -1, 1 }, { 1, -1 } } },
				{ turn = at(0, 0, 0, 0, 90, 0), dots = { { 0, 0 } } },
				{ turn = at(0, 0, 0, 0, -90, 0), dots = { { -1, 1 }, { 1, -1 } } },
				{ turn = at(0, 0, 0, 0, 180, 0), dots = { { 0, 0 } } },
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

-- Un jeton de casino couché, avec ses bandes blanches sur le bord.
local function chip(k: Kit, color: Color3, d: number, h: number, cf: CFrame, top: boolean?)
	k:cyl(color, d, h, cf, { solid = true, shine = 0.1 })
	for i = 0, 1 do
		k:box(WHITE, d * 0.17, h * (0.78 + i * 0.05), d + 0.12, cf * at(0, 0, 0, 0, i * 90, 0))
	end
	if top then
		k:cyl(WHITE, d * 0.66, h + 0.1, cf)
		k:cyl(color, d * 0.52, h + 0.18, cf)
	end
end

-- Une fleur : tige, pétales et cœur. cf = au sol.
local function flower(k: Kit, color: Color3, h: number, cf: CFrame)
	k:box(rgb(70, 160, 65), 0.2, h, 0.2, cf * at(0, h / 2, 0))
	k:cyl(color, 1.1, 0.26, cf * at(0, h, 0, 8, 0, 0))
	k:ball(rgb(255, 220, 80), 0.5, cf * at(0, h + 0.14, 0))
end

-- Borne ronde aux coins du terrain.
local function bollard(k: Kit, color: Color3, cf: CFrame)
	k:cyl(WHITE, 2, 0.9, cf * at(0, 0.45, 0))
	k:ball(color, 2.5, cf * at(0, 1.7, 0), { shine = 0.12 })
	k:cyl(GOLD, 2.2, 0.26, cf * at(0, 0.95, 0), BRASS)
end

------------------------------------------------------------------------
-- Établi
------------------------------------------------------------------------

-- Établi de serrurier : meuble en bois, tiroirs, gros cadenas doré et plateau lumineux où l'on
-- pose le coffre. Renvoie la pièce qui porte l'invite et le minuteur (le coffre est posé
-- 1,62 stud au-dessus de son milieu). On passe au travers : un joueur qui campe devant ne
-- bloque pas l'entrée.
function BaseModels.bench(cframe: CFrame, parent: Instance): Part
	local k = Sculpt.new(parent, cframe, 1, {})
	local wood = rgb(176, 112, 62)
	local body = k:box(rgb(84, 104, 168), 7.2, 2.5, 4.4, at(0, 0, 0), {
		mat = Enum.Material.WoodPlanks,
		name = "Etabli",
		shadow = true,
	})
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			k:box(dark(wood, 0.3), 0.9, 2.3, 0.9, at(x * 3.5, -0.1, z * 2.1), WOOD)
		end
	end
	-- Plateau, bord lumineux dessous et rond lumineux dessus.
	local glow = rgb(80, 220, 255)
	k:box(glow, 8, 0.2, 4.9, at(0, 0.78, 0), NEON)
	k:box(wood, 8.6, 0.46, 5.5, at(0, 1.08, 0), PLANKS)
	k:cyl(GOLD, 5.3, 0.3, at(0, 1.3, 0), BRASS)
	k:cyl(glow, 4.8, 0.34, at(0, 1.38, 0), { neon = true, name = "Lumiere" })
	-- Devant : deux tiroirs et le cadenas.
	for _, side in { -1, 1 } do
		k:box(rgb(120, 142, 206), 1.9, 1.1, 0.24, at(side * 1.95, 0.02, -2.24), WOOD)
		k:cyl(GOLD, 0.34, 0.7, at(side * 1.95, 0.02, -2.46, 0, 0, 90), BRASS)
	end
	k:disc(rgb(205, 212, 224), 1, 0.2, at(0, 0.36, -2.28), METAL)
	k:box(GOLD, 1.25, 0.95, 0.4, at(0, -0.12, -2.34), { shine = 0.2, smooth = true })
	k:disc(INK, 0.36, 0.1, at(0, -0.04, -2.54), SMOOTH)
	k:box(INK, 0.14, 0.42, 0.1, at(0, -0.24, -2.53), SMOOTH)
	-- Sur le plateau : un marteau et un petit tas de clous dorés.
	k:cyl(rgb(214, 160, 96), 0.26, 1.9, at(3.6, 1.46, 0.6, 90, 0, 0), WOOD)
	k:box(rgb(128, 136, 156), 1, 0.42, 0.46, at(3.6, 1.55, -0.3), METAL)
	return body
end

------------------------------------------------------------------------
-- Machine à sous
------------------------------------------------------------------------

-- Machine à sous à tête ronde. cf = au sol, l'écran regarde vers -Z.
local function slotMachine(k: Kit, cf: CFrame, color: Color3)
	k:group(cf, function()
		k:box(GOLD, 2.9, 0.4, 2.3, at(0, 0.2, 0), BRASS_HARD)
		k:box(color, 2.6, 3.3, 2, at(0, 2, 0), {
			solid = true,
			shine = 0.08,
			name = "MachineASous",
		})
		k:disc(GOLD, 2.96, 1.5, at(0, 3.62, 0), BRASS)
		k:disc(light(color, 0.12), 2.58, 1.94, at(0, 3.62, 0), { shine = 0.08 })
		suit(k, "diamond", 0.9, rgb(255, 235, 110), at(0, 4.2, -1), NEON)
		-- Écran et ses trois images.
		k:box(GOLD, 2.3, 1.3, 0.24, at(0, 2.9, -1), BRASS)
		k:box(
			rgb(255, 252, 238),
			2.02,
			1.02,
			0.2,
			at(0, 2.9, -1.08),
			{ neon = true, name = "Ecran" }
		)
		k:disc(rgb(255, 60, 80), 0.5, 0.12, at(-0.64, 2.9, -1.2), SMOOTH)
		suit(k, "diamond", 0.72, rgb(150, 80, 230), at(0, 2.9, -1.1), SMOOTH)
		k:disc(rgb(255, 180, 30), 0.5, 0.12, at(0.64, 2.9, -1.2), SMOOTH)
		-- Tablette, bac à pièces et levier.
		k:box(dark(color, 0.45), 2.5, 0.3, 1, at(0, 1.86, -1.2, 14, 0, 0))
		k:box(GOLD, 1.5, 0.5, 0.6, at(0, 0.86, -1.16), BRASS)
		k:cyl(rgb(220, 224, 234), 0.24, 1.8, at(1.52, 3.2, 0), METAL)
		k:ball(rgb(255, 70, 90), 0.7, at(1.52, 4.2, 0), { shine = 0.15 })
	end)
end

------------------------------------------------------------------------
-- Casino du joueur
------------------------------------------------------------------------

export type House = {
	floor: Part, -- terrain (pièce principale du modèle)
	sign: Part, -- grande enseigne du haut (texte « BASE »)
	plate: Part, -- panneau du nom du propriétaire
	lamp: Part, -- lustre (porte la lumière)
}

local HALF = 15 -- demi-largeur de la maison
local FRONT, BACK = -1, 19 -- murs de devant et du fond
local WALL = 11 -- hauteur des murs
local TOP = 1 + WALL
local MID = (FRONT + BACK) / 2
local DOOR = 6 -- demi-largeur de la porte

-- Terrain : plateforme de couleur, dessus clair, bornes aux coins.
local function ground(k: Kit, accent: Color3, size: number): Part
	local h, s, v = accent:ToHSV()
	local floor = k:box(Color3.fromHSV(h, s, v * 0.7), size, 1, size, at(0, 0.4, 0), {
		solid = true,
		name = "Sol",
	})
	k:box(Color3.fromHSV(h, s * 0.35, 1), size - 3, 1, size - 3, at(0, 0.55, 0), {
		solid = true,
		name = "Dessus",
		mat = Enum.Material.WoodPlanks,
	})
	local far = size / 2 - 0.9
	for _, x in { -far, far } do
		for _, z in { -far, far } do
			bollard(k, accent, at(x, 0.95, z))
		end
	end
	return floor
end

-- Murs, soubassement, coins et porte.
local function walls(k: Kit, wall: Color3)
	local function piece(name: string, w: number, h: number, d: number, cf: CFrame)
		k:box(wall, w, h, d, cf, { solid = true, name = name, mat = Enum.Material.Marble })
	end
	local function trim(w: number, h: number, d: number, cf: CFrame, name: string?)
		k:box(CREAM, w, h, d, cf, { solid = true, name = name or "Coin" })
	end
	local y = 1 + WALL / 2
	local depth = BACK - FRONT
	piece("Mur", HALF * 2, WALL, 1.2, at(0, y, BACK))
	trim(HALF * 2, 1.4, 1.9, at(0, 1.6, BACK))
	for _, side in { -1, 1 } do
		piece("Mur", 1.2, WALL, depth, at(side * HALF, y, MID))
		trim(1.9, 1.4, depth, at(side * HALF, 1.62, MID))
		piece("Facade", HALF - DOOR, WALL, 1.2, at(side * (DOOR + HALF) / 2, y, FRONT))
		trim(HALF - DOOR, 1.4, 1.9, at(side * (DOOR + HALF) / 2, 1.6, FRONT))
		-- Cadre de porte.
		trim(1, 8.3, 2.1, at(side * (DOOR - 0.5), 5.05, FRONT), "CadrePorte")
		-- Piliers des coins, avec un pied et un haut dorés.
		for _, z in { FRONT, BACK } do
			trim(2.3, WALL - 0.1, 2.3, at(side * HALF, y, z))
			k:box(GOLD, 2.7, 0.5, 2.7, at(side * HALF, TOP - 1.1, z), BRASS)
			k:box(GOLD, 2.7, 0.4, 2.7, at(side * HALF, 2.6, z), BRASS)
		end
	end
	piece("Linteau", DOOR * 2, 3, 1.2, at(0, 10.5, FRONT))
	trim(DOOR * 2 + 1.2, 0.9, 2.2, at(0, 9.35, FRONT), "CadrePorte")
end

-- Auvent au-dessus de la porte, porté par deux colonnes dorées et bordé d'ampoules.
local function canopy(k: Kit, accent: Color3)
	k:box(accent, 16.4, 1.1, 3.6, at(0, 10.65, -3.3), { solid = true, name = "Toit" })
	for _, y in { 10, 11.32 } do
		k:box(GOLD, 16.9, 0.3, 3.9, at(0, y, -3.3), BRASS)
	end
	k:box(BULB, 13, 0.12, 2, at(0, 9.82, -3.4), NEON)
	for i = 0, 8 do
		k:ball(if i % 2 == 0 then BULB else WHITE, 0.72, at(-7.2 + i * 1.8, 10.66, -5.14), NEON)
	end
	for _, side in { -1, 1 } do
		local x = side * 7.4
		k:cyl(GOLD, 1.1, 8.3, at(x, 5.6, -4.2), BRASS_HARD)
		k:cyl(CREAM, 1.9, 0.9, at(x, 1.45, -4.2))
		k:cyl(CREAM, 1.7, 0.5, at(x, 9.55, -4.2))
	end
end

-- Grand fronton : un bloc haut au milieu, deux épaules arrondies, corniche dorée, ampoules,
-- étoile, enseigne et panneau du nom.
local function pediment(k: Kit, wall: Color3, accent: Color3): (Part, Part)
	local look: Look = { solid = true, name = "Pignon", mat = Enum.Material.Marble }
	k:box(wall, 21, 8.1, 1.2, at(0, 15.95, FRONT), look)
	k:box(GOLD, 22, 0.8, 2.3, at(0, 20.3, FRONT), BRASS)
	k:box(CREAM, 15, 0.7, 1.7, at(0, 21, FRONT), { name = "Coin" })
	for _, side in { -1, 1 } do
		k:box(wall, 5.8, 4.4, 1.2, at(side * 13.4, 14.2, FRONT), look)
		k:box(GOLD, 3.2, 0.7, 1.9, at(side * 14.95, 16.7, FRONT), BRASS)
		-- Arrondi entre le milieu et l'épaule (bord doré derrière).
		k:disc(wall, 5.6, 1.1, at(side * 10.5, 16.4, FRONT), look)
		k:disc(GOLD, 6.4, 0.8, at(side * 10.5, 16.4, FRONT), BRASS)
		-- Losange lumineux et ampoules sur les bords.
		suit(k, "diamond", 1.7, light(accent, 0.25), at(side * 9.1, 18.5, FRONT - 0.7), NEON)
		for i = 0, 2 do
			k:ball(BULB, 0.7, at(side * (14 + i * 0.95), 17.3, FRONT - 0.6), NEON)
		end
	end
	for i = 0, 10 do
		k:ball(if i % 2 == 0 then BULB else WHITE, 0.8, at(-10 + i * 2, 20.3, FRONT - 1.3), NEON)
	end
	k:star(rgb(255, 214, 80), 3.6, 0.7, at(0, 22.7, FRONT), { shine = 0.15, smooth = true })
	-- Enseigne du haut (texte ajouté par BaseSystem).
	k:box(GOLD, 14.9, 3.2, 0.4, at(0, 18.35, FRONT - 0.7), BRASS)
	local sign = k:box(rgb(150, 20, 40), 14, 2.5, 0.5, at(0, 18.35, FRONT - 0.85), {
		name = "Enseigne",
		smooth = true,
	})
	-- Panneau du nom du propriétaire.
	k:box(GOLD, 13, 4.6, 0.5, at(0, 14.4, FRONT - 0.8), { shine = 0.2, name = "Cadre" })
	local plate = k:box(rgb(255, 170, 70), 12, 3.7, 0.6, at(0, 14.4, FRONT - 1.05), {
		name = "Panneau",
		smooth = true,
	})
	for _, side in { -1, 1 } do
		k:ball(accent, 1.1, at(side * 6.5, 16.6, FRONT - 1), { shine = 0.15 })
		k:ball(accent, 1.1, at(side * 6.5, 12.2, FRONT - 1), { shine = 0.15 })
	end
	return sign, plate
end

-- Toit : dalle, pans inclinés sur trois côtés, deux petites tourelles au fond et les jouets du
-- casino (deux dés et une pile de jetons).
local function roof(k: Kit, wall: Color3, accent: Color3, colors: { Color3 }, index: number)
	local tile: Look = { solid = true, name = "Toit" }
	k:box(accent, 32.8, 1, 21.95, at(0, 12.5, 9.22), tile)
	k:box(accent, 26.5, 2.55, 17.6, at(0, 14.27, 8.3), tile)
	k:wedge(accent, 26, 2.6, 3, at(0, 14.3, 18.6, 0, 180, 0), tile)
	k:box(GOLD, 25, 0.4, 0.5, at(0, 15.66, 17.05), BRASS)
	for _, side in { -1, 1 } do
		k:wedge(accent, 20.2, 2.6, 3, at(side * 14.7, 14.3, 9.7, 0, -side * 90, 0), tile)
		k:box(GOLD, 0.5, 0.42, 17.2, at(side * 13.3, 15.66, 8.1), BRASS)
		k:group(at(side * 14.3, 13, 18), function()
			k:cyl(wall, 4.5, 4.6, at(0, 2.3, 0), {
				solid = true,
				name = "Mur",
				mat = Enum.Material.Marble,
			})
			k:cyl(GOLD, 4.9, 0.4, at(0, 4.6, 0), BRASS)
			k:oval(accent, 4.7, 4.4, 4.7, at(0, 4.8, 0), { name = "Toit" })
			k:ball(GOLD, 1, at(0, 7.3, 0), BRASS)
			k:disc(BULB, 1.5, 0.4, at(side * 2.15, 2.5, 0, 0, -90, 0), NEON)
		end)
	end
	die(k, 4.4, at(-7.6, ROOF_TOP, 9, 0, 24, 0), rgb(255, 252, 245), rgb(35, 28, 45))
	die(k, 3.4, at(-2.6, ROOF_TOP, 11.4, 0, -18, 0), rgb(235, 60, 80), WHITE)
	for i = 0, 3 do
		chip(
			k,
			colors[(index + i) % #colors + 1],
			5.4,
			0.95,
			at(7.4 + (i % 2) * 0.3, ROOF_TOP + 0.48 + i, 9.4 - (i % 3) * 0.2, 0, i * 28, 0),
			i == 3
		)
	end
end

-- Côtés de la maison : deux médaillons de cartes, une fenêtre sous son store et des fleurs.
local function sides(k: Kit, accent: Color3, colors: { Color3 }, index: number)
	local suits = { { "heart", "diamond" }, { "spade", "club" } }
	for number, side in { -1, 1 } do
		-- Dans ce repère, le mur est à z = 0 et l'extérieur est vers -Z.
		k:group(at(side * (HALF + 0.6), 0, MID, 0, -side * 90, 0), function()
			for i, x in { -5.6, 5.6 } do
				local red = number == 1
				k:disc(GOLD, 4.3, 0.5, at(x, 7.2, -0.1), BRASS)
				k:disc(rgb(48, 30, 74), 3.7, 0.5, at(x, 7.2, -0.2), SMOOTH)
				suit(
					k,
					suits[number][i],
					2.7,
					if red then rgb(255, 75, 100) else rgb(255, 224, 110),
					at(x, 7.2, -0.42)
				)
			end
			-- Fenêtre éclairée.
			k:box(CREAM, 4, 4.4, 0.5, at(0, 6.4, -0.1), { name = "CadrePorte" })
			k:box(rgb(255, 232, 160), 3.3, 3.7, 0.5, at(0, 6.4, -0.18), NEON)
			k:box(CREAM, 0.3, 3.8, 0.5, at(0, 6.4, -0.26), { name = "CadrePorte" })
			k:box(CREAM, 3.4, 0.3, 0.5, at(0, 6.8, -0.23), { name = "CadrePorte" })
			-- Store rayé.
			for i = -2, 2 do
				k:wedge(
					if i % 2 == 0 then accent else WHITE,
					1.02,
					1.5,
					1.9 + (i % 2) * 0.06,
					at(i * 1.02, 9.1, -0.95),
					{ name = if i % 2 == 0 then "Toit" else nil }
				)
			end
			-- Jardinière.
			k:box(rgb(168, 104, 60), 5, 1, 1.3, at(0, 3.7, -0.65), WOOD)
			for i = -1, 1 do
				flower(k, colors[(index + i + 4) % #colors + 1], 0.9, at(i * 1.5, 4.1, -0.65))
			end
		end)
	end
end

-- Façade : fenêtres rondes (les yeux du skin Devil Jackpot) et bacs de fleurs au pied du mur.
local function front(k: Kit, accent: Color3, colors: { Color3 }, index: number)
	for _, side in { -1, 1 } do
		local x = side * 10.6
		k:disc(GOLD, 4.5, 1.5, at(x, 6.7, FRONT), BRASS)
		k:disc(rgb(170, 225, 255), 3.7, 1.7, at(x, 6.7, FRONT), { glass = true, name = "Hublot" })
		k:box(CREAM, 0.26, 3.8, 1.78, at(x, 6.7, FRONT))
		k:box(CREAM, 3.8, 0.26, 1.82, at(x, 6.7, FRONT))
		k:box(accent, 5.6, 1.5, 1.8, at(side * 11.4, 1.75, -2.9), { solid = true })
		k:box(CREAM, 5.9, 0.3, 2.1, at(side * 11.4, 2.5, -2.9))
		for i = -1, 1 do
			if i == 0 then
				k:oval(GREEN, 2.2, 2.1, 1.9, at(side * 11.4, 3.2, -2.9), {
					mat = Enum.Material.Grass,
				})
			else
				flower(
					k,
					colors[(index + i + side + 5) % #colors + 1],
					1.4,
					at(side * 11.4 + i * 1.9, 2.5, -2.9)
				)
			end
		end
	end
end

-- Jardin : tapis rouge et cordons de velours, lampadaires, clôture, fleurs et machines à sous.
local function garden(k: Kit, colors: { Color3 }, index: number)
	k:box(RED, 7, 0.2, 18, at(0, 1.15, -10), { mat = Enum.Material.Fabric, name = "Tapis" })
	for _, side in { -1, 1 } do
		k:box(GOLD, 0.45, 0.25, 18.1, at(side * 3.1, 1.15, -10), BRASS)
		for z = -15, -3, 6 do
			k:cyl(GOLD, 1.3, 0.3, at(side * 4.4, 1.2, z), BRASS)
			k:cyl(GOLD, 0.36, 3, at(side * 4.4, 2.7, z), BRASS)
			k:ball(GOLD, 0.8, at(side * 4.4, 4.3, z), BRASS)
		end
		-- Chaque cordon pend un peu entre deux poteaux.
		for _, z in { -12, -6 } do
			for _, half in { -1, 1 } do
				k:cyl(
					rgb(176, 22, 44),
					0.42,
					3.16,
					at(side * 4.4, 3.42, z + half * 1.5, 90 - half * 17, 0, 0),
					{ mat = Enum.Material.Fabric }
				)
			end
		end
		-- Lampadaire à l'entrée.
		k:group(at(side * 4, 1, -19), function()
			k:cyl(rgb(60, 48, 78), 1.2, 0.6, at(0, 0.3, 0))
			k:cyl(rgb(60, 48, 78), 0.5, 4.4, at(0, 2.5, 0))
			k:cyl(GOLD, 1, 0.3, at(0, 4.6, 0), BRASS)
			k:ball(rgb(255, 236, 170), 1.6, at(0, 5.4, 0), NEON)
			k:cyl(rgb(60, 48, 78), 1.5, 0.3, at(0, 6.1, 0))
			k:cyl(rgb(60, 48, 78), 0.8, 0.4, at(0, 6.4, 0))
		end)
		-- Clôture blanche à pointes et massif de fleurs.
		for i = 0, 4 do
			local z = -19 + i * 4
			k:box(WHITE, 0.6, 2.3, 0.6, at(side * 19, 2.2, z), HARD)
			k:box(WHITE, 0.42, 0.42, 0.42, at(side * 19, 3.34, z, 45, 0, 45))
		end
		k:box(WHITE, 0.3, 0.4, 16.4, at(side * 19, 2.9, -11), HARD)
		k:box(WHITE, 0.3, 0.4, 16.4, at(side * 19, 1.9, -11), HARD)
		for i = 0, 2 do
			flower(
				k,
				colors[(index + i) % #colors + 1],
				1.2 + (i % 2) * 0.4,
				at(side * 18, 1, -16.6 + i * 5)
			)
		end
		slotMachine(k, at(side * 12, 1, -17.7), if side < 0 then RED else rgb(120, 60, 200))
	end
end

-- Intérieur : tapis, lustre, table de roulette qui tourne, boiseries, tableaux et machines.
local function interior(k: Kit, accent: Color3): Part
	local depth = BACK - FRONT
	k:box(rgb(190, 25, 45), 4, 0.12, 14.4, at(0, 1.12, 6.8), { mat = Enum.Material.Fabric })
	for _, side in { -1, 1 } do
		k:box(GOLD, 0.4, 0.18, 14.4, at(side * 2.1, 1.12, 6.8), BRASS)
		k:box(rgb(150, 92, 54), 0.3, 3, depth - 1.4, at(side * 14.3, 3.8, MID), PLANKS)
		k:box(GOLD, 0.4, 0.3, depth - 1.4, at(side * 14.3, 5.4, MID), BRASS)
		slotMachine(
			k,
			at(side * 13, 1.02, 1.9, 0, side * 90, 0),
			if side < 0 then rgb(40, 130, 220) else rgb(230, 120, 30)
		)
		-- Tableaux du mur du fond (ils regardent la porte).
		k:box(GOLD, 3.6, 4, 0.3, at(side * 6.5, 7, 18.3), BRASS)
		k:box(CREAM, 3, 3.4, 0.3, at(side * 6.5, 7, 18.2), SMOOTH)
		suit(
			k,
			if side < 0 then "heart" else "spade",
			2.2,
			if side < 0 then rgb(230, 50, 75) else rgb(45, 38, 58),
			at(side * 6.5, 7, 18.05),
			SMOOTH
		)
		-- Bande lumineuse en haut des murs, dehors.
		k:box(accent, 0.3, 0.5, depth - 2.4, at(side * (HALF + 0.8), WALL - 0.4, MID), NEON)
	end
	k:box(accent, HALF * 2 - 2.4, 0.5, 0.3, at(0, WALL - 0.4, BACK + 0.8), NEON)

	-- Lustre.
	k:cyl(GOLD, 0.3, 1.4, at(0, 11.4, MID), BRASS)
	k:cyl(GOLD, 4.8, 0.36, at(0, 10.5, MID), BRASS)
	k:cyl(GOLD, 2.6, 0.36, at(0, 11, MID), BRASS)
	around(6, 2.1, 0, function(piece)
		k:oval(rgb(255, 244, 205), 0.6, 1, 0.6, at(0, 10, MID) * piece, NEON)
	end)
	local lamp = k:ball(rgb(255, 230, 160), 1.5, at(0, 9.8, MID), { neon = true, name = "Lampe" })
	Build.light(lamp, rgb(255, 220, 160), 18, 1.5)

	-- Table de roulette : le plateau tourne.
	k:group(at(0, 1, 16.4), function()
		k:cyl(rgb(110, 62, 36), 1.3, 2.4, at(0, 1.2, 0), HARD)
		k:cyl(rgb(110, 62, 36), 2.4, 0.4, at(0, 0.2, 0), WOOD)
		k:cyl(rgb(150, 86, 48), 4, 0.5, at(0, 2.6, 0), { solid = true, mat = Enum.Material.Wood })
		k:cyl(rgb(30, 130, 70), 3.6, 0.56, at(0, 2.6, 0))
		local wheel = Instance.new("Model")
		wheel.Name = "Roulette"
		wheel.Parent = k.parent
		k:into(wheel, function()
			k:cyl(GOLD, 2.9, 0.3, at(0, 3, 0), BRASS)
			around(8, 0.95, 3.14, function(piece, i)
				k:box(
					if i == 0
						then rgb(30, 160, 80)
						elseif i % 2 == 0 then rgb(214, 32, 48)
						else rgb(32, 30, 38),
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
		Build.spin(wheel, 1.6)
	end)
	return lamp
end

-- Toute la base : terrain, jardin et casino. index : numéro de la base (couleurs des fleurs et
-- des jetons). size : côté du terrain.
function BaseModels.house(
	center: CFrame,
	index: number,
	accent: Color3,
	colors: { Color3 },
	size: number,
	parent: Model
): House
	local k = Sculpt.new(parent, center, 1, {})
	local h, s = accent:ToHSV()
	local wall = Color3.fromHSV(h, s * 0.45, 1)
	local floor = ground(k, accent, size)
	walls(k, wall)
	canopy(k, accent)
	local sign, plate = pediment(k, wall, accent)
	roof(k, wall, accent, colors, index)
	sides(k, accent, colors, index)
	front(k, accent, colors, index)
	garden(k, colors, index)
	local lamp = interior(k, accent)
	return { floor = floor, sign = sign, plate = plate, lamp = lamp }
end

------------------------------------------------------------------------
-- Agrandissement du terrain
------------------------------------------------------------------------

-- Bande de terrain autour de la base (inner = demi-côté de départ, half = nouveau demi-côté).
function BaseModels.terrace(
	center: CFrame,
	inner: number,
	half: number,
	color: Color3,
	parent: Instance
)
	local k = Sculpt.new(parent, center, 1, {})
	local h, s, v = color:ToHSV()
	local band = half - inner
	local function strip(w: number, d: number, x: number, z: number)
		k:box(Color3.fromHSV(h, s, v * 0.7), w, 1, d, at(x, 0.4, z), { solid = true, name = "Sol" })
		k:box(
			Color3.fromHSV(h, s * 0.25, 1),
			w - 1.5,
			1.01,
			d - 1.5,
			at(x, 0.55, z),
			{ solid = true, name = "Dessus" }
		)
	end
	for _, side in { -1, 1 } do
		strip(half * 2, band, 0, side * (inner + band / 2))
		strip(band, inner * 2, side * (inner + band / 2), 0)
		for _, z in { -1, 1 } do
			bollard(k, color, at(side * (half - 0.9), 0.95, z * (half - 0.9)))
		end
	end
end

-- Kiosque au-dessus d'un établi du jardin : quatre poteaux, toit rayé à deux pans et
-- faîtage doré. frame = le milieu de l'établi.
function BaseModels.kiosk(frame: CFrame, color: Color3, parent: Instance)
	local k = Sculpt.new(parent, frame, 1, {})
	for _, x in { -4.9, 4.9 } do
		for _, z in { -3.3, 3.3 } do
			k:cyl(WHITE, 0.66, 9, at(x, 3.2, z), HARD)
			k:cyl(GOLD, 1.2, 0.7, at(x, -1, z), BRASS)
		end
	end
	local n = 5
	local w = 11.4 / n
	for i = 0, n - 1 do
		local x = -5.7 + (i + 0.5) * w
		local tint = if i % 2 == 0 then color else WHITE
		for _, side in { -1, 1 } do
			local turn = if side < 0 then 0 else 180
			local out = 4.5 + (i % 2) * 0.05
			k:wedge(tint, w, 2.6 + (i % 2) * 0.04, out, at(x, 9, side * out / 2, 0, turn, 0), HARD)
			-- Bande qui pend au bord du toit, une sur deux plus longue.
			local hang = 0.8 + (i % 2) * 0.45
			k:box(tint, w, hang, 0.26, at(x, 7.71 - hang / 2, side * 4.36))
		end
	end
	k:cyl(GOLD, 0.7, 11.9, at(0, 10.35, 0, 0, 0, 90), BRASS)
	for _, side in { -1, 1 } do
		k:ball(GOLD, 1.2, at(side * 6, 10.35, 0), BRASS)
	end
end

------------------------------------------------------------------------
-- Socles des décorations
------------------------------------------------------------------------

-- Socle d'une décoration (posé sur `frame`, son dessus est à `height`). free : place encore
-- vide, avec un « + » lumineux. Renvoie la pièce qui porte l'étiquette.
function BaseModels.pedestal(
	frame: CFrame,
	height: number,
	color: Color3,
	free: boolean,
	parent: Instance
): Part
	local k = Sculpt.new(parent, frame, 1, {})
	local body = k:box(rgb(244, 236, 220), 4.2, height, 4.2, at(0, height / 2, 0), {
		solid = true,
		name = "Socle",
	})
	k:box(GOLD, 4.5, 0.22, 4.5, at(0, 0.15, 0), BRASS)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			k:cyl(color, 0.8, height + 0.16, at(x * 2.05, (height + 0.16) / 2, z * 2.05))
		end
	end
	if free then
		local glow = light(color, 0.4)
		local look: Look = { neon = true, alpha = 0.3 }
		k:cyl(glow, 2.8, 0.06, at(0, height + 0.03, 0), { neon = true, alpha = 0.65 })
		k:box(glow, 1.7, 0.1, 0.42, at(0, height + 0.06, 0), look)
		k:box(glow, 0.42, 0.12, 1.7, at(0, height + 0.06, 0), look)
	end
	return body
end

------------------------------------------------------------------------
-- Skin Levy : les échecs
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

local function chessPawn(k: Kit, color: Color3)
	chessFoot(k, color)
	k:cyl(color, 1.8, 2.6, at(0, 3.2, 0), PIECE)
	k:cyl(color, 2.7, 0.4, at(0, 4.6, 0), PIECE)
	k:ball(color, 2.5, at(0, 5.7, 0), PIECE)
end

-- Pièces géantes sur le toit, damier sur le fronton, pion et pendule sur les épaules du fronton.
function BaseModels.chess(center: CFrame, parent: Instance)
	local k = Sculpt.new(parent, center, 1, {})
	for _, side in { -1, 1 } do
		for col = 0, 5 do
			for row = 0, 2 do
				if (col + row) % 2 == 0 then
					k:box(
						CHESS_BLACK,
						1.34,
						1.34,
						0.2,
						at(side * (7.6 + col * 1.4), 12.9 + row * 1.4, -1.72),
						SMOOTH
					)
				end
			end
		end
	end
	k:group(at(9.8, ROOF_TOP, 14.4), function()
		chessKing(k, CHESS_BLACK)
	end)
	k:group(at(-9.8, ROOF_TOP, 14.4), function()
		chessRook(k, CHESS_WHITE)
	end)
	local small = Sculpt.new(parent, center * at(-14.9, 17.05, -1), 0.62, {})
	chessPawn(small, CHESS_WHITE)
	-- Pendule d'échecs (deux cadrans et deux boutons).
	k:group(at(14.9, 17.05, -1), function()
		k:box(rgb(120, 74, 44), 3.4, 0.4, 1.7, at(0, 0.2, 0), WOOD)
		k:box(CHESS_BLACK, 3.1, 1.9, 1.4, at(0, 1.3, 0), PIECE)
		for _, x in { -0.75, 0.75 } do
			k:disc(GOLD, 1.36, 0.2, at(x, 1.3, -0.68), METAL)
			k:disc(WHITE, 1.14, 0.24, at(x, 1.3, -0.7), SMOOTH)
			k:box(
				CHESS_BLACK,
				0.12,
				0.5,
				0.1,
				at(x, 1.3, -0.82, 0, 0, x * 60) * at(0, 0.2, 0),
				SMOOTH
			)
			k:cyl(rgb(230, 60, 60), 0.5, 0.4, at(x, 2.4, 0), SMOOTH)
		end
	end)
end

------------------------------------------------------------------------
-- Skin Devil Jackpot
------------------------------------------------------------------------

-- Casino du diable (skin "inferno", vendu sous le nom Devil Jackpot) : flammes sur le toit,
-- cornes de diable, « 7 » de machine à sous sur le fronton, néons magenta, fenêtres vert fluo,
-- grande porte rouge grande ouverte (on doit toujours pouvoir entrer) et plaque de crédit sur le
-- côté. Clin d'œil à ANTONBLAST par les couleurs et l'ambiance seulement : les formes sont les
-- nôtres. Choix de Nephos du 15/12 : la façade est une tête de démon. Les fenêtres rondes sont
-- les yeux, l'auvent et ses crocs sont la bouche et un tapis rose sort comme une langue.
function BaseModels.devil(center: CFrame, parent: Instance)
	local k = Sculpt.new(parent, center, 1, {})
	local orange = rgb(255, 110, 30)
	local magenta = rgb(255, 60, 180)
	local tooth = rgb(255, 250, 240)
	local brow = rgb(60, 10, 20)

	local function fire(part: BasePart, size: number)
		local effect = Instance.new("Fire")
		effect.Size = size
		effect.Heat = size + 3
		effect.Color = orange
		effect.SecondaryColor = rgb(255, 210, 80)
		effect.Parent = part
	end
	local function ghost(cf: CFrame): Part
		return k:box(WHITE, 0.5, 0.5, 0.5, cf, { alpha = 1, shadow = false })
	end

	-- Grandes flammes sur le toit (avec du vrai feu Roblox) et petites flammes sur le fronton,
	-- sauf au milieu (là où s'affiche le nom du propriétaire).
	for _, x in { -11.4, 11.4 } do
		for _, z in { 2.4, 15 } do
			k:cyl(brow, 3, 0.5, at(x, ROOF_TOP + 0.25, z))
			k:flame(5, at(x, ROOF_TOP + 0.4, z))
			fire(ghost(at(x, ROOF_TOP + 1, z)), 7)
		end
	end
	for _, x in { -5, 5 } do
		k:flame(2.2, at(x, 21.3, -1))
	end
	-- Cornes : elles partent en s'écartant puis remontent, avec des anneaux plus foncés.
	for _, side in { -1, 1 } do
		k:tube(
			{ rgb(205, 24, 46), rgb(160, 14, 40) },
			{ 1.25, 1.15, 1, 0.8, 0.56, 0.3 },
			5.6,
			-62,
			at(side * 9, 20.6, -1, 0, side * 90, 0) * at(0, 0, 0, 42, 0, 0),
			{ shine = 0.12, smooth = true }
		)
	end
	-- Deux rouleaux de machine à sous avec un gros « 7 » de chaque côté du panneau du nom.
	for _, side in { -1, 1 } do
		k:group(at(side * 10, 14.6, -1.7), function()
			k:box(GOLD, 3.7, 4.3, 0.4, at(0, 0, 0), BRASS)
			k:box(rgb(205, 25, 50), 3.2, 3.8, 0.5, at(0, 0, -0.1))
			local window = k:box(rgb(255, 250, 235), 2.4, 3, 0.4, at(0, 0, -0.26), SMOOTH)
			Build.label(window, "7", { Enum.NormalId.Front }, rgb(205, 25, 50), rgb(90, 10, 20))
		end)
	end
	-- Traits de néon magenta en haut et en bas des murs.
	for _, y in { 2.6, 11.55 } do
		for _, side in { -1, 1 } do
			k:box(magenta, 0.3, 0.4, 17.6, at(side * 15.75, y, 9), NEON)
			k:box(
				if y < 5 then rgb(255, 40, 60) else magenta,
				if y < 5 then 5.4 else 5,
				0.4,
				0.3,
				at(side * 10.9, y, -1.75),
				NEON
			)
		end
		k:box(magenta, 27.4, 0.4, 0.3, at(0, y, 19.75), NEON)
	end
	-- Yeux : blanc, iris vert fluo, pupille fendue et sourcil en colère.
	for _, side in { -1, 1 } do
		k:group(at(side * 10.6, 6.7, -2), function()
			k:disc(tooth, 5.3, 0.3, at(0, 0, 0), SMOOTH)
			k:disc(rgb(110, 255, 120), 3.7, 0.3, at(-side * 0.3, -0.1, -0.1), NEON)
			k:oval(rgb(20, 10, 15), 0.9, 3, 0.4, at(-side * 0.4, -0.1, -0.26), SMOOTH)
			k:disc(WHITE, 0.6, 0.2, at(-side * 0.4 + 0.75, 0.75, -0.26), NEON)
			k:box(brow, 5.8, 1.2, 0.8, at(0, 2.35, -0.3, 0, 0, side * 18), SMOOTH)
		end)
	end
	-- Crocs : ils pendent de l'auvent. Ceux du bas sortent du sol de chaque côté du tapis.
	for _, t in { { -6, 1.7, 2.3 }, { -3.8, 1.2, 1.3 }, { -1.5, 1.2, 1.3 }, { 1.5, 1.2, 1.3 } } do
		k:tri(tooth, t[2], t[3], 0.5, at(t[1], 9.9, -4.8, 0, 0, 180), SMOOTH)
	end
	k:tri(tooth, 1.2, 1.3, 0.5, at(3.8, 9.9, -4.8, 0, 0, 180), SMOOTH)
	k:tri(tooth, 1.7, 2.3, 0.5, at(6, 9.9, -4.8, 0, 0, 180), SMOOTH)
	for _, x in { -6.2, 6.2 } do
		k:tri(tooth, 1.5, 2, 0.5, at(x, 1, -4.8), SMOOTH)
	end
	-- Langue : tapis rose qui sort de la porte, bout arrondi et trait plus foncé au milieu.
	local tongue = rgb(255, 95, 130)
	k:box(tongue, 5, 0.2, 8.6, at(0, 1.24, -5.8), SMOOTH)
	k:cyl(tongue, 5, 0.17, at(0, 1.24, -10.1), SMOOTH)
	k:box(rgb(215, 60, 95), 0.4, 0.26, 9.4, at(0, 1.24, -6.4), SMOOTH)
	-- Grande porte rouge à deux battants, grands ouverts vers l'extérieur.
	for _, side in { -1, 1 } do
		k:group(at(side * 5.5, 5, -3.1), function()
			k:box(rgb(205, 25, 50), 0.5, 7.7, 2.7, at(0, 0, 0), { shine = 0.1 })
			for _, y in { -3.5, 3.5 } do
				k:box(GOLD, 0.66, 0.4, 2.76, at(0, y, 0), BRASS)
			end
			k:box(GOLD, 0.7, 7.76, 0.36, at(0, 0, -1.25), BRASS)
			k:box(GOLD, 0.72, 1.3, 1.3, at(0, 1, 0.1, 45, 0, 0), NEON)
			k:cyl(GOLD, 0.45, 1.1, at(0, -0.6, -0.7, 0, 0, 90), BRASS)
		end)
	end
	-- Feu sur les lampadaires de l'entrée et lueur rouge-rose sur le toit.
	for _, side in { -1, 1 } do
		fire(ghost(at(side * 4, 7.4, -19)), 3)
	end
	local glow = ghost(at(0, ROOF_TOP + 3, 9))
	Build.light(glow, rgb(255, 70, 120), 32, 2)
	Build.particles(glow, rgb(255, 150, 50), {
		Rate = 8,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(3, 6),
		SpreadAngle = Vector2.new(60, 60),
		Lifetime = NumberRange.new(1.5, 2.5),
	})
	-- Plaque de crédit sur le côté droit de la maison (cadre doré, texte blanc).
	k:box(GOLD, 0.3, 2, 6.3, at(15.75, 3.95, 3.4), BRASS)
	local plaque = k:box(rgb(45, 15, 60), 0.4, 1.7, 6, at(15.8, 3.95, 3.4), SMOOTH)
	Build.label(
		plaque,
		"Inspired by ANTONBLAST\nby Summitsphere",
		{ Enum.NormalId.Right },
		WHITE,
		rgb(20, 5, 30)
	)
end

return BaseModels
