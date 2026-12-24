--!strict
-- Dessins des pets des mondes 15 à 20 (Star Kingdom, Wild Jungle, Coral Reef, Rainbow Land,
-- Neon City, Black Hole). Une fonction par pet : c est sa couleur.
-- Les pièces de base sont dans PetKit, les familles (chien, renard, dragon...) dans PetSpecies.

local PetKit = require(script.Parent:WaitForChild("PetKit"))
local Species = require(script.Parent:WaitForChild("PetSpecies"))

type Kit = PetKit.Kit
local at, light, dark = PetKit.at, PetKit.light, PetKit.dark
local WHITE, INK, PINK, GOLD = PetKit.WHITE, PetKit.INK, PetKit.PINK, PetKit.GOLD
local NEON, METAL = PetKit.NEON, PetKit.METAL
local rgb = Color3.fromRGB

local LEAF = rgb(95, 200, 80)
local CREAM = rgb(255, 240, 215)
local STAR = rgb(255, 235, 130)
local CYAN = rgb(60, 255, 235)
local MAGENTA = rgb(255, 60, 200)
-- Arc-en-ciel pastel.
local RAINBOW = {
	rgb(255, 120, 140),
	rgb(255, 190, 100),
	rgb(255, 240, 130),
	rgb(140, 235, 150),
	rgb(120, 205, 255),
	rgb(195, 150, 255),
}

local Pets: { [string]: (k: Kit, c: Color3) -> () } = {}

