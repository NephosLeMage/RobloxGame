--!strict
-- Les icônes de l'interface, dessinées en 3D avec des Parts (24/12, demandes de Nephos : « des
-- fois les images partent du HUD » et « fais de meilleures images »).
--
-- Avant, chaque icône était une image en ligne : si Roblox mettait du temps à la charger (ou la
-- vidait de la mémoire du téléphone), le bouton restait vide. Ici, rien à télécharger : l'icône
-- est toujours là. Elle a aussi un vrai contour sombre, comme un autocollant.
--
-- Une icône = une fonction dans DRAW (ou WORLDS pour les mondes). On dessine autour de
-- (0, 0, 0), dans un carré d'environ 10 studs, face à -Z.
-- ATTENTION : vue de face, la droite de l'écran est du côté des x négatifs.
--
-- L'interface passe par HudKit.icon et HudKit.setIcon, qui gardent aussi l'image à jour.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local IconModels = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark = Sculpt.at, Sculpt.light, Sculpt.dark
local rgb = Color3.fromRGB
local WHITE, GOLD, NEON = Sculpt.WHITE, Sculpt.GOLD, Sculpt.NEON

local OUTLINE = rgb(38, 24, 62) -- couleur du contour
local OUTLINE_WIDTH = 0.36 -- largeur du contour (le dessin fait environ 10)
-- Autour du contour, un bord à moitié transparent : Roblox ne lisse pas les bords d'une image 3D,
-- et sans lui on voyait des escaliers (test dans Studio du 24/12).
local SOFT_WIDTH = 0.16
local INK = rgb(52, 36, 78)
local CREAM = rgb(255, 246, 226)
local PALE_GOLD = rgb(255, 228, 120)
local DEEP_GOLD = rgb(240, 160, 30)
local RED = rgb(255, 78, 88)
local PINK = rgb(255, 120, 186)
local ORANGE = rgb(255, 146, 46)
local GREEN = rgb(92, 214, 92)
local LEAF = rgb(64, 176, 80)
local BLUE = rgb(74, 152, 255)
local SKY = rgb(120, 214, 255)
local PURPLE = rgb(164, 100, 248)
local WOOD = rgb(188, 118, 66)
local STONE = rgb(172, 174, 192)
local SNOW = rgb(246, 251, 255)

------------------------------------------------------------------------
-- Petits dessins qui reviennent
------------------------------------------------------------------------

-- Un trait épais entre deux points vus de face (z = profondeur du milieu).
local function bar(
	k: Kit,
	color: Color3,
	x1: number,
	y1: number,
	x2: number,
	y2: number,
	width: number,
	depth: number,
	z: number?
)
	local dx, dy = x2 - x1, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy)
	local turn = math.deg(math.atan2(dy, dx))
	local place = at((x1 + x2) / 2, (y1 + y2) / 2, z or 0, 0, 0, turn)
	k:box(color, length, width, depth, place)
end

-- Une pièce d'or debout, avec une étoile.
local function coin(k: Kit, d: number, cf: CFrame)
	k:disc(DEEP_GOLD, d, d * 0.2, cf)
	k:disc(GOLD, d * 0.94, d * 0.24, cf)
	k:disc(DEEP_GOLD, d * 0.76, d * 0.27, cf)
	k:disc(PALE_GOLD, d * 0.7, d * 0.3, cf)
	k:star(rgb(255, 250, 214), d * 0.56, d * 0.34, cf)
end

-- Une feuille en cœur du trèfle, la pointe au milieu de la fleur.
local function cloverLeaf(k: Kit, color: Color3, cf: CFrame)
	for _, side in { -1, 1 } do
		k:oval(color, 2.9, 4.1, 1.7, cf * at(side * 0.95, 2.6, 0, 0, 0, side * -24))
	end
	k:oval(light(color, 0.35), 0.7, 2.2, 0.6, cf * at(0, 2.2, -0.75))
end

