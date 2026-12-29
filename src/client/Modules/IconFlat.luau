--!strict
-- Les toutes petites icônes (24/12) : le trèfle de la chance, le cadenas, les onglets...
--
-- Une image en 3D n'a pas de bords lissés : à moins de 30 pixels, elle faisait des escaliers
-- (test dans Studio du 24/12). Ici, le dessin est fait avec des Frames arrondies, que Roblox
-- lisse tout seul : c'est net à toutes les tailles, et plus léger.
--
-- Une icône = une liste de formes { couleur, x, y, largeur, hauteur, arrondi, sansContour },
-- dans un carré de 100 (0, 0 = le milieu, y vers le bas). Arrondi 1 = rond ou gélule, 0 = carré.
-- Pas de rotation : Roblox ne coupe pas les formes tournées quand une liste défile.
--
-- Passer par HudKit.smallIcon, qui prend l'icône 3D si le nom n'est pas ici.

local IconFlat = {}

type Shape = { any }

local rgb = Color3.fromRGB
local OUTLINE = rgb(38, 24, 62)
local OUTLINE_WIDTH = 8

local WHITE = rgb(255, 255, 255)
local GOLD, PALE, DEEP = rgb(255, 200, 52), rgb(255, 232, 140), rgb(236, 152, 30)
local GREEN, LIME = rgb(66, 196, 92), rgb(140, 236, 128)
local RED, PINK = rgb(255, 78, 88), rgb(255, 112, 178)
local PURPLE, LILAC = rgb(164, 100, 248), rgb(222, 186, 255)
local BLUE, SKY = rgb(74, 152, 255), rgb(150, 220, 255)
local ORANGE, WOOD = rgb(255, 140, 44), rgb(178, 108, 60)
local STEEL, CREAM = rgb(206, 208, 226), rgb(255, 246, 228)

-- Pièce d'or vue de face.
local function coin(x: number, y: number, d: number): { Shape }
	return {
		{ DEEP, x, y, d, d, 1 },
		{ PALE, x, y, d * 0.76, d * 0.76, 1, true },
		{ GOLD, x, y, d * 0.58, d * 0.58, 1, true },
		{ WHITE, x, y, d * 0.14, d * 0.34, 1, true },
	}
end

local function join(...: { Shape }): { Shape }
	local all: { Shape } = {}
	for _, list in { ... } do
		for _, shape in list do
			table.insert(all, shape)
		end
	end
	return all
end

local function padlock(lift: number): { Shape }
	return {
		{ STEEL, 0, -18 - lift, 50, 60, 1 },
		{ OUTLINE, 0, -14 - lift, 24, 44, 1, true },
		{ GOLD, 0, 18, 72, 54, 0.35 },
		{ PALE, 0, 2, 58, 10, 1, true },
		{ OUTLINE, 0, 15, 17, 17, 1, true },
		{ OUTLINE, 0, 24, 9, 22, 1, true },
	}
end

