--!strict
-- Les lampadaires de la route (23/12 : avant, le même recoloré dans les 20 mondes). Chaque
-- monde a le sien : fleur, torche tiki, méduse, champignon, planète...
--
-- Tous font 11 à 14 studs de haut, 9 pièces en moyenne, et une seule vraie lumière chacun.
-- Repère : le pied est en (0, 0, 0) ; -Z regarde la route.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local Lamps = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD, BULB = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD, Sculpt.BULB
local NEON, METAL = Sculpt.NEON, Sculpt.METAL
local HARD: Look = { solid = true }
local WOOD: Look = { solid = true, mat = Enum.Material.Wood }
local STONE: Look = { solid = true, mat = Enum.Material.Slate }
local GLASS: Look = { glass = true, alpha = 0.45 }

-- Chaque dessin renvoie la pièce qui éclaire.
local styles: { [string]: (k: Kit, accent: Color3) -> BasePart } = {}

function styles.prairie(k, _accent)
	local stem = rgb(84, 176, 76)
	k:cyl(stem, 0.9, 10.6, at(0, 5.3, 0), HARD)
	for _, side in { -1, 1 } do
		k:oval(
			light(stem, 0.12),
			3.6,
			0.5,
			1.5,
			at(side * 1.7, 3.2 + side * 0.5, 0, 0, 0, side * 28)
		)
	end
	around(6, 1.75, 0, function(cf)
		k:oval(rgb(255, 236, 246), 1.7, 0.6, 2.4, at(0, 11, 0, 62, 0, 0) * cf)
	end)
	return k:ball(BULB, 2.3, at(0, 11.1, -0.2), NEON)
end

function styles.foret(k, _accent)
	local bark = rgb(112, 76, 50)
	k:box(bark, 1.1, 12, 1.1, at(0, 6, 1), WOOD)
	k:box(dark(bark, 0.12), 0.8, 0.8, 4.4, at(0, 11.2, -0.6), WOOD)
	k:box(dark(bark, 0.12), 0.6, 2.6, 0.6, at(0, 10, 0, -45, 0, 0), WOOD)
	k:cyl(INK, 0.25, 0.9, at(0, 10.5, -2.2))
	k:tri(rgb(74, 58, 66), 2.6, 1, 2.2, at(0, 9.7, -2.2))
	k:box(rgb(74, 58, 66), 2, 0.4, 2, at(0, 7.6, -2.2))
	return k:box(BULB, 1.5, 1.9, 1.5, at(0, 8.7, -2.2), NEON)
end

function styles.plage(k, _accent)
	local bamboo = rgb(226, 186, 104)
	k:cyl(bamboo, 1, 9.6, at(0, 4.8, 0), WOOD)
	for i = 1, 3 do
		k:cyl(dark(bamboo, 0.2), 1.25, 0.35, at(0, i * 2.6, 0))
	end
	k:cyl(rgb(150, 96, 58), 2.4, 1.9, at(0, 10.2, 0), WOOD)
	k:cyl(rgb(238, 98, 74), 2.6, 0.5, at(0, 10.3, 0))
	k:flame(3.4, at(0, 11.1, 0))
	return k:ball(BULB, 0.9, at(0, 11.8, -0.9), NEON)
end

function styles.desert(k, _accent)
	local sand = rgb(228, 186, 118)
	k:box(dark(sand, 0.15), 2.6, 1, 2.6, at(0, 0.5, 0), STONE)
	k:box(sand, 1.7, 8, 1.7, at(0, 5, 0), STONE)
	k:box(GOLD, 2.1, 0.6, 2.1, at(0, 9, 0), METAL)
	k:box(rgb(64, 176, 186), 1.74, 0.7, 1.74, at(0, 3.2, 0))
	-- Un scarabée d'or porte la lumière.
	k:box(GOLD, 1.5, 1.5, 1.5, at(0, 10.6, 0, 45, 0, 35.26), METAL)
	return k:ball(rgb(255, 214, 120), 2.2, at(0, 11.6, 0), NEON)
end

function styles.canyon(k, _accent)
	local wood = rgb(134, 86, 58)
	k:box(wood, 1.2, 11, 1.2, at(0, 5.5, 0.8, 0, 0, 3), WOOD)
	k:box(dark(wood, 0.15), 6, 0.9, 0.9, at(0, 10.8, 0.8, 0, 0, 3), WOOD)
	for _, side in { -1, 1 } do
		k:cyl(INK, 0.25, 1, at(side * 2.4, 9.9 + side * 0.12, 0.8))
	end
	-- Deux lampes de mineur, à deux hauteurs.
	k:cyl(rgb(92, 84, 96), 1.6, 0.5, at(-2.4, 9.3, 0.8), METAL)
	k:ball(BULB, 1.5, at(-2.4, 8.6, 0.8), NEON)
	k:cyl(rgb(92, 84, 96), 1.6, 0.5, at(2.4, 9.5, 0.8), METAL)
	return k:ball(BULB, 1.5, at(2.4, 8.8, 0.8), NEON)
