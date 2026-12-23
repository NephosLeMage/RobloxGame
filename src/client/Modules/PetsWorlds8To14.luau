--!strict
-- Dessins des pets des mondes 8 à 14 (Swamp, Mushroom Valley, Amethyst Cave, Sugar Fields,
-- Lost Ruins, Ash Plains, Volcano Core). Une fonction par pet : c est sa couleur.
-- Les pièces de base sont dans PetKit, les familles (chien, renard, dragon...) dans PetSpecies.

local PetKit = require(script.Parent:WaitForChild("PetKit"))
local Species = require(script.Parent:WaitForChild("PetSpecies"))

type Kit = PetKit.Kit
local at, light, dark = PetKit.at, PetKit.light, PetKit.dark
local WHITE, INK, PINK, GOLD, LAVA = PetKit.WHITE, PetKit.INK, PetKit.PINK, PetKit.GOLD, PetKit.LAVA
local NEON, METAL, ROCK = PetKit.NEON, PetKit.METAL, PetKit.ROCK
local rgb = Color3.fromRGB

local LEAF = rgb(95, 200, 80)
local CREAM = rgb(255, 240, 215)
local AMETHYST = rgb(190, 110, 255)

local Pets: { [string]: (k: Kit, c: Color3) -> () } = {}

------------------------------------------------------------------------
-- Monde 8 : Swamp
------------------------------------------------------------------------

-- Froggo : une grenouille au grand sourire, avec une fleur de nénuphar.
function Pets.grenouz(k: Kit, c: Color3)
	local belly = rgb(235, 250, 190)
	k:body(1, 0.76, 0.86, at(0, -0.56, 0.12))
	k:oval(belly, 0.78, 0.62, 0.5, at(0, -0.58, -0.14))
	k:head(1.34, 0.86, 1.02)
	k:oval(belly, 1.14, 0.44, 0.76, at(0, -0.2, -0.16))
	k:stalkEyes(0.38, 0.42, -0.18, 0.4, rgb(255, 190, 50), nil, c)
	k:mouth("grin", -0.1, 1.5)
	k:sides(function(side)
		k:oval(
			rgb(255, 140, 150),
			0.18,
			0.11,
			0.05,
			k:front(k.skull, side * 0.42, -0.02),
			{ keep = true }
		)
		k:oval(dark(c, 0.5), 0.04, 0.05, 0.04, at(side * 0.07, 0.05, -0.51), { keep = true })
		-- Cuisses pliées et pieds palmés.
		k:oval(dark(c, 0.1), 0.42, 0.52, 0.68, at(side * 0.52, -0.66, 0.26, 24, side * 12, 0))
		k:leg(if side == 1 then 0 else math.pi, function()
			for i = -1, 1 do
				k:oval(
					dark(c, 0.1),
					0.14,
					0.11,
					0.4,
					at(side * 0.54 + i * 0.12, -0.93, -0.16, 0, -i * 24, 0)
				)
			end
		end)
		k:oval(c, 0.2, 0.5, 0.2, at(side * 0.36, -0.68, -0.28, -8, 0, side * 14))
		k:oval(c, 0.28, 0.12, 0.28, at(side * 0.42, -0.92, -0.34))
	end)
	k:spots(
		k.skull,
		dark(c, 0.2),
		0.22,
		{ { 0.1, 0.9, 0.5 }, { 0.6, 0.6, 0.6 }, { -0.5, 0.7, 0.7 } }
	)
	k:flower(rgb(255, 170, 215), GOLD, 0.34, at(0, 0.46, -0.1, 50))
end

-- Flitter : une libellule aux quatre ailes transparentes.
function Pets.libellou(k: Kit, c: Color3)
	k.hover = 0.7
	k:head(0.96, 0.86, 0.84)
	k:sides(function(side)
		k:oval(
			rgb(40, 90, 150),
			0.42,
			0.52,
			0.5,
			at(side * 0.34, 0.12, -0.12, 0, 0, -side * 14),
			{ shine = 0.2, keep = true }
		)
	end)
	k:eyes({ iris = rgb(120, 255, 240), x = 0.24, y = 0.05 })
	k:mouth("open", -0.2, 0.9)
	k:body(0.66, 0.62, 0.72, at(0, -0.14, 0.52), dark(c, 0.12))
	k:wag(at(0, -0.12, 0.8, 84), 8, 3, function()
		k:tube(
			{ c, dark(c, 0.35) },
			{ 0.2, 0.18, 0.16, 0.15, 0.14, 0.13, 0.14 },
			1.55,
			-26,
			at(0, 0, 0)
		)
	end)
	k:bugWings(rgb(195, 245, 255), 1.5, at(0.12, 0.08, 0.4))
	k:bugWings(rgb(170, 225, 255), 1.15, at(0.12, 0.06, 0.74))
	k:sides(function(side)
		k:oval(INK, 0.05, 0.3, 0.05, at(side * 0.14, 0.5, -0.1, -10, 0, -side * 20))
		k:ball(rgb(255, 225, 90), 0.1, at(side * 0.2, 0.65, -0.13), NEON)
		k:oval(INK, 0.09, 0.24, 0.09, at(side * 0.16, -0.48, 0.4))
	end)
end

-- Crocco : un crocodile tout en dents.
function Pets.crocodou(k: Kit, c: Color3)
	local belly = rgb(225, 230, 160)
	k:quad({ belly = belly, paw = dark(c, 0.2), w = 0.8, h = 0.6, l = 1.2, y = -0.46 })
	k:head(1.02, 0.76, 0.9)
	-- Longue gueule : mâchoire du haut, du bas, et dents.
	k:oval(belly, 0.68, 0.24, 1.04, at(0, -0.3, -0.5, -5))
	k:oval(rgb(150, 40, 60), 0.56, 0.16, 0.92, at(0, -0.2, -0.5, -2), { keep = true })
	k:oval(c, 0.76, 0.34, 1.1, at(0, -0.05, -0.52, 4))
	k:sides(function(side)
		for i = 0, 3 do
			k:tri(
				WHITE,
				0.12,
				0.13,
				0.06,
				at(side * (0.31 - i * 0.035), -0.14, -0.4 - i * 0.18, 0, side * 74, 180),
				{ keep = true }
			)
		end
		k:oval(dark(c, 0.12), 0.16, 0.12, 0.18, at(side * 0.13, 0.08, -0.94))
		k:ball(INK, 0.055, at(side * 0.13, 0.12, -1.02), { keep = true })
	end)
	k:stalkEyes(0.28, 0.34, -0.2, 0.34, rgb(255, 210, 50), nil, c)
	k:wag(at(0, -0.44, 0.9, 94), 14, 3, function()
		k:tube(c, { 0.24, 0.2, 0.15, 0.1, 0.06 }, 1.15, -40, at(0, 0, 0))
	end)
	for i = 0, 4 do
		k:tri(
			dark(c, 0.3),
			0.26,
			0.24 - i * 0.015,
			0.09,
			at(0, if i == 0 then 0.24 else -0.2 - i * 0.035, 0.16 + i * 0.25)
				* CFrame.Angles(0, math.pi / 2, 0)
		)
	end
end

-- Moss Newt : un axolotl couvert de mousse, avec ses branchies en fougère.
function Pets.salamousse(k: Kit, c: Color3)
	local belly, frond = rgb(230, 245, 185), rgb(255, 130, 150)
	k:quad({ belly = belly, paw = belly, w = 0.7, h = 0.52, l = 1.14, y = -0.44 })
	k:head(1.36, 0.86, 0.96)
	k:oval(belly, 1.08, 0.42, 0.72, at(0, -0.21, -0.14))
	k:eyes({ iris = rgb(60, 110, 40), x = 0.4, y = 0.05, size = 0.95, cheeks = false })
	k:mouth("open", -0.12, 1.2)
	k:sides(function(side)
		k:oval(
			rgb(255, 150, 150),
			0.17,
			0.1,
			0.05,
			k:front(k.skull, side * 0.36, -0.14),
			{ keep = true }
		)
		for i = -1, 1 do
			k:group(
				at(side * 0.58, 0.14 + i * 0.12, 0.16, 0, side * -20, -side * (62 - i * 30)),
				function()
					k:oval(frond, 0.1, 0.56, 0.1, at(0, 0.24, 0))
					k:oval(light(frond, 0.3), 0.24, 0.36, 0.05, at(0, 0.32, 0.03))
				end
			)
		end
	end)
	k:wag(at(0, -0.4, 0.86, 86), 16, 3, function()
		k:tube(c, { 0.2, 0.16, 0.11, 0.06 }, 0.95, -20, at(0, 0, 0))
		k:oval(light(c, 0.35), 0.06, 0.95, 0.42, at(0, 0.52, -0.06))
	end)
	for i, p in
		{
			{ 0.1, 0.4, 0, 0.44 },
			{ -0.24, 0.35, 0.14, 0.32 },
			{ 0, -0.18, 0.5, 0.42 },
			{ 0.16, -0.2, 0.78, 0.32 },
		}
	do
		k:oval(
			if i % 2 == 0 then rgb(130, 200, 80) else rgb(95, 170, 70),
			p[4],
			0.2,
			p[4],
			at(p[1], p[2], p[3])
		)
	end
	k:leaf(LEAF, 0.18, 0.34, at(0.06, 0.46, 0, 0, 0, 24))
	k:leaf(LEAF, 0.18, 0.34, at(0.1, 0.46, 0, 0, 0, -30))
