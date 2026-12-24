--!strict
-- Dessins des pets des mondes 1 à 7 (Meadow, Forest, Beach, Desert, Red Canyon, Snowy Peaks,
-- Glacier). Une fonction par pet : c est sa couleur (GameData.Pets[id].color).
-- Les pièces de base sont dans PetKit, les familles (chien, renard, dragon...) dans PetSpecies.

local PetKit = require(script.Parent:WaitForChild("PetKit"))
local Species = require(script.Parent:WaitForChild("PetSpecies"))

type Kit = PetKit.Kit
local at, light, dark = PetKit.at, PetKit.light, PetKit.dark
local WHITE, INK, PINK, GOLD = PetKit.WHITE, PetKit.INK, PetKit.PINK, PetKit.GOLD
local NEON, METAL, ROCK, GLASS = PetKit.NEON, PetKit.METAL, PetKit.ROCK, PetKit.GLASS
local rgb = Color3.fromRGB

local LEAF = rgb(95, 200, 80)
local BARK = rgb(140, 95, 60)
local CREAM = rgb(255, 240, 215)
local ICE = rgb(190, 238, 255)

local Pets: { [string]: (k: Kit, c: Color3) -> () } = {}

------------------------------------------------------------------------
-- Monde 1 : Meadow
------------------------------------------------------------------------

-- Gloopy : une goutte de slime qui rebondit, avec des bulles dedans.
function Pets.gloupi(k: Kit, c: Color3)
	k:oval(dark(c, 0.12), 1.72, 0.34, 1.6, at(0, -0.62, 0.02), { shine = 0.12 })
	k:head(1.46, 1.36, 1.34, c, { shine = 0.12 })
	k:tube(c, { 0.3, 0.2, 0.11 }, 0.5, 80, at(0, 0.5, 0.06, 6), { shine = 0.12 })
	k:sides(function(side)
		k:ball(dark(c, 0.06), 0.4, at(side * 0.68, -0.56, -0.3), { shine = 0.12 })
	end)
	k:oval(
		WHITE,
		0.3,
		0.17,
		0.08,
		k:toward(k.skull, 0.5, 0.75, -0.6) * at(0, 0, 0, 0, 0, -20),
		{ alpha = 0.15 }
	)
	k:spots(k.skull, light(c, 0.5), 0.17, {
		{ 1, 0.1, -0.5 },
		{ -1, -0.1, 0 },
		{ 0.8, 0.5, 0.6 },
		{ -0.6, 0.6, 0.6 },
		{ 0.2, 0.2, 1 },
	})
	k:eyes({ x = 0.3, y = 0.04, size = 1.25, iris = rgb(30, 110, 230) })
	k:mouth("open", -0.2, 1.35)
end

-- Twiggy : une jeune pousse sur ses petites racines, avec deux grandes feuilles.
function Pets.brindille(k: Kit, c: Color3)
	k:stand({ color = BARK, paw = dark(BARK, 0.2), w = 0.5, h = 0.6, l = 0.46 })
	k:head(1.04, 0.96, 0.94)
	k:eyes({ iris = rgb(70, 150, 50) })
	k:mouth("open")
	k:oval(dark(LEAF, 0.2), 0.1, 0.36, 0.1, at(0, 0.58, 0))
	k:sides(function(side)
		k:swinging(at(side * 0.03, 0.72, 0), 6, 3, side, function()
			k:leaf(LEAF, 0.36, 0.72, at(0, 0, 0, -12, 0, -side * 58))
		end)
		k:leaf(LEAF, 0.2, 0.32, at(side * 0.44, -0.76, -0.04, 0, 0, -side * 80))
	end)
	k:spots(
		k.skull,
		dark(c, 0.16),
		0.15,
		{ { 1, 0.4, 0.2 }, { -1, 0.3, 0.4 }, { 0.3, 0.6, 1 }, { -0.4, 0, 1 } }
	)
end

-- Pompom : un lapin rose tout doux, une oreille pliée et un gros pompon.
function Pets.pompon(k: Kit, c: Color3)
	k:stand({ belly = light(c, 0.65), paw = light(c, 0.55) })
	k:head(1.06, 0.96, 0.92)
	k:eyes({ iris = rgb(215, 60, 130) })
	k:puffs(WHITE)
	k:longEars(c, light(c, 0.65), 0.82, true)
	for i, p in { { 0, 0.46, -0.12 }, { -0.14, 0.42, 0.02 }, { 0.12, 0.42, 0.04 } } do
		k:ball(if i == 1 then WHITE else light(c, 0.6), 0.25, at(p[1], p[2], p[3]))
	end
	k:ball(WHITE, 0.42, at(0, -0.74, 0.42))
end

-- Buzzbee : une abeille dodue, avec ses rayures et son dard.
function Pets.bourdonor(k: Kit, c: Color3)
	k.hover = 0.5
	k:head(0.96, 0.9, 0.86)
	local body = k:body(0.84, 0.84, 1.08, at(0, -0.36, 0.54, -20))
	k:rings(body, INK, 0.15, { -0.28, 0.12, 0.52 })
	k:tube(INK, { 0.09, 0.05 }, 0.24, 0, at(0, -0.2, 1.04, 72))
	k:eyes({ iris = rgb(220, 140, 20) })
	k:mouth("open")
	k:bugWings(rgb(200, 235, 255), 1.2)
	k:sides(function(side)
		k:oval(INK, 0.06, 0.4, 0.06, at(side * 0.2, 0.52, -0.08, -14, 0, -side * 20))
		k:ball(c, 0.15, at(side * 0.28, 0.72, -0.14))
		k:oval(INK, 0.12, 0.2, 0.12, at(side * 0.17, -0.7, 0.3))
	end)
end

-- Clover Pup : un chiot vert avec un trèfle à quatre feuilles sur la tête.
function Pets.trefloup(k: Kit, c: Color3)
	Species.dog(k, c, rgb(240, 255, 225), dark(c, 0.32), rgb(40, 130, 60))
	local clover = rgb(45, 170, 70)
	k:group(at(0.08, 0.6, 0, -18), function()
		k:oval(dark(clover, 0.25), 0.06, 0.34, 0.06, at(0, -0.08, 0.04))
		for i = 0, 3 do
			k:heart(
				clover,
				0.32,
				at(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(i * 90 + 45)) * at(0, 0.2, 0)
			)
		end
	end)
	k:collar(GOLD, clover)
end

------------------------------------------------------------------------
-- Monde 2 : Forest
------------------------------------------------------------------------

-- Leafy : un petit arbre qui marche, feuillage rond et pommes rouges.
function Pets.feuillu(k: Kit, c: Color3)
	k:stand({ color = BARK, paw = dark(BARK, 0.25), w = 0.66, h = 0.6 })
	k:head(1.02, 1, 0.92, BARK)
	k:eyes({ iris = LEAF, lid = BARK, y = -0.04 })
	k:mouth("open", -0.24)
	for i, p in
		{
			{ 0, 0.62, 0.02, 0.86 },
			{ -0.44, 0.44, -0.08, 0.56 },
			{ 0.44, 0.44, -0.08, 0.56 },
			{ 0, 0.46, -0.32, 0.5 },
			{ -0.36, 0.34, 0.34, 0.6 },
			{ 0.36, 0.34, 0.34, 0.6 },
		}
	do
		k:ball(if i % 2 == 0 then light(c, 0.16) else c, p[4], at(p[1], p[2], p[3]))
	end
	k:ball(rgb(235, 50, 60), 0.2, at(-0.34, 0.5, -0.36))
	k:ball(rgb(235, 50, 60), 0.18, at(0.3, 0.76, -0.24))
	k:ball(rgb(235, 50, 60), 0.18, at(0.24, 0.5, 0.58))
	k:sides(function(side)
		k:leaf(light(c, 0.2), 0.22, 0.34, at(side * 0.5, -0.76, -0.04, 0, 0, -side * 70))
	end)
