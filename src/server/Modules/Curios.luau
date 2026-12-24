--!strict
-- Une petite curiosité par monde, au bord de la route, et les jouets géants autour de la ville.
-- (24/12, demande de Nephos : plus rien de casino. Elles remplacent les dés et les jetons
-- géants.) Tout est en Parts (shared/Sculpt), dessins originaux, 15 à 45 pièces chacune.
-- L'avant regarde -Z ; Landmarks choisit la place et tourne l'objet vers la route.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local Curios = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look
type Draw = (Kit) -> ()

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD
local NEON, METAL = Sculpt.NEON, Sculpt.METAL
local HARD: Look = { solid = true }
local SOFT: Look = { solid = false }
local SMOOTH: Look = { solid = true, smooth = true }
local STONE: Look = { mat = Enum.Material.Slate, solid = true }
local WOOD: Look = { mat = Enum.Material.Wood, solid = true }
local SAND: Look = { mat = Enum.Material.Sandstone, solid = true }
local GOLD_HARD: Look = { shine = 0.28, solid = true }

-- Yeux ronds et noirs avec un reflet.
local function eyes(k: Kit, spread: number, y: number, z: number, d: number)
	for _, side in { -1, 1 } do
		k:oval(INK, d, d * 1.15, d * 0.5, at(side * spread, y, z), SOFT)
		k:ball(WHITE, d * 0.36, at(side * spread + d * 0.18, y + d * 0.24, z - d * 0.2), SOFT)
	end
end

local WORLD: { [string]: { name: string, draw: Draw } } = {}

WORLD.prairie = {
	name = "Epouvantail",
	draw = function(k: Kit)
		local straw, shirt = rgb(250, 206, 92), rgb(86, 150, 226)
		k:cyl(rgb(150, 102, 66), 0.8, 13, at(0, 6, 0.4), WOOD)
		k:cyl(rgb(150, 102, 66), 0.7, 13, at(0, 8.4, 0.4, 0, 0, 90), WOOD)
		k:oval(shirt, 5, 5.6, 3, at(0, 7.6, 0), HARD)
		for _, side in { -1, 1 } do
			k:oval(shirt, 4.6, 1.9, 1.9, at(side * 3.4, 8.6, 0, 0, 0, side * 6), SOFT)
			k:oval(straw, 1.8, 1.4, 1.2, at(side * 6, 8.6, 0), SOFT)
			k:oval(rgb(196, 120, 70), 2.2, 4, 2.2, at(side * 1.2, 4, 0), SOFT)
			k:oval(straw, 1.8, 1.4, 1.8, at(side * 1.2, 1.9, 0), SOFT)
		end
		k:ball(rgb(244, 214, 160), 4.2, at(0, 12, 0), SMOOTH)
		eyes(k, 0.9, 12.3, -1.95, 0.7)
		k:tri(rgb(255, 140, 50), 0.7, 1, 0.5, at(0, 11.4, -2.1), SOFT)
		k:smile(1.5, at(0, 10.9, -1.95))
		k:cyl(rgb(226, 160, 70), 7, 0.5, at(0, 13.6, 0, 0, 0, 5), HARD)
		k:cone(rgb(226, 160, 70), 4.2, 3.6, at(0, 13.7, 0, 0, 0, 5), 7)
		k:cyl(rgb(222, 70, 74), 4, 0.6, at(0, 14, 0, 0, 0, 5), SOFT)
		-- Corbeau ami et citrouilles.
		k:oval(INK, 1.3, 1.2, 2, at(4.6, 10, 0), SOFT)
		k:ball(INK, 1.1, at(4.6, 10.8, -0.8), SOFT)
		k:tri(rgb(255, 180, 60), 0.4, 0.8, 0.4, at(4.6, 10.8, -1.2, -90, 0, 0), SOFT)
		for i, spot in { { -4, -2, 3.4 }, { 4.4, -1.4, 2.8 }, { 2, -3.6, 2 } } do
			k:oval(
				if i == 2 then rgb(255, 170, 60) else rgb(255, 136, 44),
				spot[3],
				spot[3] * 0.8,
				spot[3],
				at(spot[1], spot[3] * 0.36, spot[2]),
				HARD
			)
			k:cyl(rgb(92, 150, 70), 0.4, 0.8, at(spot[1], spot[3] * 0.8, spot[2], 12, 0, 0), SOFT)
		end
	end,
}

WORLD.foret = {
	name = "GrandGland",
	draw = function(k: Kit)
		local nut, cap = rgb(206, 138, 72), rgb(122, 82, 56)
		k:group(at(0, 5.6, 0, 0, 0, -16), function()
			k:oval(nut, 9.4, 11.4, 9.4, at(0, 0, 0), SMOOTH)
			k:ball(dark(nut, 0.1), 1.6, at(0, -5.6, 0), SOFT)
			k:oval(cap, 10.8, 6.4, 10.8, at(0, 4, 0), HARD)
			around(9, 5.1, 3, function(cf, i)
				k:oval(if i % 2 == 0 then light(cap, 0.14) else cap, 2.4, 2, 1.4, cf, SOFT)
			end)
			k:cyl(cap, 1.2, 3, at(0, 8, 0, 0, 0, 14), WOOD)
			k:oval(rgb(96, 190, 80), 4.4, 0.6, 2.4, at(2.4, 8.4, 0, 0, 0, 20), SOFT)
			eyes(k, 1.7, -0.6, -4.5, 1.3)
			k:oval(rgb(255, 150, 130), 1.4, 0.7, 0.4, at(-3, -2, -3.6, 0, 30, 0), SOFT)
			k:oval(rgb(255, 150, 130), 1.4, 0.7, 0.4, at(3, -2, -3.6, 0, -30, 0), SOFT)
			k:oval(INK, 1.6, 0.8, 0.4, at(0, -2.2, -4.4), SOFT)
		end)
		for i, spot in { { -5, -3, 3 }, { 5.6, -2, 2.4 }, { 4, 4, 3.4 } } do
			k:oval(
				if i == 2 then rgb(96, 180, 86) else rgb(72, 150, 76),
				spot[3] * 1.4,
				spot[3] * 0.8,
				spot[3],
				at(spot[1], spot[3] * 0.3, spot[2]),
				SOFT
			)
		end
	end,
}