local ICONS: { [string]: { Shape } } = {
	-- Trèfle à quatre feuilles : deux ronds par feuille.
	luck = {
		{ rgb(44, 146, 72), 8, 34, 11, 30, 1 },
		{ GREEN, -13, -29, 32, 32, 1 },
		{ GREEN, -29, -13, 32, 32, 1 },
		{ GREEN, 13, 13, 32, 32, 1 },
		{ GREEN, 29, -13, 32, 32, 1 },
		{ GREEN, 13, -29, 32, 32, 1 },
		{ GREEN, 29, 9, 32, 32, 1 },
		{ GREEN, -29, 9, 32, 32, 1 },
		{ GREEN, -13, 19, 32, 32, 1 },
		{ GREEN, 0, -3, 46, 42, 0.5, true },
		{ LIME, -22, -22, 20, 20, 1, true },
		{ LIME, 22, -22, 20, 20, 1, true },
		{ LIME, -22, 13, 20, 20, 1, true },
		{ LIME, 22, 13, 20, 20, 1, true },
	},
	coins = join(coin(18, -12, 60), coin(-14, 12, 64)),
	coinBag = join({
		{ WOOD, 0, 18, 78, 62, 0.8 },
		{ WOOD, 0, -10, 46, 40, 0.8, true },
		{ WOOD, 0, -34, 48, 18, 0.7 },
		{ RED, 0, -20, 40, 12, 1 },
	}, coin(0, 20, 42)),
	-- Potion.
	boost = {
		{ PURPLE, 0, 16, 76, 66, 0.9 },
		{ SKY, 0, -22, 28, 34, 0.3 },
		{ WOOD, 0, -40, 34, 14, 0.5 },
		{ LILAC, 0, 0, 60, 16, 1, true },
		{ WHITE, -20, 16, 12, 24, 1, true },
		{ PINK, 10, 22, 16, 16, 1, true },
		{ PINK, 22, 6, 9, 9, 1, true },
	},
	lock = padlock(0),
	unlock = padlock(12),
	egg = {
		{ CREAM, 0, 10, 72, 74, 1 },
		{ CREAM, 0, -10, 56, 72, 1 },
		{ CREAM, 0, 10, 72, 74, 1, true },
		{ PINK, -16, 0, 20, 20, 1, true },
		{ PINK, 18, 20, 22, 22, 1, true },
		{ PURPLE, 14, -18, 14, 14, 1, true },
		{ PURPLE, -12, 30, 12, 12, 1, true },
	},
	gift = {
		{ GOLD, -17, -34, 32, 24, 1 },
		{ GOLD, 17, -34, 32, 24, 1 },
		{ PINK, 0, 22, 74, 50, 0.2 },
		{ rgb(255, 150, 200), 0, -10, 88, 26, 0.35 },
		{ GOLD, 0, 12, 17, 70, 0, true },
	},
	-- Giant Mimic : un coffre violet avec des yeux, des dents et la langue.
	mimic = {
		{ PURPLE, 0, -20, 86, 52, 0.7 },
		{ PURPLE, 0, 28, 82, 40, 0.25 },
		{ PURPLE, 0, -6, 86, 24, 0.1, true },
		{ rgb(112, 18, 52), 0, 10, 72, 14, 0.2, true },
		{ GOLD, 0, 3, 90, 9, 0.5, true },
		{ WHITE, -26, 12, 13, 13, 0.4, true },
		{ WHITE, 26, 12, 13, 13, 0.4, true },
		{ PINK, 0, 22, 26, 30, 1, true },
		{ PALE, -19, -20, 26, 28, 1, true },
		{ PALE, 19, -20, 26, 28, 1, true },
		{ OUTLINE, -15, -18, 12, 17, 1, true },
		{ OUTLINE, 15, -18, 12, 17, 1, true },
	},
	ticket = {
		{ GOLD, 0, 0, 94, 58, 0.25 },
		{ PALE, 0, 0, 62, 40, 0.3, true },
		{ OUTLINE, -47, 0, 20, 20, 1, true },
		{ OUTLINE, 47, 0, 20, 20, 1, true },
		{ DEEP, 0, -8, 44, 9, 1, true },
		{ DEEP, 0, 8, 30, 9, 1, true },
	},
	-- Roue : un disque et ses cases de couleur.
	wheel = {
		{ GOLD, 0, 0, 92, 92, 1 },
		{ WHITE, 0, 0, 74, 74, 1, true },
		{ RED, 0, -24, 24, 24, 1, true },
		{ BLUE, 21, -12, 24, 24, 1, true },
		{ GREEN, 21, 12, 24, 24, 1, true },
		{ ORANGE, 0, 24, 24, 24, 1, true },
		{ PURPLE, -21, 12, 24, 24, 1, true },
		{ PINK, -21, -12, 24, 24, 1, true },
		{ OUTLINE, 0, 0, 28, 28, 1, true },
		{ PALE, 0, 0, 18, 18, 1, true },
	},
	crown = {
		{ GOLD, -34, 2, 17, 50, 0.5 },
		{ GOLD, 0, -8, 19, 62, 0.5 },
		{ GOLD, 34, 2, 17, 50, 0.5 },
		{ RED, -34, -22, 22, 22, 1 },
		{ BLUE, 0, -34, 24, 24, 1 },
		{ RED, 34, -22, 22, 22, 1 },
		{ GOLD, 0, 24, 86, 34, 0.35 },
		{ PALE, 0, 32, 74, 10, 1, true },
	},
	pets = {
		{ WHITE, -34, -2, 25, 34, 1 },
		{ WHITE, 34, -2, 25, 34, 1 },
		{ WHITE, -13, -28, 25, 36, 1 },
		{ WHITE, 13, -28, 25, 36, 1 },
		{ WHITE, 0, 22, 66, 50, 0.9 },
		{ PINK, 0, 24, 40, 28, 0.9, true },
		{ PINK, -34, -2, 11, 17, 1, true },
		{ PINK, 34, -2, 11, 17, 1, true },
		{ PINK, -13, -28, 11, 18, 1, true },
		{ PINK, 13, -28, 11, 18, 1, true },
	},
	-- Sac à dos.
	inventory = {
		{ WOOD, 0, -34, 34, 28, 0.8 },
		{ ORANGE, 0, 8, 74, 76, 0.4 },
		{ rgb(255, 186, 96), 0, -12, 74, 34, 0.7, true },
		{ PALE, 0, 24, 48, 30, 0.4, true },
		{ WOOD, 0, 2, 14, 18, 0.4, true },
	},
	fire = {
		{ RED, 0, 16, 72, 66, 0.95 },
		{ RED, 4, -14, 34, 68, 1 },
		{ RED, -22, -2, 22, 44, 1 },
		{ RED, 4, 4, 40, 60, 1, true },
		{ ORANGE, 0, 20, 50, 48, 1, true },
		{ ORANGE, 4, -2, 20, 44, 1, true },
		{ PALE, 0, 28, 28, 30, 1, true },
	},
	-- Phénix : deux ailes de flammes et une tête.
	rebirth = {
		{ RED, -30, -12, 26, 56, 1 },
		{ RED, 30, -12, 26, 56, 1 },
		{ ORANGE, -18, 4, 26, 46, 1 },
		{ ORANGE, 18, 4, 26, 46, 1 },
		{ RED, 0, 32, 20, 32, 1 },
		{ ORANGE, 0, 8, 40, 52, 1 },
		{ PALE, 0, 14, 22, 30, 1, true },
		{ ORANGE, 0, -24, 34, 34, 1 },
		{ OUTLINE, -8, -26, 8, 9, 1, true },
		{ OUTLINE, 8, -26, 8, 9, 1, true },
		{ PALE, 0, -17, 9, 10, 0.6, true },
	},
	-- Réveil : l'argent gagné pendant qu'on dort.
	offline = {
		{ RED, -26, -32, 32, 28, 1 },
		{ RED, 26, -32, 32, 28, 1 },
		{ BLUE, 0, 6, 84, 84, 1 },
		{ WHITE, 0, 6, 62, 62, 1, true },
		{ OUTLINE, 0, -4, 9, 28, 1, true },
		{ OUTLINE, 9, 6, 26, 9, 1, true },
	},
	trophy = {
		{ DEEP, 0, -16, 92, 32, 1 },
		{ OUTLINE, 0, -16, 72, 14, 1, true },
		{ WOOD, 0, 38, 54, 18, 0.4 },
		{ DEEP, 0, 22, 16, 22, 0 },
		{ GOLD, 0, -14, 56, 62, 0.6 },
		{ GOLD, 0, -32, 56, 24, 0.2, true },
		{ PALE, -14, -16, 11, 32, 1, true },
	},
	-- Flèche vers le haut.
	upgrades = {
		{ GREEN, 0, -34, 22, 20, 1 },
		{ GREEN, 0, -22, 50, 20, 1 },
		{ GREEN, 0, -9, 78, 20, 1 },
		{ GREEN, 0, 20, 36, 54, 0.3 },
		{ GREEN, 0, -18, 34, 30, 0.6, true },
		{ LIME, 0, 14, 14, 52, 1, true },
	},
}