end

-- Hazel : un écureuil à la queue géante, qui serre son gland.
function Pets.noisette(k: Kit, c: Color3)
	k:stand({ belly = CREAM, paw = dark(c, 0.3), w = 0.66 })
	k:head(1.02, 0.9, 0.88)
	k:sides(function(side)
		k:oval(CREAM, 0.36, 0.3, 0.32, at(side * 0.2, -0.2, -0.22))
	end)
	k:eyes({ iris = rgb(130, 75, 30), y = 0.07 })
	k:puffs(CREAM, INK, -0.15, 0.9)
	k:pointyEars(c, CREAM, 0.26, 0.42, 0.3, 0.3, 10)
	k:wag(at(0, -0.88, 0.3, 62), 8, 3, function()
		local top = k:tube(c, { 0.17, 0.25, 0.32, 0.36, 0.34 }, 1.45, -95, at(0, 0, 0))
		k:tube({ light(c, 0.35), CREAM }, { 0.3, 0.2 }, 0.44, 120, top)
	end)
	-- Le gland.
	k:oval(rgb(205, 145, 70), 0.3, 0.36, 0.28, at(0, -0.62, -0.38))
	k:oval(rgb(110, 70, 40), 0.36, 0.17, 0.34, at(0, -0.48, -0.38))
	k:oval(rgb(110, 70, 40), 0.06, 0.14, 0.06, at(0, -0.38, -0.38))
end

-- Hootsy : un hibou tout rond aux grands yeux dorés.
function Pets.hibou(k: Kit, c: Color3)
	Species.owl(k, c, rgb(245, 225, 195), rgb(255, 180, 30), rgb(255, 165, 40))
end

-- Dawn Stag : un cerf aux bois dorés, semés de fleurs.
function Pets.cerfaurore(k: Kit, c: Color3)
	k:quad({ belly = CREAM, paw = dark(c, 0.55), w = 0.62, h = 0.58, leg = 0.19 })
	k:head(0.94, 0.88, 0.86)
	k:eyes({ iris = rgb(255, 170, 60), y = 0.06, x = 0.25 })
	k:snout(CREAM, 0.42, 0.3, 0.42)
	k:sides(function(side)
		k:oval(c, 0.2, 0.44, 0.12, at(side * 0.5, 0.22, 0.06, 0, 0, -side * 66))
		k:oval(PINK, 0.11, 0.28, 0.06, at(side * 0.5, 0.22, 0, 0, 0, -side * 66))
	end)
	k:antlers(GOLD, 1.3, { shine = 0.25 })
	k:flower(rgb(255, 150, 190), GOLD, 0.24, at(-0.36, 0.56, -0.06))
	k:flower(rgb(255, 210, 120), WHITE, 0.2, at(0.44, 0.74, 0))
	k:spots(k.torso, CREAM, 0.15, {
		{ 0.8, 0.6, 0.2 },
		{ -0.8, 0.6, 0.3 },
		{ 0.5, 1, 0.6 },
		{ -0.4, 1, 0.5 },
		{ 0.8, 0.4, 0.8 },
		{ -0.8, 0.4, 0.8 },
	})
	k:oval(CREAM, 0.17, 0.3, 0.17, at(0, -0.36, 0.86, -30))
end

-- Top Dog : le chien roi, collier rouge et couronne.
function Pets.toutou(k: Kit, c: Color3)
	Species.dog(k, c, CREAM, dark(c, 0.38), rgb(140, 80, 35))
	k:oval(CREAM, 0.26, 0.5, 0.3, at(0, 0.2, -0.32))
	k:collar(rgb(225, 40, 55), GOLD)
	k:crown(at(0, 0.42, 0.02))
end

-- Mossling : une tortue avec un jardin de mousse sur le dos.
function Pets.moussou(k: Kit, c: Color3)
	local skin = rgb(165, 205, 120)
	local shell = k:body(1.36, 0.92, 1.36, at(0, -0.18, 0.78), rgb(125, 95, 70))
	k:oval(rgb(215, 190, 140), 1.46, 0.3, 1.46, at(0, -0.42, 0.78))
	k:head(0.94, 0.86, 0.84, skin)
	k:eyes({ iris = rgb(80, 130, 50), lid = skin, size = 0.95 })
	k:mouth("open", -0.18, 0.95)
	k:sides(function(side)
		for i, z in { 0.36, 1.2 } do
			k:leg(if (side == 1) == (i == 1) then 0 else math.pi, function()
				k:oval(skin, 0.34, 0.44, 0.38, at(side * 0.48, -0.7, z))
			end)
		end
	end)
	k:oval(skin, 0.2, 0.18, 0.36, at(0, -0.5, 1.52, 20))
	for i, p in
		{
			{ 0, 1, 0, 0.72 },
			{ 0.8, 0.8, -0.5, 0.46 },
			{ -0.8, 0.8, -0.3, 0.5 },
			{ 0.7, 0.8, 0.7, 0.5 },
			{ -0.6, 0.8, 0.8, 0.46 },
		}
	do
		local spot = k:grow(shell, p[1], p[2], p[3])
		k:oval(if i % 2 == 0 then light(c, 0.15) else c, p[4], 0.34, p[4], spot)
	end
	k:oval(CREAM, 0.11, 0.3, 0.11, at(0.24, 0.42, 0.72))
	k:oval(rgb(235, 70, 80), 0.36, 0.2, 0.36, at(0.24, 0.58, 0.72))
	k:flower(WHITE, GOLD, 0.26, at(-0.26, 0.42, 0.5, 30))
	k:leaf(LEAF, 0.17, 0.3, at(0, 0.4, 0, -10, 0, 16))
end

------------------------------------------------------------------------
-- Monde 3 : Beach
------------------------------------------------------------------------

-- Crabby : un crabe aux grosses pinces, les yeux au bout de leurs tiges.
function Pets.crabou(k: Kit, c: Color3)
	k:head(1.5, 1.02, 1.1)
	k:oval(light(c, 0.45), 1.1, 0.62, 0.7, at(0, -0.2, -0.22))
	k:stalkEyes(0.3, 0.72, -0.26, 0.4, rgb(60, 40, 60), c)
	k:mouth("open", -0.08, 1.5)
	k:sides(function(side)
		k:oval(
			rgb(255, 170, 150),
			0.18,
			0.1,
			0.05,
			k:front(k.skull, side * 0.38, -0.02),
			{ keep = true }
		)
		-- Pince : bras, poing et deux doigts.
		k:swinging(at(side * 0.66, -0.12, -0.22), 10, 3, side, function()
			k:oval(dark(c, 0.12), 0.38, 0.2, 0.2, at(side * 0.12, 0.04, -0.04, 0, 0, side * 30))
			k:oval(c, 0.48, 0.52, 0.34, at(side * 0.36, 0.26, -0.14, 0, 0, -side * 10))
			k:oval(c, 0.19, 0.44, 0.22, at(side * 0.5, 0.56, -0.16, 0, 0, side * 14))
			k:oval(light(c, 0.2), 0.16, 0.34, 0.2, at(side * 0.23, 0.52, -0.16, 0, 0, -side * 20))
		end)
		for i = 0, 2 do
			k:leg(i * 2 + side, function()
				k:oval(
					dark(c, 0.14),
					0.42,
					0.15,
					0.15,
					at(
						side * (0.66 - i * 0.05),
						-0.42,
						-0.02 + i * 0.26,
						0,
						side * (i * 24 - 16),
						-side * 34
					)
				)
				k:oval(
					dark(c, 0.26),
					0.13,
					0.3,
					0.13,
					at(side * (0.8 - i * 0.05), -0.6, -0.04 + i * 0.32)
				)
			end)
		end
	end)
	k:spots(k.skull, dark(c, 0.18), 0.2, { { 0.4, 0.9, 0.5 }, { -0.5, 0.8, 0.6 }, { 0, 0.7, 1 } })