WORLD.plage = {
	name = "ChateauDeSable",
	draw = function(k: Kit)
		local sand, wet = rgb(250, 218, 150), rgb(232, 190, 116)
		k:cyl(wet, 16, 1.4, at(0, 0.5, 0), HARD)
		k:box(sand, 8, 5, 8, at(0, 3.4, 0), HARD)
		for _, x in { -4, 4 } do
			for _, z in { -4, 4 } do
				k:cyl(sand, 3.4, 7, at(x, 4.4, z), HARD)
				around(5, 1.4, 8.3, function(cf)
					k:box(wet, 0.9, 1, 0.8, cf, SOFT)
				end)
			end
		end
		k:cyl(sand, 4.4, 9, at(0, 7.4, 0.6), HARD)
		k:cone(rgb(255, 128, 120), 5, 3.4, at(0, 11.8, 0.6), 7)
		k:cyl(WHITE, 0.24, 3, at(0, 16, 0.6), SOFT)
		k:tri(rgb(90, 190, 255), 1.6, 2, 0.2, at(0.1, 16.6, 0.6, 0, 0, -90), SOFT)
		k:box(rgb(126, 84, 60), 2, 2.8, 0.5, at(0, 2.8, -4.1), SOFT)
		k:disc(rgb(126, 84, 60), 2, 0.54, at(0, 4.2, -4.1), SOFT)
		for i = -1, 1, 2 do
			k:disc(rgb(255, 176, 200), 1.4, 0.5, at(i * 2, 4.2, -4.1), SOFT)
		end
		-- Seau et pelle.
		k:cyl(rgb(255, 92, 92), 3, 3.2, at(-7.6, 1.8, -5), HARD)
		k:cyl(rgb(255, 214, 90), 3.3, 0.6, at(-7.6, 3.4, -5), SOFT)
		k:cyl(rgb(255, 214, 90), 0.5, 5, at(7.4, 3, -4.6, 20, 0, 12), SOFT)
		k:oval(rgb(80, 170, 255), 2, 2.4, 0.6, at(7.9, 0.8, -5.4, 20, 0, 12), SOFT)
		k:star(rgb(255, 150, 90), 2.6, 0.5, at(2.6, 1.3, -6.6, 70, 10, 0), SOFT)
	end,
}

WORLD.desert = {
	name = "ChatSphinx",
	draw = function(k: Kit)
		local stone, wrap = rgb(240, 206, 128), rgb(50, 110, 206)
		k:box(rgb(218, 182, 112), 9, 1.6, 17, at(0, 0.8, 1), SAND)
		k:oval(stone, 7, 6.4, 13, at(0, 4.2, 2.6), HARD)
		for _, side in { -1, 1 } do
			k:oval(stone, 2.2, 2.2, 8, at(side * 2.2, 2.6, -4), HARD)
			k:oval(stone, 3, 4, 5, at(side * 3, 3.4, 6), HARD)
			k:tri(stone, 2.2, 2.6, 1.2, at(side * 2, 13, -2.4, 0, 0, side * -8), SOFT)
			k:box(wrap, 1.4, 5.4, 3, at(side * 3.2, 8.4, -2, 0, 0, side * 12), SOFT)
			k:box(GOLD, 1.5, 0.7, 3.1, at(side * 3.1, 9.4, -2, 0, 0, side * 12), METAL)
			k:box(GOLD, 1.5, 0.7, 3.1, at(side * 3.5, 7.4, -2, 0, 0, side * 12), METAL)
			k:oval(
				rgb(90, 255, 220),
				1.2,
				0.8,
				0.5,
				at(side * 1.2, 10.9, -4.9, 0, side * -12, side * 14),
				NEON
			)
		end
		k:oval(stone, 6, 5.6, 5.2, at(0, 10.6, -2.4), SMOOTH)
		k:oval(wrap, 6.4, 2.4, 5, at(0, 12.6, -2), SOFT)
		k:cyl(GOLD, 5.8, 0.7, at(0, 12, -2.2, -8, 0, 0), METAL)
		k:gem(rgb(90, 255, 220), 1.1, at(0, 12.4, -5))
		k:oval(rgb(255, 150, 140), 0.8, 0.5, 0.5, at(0, 9.9, -5), SOFT)
		for _, side in { -1, 1 } do
			k:oval(light(stone, 0.3), 1.6, 1.1, 0.8, at(side * 0.7, 9.4, -4.7), SOFT)
		end
		k:tube({ stone }, { 0.7, 0.65, 0.6, 0.5 }, 8, 70, at(3, 2, 8, 50, 60, 0))
	end,
}

WORLD.canyon = {
	name = "Chariot",
	draw = function(k: Kit)
		local wood, cloth = rgb(180, 118, 72), rgb(255, 246, 226)
		k:box(wood, 7, 3, 13, at(0, 5, 1), WOOD)
		k:box(light(wood, 0.16), 7.6, 0.7, 13.6, at(0, 6.4, 1), WOOD)
		for i = 0, 3 do
			k:disc(
				if i % 2 == 0 then cloth else rgb(246, 230, 200),
				8,
				3.4,
				at(0, 8.5, -3.1 + i * 3.1),
				HARD
			)
			k:disc(rgb(214, 92, 72), 8.4, 0.5, at(0, 8.4, -4.9 + i * 3.3), SOFT)
		end
		for _, x in { -4, 4 } do
			for _, z in { -3, 5 } do
				k:group(at(x, 2.8, z, 0, 90, 0), function()
					k:disc(rgb(120, 76, 50), 5.6, 0.8, at(0, 0, 0), HARD)
					k:disc(light(wood, 0.3), 4.6, 0.9, at(0, 0, 0), SOFT)
					for i = 0, 2 do
						k:box(rgb(120, 76, 50), 0.6, 5, 1, at(0, 0, 0, 0, 0, i * 60), SOFT)
					end
					k:disc(GOLD, 1.4, 1.1, at(0, 0, 0), METAL)
				end)
			end
		end
		for _, x in { -1.4, 1.4 } do
			k:box(rgb(120, 76, 50), 0.5, 0.5, 8, at(x, 3.4, -9, -10, 0, 0), WOOD)
		end
		k:cyl(rgb(150, 98, 60), 2.8, 3.6, at(6.6, 1.8, -4), WOOD)
		k:cyl(rgb(110, 112, 130), 3, 0.4, at(6.6, 2.6, -4), METAL)
	end,
}

WORLD.neige = {
	name = "BonhommeDeNeige",
	draw = function(k: Kit)
		local snow, scarf = rgb(250, 252, 255), rgb(236, 74, 84)
		k:oval(snow, 9, 8, 9, at(0, 3.6, 0), SMOOTH)
		k:oval(snow, 6.8, 6.2, 6.8, at(0, 9.2, 0), SMOOTH)
		k:ball(snow, 5, at(0, 13.6, 0), SMOOTH)
		eyes(k, 1, 14.2, -2.3, 0.8)
		k:cone(rgb(255, 146, 54), 1, 3, at(0, 13.5, -2.2, -90, 0, 0), 6)
		for i = -2, 2 do
			k:ball(INK, 0.42, at(i * 0.55, 12.4 + math.abs(i) * 0.24, -2.25), SOFT)
		end
		k:cyl(scarf, 5, 1.1, at(0, 11.6, 0), SOFT)
		k:box(scarf, 1.4, 4, 0.7, at(1.6, 9.6, -3.2, 14, 0, -8), SOFT)
		k:box(light(scarf, 0.5), 1.6, 0.7, 0.9, at(1.75, 8.6, -3.4, 14, 0, -8), SOFT)
		for i = 0, 1 do
			k:ball(rgb(80, 130, 220), 0.9, at(0, 9.6 - i * 2, -3.3 - (1 - i) * 0.05), SOFT)
		end
		for _, side in { -1, 1 } do
			k:cyl(rgb(122, 80, 54), 0.5, 5.4, at(side * 5, 10.4, 0, 0, 0, side * -58), SOFT)
			k:cyl(rgb(122, 80, 54), 0.36, 1.8, at(side * 6.6, 11.8, 0, 0, 0, side * -10), SOFT)
		end
		k:cyl(rgb(60, 80, 160), 6.4, 0.6, at(0, 15.6, 0, 0, 0, 6), SOFT)
		k:cyl(rgb(60, 80, 160), 4, 3.6, at(-0.2, 17.4, 0, 0, 0, 6), HARD)
		k:cyl(rgb(255, 206, 90), 4.2, 0.8, at(-0.1, 16.2, 0, 0, 0, 6), SOFT)
	end,
}

