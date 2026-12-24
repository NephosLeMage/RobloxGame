--!strict
-- Les bases des joueurs, côté serveur : terrain, maison (dessin dans shared/HouseModels, ou
-- shared/DevilCasino pour le skin Devil Jackpot), établis, kiosques du jardin et socles des
-- décorations. Tout est en Parts (shared/Sculpt). La tour est dans ClockTower (CasinoTower pour
-- Devil Jackpot). Les règles du jeu (à qui est la base, craquage, skins...) restent dans
-- systems/BaseSystem.
--
-- Repère : le centre du terrain au sol, -Z vers la ville. Le dessus du terrain est à y = 1,05.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DevilCasino = require(Shared:WaitForChild("DevilCasino"))
local GameData = require(Shared:WaitForChild("GameData"))
local HouseModels = require(Shared:WaitForChild("HouseModels"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local BaseModels = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark = Sculpt.at, Sculpt.light, Sculpt.dark
local rgb = Color3.fromRGB
local WHITE, INK, GOLD = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD
local NEON, METAL, WOOD = Sculpt.NEON, Sculpt.METAL, Sculpt.WOOD
local BRASS: Look = { mat = Enum.Material.Foil, shine = 0.1 }
local HARD: Look = { solid = true }
local SMOOTH: Look = { smooth = true, shadow = false }
local PLANKS: Look = { mat = Enum.Material.WoodPlanks }

------------------------------------------------------------------------
-- Terrain et maison
------------------------------------------------------------------------

-- Couleurs d'un skin pour tout ce qui est autour de la maison (terrain, kiosques, tour...).
export type Colors = { wall: Color3, roof: Color3, accent: Color3, edge: Color3, top: Color3 }

-- accent : la couleur de cette base, quand le skin n'impose rien.
function BaseModels.colors(skin: GameData.HouseSkin?, accent: Color3): Colors
	if skin and skin.id == "inferno" then
		return DevilCasino.Colors
	end
	local palette = HouseModels.palette(skin, accent)
	return {
		wall = palette.wall,
		roof = palette.roof,
		accent = if skin and skin.roof then skin.roof else accent,
		edge = palette.edge,
		top = palette.top,
	}
end

-- Borne ronde aux coins du terrain.
local function bollard(k: Kit, color: Color3, cf: CFrame): Part
	k:cyl(WHITE, 2, 0.9, cf * at(0, 0.45, 0))
	k:cyl(GOLD, 2.2, 0.26, cf * at(0, 0.95, 0), BRASS)
	return k:ball(color, 2.5, cf * at(0, 1.7, 0), { shine = 0.12 })
end

export type Ground = { floor: Part, top: Part, balls: { Part } }

-- Terrain : plateforme de couleur, dessus clair, bornes aux coins. size : son côté.
function BaseModels.ground(center: CFrame, size: number, parent: Instance): Ground
	local k = Sculpt.new(parent, center, 1, {})
	local ground: Ground = {
		floor = k:box(WHITE, size, 1, size, at(0, 0.4, 0), { solid = true, name = "Sol" }),
		top = k:box(WHITE, size - 3, 1, size - 3, at(0, 0.55, 0), {
			solid = true,
			name = "Dessus",
			mat = Enum.Material.WoodPlanks,
		}),
		balls = {},
	}
	local far = size / 2 - 0.9
	for _, x in { -far, far } do
		for _, z in { -far, far } do
			table.insert(ground.balls, bollard(k, WHITE, at(x, 0.95, z)))
		end
	end
	return ground
end

function BaseModels.paintGround(ground: Ground, colors: Colors)
	ground.floor.Color = colors.edge
	ground.top.Color = colors.top
	for _, ball in ground.balls do
		ball.Color = colors.accent
	end
end

-- La maison du skin : bâtiment, jardin et intérieur, dans un modèle « Maison ». board = couleur du
-- panneau du porche. Renvoie les deux pièces qui portent les textes.
function BaseModels.house(
	center: CFrame,
	index: number,
	skin: GameData.HouseSkin?,
	accent: Color3,
	board: Color3,
	parent: Instance
): (Model, Part, Part)
	local model = Instance.new("Model")
	model.Name = "Maison"
	local k = Sculpt.new(model, center, 1, {})
	local house: HouseModels.House
	if skin and skin.id == "inferno" then
		house = DevilCasino.build(k, true)
		for _, spot in house.fires do
			local holder = k:box(WHITE, 0.5, 0.5, 0.5, spot, { alpha = 1, shadow = false })
			local fire = Instance.new("Fire")
			fire.Size = 7
			fire.Heat = 10
			fire.Color = rgb(255, 110, 30)
			fire.SecondaryColor = rgb(255, 210, 80)
			fire.Parent = holder
		end
		local glow = k:box(WHITE, 0.5, 0.5, 0.5, at(0, 18, 9), { alpha = 1, shadow = false })
		Build.light(glow, rgb(255, 70, 160), 34, 2)
	else
		house = HouseModels.build(k, HouseModels.palette(skin, accent), board, index, true)
		if skin and skin.id == "levy" then
			HouseModels.chess(k)
		end
	end
	if house.lamp then
		Build.light(house.lamp, rgb(255, 220, 160), 18, 1.5)
	end
	model.Parent = parent
	for _, turning in house.spins do
		if turning.wheel then
			turning.model:SetAttribute("SpinAxis", "Z")
		end
		Build.spin(turning.model, turning.speed)
	end
	return model, house.sign, house.plate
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
-- Agrandissement du terrain
------------------------------------------------------------------------

-- Bande de terrain autour de la base (inner = demi-côté de départ, half = nouveau demi-côté).
function BaseModels.terrace(
	center: CFrame,
	inner: number,
	half: number,
	colors: Colors,
	parent: Instance
)
	local k = Sculpt.new(parent, center, 1, {})
	local band = half - inner
	local function strip(w: number, d: number, x: number, z: number)
		k:box(colors.edge, w, 1, d, at(x, 0.4, z), { solid = true, name = "Sol" })
		k:box(colors.top, w - 1.5, 1.01, d - 1.5, at(x, 0.55, z), { solid = true, name = "Dessus" })
	end
	for _, side in { -1, 1 } do
		strip(half * 2, band, 0, side * (inner + band / 2))
		strip(band, inner * 2, side * (inner + band / 2), 0)
		for _, z in { -1, 1 } do
			bollard(k, colors.accent, at(side * (half - 0.9), 0.95, z * (half - 0.9)))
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

return BaseModels