end

-- Basket Bun : un lapin blanc caché dans son panier d'œufs peints.
function Pets.panierlapin(k: Kit, c: Color3)
	local weave = dark(c, 0.3)
	k:head(1, 0.9, 0.88, WHITE)
	k:eyes({ iris = rgb(230, 90, 140), lid = WHITE })
	k:puffs(rgb(255, 235, 240), nil, -0.14)
	k:longEars(WHITE, PINK, 0.8, true)
	-- Panier tressé.
	k:cyl(dark(c, 0.15), 1.14, 0.62, at(0, -0.76, 0.08))
	for i = 0, 2 do
		k:cyl(if i % 2 == 0 then c else weave, 1.22 + i * 0.05, 0.17, at(0, -1 + i * 0.19, 0.08))
	end
	k:cyl(light(c, 0.15), 1.42, 0.13, at(0, -0.43, 0.08))
	-- L'anse, derrière la tête.
	for i = 0, 8 do
		local a = math.rad(i * 22.5)
		k:oval(
			if i % 2 == 0 then c else weave,
			0.13,
			0.36,
			0.13,
			at(math.cos(a) * 0.68, -0.42 + math.sin(a) * 0.98, 0.3, 0, 0, i * 22.5)
		)
	end
	k:sides(function(side)
		k:oval(WHITE, 0.24, 0.2, 0.26, at(side * 0.33, -0.39, -0.54))
	end)
	for i, p in
		{
			{ -0.5, -0.32, -0.2, 20 },
			{ 0.52, -0.32, -0.16, -20 },
			{ -0.42, -0.3, 0.5, 10 },
			{ 0.4, -0.3, 0.52, -14 },
			{ 0, -0.28, 0.6, 0 },
		}
	do
		local paint = ({
			rgb(255, 120, 180),
			rgb(110, 205, 255),
			rgb(255, 225, 90),
			rgb(150, 230, 120),
			rgb(190, 140, 255),
		})[i]
		k:oval(paint, 0.32, 0.42, 0.32, at(p[1], p[2], p[3], 0, 0, p[4]))
		k:oval(WHITE, 0.33, 0.08, 0.33, at(p[1], p[2], p[3], 0, 0, p[4]))
	end
	k:sides(function(side)
		k:oval(rgb(255, 110, 160), 0.36, 0.24, 0.12, at(side * 0.17, -0.74, -0.56, 0, 0, side * 16))
	end)
	k:ball(rgb(225, 70, 125), 0.16, at(0, -0.74, -0.6))
end

-- Bog Newt : un triton à pois orange, coiffé d'un nénuphar.
function Pets.tritonmarais(k: Kit, c: Color3)
	local belly = rgb(255, 170, 70)
	k:quad({ belly = belly, paw = dark(c, 0.2), w = 0.72, h = 0.54, l = 1.16, y = -0.44 })
	k:head(1.14, 0.8, 0.98)
	k:oval(belly, 0.94, 0.42, 0.76, at(0, -0.18, -0.13))
	k:eyes({ kind = "big", iris = rgb(255, 150, 40), x = 0.31, y = 0.1, cheeks = false })
	k:mouth("grin", -0.12, 1.15)
	-- Le nénuphar et sa fleur.
	k:oval(rgb(70, 165, 80), 1.12, 0.12, 1.04, at(0, 0.42, 0.04, -5, 0, 5))
	k:oval(rgb(100, 195, 100), 0.92, 0.12, 0.84, at(0, 0.45, 0.04, -5, 0, 5))
	for i = 0, 5 do
		k:oval(
			rgb(255, 190, 225),
			0.17,
			0.36,
			0.09,
			at(-0.14, 0.5, 0.04) * CFrame.Angles(0, i * math.pi / 3, 0) * at(0, 0.09, -0.12, -40)
		)
	end
	k:ball(GOLD, 0.17, at(-0.14, 0.58, 0.04))
	k:spots(k.torso, belly, 0.17, {
		{ 1, 0.5, 0 },
		{ -1, 0.5, 0.1 },
		{ 0.6, 1, 0.4 },
		{ -0.5, 1, 0.6 },
		{ 1, 0.4, 0.8 },
		{ -1, 0.3, 0.8 },
	})
	k:wag(at(0, -0.42, 0.88, 88), 18, 3, function()
		k:tube(c, { 0.2, 0.16, 0.12, 0.07 }, 1, -30, at(0, 0, 0))
		k:oval(belly, 0.07, 0.86, 0.4, at(0, 0.6, -0.12, -14))
	end)
	k:sides(function(side)
		k:oval(rgb(130, 215, 235), 0.1, 0.22, 0.07, at(side * 0.4, 0.3, -0.34), { alpha = 0.2 })
	end)
end

------------------------------------------------------------------------
-- Monde 9 : Mushroom Valley
------------------------------------------------------------------------

-- Spora : un petit champignon à pois.
function Pets.spora(k: Kit, c: Color3)
	k:stand({ color = CREAM, paw = dark(c, 0.1), w = 0.66, h = 0.56 })
	k:head(1.04, 0.98, 0.94, CREAM)
	k:eyes({ iris = c, y = -0.06, lid = CREAM })
	k:mouth("open", -0.27)
	k:oval(light(c, 0.55), 1.5, 0.3, 1.42, at(0, 0.26, 0.02))
	local cap = k:body(1.72, 0.98, 1.62, at(0, 0.44, 0.02), c)
	k:spots(cap, WHITE, 0.4, {
		{ 0.08, 0.34, -1 },
		{ 0.85, 0.3, -0.55 },
		{ -0.8, 0.36, -0.6 },
		{ 0.35, 0.9, -0.3 },
		{ -0.5, 0.9, 0.1 },
		{ 0.6, 0.45, 0.8 },
		{ -0.4, 0.4, 1 },
		{ -1, 0.3, 0.3 },
	})
end

-- Morel : une morille au grand chapeau alvéolé.
function Pets.morille(k: Kit, c: Color3)
	k:stand({ color = CREAM, paw = dark(c, 0.3), w = 0.62, h = 0.54 })
	k:head(1, 0.92, 0.92, CREAM)
	k:eyes({ iris = rgb(150, 95, 45), y = -0.08, lid = CREAM })
	k:mouth("open", -0.28, 0.9)
	local cap = k:body(1.2, 1.44, 1.14, at(0, 0.66, 0.04), c)
	for row, y in { -0.55, 0.05, 0.62 } do
		local n = ({ 8, 7, 5 })[row]
		for i = 0, n - 1 do
			local a = (i + row * 0.5) / n * math.pi * 2
			k:oval(
				dark(c, 0.48),
				0.24,
				0.32,
				0.07,
				k:toward(cap, math.sin(a), y * 1.1, -math.cos(a))
			)
		end
	end
	k:leaf(LEAF, 0.2, 0.36, at(0.5, 0.18, -0.3, 0, 0, -50))
end

-- Glowcap : un champignon-méduse qui éclaire la vallée.
function Pets.lumicelle(k: Kit, c: Color3)
	k.hover = 0.45
	local deep = rgb(40, 120, 140)
	k:head(1, 0.94, 0.92, light(deep, 0.25))
	k:eyes({ iris = c, y = -0.08 })
	k:mouth("open", -0.28)
	k:oval(c, 1.56, 0.26, 1.48, at(0, 0.42, 0.08, 6), NEON)
	local cap = k:body(1.48, 0.98, 1.4, at(0, 0.54, 0.08, 6), deep)
	k:spots(cap, c, 0.26, {
		{ 0.1, 0.3, -1 },
		{ 0.8, 0.8, -0.4 },
		{ -0.8, 0.8, -0.3 },
		{ 0.2, 1, 0.2 },
		{ -0.4, 0.7, 0.9 },
		{ 0.6, 0.6, 0.8 },
	}, NEON)
	for i = 0, 7 do
		-- Rien devant le visage : les fils sont serrés vers les côtés.
		local a = math.rad(42 + i * 39.4) + math.pi
		local long = if i % 2 == 0 then 0.56 else 0.36
		k:swinging(at(math.sin(a) * 0.66, 0.36, math.cos(a) * 0.6 + 0.08), 10, 2.5, i, function()
			k:oval(light(deep, 0.35), 0.06, long, 0.06, at(0, -long / 2, 0))
			k:ball(c, 0.14, at(0, -long, 0), NEON)
		end)
	end
	k:tube(light(deep, 0.25), { 0.28, 0.22, 0.15, 0.08 }, 0.8, 40, at(0, -0.34, 0.04, 180))
end

-- Funghost : un fantôme coiffé d'un champignon.
function Pets.fongelin(k: Kit, c: Color3)
	local sheet = rgb(255, 238, 250)
	Species.ghost(k, sheet)
	k:eyes({ iris = c, y = -0.08, size = 1.15, lid = sheet })
	k:mouth("open", -0.32, 1.1)
	k:oval(light(c, 0.6), 1.5, 0.26, 1.42, at(0, 0.3, 0))
	local cap = k:body(1.72, 0.94, 1.62, at(0, 0.46, 0), c)
	k:spots(cap, rgb(255, 245, 170), 0.34, {
		{ 0.08, 0.36, -1 },
		{ 0.85, 0.36, -0.5 },
		{ -0.8, 0.4, -0.6 },
		{ 0.3, 1, 0.1 },
		{ -0.4, 0.5, 0.9 },
		{ 0.7, 0.45, 0.7 },
	})
	k:oval(rgb(130, 220, 110), 0.3, 0.16, 0.3, at(0.5, 0.78, -0.12))
	k:oval(CREAM, 0.1, 0.24, 0.1, at(-0.34, 0.92, 0.1))
	k:oval(light(c, 0.3), 0.32, 0.18, 0.32, at(-0.34, 1.04, 0.1))