-- Un anneau de petits morceaux autour du pet (planètes, trous noirs).
local function ring(
	k: Kit,
	colors: { Color3 },
	r: number,
	w: number,
	n: number,
	tilt: CFrame,
	look: PetKit.Look?
)
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		k:oval(
			colors[i % #colors + 1],
			r * math.pi * 2 / n * 1.35,
			0.07,
			w,
			tilt * at(math.sin(a) * r, 0, math.cos(a) * r, 0, math.deg(a), 0),
			look
		)
	end
end

------------------------------------------------------------------------
-- Monde 15 : Star Kingdom
------------------------------------------------------------------------

-- Comety : une comète de glace et sa longue traînée.
function Pets.cometou(k: Kit, c: Color3)
	k.hover = 0.7
	k:head(1.24, 1.16, 1.14)
	k:spots(k.skull, dark(c, 0.16), 0.27, {
		{ 0.9, 0.5, -0.3 },
		{ -0.5, 0.9, -0.3 },
		{ -0.9, -0.3, 0 },
		{ 0.3, 0.9, 0.5 },
		{ 0.8, -0.2, 0.7 },
	})
	k:eyes({ iris = rgb(70, 130, 255), x = 0.25, size = 1.15 })
	k:mouth("open", -0.2, 1.15)
	for i, p in
		{
			{ 0, 0.1, 1.7, 0.36 },
			{ 0.3, 0.26, 1.2, 0.24 },
			{ -0.3, 0.24, 1.25, 0.24 },
			{ 0.2, -0.2, 1.1, 0.24 },
			{ -0.22, -0.18, 1, 0.22 },
		}
	do
		k:wag(at(p[1], p[2], 0.3, 78, 0, 0), 9, 3 + i * 0.3, function()
			local tint = if i == 1
				then WHITE
				elseif i % 2 == 0 then rgb(120, 200, 255)
				else rgb(185, 160, 255)
			k:tube(
				{ light(tint, 0.35), tint },
				{ p[4], p[4] * 0.8, p[4] * 0.55, p[4] * 0.28 },
				p[3],
				8,
				at(0, 0, 0)
			)
		end)
	end
	k:star(STAR, 0.4, at(0.42, 0.46, -0.3, 0, -30, -10))
	k:turning(1.5, function()
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			k:sparkle(
				STAR,
				0.24,
				at(math.sin(a) * 0.95, 0.2 + i * 0.2, math.cos(a) * 0.95, 0, math.deg(a), 0)
			)
		end
	end)
end

-- Nebula : une méduse de l'espace, des étoiles dans sa cloche.
function Pets.nebula(k: Kit, c: Color3)
	k.hover = 0.6
	k:head(1.44, 1.2, 1.36)
	k:oval(dark(c, 0.3), 1.5, 0.42, 1.42, at(0, -0.34, 0))
	k:oval(light(c, 0.4), 1.1, 0.5, 1, at(0, 0.36, 0.04))
	k:eyes({ iris = rgb(120, 60, 220), x = 0.27, y = 0, size = 1.2 })
	k:mouth("open", -0.2, 1.2)
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		k:oval(
			light(c, 0.3),
			0.42,
			0.3,
			0.3,
			at(math.sin(a) * 0.62, -0.46, math.cos(a) * 0.58, 0, math.deg(a), 0)
		)
	end
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local tint = ({ rgb(120, 200, 255), rgb(255, 150, 230), rgb(170, 130, 255) })[i % 3 + 1]
		k:swinging(
			at(math.sin(a) * 0.36, -0.46, math.cos(a) * 0.34, 0, math.deg(a), 0),
			12,
			2.4,
			i,
			function()
				k:tube(
					tint,
					{ 0.11, 0.1, 0.085, 0.07, 0.045 },
					0.95 - (i % 2) * 0.2,
					if i % 2 == 0 then 50 else -40,
					at(0, 0, 0, 180)
				)
			end
		)
	end
	for i, p in
		{
			{ 0.7, 0.7, -0.6 },
			{ -0.8, 0.5, -0.6 },
			{ 0.2, 1, -0.5 },
			{ -0.4, 0.9, 0.5 },
			{ 0.8, 0.4, 0.6 },
			{ 0, 0.4, 1 },
		}
	do
		k:sparkle(STAR, 0.24 - (i % 2) * 0.06, k:toward(k.skull, p[1], p[2], p[3]))
	end
end

-- Solaria : un soleil très cool, avec ses lunettes.
function Pets.solaria(k: Kit, c: Color3)
	local flare = rgb(255, 165, 45)
	k.hover = 0.6
	k:head(1.3, 1.3, 1.16)
	k:swinging(at(0, 0, 0.1, 0, 90, 0), 9, 1.6, 0, function()
		k:group(CFrame.Angles(0, -math.pi / 2, 0), function()
			for i = 0, 11 do
				local turn = CFrame.Angles(0, 0, math.rad(i * 30))
				if i % 2 == 0 then
					k:tri(flare, 0.36, 0.42, 0.14, turn * at(0, 0.6, 0))
				else
					k:oval(rgb(255, 205, 70), 0.2, 0.36, 0.14, turn * at(0, 0.76, 0))
				end
			end
		end)
	end)
	k:sides(function(side)
		k:group(k:front(k.skull, side * 0.25, 0.1), function()
			k:oval(INK, 0.5, 0.38, 0.12, at(0, 0, -0.02), { keep = true, shine = 0.25 })
			k:oval(
				rgb(120, 200, 255),
				0.36,
				0.1,
				0.05,
				at(0, 0.07, -0.075, 0, 0, 14),
				{ keep = true }
			)
			k:oval(
				WHITE,
				0.09,
				0.05,
				0.05,
				at(-0.09, 0.09, -0.09, 0, 0, 14),
				{ keep = true, neon = true }
			)
		end)
		k:oval(INK, 0.08, 0.09, 0.5, at(side * 0.58, 0.12, -0.26, 0, side * 8, 0), { keep = true })
		k:oval(
			rgb(255, 130, 110),
			0.2,
			0.12,
			0.05,
			k:front(k.skull, side * 0.36, -0.18),
			{ keep = true }
		)
		k:oval(c, 0.2, 0.4, 0.2, at(side * 0.68, -0.36, -0.1, 0, 0, side * 50))
	end)
	k:oval(INK, 0.2, 0.08, 0.1, at(0, 0.15, -0.58), { keep = true })
	k:mouth("open", -0.24, 1.5)
	k:feet(flare, 0.24, -0.7, 1.05)
end

-- Void Emperor : l'empereur du vide, sa cape, son sceptre et sa grande couronne.
function Pets.empereur(k: Kit, c: Color3)
	local glow, royal = rgb(200, 100, 255), rgb(95, 45, 160)
	k.hover = 0.3
	k:head(1.02, 0.98, 0.94, rgb(48, 30, 74))
	k:eyes({ kind = "glow", iris = glow, x = 0.22, y = 0.02, size = 1.2 })
	k:sides(function(side)
		k:tube(
			{ rgb(48, 30, 74), glow },
			{ 0.1, 0.08, 0.05 },
			0.46,
			-60,
			at(side * 0.44, 0.1, 0.04, 0, side * 90, 0) * CFrame.Angles(math.rad(70), 0, 0)
		)
	end)
	-- Robe en cloche, bordée d'or.
	k:body(0.84, 0.72, 0.7, at(0, -0.66, 0.06), royal)
	k:oval(dark(royal, 0.2), 1.12, 0.72, 0.98, at(0, -1.0, 0.1))
	k:cyl(GOLD, 1.1, 0.1, at(0, -1.08, 0.1), METAL)
	k:oval(dark(royal, 0.4), 1.2, 0.36, 1.08, at(0, -1.2, 0.12))
	k:oval(rgb(48, 30, 74), 0.3, 0.8, 0.12, at(0, -0.86, -0.36, 12))
	-- Cape et grand col.
	k:oval(rgb(38, 20, 62), 1.24, 1.36, 0.34, at(0, -0.76, 0.52, -10))
	k:sides(function(side)
		k:tri(royal, 0.5, 0.86, 0.1, at(side * 0.5, -0.56, 0.28, 0, side * -34, -side * 20))
		k:tri(glow, 0.3, 0.6, 0.06, at(side * 0.48, -0.5, 0.21, 0, side * -34, -side * 20), NEON)
		k:oval(GOLD, 0.4, 0.22, 0.4, at(side * 0.42, -0.46, 0.06, 0, 0, -side * 18), METAL)
		k:oval(royal, 0.24, 0.46, 0.26, at(side * 0.5, -0.72, -0.08, 20, 0, side * 24))
	end)
	k:gem(glow, 0.17, at(0, -0.48, -0.34), NEON)
	-- Couronne haute.
	k:crown(at(0, 0.36, 0), 0.74, glow)
	for i = -1, 1 do
		k:tri(
			GOLD,
			0.2,
			0.46 - math.abs(i) * 0.1,
			0.08,
			at(i * 0.2, 0.48, -0.3 + math.abs(i) * 0.05, -6, 0, -i * 10),
			METAL
		)
	end
	k:gem(glow, 0.17, at(0, 1.02, -0.36), NEON)
	-- Sceptre.
	k:oval(GOLD, 0.075, 1.3, 0.075, at(0.66, -0.74, -0.24), METAL)
	k:ball(glow, 0.32, at(0.66, 0.02, -0.24), NEON)
	k:sides(function(side)
		k:tube(
			GOLD,
			{ 0.05, 0.045, 0.03 },
			0.38,
			-100,
			at(0.66 + side * 0.08, -0.16, -0.24, 0, side * 90, 0)
				* CFrame.Angles(math.rad(50), 0, 0),
			METAL
		)
	end)
	k:turning(1.2, function()
		for i = 0, 3 do
			local a = i * math.pi / 2
			k:gem(glow, 0.13, at(math.sin(a) * 0.98, -0.1, math.cos(a) * 0.98), NEON)
		end
	end)
end

-- Cometeon : un chat astronaute en combinaison dorée, sa fusée sur le dos.
function Pets.cometeon(k: Kit, c: Color3)
	local suit = rgb(255, 252, 240)
	k.hover = 0.55
	k:head(0.92, 0.82, 0.8)
	k:eyes({ iris = rgb(255, 150, 40), x = 0.21, size = 0.95 })
	k:puffs(WHITE)
	k:pointyEars(c, PINK, 0.3, 0.32, 0.23, 0.27, 12)
	k:ball(rgb(205, 235, 255), 1.36, at(0, 0.04, 0), { alpha = 0.72, shine = 0.1 })
	k:oval(GOLD, 0.98, 0.17, 0.92, at(0, -0.48, 0.02), METAL)
	k:stand({ color = suit, paw = GOLD, w = 0.78, h = 0.7, y = -0.76 })
	k:box(rgb(80, 90, 130), 0.4, 0.26, 0.1, at(0, -0.76, -0.24, 6))
	k:ball(rgb(255, 80, 90), 0.09, at(-0.1, -0.74, -0.3), NEON)
	k:ball(rgb(90, 230, 255), 0.09, at(0.03, -0.74, -0.3), NEON)
	k:ball(rgb(120, 255, 140), 0.09, at(0.14, -0.74, -0.3), NEON)
	k:star(rgb(255, 120, 60), 0.24, at(0.36, -0.58, -0.17, 0, -40, 0))
	-- Propulseur et ses flammes.
	k:sides(function(side)
		k:oval(GOLD, 0.3, 0.66, 0.3, at(side * 0.18, -0.68, 0.46), METAL)
		k:swinging(at(side * 0.18, -0.96, 0.46), 6, 14, side, function()
			k:tube(
				{ rgb(255, 235, 130), rgb(255, 165, 60), rgb(255, 100, 60) },
				{ 0.13, 0.1, 0.05 },
				0.5,
				0,
				at(0, 0, 0, 180),
				NEON
			)
		end)
	end)
	k:oval(rgb(200, 205, 220), 0.04, 0.3, 0.04, at(0.36, 0.72, 0.1, 0, 0, -20), METAL)
	k:ball(rgb(255, 80, 90), 0.13, at(0.42, 0.88, 0.1), NEON)
end

-- Comet Fox : un renard dont la queue est une comète.
function Pets.renardcomete(k: Kit, c: Color3)
	Species.fox(k, c, WHITE, rgb(110, 130, 230), rgb(80, 110, 230))
	k:star(rgb(110, 150, 255), 0.27, k:front(k.skull, 0, 0.28) * at(0, 0, -0.02))
	k:wag(at(0, -0.4, 0.74, 56), 14, 3, function()
		k:tube(
			{ c, light(c, 0.3), rgb(190, 215, 255), rgb(130, 170, 255), rgb(110, 130, 255) },
			{ 0.13, 0.22, 0.26, 0.21, 0.11 },
			1.3,
			-50,
			at(0, 0, 0)
		)
		for i, p in
			{ { 0.24, 0.5, 0.2 }, { -0.26, 0.76, 0.0 }, { 0.2, 1.0, -0.12 }, { 0, 1.28, -0.42 } }
		do
			k:sparkle(if i % 2 == 0 then WHITE else STAR, 0.26, at(p[1], p[2], p[3], 0, 60, 0))
		end
	end)
	k:collar(rgb(110, 130, 230), STAR)
end

------------------------------------------------------------------------
-- Monde 16 : Wild Jungle
------------------------------------------------------------------------

-- Bananu : un singe avec sa banane, et la peau en chapeau.
function Pets.bananou(k: Kit, c: Color3)
	local peel = rgb(255, 225, 65)
	Species.monkey(k, c, rgb(250, 215, 170), rgb(120, 70, 30))
	for i = 0, 3 do
		k:group(at(0.02, 0.5, 0.02) * CFrame.Angles(0, i * math.pi / 2 + 0.5, 0), function()
			k:oval(peel, 0.24, 0.52, 0.09, at(0, -0.02, -0.26, 52))
		end)
	end
	k:oval(peel, 0.26, 0.32, 0.26, at(0.02, 0.58, 0.02))
	k:oval(rgb(120, 85, 40), 0.09, 0.14, 0.09, at(0.02, 0.76, 0.02))
	-- La banane dans la main.
	k:tube(
		{ peel, rgb(255, 235, 120), peel, peel, rgb(120, 85, 40) },
		{ 0.06, 0.1, 0.115, 0.1, 0.05 },
		0.66,
		80,
		at(0.5, -0.86, -0.36, -40, 0, -10)
	)
end

-- Toucana : un toucan au bec géant de toutes les couleurs.
function Pets.toucana(k: Kit, c: Color3)
	k:head(1.12, 1.34, 1.04)
	k:oval(rgb(255, 250, 235), 0.88, 0.72, 0.5, at(0, -0.08, -0.32))
	k:oval(rgb(235, 60, 60), 0.7, 0.24, 0.44, at(0, -0.4, -0.28))
	k:sides(function(side)
		k:oval(rgb(70, 190, 255), 0.42, 0.46, 0.12, k:front(k.skull, side * 0.28, 0.24))
	end)
	k:eyes({ iris = rgb(40, 130, 60), x = 0.28, y = 0.24, size = 0.95, cheeks = false })
	-- Le bec, en quatre couleurs.
	k:oval(rgb(200, 90, 30), 0.34, 0.24, 0.86, at(0, -0.05, -0.76, 4), { keep = true })
	k:tube({
		rgb(255, 210, 50),
		rgb(255, 165, 40),
		rgb(255, 110, 50),
		rgb(230, 50, 60),
		rgb(40, 30, 45),
	}, { 0.24, 0.235, 0.21, 0.17, 0.1 }, 1.06, -46, at(0, 0.06, -0.38, -84))
	k:flippers(dark(c, 0.3), 0.52, 0.06, 0.08, 0.86, 0.54, 20, rgb(70, 100, 200))
	k:feet(rgb(70, 160, 230), 0.22, -0.68, 1.05)
	k:birdTail({ c, rgb(235, 60, 60), light(c, 0.12) }, 0.72, at(0, -0.36, 0.38, 122))
	k:sides(function(side)
		k:oval(c, 0.11, 0.36, 0.09, at(side * 0.07, 0.72, 0.06, 26, 0, -side * 24))
	end)
end

local ROSETTES = {
	{ 1, 0.6, -0.2 },
	{ -1, 0.6, -0.1 },
	{ 0.7, 0.9, 0.5 },
	{ -0.6, 1, 0.4 },
	{ 1, 0.1, 0.5 },
	{ -1, 0.2, 0.7 },
	{ 0.2, 1, 0.9 },
}

-- Jagzy : un petit jaguar tacheté.
function Pets.jagzy(k: Kit, c: Color3)
	local spot = rgb(75, 45, 30)
	Species.feline(k, c, CREAM, rgb(60, 160, 70), spot)
	k:spots(k.torso, spot, 0.23, ROSETTES)
	k:spots(k.torso, dark(c, 0.12), 0.13, ROSETTES)
	k:spots(k.skull, spot, 0.15, {
		{ 0, 0.8, -0.8 },
		{ 0.35, 0.9, -0.5 },
		{ -0.35, 0.9, -0.5 },
		{ 0.6, 0.9, 0.4 },
		{ -0.6, 0.8, 0.5 },
		{ 0.1, 0.8, 0.8 },
	})
	k:whiskers(spot)
	k:leaf(LEAF, 0.2, 0.4, at(0.44, 0.44, -0.06, 0, 0, -50))
	k:flower(rgb(255, 90, 130), GOLD, 0.26, at(0.4, 0.44, -0.16, 10, -20, 0))
end

-- Jade Jaguar : une statue de jade vivante, avec son masque d'or.
function Pets.jaguarou(k: Kit, c: Color3)
	local jade: PetKit.Look = { shine = 0.18 }
	Species.feline(k, c, light(c, 0.4), rgb(255, 205, 60), GOLD)
	k:spots(k.torso, dark(c, 0.4), 0.22, ROSETTES, jade)
	-- Masque : arcades, front et joues en or.
	k:sides(function(side)
		k:oval(
			GOLD,
			0.36,
			0.12,
			0.13,
			k:front(k.skull, side * 0.23, 0.24) * at(0, 0, -0.01, 0, 0, side * 18),
			METAL
		)
		k:oval(GOLD, 0.13, 0.32, 0.1, k:front(k.skull, side * 0.42, -0.06) * at(0, 0, -0.01), METAL)
		k:cyl(GOLD, 0.29, 0.1, at(side * 0.22, -0.88, 0.05), METAL)
	end)
	k:gem(rgb(255, 70, 90), 0.17, k:front(k.skull, 0, 0.27), NEON)
	-- Coiffe de plumes.
	for i = -2, 2 do
		local tint = ({ rgb(230, 60, 70), GOLD, rgb(40, 150, 220), GOLD, rgb(230, 60, 70) })[i + 3]
		k:oval(
			tint,
			0.2,
			0.64 - math.abs(i) * 0.08,
			0.07,
			at(0, 0.24, 0.1, 8, 0, -i * 26) * at(0, 0.38, 0)
		)
	end
	k:oval(GOLD, 0.8, 0.13, 0.5, at(0, 0.38, -0.02, 6), METAL)
	k:collar(GOLD, rgb(40, 150, 220), -0.42, 0.68, 0.08)
end

-- Vine Monkey : un singe des lianes à la crête de feuilles.
function Pets.singeliane(k: Kit, c: Color3)
	local vine = rgb(45, 120, 50)
	Species.monkey(k, c, rgb(235, 250, 195), rgb(200, 120, 30))
	for i = 0, 4 do
		k:leaf(
			if i % 2 == 0 then LEAF else vine,
			0.26,
			0.5 - math.abs(i - 1) * 0.05,
			at(0, 0.36 - i * i * 0.03, -0.24 + i * 0.15, -24 + i * 30)
				* CFrame.Angles(0, math.pi / 2, 0)
		)
	end
	k:cyl(vine, 0.7, 0.07, at(0, -0.56, 0.05, 0, 0, 24))
	k:cyl(vine, 0.7, 0.07, at(0, -0.74, 0.05, 0, 0, -18))
	k:leaf(LEAF, 0.17, 0.3, at(0.26, -0.5, -0.24, 0, 0, -50))
	k:leaf(LEAF, 0.17, 0.3, at(-0.26, -0.7, -0.24, 0, 0, 50))
	k:flower(rgb(255, 130, 60), rgb(255, 230, 90), 0.32, at(-0.4, 0.38, -0.2, 0, 24, 0))
end

------------------------------------------------------------------------
-- Monde 17 : Coral Reef
------------------------------------------------------------------------

-- Bubbles : un poisson-clown qui fait des bulles.
function Pets.bulle(k: Kit, c: Color3)
	k.hover = 0.7
	k:head(1.04, 1.12, 1.5, c)
	k:rings(k.skull, INK, 0.36, { -0.18 })
	k:rings(k.skull, WHITE, 0.24, { -0.18 }, "z")
	k:rings(k.skull, INK, 0.3, { 0.56 })
	k:rings(k.skull, WHITE, 0.18, { 0.56 })
	k:eyes({ iris = rgb(60, 110, 220), x = 0.26, y = 0.1, size = 1.05 })
	k:mouth("open", -0.18, 1.2)
	k:swinging(at(0, 0, 0.66, 0, 0, 90), 20, 6, 0, function()
		k:sides(function(side)
			k:oval(c, 0.38, 0.12, 0.66, at(side * 0.2, 0, 0.24, 0, side * 36, 0))
			k:oval(INK, 0.16, 0.13, 0.28, at(side * 0.38, 0, 0.44, 0, side * 36, 0))
		end)
	end)
	k:oval(c, 0.12, 0.44, 0.72, at(0, 0.58, 0.1, -10))
	k:oval(INK, 0.13, 0.17, 0.58, at(0, 0.74, 0.14, -10))
	k:oval(c, 0.12, 0.36, 0.44, at(0, -0.6, 0.2, 14))
	k:flippers(c, 0.5, -0.08, -0.06, 0.52, 0.36, 60, INK)
	for i, p in
		{ { 0.5, 0.56, -0.5, 0.22 }, { 0.62, 0.86, -0.4, 0.15 }, { 0.46, 1.06, -0.44, 0.1 } }
	do
		k:ball(rgb(210, 245, 255), p[4], at(p[1], p[2], p[3]), { alpha = 0.35, shine = 0.2 })
	end
end

-- Octo : une pieuvre marin, son béret sur la tête.
function Pets.octo(k: Kit, c: Color3)
	k:head(1.34, 1.3, 1.22)
	k:eyes({ iris = rgb(110, 40, 160), x = 0.27, y = -0.08, size = 1.2 })
	k:mouth("open", -0.32, 1.1)
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		k:swinging(
			at(math.sin(a) * 0.36, -0.46, -math.cos(a) * 0.34, 0, -math.deg(a), 0),
			7,
			3,
			i * 1.3,
			function()
				-- Le tentacule part vers l'extérieur, descend, puis remonte en boucle.
				k:tube(
					c,
					{ 0.2, 0.18, 0.15, 0.12, 0.08 },
					0.95,
					-150,
					at(0, 0, 0, 150) * CFrame.Angles(0, math.pi, 0)
				)
			end
		)
		k:ball(light(c, 0.55), 0.13, at(math.sin(a) * 0.72, -0.72, -math.cos(a) * 0.7))
	end
	k:spots(
		k.skull,
		dark(c, 0.14),
		0.22,
		{ { 0.9, 0.4, 0.1 }, { -0.9, 0.5, 0.2 }, { 0.4, 0.5, 1 }, { -0.4, 0.2, 1 } }
	)
	-- Béret de marin.
	k:cyl(WHITE, 0.8, 0.22, at(0, 0.6, 0, 0, 0, -8))
	k:oval(WHITE, 0.98, 0.3, 0.98, at(0.02, 0.74, 0, 0, 0, -8))
	k:cyl(rgb(50, 90, 200), 0.82, 0.09, at(0, 0.56, 0, 0, 0, -8))
	k:ball(rgb(235, 60, 70), 0.19, at(0.05, 0.92, 0))
end

-- Neptuno : un requin roi des mers, avec son trident.
function Pets.neptuno(k: Kit, c: Color3)
	local belly = rgb(240, 250, 255)
	k:stand({ belly = belly, paw = dark(c, 0.15), w = 0.8, h = 0.76, l = 0.66 }, true)
	k:head(1.12, 0.98, 1.02)
	k:oval(c, 0.8, 0.44, 0.7, at(0, 0.02, -0.4, 6))
	k:oval(belly, 0.86, 0.46, 0.76, at(0, -0.24, -0.2))
	-- Grande bouche à petites dents.
	k:oval(rgb(130, 30, 50), 0.54, 0.24, 0.24, at(0, -0.24, -0.5, 10), { keep = true })
	for i = -2, 2 do
		k:tri(
			WHITE,
			0.1,
			0.11,
			0.05,
			at(i * 0.095, -0.15, -0.62 + math.abs(i) * 0.025, 0, 0, 180),
			{ keep = true }
		)
	end
	k:eyes({ iris = rgb(30, 100, 200), x = 0.33, y = 0.12 })
	k:sides(function(side)
		for i = 0, 2 do
			k:oval(
				dark(c, 0.35),
				0.04,
				0.24,
				0.05,
				at(side * 0.55, -0.1, 0.0 + i * 0.1, 0, 0, side * 10)
			)
		end
	end)
	k:tri(dark(c, 0.12), 0.5, 0.52, 0.12, at(0, -0.36, 0.34, 58) * CFrame.Angles(0, math.pi / 2, 0))
	k:flippers(dark(c, 0.1), 0.38, -0.46, 0, 0.58, 0.3, 44)
	k:tube(c, { 0.24, 0.18, 0.11 }, 0.6, -40, at(0, -0.8, 0.26, 100))
	k:fluke(dark(c, 0.1), 0.62, at(0, -0.72, 0.82, 0, 0, 0))
	k:crown(at(0, 0.42, 0.06, 4), 0.56, rgb(60, 230, 255))
	-- Trident.
	k:oval(GOLD, 0.075, 1.5, 0.075, at(0.72, -0.5, -0.22), METAL)
	k:oval(GOLD, 0.46, 0.09, 0.09, at(0.72, 0.18, -0.22), METAL)
	for i = -1, 1 do
		k:tri(
			GOLD,
			0.14,
			if i == 0 then 0.42 else 0.32,
			0.07,
			at(0.72 + i * 0.18, 0.18, -0.22),
			METAL
		)
	end
	k:ball(rgb(60, 230, 255), 0.13, at(0.72, 0.16, -0.27), NEON)
end

-- Sea Pony : un hippocampe à la crête de corail.
function Pets.hippocampo(k: Kit, c: Color3)
	local coral, belly = rgb(255, 210, 110), rgb(255, 235, 215)
	k.hover = 0.35
	k:head(0.92, 0.88, 0.86)
	k:eyes({ iris = rgb(220, 70, 130), x = 0.27, y = 0.06 })
	-- Museau en trompette.
	k:tube(light(c, 0.2), { 0.17, 0.12, 0.14 }, 0.4, 0, at(0, -0.13, -0.34, -94))
	k:oval(rgb(150, 50, 80), 0.13, 0.13, 0.05, at(0, -0.15, -0.8), { keep = true })
	for i, p in { { 0.4, -0.16, -14 }, { 0.46, 0.06, 14 }, { 0.32, 0.28, 44 }, { 0.06, 0.4, 78 } } do
		k:tri(
			coral,
			0.28,
			0.32 - (i % 2) * 0.05,
			0.08,
			at(0, p[1] - 0.06, p[2], p[3]) * CFrame.Angles(0, math.pi / 2, 0)
		)
	end
	-- Corps ventru en anneaux, puis la queue enroulée.
	k:tube({ c, dark(c, 0.1) }, { 0.26, 0.34, 0.37, 0.32, 0.24 }, 1.05, 26, at(0, -0.24, 0.12, 176))
	k:oval(belly, 0.46, 0.76, 0.34, at(0, -0.72, -0.12, -6))
	k:tube(
		{ dark(c, 0.1), c },
		{ 0.21, 0.19, 0.16, 0.14, 0.12, 0.1, 0.08 },
		1.25,
		-330,
		at(0, -1.16, 0.0, 170)
	)
	k:sides(function(side)
		k:swinging(at(side * 0.32, -0.56, 0.1, 0, side * 90, 0), 22, 12, 0, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2, 0), function()
				k:oval(coral, 0.42, 0.34, 0.07, at(side * 0.18, 0.06, 0, 0, 0, side * 24))
			end)
		end)
		k:tri(coral, 0.17, 0.32, 0.08, at(side * 0.4, 0.2, 0.04, 0, 0, -side * 50))
	end)
	k:swinging(at(0, -0.62, 0.42), 14, 9, 0, function()
		k:oval(coral, 0.08, 0.5, 0.4, at(0, 0, 0.12))
	end)
	k:star(rgb(255, 120, 90), 0.26, at(0.3, 0.34, -0.26, 0, -30, 0))