WORLD.glacier = {
	name = "MammouthGele",
	draw = function(k: Kit)
		-- Un petit mammouth content, pris dans un bloc de glace.
		local fur, cream = rgb(164, 104, 78), rgb(255, 244, 220)
		k:oval(fur, 8, 7.4, 10, at(0, 6.4, 1), SOFT)
		k:ball(fur, 6.6, at(0, 9, -4), SOFT)
		k:oval(dark(fur, 0.16), 4.4, 2.6, 4, at(0, 12.2, -3.6), SOFT)
		eyes(k, 1.7, 9.6, -7, 0.9)
		k:tube({ fur, light(fur, 0.1) }, { 1.1, 1, 0.9, 0.8 }, 7, -80, at(0, 8.2, -7, 158, 0, 0))
		for _, side in { -1, 1 } do
			k:oval(dark(fur, 0.1), 1.4, 4, 3, at(side * 3.8, 9, -3.4, 0, side * 24, 0), SOFT)
			k:tube(
				{ cream },
				{ 0.6, 0.5, 0.36 },
				5,
				-90,
				at(side * 1.9, 7.4, -6.6, 140, side * -14, 0)
			)
			for _, z in { -1.4, 3.6 } do
				k:cyl(fur, 2.6, 4, at(side * 2.4, 2.8, z), SOFT)
			end
		end
		k:box(
			rgb(150, 220, 255),
			13,
			15,
			19,
			at(0, 7.4, -1.6, 0, 4, 0),
			{ glass = true, alpha = 0.62, solid = true }
		)
		for i, spot in
			{ { -7, -9, 5, 20 }, { 7.4, -8.4, 6.6, -16 }, { 7.8, 6, 5, -20 }, { -7.4, 5, 6, 18 } }
		do
			k:crystal(
				if i % 2 == 0 then rgb(190, 238, 255) else rgb(132, 208, 255),
				2.2,
				spot[3],
				at(spot[1], -0.2, spot[2], 0, i * 30, spot[4]),
				{ glass = true, alpha = 0.1, solid = true }
			)
		end
		k:oval(rgb(250, 252, 255), 11, 1.6, 15, at(0.4, 15, -1), SOFT)
	end,
}

WORLD.marais = {
	name = "GrenouilleGeante",
	draw = function(k: Kit)
		local green, belly = rgb(104, 180, 82), rgb(226, 240, 160)
		k:oval(rgb(84, 140, 80), 17, 1.4, 15, at(0, 0.4, 0), HARD)
		k:oval(green, 12, 8.4, 10.6, at(0, 5, 0.6), SMOOTH)
		k:oval(belly, 9, 6.4, 6, at(0, 4.4, -2.6), SOFT)
		for _, side in { -1, 1 } do
			k:ball(green, 4.4, at(side * 3.4, 9.2, -1.4), SMOOTH)
			k:oval(WHITE, 3.2, 3.2, 1.6, at(side * 3.5, 9.4, -3), SOFT)
			k:oval(INK, 1.5, 2.2, 1, at(side * 3.4, 9.3, -3.6), SOFT)
			k:ball(WHITE, 0.6, at(side * 3.4 + 0.4, 10, -4.1), SOFT)
			k:oval(green, 4, 5.4, 6, at(side * 6, 3, 1.6, 0, side * -20, 0), HARD)
			k:oval(light(green, 0.14), 4, 1.2, 3.6, at(side * 5.6, 0.9, -4), SOFT)
			k:oval(
				rgb(255, 160, 150),
				1.7,
				0.9,
				0.5,
				at(side * 4.6, 6, -4.1, 0, side * -30, 0),
				SOFT
			)
			k:oval(dark(green, 0.16), 2.4, 1, 2, at(side * 3.6, 7.8, 4.2, 30, 0, side * -30), SOFT)
		end
		k:oval(INK, 6.2, 0.5, 1, at(0, 6.2, -4.7), SOFT)
		-- Couronne : la grenouille est peut-être un prince.
		k:cyl(GOLD, 3.6, 1.2, at(0, 9.8, 0.4), METAL)
		around(5, 1.6, 10.4, function(cf)
			k:tri(GOLD, 1.3, 1.5, 0.5, cf, METAL)
		end)
		k:bloom(rgb(255, 170, 214), 4, at(7.6, 1.2, -5.4), rgb(255, 224, 110), 6)
	end,
}

WORLD.champignons = {
	name = "EscargotGeant",
	draw = function(k: Kit)
		local skin, shell = rgb(250, 220, 176), rgb(232, 92, 122)
		k:oval(skin, 5, 3.4, 16, at(0, 1.6, 0), SMOOTH)
		k:tube({ skin }, { 2, 1.9, 1.9 }, 7, 0, at(0, 1.6, -6, -14, 0, 0))
		k:ball(skin, 4.4, at(0, 8.6, -8), SMOOTH)
		for _, side in { -1, 1 } do
			k:cyl(skin, 0.6, 3.4, at(side * 1.2, 11.4, -8.2, -10, 0, side * -14), SOFT)
			k:ball(WHITE, 1.9, at(side * 1.6, 13.4, -8.6), SOFT)
			k:oval(INK, 0.9, 1.2, 0.5, at(side * 1.6, 13.4, -9.4), SOFT)
			k:oval(rgb(255, 150, 140), 1, 0.6, 0.4, at(side * 1.6, 8.2, -9.7), SOFT)
		end
		k:smile(1.6, at(0, 8.2, -10.1))
		-- Coquille en spirale.
		for i, spec in { { 12, 5 }, { 9.4, 5.8 }, { 6.6, 6.6 }, { 3.6, 7.4 } } do
			k:disc(
				if i % 2 == 1 then shell else rgb(255, 236, 214),
				spec[1],
				spec[2],
				at(0, 7.6 + i * 0.2, 2 - i * 0.2, 0, 90, 0),
				HARD
			)
		end
		for i, spot in { { 13.4, 0.4, 1.6 }, { 12.6, 4.4, 1.3 }, { 11.4, -2, 1.2 } } do
			k:cyl(rgb(250, 236, 220), spot[3] * 0.7, spot[3] * 1.4, at(0, spot[1], spot[2]), SOFT)
			k:oval(
				if i == 2 then rgb(150, 110, 230) else rgb(255, 180, 70),
				spot[3] * 2,
				spot[3] * 1.2,
				spot[3] * 2,
				at(0, spot[1] + spot[3] * 0.8, spot[2]),
				SOFT
			)
		end
	end,
}