end

-- Sporecap : un vieux champignon magicien, avec sa barbe et son bâton.
function Pets.sporechap(k: Kit, c: Color3)
	local beard = rgb(240, 230, 255)
	k:stand({ color = dark(c, 0.25), paw = dark(c, 0.45), w = 0.8, h = 0.7 })
	k:head(1, 0.94, 0.92, CREAM)
	k:eyes({ iris = rgb(150, 80, 220), y = 0, lid = CREAM })
	-- Barbe et moustache.
	k:oval(beard, 0.8, 0.52, 0.36, at(0, -0.42, -0.3))
	k:oval(beard, 0.5, 0.56, 0.3, at(0, -0.68, -0.32))
	k:sides(function(side)
		k:oval(beard, 0.34, 0.15, 0.16, at(side * 0.14, -0.2, -0.46, 0, 0, side * -16))
	end)
	k:ball(rgb(255, 170, 150), 0.16, at(0, -0.1, -0.48), { keep = true })
	-- Chapeau de magicien, bout plié.
	k:oval(light(c, 0.5), 1.5, 0.2, 1.4, at(0, 0.27, 0))
	k:oval(c, 1.64, 0.42, 1.54, at(0, 0.36, 0))
	local tip = k:tube(c, { 0.52, 0.42, 0.31, 0.2, 0.12 }, 1.05, 62, at(0, 0.36, 0, -8))
	k:ball(rgb(150, 255, 220), 0.2, tip, NEON)
	k:oval(GOLD, 1.02, 0.17, 0.98, at(0, 0.55, -0.02), METAL)
	k:sparkle(rgb(255, 240, 140), 0.34, at(-0.2, 0.84, -0.42, 24))
	k:sparkle(rgb(255, 240, 140), 0.26, at(0.26, 0.66, -0.5, 20))
	-- Bâton.
	k:oval(rgb(130, 90, 60), 0.09, 1.4, 0.09, at(0.62, -0.5, -0.16, 0, 0, -4))
	k:ball(rgb(150, 255, 220), 0.27, at(0.66, 0.24, -0.16), NEON)
end

------------------------------------------------------------------------
-- Monde 10 : Amethyst Cave
------------------------------------------------------------------------

-- Gemmy : une vraie gemme taillée qui marche.
function Pets.gemmy(k: Kit, c: Color3)
	local cut: PetKit.Look = { shine = 0.22 }
	k:box(c, 0.8, 0.5, 0.8, at(0, 0.02, 0), cut)
	k:octa(c, 1.36, 0.8, 0.92, at(0, 0, 0), cut)
	k:sides(function(side)
		k:gem(light(c, 0.3), 0.27, at(side * 0.88, -0.14, -0.12), cut)
	end)
	-- Le visage est sur la facette avant du bas, le reflet en haut.
	k.skull = { cf = at(0, 0.12, -0.6, 40), size = Vector3.new(1, 1, 0.08), box = true }
	k:eyes({ iris = light(c, 0.3), x = 0.24, y = 0.02, size = 1.1 })
	k.skull = { cf = at(0, -0.16, -0.62, -36), size = Vector3.new(1, 1, 0.08), box = true }
	k:mouth("open", 0, 1.1)
	k:sparkle(WHITE, 0.36, at(-0.34, 0.52, -0.42, 40))
	k:feet(dark(c, 0.3), 0.2, -0.94, 1.05)
	k:sides(function(side)
		k:oval(dark(c, 0.2), 0.12, 0.34, 0.12, at(side * 0.17, -0.78, 0))
	end)
	k:crystal(light(c, 0.35), 0.2, 0.42, at(0.22, 0.62, 0.12, 0, 0, -20))
	k:crystal(light(c, 0.2), 0.17, 0.32, at(-0.06, 0.72, 0.16, 0, 0, 14))
end

-- Prisma : un papillon aux ailes de vitrail.
function Pets.prisma(k: Kit, c: Color3)
	k.hover = 0.6
	k:head(0.92, 0.86, 0.84)
	k:eyes({ iris = rgb(190, 70, 210) })
	k:mouth("open", -0.18, 0.9)
	k:body(0.46, 0.46, 1.06, at(0, -0.34, 0.42, -18), dark(c, 0.3))
	k:sides(function(side)
		k:tube(
			dark(c, 0.45),
			{ 0.035, 0.035, 0.035, 0.035 },
			0.5,
			60,
			at(side * 0.14, 0.38, -0.12, -40, 0, -side * 24)
		)
		k:ball(rgb(255, 235, 120), 0.13, at(side * 0.32, 0.8, -0.2), NEON)
		k:swinging(at(side * 0.12, -0.14, 0.3, 0, side * 90, 0), 24, 7, 0, function()
			k:group(
				CFrame.Angles(0, -side * math.pi / 2, 0) * at(0, 0, 0, 0, side * 22, 0),
				function()
					k:oval(c, 0.98, 1.16, 0.08, at(side * 0.56, 0.46, 0, 0, 0, -side * 32))
					k:oval(
						light(c, 0.15),
						0.78,
						0.82,
						0.08,
						at(side * 0.48, -0.32, 0.02, 0, 0, side * 24)
					)
					for i, p in
						{
							{ 0.62, 0.62, 0.5, 0.66 },
							{ 0.42, 0.22, 0.34, 0.4 },
							{ 0.54, -0.36, 0.42, 0.44 },
						}
					do
						local pane = (
							{ rgb(130, 225, 255), rgb(255, 235, 130), rgb(170, 140, 255) }
						)[i]
						k:oval(
							pane,
							p[3],
							p[4],
							0.11,
							at(side * p[1], p[2], 0, 0, 0, -side * (if i == 3 then -24 else 32)),
							{ shine = 0.2 }
						)
					end
				end
			)
		end)
	end)
end

-- Cristallo : un hérisson hérissé de cristaux.
function Pets.cristallo(k: Kit, c: Color3)
	local face = rgb(245, 252, 255)
	k:body(1.18, 1.04, 1.3, at(0, -0.3, 0.52), dark(c, 0.35))
	k:oval(face, 0.82, 0.6, 0.9, at(0, -0.58, 0.28))
	k:head(0.98, 0.88, 0.88, face)
	k:eyes({ iris = rgb(40, 170, 220), lid = face })
	k:snout(face, 0.34, 0.26, 0.42)
	k:roundEars(c, PINK, 0.28, 0.4, 0.32)
	for i, p in
		{
			{ 0, 1, -0.75, 0.62 },
			{ 0.6, 0.9, -0.5, 0.54 },
			{ -0.6, 0.9, -0.5, 0.54 },
			{ 0, 1, 0.1, 0.66 },
			{ 0.85, 0.7, 0.2, 0.52 },
			{ -0.85, 0.7, 0.2, 0.52 },
			{ 0.45, 0.8, 0.8, 0.56 },
			{ -0.45, 0.8, 0.8, 0.56 },
			{ 0, 0.4, 1, 0.5 },
		}
	do
		local tint = if i % 3 == 0
			then rgb(200, 150, 255)
			elseif i % 3 == 1 then c
			else light(c, 0.4)
		k:crystal(tint, 0.24, p[4], k:grow(k.torso, p[1], p[2], p[3]) * at(0, -0.06, 0))
	end
	k:sides(function(side)
		for i, z in { 0.2, 0.82 } do
			k:leg(if (side == 1) == (i == 1) then 0 else math.pi, function()
				k:oval(PINK, 0.24, 0.24, 0.32, at(side * 0.28, -0.86, z))
			end)
		end
	end)
end

-- Crystal Phantom : un spectre encapuchonné aux ailes de cristal.
function Pets.fantome(k: Kit, c: Color3)
	local cloak = rgb(35, 70, 110)
	k.hover = 0.45
	k:head(1.16, 1.2, 1.06, cloak)
	k:tube(cloak, { 0.34, 0.24, 0.14 }, 0.6, 70, at(0, 0.26, 0.22, 40))
	k:oval(rgb(12, 16, 30), 0.84, 0.88, 0.4, at(0, -0.06, -0.38), { keep = true })
	k:sides(function(side)
		k:oval(
			c,
			0.22,
			0.15,
			0.08,
			at(side * 0.18, 0, -0.56, 0, side * -14, side * 20),
			{ neon = true, keep = true }
		)
		-- Ailes : des cristaux qui flottent en éventail.
		k:swinging(at(side * 0.42, -0.36, 0.34, 0, side * 90, 0), 10, 3, 0, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2, 0), function()
				for i = 0, 3 do
					local long = ({ 1.05, 0.9, 0.7, 0.5 })[i + 1]
					k:crystal(
						if i % 2 == 0 then c else light(c, 0.45),
						0.24 - i * 0.02,
						long,
						at(0, 0, i * 0.04, 0, 0, -side * (40 + i * 30)) * at(0, 0.22, 0)
					)
				end
			end)
		end)
		k:oval(light(cloak, 0.15), 0.42, 0.34, 0.46, at(side * 0.42, -0.6, 0.04, 0, 0, -side * 20))
	end)
	k:body(0.88, 0.66, 0.7, at(0, -0.72, 0.08), cloak)
	k:wag(at(0, -0.86, 0.1, 180), 10, 2.4, function()
		k:tube({ cloak, light(cloak, 0.12) }, { 0.36, 0.28, 0.19, 0.1 }, 0.95, -70, at(0, 0, 0))
	end)
	k:gem(c, 0.26, at(0, -0.62, -0.42), NEON)
	for i = -1, 1 do
		k:crystal(
			c,
			0.2,
			0.52 - math.abs(i) * 0.12,
			at(i * 0.24, 0.5 - math.abs(i) * 0.05, -0.08, -8, 0, -i * 20)
		)
	end