end

function styles.neige(k, _accent)
	local iron = rgb(58, 70, 106)
	k:cyl(iron, 2.2, 0.9, at(0, 0.45, 0), HARD)
	k:cyl(iron, 0.75, 9, at(0, 4.9, 0), HARD)
	k:cyl(iron, 2, 0.5, at(0, 9.4, 0))
	k:oval(iron, 2.9, 1, 2.9, at(0, 12, 0))
	k:oval(WHITE, 2.8, 1.3, 2.8, at(0, 12.45, 0), { smooth = true })
	k:oval(WHITE, 3.4, 0.9, 3, at(0, 0.2, 0.2), { smooth = true })
	k:cyl(rgb(228, 60, 70), 1.2, 1.3, at(0, 7.4, 0, 0, 0, 7)) -- une écharpe
	return k:cyl(BULB, 1.7, 2.2, at(0, 10.7, 0), NEON)
end

function styles.glacier(k, _accent)
	local ice = rgb(150, 218, 250)
	k:oval(WHITE, 4, 1.6, 4, at(0, 0.2, 0), { smooth = true })
	k:box(ice, 1.3, 9.4, 1.3, at(0, 4.7, 0, 0, 45, 0), { glass = true, alpha = 0.15, solid = true })
	k:crystal(light(ice, 0.2), 0.8, 4.4, at(1.1, 0, 0.3, 8, 20, -16), { glass = true, alpha = 0.2 })
	k:crystal(ice, 0.7, 3.4, at(-1, 0, -0.3, -6, 0, 18), { glass = true, alpha = 0.2 })
	local bulb = k:box(rgb(214, 244, 255), 1.9, 1.9, 1.9, at(0, 11, 0, 45, 0, 35.26), NEON)
	k:box(ice, 2.5, 2.5, 2.5, at(0, 11, 0, 45, 30, 35.26), GLASS)
	return bulb
end

function styles.marais(k, _accent)
	local bark = rgb(96, 80, 56)
	k:box(bark, 1, 7, 1, at(0, 3.4, 1, 0, 0, 5), WOOD)
	k:box(bark, 0.9, 5, 0.9, at(-0.6, 8.6, 0.2, -24, 0, 8), WOOD)
	k:cyl(INK, 0.2, 1.2, at(-0.9, 10.1, -0.9))
	-- Un bocal de lucioles.
	k:cyl(rgb(150, 104, 62), 1.4, 0.5, at(-0.9, 9.4, -0.9))
	k:cyl(rgb(214, 246, 214), 2.1, 2.4, at(-0.9, 8, -0.9), GLASS)
	k:ball(rgb(226, 255, 110), 0.5, at(-1.3, 7.5, -1.1), NEON)
	k:ball(rgb(226, 255, 110), 0.4, at(-0.5, 8.5, -0.6), NEON)
	return k:ball(rgb(226, 255, 110), 0.7, at(-0.8, 8, -1), NEON)
end

function styles.champignons(k, accent)
	k:cyl(rgb(250, 236, 220), 1.5, 9.6, at(0, 4.8, 0), HARD)
	k:oval(rgb(250, 236, 220), 2.6, 2, 2.6, at(0, 0.6, 0))
	k:oval(accent, 6.4, 3.6, 6.4, at(0, 11, 0))
	for i, cf in { at(-1.4, 12.3, -1.7), at(1.7, 12, -1.6), at(0.1, 11.6, -2.8) } do
		k:oval(WHITE, 1.5 - i * 0.18, 0.7, 1.4 - i * 0.18, cf * at(0, 0, 0, -44, 0, 0))
	end
	return k:cyl(rgb(255, 226, 170), 4.6, 0.7, at(0, 9.7, 0), NEON)
end