local function clover(k: Kit, colors: { Color3 })
	bar(k, dark(colors[1], 0.25), 0, -0.4, -2.6, -5, 1, 0.9, 0.3)
	for i = 0, 3 do
		cloverLeaf(k, colors[i % #colors + 1], at(0, 0.6, 0, 0, 0, 45 + i * 90))
	end
end

local function bow(k: Kit, color: Color3, cf: CFrame)
	for _, side in { -1, 1 } do
		k:oval(color, 3.3, 2.1, 1.8, cf * at(side * 1.7, 0.6, 0, 0, 0, side * 24))
		k:oval(dark(color, 0.2), 1.5, 0.9, 0.6, cf * at(side * 1.9, 0.7, -0.75, 0, 0, side * 24))
	end
	k:ball(light(color, 0.2), 1.6, cf * at(0, 0.2, -0.5))
end

local function giftBox(k: Kit, body: Color3, ribbon: Color3)
	k:box(body, 7.6, 5, 6.4, at(0, -2.3, 0))
	k:box(light(body, 0.16), 8.6, 2, 7.4, at(0, 0.9, 0))
	k:box(ribbon, 1.7, 5.02, 6.7, at(0, -2.3, 0))
	k:box(ribbon, 1.9, 2.1, 7.7, at(0, 0.9, 0))
	k:box(ribbon, 7.9, 5.04, 1.7, at(0, -2.3, 0))
	k:box(ribbon, 8.9, 2.12, 1.9, at(0, 0.9, 0))
	bow(k, ribbon, at(0, 2.5, -0.6))
end

local function arrow(k: Kit, color: Color3)
	local top = light(color, 0.35)
	k:tri(color, 9.4, 5.4, 2.4, at(0, -0.4, 0))
	k:box(color, 4.2, 4.8, 2.4, at(0, -2.6, 0))
	k:tri(top, 6, 3.4, 2.9, at(0, 0.3, 0))
	k:box(top, 2.2, 4, 2.86, at(0, -1.7, 0))
end

local function paw(k: Kit, fur: Color3, pad: Color3)
	k:oval(fur, 7.6, 6.4, 2.4, at(0, -1.7, 0))
	for i, spot in { { 3.7, 1.7, -24 }, { 1.4, 3.6, -8 }, { -1.4, 3.6, 8 }, { -3.7, 1.7, 24 } } do
		k:oval(fur, 2.9, 3.6, 2.2, at(spot[1], spot[2], 0, 0, 0, spot[3]))
		k:oval(
			pad,
			1.7,
			2.2,
			1.2,
			at(spot[1] * 0.98, spot[2] + 0.1, -0.85 - i * 0.02, 0, 0, spot[3])
		)
	end
	k:oval(pad, 4.6, 3.4, 1.4, at(0, -2, -0.85))
	for _, side in { -1, 1 } do
		k:oval(pad, 2.3, 2.3, 1.3, at(side * 1.4, -2.7, -0.82))
	end
end

local function crown(k: Kit, gold: Color3)
	k:cyl(gold, 9, 2.4, at(0, -2.6, 0))
	k:cyl(light(gold, 0.3), 9.3, 0.8, at(0, -3.5, 0))
	for _, spike in { { 0, 0, 5.6 }, { 3.2, 0.9, 4.6 }, { -3.2, 0.9, 4.6 } } do
		k:tri(gold, 3.4, spike[3], 1.4, at(spike[1], -1.6, -3.6 + spike[2]))
		k:ball(
			if spike[1] == 0 then RED else SKY,
			1.7,
			at(spike[1], spike[3] - 1.5, -3.6 + spike[2])
		)
	end
	for _, x in { -2.6, 0, 2.6 } do
		k:ball(if x == 0 then SKY else RED, 1.3, at(x, -2.4, -4.4 + math.abs(x) * 0.25))
	end
end

local function chest(k: Kit)
	local wood, band = rgb(196, 112, 54), GOLD
	k:box(wood, 9, 4.2, 6, at(0, -2.4, 0))
	k:cyl(light(wood, 0.1), 6, 9, at(0, 0.3, 0, 0, 0, 90))
	for _, x in { -3.6, 3.6 } do
		k:box(band, 1.3, 4.4, 6.3, at(x, -2.4, 0))
		k:cyl(band, 6.4, 1.3, at(x, 0.3, 0, 0, 0, 90))
	end
	k:box(dark(wood, 0.5), 9.1, 0.6, 6.2, at(0, -0.2, 0))
	k:box(band, 2.6, 2.8, 0.9, at(0, -0.6, -3.1))
	k:disc(INK, 0.9, 0.4, at(0, -0.3, -3.5))
	k:box(INK, 0.4, 1, 0.4, at(0, -0.9, -3.5))
end

local function padlock(k: Kit, body: Color3, open: boolean)
	local shackle = rgb(206, 212, 228)
	k:group(if open then at(2.4, 1.5, 0, 0, 0, -26) else at(0, 0, 0), function()
		for _, x in { -2.2, 2.2 } do
			k:cyl(shackle, 1.4, 3, at(x, 1, 0))
		end
		for i = 0, 6 do
			local a = i / 6 * math.pi
			k:ball(shackle, 1.45, at(math.cos(a) * 2.2, 2.4 + math.sin(a) * 2.1, 0))
		end
	end)
	k:box(body, 7.6, 6, 3.2, at(0, -2.2, 0))
	k:box(light(body, 0.3), 6.4, 4.8, 3.5, at(0, -2.2, 0))
	k:disc(INK, 1.8, 0.6, at(0, -1.6, -1.7))
	k:box(INK, 0.8, 2, 0.6, at(0, -2.8, -1.7))
end

local function shoe(k: Kit)
	-- La pointe est à droite de l'écran (x négatifs).
	k:box(WHITE, 9, 1.3, 3.6, at(0, -3, 0))
	k:oval(WHITE, 3.4, 1.8, 3.6, at(-4, -2.9, 0))
	k:oval(RED, 7.4, 4, 3.5, at(-1.2, -1.5, 0, 0, 0, 10))
	k:box(RED, 3.6, 4.4, 3.2, at(2.4, -0.3, 0))
	k:oval(light(RED, 0.4), 3.8, 1.2, 3.4, at(2.4, 1.9, 0))
	for i = 0, 1 do
		bar(k, WHITE, 0.4 - i * 1.4, 0.7 - i * 0.7, -0.7 - i * 1.4, -0.7 - i * 0.7, 0.5, 3.7)
	end
	for i = 0, 2 do
		k:oval(
			if i == 0 then WHITE else rgb(222, 238, 255),
			5 - i * 0.9,
			1.7,
			1,
			at(4.3 + i * 0.1, 2.8 - i * 1.5, -1.8 - i * 0.1, 0, 0, -30 + i * 9)
		)
	end
end

------------------------------------------------------------------------
-- Icônes des menus et des objets
------------------------------------------------------------------------

local DRAW: { [string]: (Kit) -> () } = {}

function DRAW.shop(k)
	k:box(WOOD, 8.6, 4, 4, at(0, -3, 0.4))
	k:box(light(WOOD, 0.35), 9.4, 0.9, 4.8, at(0, -0.9, 0.2))
	k:box(INK, 7.6, 3.4, 0.6, at(0, 0.9, 2))
	for _, x in { -4, 4 } do
		k:box(CREAM, 0.8, 5, 0.8, at(x, 1, -1.4))
	end
	for i = -2, 2 do
		local tint = if i % 2 == 0 then RED else WHITE
		k:wedge(tint, 2.02, 2.6, 4.4, at(i * 2, 4, -0.8))
		k:disc(tint, 2, 0.9, at(i * 2, 2.6, -2.8))
	end
	k:gem(SKY, 2, at(2.4, 0.4, -1.4))
	k:oval(PINK, 1.9, 2.3, 1.9, at(-2.4, 0.5, -1.4))
	coin(k, 2.3, at(0, 0.5, -1.6))
end

function DRAW.pets(k)
	paw(k, CREAM, rgb(255, 122, 150))
end

function DRAW.slots(k)
	k:group(at(1.2, 0.8, 0), function()
		paw(k, CREAM, rgb(255, 122, 150))
	end)
	k:disc(GREEN, 4.8, 1.4, at(-3.2, -3, -2))
	k:box(WHITE, 3, 1, 0.6, at(-3.2, -3, -2.8))
	k:box(WHITE, 1, 3, 0.64, at(-3.2, -3, -2.8))
end

function DRAW.upgrades(k)
	arrow(k, rgb(72, 206, 84))
end

function DRAW.upgradeGold(k)
	arrow(k, rgb(255, 176, 30))
end

function DRAW.base(k)
	k:box(CREAM, 7.6, 5.4, 5, at(0, -2.6, 0))
	k:tri(RED, 11, 4.8, 6.4, at(0, -0.4, 0))
	k:tri(CREAM, 7, 3, 6.6, at(0, -0.1, 0))
	k:disc(SKY, 1.6, 7, at(0, 1.1, 0))
	k:box(rgb(224, 108, 88), 1.6, 3.2, 1.6, at(3.2, 2.8, 0.6))
	k:box(WOOD, 2.4, 3.6, 0.6, at(0, -3.4, -2.5))
	k:ball(GOLD, 0.6, at(-0.7, -3.4, -2.9))
	for _, x in { -2.5, 2.5 } do
		k:box(rgb(255, 214, 96), 1.6, 1.6, 0.4, at(x, -2.4, -2.5))
	end
end

function DRAW.book(k)
	k:group(at(0, 0, 0, 0, 0, 8), function()
		k:box(rgb(38, 120, 210), 8, 9.4, 2.8, at(0, 0, 0))
		k:box(CREAM, 7.6, 8.6, 2, at(-0.5, 0, 0))
		k:box(rgb(62, 160, 255), 7.8, 9.4, 0.5, at(-0.1, 0, -1.4))
		k:box(rgb(38, 120, 210), 1.2, 9.44, 0.6, at(3.3, 0, -1.42))
		k:star(GOLD, 5.6, 0.7, at(-0.6, 0.2, -1.8))
		k:box(RED, 1.1, 3, 0.5, at(-2.4, -5, 0))
	end)
end

function DRAW.star(k)
	k:star(DEEP_GOLD, 10.4, 1.8, at(0, 0, 0))
	k:star(rgb(255, 214, 70), 8.4, 2.5, at(0, 0, 0))
	k:oval(rgb(255, 246, 190), 1.6, 0.9, 0.5, at(1.2, 1.6, -1.4, 0, 0, -30))
end

function DRAW.more(k)
	for i, tint in { RED, GOLD, GREEN, SKY } do
		local x, y = if i % 2 == 1 then 2.4 else -2.4, if i <= 2 then 2.4 else -2.4
		k:box(tint, 4.1, 4.1, 3, at(x, y, 0))
		k:box(light(tint, 0.35), 2.9, 2.9, 3.3, at(x, y, 0))
	end
end

function DRAW.quests(k)
	k:box(CREAM, 6.8, 8.4, 0.8, at(0, 0, 0))
	for _, y in { -4.4, 4.4 } do
		k:cyl(rgb(240, 208, 150), 2.2, 7.4, at(0, y, 0, 0, 0, 90))
		k:cyl(RED, 1.6, 9.4, at(0, y, 0, 0, 0, 90))
		k:cyl(rgb(240, 208, 150), 2.3, 7, at(0, y, 0, 0, 0, 90))
	end
	for i = 0, 2 do
		local y = 2 - i * 2
		k:box(rgb(170, 130, 96), 2.8, 0.6, 0.4, at(-1.2, y, -0.5))
		if i < 2 then
			bar(k, GREEN, 2.7, y, 1.9, y - 0.6, 0.6, 0.5, -0.5)
			bar(k, GREEN, 2, y - 0.6, 0.9, y + 0.8, 0.6, 0.5, -0.5)
		else
			k:box(rgb(170, 130, 96), 1.2, 1.2, 0.3, at(1.9, y, -0.4))
		end
	end
end

function DRAW.trophy(k)
	for _, side in { -1, 1 } do
		k:tube(
			{ DEEP_GOLD },
			{ 0.55, 0.55, 0.55, 0.55, 0.55 },
			6,
			170,
			at(side * 2.6, 0.6, 0, 0, side * 90, 0) * at(0, 0, 0, 80, 0, 0) * at(0, 0, 0, -35, 0, 0)
		)
	end
	k:oval(GOLD, 6.6, 8, 6.6, at(0, 1.4, 0))
	k:cyl(GOLD, 7, 3.4, at(0, 3, 0))
	k:cyl(PALE_GOLD, 7.6, 0.9, at(0, 4.6, 0))
	k:cyl(DEEP_GOLD, 1.8, 2.6, at(0, -3, 0))
	k:cyl(GOLD, 4.2, 0.9, at(0, -3.6, 0))
	k:box(rgb(120, 70, 150), 5.6, 1.8, 4.4, at(0, -4.8, 0))
	k:star(WHITE, 3.8, 0.8, at(0, 1.8, -3.4))
end

function DRAW.calendar(k)
	k:box(WHITE, 8.8, 8.2, 1.8, at(0, -0.7, 0))
	k:box(RED, 9.2, 2.6, 2.2, at(0, 3, 0))
	for _, x in { -2.4, 2.4 } do
		k:cyl(rgb(214, 220, 236), 1.1, 2.8, at(x, 4.6, -0.4))
	end
	for i = 0, 1 do
		for j = -1, 1 do
			if not (i == 1 and j == -1) then
				k:box(rgb(206, 214, 236), 1.7, 1.7, 0.4, at(j * 2.6, 0 - i * 2.6, -0.9))
			end
		end
	end
	k:star(GOLD, 5.2, 1, at(-2.6, -2.8, -1.4))
end

function DRAW.gift(k)
	giftBox(k, rgb(240, 84, 158), rgb(255, 222, 90))
end

function DRAW.rewards(k)
	giftBox(k, rgb(98, 130, 255), rgb(255, 222, 90))
end

function DRAW.coins(k)
	coin(k, 6.6, at(3, -1.8, 2, 0, -22, 0))
	coin(k, 8, at(-1, 0.6, 0, 0, 14, 0))
end

function DRAW.coinStack(k)
	for i, stack in { { 2.6, 5, 0.6 }, { -2.7, 3, 0 }, { 0, 2, -2.6 } } do
		for j = 0, stack[2] - 1 do
			local tint = if j % 2 == 0 then GOLD else PALE_GOLD
			k:cyl(tint, 4.8, 1.3, at(stack[1] + (j % 2) * 0.25, -4 + j * 1.34, stack[3]))
		end
		if i == 2 then
			coin(k, 4.6, at(-2.4, 2.4, 0.4, 0, 20, 0))
		end
	end
end

function DRAW.coinBag(k)
	local sack = rgb(206, 142, 78)
	k:oval(sack, 9, 8, 7, at(0, -1.4, 0))
	k:oval(light(sack, 0.12), 4.6, 3.4, 4, at(0, 3.6, 0))
	k:cyl(rgb(150, 92, 52), 3.8, 1, at(0, 2.3, 0))
	coin(k, 5, at(0, -1.4, -3.2))
	k:cyl(GOLD, 3, 0.9, at(3.6, -4.8, -2))
	k:cyl(PALE_GOLD, 3, 0.9, at(-3.4, -4.9, -2.2))
end

function DRAW.income(k)
	k:group(at(0, 0, 0, 0, 0, -10), function()
		k:box(rgb(58, 168, 92), 10, 5.6, 1, at(0.4, -1, 0.8))
		k:box(rgb(96, 206, 118), 10, 5.6, 1, at(0, 0.6, 0))
		k:box(rgb(180, 240, 180), 8.6, 4.2, 1.2, at(0, 0.6, 0))
		coin(k, 3.6, at(0, 0.6, -0.6))
	end)
end

function DRAW.luck(k)
	clover(k, { rgb(66, 196, 86) })
end

function DRAW.superLuck(k)
	clover(k, { rgb(255, 196, 46) })
end

function DRAW.ultraLuck(k)
	clover(k, { rgb(255, 92, 122), rgb(255, 196, 46), rgb(80, 210, 240), rgb(176, 108, 255) })
end

DRAW.chest = chest
DRAW.casino = DRAW.star

function DRAW.gem(k)
	local a, b, c = rgb(70, 190, 255), rgb(150, 228, 255), rgb(222, 248, 255)
	k:tri(a, 9.6, 6, 2.4, at(0, 1, 0, 0, 0, 180))
	k:tri(b, 4.6, 6.1, 2.8, at(0, 1, 0, 0, 0, 180))
	k:box(b, 6, 2.6, 2.4, at(0, 2.3, 0))
	for _, side in { -1, 1 } do
		k:wedge(a, 2.4, 2.6, 1.8, at(side * 3.9, 2.3, 0, 0, side * -90, 0))
	end
	k:tri(c, 4.4, 2.5, 2.8, at(0, 1.05, 0))
end

function DRAW.ticket(k)
	k:group(at(0, 0, 0, 0, 0, 18), function()
		k:box(rgb(255, 178, 40), 10, 5.8, 1.2, at(0, 0, 0))
		k:box(rgb(255, 222, 104), 8.4, 4.4, 1.5, at(0, 0, 0))
		for _, x in { -5, 5 } do
			for y = -2, 2 do
				k:cyl(rgb(255, 178, 40), 0.9, 1.1, at(x, y * 1.2, 0, 90, 0, 0))
			end
		end
		k:star(rgb(240, 84, 158), 4, 1.9, at(0, 0, 0))
	end)
end

function DRAW.key(k)
	k:group(at(0, 0, 0, 0, 0, 40), function()
		k:ring({ GOLD }, 2, 1.2, 1.4, 8, at(0, 3, 0, 90, 0, 0))
		k:box(GOLD, 1.4, 7, 1.4, at(0, -2.6, 0))
		k:box(GOLD, 2.4, 1.2, 1.3, at(-1.4, -5.2, 0))
		k:box(GOLD, 1.8, 1.2, 1.3, at(-1.2, -3.2, 0))
		k:cyl(PALE_GOLD, 2, 0.9, at(0, 0.6, 0))
	end)
end

function DRAW.fire(k)
	k:oval(rgb(255, 86, 40), 7, 8, 5, at(0, -0.6, 0), NEON)
	k:oval(rgb(255, 86, 40), 3.6, 6.4, 3.6, at(0.9, 2, 0, 0, 0, -10), NEON)
	k:oval(rgb(255, 168, 46), 5, 5.6, 5, at(0, -1.6, -0.6), NEON)
	k:oval(rgb(255, 236, 130), 2.8, 3.6, 4, at(-0.2, -2.3, -1.4), NEON)
end

-- Rebirth : un petit phénix de face, les ailes en flammes.
function DRAW.rebirth(k)
	local red, orange, yellow = rgb(255, 74, 52), rgb(255, 146, 40), rgb(255, 222, 96)
	for _, side in { -1, 1 } do
		for i, spec in { { 5.4, 24, red }, { 4.8, 52, orange }, { 3.8, 82, red } } do
			local place = at(side * 1.2, -0.6, 0.2 + i * 0.1, 0, 0, side * -(spec[2] :: number))
			k:oval(spec[3] :: Color3, 2.1, spec[1] :: number, 1.3, place * at(0, 2.7, 0))
		end
		k:oval(yellow, 1.1, 2.8, 1.3, at(side * 2.7, 1.1, -0.3, 0, 0, side * -46))
		-- La queue : deux longues plumes.
		k:oval(orange, 1.5, 4.4, 1, at(side * 1.3, -3.7, 0.4, 0, 0, side * 24))
	end
	k:oval(red, 1.5, 4.8, 1, at(0, -4, 0.3))
	k:oval(orange, 4.2, 5, 3.4, at(0, -0.8, -0.6))
	k:oval(yellow, 2.6, 3.2, 2, at(0, -1.2, -1.7))
	k:ball(orange, 3.6, at(0, 2.5, -0.8))
	for _, x in { -0.9, 0, 0.9 } do
		k:oval(
			red,
			0.9,
			2.6 - math.abs(x),
			0.9,
			at(x, 4.7 - math.abs(x) * 0.5, -0.5, 0, 0, x * -24)
		)
	end
	for _, side in { -1, 1 } do
		k:ball(INK, 0.75, at(side * 0.85, 2.8, -2.3))
	end
	k:cone(yellow, 1.1, 1.3, at(0, 2.1, -2.4, -90, 0, 0), 4)
end

function DRAW.egg(k)
	k:oval(CREAM, 7.6, 9.8, 7.6, at(0, 0, 0))
	for _, spot in
		{ { 1.9, 1.7, 2.2 }, { -1.7, 2.8, 1.5 }, { -1.9, -0.6, 2.3 }, { 1.3, -2.2, 1.7 } }
	do
		local x, y = spot[1], spot[2]
		local z = -3.8 * math.sqrt(math.max(0.05, 1 - (x / 3.8) ^ 2 - (y / 4.9) ^ 2))
		k:oval(rgb(255, 132, 178), spot[3], spot[3], 0.8, at(x, y, z * 0.97, y * 9, x * -14, 0))
	end
end

function DRAW.boost(k)
	k:ball(rgb(150, 84, 240), 7.6, at(0, -1.5, 0))
	k:oval(rgb(202, 142, 255), 6, 2.4, 6, at(0, 0.6, -0.9))
	k:cyl(rgb(214, 190, 255), 2.8, 3, at(0, 2.8, 0))
	k:cyl(rgb(238, 226, 255), 3.8, 0.9, at(0, 4, 0))
	k:cyl(WOOD, 2.4, 1.8, at(0, 5, 0))
	k:oval(WHITE, 1, 2.2, 0.5, at(2, -0.6, -3.2, 0, 20, 24))
	-- Un éclair doré : le Boost.
	k:tri(PALE_GOLD, 2.2, 3, 0.7, at(0.2, -1.4, -3.9, 0, 0, 12))
	k:tri(PALE_GOLD, 2.2, 3, 0.76, at(-0.2, -1.6, -3.9, 0, 0, 192))
end

function DRAW.deco(k)
	local pot = rgb(224, 118, 74)
	k:cyl(pot, 5, 3.6, at(0, -3.4, 0))
	k:cyl(light(pot, 0.2), 6, 1.2, at(0, -1.6, 0))
	k:oval(LEAF, 2.4, 5, 1.2, at(2, 0.6, 0.4, 0, 0, -34))
	k:oval(LEAF, 2.4, 5, 1.2, at(-2, 0.6, 0.4, 0, 0, 34))
	k:cyl(LEAF, 0.8, 4, at(0, 0.6, 0))
	for i = 0, 4 do
		k:oval(PINK, 2.2, 2.8, 1, at(0, 3, 0, 0, 0, i * 72) * at(0, 1.6, 0))
	end
	k:ball(GOLD, 2, at(0, 3, -0.4))
end

function DRAW.hammer(k)
	k:group(at(0, 0, 0, 0, 0, 36), function()
		k:box(WOOD, 1.7, 8, 1.7, at(0, -1.8, 0))
		k:box(rgb(120, 70, 44), 2, 2, 2, at(0, -4.8, 0))
		k:cyl(rgb(214, 90, 240), 4.6, 5.6, at(0, 3.2, 0, 0, 0, 90))
		for _, x in { -3.2, 3.2 } do
			k:cyl(PALE_GOLD, 5.2, 1.4, at(x, 3.2, 0, 0, 0, 90))
		end
		k:star(WHITE, 3, 0.6, at(0, 3.2, -2.4))
	end)
end

DRAW.speed = shoe

function DRAW.offline(k)
	for _, y in { -4.6, 4.6 } do
		k:cyl(GOLD, 7.4, 1.3, at(0, y, 0))
	end
	for _, x in { -3, 3 } do
		k:cyl(DEEP_GOLD, 0.8, 8.4, at(x, 0, 0.4))
	end
	k:oval(rgb(190, 234, 255), 5, 5.4, 5, at(0, 2, 0))
	k:oval(rgb(190, 234, 255), 5, 5.4, 5, at(0, -2, 0))
	k:oval(rgb(255, 208, 96), 3.8, 2.8, 5.1, at(0, -2.8, 0))
	k:oval(rgb(255, 208, 96), 2.8, 1.8, 5.1, at(0, 1.2, 0))
	k:box(rgb(255, 208, 96), 0.5, 3, 2.6, at(0, -0.6, -0.8))
end

function DRAW.crown(k)
	crown(k, GOLD)
end
DRAW.vip = DRAW.crown

function DRAW.lock(k)
	padlock(k, rgb(255, 184, 46), false)
end

function DRAW.unlock(k)
	padlock(k, rgb(108, 214, 112), true)
end

function DRAW.accept(k)
	k:disc(rgb(58, 190, 88), 9.6, 2, at(0, 0, 0))
	bar(k, WHITE, 2.8, 0.2, 0.7, -2, 1.7, 1, -1.2)
	bar(k, WHITE, 1, -2.2, -2.8, 2.2, 1.7, 1.04, -1.2)
end

function DRAW.deny(k)
	k:disc(RED, 9.6, 2, at(0, 0, 0))
	bar(k, WHITE, 2.2, 2.2, -2.2, -2.2, 1.7, 1, -1.2)
	bar(k, WHITE, -2.2, 2.2, 2.2, -2.2, 1.7, 1.04, -1.2)
end

function DRAW.gear(k)
	local steel = rgb(168, 180, 214)
	for i = 0, 3 do
		k:box(steel, 10, 2.2, 1.9 + i * 0.03, at(0, 0, 0, 0, 0, i * 45))
	end
	k:disc(steel, 7.6, 2.3, at(0, 0, 0))
	k:disc(light(steel, 0.4), 5.4, 2.7, at(0, 0, 0))
	k:disc(rgb(84, 92, 150), 2.8, 3, at(0, 0, 0))
end

function DRAW.wheel(k)
	k:disc(GOLD, 10, 1.4, at(0, 0, 0.3))
	for i = 0, 7 do
		local tint = ({ RED, GOLD, GREEN, SKY, PURPLE, PINK, ORANGE, BLUE })[i + 1]
		k:tri(
			tint,
			3.5,
			4.2,
			1.8 + (i % 2) * 0.05,
			at(0, 0, 0, 0, 0, i * 45) * at(0, 4.2, 0, 0, 0, 180)
		)
	end
	k:disc(WHITE, 2.4, 2.4, at(0, 0, 0))
	k:tri(RED, 3, 3, 1.4, at(0, 6, -1, 0, 0, 180))
end

function DRAW.codes(k)
	k:box(rgb(38, 176, 160), 9.6, 7.4, 2, at(0, 0, 0))
	k:box(rgb(20, 90, 100), 8.2, 2.6, 2.3, at(0, 1.7, 0))
	for i = -1, 1 do
		k:star(PALE_GOLD, 2.2, 2.6, at(i * 2.5, 1.7, 0))
		for j = 0, 1 do
			k:box(WHITE, 1.9, 1.2, 2.5, at(i * 2.5, -0.9 - j * 1.6, 0))
		end
	end
end

function DRAW.cart(k)
	for _, x in { -1.7, 1.7 } do
		k:box(CREAM, 0.7, 4, 0.7, at(x, 3.2, 0))
	end
	k:box(CREAM, 4, 0.7, 0.7, at(0, 5, 0))
	k:box(rgb(255, 104, 160), 8.4, 7.6, 4.4, at(0, -1.4, 0))
	k:box(rgb(255, 160, 196), 8.8, 1.2, 4.8, at(0, 2, 0))
	k:star(WHITE, 4.6, 0.8, at(0, -1.6, -2.4))
end

function DRAW.zone(k)
	k:ring({ STONE, light(STONE, 0.25) }, 4.2, 1.6, 2, 10, at(0, 0, 0, 90, 0, 0))
	k:disc(rgb(110, 70, 240), 8.2, 0.8, at(0, 0, 0.2), NEON)
	k:disc(rgb(164, 120, 255), 5.6, 1, at(0.4, 0.3, 0.1), NEON)
	k:disc(rgb(226, 200, 255), 2.6, 1.2, at(0.8, 0.5, 0), NEON)
end

-- Deux croches reliées.
function DRAW.music(k)
	local tint = rgb(255, 112, 178)
	for _, side in { -1, 1 } do
		k:oval(tint, 4, 3, 2.4, at(side * 2.6 + 0.9, -3.4 + side * 0.4, 0, 0, 0, -18))
		k:oval(light(tint, 0.45), 1.4, 0.8, 0.5, at(side * 2.6 + 1.4, -2.9 + side * 0.4, -1.1))
		bar(
			k,
			tint,
			side * 2.6 - 0.6,
			-3 + side * 0.4,
			side * 2.6 - 0.6,
			3.4 + side * 0.4,
			0.9,
			1.3
		)
	end
	bar(k, light(tint, 0.2), -3.5, 3, 2.3, 3.8, 1.9, 1.5)
end

-- Haut-parleur et ses ondes.
function DRAW.sound(k)
	local body = rgb(92, 122, 240)
	k:box(body, 2.8, 3.6, 3, at(3.6, 0, 0))
	k:cone(light(body, 0.3), 7.4, 4.8, at(0, 0, 0, 0, 0, -90), 8)
	for i, r in { 2, 4.2 } do
		for step = -2, 2 do
			local a = math.rad(step * (30 - i * 8))
			k:ball(
				if i == 1 then PALE_GOLD else GOLD,
				1.2,
				at(0.4 - math.cos(a) * r - 0.6, math.sin(a) * r * 1.2, 0)
			)
		end
	end
end

local function shield(k: Kit, color: Color3)
	for i, spec in { { color, 1, 1.8 }, { light(color, 0.35), 0.76, 2.4 } } do
		local tint, s, depth = spec[1] :: Color3, spec[2] :: number, spec[3] :: number
		k:box(tint, 8.6 * s, 4.6 * s, depth, at(0, 1.9 - i * 0.1, 0))
		k:tri(tint, 8.6 * s, 5.6 * s, depth, at(0, 1.9 - i * 0.1 - 2.2 * s, 0, 0, 0, 180))
	end
end

function DRAW.admin(k)
	shield(k, RED)
	k:star(PALE_GOLD, 4.8, 3, at(0, 1.2, 0))
end

function DRAW.inventory(k)
	local bag = rgb(236, 96, 74)
	k:oval(bag, 8, 5, 5, at(0, 2, 0))
	k:box(bag, 8, 6, 5, at(0, -1.6, 0))
	k:box(light(bag, 0.25), 5.8, 3.4, 1.4, at(0, -2.4, -2.8))
	k:box(rgb(150, 50, 50), 8.2, 0.9, 5.3, at(0, 1, 0))
	k:box(GOLD, 1.5, 1.6, 1, at(0, 0.8, -2.9))
	k:oval(rgb(150, 50, 50), 3, 2, 1, at(0, 4.6, 0))
end

function DRAW.warning(k)
	k:tri(rgb(255, 196, 40), 10.4, 9, 1.8, at(0, -4.4, 0))
	k:tri(rgb(255, 230, 120), 7.4, 6.4, 2.3, at(0, -3.7, 0))
	k:box(INK, 1.2, 3, 2.7, at(0, -1, 0))
	k:box(INK, 1.2, 1, 2.7, at(0, -3.3, 0))
end

function DRAW.exclaim(k)
	k:box(RED, 3, 6.4, 2.4, at(0, 1.6, 0))
	k:box(RED, 3, 2.6, 2.4, at(0, -3.9, 0))
	k:box(light(RED, 0.35), 1.7, 5.2, 2.8, at(0, 1.6, 0))
end

------------------------------------------------------------------------
-- Un petit dessin par monde (barre des mondes, en haut du HUD)
------------------------------------------------------------------------

local WORLDS: { [string]: (Kit) -> () } = {}

-- Petite île ronde sous le dessin.
local function ground(k: Kit, top: Color3, soil: Color3)
	k:cyl(soil, 9, 1.4, at(0, -4.3, 0))
	k:cyl(top, 9.6, 1, at(0, -3.4, 0))
end

function WORLDS.ville(k)
	for _, x in { -3.2, 3.2 } do
		k:cyl(CREAM, 3, 6, at(x, -1.6, 0))
		k:cone(BLUE, 4, 4, at(x, 1.4, 0), 6)
	end
	k:box(CREAM, 5.4, 4.6, 2.6, at(0, -2.3, 0))
	k:box(WOOD, 2.6, 3, 0.6, at(0, -3, -1.5))
	k:disc(WOOD, 2.6, 0.62, at(0, -1.6, -1.5))
	k:tri(RED, 6, 2.6, 2.8, at(0, 0, 0))
end

function WORLDS.prairie(k)
	ground(k, rgb(110, 206, 84), rgb(150, 100, 64))
	k:cyl(LEAF, 0.9, 5, at(0, -1, 0))
	k:oval(LEAF, 3, 1.4, 1, at(1.7, -1.6, -0.2, 0, 0, -28))
	for i = 0, 7 do
		k:oval(WHITE, 1.9, 3.2, 0.9, at(0, 2, -0.4, 0, 0, i * 45) * at(0, 2, (i % 2) * 0.1))
	end
	k:oval(GOLD, 3, 3, 1.7, at(0, 2, -0.7))
end

function WORLDS.foret(k)
	ground(k, rgb(70, 160, 76), rgb(120, 78, 50))
	k:cyl(rgb(128, 82, 52), 1.8, 3, at(0, -2, 0))
	for i, spec in { { 8, 3.8, -1.4 }, { 6.4, 3.6, 1 }, { 4.6, 3.4, 3.2 } } do
		k:cone(light(rgb(40, 134, 72), (i - 1) * 0.13), spec[1], spec[2], at(0, spec[3], 0), 6)
	end
end

function WORLDS.plage(k)
	k:cyl(rgb(70, 196, 240), 10, 1, at(0, -4.4, 0))
	k:cyl(rgb(255, 224, 150), 7.4, 1.4, at(0, -3.7, 0))
	k:tube({ rgb(178, 118, 70) }, { 0.8, 0.75, 0.7, 0.6 }, 6.4, 24, at(0.8, -3.2, 0, 0, 90, 0))
	for i = 0, 5 do
		local frond = at(2.4, 3, 0, 0, i * 60, 0) * at(0, 0.2, -2, 24, 0, 0)
		k:oval(if i % 2 == 0 then rgb(66, 190, 90) else rgb(96, 214, 104), 1.9, 0.9, 5, frond)
	end
	k:ball(rgb(150, 92, 54), 1.4, at(1.8, 2.4, -1))
end

function WORLDS.desert(k)
	k:cyl(rgb(246, 210, 128), 10, 1.2, at(0, -4, 0))
	k:tri(rgb(240, 192, 100), 10, 7.4, 1.6, at(0, -3.4, 0.6))
	k:wedge(rgb(255, 222, 140), 1.8, 7.4, 5, at(2.5, 0.3, 0.6, 0, -90, 0))
	k:tri(GOLD, 2.6, 2, 2, at(0, 2.2, 0.6))
	k:box(rgb(120, 72, 48), 1.8, 2.2, 1, at(0, -2.4, -0.4))
	k:ball(rgb(255, 160, 50), 3, at(-3.6, 3.2, 2), NEON)
end

function WORLDS.canyon(k)
	local a, b = rgb(206, 98, 62), rgb(240, 146, 92)
	k:cyl(a, 10, 1.2, at(0, -4, 0))
	k:cyl(b, 6.6, 2, at(0.8, -2.6, 0.6))
	k:cyl(a, 5.4, 2, at(0.8, -0.7, 0.6))
	k:cyl(b, 6, 1.8, at(0.8, 1.1, 0.6))
	k:cyl(a, 4.8, 1.8, at(0.8, 2.8, 0.6))
	k:oval(rgb(74, 172, 88), 1.6, 5, 1.6, at(-3, -1.2, -2))
	k:oval(rgb(74, 172, 88), 1.2, 2.6, 1.2, at(-4.4, -0.8, -2))
end

function WORLDS.neige(k)
	k:cyl(SNOW, 9.6, 1.2, at(0, -4.4, 0))
	k:ball(SNOW, 5.6, at(0, -1.8, 0))
	k:ball(SNOW, 4.2, at(0, 1.9, 0))
	k:cyl(RED, 4.2, 1, at(0, 0.3, 0))
	k:box(RED, 1.1, 2.4, 0.7, at(-1.2, -0.8, -2.4))
	k:cyl(INK, 4.6, 0.6, at(0, 3.5, 0))
	k:cyl(INK, 3, 2.4, at(0, 4.8, 0))
	for _, x in { -0.9, 0.9 } do
		k:ball(INK, 0.7, at(x, 2.4, -1.9))
	end
	k:oval(ORANGE, 0.8, 0.8, 2.2, at(0, 1.7, -2.6))
end

function WORLDS.glacier(k)
	k:cyl(rgb(150, 214, 250), 10, 1.2, at(0, -4.3, 0))
	k:crystal(rgb(130, 208, 255), 3, 9, at(0, -4, 0.4), {})
	k:crystal(rgb(96, 180, 250), 2.4, 6.4, at(2.8, -4, 0, 0, 0, -16), {})
	k:crystal(rgb(176, 228, 255), 2.2, 5.4, at(-2.8, -4, -0.4, 0, 0, 18), {})
end

function WORLDS.marais(k)
	local frog, belly = rgb(98, 184, 80), rgb(224, 240, 160)
	k:cyl(rgb(70, 130, 100), 10, 1, at(0, -4.2, 0))
	k:oval(frog, 8.4, 6.4, 6, at(0, -0.8, 0))
	k:oval(belly, 6.2, 3, 5, at(0, -2.1, -0.8))
	for _, x in { -2.3, 2.3 } do
		k:ball(frog, 3.4, at(x, 2.4, -0.6))
		k:ball(WHITE, 2.4, at(x, 2.6, -1.4))
		k:ball(INK, 1.4, at(x, 2.6, -2.2))
	end
	k:box(INK, 4.4, 0.5, 0.5, at(0, -0.9, -3.1))
end

function WORLDS.champignons(k)
	ground(k, rgb(255, 150, 210), rgb(150, 90, 170))
	k:cyl(CREAM, 3.4, 5, at(0, -1.4, 0))
	k:oval(RED, 9.4, 6, 9.4, at(0, 1.6, 0))
	k:cyl(CREAM, 7.6, 0.8, at(0, 0, 0))
	for _, spot in { { 0, 3.2, 2.2 }, { 2.8, 1.8, 1.7 }, { -2.7, 2.2, 1.9 } } do
		k:oval(WHITE, spot[3], spot[3], 1.4, at(spot[1], spot[2], -3.6 + math.abs(spot[1]) * 0.3))
	end
end

function WORLDS.cristaux(k)
	k:cyl(rgb(92, 58, 140), 10, 1.4, at(0, -4.3, 0))
	k:crystal(rgb(170, 92, 250), 3.2, 9.4, at(0, -4, 0.4), {})
	k:crystal(rgb(240, 110, 230), 2.4, 6.6, at(2.7, -4, 0, 0, 0, -20), {})
	k:crystal(rgb(110, 130, 255), 2.4, 5.8, at(-2.7, -4, -0.6, 0, 0, 22), {})
end

function WORLDS.bonbons(k)
	k:box(CREAM, 1, 5.6, 1, at(0, -2.6, 0))
	k:disc(rgb(255, 84, 134), 7.6, 1.8, at(0, 2, 0))
	k:disc(WHITE, 5.8, 2, at(0, 2, 0))
	k:disc(rgb(255, 84, 134), 4.2, 2.2, at(0, 2, 0))
	k:disc(WHITE, 2.4, 2.4, at(0, 2, 0))
	k:disc(rgb(255, 84, 134), 1, 2.6, at(0, 2, 0))
	bow(k, SKY, at(0, -2.4, -0.8))
end

function WORLDS.ruines(k)
	local stone = rgb(226, 216, 190)
	ground(k, rgb(150, 186, 104), rgb(140, 128, 104))
	k:box(stone, 8.6, 1.3, 3, at(0, 3.4, 0))
	k:tri(light(stone, 0.2), 9, 2.4, 2.8, at(0, 4, 0))
	for _, x in { -3, 0, 3 } do
		k:cyl(light(stone, if x == 0 then 0.25 else 0.1), 1.7, 6, at(x, 0, 0))
	end
	k:box(stone, 9, 1, 3.4, at(0, -2.8, 0))
	k:oval(LEAF, 2, 2.6, 1.4, at(3.4, 2.4, -1.4))
end

function WORLDS.cendres(k)
	local coal = rgb(74, 66, 78)
	k:cyl(dark(coal, 0.2), 10, 1.3, at(0, -4.2, 0))
	k:tube({ coal }, { 1.1, 1, 0.8 }, 5.6, 8, at(0, -3.8, 0))
	bar(k, coal, 0, 0.4, 3.2, 3.8, 1, 1)
	bar(k, coal, 0, 1.2, -2.8, 4.4, 0.9, 1)
	bar(k, coal, -1.4, 2.6, -4, 2.8, 0.7, 0.9)
	k:oval(rgb(255, 120, 40), 1.6, 1.4, 1.6, at(2.8, -3.4, -2.4), NEON)
	k:oval(rgb(255, 170, 60), 1.2, 1, 1.2, at(-2.6, -3.4, -2.8), NEON)
	k:ball(rgb(255, 150, 50), 1.1, at(3.4, 4.2, 0), NEON)
	k:ball(rgb(255, 150, 50), 1, at(-3, 4.8, 0), NEON)
end

function WORLDS.volcan(k)
	local rock = rgb(98, 68, 72)
	k:cone(rock, 11.6, 8.4, at(0, -5, 0), 7)
	k:cyl(rock, 4.2, 2, at(0, 1.6, 0))
	k:cyl(rgb(255, 110, 30), 3.6, 0.8, at(0, 2.6, 0), NEON)
	bar(k, rgb(255, 120, 30), 0.4, 2.4, 1.2, -2, 1.3, 1.2, -2.6)
	bar(k, rgb(255, 170, 50), -0.8, 2, -1.6, -0.4, 1, 1.2, -2.4)
	k:oval(rgb(255, 90, 30), 2.6, 3.6, 2.6, at(0, 4, 0), NEON)
	k:oval(rgb(255, 214, 90), 1.4, 2.2, 2.2, at(0, 3.6, -0.6), NEON)
end

function WORLDS.etoiles(k)
	-- Un croissant de lune et son étoile.
	for i = -3, 3 do
		local a = math.rad(180 + i * 27)
		local d = 3.4 - math.abs(i) * 0.62
		k:ball(rgb(255, 230, 130), d, at(-math.cos(a) * 3.6 - 0.6, math.sin(a) * 3.8, 0))
	end
	k:star(rgb(255, 208, 60), 5.4, 1.6, at(-2, 0.6, -0.8))
end

function WORLDS.jungle(k)
	local wood = rgb(186, 110, 58)
	k:box(wood, 6.6, 9, 4, at(0, -0.6, 0))
	k:box(rgb(80, 190, 90), 8, 1.7, 4.6, at(0, 4.2, 0))
	for i = -1, 1 do
		k:oval(
			({ RED, GOLD, GREEN })[i + 2],
			1.9,
			4,
			1,
			at(i * 2.1, 5.8 - math.abs(i) * 0.5, 0, 0, 0, i * -20)
		)
	end
	for _, x in { -1.6, 1.6 } do
		k:box(WHITE, 2.2, 1.8, 0.8, at(x, 1.3, -2.1))
		k:box(INK, 1, 1.3, 0.8, at(x * 0.9, 1.2, -2.4))
		k:box(dark(wood, 0.4), 2.8, 0.8, 0.9, at(x, 2.7, -2.1, 0, 0, x * 8))
	end
	k:box(INK, 4.6, 2, 0.7, at(0, -3, -2))
	for i = -1, 1 do
		k:box(WHITE, 1, 0.9, 0.9, at(i * 1.4, -2.5, -2.1))
	end
end

function WORLDS.recif(k)
	-- Un poisson rayé qui nage vers la droite.
	k:oval(ORANGE, 8.4, 5.8, 3, at(-0.6, 0, 0))
	k:oval(WHITE, 1.4, 5.7, 3.14, at(-1.2, 0, 0))
	k:oval(WHITE, 1.1, 4.4, 2.7, at(1.7, 0, 0))
	k:tri(ORANGE, 5.6, 3.6, 1.2, at(5.6, 0, 0, 0, 0, 90))
	k:oval(dark(ORANGE, 0.15), 3.4, 2.4, 0.8, at(-0.4, 3, 0, 0, 0, -10))
	k:oval(dark(ORANGE, 0.15), 1.6, 2.2, 1, at(-0.2, -0.8, -1.5, 0, 0, -30))
	k:ball(WHITE, 1.8, at(-3, 0.8, -1.1))
	k:ball(INK, 1.1, at(-3.2, 0.8, -1.9))
	k:ball(rgb(200, 240, 255), 1.3, at(-5, 3.4, 0))
end

function WORLDS.arcenciel(k)
	for i, tint in { RED, ORANGE, rgb(255, 222, 80), GREEN, BLUE } do
		local r = 5.2 - (i - 1) * 0.8
		for j = 0, 8 do
			local a = math.rad(10 + j * 20)
			k:box(
				tint,
				r * 0.36,
				0.84,
				1.4 + i * 0.05,
				at(math.cos(a) * r, math.sin(a) * r - 2.6, 0, 0, 0, math.deg(a) - 90)
			)
		end
	end
	for _, side in { -1, 1 } do
		k:ball(WHITE, 3.2, at(side * 3.6, -2.8, -0.4))
		k:ball(WHITE, 2.4, at(side * 5.2, -3.1, -0.4))
		k:ball(WHITE, 2.4, at(side * 2.1, -3.2, -0.4))
	end
end

function WORLDS.neon(k)
	for i, spec in { { 3, 7, 0.6 }, { 0, 10, 0 }, { -3, 5.6, -0.6 } } do
		local glow = ({ rgb(255, 60, 200), rgb(0, 245, 220), rgb(255, 230, 70) })[i]
		local x, h = spec[1], spec[2]
		k:box(rgb(56, 46, 96), 3, h, 3, at(x, -5 + h / 2, spec[3]))
		k:box(glow, 3.2, 0.6, 3.2, at(x, -5 + h, spec[3]), NEON)
		for y = 1, math.floor(h / 2) do
			k:box(glow, 1.7, 0.7, 0.4, at(x, -5 + y * 2 - 0.6, spec[3] - 1.5), NEON)
		end
	end
end

function WORLDS.galaxie(k)
	k:ball(rgb(150, 92, 240), 6.6, at(0, 0, 0))
	k:oval(rgb(206, 150, 255), 6.2, 1.2, 6.2, at(0, 1.3, -0.5, 10, 0, 14))
	k:group(at(0, 0, 0, -18, 0, 16), function()
		k:ring({ rgb(255, 206, 110), rgb(255, 232, 170) }, 4.8, 1.2, 0.5, 14, at(0, 0, 0))
	end)
	k:star(PALE_GOLD, 2.2, 0.6, at(-4.2, 4, 0))
end

function WORLDS.vip(k)
	crown(k, GOLD)
end

------------------------------------------------------------------------
-- Mise en image
------------------------------------------------------------------------

-- La caméra est toujours à la même place par rapport au dessin : de face, un peu au-dessus et
-- un peu de côté. Petit angle, pour garder des formes nettes.
local FOV = 14
local DIRECTION = Vector3.new(0.34, 0.3, -1).Unit

type Template = { model: Model, camera: CFrame }
local templates: { [string]: Template } = {}

local function buildTemplate(draw: (Kit) -> ()): Template
	local model = Instance.new("Model")
	draw(Sculpt.new(model, CFrame.identity, 1, { shadows = false, smooth = true }))
	local view = CFrame.lookAt(DIRECTION, Vector3.zero)
	-- Cadrage : le dessin et son contour remplissent l'image, sans rien couper.
	local parts: { BasePart } = {}
	local left, bottom = math.huge, math.huge
	local right, top = -math.huge, -math.huge
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") then
			table.insert(parts, child)
			local round = child:FindFirstChildOfClass("SpecialMesh") ~= nil
				or (child:IsA("Part") and child.Shape == Enum.PartType.Ball)
			local center = view:PointToObjectSpace(child.Position)
			local x: number, y: number = 0, 0
			for _, edge in
				{
					child.CFrame.RightVector * child.Size.X,
					child.CFrame.UpVector * child.Size.Y,
					child.CFrame.LookVector * child.Size.Z,
				}
			do
				local side = view:VectorToObjectSpace(edge) / 2
				x += if round then side.X * side.X else math.abs(side.X)
				y += if round then side.Y * side.Y else math.abs(side.Y)
			end
			if round then
				x, y = math.sqrt(x), math.sqrt(y)
			end
			left = math.min(left, center.X - x)
			right = math.max(right, center.X + x)
			bottom = math.min(bottom, center.Y - y)
			top = math.max(top, center.Y + y)
		end
	end
	local middle = Vector2.new((left + right) / 2, (bottom + top) / 2)
	local half = math.max(right - left, top - bottom) / 2 + OUTLINE_WIDTH + SOFT_WIDTH + 0.06
	local target = view.Position + view.RightVector * middle.X + view.UpVector * middle.Y
	local distance = half / math.tan(math.rad(FOV / 2)) + 4
	local eye = target + DIRECTION * distance
	-- Le contour : une copie sombre de chaque pièce, un peu plus grosse et loin derrière. Vue de
	-- la caméra, elle dépasse tout autour du dessin.
	local function outline(width: number, behind: number, transparency: number)
		local far = 1 + behind / distance
		local margin = Vector3.one * (width * 2 * far)
		for _, part in parts do
			local copy = part:Clone()
			copy.Color = OUTLINE
			copy.Material = Enum.Material.SmoothPlastic
			copy.Transparency = transparency
			copy.Reflectance = 0
			copy.Size = part.Size * far + margin
			copy.CFrame = CFrame.new(eye + (part.Position - eye) * far) * part.CFrame.Rotation
			copy.Parent = model
		end
	end
	outline(OUTLINE_WIDTH, 30, 0)
	outline(OUTLINE_WIDTH + SOFT_WIDTH, 60, 0.6)
	return { model = model, camera = CFrame.lookAt(eye, target) }
end

-- Vrai si cette icône a un dessin 3D.
function IconModels.has(name: string): boolean
	return DRAW[name] ~= nil or WORLDS[(string.gsub(name, "^monde_", ""))] ~= nil
end

-- Met l'icône `name` dans ce ViewportFrame (à la place de la précédente). "" = vide.
-- Les mondes s'appellent « monde_ » + leur id (monde_prairie, monde_foret...).
function IconModels.show(viewport: ViewportFrame, name: string)
	if viewport:GetAttribute("Icone") == name then
		return
	end
	viewport:SetAttribute("Icone", name)
	viewport:ClearAllChildren()
	if name == "" then
		return
	end
	local template = templates[name]
	if not template then
		local world = string.match(name, "^monde_(.+)$")
		local draw = if world then WORLDS[world] else DRAW[name]
		if not draw then
			return
		end
		template = buildTemplate(draw)
		templates[name] = template
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.CFrame = template.camera
	camera.Parent = viewport
	template.model:Clone().Parent = viewport
	viewport.CurrentCamera = camera
end

-- Un ViewportFrame prêt à recevoir une icône.
function IconModels.create(name: string): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.Ambient = Color3.fromRGB(158, 152, 172)
	viewport.LightColor = Color3.fromRGB(196, 192, 184)
	viewport.LightDirection = Vector3.new(-0.5, -1, 0.8)
	IconModels.show(viewport, name)
	return viewport
end

-- Noms de toutes les icônes (planche de contrôle).
function IconModels.names(): { string }
	local names: { string } = {}
	for name in DRAW do
		table.insert(names, name)
	end
	for name in WORLDS do
		table.insert(names, `monde_{name}`)
	end
	table.sort(names)
	return names
end

return IconModels