end

-- Shelly : un escargot des plages, sa coquille rose en spirale.
function Pets.coquillou(k: Kit, c: Color3)
	local skin = rgb(255, 236, 205)
	k:oval(skin, 0.74, 0.4, 1.9, at(0, -0.72, 0.42))
	k:oval(skin, 0.6, 0.66, 0.56, at(0, -0.42, 0.06, 20))
	k:head(0.96, 0.9, 0.86, skin)
	k:eyes({ iris = rgb(225, 100, 140), lid = skin })
	k:mouth("open")
	k:sides(function(side)
		k:oval(skin, 0.09, 0.4, 0.09, at(side * 0.22, 0.54, -0.04, 0, 0, -side * 16))
		k:ball(c, 0.19, at(side * 0.28, 0.76, -0.04))
	end)
	k:spiralShell(c, rgb(255, 140, 165), 1.34, at(0, -0.12, 0.88))
	k:star(rgb(255, 170, 70), 0.3, at(0.42, 0.26, 0.6, 0, 70, 0))
end

-- Dolphy : un petit dauphin.
function Pets.dauphy(k: Kit, c: Color3)
	k.hover = 0.6
	Species.dolphin(k, c, rgb(235, 248, 255), rgb(30, 90, 190))
end

-- Splashy Dolphin : il saute hors de l'eau avec un ballon de plage sur le nez.
function Pets.dauphinou(k: Kit, c: Color3)
	Species.dolphin(k, dark(c, 0.14), rgb(255, 246, 225), rgb(30, 90, 190))
	k:sides(function(side)
		k:oval(rgb(120, 225, 255), 0.05, 0.2, 0.9, at(side * 0.43, -0.36, 0.44, 50))
	end)
	-- Le ballon : des quartiers de couleur.
	k:swinging(at(0, 0.46, -0.6), 8, 3, 0, function()
		k:ball(WHITE, 0.56, at(0, 0.02, 0))
		for i, color in { rgb(255, 80, 90), rgb(255, 210, 60), rgb(70, 190, 255) } do
			k:oval(color, 0.2, 0.58, 0.58, at(0, 0.02, 0, 0, i * 60, 0))
		end
	end)
	-- L'eau qui éclabousse.
	local foam, water = rgb(235, 250, 255), rgb(90, 205, 255)
	k:oval(water, 1.7, 0.22, 1.7, at(0, -1.02, 0.56), { alpha = 0.15 })
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local x, z = math.sin(a) * 0.76, 0.56 + math.cos(a) * 0.76
		if i % 2 == 0 then
			k:oval(water, 0.24, 0.62, 0.24, at(x, -0.8, z, math.cos(a) * 26, 0, -math.sin(a) * 26))
		else
			k:ball(foam, 0.34, at(x, -0.94, z))
		end
	end
end

-- Shellbun : un lapin des plages qui porte un coquillage.
function Pets.coquelapin(k: Kit, c: Color3)
	Species.bunny(k, c, CREAM, rgb(215, 100, 80), rgb(255, 150, 140))
	k:spiralShell(rgb(255, 235, 215), rgb(245, 130, 110), 0.98, at(0, 0, 0.56))
	k:star(rgb(255, 120, 90), 0.34, at(-0.36, 0.4, -0.22, 0, 14, 10))
end

------------------------------------------------------------------------
-- Monde 4 : Desert
------------------------------------------------------------------------

local function beetle(k: Kit, c: Color3, trim: Color3, limb: Color3)
	k:head(0.96, 0.8, 0.78, dark(c, 0.3), { shine = 0.15 })
	k:oval(trim, 1.12, 0.94, 0.4, at(0, -0.02, 0.4), { shine = 0.2 })
	k:sides(function(side)
		for i = 0, 2 do
			k:leg(i * 2 + side, function()
				k:oval(
					limb,
					0.44,
					0.13,
					0.13,
					at(side * 0.56, -0.42, 0.42 + i * 0.36, 0, side * (i * 26 - 26), -side * 30)
				)
				k:oval(limb, 0.12, 0.3, 0.12, at(side * 0.72, -0.62, 0.36 + i * 0.44))
			end)
		end
		k:oval(limb, 0.11, 0.3, 0.13, at(side * 0.13, -0.34, -0.42, -50, 0, -side * 24))
	end)
end

-- Scarab : un scarabée turquoise bordé d'or.
function Pets.scarabee(k: Kit, c: Color3)
	beetle(k, c, GOLD, rgb(45, 60, 80))
	local shell = k:body(1.28, 1.06, 1.36, at(0, -0.02, 0.94), c, { shine = 0.22 })
	k:oval(dark(c, 0.45), 0.05, 1.07, 1.38, at(0, 0, 0.94))
	k:spots(
		shell,
		GOLD,
		0.26,
		{ { 0.8, 0.8, 0.1 }, { -0.8, 0.8, 0.1 }, { 0.7, 0.6, 0.9 }, { -0.7, 0.6, 0.9 } },
		METAL
	)
	k:tube(GOLD, { 0.11, 0.09, 0.06 }, 0.5, 70, at(0, 0.3, -0.22, -36), METAL)
	k:eyes({ kind = "big", iris = rgb(255, 170, 40), x = 0.26, y = 0.06 })
	k:mouth("smile", -0.2)
end

-- Gold Scarab : ses élytres d'or s'ouvrent sur des ailes, et il porte le soleil.
function Pets.scarabor(k: Kit, c: Color3)
	beetle(k, c, rgb(40, 120, 220), rgb(150, 95, 30))
	k:body(0.96, 0.8, 1.24, at(0, -0.12, 0.92), rgb(120, 70, 35))
	k:bugWings(rgb(150, 230, 255), 1.5, at(0.1, 0.2, 0.7))
	k:sides(function(side)
		k:swinging(at(side * 0.14, 0.24, 0.5, 0, side * 90, 0), 6, 5, 0, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2, 0), function()
				k:oval(
					c,
					0.72,
					0.24,
					1.26,
					at(side * 0.4, 0.16, 0.42, 14, side * 16, side * 38),
					{ shine = 0.32 }
				)
				k:oval(
					rgb(40, 120, 220),
					0.4,
					0.2,
					0.62,
					at(side * 0.42, 0.22, 0.4, 14, side * 16, side * 38),
					{ shine = 0.2 }
				)
			end)
		end)
		k:tube(
			c,
			{ 0.09, 0.08, 0.06, 0.05 },
			0.64,
			-70,
			at(side * 0.16, 0.32, -0.12, 0, side * 90, 0) * CFrame.Angles(math.rad(46), 0, 0),
			METAL
		)
	end)
	k:ball(rgb(255, 120, 40), 0.42, at(0, 0.78, -0.12), NEON)
	k:eyes({ kind = "big", iris = rgb(60, 160, 255), x = 0.26, y = 0.06 })
	k:mouth("open", -0.2, 0.9)