end

-- Coral Ray : une raie manta aux grandes ailes de corail.
function Pets.raiecorail(k: Kit, c: Color3)
	local belly = rgb(255, 245, 235)
	k.hover = 0.9
	k:head(1.2, 0.92, 1.16)
	k:oval(belly, 1.04, 0.6, 1, at(0, -0.2, 0))
	k:oval(c, 0.96, 0.5, 1.2, at(0, 0, 0.6))
	k:sides(function(side)
		k:swinging(at(side * 0.34, 0, 0.24, 0, side * 90, 0), 17, 3, 0, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2, 0), function()
				k:oval(c, 1.12, 0.2, 1.1, at(side * 0.4, 0.05, 0, 0, side * 16, side * 20))
				k:oval(
					dark(c, 0.14),
					0.7,
					0.13,
					0.54,
					at(side * 0.88, 0.25, 0.12, 0, side * 40, side * 32)
				)
				k:oval(belly, 0.9, 0.12, 0.84, at(side * 0.41, -0.025, 0, 0, side * 16, side * 20))
				for i, p in { { 0.36, 0.14, -0.16 }, { 0.58, 0.22, 0.1 }, { 0.26, 0.11, 0.26 } } do
					k:oval(
						rgb(255, 225, 150),
						0.2 - i * 0.02,
						0.05,
						0.2 - i * 0.02,
						at(side * p[1], p[2], p[3], 0, 0, side * 20)
					)
				end
			end)
		end)
		-- Cornes de manta.
		k:tube(
			dark(c, 0.14),
			{ 0.12, 0.11, 0.08 },
			0.36,
			40,
			at(side * 0.38, -0.04, -0.42, -90, 0, 0)
		)
	end)
	k:eyes({ iris = rgb(230, 70, 100), x = 0.28, y = 0.07 })
	k:mouth("open", -0.17, 1.2)
	k:wag(at(0, 0, 1.12, 86), 16, 3, function()
		k:tube({ c, dark(c, 0.14) }, { 0.09, 0.07, 0.06, 0.05, 0.05, 0.04 }, 1.2, -24, at(0, 0, 0))
	end)
	k:tube(rgb(255, 140, 90), { 0.06, 0.05, 0.05 }, 0.34, 0, at(0.1, 0.3, 0.2, 0, 0, -16))
	k:tube(rgb(255, 140, 90), { 0.05, 0.05, 0.05 }, 0.24, 0, at(0.12, 0.42, 0.2, 0, 0, 34))