function styles.cristaux(k, accent)
	local stone = rgb(92, 80, 124)
	k:cyl(stone, 2.4, 1.4, at(0, 0.7, 0), STONE)
	k:box(stone, 1.2, 8, 1.2, at(0, 5, 0, 0, 20, 0), STONE)
	k:cyl(dark(stone, 0.2), 2.3, 0.8, at(0, 9.2, 0), STONE)
	k:crystal(accent, 0.8, 2.6, at(0.7, 9.4, 0, 0, 0, -28))
	k:crystal(light(accent, 0.2), 0.8, 2.3, at(-0.7, 9.4, 0.1, 0, 30, 28))
	return k:box(light(accent, 0.35), 1.2, 3.4, 1.2, at(0, 11, 0, 0, 45, 0), NEON)
end

function styles.bonbons(k, _accent)
	local red = rgb(238, 62, 92)
	k:cyl(WHITE, 1, 10, at(0, 5, 0), HARD)
	for i = 0, 3 do
		k:cyl(red, 1.16, 0.9, at(0, 1.4 + i * 2.4, 0, 0, i * 30, 16))
	end
	-- Une sucette allumée, avec sa spirale.
	k:oval(rgb(120, 220, 255), 2.6, 0.9, 0.9, at(0, 9.6, -0.4, 0, 0, 8))
	local bulb = k:disc(rgb(255, 214, 232), 4.4, 1.1, at(0, 12, 0), NEON)
	k:disc(red, 3.1, 1.2, at(0, 12, 0))
	k:disc(WHITE, 1.9, 1.3, at(0, 12, 0))
	return bulb
end

function styles.ruines(k, _accent)
	local stone = rgb(202, 196, 178)
	k:box(dark(stone, 0.12), 2.8, 1, 2.8, at(0, 0.5, 0, 0, 6, 0), STONE)
	k:cyl(stone, 1.7, 7.6, at(0, 4.6, 0), STONE)
	k:box(light(stone, 0.12), 2.5, 0.9, 2.5, at(0, 8.7, 0, 0, -8, 0), STONE)
	k:cyl(rgb(140, 108, 74), 2.6, 0.9, at(0, 9.6, 0), METAL)
	k:oval(rgb(96, 150, 78), 1, 3.6, 0.8, at(0.6, 6.6, -0.6, 0, 0, 14))
	k:flame(3.2, at(0, 9.8, 0))
	return k:ball(BULB, 0.8, at(0, 10.6, -0.9), NEON)
end

local function brazier(iron: Color3, fire: Color3): (Kit, Color3) -> BasePart
	return function(k)
		around(3, 1, 0, function(cf)
			k:box(iron, 0.6, 9.6, 0.6, cf * at(0, 4.7, 0, -7, 0, 0), STONE)
		end)
		k:cyl(dark(iron, 0.1), 1.6, 0.5, at(0, 5, 0))
		k:cyl(iron, 3.4, 1.3, at(0, 9.8, 0), STONE)
		local bulb = k:cyl(fire, 2.8, 0.5, at(0, 10.5, 0), NEON)
		k:flame(3, at(0, 10.4, 0), fire)
		return bulb
	end
end
styles.cendres = brazier(rgb(76, 66, 72), rgb(255, 132, 50))
styles.volcan = brazier(rgb(50, 42, 48), rgb(255, 86, 24))

function styles.etoiles(k, _accent)
	local night = rgb(74, 62, 134)
	k:cyl(GOLD, 2.4, 0.8, at(0, 0.4, 0), METAL)
	k:cyl(night, 0.9, 10.4, at(0, 5.5, 0), HARD)
	k:cyl(GOLD, 1.5, 0.5, at(0, 9.2, 0), METAL)
	k:star(rgb(255, 232, 130), 4.6, 1, at(0, 11.7, 0), NEON)
	return k:ball(BULB, 1.7, at(0, 11.7, 0), NEON)
end

function styles.jungle(k, _accent)
	local bamboo = rgb(124, 176, 74)
	for i = 0, 2 do
		k:cyl(
			if i % 2 == 0 then bamboo else light(bamboo, 0.14),
			1.1 - i * 0.05,
			3.4,
			at(0, 1.6 + i * 3.3, 0),
			HARD
		)
	end
	k:cyl(dark(bamboo, 0.25), 1.35, 0.3, at(0, 3.3, 0))
	-- Trois grandes feuilles au-dessus d'un fruit qui brille.
	around(3, 1.9, 10.9, function(cf, i)
		k:oval(
			rgb(52, 150, 72):Lerp(rgb(120, 200, 84), i * 0.3),
			2,
			0.45,
			4.4,
			cf * at(0, 0, 0, -18, 0, 0)
		)
	end, 20)
	return k:oval(rgb(255, 196, 70), 1.9, 2.3, 1.9, at(0, 9.6, -0.9), NEON)
end