end

-- Cactoo : un cactus en pot, la fleur sur la tête, les bras en l'air.
function Pets.cactou(k: Kit, c: Color3)
	local pot = rgb(215, 115, 75)
	k:head(1, 1.3, 1)
	for i = 0, 3 do
		k:oval(light(c, 0.2), 0.06, 1.32, 1.02, at(0, 0, 0, 0, 30 + i * 40, 0))
	end
	k:sides(function(side)
		k:swinging(at(side * 0.42, 0, 0.04), 7, 3, side, function()
			k:oval(c, 0.42, 0.24, 0.24, at(side * 0.14, 0, 0))
			k:oval(c, 0.27, 0.56, 0.27, at(side * 0.33, 0.2, 0))
			k:ball(rgb(255, 130, 180), 0.14, at(side * 0.33, 0.5, 0))
		end)
	end)
	k:flower(rgb(255, 100, 165), GOLD, 0.52, at(0.06, 0.66, -0.06, 68))
	k:spots(k.skull, WHITE, 0.07, {
		{ 0.8, 0.6, -0.5 },
		{ -0.7, 0.7, -0.5 },
		{ 0.2, 0.9, -0.5 },
		{ 0.8, 0, 0.8 },
		{ -0.8, 0.3, 0.8 },
		{ 0.2, 0.4, 1 },
		{ -0.3, -0.2, 1 },
	})
	k:eyes({ iris = rgb(60, 130, 50), y = 0.04 })
	k:mouth("open", -0.17)
	k:cyl(dark(pot, 0.2), 0.86, 0.4, at(0, -0.72, 0))
	k:cyl(pot, 1.1, 0.24, at(0, -0.46, 0))
	k:cyl(pot, 0.94, 0.36, at(0, -0.68, 0))
	k:feet(dark(pot, 0.35), 0.24, -0.96)
end

-- Mirage : un petit génie sorti de sa lampe.
function Pets.mirage(k: Kit, c: Color3)
	local silk, sash = rgb(125, 80, 210), rgb(255, 215, 90)
	k.hover = 0.35
	k:head(1, 0.94, 0.9)
	k:body(0.72, 0.6, 0.56, at(0, -0.62, 0.04))
	k:oval(silk, 0.8, 0.36, 0.64, at(0, -0.5, 0.05))
	k:oval(sash, 0.68, 0.17, 0.6, at(0, -0.84, 0.04), METAL)
	k:wag(at(0, -0.82, 0.06, 180), 8, 2.5, function()
		k:tube(
			{ light(silk, 0.2), light(silk, 0.4), light(silk, 0.6) },
			{ 0.3, 0.25, 0.2, 0.15, 0.11, 0.07 },
			1.15,
			-130,
			at(0, 0, 0)
		)
	end)
	-- Turban, bijou et plume.
	k:oval(silk, 1.08, 0.46, 0.98, at(0, 0.38, 0.02))
	k:oval(light(silk, 0.2), 0.86, 0.38, 0.8, at(0.04, 0.58, 0.04, 0, 0, 8))
	k:oval(light(silk, 0.1), 0.5, 0.3, 0.5, at(0.02, 0.76, 0.05))
	k:oval(sash, 0.24, 0.28, 0.12, at(0, 0.42, -0.46, 12), METAL)
	k:oval(rgb(60, 230, 200), 0.14, 0.18, 0.12, at(0, 0.42, -0.5, 12), NEON)
	k:oval(WHITE, 0.16, 0.5, 0.06, at(0, 0.78, -0.3, 14))
	k:eyes({ iris = rgb(130, 70, 200), y = -0.02 })
	k:mouth("open", -0.24)
	k:sides(function(side)
		k:oval(c, 0.18, 0.5, 0.2, at(side * 0.44, -0.62, -0.16, 34, 0, side * -34))
		k:oval(sash, 0.2, 0.12, 0.22, at(side * 0.36, -0.7, -0.24, 34, 0, side * -34), METAL)
		k:ball(sash, 0.14, at(side * 0.52, -0.16, 0), METAL)
	end)
end

-- Retro TV : une vieille télé en bois qui sourit sur son écran.
function Pets.retrotele(k: Kit, c: Color3)
	local screen = rgb(110, 225, 255)
	k:box(c, 1.34, 1.08, 0.86, at(0, 0, 0))
	k:box(light(c, 0.2), 1.4, 0.1, 0.92, at(0, 0.52, 0))
	k:box(dark(c, 0.25), 1.4, 0.1, 0.92, at(0, -0.52, 0))
	k:box(dark(c, 0.3), 0.9, 0.7, 0.24, at(0, 0, 0.5))
	k:oval(INK, 1, 0.98, 0.2, at(0.13, 0, -0.42), { keep = true })
	k:oval(screen, 0.88, 0.86, 0.2, at(0.13, 0, -0.45), { neon = true, keep = true })
	k.skull = { cf = at(0.13, 0, 0), size = Vector3.new(0.88, 0.86, 1.1), box = true }
	k:sides(function(side)
		k:oval(INK, 0.15, 0.25, 0.05, at(0.13 + side * 0.19, 0.06, -0.545), { keep = true })
		k:ball(WHITE, 0.08, at(0.16 + side * 0.19, 0.12, -0.56), { neon = true, keep = true })
		k:oval(
			rgb(255, 120, 160),
			0.13,
			0.08,
			0.04,
			at(0.13 + side * 0.31, -0.1, -0.53),
			{ keep = true }
		)
		-- Antenne en V.
		k:oval(
			rgb(200, 205, 220),
			0.05,
			0.78,
			0.05,
			at(side * 0.24, 0.86, 0.05, 0, 0, -side * 32),
			METAL
		)
		k:ball(rgb(255, 80, 90), 0.15, at(side * 0.44, 1.18, 0.05), NEON)
	end)
	k:mouth("open", -0.12, 1)
	k:ball(dark(c, 0.3), 0.26, at(0, 0.56, 0.05))
	k:cyl(rgb(255, 200, 60), 0.2, 0.14, at(-0.52, 0.24, -0.44, 90), METAL)
	k:cyl(rgb(255, 120, 90), 0.2, 0.14, at(-0.52, -0.04, -0.44, 90), METAL)
	for i = 0, 2 do
		k:box(dark(c, 0.4), 0.2, 0.035, 0.04, at(-0.52, -0.25 - i * 0.08, -0.43))
	end
	k:sides(function(side)
		k:oval(c, 0.2, 0.44, 0.2, at(side * 0.76, -0.2, -0.06, 0, 0, side * 28))
		k:leg(if side == 1 then 0 else math.pi, function()
			k:oval(rgb(90, 65, 50), 0.16, 0.34, 0.16, at(side * 0.4, -0.7, 0, 0, 0, side * 10))
			k:oval(rgb(255, 235, 215), 0.32, 0.2, 0.44, at(side * 0.43, -0.88, -0.06))
		end)
	end)
end