end

------------------------------------------------------------------------
-- Monde 18 : Rainbow Land
------------------------------------------------------------------------

-- Puffle : un petit nuage sous son arc-en-ciel.
function Pets.nuagette(k: Kit, c: Color3)
	local shade = rgb(225, 238, 255)
	k:head(1.24, 1.06, 1.06)
	for i, p in
		{
			{ 0.6, -0.16, 0.06, 0.7 },
			{ -0.6, -0.16, 0.06, 0.7 },
			{ 0.34, 0.36, 0.1, 0.66 },
			{ -0.34, 0.36, 0.1, 0.7 },
			{ 0, -0.28, 0.36, 0.8 },
			{ 0.34, -0.42, -0.1, 0.52 },
			{ -0.34, -0.42, -0.1, 0.52 },
		}
	do
		k:ball(if i > 4 then shade else c, p[4], at(p[1], p[2], p[3]))
	end
	k:eyes({ iris = rgb(120, 170, 255), y = 0, lid = c })
	k:mouth("open", -0.2, 1.1)
	-- L'arc-en-ciel, d'un côté à l'autre du nuage.
	for band = 0, 2 do
		local r = 1.0 - band * 0.13
		for i = 0, 6 do
			local a = math.rad(i * 30)
			k:oval(
				RAINBOW[band * 2 + 1],
				r * 0.62,
				0.15,
				0.15,
				at(math.cos(a) * r, math.sin(a) * r - 0.06, 0.24, 0, 0, i * 30 + 90)
			)
		end
	end
	k:feet(rgb(255, 190, 215), 0.24, -0.7, 1.05)