local templates: { [string]: Frame } = {}

local function build(shapes: { Shape }): Frame
	local all = Instance.new("Frame")
	all.Name = "Dessin"
	all.BackgroundTransparency = 1
	all.Size = UDim2.fromScale(1, 1)
	local function shape(item: Shape, grow: number, color: Color3, zIndex: number)
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5 + item[2] / 108, 0.5 + item[3] / 108)
		frame.Size = UDim2.fromScale((item[4] + grow) / 108, (item[5] + grow) / 108)
		frame.BackgroundColor3 = color
		frame.BorderSizePixel = 0
		frame.ZIndex = zIndex
		if item[6] > 0 then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(item[6] / 2, 0)
			corner.Parent = frame
		end
		frame.Parent = all
	end
	for index, item in shapes do
		if not item[7] then
			shape(item, OUTLINE_WIDTH * 2, OUTLINE, 1)
		end
		shape(item, 0, item[1], index + 1)
	end
	return all
end

function IconFlat.has(name: string): boolean
	return ICONS[name] ~= nil
end

-- Met le dessin `name` dans ce Frame (à la place du précédent). Inconnu ou "" = vide.
function IconFlat.show(holder: Frame, name: string)
	if holder:GetAttribute("Icone") == name then
		return
	end
	holder:SetAttribute("Icone", name)
	holder:ClearAllChildren()
	local shapes = ICONS[name]
	if not shapes then
		return
	end
	local template = templates[name]
	if not template then
		template = build(shapes)
		templates[name] = template
	end
	template:Clone().Parent = holder
end

function IconFlat.create(name: string): Frame
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	IconFlat.show(holder, name)
	return holder
end

return IconFlat