-- Dune Fox : un fennec aux oreilles immenses, son foulard du désert au cou.
function Pets.renarddune(k: Kit, c: Color3)
	Species.fox(k, c, rgb(255, 246, 228), dark(c, 0.45), rgb(140, 80, 30), 0.98)
	k:bushyTail(c, rgb(255, 246, 228))
	k:scarf(rgb(40, 165, 175), GOLD, -0.44, 0.62, 0.1)
end

------------------------------------------------------------------------
-- Monde 5 : Red Canyon
------------------------------------------------------------------------

-- Rocky : un chiot de pierre, un peu endormi, avec une pousse sur la tête.
function Pets.rocaille(k: Kit, c: Color3)
	local shade, pale, moss = dark(c, 0.16), light(c, 0.35), rgb(120, 195, 90)
	k:box(c, 1, 0.84, 0.86, at(0, 0, 0), ROCK)
	k.skull = { cf = CFrame.new(), size = Vector3.new(1, 0.84, 0.86), box = true }
	k:sides(function(side)
		k:box(shade, 0.3, 0.36, 0.3, at(side * 0.42, 0.44, 0.04, 0, 0, -side * 18), ROCK)
		k:box(PINK, 0.16, 0.2, 0.04, at(side * 0.42, 0.45, -0.12, 0, 0, -side * 18))
	end)
	k:box(moss, 0.56, 0.12, 0.56, at(-0.04, 0.42, 0.02, 0, 12, 0))
	k:box(light(moss, 0.2), 0.3, 0.12, 0.3, at(0.06, 0.5, -0.02, 0, 40, 0))
	k:box(pale, 0.54, 0.34, 0.24, at(0, -0.2, -0.46), ROCK)
	k:box(INK, 0.2, 0.12, 0.08, at(0, -0.075, -0.6), { keep = true })
	k:oval(rgb(255, 125, 145), 0.14, 0.2, 0.05, at(0.05, -0.36, -0.57), { keep = true })
	k:eyes({ iris = rgb(255, 170, 80), y = 0.1, x = 0.28 })
	k:box(c, 0.84, 0.6, 0.94, at(0, -0.62, 0.5), ROCK)
	k:box(pale, 0.5, 0.4, 0.12, at(0, -0.64, 0.0), ROCK)
	k:box(shade, 0.52, 0.26, 0.5, at(0.08, -0.26, 0.62, 0, 24, 8), ROCK)
	k:box(moss, 0.46, 0.1, 0.44, at(-0.12, -0.3, 0.76, 0, 10, 0))
	k:sides(function(side)
		for i, z in { 0.18, 0.8 } do
			k:leg(if (side == 1) == (i == 1) then 0 else math.pi, function()
				k:box(
					shade,
					0.32,
					0.38,
					0.32,
					at(side * 0.28, -0.98, z + (if i == 1 then 0 else 0.04)),
					ROCK
				)
			end)
		end
		k:leaf(LEAF, 0.17, 0.34, at(0.04, 0.52, 0, 0, 0, -side * 42))
	end)
	k:box(shade, 0.2, 0.36, 0.2, at(0, -0.3, 1.04, 34), ROCK)
end

-- Lizardo : un lézard à crête orange, la langue dehors.
function Pets.lezardo(k: Kit, c: Color3)
	local crest = rgb(255, 150, 50)
	k:head(1.08, 0.78, 1)
	k:oval(light(c, 0.55), 0.84, 0.44, 0.86, at(0, -0.18, -0.09))
	k:eyes({
		kind = "big",
		iris = rgb(255, 180, 40),
		x = 0.32,
		y = 0.14,
		size = 1.05,
		cheeks = false,
	})
	k:sides(function(side)
		k:oval(dark(c, 0.5), 0.05, 0.04, 0.04, at(side * 0.08, -0.04, -0.505), { keep = true })
	end)
	k:mouth("grin", -0.16, 1.1)
	k:oval(rgb(255, 100, 130), 0.1, 0.05, 0.36, at(0.08, -0.2, -0.6, 14), { keep = true })
	k:quad({ belly = light(c, 0.55), paw = dark(c, 0.15), w = 0.66, h = 0.5, l = 1.1, y = -0.42 })
	k:wag(at(0, -0.44, 0.84, 88), 16, 3, function()
		k:tube({ c, dark(c, 0.14) }, { 0.2, 0.17, 0.14, 0.11, 0.08, 0.05 }, 1.25, -120, at(0, 0, 0))
	end)
	for i, p in
		{
			{ 0.4, -0.12, 0.3 },
			{ 0.38, 0.16, 0.34 },
			{ 0.16, 0.42, 0.3 },
			{ -0.1, 0.6, 0.26 },
			{ -0.18, 0.84, 0.22 },
		}
	do
		k:tri(
			crest,
			p[3],
			p[3],
			0.07,
			at(0, p[1] - 0.06, p[2], if i > 2 then 20 else 0) * CFrame.Angles(0, math.pi / 2, 0)
		)
	end
	k:spots(
		k.torso,
		dark(c, 0.22),
		0.16,
		{ { 1, 0.4, 0 }, { -1, 0.4, 0.2 }, { 1, 0.3, 0.6 }, { -1, 0.2, 0.7 } }
	)
end

-- Pharaoh : une momie en bandelettes sous sa coiffe d'or.
function Pets.pharaon(k: Kit, c: Color3)
	local cloth, blue = rgb(245, 232, 200), rgb(45, 90, 205)
	k:stand({ color = cloth, paw = dark(cloth, 0.12), w = 0.72 })
	k:head(0.98, 0.94, 0.9, cloth)
	for i, p in { { -0.52, 8 }, { -0.68, -7 }, { -0.84, 6 } } do
		k:cyl(dark(cloth, 0.22), 0.7 - math.abs(i - 2) * 0.03, 0.05, at(0, p[1], 0.05, 0, 0, p[2]))
	end
	k:oval(dark(cloth, 0.2), 0.99, 0.07, 0.92, at(0, -0.26, 0, 0, 0, 5))
	k:oval(dark(cloth, 0.75), 0.76, 0.34, 0.3, at(0, 0.03, -0.32), { keep = true })
	k:eyes({ iris = rgb(80, 190, 255), y = 0.03, size = 0.9, cheeks = false })
	k:mouth("open", -0.26, 0.75)
	Species.nemes(k, c, blue)
	-- Barbe et sceptre.
	k:oval(GOLD, 0.13, 0.32, 0.13, at(0, -0.5, -0.38, 12), METAL)
	k:tube(
		{ GOLD, blue },
		{ 0.05, 0.05, 0.05, 0.05, 0.05, 0.05 },
		0.95,
		0,
		at(0.5, -1.08, -0.18),
		METAL
	)
	k:tube(GOLD, { 0.05, 0.05, 0.05 }, 0.34, -170, at(0.5, -0.13, -0.18), METAL)
end