end

-- Prismo : un caméléon arc-en-ciel à la queue en spirale.
function Pets.prismo(k: Kit, c: Color3)
	k:quad({
		belly = light(c, 0.6),
		paw = rgb(195, 150, 255),
		w = 0.66,
		h = 0.72,
		l = 1.06,
		y = -0.44,
	})
	for i = 0, 4 do
		local z = -0.5 + i * 0.27
		local r = math.sqrt(1 - z * z)
		k:oval(
			RAINBOW[i + 1],
			0.66 * r + 0.05,
			0.72 * r + 0.05,
			0.19,
			at(0, -0.44, 0.34 + z * 0.53)
		)
	end
	k:head(1.02, 0.84, 0.98)
	k:oval(light(c, 0.55), 0.8, 0.44, 0.84, at(0, -0.17, -0.1))
	-- Crête et gros yeux tournants.
	k:tri(
		rgb(255, 150, 200),
		0.62,
		0.42,
		0.13,
		at(0, 0.3, 0.18, 24) * CFrame.Angles(0, math.pi / 2, 0)
	)
	k:stalkEyes(0.42, 0.12, -0.26, 0.38, rgb(255, 120, 160), nil, RAINBOW[4])
	k:mouth("grin", -0.18, 1)
	k:oval(rgb(255, 110, 140), 0.09, 0.07, 0.44, at(0.06, -0.23, -0.6, 16), { keep = true })
	k:ball(rgb(255, 110, 140), 0.15, at(0.06, -0.16, -0.82), { keep = true })
	-- Queue en spirale arc-en-ciel.
	k:wag(at(0, -0.4, 0.84, 88), 8, 2.5, function()
		k:tube(
			RAINBOW,
			{ 0.18, 0.17, 0.16, 0.15, 0.14, 0.13, 0.12, 0.11, 0.1, 0.09 },
			2.0,
			-560,
			at(0, 0, 0)
		)
	end)
end

-- Unicorny : une licorne blanche à la crinière arc-en-ciel.
function Pets.licorna(k: Kit, c: Color3)
	Species.pony(
		k,
		light(c, 0.55),
		c,
		{ RAINBOW[1], RAINBOW[3], RAINBOW[5], RAINBOW[6], RAINBOW[4] },
		rgb(200, 90, 220)
	)
	k:unicornHorn(GOLD, rgb(255, 240, 170), 0.6)
	k:spots(k.torso, RAINBOW[6], 0.16, { { 1, 0.3, 0.5 }, { -1, 0.3, 0.5 } })
	k:sides(function(side)
		k:heart(RAINBOW[1], 0.24, k:toward(k.torso, side, 0.2, 0.7))
	end)
end

-- Prism Sheep : un mouton à la laine arc-en-ciel.
function Pets.prismouton(k: Kit, c: Color3)
	Species.sheep(k, {
		light(c, 0.3),
		RAINBOW[1]:Lerp(WHITE, 0.3),
		RAINBOW[5]:Lerp(WHITE, 0.3),
		RAINBOW[3]:Lerp(WHITE, 0.3),
		RAINBOW[4]:Lerp(WHITE, 0.3),
	}, rgb(255, 244, 236), rgb(150, 90, 230))
	k:sides(function(side)
		k:tube(
			{ rgb(195, 160, 255), rgb(235, 220, 255) },
			{ 0.11, 0.1, 0.085, 0.07, 0.05 },
			0.72,
			-300,
			at(side * 0.38, 0.22, 0.02, 0, side * 90, 0) * CFrame.Angles(math.rad(60), 0, 0)
		)
	end)
	k:sparkle(WHITE, 0.28, at(0.42, -0.14, 0.4, 0, -60, 0))
	k:sparkle(WHITE, 0.24, at(-0.44, -0.16, 0.66, 0, 60, 0))
end

-- Prism Pony : un pégase aux ailes de cristal.
function Pets.poneyprisme(k: Kit, c: Color3)
	Species.pony(
		k,
		c,
		rgb(140, 190, 255),
		{ rgb(140, 190, 255), rgb(200, 160, 255), rgb(150, 240, 230) },
		rgb(80, 130, 240)
	)
	k:sides(function(side)
		k:swinging(at(side * 0.26, -0.34, 0.3, 0, side * 90, 0), 16, 5, 0, function()
			k:group(
				CFrame.Angles(0, -side * math.pi / 2, 0) * at(0, 0, 0, 0, side * 24, 0),
				function()
					for i = 0, 2 do
						local long = ({ 0.98, 0.8, 0.56 })[i + 1]
						k:crystal(
							({ rgb(150, 220, 255), rgb(200, 170, 255), rgb(255, 175, 225) })[i + 1],
							0.2,
							long,
							at(0, 0, i * 0.03, 0, 0, -side * (38 + i * 34))
						)
					end
				end
			)
		end)
	end)
	k:gem(rgb(120, 230, 255), 0.2, k:front(k.skull, 0, 0.3), NEON)
	k:halo(rgb(190, 235, 255), 0.72, 0.3, 8)
end

------------------------------------------------------------------------
-- Monde 19 : Neon City
------------------------------------------------------------------------