WORLD.cristaux = {
	name = "Wagonnet",
	draw = function(k: Kit)
		local steel = rgb(98, 96, 132)
		k:box(steel, 8, 4.6, 10, at(0, 4.4, 0), HARD)
		k:box(light(steel, 0.25), 9, 1, 11, at(0, 6.8, 0), METAL)
		k:box(light(steel, 0.25), 8.4, 0.8, 0.6, at(0, 4, -5.1), METAL)
		for _, x in { -3.8, 3.8 } do
			for _, z in { -3, 3 } do
				k:disc(INK, 2.8, 1, at(x, 1.7, z, 0, 90, 0), HARD)
				k:disc(GOLD, 1.3, 1.2, at(x, 1.7, z, 0, 90, 0), METAL)
			end
			k:box(rgb(170, 172, 196), 0.6, 0.6, 18, at(x, 0.3, 0), METAL)
		end
		local tones =
			{ rgb(214, 130, 255), rgb(120, 220, 255), rgb(255, 150, 226), rgb(150, 255, 214) }
		for i, spot in
			{
				{ 0, 0, 3, 9 },
				{ -2.4, -2, 2.2, 6.4 },
				{ 2.6, -1.6, 2.2, 7 },
				{ -1.8, 2.6, 2.4, 7 },
				{ 2.4, 2.8, 2, 5.6 },
			}
		do
			k:crystal(
				tones[i % 4 + 1],
				spot[3],
				spot[4],
				at(spot[1], 6, spot[2], spot[2] * 6, i * 40, spot[1] * -7)
			)
		end
		local glow = k:ball(rgb(240, 190, 255), 1, at(0, 9, 0), NEON)
		Build.light(glow, rgb(220, 150, 255), 22, 1.2)
	end,
}

WORLD.bonbons = {
	name = "Cupcake",
	draw = function(k: Kit)
		local case, icing = rgb(120, 200, 255), rgb(255, 150, 196)
		k:cyl(case, 9, 6, at(0, 3, 0), HARD)
		around(14, 4.5, 3, function(cf, i)
			k:box(
				if i % 2 == 0 then WHITE else light(case, 0.3),
				1.4,
				6.1,
				0.7,
				cf * at(0, 0, 0, -7, 0, 0),
				SOFT
			)
		end)
		k:oval(icing, 12.4, 5, 12.4, at(0, 7, 0), SMOOTH)
		k:oval(light(icing, 0.16), 9.4, 4.6, 9.4, at(0, 9.6, 0), SMOOTH)
		k:oval(icing, 6.4, 4, 6.4, at(0, 12, 0), SMOOTH)
		k:ball(rgb(236, 48, 76), 3, at(0, 14.6, 0), SMOOTH)
		k:cyl(rgb(110, 160, 70), 0.3, 2.2, at(0.4, 16.6, 0, 0, 0, -18), SOFT)
		for i = 0, 11 do
			local y = 7.6 + (i % 3) * 2.4
			local r = 5.7 - (i % 3) * 1.5
			k:oval(
				({ rgb(255, 230, 90), rgb(120, 230, 160), WHITE, rgb(150, 130, 255) })[i % 4 + 1],
				0.5,
				1.4,
				0.5,
				at(0, y, 0, 0, i * 31, 0) * at(0, 0, -r, 0, 0, i * 50),
				SOFT
			)
		end
		eyes(k, 1.6, 6.8, -6, 1.2)
		k:smile(1.8, at(0, 5.6, -6.3))
	end,
}

WORLD.ruines = {
	name = "TeteDeStatue",
	draw = function(k: Kit)
		local marble, moss = rgb(226, 222, 206), rgb(118, 160, 84)
		k:group(at(0, 5.6, 0, 8, 0, 14), function()
			k:oval(marble, 9.4, 12, 9.4, at(0, 0, 0), STONE)
			k:box(light(marble, 0.2), 2, 4.6, 2.4, at(0, 0, -4.6), STONE)
			k:oval(light(marble, 0.2), 7.4, 1.8, 2, at(0, 2.6, -4), STONE)
			for _, side in { -1, 1 } do
				k:oval(dark(marble, 0.3), 2.3, 1.2, 0.8, at(side * 2.2, 1, -4.4), SOFT)
				k:oval(rgb(110, 255, 214), 1.2, 0.8, 0.8, at(side * 2.2, 1, -4.6), NEON)
				k:oval(marble, 1.4, 3, 2.4, at(side * 4.7, 0, 0), STONE)
			end
			k:oval(dark(marble, 0.2), 3.6, 0.8, 0.8, at(0, -3.4, -4), SOFT)
			-- Couronne de lauriers.
			around(11, 4.7, 4, function(cf, i)
				if i ~= 5 and i ~= 6 then
					k:oval(
						if i % 2 == 0 then moss else light(moss, 0.2),
						1.2,
						2.6,
						0.6,
						cf * at(0, 0, 0, -18, 0, if i > 5 then 40 else -40),
						SOFT
					)
				end
			end)
		end)
		k:cyl(marble, 5, 3, at(-1.4, 0.8, 0.4, 0, 0, 10), STONE)
		for i, spot in { { -7, -3, 2.6 }, { 6.4, -3.6, 2 }, { 7, 2, 3 } } do
			k:box(
				if i == 2 then dark(marble, 0.14) else marble,
				spot[3],
				spot[3] * 0.8,
				spot[3],
				at(spot[1], spot[3] * 0.3, spot[2], i * 12, i * 40, 8),
				STONE
			)
		end
		k:oval(moss, 8, 1.6, 6, at(4, 0.3, 1.4), SOFT)
	end,
}