end

-- Geode Drake : un dragon dont le ventre est une géode.
function Pets.geodragon(k: Kit, c: Color3)
	local shell = rgb(115, 100, 125)
	Species.dragon(k, c, {
		belly = rgb(255, 215, 255),
		horn = { light(AMETHYST, 0.5), AMETHYST },
		bone = shell,
		skin = light(AMETHYST, 0.25),
		iris = rgb(255, 150, 255),
		spike = light(AMETHYST, 0.45),
	})
	k:oval(shell, 0.72, 0.68, 0.2, at(0, -0.68, -0.2))
	k:oval(rgb(110, 40, 180), 0.58, 0.55, 0.2, at(0, -0.68, -0.23))
	for i, p in
		{
			{ 0, -0.62, 0.17 },
			{ 0.14, -0.74, 0.14 },
			{ -0.14, -0.74, 0.14 },
			{ 0.12, -0.54, 0.12 },
			{ -0.12, -0.54, 0.12 },
		}
	do
		k:gem(
			if i % 2 == 0 then rgb(255, 170, 255) else light(AMETHYST, 0.3),
			p[3],
			at(p[1], p[2], -0.32 - i * 0.012),
			if i == 1 then NEON else { shine = 0.2 }
		)
	end
	k:crystal(light(AMETHYST, 0.3), 0.18, 0.4, at(0.34, -0.3, 0.3, 20, 0, -30))
	k:crystal(light(AMETHYST, 0.5), 0.16, 0.34, at(-0.34, -0.3, 0.3, 20, 0, 30))
end

-- Geode Bat : une chauve-souris aux oreilles géantes.
function Pets.chauvegeode(k: Kit, c: Color3)
	k.hover = 0.7
	k:head(1.12, 1, 0.94)
	k:eyes({ iris = rgb(255, 120, 255), y = 0.02, size = 1.1 })
	k:mouth("fangs", -0.22, 1.15)
	k:oval(PINK, 0.12, 0.09, 0.08, k:front(k.skull, 0, -0.09), { keep = true })
	k:pointyEars(dark(c, 0.15), rgb(255, 170, 235), 0.56, 0.74, 0.34, 0.26, 24)
	k:body(0.6, 0.6, 0.54, at(0, -0.62, 0.06), light(c, 0.1))
	k:oval(rgb(225, 195, 255), 0.42, 0.44, 0.34, at(0, -0.6, -0.08))
	k:batWings(dark(c, 0.35), light(c, 0.22), 1.3, at(0.24, -0.4, 0.14))
	k:feet(dark(c, 0.35), 0.15, -0.94, 0.7)
	k:gem(rgb(255, 150, 255), 0.17, k:front(k.skull, 0, 0.29), NEON)
	k:crystal(light(AMETHYST, 0.4), 0.16, 0.34, at(0.1, 0.44, 0.1, 6, 0, -10))
	k:crystal(light(AMETHYST, 0.2), 0.14, 0.26, at(-0.1, 0.45, 0.1, 6, 0, 14))
end

------------------------------------------------------------------------
-- Monde 11 : Sugar Fields
------------------------------------------------------------------------

-- Sugarpop : un bonbon dans son papillote rayée.
function Pets.sucrette(k: Kit, c: Color3)
	local hot = rgb(255, 80, 150)
	k:head(1.3, 1.24, 1.18)
	for i = -1, 1 do
		k:cyl(
			if i == 0 then WHITE else hot,
			1.25 - math.abs(i) * 0.17,
			0.11,
			at(i * 0.4, 0, 0, 0, 0, 90)
		)
	end
	k:oval(c, 0.84, 0.86, 0.36, at(0, -0.03, -0.44))
	k:eyes({ iris = hot, x = 0.21, y = 0.02, size = 1.05 })
	k:mouth("open", -0.2, 1.1)
	k:sides(function(side)
		k:swinging(at(side * 0.6, 0, 0, 0, side * 90, 0), 7, 4, side, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2, 0), function()
				k:ball(hot, 0.26, at(side * 0.06, 0, 0))
				for i = -1, 1 do
					k:tri(
						if i == 0 then hot else light(c, 0.35),
						0.34,
						0.52,
						if i == 0 then 0.17 else 0.12,
						at(side * 0.58, i * 0.16, i * 0.015, 0, 0, side * 90 + i * side * 24)
					)
				end
			end)
		end)
	end)
	k:feet(hot, 0.26, -0.66, 1.1)
end

-- Mallowby : une guimauve grillée entre deux biscuits.
function Pets.guimauvo(k: Kit, c: Color3)
	local cookie, choco = rgb(225, 165, 95), rgb(105, 60, 35)
	k:oval(c, 1.22, 0.7, 1.12, at(0, 0.18, 0))
	k:oval(c, 1.22, 0.7, 1.12, at(0, -0.18, 0))
	k:cyl(c, 1.12, 0.5, at(0, 0, 0))
	k.skull = { cf = CFrame.new(), size = Vector3.new(1.18, 1.5, 1.14) }
	k:eyes({ iris = rgb(240, 130, 170), y = 0.02, lid = c })
	k:mouth("open", -0.17)
	k:box(choco, 1.12, 0.14, 1.12, at(0, 0.5, 0, 0, 0, 4))
	k:box(cookie, 1.28, 0.17, 1.26, at(0, 0.64, 0, 0, 0, 4))
	k:oval(choco, 0.2, 0.42, 0.12, at(0.36, 0.38, -0.54))
	k:oval(choco, 0.17, 0.28, 0.12, at(-0.42, 0.42, -0.54))
	k:box(cookie, 1.28, 0.17, 1.26, at(0, -0.54, 0))
	for i = -1, 1 do
		for j = -1, 1, 2 do
			k:ball(dark(cookie, 0.35), 0.08, at(i * 0.36 - 0.03, 0.73 + i * 0.025, j * 0.3))
		end
	end
	k:sides(function(side)
		k:oval(c, 0.24, 0.42, 0.24, at(side * 0.66, -0.12, -0.04, 0, 0, side * 34))
	end)
	k:feet(c, 0.28, -0.7, 1.15)
	k:oval(rgb(225, 170, 110), 0.7, 0.1, 0.62, at(0, 0.74, 0, 0, 0, 4))
end

-- Chocowolf : un loup en chocolat nappé de crème.
function Pets.chocoloup(k: Kit, c: Color3)
	local cream, sauce = rgb(255, 235, 215), rgb(255, 130, 175)
	k:quad({ belly = cream, paw = sauce, w = 0.72, h = 0.6 })
	k:head(1.06, 0.92, 0.9)
	k:eyes({ iris = rgb(255, 180, 60), y = 0.03 })
	k:snout(cream, 0.38, 0.28, 0.46)
	k:pointyEars(c, sauce, 0.4, 0.56, 0.3, 0.27, 12)
	-- Nappage rose et vermicelles.
	k:oval(sauce, 0.86, 0.34, 0.82, at(0, 0.36, 0.06))
	for i, p in { { -0.3, 0.27, -0.32, 0.3 }, { 0, 0.3, -0.36, 0.22 }, { 0.3, 0.25, -0.33, 0.34 } } do
		k:oval(sauce, 0.2, p[4], 0.14, at(p[1], p[2], p[3], if i == 2 then 30 else 22))
	end
	for i, p in
		{
			{ -0.2, 0.52, -0.08 },
			{ 0.08, 0.54, 0.02 },
			{ 0.24, 0.5, -0.12 },
			{ -0.06, 0.51, 0.22 },
			{ 0, 0.51, -0.18 },
		}
	do
		k:oval(
			({
				rgb(255, 230, 90),
				rgb(110, 215, 255),
				WHITE,
				rgb(150, 240, 140),
				rgb(190, 140, 255),
			})[i],
			0.05,
			0.05,
			0.15,
			at(p[1], p[2], p[3], 0, i * 70, 0)
		)
	end
	k:ball(rgb(230, 30, 60), 0.2, at(0.02, 0.62, 0.02), { shine = 0.2 })
	k:bushyTail(c, sauce, 1.15)
	k:oval(sauce, 0.6, 0.2, 0.7, at(0, -0.23, 0.42))
end