-- Glitchy : un alien en pixels tout droit sorti d'une borne d'arcade.
function Pets.glitchy(k: Kit, c: Color3)
	local u = 0.2
	-- Dessin en pixels : chaque ligne est { rangée, début, fin } en cases, le milieu est 0.
	for _, row in
		{
			{ 2, -3, 3 },
			{ 1, -4, 4 },
			{ 0, -5, 5 },
			{ -1, -5, 5 },
			{ -2, -3, 3 },
		}
	do
		local w = (row[3] - row[2] + 1) * u
		k:box(
			if row[1] % 2 == 0 then c else dark(c, 0.08),
			w,
			u,
			0.62 - math.abs(row[1]) * 0.05,
			at(0, row[1] * u, 0)
		)
	end
	k:sides(function(side)
		k:box(c, u, u, 0.34, at(side * u * 2, u * 3, 0))
		k:box(c, u, u, 0.34, at(side * u * 3, u * 4, 0))
		k:box(dark(c, 0.15), u, u * 2, 0.34, at(side * u * 5, -u * 2.5, 0))
		k:leg(if side == 1 then 0 else math.pi, function()
			k:box(dark(c, 0.15), u, u, 0.4, at(side * u * 2, -u * 3, 0))
			k:box(dark(c, 0.25), u * 1.6, u, 0.5, at(side * u * 3, -u * 4, -0.04))
		end)
		-- Yeux en pixels.
		k:box(INK, u * 1.5, u * 2, 0.06, at(side * u * 1.8, u * 0.4, -0.31), { keep = true })
		k:box(
			WHITE,
			u * 0.7,
			u * 0.7,
			0.06,
			at(side * u * 1.8 + u * 0.35, u * 0.95, -0.33),
			{ keep = true, neon = true }
		)
		k:box(
			MAGENTA,
			u * 0.9,
			u * 0.45,
			0.06,
			at(side * u * 3.4, -u * 0.9, -0.31),
			{ keep = true }
		)
	end)
	k:box(INK, u * 2, u * 0.5, 0.06, at(0, -u * 1.1, -0.31), { keep = true })
	k:sides(function(side)
		k:box(INK, u * 0.5, u * 0.5, 0.06, at(side * u * 1.2, -u * 0.7, -0.31), { keep = true })
	end)
	-- Tranches décalées (le bug).
	k:box(MAGENTA, 0.7, 0.07, 0.66, at(0.36, 0.3, 0), NEON)
	k:box(CYAN, 0.6, 0.07, 0.66, at(-0.5, -0.1, 0), NEON)
	k:swinging(at(0, 0, 0), 5, 9, 0, function()
		k:box(MAGENTA, 0.14, 0.14, 0.14, at(1.2, 0.44, 0), NEON)
		k:box(CYAN, 0.14, 0.14, 0.14, at(-1.22, 0.26, 0), NEON)
		k:box(STAR, 0.1, 0.1, 0.1, at(1.06, 0.7, 0), NEON)
	end)
end

-- Bytebot : un petit robot à écran, monté sur ses chenilles.
function Pets.bytebot(k: Kit, c: Color3)
	local steel, face = rgb(70, 78, 100), CYAN
	k:box(c, 1.24, 0.94, 0.8, at(0, 0, 0), { shine = 0.15 })
	k:box(light(c, 0.3), 1.12, 0.12, 0.7, at(0, 0.5, 0))
	k:box(light(c, 0.2), 1.12, 0.12, 0.7, at(0, -0.5, 0))
	k:sides(function(side)
		k:cyl(steel, 0.52, 0.2, at(side * 0.68, 0, 0, 0, 0, 90), METAL)
		k:cyl(MAGENTA, 0.3, 0.24, at(side * 0.69, 0, 0, 0, 0, 90), NEON)
	end)
	k:box(rgb(20, 24, 40), 1, 0.68, 0.08, at(0, 0, -0.4), { keep = true })
	k:sides(function(side)
		k:box(face, 0.17, 0.27, 0.05, at(side * 0.23, 0.08, -0.44), { neon = true, keep = true })
		k:box(face, 0.09, 0.09, 0.05, at(side * 0.17, -0.12, -0.44), { neon = true, keep = true })
		k:box(
			MAGENTA,
			0.13,
			0.06,
			0.05,
			at(side * 0.39, -0.12, -0.44),
			{ neon = true, keep = true }
		)
	end)
	k:box(face, 0.27, 0.08, 0.05, at(0, -0.19, -0.44), { neon = true, keep = true })
	k:oval(steel, 0.07, 0.4, 0.07, at(0.3, 0.72, 0))
	k:ball(CYAN, 0.18, at(0.3, 0.95, 0), NEON)
	k:oval(steel, 0.32, 0.3, 0.32, at(0, -0.58, 0))
	k:box(c, 0.76, 0.46, 0.6, at(0, -0.82, 0), { shine = 0.15 })
	k:box(CYAN, 0.34, 0.09, 0.05, at(0, -0.76, -0.31), NEON)
	k:box(MAGENTA, 0.2, 0.09, 0.05, at(0.07, -0.9, -0.31), NEON)
	k:sides(function(side)
		k:swinging(at(side * 0.44, -0.72, 0), 14, 3, side, function()
			k:oval(steel, 0.15, 0.42, 0.15, at(side * 0.1, -0.14, -0.06, 20, 0, side * 22))
			k:ball(c, 0.24, at(side * 0.18, -0.36, -0.14), METAL)
		end)
		-- Chenilles.
		k:box(rgb(45, 48, 62), 0.26, 0.3, 0.7, at(side * 0.32, -1.16, 0))
		k:cyl(rgb(45, 48, 62), 0.36, 0.27, at(side * 0.32, -1.16, 0.32, 0, 0, 90))
		k:cyl(rgb(45, 48, 62), 0.36, 0.27, at(side * 0.32, -1.16, -0.32, 0, 0, 90))
		k:cyl(CYAN, 0.17, 0.29, at(side * 0.32, -1.16, -0.32, 0, 0, 90), NEON)
		k:cyl(CYAN, 0.17, 0.29, at(side * 0.32, -1.16, 0.32, 0, 0, 90), NEON)
	end)
end

-- Laserfox : un renard cyborg à la visière laser.
function Pets.laserfox(k: Kit, c: Color3)
	local armor = rgb(55, 42, 85)
	k:quad({ color = armor, belly = c, paw = c, w = 0.62, h = 0.54 })
	k:head(1.02, 0.86, 0.86, c)
	k:sides(function(side)
		k:oval(WHITE, 0.38, 0.3, 0.36, at(side * 0.25, -0.21, -0.16))
	end)
	k:snout(WHITE, 0.3, 0.23, 0.42)
	k:pointyEars(c, armor, 0.44, 0.62, 0.29, 0.26, 18)
	-- Visière.
	k:oval(armor, 1.06, 0.4, 0.6, at(0, 0.09, -0.19))
	k:oval(CYAN, 0.94, 0.24, 0.6, at(0, 0.09, -0.215), { neon = true, keep = true })
	k:oval(WHITE, 0.28, 0.055, 0.1, at(0.2, 0.15, -0.48, 0, -16, 0), { neon = true, keep = true })
	k:rings(k.torso, CYAN, 0.055, { 0, 0.4 }, "z", NEON)
	k:sides(function(side)
		k:oval(CYAN, 0.06, 0.3, 0.06, at(side * 0.33, -0.76, 0.05), NEON)
		k:oval(CYAN, 0.06, 0.3, 0.06, at(side * 0.33, -0.76, 0.62), NEON)
		k:cyl(armor, 0.24, 0.12, at(side * 0.5, 0.02, 0.02, 0, 0, 90))
	end)
	k:wag(at(0, -0.42, 0.78, 58), 14, 4, function()
		k:tube(
			{ armor, c, armor, c, CYAN },
			{ 0.12, 0.19, 0.22, 0.17, 0.09 },
			1.05,
			-50,
			at(0, 0, 0)
		)
	end)
end