-- Canyon King : un tricératops rouge à la grande collerette, roi du canyon.
function Pets.roicanyon(k: Kit, c: Color3)
	local bone = rgb(255, 238, 205)
	k:quad({
		belly = rgb(255, 190, 120),
		paw = dark(c, 0.4),
		w = 0.92,
		h = 0.8,
		l = 1.14,
		leg = 0.3,
	})
	-- Collerette et ses pointes.
	k:oval(dark(c, 0.22), 1.6, 1.36, 0.3, at(0, 0.24, 0.24, 16))
	k:oval(rgb(255, 150, 70), 1.24, 1.04, 0.3, at(0, 0.24, 0.17, 16))
	for i = -3, 3 do
		k:group(at(0, 0.2, 0.26, 16, 0, i * 32), function()
			k:oval(bone, 0.17, 0.3, 0.13, at(0, 0.74, 0))
		end)
	end
	k:head(1, 0.86, 0.96)
	k:oval(light(c, 0.14), 0.62, 0.46, 0.5, at(0, -0.16, -0.4))
	k:beak(rgb(235, 200, 150), 0.36, 0.26, 0.36, -0.24)
	k:eyes({ kind = "angry", iris = rgb(255, 190, 40), x = 0.28, y = 0.07, cheeks = false })
	k:tube(bone, { 0.1, 0.075, 0.045 }, 0.32, 20, at(0, 0.02, -0.6, -40))
	k:sides(function(side)
		k:tube(
			bone,
			{ 0.12, 0.1, 0.075, 0.045 },
			0.66,
			40,
			at(side * 0.24, 0.3, -0.26, -48, 0, -side * 12)
		)
	end)
	k:wag(at(0, -0.5, 0.86, 100), 12, 3, function()
		k:tube(c, { 0.24, 0.19, 0.13, 0.07 }, 0.8, -50, at(0, 0, 0))
	end)
	k:spots(
		k.torso,
		dark(c, 0.25),
		0.26,
		{ { 0.9, 0.6, 0.1 }, { -0.9, 0.6, 0.2 }, { 0.7, 0.8, 0.8 }, { -0.7, 0.8, 0.8 } }
	)
	k:crown(at(0, 0.38, -0.02, -4), 0.46)
end

-- Rock Bison : un bison laineux à la bosse de pierre.
function Pets.bisonroc(k: Kit, c: Color3)
	local wool = dark(c, 0.4)
	k:quad({ paw = dark(c, 0.6), w = 0.86, h = 0.76, l = 1.12, leg = 0.24 })
	k:head(1.04, 0.92, 0.88)
	k:eyes({ iris = rgb(255, 170, 70), y = 0.02, x = 0.27 })
	k:snout(light(c, 0.4), 0.54, 0.34, 0.38, -0.2)
	for i, p in
		{ { 0, 0.36, -0.24 }, { -0.24, 0.34, -0.12 }, { 0.24, 0.34, -0.12 }, { 0, 0.4, 0.08 } }
	do
		k:ball(if i % 2 == 0 then wool else dark(c, 0.3), 0.4, at(p[1], p[2], p[3]))
	end
	k:sides(function(side)
		k:oval(wool, 0.46, 0.56, 0.62, at(side * 0.36, -0.42, 0.28))
		k:tube(
			rgb(255, 238, 205),
			{ 0.12, 0.1, 0.08, 0.045 },
			0.6,
			-110,
			at(side * 0.42, 0.24, 0, 0, side * 90, 0) * CFrame.Angles(math.rad(84), 0, 0)
		)
	end)
	k:oval(wool, 0.24, 0.4, 0.22, at(0, -0.54, -0.28))
	for i, p in
		{
			{ 0, 0.02, 0.42, 0.62 },
			{ 0.26, -0.12, 0.66, 0.42 },
			{ -0.26, -0.1, 0.62, 0.46 },
			{ 0.02, -0.12, 0.88, 0.4 },
		}
	do
		k:box(
			if i % 2 == 0 then rgb(150, 140, 140) else rgb(180, 170, 165),
			p[4],
			p[4] * 0.86,
			p[4],
			at(p[1], p[2], p[3], i * 14, i * 32, i * 9),
			ROCK
		)
	end
	k:thinTail(c, wool, 0.2, -30)
end

-- Mesa Hawk : un faucon aux ailes rousses, prêt à plonger.
function Pets.fauconmesa(k: Kit, c: Color3)
	Species.bird(k, c, {
		belly = CREAM,
		tip = dark(c, 0.5),
		beak = rgb(255, 195, 50),
		iris = rgb(255, 190, 40),
		crest = { dark(c, 0.3), dark(c, 0.45), dark(c, 0.3) },
		tail = { dark(c, 0.3), dark(c, 0.15) },
		wings = 1.3,
		eyes = "angry",
	})
	k:sides(function(side)
		k:oval(CREAM, 0.34, 0.24, 0.26, at(side * 0.2, -0.22, -0.26))
	end)
	k:spots(k.torso, dark(c, 0.3), 0.11, {
		{ 0.3, 0.2, -1 },
		{ -0.3, 0.2, -1 },
		{ 0, -0.1, -1 },
		{ 0.3, -0.4, -1 },
		{ -0.3, -0.4, -1 },
	})
end

------------------------------------------------------------------------
-- Monde 6 : Snowy Peaks
------------------------------------------------------------------------

local function snowflake(k: Kit, color: Color3, size: number, cf: CFrame)
	for i = 0, 2 do
		k:oval(
			color,
			size * 0.13,
			size,
			size * 0.13,
			cf * CFrame.Angles(0, 0, math.rad(i * 60)),
			NEON
		)
	end
	k:ball(WHITE, size * 0.28, cf, NEON)
end

-- Flake : un bonhomme de neige avec son bonnet et sa carotte.
function Pets.flocon(k: Kit, c: Color3)
	local red = rgb(235, 60, 75)
	k:oval(c, 1.14, 0.9, 1.06, at(0, -0.74, 0.02))
	k:head(1, 0.94, 0.92)
	k:eyes({ iris = rgb(90, 170, 255) })
	k:tube(
		rgb(255, 145, 45),
		{ 0.09, 0.07, 0.045 },
		0.36,
		0,
		at(0, -0.09, -0.42, -90),
		{ keep = true }
	)
	k:mouth("smile", -0.25, 1.1)
	k:scarf(red, WHITE, -0.4, 0.78, 0)
	for i = 0, 1 do
		k:ball(INK, 0.12, at(-0.1, -0.68 - i * 0.24, -0.5 - i * 0.02))
	end
	-- Bonnet rayé et son pompon.
	k:oval(red, 0.98, 0.62, 0.92, at(0, 0.36, 0.05))
	k:oval(WHITE, 1.04, 0.22, 0.98, at(0, 0.27, 0.03, 4))
	k:ball(WHITE, 0.3, at(0, 0.74, 0.07))
	k:sides(function(side)
		k:swinging(at(side * 0.5, -0.62, 0), 12, 3, side, function()
			k:oval(BARK, 0.07, 0.5, 0.07, at(side * 0.18, 0.12, 0, 0, 0, -side * 56))
			k:oval(BARK, 0.05, 0.2, 0.05, at(side * 0.32, 0.28, 0, 0, 0, side * 6))
		end)
	end)
	k:feet(WHITE, 0.28, -1.16, 1.1)
	snowflake(k, rgb(120, 205, 255), 0.36, at(-0.28, 0.42, -0.44, 12, 20, 0))
end

-- Penguo : un pingouin en écharpe.
function Pets.pingou(k: Kit, c: Color3)
	Species.penguin(k, c, WHITE, rgb(80, 140, 230), rgb(255, 165, 40))
	k:oval(rgb(240, 70, 80), 1.32, 0.26, 1.2, at(0, -0.2, 0))
	k:oval(rgb(240, 70, 80), 0.24, 0.42, 0.1, at(0.26, -0.44, -0.58, -8, 0, 6))
	k:oval(WHITE, 0.25, 0.09, 0.11, at(0.27, -0.54, -0.6, -8, 0, 6))
	k:sides(function(side)
		k:oval(dark(c, 0.15), 0.1, 0.26, 0.08, at(side * 0.06, 0.72, 0.02, 20, 0, -side * 30))
	end)