WORLD.cendres = {
	name = "CraneDeDragon",
	draw = function(k: Kit)
		local bone = rgb(236, 226, 206)
		k:oval(rgb(86, 80, 96), 18, 1.6, 17, at(0, 0.3, 0), STONE)
		k:oval(bone, 9.4, 7.4, 9, at(0, 6, 2.4), SMOOTH)
		k:oval(bone, 7, 4.4, 11, at(0, 4.8, -4, 6, 0, 0), SMOOTH)
		k:oval(dark(bone, 0.12), 6.4, 1.8, 11, at(0, 1.8, -3.4, -6, 0, 0), SMOOTH)
		for _, side in { -1, 1 } do
			k:oval(INK, 3, 2.6, 2, at(side * 3, 7, -1.4, 0, side * -44, side * 18), SOFT)
			k:oval(rgb(255, 120, 40), 1.4, 1.4, 1.4, at(side * 3.2, 7, -1.9), NEON)
			k:oval(INK, 0.9, 0.8, 1.2, at(side * 1.4, 6.4, -8.8), SOFT)
			k:tube(
				{ dark(bone, 0.24), dark(bone, 0.32) },
				{ 1.2, 1, 0.75, 0.4 },
				10,
				60,
				at(side * 3.4, 8.6, 4.4, 30, side * -14, side * -30)
			)
			for i = 0, 3 do
				k:tri(
					WHITE,
					1.1,
					2.2 - i * 0.2,
					0.9,
					at(side * (2.2 + i * 0.28), 4.2, -8 + i * 2.2, 0, 0, 180),
					SOFT
				)
				k:tri(WHITE, 0.9, 1.4, 0.8, at(side * (2 + i * 0.24), 2.4, -7.4 + i * 2.2), SOFT)
			end
		end
		for i = 0, 2 do
			k:tri(
				dark(bone, 0.24),
				1.6,
				2.6 - i * 0.5,
				0.8,
				at(0, 9.4 - i * 0.7, 2.6 + i * 2.2, 20 + i * 10, 90, 0),
				SOFT
			)
		end
		local ember = k:oval(rgb(255, 110, 40), 4, 0.6, 5, at(0, 3.3, -3.6), NEON)
		Build.light(ember, rgb(255, 130, 60), 20, 1.3)
	end,
}

WORLD.volcan = {
	name = "NidDeDragon",
	draw = function(k: Kit)
		local shell = { rgb(236, 72, 60), rgb(255, 158, 60), rgb(124, 72, 190) }
		around(10, 6, 1.4, function(cf, i)
			k:oval(
				if i % 2 == 0 then rgb(82, 66, 72) else rgb(106, 84, 86),
				5,
				3.4,
				3.6,
				cf * at(0, 0, 0, i * 9, 0, 10),
				STONE
			)
		end)
		k:cyl(rgb(255, 106, 34), 10, 0.8, at(0, 0.9, 0), NEON)
		for i, spot in { { 0, 1.6, 6.4, 8.6 }, { -3, -2.2, 4.4, 6 }, { 3.2, -2, 4.2, 5.6 } } do
			local color = shell[i]
			k:group(at(spot[1], 1 + spot[4] * 0.45, spot[2], 0, 0, spot[1] * -4), function()
				k:oval(color, spot[3], spot[4], spot[3], at(0, 0, 0), SMOOTH)
				around(5, spot[3] * 0.43, spot[4] * 0.16, function(cf, j)
					k:oval(
						light(color, 0.35),
						spot[3] * 0.24,
						spot[4] * 0.16,
						0.6,
						cf * at(0, (j % 2) * -spot[4] * 0.3, 0.1),
						SOFT
					)
				end)
			end)
		end
		-- Bébé dragon qui sort la tête du plus gros œuf.
		k:oval(rgb(255, 214, 120), 4, 3.4, 3.8, at(0, 10, 1.2), SMOOTH)
		eyes(k, 0.95, 10.4, -0.6, 0.9)
		k:smile(1, at(0, 9.3, -0.7))
		for _, side in { -1, 1 } do
			k:tri(
				rgb(255, 120, 60),
				0.9,
				1.7,
				0.7,
				at(side * 1.2, 11.3, 1.4, 0, 0, side * -18),
				SOFT
			)
		end
		k:cone(shell[1], 3.4, 2, at(0.6, 11.5, 1.8, 0, 0, -14), 6)
	end,
}

WORLD.etoiles = {
	name = "LuneEndormie",
	draw = function(k: Kit)
		local moon = rgb(255, 232, 150)
		k:oval(rgb(236, 232, 255), 13, 4, 9, at(0, 1.4, 0.4), SMOOTH)
		k:oval(WHITE, 8, 4, 7, at(-4.6, 1.2, -1.4), SMOOTH)
		k:oval(WHITE, 7, 3.4, 6, at(5, 1, -1), SMOOTH)
		-- Croissant : sept boules en arc.
		for i = 0, 14 do
			local d = 5.4 - math.abs(i - 7) * 0.56
			k:oval(moon, d, d, d * 0.92, at(0, 9.6, 0, 0, 0, 196 + i * 15.6) * at(0, 5, 0), SMOOTH)
		end
		-- Visage endormi et bonnet de nuit.
		for _, side in { -1, 1 } do
			k:oval(INK, 1.3, 0.34, 0.4, at(4 + side * 1.2, 9.8, -2.5, 0, 0, side * -12), SOFT)
		end
		k:oval(rgb(255, 160, 140), 1.1, 0.7, 0.4, at(5.8, 8.6, -2.3), SOFT)
		k:oval(INK, 0.7, 0.7, 0.4, at(4, 8, -2.5), SOFT)
		k:cone(rgb(110, 96, 220), 4, 6, at(1.6, 14.6, 0, 0, 0, 24), 7)
		k:ball(WHITE, 1.6, at(-0.8, 20.2, 0), SOFT)
		for i, spot in { { -4.6, 12, 2.4 }, { -1.6, 8.4, 1.6 }, { 8.4, 14.6, 1.8 } } do
			k:star(
				if i == 2 then WHITE else rgb(255, 224, 110),
				spot[3],
				0.4,
				at(spot[1], spot[2], -0.6),
				NEON
			)
		end
	end,
}

WORLD.jungle = {
	name = "Toucan",
	draw = function(k: Kit)
		-- Totem de la jungle : trois têtes joyeuses empilées, un toucan dessus.
		local wood = { rgb(226, 120, 66), rgb(70, 176, 150), rgb(236, 186, 72) }
		for i = 0, 2 do
			k:group(at(0, 2.8 + i * 5, 0), function()
				local c = wood[i + 1]
				k:cyl(c, 6.4 - i * 0.4, 4.8, at(0, 0, 0), HARD)
				k:cyl(dark(c, 0.24), 6.8 - i * 0.4, 0.7, at(0, 2.3, 0), WOOD)
				for _, side in { -1, 1 } do
					k:oval(WHITE, 1.9, 1.7, 0.7, at(side * 1.4, 0.7, -2.8), SOFT)
					k:oval(INK, 0.9, 1.1, 0.5, at(side * 1.3, 0.7, -3.2), SOFT)
					k:tri(
						light(c, 0.24),
						2.4,
						3.4,
						0.9,
						at(side * 2.9, -0.6, 0, 0, 0, side * -70),
						HARD
					)
				end
				k:box(dark(c, 0.3), 3.2, 1, 0.8, at(0, -1.2, -2.9), SOFT)
				for j = -1, 1 do
					k:box(WHITE, 0.7, 0.6, 0.9, at(j, -1.1, -2.95), SOFT)
				end
			end)
		end
		k:group(at(0, 16.4, 0), function()
			k:oval(rgb(40, 40, 58), 3.4, 4.4, 3.8, at(0, 1.4, 0.4), SOFT)
			k:oval(WHITE, 2.4, 2.4, 1.6, at(0, 2, -1.1), SOFT)
			k:oval(rgb(255, 160, 50), 1.5, 1.7, 4.4, at(0, 2.4, -3.2, 10, 0, 0), SOFT)
			k:ball(rgb(220, 60, 60), 1.1, at(0, 2, -5.1), SOFT)
			eyes(k, 0.95, 3.2, -1.6, 0.6)
			k:oval(rgb(40, 40, 58), 1.4, 0.6, 3.4, at(0, 0, 3, 26, 0, 0), SOFT)
		end)
		for i = 0, 4 do
			k:oval(
				if i % 2 == 0 then rgb(80, 170, 84) else rgb(110, 196, 86),
				2.4,
				0.5,
				6,
				at(0, 0.8, 0, 0, i * 72 + 30, 0) * at(0, 0.4, -4.4, 18, 0, 0),
				SOFT
			)
		end
	end,
}