-- Cyber Cat : un chat gamer, son casque et sa queue en câble.
function Pets.cyberchat(k: Kit, c: Color3)
	local hoodie = rgb(50, 45, 85)
	k:stand({ color = hoodie, paw = c, w = 0.76, h = 0.7 })
	k:head(1.08, 0.9, 0.9, light(c, 0.2))
	k:eyes({ iris = MAGENTA, x = 0.24, lid = c })
	k:puffs(WHITE)
	k:pointyEars(light(c, 0.2), MAGENTA, 0.38, 0.4, 0.28, 0.3, 14)
	-- Casque audio.
	for i = -2, 2 do
		local a = math.rad(i * 34)
		k:oval(
			hoodie,
			0.38,
			0.12,
			0.2,
			at(math.sin(a) * 0.6, math.cos(a) * 0.52, 0.02, 0, 0, -i * 34)
		)
	end
	k:sides(function(side)
		k:cyl(hoodie, 0.5, 0.2, at(side * 0.58, 0, 0.02, 0, 0, 90))
		k:cyl(MAGENTA, 0.32, 0.23, at(side * 0.59, 0, 0.02, 0, 0, 90), NEON)
	end)
	k:tube(hoodie, { 0.04, 0.04, 0.04 }, 0.44, -50, at(0.56, -0.18, -0.06, -110, 24, 0))
	-- Sweat : capuche, éclair et manettes.
	k:oval(hoodie, 0.86, 0.36, 0.62, at(0, -0.42, 0.14))
	k:box(CYAN, 0.1, 0.24, 0.05, at(0.04, -0.6, -0.26, 0, 0, -26), NEON)
	k:box(CYAN, 0.1, 0.24, 0.05, at(-0.02, -0.76, -0.25, 0, 0, -26), NEON)
	k:sides(function(side)
		k:ball(light(c, 0.2), 0.22, at(side * 0.46, -0.82, -0.08))
	end)
	k:wag(at(0, -0.88, 0.3, 92), 14, 3, function()
		local top = k:tube(
			{ hoodie, CYAN },
			{ 0.055, 0.055, 0.055, 0.055, 0.055, 0.055 },
			0.95,
			-110,
			at(0, 0, 0)
		)
		k:group(top, function()
			k:box(hoodie, 0.24, 0.2, 0.16, at(0, 0.06, 0))
			k:box(GOLD, 0.05, 0.16, 0.04, at(-0.06, 0.22, 0), METAL)
			k:box(GOLD, 0.05, 0.16, 0.04, at(0.06, 0.22, 0), METAL)
		end)
	end)
end

-- Neon Lynx : un lynx noir aux rayures de néon.
function Pets.lynxneon(k: Kit, c: Color3)
	local night = rgb(44, 40, 68)
	Species.cat(k, night, rgb(95, 90, 135), c, MAGENTA, 0.52)
	k:sides(function(side)
		k:oval(rgb(95, 90, 135), 0.32, 0.46, 0.2, at(side * 0.46, -0.22, -0.02, 0, 0, side * 24))
		k:oval(c, 0.07, 0.34, 0.07, at(side * 0.44, 0.86, 0.09, 0, 0, -side * 14), NEON)
		for i = 0, 1 do
			k:oval(
				c,
				0.24 - i * 0.05,
				0.05,
				0.05,
				k:front(k.skull, side * 0.4, -0.02 - i * 0.1)
					* at(0, 0, 0, 0, 0, side * (10 - i * 16)),
				NEON
			)
		end
		k:cyl(c, 0.26, 0.06, at(side * 0.19, -0.86, 0.04), NEON)
		k:cyl(c, 0.26, 0.06, at(side * 0.19, -0.86, 0.6), NEON)
	end)
	k:rings(k.torso, c, 0.055, { -0.05, 0.28, 0.6 }, "z", NEON)
	for i = -1, 1 do
		k:oval(
			c,
			0.055,
			0.22,
			0.05,
			k:front(k.skull, i * 0.13, 0.3) * at(0, 0, 0, 0, 0, -i * 16),
			NEON
		)
	end
	k:wag(at(0, -0.36, 0.78, 50), 16, 5, function()
		k:oval(night, 0.24, 0.4, 0.24, at(0, 0.12, 0))
		k:ball(c, 0.24, at(0, 0.32, 0), NEON)
	end)
end

------------------------------------------------------------------------
-- Monde 20 : Black Hole
------------------------------------------------------------------------

-- Orbit : une petite planète, son anneau et sa lune.
function Pets.orbit(k: Kit, c: Color3)
	k.hover = 0.75
	k:head(1.3, 1.3, 1.3)
	k:rings(k.skull, light(c, 0.25), 0.15, { 0.62, -0.5 }, "y")
	k:rings(k.skull, dark(c, 0.14), 0.13, { 0.36, -0.72 }, "y")
	k:spots(
		k.skull,
		dark(c, 0.2),
		0.27,
		{ { 0.9, 0.2, 0.6 }, { -0.7, 0.1, 0.9 }, { -0.95, 0.1, -0.2 } }
	)
	k:eyes({ iris = rgb(90, 90, 240), x = 0.26, y = 0.08, size = 1.15 })
	k:mouth("open", -0.17, 1.1)
	ring(k, { rgb(255, 205, 130), rgb(255, 170, 190) }, 1.02, 0.34, 16, at(0, -0.06, 0, -17, 0, 10))
	k:turning(1.1, function()
		k:ball(rgb(235, 235, 245), 0.34, at(1.36, 0.44, 0))
		k:ball(rgb(195, 195, 212), 0.12, at(1.44, 0.5, -0.12))
		k:sparkle(STAR, 0.24, at(-1.2, 0.6, 0.3))
	end)
	k:sides(function(side)
		k:oval(c, 0.2, 0.34, 0.2, at(side * 0.7, -0.34, -0.12, 0, 0, side * 50))
	end)
	k:feet(dark(c, 0.2), 0.24, -0.72)
end

-- Quasar : un cœur d'étoile, son disque et ses deux jets de lumière.
function Pets.quasar(k: Kit, c: Color3)
	local hot, violet = rgb(255, 240, 255), rgb(150, 90, 255)
	k.hover = 0.9
	k:head(1.14, 1.14, 1.1)
	k:oval(light(c, 0.35), 0.8, 0.76, 0.4, at(0, -0.02, -0.38))
	k:eyes({ iris = violet, y = 0.03, size = 1.1 })
	k:mouth("open", -0.17, 1.05)
	-- Jets.
	k:tube(
		{ hot, light(c, 0.3), c, violet },
		{ 0.24, 0.19, 0.13, 0.07 },
		0.95,
		0,
		at(0, 0.48, 0),
		NEON
	)
	k:tube(
		{ hot, light(c, 0.3), c, violet },
		{ 0.24, 0.19, 0.13, 0.07 },
		0.8,
		0,
		at(0, -0.48, 0, 180),
		NEON
	)
	-- Disque qui tourne.
	ring(
		k,
		{ rgb(255, 170, 230), rgb(255, 215, 150) },
		0.84,
		0.26,
		14,
		at(0, -0.06, 0.02, -20, 0, -9),
		NEON
	)
	k:turning(2.2, function()
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			k:oval(
				if i % 2 == 0 then violet else rgb(255, 215, 150),
				0.42,
				0.07,
				0.17,
				at(math.sin(a) * 1.16, -0.02, math.cos(a) * 1.16, 0, math.deg(a), 0),
				NEON
			)
		end
	end)
	k:sparkle(WHITE, 0.44, k:front(k.skull, 0.28, 0.34) * at(0, 0, -0.05))
end