-- Choco Cluck : une poule en chocolat, crème fouettée et cerise.
function Pets.chococot(k: Kit, c: Color3)
	local milk, cream, red = rgb(150, 90, 50), rgb(255, 245, 230), rgb(235, 35, 60)
	k:head(1.28, 1.4, 1.2, c, { shine = 0.14 })
	k:oval(milk, 0.9, 0.78, 0.5, at(0, -0.32, -0.4), { shine = 0.1 })
	k:eyes({
		kind = "angry",
		iris = rgb(255, 80, 60),
		x = 0.24,
		y = 0.16,
		cheeks = false,
		lid = milk,
	})
	k:beak(rgb(255, 180, 40), 0.3, 0.2, 0.36, 0)
	k:sides(function(side)
		k:oval(red, 0.14, 0.24, 0.12, at(side * 0.08, -0.2, -0.66), { keep = true })
	end)
	-- Crème fouettée en tourbillon, vermicelles et cerise.
	k:oval(cream, 0.94, 0.32, 0.9, at(0, 0.58, 0))
	k:oval(cream, 0.7, 0.3, 0.66, at(0.02, 0.76, 0))
	k:oval(cream, 0.44, 0.28, 0.42, at(0, 0.92, 0))
	k:ball(red, 0.3, at(0, 1.1, 0), { shine = 0.25 })
	k:tube(rgb(90, 170, 60), { 0.03, 0.03, 0.03 }, 0.3, 50, at(0, 1.22, 0))
	for i = 0, 5 do
		local a = i * math.pi / 3
		k:oval(
			({ rgb(255, 130, 190), rgb(120, 220, 255), GOLD })[i % 3 + 1],
			0.05,
			0.05,
			0.16,
			at(math.sin(a) * 0.4, 0.71, math.cos(a) * 0.38, 0, i * 50, 0)
		)
	end
	k:flippers(milk, 0.6, 0.06, 0.06, 0.76, 0.6, 24, c)
	-- Coulis doré sur le dos, queue et papier doré.
	k:birdTail({ milk, dark(c, 0.1), milk }, 0.66, at(0, -0.24, 0.5, 48), 0.3)
	k:cyl(GOLD, 1.16, 0.24, at(0, -0.58, 0), METAL)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		k:oval(
			light(GOLD, 0.25),
			0.24,
			0.34,
			0.11,
			at(math.sin(a) * 0.6, -0.54, math.cos(a) * 0.6, math.cos(a) * 14, 0, -math.sin(a) * 14),
			METAL
		)
	end
	k:feet(rgb(255, 180, 40), 0.26, -0.76, 1.2, -0.12)
end

-- Crystal Heart : un cœur de cristal avec des ailes d'ange.
function Pets.coeurcristal(k: Kit, c: Color3)
	k.hover = 0.55
	k:sides(function(side)
		k:oval(c, 0.98, 1.56, 0.92, at(side * 0.27, 0.02, 0, 0, 0, -side * 38), { shine = 0.24 })
		k:oval(
			WHITE,
			0.14,
			0.3,
			0.08,
			at(side * 0.56 - 0.04, 0.46, -0.36, 0, 0, side * 24),
			{ alpha = 0.15 }
		)
	end)
	k.skull = { cf = at(0, 0.04, 0), size = Vector3.new(1.4, 1.4, 1.04) }
	k:oval(light(c, 0.12), 0.9, 0.66, 0.72, at(0, -0.02, -0.14), { shine = 0.2 })
	k:eyes({ iris = rgb(255, 60, 150), x = 0.25, y = 0.04, size = 1.15 })
	k:mouth("open", -0.18, 1.2)
	k:featherWings(WHITE, light(c, 0.4), 1.1, at(0.5, -0.06, 0.24))
	k:turning(1.2, function()
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			k:heart(
				rgb(255, 170, 220),
				0.24,
				at(math.sin(a) * 1.06, 0.44, math.cos(a) * 1.06, 0, math.deg(a), 0),
				NEON
			)
		end
	end)
	k:crown(at(0, 0.44, 0), 0.42, rgb(120, 230, 255))
end

-- Candycorn : une licorne à la corne de maïs sucré et à la crinière en barbe à papa.
function Pets.licorbon(k: Kit, c: Color3)
	local blue, pink = rgb(165, 220, 255), rgb(255, 165, 215)
	Species.pony(
		k,
		light(c, 0.45),
		rgb(255, 120, 170),
		{ pink, blue, light(pink, 0.4) },
		rgb(230, 80, 150)
	)
	local from = at(0, 0.36, -0.28, -24)
	k:tube(
		{ rgb(255, 225, 80), rgb(255, 150, 50), rgb(255, 250, 240) },
		{ 0.15, 0.115, 0.07 },
		0.52,
		0,
		from
	)
	for i, p in
		{
			{ -0.24, 0.42, -0.02, 0.36 },
			{ 0.24, 0.44, 0.04, 0.38 },
			{ 0, 0.5, 0.14, 0.42 },
			{ -0.3, 0.2, 0.36, 0.38 },
			{ 0.3, 0.2, 0.36, 0.38 },
		}
	do
		k:ball(if i % 2 == 0 then blue else pink, p[4], at(p[1], p[2], p[3]))
	end
	-- Une sucette dans la crinière.
	k:oval(WHITE, 0.04, 0.4, 0.04, at(0.42, 0.42, 0.02, 0, 0, -30))
	k:cyl(rgb(255, 70, 130), 0.34, 0.08, at(0.54, 0.64, 0.02, 90))
	k:cyl(WHITE, 0.2, 0.1, at(0.54, 0.64, 0.02, 90))
	k:spots(
		k.torso,
		rgb(255, 230, 110),
		0.13,
		{ { 1, 0.5, 0.2 }, { -1, 0.4, 0.3 }, { 0.7, 0.9, 0.6 }, { -0.8, 0.8, 0.6 } }
	)
end

-- Gumdrop Cub : un ourson en gomme, tout sucré.
function Pets.oursgomme(k: Kit, c: Color3)
	local jelly: PetKit.Look = { alpha = 0.14, shine = 0.14 }
	k:stand({ belly = light(c, 0.3), paw = dark(c, 0.08), w = 0.82, h = 0.74, look = jelly })
	k:head(1.1, 0.98, 0.94, c, { shine = 0.14 })
	k:roundEars(c, light(c, 0.4), 0.38, 0.38, 0.36)
	k:eyes({ iris = rgb(220, 30, 110) })
	k:snout(light(c, 0.45), 0.4, 0.28, 0.32)
	k:spots(k.skull, WHITE, 0.07, {
		{ 1, 0.4, 0 },
		{ -1, 0.5, 0.1 },
		{ 0.4, 1, 0.3 },
		{ -0.5, 0.9, 0.5 },
		{ 0.7, 0.4, 0.8 },
		{ -0.6, 0, 1 },
		{ 0.1, 0.5, 1 },
		{ 0, 1, -0.5 },
	})
	k:spots(
		k.torso,
		WHITE,
		0.07,
		{ { 1, 0.2, 0.3 }, { -1, 0.3, 0.4 }, { 0.4, 0, 1 }, { -0.4, -0.3, 1 } }
	)
	-- Une dragée verte en guise de chapeau.
	k:oval(rgb(130, 230, 130), 0.5, 0.42, 0.5, at(0.06, 0.6, 0, 0, 0, -8), { shine = 0.15 })
	k:cyl(rgb(105, 210, 110), 0.52, 0.17, at(0.05, 0.48, 0, 0, 0, -8), { shine = 0.15 })
	k:oval(rgb(130, 60, 200), 0.3, 0.22, 0.1, at(-0.13, -0.42, -0.38, 0, 0, -16))
	k:oval(rgb(130, 60, 200), 0.3, 0.22, 0.1, at(0.13, -0.42, -0.38, 0, 0, 16))
end

------------------------------------------------------------------------
-- Monde 12 : Lost Ruins
------------------------------------------------------------------------

-- Totemi : un totem à deux visages, ses ailes peintes et ses plumes.
function Pets.totemi(k: Kit, c: Color3)
	local red, teal, wood = rgb(225, 65, 60), rgb(40, 175, 175), dark(c, 0.3)
	k:cyl(c, 1.08, 0.86, at(0, 0, 0))
	k:cyl(teal, 1.14, 0.13, at(0, 0.4, 0))
	k:cyl(red, 1.14, 0.13, at(0, -0.42, 0))
	k.skull = { cf = CFrame.new(), size = Vector3.new(1.08, 4, 1.08) }
	k:eyes({ kind = "big", iris = teal, y = 0.08, x = 0.24, cheeks = false })
	k:beak(rgb(255, 185, 50), 0.24, 0.26, 0.36, -0.14)
	-- Le visage du bas, sculpté et endormi.
	k:cyl(wood, 0.96, 0.62, at(0, -0.76, 0))
	k:sides(function(side)
		k:oval(CREAM, 0.26, 0.15, 0.07, at(side * 0.2, -0.68, -0.44, 0, side * -20, 0))
		k:oval(INK, 0.24, 0.05, 0.09, at(side * 0.2, -0.68, -0.45, 0, side * -20, 0))
		k:oval(red, 0.13, 0.2, 0.06, at(side * 0.34, -0.86, -0.36, 0, side * -44, 0))
		-- Ailes de bois.
		k:swinging(at(side * 0.5, 0.06, 0.06, 0, side * 90, 0), 9, 3, 0, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2, 0), function()
				for i, color in { teal, CREAM, red } do
					k:oval(
						color,
						0.68 - i * 0.08,
						0.22,
						0.13,
						at(side * (0.38 - i * 0.03), 0.26 - i * 0.19, 0, 0, 0, side * (30 - i * 14))
					)
				end
			end)
		end)
	end)
	k:box(CREAM, 0.4, 0.14, 0.07, at(0, -0.9, -0.46))
	for i = -1, 1 do
		k:box(INK, 0.03, 0.12, 0.08, at(i * 0.1, -0.9, -0.475))
	end
	for i = -1, 1 do
		k:oval(
			if i == 0 then red else teal,
			0.2,
			0.6,
			0.08,
			at(i * 0.1, 0.46, 0.1, 10, 0, -i * 28) * at(0, 0.26, 0)
		)
		k:oval(CREAM, 0.12, 0.2, 0.1, at(i * 0.1, 0.46, 0.1, 10, 0, -i * 28) * at(0, 0.46, 0))
	end
	k:feet(wood, 0.24, -1.1, 1.1)