end

-- Yetoo : un jeune yéti à la bouille bleue, tout en fourrure.
function Pets.yetou(k: Kit, c: Color3)
	local face = rgb(135, 200, 250)
	k:stand({ belly = rgb(205, 230, 250), paw = face, w = 0.86, h = 0.76 })
	k:head(1.14, 1.02, 0.96)
	k:oval(face, 0.86, 0.68, 0.36, at(0, -0.06, -0.35))
	k:group(at(0, 0, -0.03), function()
		k:eyes({ iris = rgb(40, 100, 200), y = 0, x = 0.22, lid = face })
		k:mouth("fangs", -0.22, 1.15)
	end)
	for i, p in { { 0, 0.5, -0.12 }, { -0.2, 0.44, -0.12 }, { 0.2, 0.44, -0.12 }, { 0, 0.44, 0.2 } } do
		k:oval(if i == 1 then WHITE else c, 0.32, 0.36, 0.3, at(p[1], p[2], p[3], 0, 0, -p[1] * 90))
	end
	k:horns(rgb(100, 150, 215), 0.38, 0.32, 0.42, 0.1, 40, 40)
	k:sides(function(side)
		k:oval(c, 0.36, 0.42, 0.36, at(side * 0.46, -0.52, 0.04))
		k:ball(face, 0.25, at(side * 0.58, -0.86, -0.08))
	end)
end

-- Frost Mask : le masque du démon des glaces.
function Pets.masquegivre(k: Kit, c: Color3)
	Species.mask(k, c, rgb(150, 240, 255), { rgb(235, 250, 255), rgb(170, 225, 255) })
	for i = -2, 2 do
		k:crystal(
			ICE,
			0.2,
			0.66 - math.abs(i) * 0.12,
			at(i * 0.2, 0.52 - math.abs(i) * 0.05, 0.06, 0, 0, -i * 14)
		)
	end
	k:sides(function(side)
		k:crystal(ICE, 0.16, 0.42, at(side * 0.52, -0.42, 0, 0, 0, side * 150))
	end)
end

-- Fluffy Yeti : le gros nounours des neiges, avec ses cache-oreilles et sa glace.
function Pets.yetiou(k: Kit, c: Color3)
	local face, pink = rgb(170, 215, 255), rgb(255, 120, 170)
	k:head(1.44, 1.5, 1.2)
	k:oval(face, 0.96, 0.62, 0.4, at(0, 0.14, -0.44))
	-- Fourrure en mèches, trois étages.
	for row, y in { -0.02, -0.32, -0.58 } do
		for i = 0, 6 do
			local a = (i + (row % 2) * 0.5) / 7 * math.pi * 2
			k:oval(
				if (i + row) % 2 == 0 then WHITE else c,
				0.44,
				0.5,
				0.36,
				at(math.sin(a) * 0.6, y, math.cos(a) * 0.48, 0, math.deg(a), 0)
			)
		end
	end
	k:group(at(0, 0, -0.07), function()
		k:eyes({ iris = rgb(60, 120, 220), y = 0.19, x = 0.22, size = 1.05, lid = face })
		k:mouth("open", -0.03, 1.1)
	end)
	k:oval(WHITE, 0.5, 0.36, 0.4, at(0, 0.56, -0.36, 0, 0, 14))
	k:oval(c, 0.4, 0.34, 0.4, at(-0.24, 0.6, -0.2, 0, 0, 30))
	-- Cache-oreilles.
	for i = -3, 3 do
		local a = math.rad(i * 25)
		k:oval(
			rgb(90, 130, 210),
			0.42,
			0.1,
			0.16,
			at(math.sin(a) * 0.76, math.cos(a) * 0.8, 0.02, 0, 0, -i * 25)
		)
	end
	k:sides(function(side)
		k:oval(pink, 0.26, 0.5, 0.5, at(side * 0.72, 0.16, 0.02))
	end)
	-- La glace à l'eau dans la main.
	k:oval(face, 0.32, 0.28, 0.34, at(0.6, -0.24, -0.46))
	k:oval(rgb(240, 205, 150), 0.07, 0.3, 0.05, at(0.6, -0.1, -0.58))
	k:oval(rgb(120, 225, 255), 0.26, 0.5, 0.17, at(0.6, 0.22, -0.58), { shine = 0.15 })
	k:oval(pink, 0.25, 0.24, 0.18, at(0.6, 0.36, -0.58), { shine = 0.15 })
	k:feet(face, 0.34, -0.84, 1.35, -0.1)
end

-- Frostbun : un lapin de givre aux oreilles de cristal.
function Pets.givrelapin(k: Kit, c: Color3)
	Species.bunny(k, c, WHITE, rgb(80, 170, 255), rgb(130, 210, 255))
	k:sides(function(side)
		k:crystal(ICE, 0.17, 0.34, at(side * 0.33, 1, 0.15, 8, 0, -side * 10))
	end)
	snowflake(k, rgb(120, 215, 255), 0.32, k:front(k.skull, 0, 0.27) * at(0, 0, -0.04))
	k:collar(rgb(80, 160, 240), WHITE)
	for i, p in { { 0, -0.2, 0.5 }, { 0.2, -0.26, 0.66 }, { -0.2, -0.26, 0.4 } } do
		k:crystal(ICE, 0.14, 0.3, at(p[1], p[2] - 0.04, p[3], 12 * i, 0, -p[1] * 100))
	end
end

------------------------------------------------------------------------
-- Monde 7 : Glacier
------------------------------------------------------------------------

-- Icy : un glaçon souriant, coiffé de neige.
function Pets.glacon(k: Kit, c: Color3)
	k:box(light(c, 0.45), 0.8, 0.76, 0.7, at(0, 0, 0))
	k:box(c, 1.22, 1.14, 1.08, at(0, 0, 0), GLASS)
	k.skull = { cf = CFrame.new(), size = Vector3.new(1.22, 1.14, 1.08), box = true }
	k:eyes({ iris = rgb(60, 150, 240), x = 0.27, size = 1.2 })
	k:mouth("open", -0.2, 1.3)
	for i, p in
		{
			{ 0, 0.6, 0, 1.0 },
			{ -0.4, 0.54, -0.3, 0.52 },
			{ 0.42, 0.54, 0.22, 0.56 },
			{ 0.36, 0.52, -0.36, 0.44 },
			{ -0.4, 0.54, 0.32, 0.5 },
		}
	do
		k:oval(
			if i % 2 == 0 then WHITE else rgb(240, 248, 255),
			p[4],
			0.32,
			p[4],
			at(p[1], p[2], p[3])
		)
	end
	k:sides(function(side)
		k:oval(WHITE, 0.15, 0.36, 0.1, at(side * 0.42, 0.42, -0.53))
		k:oval(c, 0.22, 0.42, 0.22, at(side * 0.7, -0.2, -0.04, 0, 0, side * 28))
	end)
	k:feet(dark(c, 0.2), 0.3, -0.64, 1.25)
end