WORLD.recif = {
	name = "PalourdeGeante",
	draw = function(k: Kit)
		local shell, flesh = rgb(176, 130, 240), rgb(255, 176, 206)
		k:oval(rgb(250, 228, 168), 18, 1.6, 15, at(0, 0.3, 0), HARD)
		-- Bas et haut de la coquille : des côtes en éventail.
		for i = -3, 3 do
			local tone = if i % 2 == 0 then shell else light(shell, 0.25)
			k:oval(
				tone,
				2.8,
				3,
				11 - math.abs(i) * 1.1,
				at(0, 2, 4, -6, i * 17, 0) * at(0, 0, -4.4),
				SMOOTH
			)
			k:oval(
				tone,
				2.8,
				2,
				11 - math.abs(i) * 1.1,
				at(0, 4.4, 4.4, 44, i * 17, 0) * at(0, 0, -4.4),
				SMOOTH
			)
		end
		k:oval(flesh, 11, 2.4, 8, at(0, 3.4, -0.6), SOFT)
		k:ball(shell, 3.4, at(0, 3.2, 5), SMOOTH)
		local pearl = k:ball(
			rgb(255, 246, 255),
			4.4,
			at(0, 5.6, -1.6),
			{ solid = true, smooth = true, shine = 0.2 }
		)
		Build.light(pearl, rgb(255, 220, 250), 20, 1.2)
		Build.particles(
			pearl,
			rgb(220, 244, 255),
			{ Rate = 4, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(20, 20) }
		)
		k:star(rgb(255, 130, 80), 3.4, 0.7, at(-7, 1.4, -5.6, 72, 20, 0), SOFT)
		for i = 0, 2 do
			k:cyl(
				if i == 1 then rgb(255, 178, 90) else rgb(255, 120, 150),
				0.9,
				4 + i,
				at(7.4 + i * 0.7, 2 + i * 0.4, 1 - i * 1.4, 0, 0, -16 + i * 16),
				HARD
			)
		end
	end,
}

WORLD.arcenciel = {
	name = "ChaudronDOr",
	draw = function(k: Kit)
		local iron = rgb(66, 58, 92)
		local rainbow = {
			rgb(255, 104, 112),
			rgb(255, 176, 80),
			rgb(255, 232, 100),
			rgb(120, 224, 130),
			rgb(110, 190, 255),
			rgb(180, 136, 255),
		}
		k:oval(iron, 11, 9.4, 11, at(0, 5, 0), SMOOTH)
		k:cyl(light(iron, 0.16), 10, 1.6, at(0, 8.8, 0), HARD)
		k:oval(GOLD, 9, 5, 9, at(0, 9.2, 0), GOLD_HARD)
		k:coins(3.4, 9, 2, at(0, 10.4, 0))
		around(3, 3.8, 0.8, function(cf)
			k:cyl(iron, 1.7, 2.4, cf, HARD)
		end)
		k:group(at(0, 5.2, -5.4), function()
			for i = 0, 3 do
				k:oval(
					rgb(96, 206, 110),
					2.1,
					2.1,
					0.7,
					at(0, 0, 0, 0, 0, i * 90 + 45) * at(0, 1.1, 0),
					SOFT
				)
			end
			k:cyl(rgb(96, 206, 110), 0.5, 2, at(0.4, -1.8, 0, 0, 0, 14), SOFT)
		end)
		-- L'arc-en-ciel tombe dans le chaudron.
		for i, c in rainbow do
			for j = 0, 4 do
				-- L'arc part du chaudron et s'efface en montant.
				local r = 16.4 - i * 1.02
				local turn = at(-13, 9.4, 1.4, 0, 0, 9 + j * 18.5)
				k:box(
					c,
					1,
					r * 0.335,
					2.2 - i * 0.02 - (j % 2) * 0.06,
					turn * at(r, 0, 0),
					{ alpha = j * j * 0.045 + 0.02 }
				)
			end
		end
	end,
}

WORLD.neon = {
	name = "RobotNeon",
	draw = function(k: Kit)
		local shell, screen = rgb(72, 56, 130), rgb(24, 18, 52)
		local cyan, pink = rgb(70, 240, 255), rgb(255, 90, 210)
		k:box(shell, 8, 7.4, 6, at(0, 7, 0), HARD)
		k:box(cyan, 8.3, 0.5, 6.3, at(0, 4.4, 0), NEON)
		k:box(shell, 9.4, 6.6, 7, at(0, 14.4, 0), HARD)
		k:box(screen, 8, 5, 0.6, at(0, 14.4, -3.4), SOFT)
		for _, side in { -1, 1 } do
			k:box(cyan, 1.5, 2, 0.5, at(side * 1.9, 15, -3.6), NEON)
			k:cyl(shell, 2.4, 3.6, at(side * 2.1, 1.8, 0), HARD)
			k:box(light(shell, 0.2), 3.2, 1.4, 4.8, at(side * 2.1, 0.7, -0.6), HARD)
			k:oval(pink, 1.4, 3, 3, at(side * 5, 14.4, 0), NEON)
			k:cyl(light(shell, 0.2), 1.7, 5.4, at(side * 5.4, 7.6, -0.4, 0, 0, side * 20), HARD)
			k:ball(cyan, 2.4, at(side * 6.4, 4.8, -0.4), NEON)
		end
		for i = -1, 1 do
			k:box(cyan, 1, 0.6, 0.5, at(i * 1.1, 12.9 + math.abs(i) * 0.5, -3.6), NEON)
		end
		for i, y in { 5.8, 7.2, 8.6 } do
			k:box(
				if i == 2 then rgb(255, 232, 80) else pink,
				4 - i * 0.7,
				0.6,
				0.5,
				at(0, y, -3.1),
				NEON
			)
		end
		k:cyl(light(shell, 0.2), 0.6, 2.6, at(0, 19, 0), METAL)
		local bulb = k:ball(pink, 1.8, at(0, 20.8, 0), NEON)
		Build.light(bulb, pink, 24, 1.3)
	end,
}