end

-- Golemy : un golem des ruines, moussu, aux runes lumineuses.
function Pets.golemou(k: Kit, c: Color3)
	local moss = rgb(115, 185, 85)
	Species.golem(k, light(c, 0.12), rgb(80, 255, 205))
	k:box(moss, 0.7, 0.12, 0.6, at(-0.1, 0.42, 0.06, 0, 10, 0))
	k:box(moss, 0.42, 0.14, 0.54, at(0.66, -0.3, 0.04, 0, 0, -12))
	k:box(light(moss, 0.2), 0.3, 0.14, 0.12, at(-0.3, -0.42, -0.34))
	k:box(moss, 0.5, 0.36, 0.1, at(0.2, -0.56, 0.46))
	k:sides(function(side)
		k:leaf(LEAF, 0.17, 0.34, at(-0.14, 0.46, 0.04, 0, 0, -side * 40))
	end)
	k:flower(rgb(255, 235, 120), rgb(255, 160, 60), 0.24, at(0.7, -0.16, -0.12, 30))
end

-- Sphinxy : un sphinx couché, avec sa coiffe et ses petites ailes.
function Pets.sphinxou(k: Kit, c: Color3)
	local blue = rgb(50, 95, 210)
	k:head(0.98, 0.9, 0.88)
	k:eyes({ iris = blue, y = 0 })
	k:puffs(light(c, 0.45), rgb(190, 100, 70), -0.18)
	Species.nemes(k, GOLD, blue)
	k:body(0.86, 0.66, 1.4, at(0, -0.64, 0.6))
	k:oval(light(c, 0.45), 0.62, 0.56, 0.4, at(0, -0.6, 0.02))
	k:sides(function(side)
		k:leg(if side == 1 then 0 else math.pi, function()
			k:oval(c, 0.26, 0.24, 0.92, at(side * 0.28, -0.88, -0.16))
			k:oval(light(c, 0.4), 0.29, 0.22, 0.3, at(side * 0.28, -0.88, -0.56))
			k:cyl(GOLD, 0.29, 0.12, at(side * 0.28, -0.88, -0.32, 90), METAL)
		end)
		k:oval(c, 0.36, 0.52, 0.66, at(side * 0.38, -0.74, 1.02))
		k:oval(light(c, 0.4), 0.26, 0.19, 0.44, at(side * 0.46, -0.9, 0.78))
	end)
	k:featherWings(CREAM, blue, 0.85, at(0.3, -0.5, 0.54))
	k:oval(GOLD, 0.68, 0.2, 0.6, at(0, -0.4, 0.06, 14), METAL)
	k:wag(at(0, -0.6, 1.24, 64), 14, 3, function()
		k:tube(c, { 0.07, 0.07, 0.07, 0.07 }, 0.66, -80, at(0, 0, 0))
		k:oval(dark(c, 0.45), 0.2, 0.28, 0.2, at(0, 0.54, -0.34, -60))
	end)
end

-- Cyclobot : un robot à un seul œil, avec ses pinces.
function Pets.cyclobot(k: Kit, c: Color3)
	local steel, red, bolt = rgb(85, 92, 112), rgb(255, 50, 50), rgb(255, 200, 60)
	k:head(1.3, 1.16, 1.12, c, { shine = 0.24 })
	k:cyl(steel, 1.3, 0.14, at(0, -0.14, 0), METAL)
	-- Le gros œil.
	k:cyl(steel, 0.8, 0.24, at(0, 0.06, -0.5, 90), METAL)
	k:oval(WHITE, 0.68, 0.68, 0.24, at(0, 0.06, -0.58), { keep = true })
	k:oval(red, 0.42, 0.42, 0.2, at(0, 0.06, -0.63), { neon = true, keep = true })
	k:oval(INK, 0.2, 0.2, 0.14, at(0, 0.06, -0.7), { keep = true })
	k:ball(WHITE, 0.12, at(0.1, 0.18, -0.74), { neon = true, keep = true })
	k:oval(steel, 0.86, 0.32, 0.36, at(0, 0.36, -0.44, 18, 0, 8), METAL)
	k:box(INK, 0.36, 0.07, 0.06, at(0, -0.41, -0.41), { keep = true })
	k:oval(steel, 0.08, 0.4, 0.08, at(0, 0.72, 0))
	k:ball(red, 0.2, at(0, 0.94, 0), NEON)
	k:sides(function(side)
		k:cyl(steel, 0.36, 0.2, at(side * 0.64, 0.06, 0, 0, 0, 90), METAL)
		k:ball(bolt, 0.16, at(side * 0.76, 0.06, 0), METAL)
	end)
	k:body(0.86, 0.7, 0.7, at(0, -0.84, 0.02), dark(c, 0.12), { shine = 0.2 })
	k:box(steel, 0.42, 0.26, 0.1, at(0, -0.8, -0.32), METAL)
	for i = -1, 1 do
		k:ball(({ red, bolt, rgb(80, 255, 140) })[i + 2], 0.09, at(i * 0.12, -0.8, -0.38), NEON)
	end
	k:sides(function(side)
		k:tube(
			steel,
			{ 0.08, 0.08, 0.08 },
			0.36,
			0,
			at(side * 0.4, -0.68, 0, 0, 0, side * 230),
			METAL
		)
		k:swinging(at(side * 0.7, -0.96, -0.04), 12, 3, side, function()
			k:ball(c, 0.27, at(0, 0, 0), METAL)
			for _, f in { -1, 1 } do
				k:oval(bolt, 0.1, 0.3, 0.12, at(f * 0.09, -0.18, -0.04, 0, 0, f * 14), METAL)
			end
		end)
	end)
	k:feet(steel, 0.24, -1.2, 1.2)
end

-- Pharaoh Cat : une chatte d'Égypte, assise, couverte d'or.
function Pets.pharaochat(k: Kit, c: Color3)
	local blue = rgb(40, 110, 215)
	k:body(0.72, 0.98, 0.74, at(0, -0.72, 0.16, -8))
	k:oval(light(c, 0.35), 0.46, 0.6, 0.4, at(0, -0.72, -0.08))
	k:head(1, 0.84, 0.84)
	k:eyes({ iris = rgb(40, 200, 170), y = 0.02, x = 0.24 })
	k:puffs(light(c, 0.4), rgb(180, 100, 90))
	k:pointyEars(c, rgb(255, 185, 160), 0.42, 0.66, 0.28, 0.26, 10)
	k:sides(function(side)
		-- Trait de khôl, boucle d'oreille, pattes.
		k:oval(
			INK,
			0.24,
			0.05,
			0.05,
			k:front(k.skull, side * 0.38, 0.04) * at(-side * 0.02, 0, 0.01, 0, 0, side * 16),
			{ keep = true }
		)
		k:ball(GOLD, 0.13, at(side * 0.46, 0.4, -0.02), METAL)
		k:leg(if side == 1 then 0 else math.pi, function()
			k:oval(c, 0.2, 0.7, 0.22, at(side * 0.17, -0.84, -0.22))
			k:oval(light(c, 0.35), 0.24, 0.15, 0.32, at(side * 0.17, -1.16, -0.28))
			k:cyl(GOLD, 0.24, 0.12, at(side * 0.17, -0.98, -0.23), METAL)
		end)
		k:oval(c, 0.32, 0.48, 0.6, at(side * 0.36, -0.98, 0.26))
	end)
	-- Grand collier et diadème.
	k:oval(GOLD, 0.94, 0.17, 0.84, at(0, -0.41, 0.05, 10), METAL)
	k:oval(blue, 0.84, 0.17, 0.74, at(0, -0.36, 0.05, 10), METAL)
	k:oval(rgb(240, 70, 70), 0.17, 0.2, 0.1, at(0, -0.5, -0.36), NEON)
	k:oval(GOLD, 0.88, 0.1, 0.76, at(0, 0.26, 0, 6), METAL)
	k:gem(rgb(70, 220, 255), 0.14, at(0, 0.32, -0.38), NEON)
	k:wag(at(0, -1.06, 0.46, 74), 12, 3, function()
		k:tube({ c, c, c, GOLD, c }, { 0.08, 0.08, 0.08, 0.09, 0.075 }, 0.95, -120, at(0, 0, 0))
	end)
end

-- Relic Owl : un hibou de pierre et d'or, entouré de runes.
function Pets.hiboureliq(k: Kit, c: Color3)
	local rune = rgb(90, 255, 215)
	Species.owl(k, rgb(150, 140, 125), rgb(205, 195, 170), rune, GOLD)
	k:sides(function(side)
		k:oval(c, 0.62, 0.2, 0.2, at(side * 0.27, 0.48, -0.46, 0, side * -14, side * 22), METAL)
		k:oval(rune, 0.07, 0.3, 0.06, at(side * 0.68, -0.24, -0.12, 0, 0, side * 14), NEON)
	end)
	k:gem(rune, 0.19, at(0, 0.52, -0.46), NEON)
	k:oval(c, 1.02, 0.16, 0.9, at(0, -0.1, -0.05, 6), METAL)
	k:turning(0.9, function()
		for i = 0, 5 do
			local a = i * math.pi / 3
			k:box(
				if i % 2 == 0 then c else rune,
				0.17,
				0.24,
				0.06,
				at(math.sin(a) * 1.02, 0.18, math.cos(a) * 1.02, 0, math.deg(a), 0),
				if i % 2 == 0 then METAL else NEON
			)
		end
	end)