-- Walrusy : un morse moustachu, deux longues défenses.
function Pets.morsou(k: Kit, c: Color3)
	local cream = rgb(240, 215, 190)
	k:body(1.06, 0.96, 1.06, at(0, -0.62, 0.3))
	k:oval(light(c, 0.25), 0.78, 0.7, 0.6, at(0, -0.6, -0.04))
	k:head(1.06, 0.94, 0.92)
	k:eyes({ iris = rgb(110, 70, 50), y = 0.13, x = 0.26, size = 0.9 })
	k:sides(function(side)
		k:oval(
			WHITE,
			0.13,
			0.62,
			0.13,
			at(side * 0.15, -0.56, -0.5, -6, 0, side * 4),
			{ keep = true }
		)
		k:oval(cream, 0.42, 0.34, 0.34, at(side * 0.17, -0.18, -0.46))
		for i, p in { { 0.1, -0.12 }, { 0.22, -0.13 }, { 0.17, -0.22 } } do
			k:ball(
				dark(cream, 0.6),
				0.045,
				at(side * p[1], p[2], -0.62 + (if i == 2 then 0.03 else 0)),
				{ keep = true }
			)
		end
		k:leg(if side == 1 then 0 else math.pi, function()
			k:oval(
				dark(c, 0.2),
				0.52,
				0.16,
				0.36,
				at(side * 0.56, -1.0, -0.14, 0, side * 26, -side * 10)
			)
		end)
	end)
	k:oval(INK, 0.19, 0.12, 0.12, at(0, -0.04, -0.58), { keep = true })
	k:fluke(dark(c, 0.2), 0.76, at(0, -0.92, 0.72), true)
end

-- Aurora : un renard des neiges dont les trois queues sont des aurores boréales.
function Pets.aurore(k: Kit, c: Color3)
	local snow = rgb(240, 255, 252)
	Species.fox(k, snow, WHITE, light(c, 0.2), rgb(30, 190, 160))
	for i, colors in
		{
			{ rgb(60, 235, 170), rgb(120, 255, 210) },
			{ rgb(70, 190, 255), rgb(140, 230, 255) },
			{ rgb(180, 110, 255), rgb(220, 170, 255) },
		}
	do
		k:wag(at((i - 2) * 0.1, -0.4, 0.74, 52, 0, -(i - 2) * 34), 12, 2 + i * 0.4, function()
			k:tube(
				colors,
				{ 0.1, 0.17, 0.22, 0.21, 0.15, 0.08 },
				1.25,
				-70,
				at(0, 0, 0),
				{ neon = true, alpha = 0.12 }
			)
		end)
	end
	k:oval(c, 0.13, 0.22, 0.06, k:front(k.skull, 0, 0.26), NEON)
	k:sides(function(side)
		k:oval(c, 0.09, 0.15, 0.05, k:front(k.skull, side * 0.15, 0.27), NEON)
	end)
end

-- Phantom Lord : un fantôme couronné, sa cape et sa lanterne.
function Pets.seigneurfantome(k: Kit, c: Color3)
	Species.ghost(k, c, { alpha = 0.18 })
	local royal = rgb(75, 45, 130)
	k:sides(function(side)
		k:oval(
			INK,
			0.28,
			0.38,
			0.08,
			k:front(k.skull, side * 0.23, 0.06) * at(0, 0, 0, 0, 0, side * 12),
			{ keep = true }
		)
		k:oval(
			rgb(60, 255, 200),
			0.17,
			0.24,
			0.1,
			k:front(k.skull, side * 0.23, 0.05) * at(0, 0, 0, 0, 0, side * 12),
			{ neon = true, keep = true }
		)
	end)
	k:oval(INK, 0.28, 0.2, 0.08, k:front(k.skull, 0, -0.24), { keep = true })
	-- Cape à haut col.
	k:oval(royal, 1.24, 1.3, 0.4, at(0, -0.62, 0.42, -8))
	k:oval(dark(royal, 0.3), 1.0, 0.36, 0.4, at(0, -1.16, 0.5))
	k:sides(function(side)
		k:oval(royal, 0.4, 0.66, 0.16, at(side * 0.46, -0.2, 0.36, 0, side * -30, -side * 26))
	end)
	k:oval(GOLD, 0.24, 0.24, 0.12, at(0, -0.46, -0.46), METAL)
	k:ball(rgb(60, 255, 200), 0.14, at(0, -0.46, -0.52), NEON)
	k:crown(at(0, 0.5, 0), 0.62, rgb(60, 255, 200))
	-- Lanterne.
	k:swinging(at(-0.72, -0.44, -0.2), 12, 2.5, 0, function()
		k:oval(GOLD, 0.05, 0.24, 0.05, at(0, -0.08, 0), METAL)
		k:cyl(GOLD, 0.26, 0.07, at(0, -0.2, 0), METAL)
		k:oval(rgb(90, 255, 210), 0.24, 0.3, 0.24, at(0, -0.36, 0), NEON)
		k:cyl(GOLD, 0.26, 0.07, at(0, -0.52, 0), METAL)
	end)
end

-- Ice Penguin : un pingouin de glace, sa couronne de cristal et son nœud papillon.
function Pets.pinglace(k: Kit, c: Color3)
	Species.penguin(
		k,
		c,
		rgb(235, 250, 255),
		rgb(60, 140, 230),
		rgb(255, 190, 80),
		{ shine = 0.22 }
	)
	for i = -2, 2 do
		k:crystal(
			ICE,
			0.19,
			0.6 - math.abs(i) * 0.12,
			at(i * 0.17, 0.58 - math.abs(i) * 0.05, 0, 0, 0, -i * 13)
		)
	end
	k:sides(function(side)
		k:oval(rgb(255, 90, 130), 0.28, 0.22, 0.13, at(side * 0.14, -0.2, -0.55, 0, 0, side * 18))
		k:crystal(ICE, 0.14, 0.32, at(side * 0.5, 0.2, 0.3, 24, 0, -side * 50))
	end)
	k:ball(rgb(200, 50, 95), 0.13, at(0, -0.2, -0.6))
	k:box(rgb(170, 230, 255), 1.24, 0.24, 1.2, at(0, -0.86, 0), GLASS)
end

-- Glacier Seal : un bébé phoque sur son morceau de banquise.
function Pets.phoqueglace(k: Kit, c: Color3)
	local cream = light(c, 0.65)
	k:body(0.98, 0.84, 1.44, at(0, -0.36, 0.66, 8))
	k:oval(cream, 0.8, 0.6, 0.9, at(0, -0.42, 0.24, 8))
	k:head(1.06, 0.96, 0.94)
	k:eyes({ iris = rgb(70, 110, 170), y = 0.05, size = 1.15 })
	k:puffs(cream, INK, -0.16, 1.2)
	k:whiskers(rgb(90, 110, 140))
	k:sides(function(side)
		k:leg(if side == 1 then 0 else math.pi, function()
			k:oval(
				dark(c, 0.14),
				0.56,
				0.14,
				0.32,
				at(side * 0.56, -0.66, 0.24, 0, side * 24, -side * 14)
			)
		end)
	end)
	k:fluke(dark(c, 0.14), 0.74, at(0, -0.4, 1.28, -16), true)
	k:spots(
		k.torso,
		dark(c, 0.16),
		0.2,
		{ { 0.7, 0.9, 0.2 }, { -0.6, 1, 0.4 }, { 0.3, 1, 0.7 }, { -0.9, 0.5, 0 } }
	)
	k:oval(WHITE, 0.5, 0.24, 0.46, at(0.04, 0.46, 0, 0, 0, -6))
	k:box(rgb(215, 243, 255), 1.5, 0.2, 1.9, at(0, -0.82, 0.5))
	k:box(rgb(150, 215, 250), 1.62, 0.17, 2.02, at(0, -0.97, 0.5))
end

return Pets