WORLD.galaxie = {
	name = "Soucoupe",
	draw = function(k: Kit)
		local hull, glow = rgb(190, 186, 224), rgb(140, 255, 170)
		-- Petite soucoupe garée, avec un extraterrestre qui fait coucou.
		around(3, 5.4, 2.4, function(cf)
			k:cyl(rgb(120, 116, 160), 0.8, 6, cf * at(0, 0, 0, 24, 0, 0), METAL)
			k:oval(rgb(120, 116, 160), 2.4, 0.8, 2.4, cf * at(0, -2.2, -1.2), SOFT)
		end, 60)
		k:oval(hull, 17, 5, 17, at(0, 6.4, 0), SMOOTH)
		k:cyl(rgb(142, 92, 240), 17.4, 0.9, at(0, 6.4, 0), HARD)
		around(9, 7.3, 7.4, function(cf, i)
			k:ball(if i % 2 == 0 then rgb(255, 224, 100) else rgb(255, 110, 200), 1.3, cf, NEON)
		end)
		local beam = k:cyl(glow, 6, 1, at(0, 4.2, 0), NEON)
		Build.light(beam, glow, 22, 1.4)
		k:oval(rgb(120, 220, 120), 3.6, 4, 3.4, at(0, 10.4, 0), SMOOTH)
		k:oval(rgb(120, 220, 120), 1.2, 3, 1.2, at(2.4, 11, -0.4, 0, 0, -40), SOFT)
		eyes(k, 0.8, 10.9, -1.55, 1.1)
		k:smile(1, at(0, 9.7, -1.7))
		k:cyl(rgb(120, 220, 120), 0.24, 1.6, at(0, 12.8, 0), SOFT)
		k:ball(rgb(255, 224, 100), 0.8, at(0, 13.7, 0), NEON)
		k:ball(
			rgb(190, 236, 255),
			8.6,
			at(0, 9.4, 0),
			{ glass = true, alpha = 0.72, solid = false }
		)
	end,
}

WORLD.vip = {
	name = "CouronneGeante",
	draw = function(k: Kit)
		local cushion = rgb(206, 54, 96)
		k:box(rgb(255, 250, 240), 13, 2.4, 13, at(0, 1.2, 0), HARD)
		k:box(GOLD, 13.8, 0.8, 13.8, at(0, 2.6, 0), GOLD_HARD)
		k:oval(cushion, 14, 3.6, 14, at(0, 4, 0), SMOOTH)
		for _, x in { -6, 6 } do
			for _, z in { -6, 6 } do
				k:ball(GOLD, 1.3, at(x, 4, z), METAL)
			end
		end
		k:cyl(GOLD, 9.6, 3, at(0, 7, 0), GOLD_HARD)
		k:cyl(cushion, 8.6, 4, at(0, 7.4, 0), SOFT)
		for _, y in { 5.8, 8.4 } do
			k:cyl(light(GOLD, 0.3), 10, 0.6, at(0, y, 0), METAL)
		end
		around(8, 4.5, 8.4, function(cf, i)
			k:tri(GOLD, 3.2, 5, 0.9, cf * at(0, 0, 0, -8, 0, 0), GOLD_HARD)
			k:ball(
				if i % 2 == 0 then WHITE else rgb(255, 230, 150),
				1.1,
				cf * at(0, 5.3, -0.7),
				SOFT
			)
			k:gem(
				({ rgb(255, 60, 100), rgb(80, 200, 255), rgb(120, 255, 140), rgb(200, 120, 255) })[i % 4 + 1],
				1.3,
				cf * at(0, -1.4, -0.5)
			)
		end)
	end,
}

-- Construit la curiosité d'un monde. frame = au sol, l'avant (-Z) vers la route.
function Curios.world(worldId: string, frame: CFrame, parent: Instance)
	local entry = WORLD[worldId]
	if entry then
		entry.draw(Sculpt.new(Sculpt.model(entry.name, parent), frame, 1, { shine = 0.05 }))
	end
end

------------------------------------------------------------------------
-- Jouets géants autour de la ville
------------------------------------------------------------------------