end

------------------------------------------------------------------------
-- Monde 13 : Ash Plains
------------------------------------------------------------------------

-- Embery : une petite flamme vivante.
function Pets.braisou(k: Kit, c: Color3)
	local yellow, red = rgb(255, 225, 90), rgb(255, 75, 40)
	k.hover = 0.25
	k:head(1.24, 1.14, 1.1, c)
	k:oval(red, 1.36, 0.9, 1.2, at(0, -0.16, 0.06))
	k:tube(c, { 0.42, 0.32, 0.21, 0.11 }, 0.95, 34, at(0, 0.3, 0.04))
	k:tube(red, { 0.3, 0.22, 0.13 }, 0.66, 20, at(0.36, 0.14, 0.12, 0, 0, -22))
	k:tube(red, { 0.28, 0.2, 0.12 }, 0.54, 20, at(-0.4, 0.08, 0.1, 0, 0, 24))
	k:oval(yellow, 0.9, 0.86, 0.5, at(0, -0.1, -0.36))
	k:tube(yellow, { 0.2, 0.13, 0.07 }, 0.42, 14, at(0, 0.24, -0.34, 12))
	k:eyes({
		iris = rgb(255, 120, 30),
		y = -0.02,
		size = 1.1,
		lid = yellow,
		on = { cf = at(0, -0.02, -0.06), size = Vector3.new(1.24, 1.14, 1.1) },
	})
	k:mouth("open", -0.2, 1.1, { cf = at(0, -0.04, -0.06), size = Vector3.new(1.24, 1.14, 1.1) })
	k:sides(function(side)
		k:oval(red, 0.22, 0.4, 0.22, at(side * 0.68, -0.26, -0.08, 0, 0, side * 44))
	end)
	k:feet(red, 0.26, -0.6, 1)
	k:turning(1.4, function()
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			k:ball(yellow, 0.1, at(math.sin(a) * 0.9, 0.3 + i * 0.16, math.cos(a) * 0.9), NEON)
		end
	end)
end

-- Puffsmoke : un nuage de fumée qui somnole, une cheminée sur la tête.
function Pets.fumeron(k: Kit, c: Color3)
	local pale = light(c, 0.22)
	k.hover = 0.35
	k:head(1.3, 1.1, 1.1, pale)
	for i, p in
		{
			{ 0.56, -0.12, 0.06, 0.7 },
			{ -0.56, -0.12, 0.06, 0.7 },
			{ 0.34, 0.34, 0.16, 0.66 },
			{ -0.36, 0.32, 0.16, 0.66 },
			{ 0, -0.3, 0.42, 0.8 },
			{ 0.3, -0.38, -0.12, 0.54 },
			{ -0.3, -0.38, -0.12, 0.54 },
			{ 0, 0.2, 0.5, 0.7 },
		}
	do
		k:ball(if i % 2 == 0 then c else light(c, 0.12), p[4], at(p[1], p[2], p[3]))
	end
	k:eyes({ kind = "sleepy", iris = rgb(255, 150, 60), lid = pale })
	k:mouth("smile", -0.2, 1.1)
	-- La cheminée et ses ronds de fumée.
	local brick = rgb(190, 90, 70)
	k:box(brick, 0.46, 0.44, 0.46, at(0.06, 0.66, 0.06, 0, 10, -8))
	k:box(light(brick, 0.25), 0.58, 0.14, 0.58, at(0.1, 0.9, 0.06, 0, 10, -8))
	k:ball(rgb(255, 130, 40), 0.3, at(0.1, 0.9, 0.06), NEON)
	k:ball(light(c, 0.45), 0.28, at(0.2, 1.16, 0.08))
	k:ball(light(c, 0.55), 0.2, at(0.36, 1.36, 0.1))
	k:wag(at(0, -0.36, 0.7, 80), 14, 2.5, function()
		k:tube(c, { 0.24, 0.17, 0.1 }, 0.6, -100, at(0, 0, 0))
	end)
end

-- Magmo : une bête de lave sous une carapace de roche.
function Pets.magmo(k: Kit, c: Color3)
	local crust = rgb(70, 50, 52)
	k:body(1.3, 0.98, 1.36, at(0, -0.26, 0.6), LAVA, NEON)
	for i, p in
		{
			{ 0, 1, -0.4, 0.66 },
			{ 0.75, 0.75, -0.3, 0.56 },
			{ -0.75, 0.75, -0.3, 0.56 },
			{ 0.4, 1, 0.45, 0.6 },
			{ -0.4, 1, 0.45, 0.6 },
			{ 0.95, 0.15, 0.4, 0.62 },
			{ -0.95, 0.15, 0.4, 0.62 },
			{ 0.5, 0.35, 1, 0.6 },
			{ -0.5, 0.35, 1, 0.6 },
		}
	do
		k:oval(
			if i % 2 == 0 then crust else light(crust, 0.12),
			p[4],
			p[4],
			0.26,
			k:toward(k.torso, p[1], p[2], p[3])
		)
	end
	k:oval(crust, 1.2, 0.44, 1.24, at(0, -0.62, 0.6))
	k:head(1.04, 0.88, 0.9)
	k:oval(light(c, 0.3), 0.7, 0.36, 0.5, at(0, -0.22, -0.26))
	k:eyes({ iris = rgb(255, 215, 70), y = 0.06, size = 1.05 })
	k:mouth("fangs", -0.2, 1.25, { cf = at(0, 0, -0.06), size = Vector3.new(1.04, 0.88, 0.9) })
	k:oval(crust, 0.82, 0.34, 0.78, at(0, 0.36, 0.06))
	k:sides(function(side)
		k:tube(
			crust,
			{ 0.12, 0.1, 0.06 },
			0.42,
			-40,
			at(side * 0.32, 0.36, 0, 0, side * 90, 0) * CFrame.Angles(math.rad(40), 0, 0)
		)
		for i, z in { 0.14, 1.02 } do
			k:leg(if (side == 1) == (i == 1) then 0 else math.pi, function()
				k:oval(c, 0.34, 0.42, 0.36, at(side * 0.42, -0.78, z))
				k:oval(crust, 0.38, 0.19, 0.42, at(side * 0.42, -0.95, z - 0.03))
			end)
		end
	end)
end

-- Ash Phoenix : un phénix de cendre dont les plumes brûlent encore.
function Pets.phenixcendre(k: Kit, c: Color3)
	local ash = rgb(120, 108, 112)
	Species.bird(k, ash, {
		belly = rgb(200, 185, 180),
		tip = c,
		beak = rgb(255, 170, 60),
		iris = c,
		crest = { c, rgb(255, 210, 90), c },
		tail = { rgb(255, 100, 40), ash, rgb(255, 180, 70) },
		wings = 1.35,
	})
	k:spots(
		k.torso,
		c,
		0.12,
		{ { 0.3, 0.1, -1 }, { -0.3, 0.1, -1 }, { 0, -0.25, -1 }, { 1, 0.2, 0 }, { -1, 0.2, 0 } },
		NEON
	)
	k:sides(function(side)
		k:oval(
			c,
			0.07,
			0.24,
			0.05,
			k:front(k.skull, side * 0.4, 0.1) * at(0, 0, 0, 0, 0, side * 20),
			NEON
		)
	end)
end

-- Inferno Mask : le masque du démon du feu.
function Pets.masqueenfer(k: Kit, c: Color3)
	Species.mask(k, c, rgb(255, 225, 80), { rgb(60, 35, 40), rgb(90, 45, 45) })
	local flames = {
		rgb(255, 80, 30),
		rgb(255, 160, 40),
		rgb(255, 225, 90),
		rgb(255, 160, 40),
		rgb(255, 80, 30),
	}
	for i = -2, 2 do
		local r = 0.2 - math.abs(i) * 0.025
		k:tube(
			flames[i + 3],
			{ r, r * 0.8, r * 0.5, r * 0.25 },
			0.9 - math.abs(i) * 0.14,
			24,
			at(i * 0.2, 0.46 - math.abs(i) * 0.04, 0.12, 0, 0, -i * 13),
			NEON
		)
	end
end

-- Cinder Cat : un chat de charbon rayé de braise, la queue en flamme.
function Pets.chatbraise(k: Kit, c: Color3)
	local coal = dark(c, 0.4)
	Species.cat(k, coal, light(c, 0.25), rgb(255, 170, 40), LAVA, 0.48)
	k:rings(k.torso, LAVA, 0.06, { -0.1, 0.25, 0.6 }, "z", NEON)
	for i = -1, 1 do
		k:oval(
			LAVA,
			0.06,
			0.2,
			0.05,
			k:front(k.skull, i * 0.13, 0.3) * at(0, 0, 0, 0, 0, -i * 14),
			NEON
		)
	end
	k:whiskers(LAVA)
	k:wag(at(0, -0.4, 0.78, 66), 14, 3.5, function()
		local top = k:tube(coal, { 0.07, 0.07, 0.07, 0.07 }, 0.6, -80, at(0, 0, 0))
		k:tube(
			{ rgb(255, 90, 30), rgb(255, 165, 40), rgb(255, 230, 100) },
			{ 0.17, 0.12, 0.06 },
			0.44,
			20,
			top * at(0, -0.06, 0),
			NEON
		)
	end)