function styles.recif(k, accent)
	local coral = rgb(255, 128, 132)
	k:oval(rgb(236, 214, 170), 3.4, 1.6, 3.4, at(0, 0.3, 0), { mat = Enum.Material.Sand })
	k:tube(
		{ coral, light(coral, 0.12) },
		{ 0.7, 0.6, 0.55, 0.5 },
		9,
		26,
		at(0, 0, 1.4, -12, 0, 0),
		HARD
	)
	k:oval(light(coral, 0.1), 1, 3, 1, at(1, 3.4, 0.4, 0, 0, -38))
	-- Une petite méduse allumée.
	local bulb = k:oval(light(accent, 0.45), 3.6, 2.8, 3.6, at(0, 11, -0.6), {
		neon = true,
		alpha = 0.15,
	})
	around(4, 0.9, 9.3, function(cf, i)
		k:oval(WHITE, 0.4, 2.4 - i % 2 * 0.6, 0.4, at(0, 0, -0.6) * cf, { smooth = true })
	end)
	return bulb
end

function styles.arcenciel(k, _accent)
	k:cyl(WHITE, 0.9, 10, at(0, 5, 0), HARD)
	for i, color in { rgb(255, 104, 110), rgb(255, 216, 90), rgb(110, 190, 255) } do
		k:cyl(color, 1.2, 0.7, at(0, 1.6 + i * 1.7, 0))
	end
	-- Un petit nuage posé sur la lampe.
	k:oval(WHITE, 3.4, 2.2, 2.6, at(0, 12.1, 0), { smooth = true })
	k:oval(WHITE, 2.4, 1.6, 2, at(-1.6, 11.7, 0), { smooth = true })
	k:oval(WHITE, 2.4, 1.6, 2, at(1.6, 11.7, 0), { smooth = true })
	return k:ball(BULB, 1.9, at(0, 10.6, 0), NEON)
end

function styles.neon(k, _accent)
	local body, cyan, pink = rgb(40, 34, 62), rgb(0, 240, 225), rgb(255, 60, 200)
	k:box(body, 2.2, 0.8, 2.2, at(0, 0.4, 0), HARD)
	k:box(body, 1, 11, 1, at(0, 5.8, 0.5), HARD)
	k:box(cyan, 0.35, 9, 0.3, at(0, 5.4, 0), NEON)
	k:box(body, 1.6, 0.8, 5.6, at(0, 11.6, -1.4), HARD)
	k:box(pink, 1.9, 0.3, 5.9, at(0, 12.1, -1.4), NEON)
	return k:box(cyan, 1.2, 0.4, 4.4, at(0, 11.1, -1.7), NEON)
end

function styles.galaxie(k, accent)
	k:cyl(rgb(92, 76, 140), 2.4, 0.8, at(0, 0.4, 0), HARD)
	k:cyl(rgb(92, 76, 140), 0.7, 9.2, at(0, 5, 0), HARD)
	k:cyl(rgb(206, 156, 255), 1.1, 0.5, at(0, 3, 0), NEON)
	-- Une planète à anneau.
	k:cyl(rgb(255, 214, 120), 5.2, 0.24, at(0, 11, 0, 20, 0, 16), NEON)
	return k:ball(light(accent, 0.35), 2.9, at(0, 11, 0), NEON)
end

function styles.vip(k, _accent)
	local marble = rgb(250, 244, 232)
	k:box(GOLD, 2.6, 0.7, 2.6, at(0, 0.35, 0), METAL)
	k:cyl(marble, 1.3, 8.6, at(0, 5, 0), { solid = true, mat = Enum.Material.Marble })
	k:cyl(GOLD, 1.9, 0.6, at(0, 9.4, 0), METAL)
	-- Une couronne autour de la boule.
	around(4, 1.3, 10.2, function(cf)
		k:tri(GOLD, 1.3, 1.6, 0.4, cf, METAL)
	end)
	return k:ball(rgb(255, 238, 180), 2.6, at(0, 11, 0), NEON)
end

-- Pose le lampadaire d'un monde, tourné vers la route.
function Lamps.road(
	worldId: string,
	position: Vector3,
	toRoad: Vector3,
	accent: Color3,
	parent: Instance
)
	local model = Sculpt.model("Lampadaire", nil)
	local kit =
		Sculpt.new(model, CFrame.lookAt(position, position + toRoad), 1, { shadows = false })
	local bulb = (styles[worldId] or styles.prairie)(kit, accent)
	Build.light(bulb, bulb.Color:Lerp(accent, 0.3), 20, 1)
	model.Parent = parent
end

return Lamps