-- Singularis : un trou noir vivant, cerclé de lumière.
function Pets.singularis(k: Kit, c: Color3)
	local fire, gold = rgb(255, 150, 60), rgb(255, 225, 150)
	k.hover = 0.85
	k:head(1.24, 1.24, 1.24, c)
	-- La lumière courbée derrière lui, puis le disque.
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		k:oval(
			if i % 2 == 0 then gold else fire,
			0.34,
			0.12,
			0.12,
			at(math.sin(a) * 0.71, math.cos(a) * 0.71, 0.12, 0, 0, -math.deg(a)),
			NEON
		)
	end
	ring(k, { gold, fire, rgb(255, 100, 90) }, 1.0, 0.3, 18, at(0, -0.06, 0, -17, 0, 8), NEON)
	k:eyes({
		kind = "big",
		iris = rgb(150, 90, 255),
		x = 0.25,
		y = 0.14,
		size = 1.05,
		cheeks = false,
	})
	k:mouth("open", -0.12, 1.1)
	k:turning(1.6, function()
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			k:gem(
				if i % 2 == 0 then rgb(170, 120, 255) else rgb(110, 90, 170),
				0.15,
				at(math.sin(a) * 1.42, 0.2 - i * 0.1, math.cos(a) * 1.42),
				if i % 2 == 0 then NEON else nil
			)
		end
	end)
end

-- Galaxy Titan : un géant fait de ciel étoilé, des planètes sur les épaules.
function Pets.titan(k: Kit, c: Color3)
	local night, glow = light(c, 0.08), rgb(110, 225, 255)
	local violet = rgb(130, 70, 220)
	k:head(0.96, 0.88, 0.86, night)
	k:eyes({ kind = "glow", iris = glow, x = 0.2, y = 0.02, size = 1.15 })
	k:body(1.4, 0.94, 0.9, at(0, -0.76, 0.06), night)
	k:oval(dark(violet, 0.2), 0.9, 0.6, 0.76, at(0, -1.18, 0.06))
	-- Cœur galactique : une spirale.
	k:oval(violet, 0.62, 0.6, 0.2, at(0, -0.72, -0.34))
	k:ball(WHITE, 0.2, at(0, -0.72, -0.44), NEON)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		k:oval(
			if i % 2 == 0 then glow else rgb(255, 130, 230),
			0.21,
			0.08,
			0.05,
			at(math.sin(a) * 0.19, -0.72 + math.cos(a) * 0.19, -0.45, 0, 0, -math.deg(a) + 28),
			NEON
		)
	end
	k:sides(function(side)
		-- Épaules-planètes et leurs anneaux.
		k:ball(
			if side == 1 then rgb(255, 160, 90) else rgb(120, 200, 255),
			0.6,
			at(side * 0.78, -0.42, 0.04)
		)
		k:cyl(
			if side == 1 then rgb(255, 225, 160) else rgb(225, 170, 255),
			0.92,
			0.05,
			at(side * 0.78, -0.42, 0.04, 14, 0, -side * 24),
			NEON
		)
		k:swinging(at(side * 0.84, -0.6, 0.02), 9, 2.5, side, function()
			k:oval(night, 0.36, 0.6, 0.38, at(side * 0.04, -0.24, -0.04, 8, 0, side * 8))
			k:oval(light(night, 0.12), 0.48, 0.46, 0.5, at(side * 0.08, -0.62, -0.1))
			k:oval(glow, 0.5, 0.08, 0.52, at(side * 0.07, -0.44, -0.08), NEON)
		end)
		k:leg(if side == 1 then 0 else math.pi, function()
			k:oval(night, 0.42, 0.52, 0.46, at(side * 0.28, -1.46, 0.04))
			k:oval(light(night, 0.12), 0.46, 0.22, 0.58, at(side * 0.28, -1.66, -0.04))
		end)
	end)
	for i, p in
		{
			{ 0.7, 0.4, -0.6 },
			{ -0.7, 0.5, -0.6 },
			{ 0.8, -0.3, -0.5 },
			{ -0.5, 0.8, 0.6 },
			{ 0.5, 0.5, 0.9 },
			{ -0.3, -0.1, 1 },
			{ 0.2, 0.9, 0.7 },
		}
	do
		k:sparkle(
			if i % 2 == 0 then STAR else WHITE,
			0.2 + (i % 3) * 0.04,
			k:toward(k.torso, p[1], p[2], p[3])
		)
	end
	k:crown(at(0, 0.34, 0), 0.66, glow)
	for i = -2, 2 do
		k:crystal(
			if i % 2 == 0 then violet else glow,
			0.15,
			0.44 - math.abs(i) * 0.07,
			at(i * 0.15, 0.42, 0.16, 12, 0, -i * 13),
			NEON
		)
	end
end

-- Nebula Lion : un lion à la crinière de nébuleuse.
function Pets.nebulion(k: Kit, c: Color3)
	Species.feline(k, c, light(c, 0.55), rgb(255, 170, 240), rgb(255, 130, 220))
	Species.mane(
		k,
		{ rgb(255, 130, 220), rgb(110, 90, 240), rgb(100, 190, 255), rgb(180, 110, 255) },
		0.52,
		0.42,
		12
	)
	Species.mane(k, { rgb(80, 60, 190), rgb(140, 80, 230) }, 0.36, 0.52, 8)
	for i, p in
		{
			{ -0.5, 0.42, -0.14 },
			{ 0.56, 0.24, -0.12 },
			{ 0.1, 0.66, -0.1 },
			{ -0.62, -0.16, -0.1 },
			{ 0.48, -0.36, -0.12 },
		}
	do
		k:sparkle(if i % 2 == 0 then STAR else WHITE, 0.22, at(p[1], p[2], p[3]))
	end
	k:spots(k.torso, STAR, 0.09, {
		{ 1, 0.5, 0.2 },
		{ -1, 0.4, 0.3 },
		{ 0.7, 0.9, 0.6 },
		{ -0.6, 1, 0.5 },
		{ 1, 0, 0.7 },
		{ -1, 0, 0.8 },
	}, NEON)
end

-- Nebula Whale : une baleine qui souffle des étoiles.
function Pets.baleinebuleuse(k: Kit, c: Color3)
	local belly = rgb(215, 195, 255)
	k.hover = 0.75
	k:head(1.44, 1.16, 1.36)
	k:body(1.24, 0.98, 1.5, at(0, 0.04, 0.6, 6))
	k:oval(belly, 1.28, 0.8, 1.7, at(0, -0.24, 0.2, 4))
	for i = -2, 2 do
		k:oval(dark(belly, 0.16), 0.05, 0.3, 1.1, at(i * 0.2, -0.5 + math.abs(i) * 0.05, 0.06, 6))
	end
	k:eyes({ iris = rgb(150, 100, 255), x = 0.42, y = 0.08, size = 1.05 })
	k:mouth("grin", -0.08, 1.35)
	k:flippers(dark(c, 0.12), 0.56, -0.2, 0.24, 0.64, 0.34, 58)
	k:tube(c, { 0.36, 0.26, 0.16 }, 0.76, 36, at(0, 0.08, 1.14, 70))
	k:fluke(dark(c, 0.1), 0.9, at(0, 0.36, 1.78, -30), true)
	for i, p in
		{
			{ 0.8, 0.7, -0.2 },
			{ -0.8, 0.8, 0 },
			{ 0.5, 1, 0.3 },
			{ -0.4, 0.9, -0.5 },
			{ 0.9, 0.3, 0.5 },
			{ -1, 0.3, 0.5 },
		}
	do
		k:sparkle(
			if i % 2 == 0 then rgb(255, 160, 240) else STAR,
			0.24,
			k:toward(k.skull, p[1], p[2], p[3])
		)
	end
	-- Le jet d'étoiles.
	k:tube({ rgb(190, 170, 255), WHITE }, { 0.07, 0.08, 0.1 }, 0.42, 0, at(0, 0.54, 0.14), NEON)
	for i = -1, 1 do
		k:star(
			if i == 0 then STAR else rgb(255, 160, 240),
			0.3,
			at(i * 0.32, 1.12 - math.abs(i) * 0.14, 0.14),
			NEON
		)
	end
	k:turning(0.9, function()
		k:ball(rgb(120, 200, 255), 0.22, at(1.2, 0.3, 0.5))
		k:ball(rgb(255, 170, 110), 0.16, at(-1.1, 0.5, -0.6))
	end)
end

return Pets