end

------------------------------------------------------------------------
-- Monde 14 : Volcano Core
------------------------------------------------------------------------

-- Draco : un petit dragon rouge sombre, fier de ses ailes.
function Pets.dracou(k: Kit, c: Color3)
	Species.dragon(k, light(c, 0.08), {
		belly = rgb(255, 205, 130),
		horn = rgb(255, 238, 205),
		bone = dark(c, 0.3),
		skin = rgb(255, 135, 60),
		iris = rgb(255, 190, 50),
		spike = rgb(255, 135, 60),
	})
end

-- Pyros : un diablotin de feu, ses cheveux en flammes et sa queue fourchue.
function Pets.pyros(k: Kit, c: Color3)
	local red, deep = rgb(235, 65, 40), rgb(130, 35, 40)
	k:stand({ belly = rgb(255, 225, 130), paw = red, w = 0.66 })
	k:head(1.08, 0.96, 0.92)
	k:eyes({ iris = red, y = 0.02 })
	k:mouth("fangs", -0.2, 1.4)
	k:sides(function(side)
		k:tri(c, 0.3, 0.5, 0.12, at(side * 0.46, 0.06, 0.04, 0, side * -20, -side * 68))
		k:tube(
			deep,
			{ 0.11, 0.09, 0.05 },
			0.38,
			-50,
			at(side * 0.34, 0.32, -0.12, 0, side * 90, 0) * CFrame.Angles(math.rad(34), 0, 0)
		)
	end)
	for i, color in { red, rgb(255, 215, 70), red, rgb(255, 120, 40), rgb(255, 215, 70) } do
		local x = (i - 3) * 0.16
		k:tube(
			color,
			{ 0.17, 0.12, 0.06 },
			0.72 - math.abs(i - 3) * 0.13,
			36,
			at(x, 0.32, 0.04 + (i % 2) * 0.1, 0, 0, -x * 90),
			NEON
		)
	end
	k:batWings(deep, red, 0.72, at(0.2, -0.44, 0.3))
	k:wag(at(0, -0.82, 0.3, 80), 18, 4, function()
		local top = k:tube(red, { 0.06, 0.06, 0.06, 0.06, 0.06 }, 0.85, -100, at(0, 0, 0))
		k:tri(deep, 0.32, 0.3, 0.08, top)
	end)
end

-- Volcanix : un volcan sur pattes, sa lave qui déborde.
function Pets.volcanou(k: Kit, c: Color3)
	local rock = rgb(105, 72, 68)
	k:oval(dark(rock, 0.15), 1.66, 0.5, 1.52, at(0, -0.6, 0.04))
	k:head(1.5, 1.34, 1.38, rock)
	k:oval(rock, 1.16, 1.0, 1.08, at(0, 0.36, 0))
	k:cyl(dark(rock, 0.2), 0.86, 0.3, at(0, 0.82, 0))
	k:cyl(LAVA, 0.72, 0.34, at(0, 0.83, 0), NEON)
	k:ball(rgb(255, 205, 70), 0.34, at(0.06, 1.0, 0), NEON)
	-- Coulées de lave.
	for i, p in
		{ { -62, 0.72 }, { 0, 0.34 }, { 58, 0.56 }, { 110, 0.8 }, { 180, 0.66 }, { 250, 0.76 } }
	do
		k:group(CFrame.Angles(0, math.rad(-p[1]), 0), function()
			k:oval(
				if i % 2 == 0 then rgb(255, 170, 50) else c,
				0.2,
				p[2],
				0.17,
				at(0, 0.88 - p[2] / 2, -0.5, 20),
				NEON
			)
			k:ball(
				if i % 2 == 0 then rgb(255, 170, 50) else c,
				0.22,
				at(0, 0.9 - p[2] * 0.92, -0.62),
				NEON
			)
		end)
	end
	k:eyes({ iris = rgb(255, 160, 40), x = 0.28, y = 0, size = 1.2 })
	k:mouth("open", -0.24, 1.3)
	k:sides(function(side)
		k:oval(rock, 0.32, 0.5, 0.32, at(side * 0.84, -0.26, -0.06, 0, 0, side * 36))
	end)
	k:feet(dark(rock, 0.3), 0.36, -0.86, 1.3)
	k:ball(rgb(165, 150, 150), 0.3, at(-0.18, 1.24, 0.06))
	k:ball(rgb(195, 182, 180), 0.22, at(-0.02, 1.46, 0.1))
end

-- Void Mask : le masque du démon du néant.
function Pets.masquevide(k: Kit, c: Color3)
	local glow = rgb(215, 120, 255)
	Species.mask(k, light(c, 0.1), glow, { rgb(45, 25, 70), glow })
	k:turning(1.1, function()
		for i = 0, 5 do
			local a = i * math.pi / 3
			k:gem(
				if i % 2 == 0 then glow else rgb(90, 50, 160),
				0.22,
				at(math.sin(a) * 0.98, 0.34, math.cos(a) * 0.98),
				if i % 2 == 0 then NEON else { shine = 0.2 }
			)
		end
	end)
	k:oval(glow, 0.13, 0.34, 0.08, k:front(k.skull, 0, 0.36), NEON)
	for i = -1, 1 do
		k:tube(
			{ dark(c, 0.3), c, glow },
			{ 0.17, 0.13, 0.07 },
			0.62,
			60,
			at(i * 0.28, -0.5, 0.2, 170, 0, i * 16)
		)
	end
end

-- Magma Golem : un colosse de basalte, le cœur en fusion.
function Pets.golemagma(k: Kit, c: Color3)
	local basalt = rgb(82, 62, 66)
	Species.golem(k, basalt, LAVA, 1.06)
	k:oval(LAVA, 0.44, 0.4, 0.16, at(0, -0.66, -0.31), NEON)
	k:oval(rgb(255, 225, 100), 0.24, 0.22, 0.18, at(0, -0.66, -0.33), NEON)
	k:box(LAVA, 0.88, 0.05, 0.86, at(0, 0.19, 0, 0, 4, 0), NEON)
	k:sides(function(side)
		k:box(c, 0.3, 0.3, 0.32, at(side * 0.7, -0.26, 0.04, 20, 30, side * 20), ROCK)
		k:oval(LAVA, 0.34, 0.12, 0.36, at(side * 0.79, -0.93, -0.02), NEON)
		k:tube(
			{ basalt, c },
			{ 0.12, 0.1, 0.06 },
			0.44,
			30,
			at(side * 0.3, 0.36, 0, 0, 0, -side * 24)
		)
	end)
	k:tube(
		{ rgb(255, 90, 30), rgb(255, 170, 40), rgb(255, 230, 100) },
		{ 0.2, 0.14, 0.07 },
		0.52,
		20,
		at(0, 0.36, 0.04),
		NEON
	)
end

-- Magma Wyrm : un serpent de lave dressé sur ses anneaux.
function Pets.wyrmmagma(k: Kit, c: Color3)
	local crust = rgb(75, 45, 48)
	k:head(1.04, 0.84, 0.98)
	k:oval(light(c, 0.2), 0.7, 0.34, 0.6, at(0, -0.14, -0.36))
	k:sides(function(side)
		k:oval(INK, 0.06, 0.05, 0.05, at(side * 0.13, -0.05, -0.645), { keep = true })
		k:tri(WHITE, 0.09, 0.17, 0.06, at(side * 0.2, -0.22, -0.52, 0, 0, 180), { keep = true })
		k:tri(crust, 0.4, 0.5, 0.1, at(side * 0.44, 0.04, 0.12, 0, side * -30, -side * 62))
	end)
	k:eyes({ kind = "angry", iris = rgb(255, 220, 70), x = 0.27, y = 0.1, cheeks = false })
	k:horns({ crust, LAVA }, 0.26, 0.28, 0.6, 0.12, 20, 70)
	-- Cou en S, puis les anneaux posés au sol.
	k:tube(c, { 0.3, 0.33, 0.36, 0.38 }, 0.95, 50, at(0, -0.12, 0.2, 168))
	for i = 0, 3 do
		k:oval(
			rgb(255, 205, 90),
			0.42,
			0.13,
			0.2,
			at(0, -0.36 - i * 0.17, -0.02 - i * 0.035, 10),
			NEON
		)
	end
	for i = 0, 10 do
		local a = i / 11 * math.pi * 2
		local r = 0.4 - i * 0.008
		k:oval(
			if i % 3 == 2 then crust else c,
			r,
			r,
			0.5,
			at(math.sin(a) * 0.58, -1.12, 0.1 - math.cos(a) * 0.58, 0, 90 - math.deg(a), 0)
		)
	end
	k:wag(at(0.5, -1.06, 0.56, 60, 0, -50), 16, 3, function()
		local top = k:tube({ c, crust }, { 0.17, 0.13, 0.09 }, 0.62, -60, at(0, 0, 0))
		k:tube({ LAVA, rgb(255, 225, 90) }, { 0.13, 0.06 }, 0.3, 0, top, NEON)
	end)
	for i, p in { { 0.4, 0.1 }, { 0.26, 0.36 }, { -0.1, 0.5 }, { -0.44, 0.56 } } do
		k:tri(
			LAVA,
			0.24,
			0.28,
			0.07,
			at(0, p[1] - 0.04, p[2], math.min(90, i * 25)) * CFrame.Angles(0, math.pi / 2, 0),
			NEON
		)
	end
end

return Pets