local TOYS: { Draw } = {
	-- Ours en peluche assis.
	function(k: Kit)
		local fur, cream = rgb(206, 142, 88), rgb(255, 232, 196)
		k:oval(fur, 13, 14, 12, at(0, 7, 0), SMOOTH)
		k:oval(cream, 9, 10, 5, at(0, 6.6, -4.2), SOFT)
		k:ball(fur, 12, at(0, 17.6, 0), SMOOTH)
		k:oval(cream, 6, 4.6, 4, at(0, 16, -4.8), SOFT)
		k:oval(INK, 2, 1.4, 1, at(0, 17.2, -6.7), SOFT)
		eyes(k, 2.8, 18.8, -5.4, 1.4)
		k:smile(1.8, at(0, 15.6, -6.7))
		for _, side in { -1, 1 } do
			k:ball(fur, 5, at(side * 4.8, 22.6, 0), SMOOTH)
			k:oval(cream, 3, 3, 1.4, at(side * 4.8, 22.6, -2), SOFT)
			k:oval(fur, 5, 9, 5, at(side * 7, 9.4, -2, 30, 0, side * 24), SMOOTH)
			k:oval(fur, 5.4, 5.4, 9, at(side * 5, 2.8, -6, 0, side * -16, 0), SMOOTH)
			k:oval(cream, 3.8, 3.8, 1, at(side * 6.2, 3, -10.2, 0, side * -16, 0), SOFT)
			k:tri(rgb(236, 74, 98), 3, 4, 1.2, at(side * 0.3, 12, -5.4, 0, 0, side * -90), SOFT)
		end
		k:ball(rgb(255, 214, 90), 1.6, at(0, 12, -5.8), SOFT)
	end,
	-- Canard de bain.
	function(k: Kit)
		local yellow = rgb(255, 214, 64)
		k:oval(yellow, 14, 10, 18, at(0, 5, 0), SMOOTH)
		k:ball(yellow, 10, at(0, 13, -5), SMOOTH)
		k:oval(rgb(255, 146, 50), 6, 1.8, 5, at(0, 12, -10.4), SMOOTH)
		k:oval(rgb(255, 146, 50), 5, 1.4, 4, at(0, 10.8, -9.8, 12, 0, 0), SOFT)
		k:oval(yellow, 5, 4, 7, at(0, 8.4, 9, 40, 0, 0), SMOOTH)
		eyes(k, 2.4, 14.6, -9.1, 1.6)
		for _, side in { -1, 1 } do
			k:oval(dark(yellow, 0.1), 2.4, 6, 9, at(side * 6.6, 6, 1, -14, 0, side * -10), SOFT)
			k:oval(
				rgb(255, 170, 120),
				1.6,
				1,
				0.5,
				at(side * 3.8, 12.4, -8.2, 0, side * -36, 0),
				SOFT
			)
		end
		k:tri(rgb(255, 235, 130), 2, 2.6, 1, at(0, 17.6, -4.6), SOFT)
	end,
	-- Coffre à trésor géant entrouvert.
	function(k: Kit)
		local wood = rgb(176, 110, 66)
		k:box(wood, 20, 9, 13, at(0, 4.7, 0), WOOD)
		for _, x in { -9.6, 0, 9.6 } do
			k:box(GOLD, 1.8, 9.3, 13.6, at(x, 4.8, 0), METAL)
		end
		k:oval(GOLD, 17, 6, 11, at(0, 9.4, 0), GOLD_HARD)
		k:coins(6, 10, 2.6, at(0, 11, -1))
		k:group(at(0, 9.4, 6.4, 42, 0, 0), function()
			k:box(wood, 20, 3, 13, at(0, 1.6, -6.4), WOOD)
			k:box(light(wood, 0.1), 18, 2.4, 9, at(0, 4, -6.4), WOOD)
			for _, x in { -9.6, 0, 9.6 } do
				k:box(GOLD, 1.8, 3.3, 13.6, at(x, 1.7, -6.4), METAL)
			end
		end)
		k:box(GOLD, 4.4, 4.8, 1.2, at(0, 6, -6.9), GOLD_HARD)
		k:oval(INK, 1.4, 1.8, 0.6, at(0, 6.2, -7.5), SOFT)
		for i, c in { rgb(255, 70, 110), rgb(90, 210, 255), rgb(130, 255, 150) } do
			k:gem(c, 2.6, at(-9 + i * 4.6, 12.4 - (i % 2), -3.4))
		end
	end,
	-- Cubes de construction empilés.
	function(k: Kit)
		local tones =
			{ rgb(255, 104, 112), rgb(90, 176, 255), rgb(120, 214, 120), rgb(255, 206, 84) }
		for i, spot in
			{ { -5.4, 4.6, 0, 6 }, { 5, 4.6, 1, -10 }, { 0, 13.6, 0.4, 14 }, { 13.4, 3.6, -5, 30 } }
		do
			local size = if i == 4 then 7 else 9
			k:group(at(spot[1], spot[2], spot[3], 0, spot[4], 0), function()
				k:box(tones[i], size, size, size, at(0, 0, 0), HARD)
				k:box(
					light(tones[i], 0.55),
					size * 0.78,
					size * 0.78,
					size + 0.3,
					at(0, 0, 0),
					SOFT
				)
				k:box(
					light(tones[i], 0.55),
					size + 0.3,
					size * 0.78,
					size * 0.78,
					at(0, 0, 0),
					SOFT
				)
				if i == 1 then
					k:star(tones[4], size * 0.66, 0.5, at(0, -0.2, -size / 2 - 0.2), SOFT)
				elseif i == 2 then
					k:tri(
						tones[1],
						size * 0.6,
						size * 0.55,
						0.5,
						at(0, -size * 0.28, -size / 2 - 0.2),
						SOFT
					)
				elseif i == 3 then
					k:disc(tones[2], size * 0.56, 0.5, at(0, 0, -size / 2 - 0.2), SOFT)
				else
					k:box(
						tones[3],
						size * 0.44,
						size * 0.44,
						0.5,
						at(0, 0, -size / 2 - 0.2, 0, 0, 45),
						SOFT
					)
				end
			end)
		end
	end,
	-- Toupie rayée.
	function(k: Kit)
		k:group(at(0, 0, 0, 0, 0, 9), function()
			k:cone(rgb(170, 176, 200), 5, 6, at(0, 6.4, 0, 180, 0, 0), 8, HARD)
			for i, spec in { { 11, 3, 6.6 }, { 16, 3.4, 9.4 }, { 13, 3, 12.4 }, { 7, 2.6, 15 } } do
				k:cyl(
					({
						rgb(90, 176, 255),
						rgb(255, 104, 112),
						rgb(255, 206, 84),
						rgb(150, 116, 240),
					})[i],
					spec[1],
					spec[2],
					at(0, spec[3], 0),
					HARD
				)
			end
			k:cyl(WHITE, 16.4, 0.8, at(0, 9.4, 0), SOFT)
			k:cyl(rgb(170, 176, 200), 1.8, 6, at(0, 18.6, 0), METAL)
			k:ball(rgb(255, 104, 112), 4, at(0, 22, 0), SMOOTH)
		end)
	end,
	-- Grand œuf décoré, fendu, avec deux yeux qui regardent.
	function(k: Kit)
		k:oval(rgb(255, 250, 238), 15, 19, 15, at(0, 9, 0), SMOOTH)
		for i, c in { rgb(255, 150, 176), rgb(130, 200, 255) } do
			around(8, 6.4, 0.6 + i * 4.4, function(cf)
				k:oval(c, 2.6, 1.9, 1, cf, SOFT)
			end, i * 22)
		end
		-- Une frise en zigzag et un gros nœud.
		around(10, 7.3, 8.6, function(cf, i)
			k:tri(
				if i % 2 == 0 then rgb(255, 214, 100) else rgb(150, 120, 240),
				4.8,
				3,
				0.8,
				cf,
				SOFT
			)
		end)
		for _, side in { -1, 1 } do
			k:tri(
				rgb(236, 74, 98),
				4.4,
				5,
				1.6,
				at(side * 0.4, 16.2, -4.4, 24, 0, side * -90),
				SOFT
			)
		end
		k:ball(rgb(255, 120, 140), 2.4, at(0, 16.2, -4.8), SOFT)
		around(7, 7, 0.8, function(cf, i)
			k:oval(
				if i % 2 == 0 then rgb(96, 190, 80) else rgb(122, 210, 96),
				4.4,
				2.6,
				3,
				cf,
				SOFT
			)
		end)
	end,
	-- Clé dorée géante plantée dans le sol.
	function(k: Kit)
		k:oval(rgb(116, 196, 92), 13, 3, 11, at(0, 0, 0), HARD)
		k:group(at(0, 0, 0, 0, 0, -10), function()
			k:cyl(GOLD, 3.2, 16, at(0, 9, 0), GOLD_HARD)
			for _, y in { 3.4, 7.4 } do
				k:box(GOLD, 5, 2.6, 2.4, at(3, y, 0), GOLD_HARD)
			end
			k:cyl(light(GOLD, 0.3), 4.6, 1.2, at(0, 16, 0), METAL)
			k:ring(
				{ GOLD, light(GOLD, 0.12) },
				4.6,
				2.6,
				2.8,
				12,
				at(0, 22, 0, 90, 0, 0),
				GOLD_HARD
			)
			k:gem(rgb(255, 70, 120), 4.6, at(0, 22, 0))
		end)
	end,
}

-- Pose les jouets géants : places = où les mettre, ils regardent tous vers le centre.
function Curios.toys(center: Vector3, places: { Vector3 }, parent: Instance)
	for i, place in places do
		local position = center + place
		local frame = CFrame.lookAt(position, Vector3.new(center.X, position.Y, center.Z))
		local model = Sculpt.model("JouetGeant", parent)
		TOYS[(i - 1) % #TOYS + 1](Sculpt.new(model, frame, 1, { shine = 0.06 }))
	end
end

return Curios
