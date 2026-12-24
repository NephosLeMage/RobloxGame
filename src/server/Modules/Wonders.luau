--!strict
-- La grande construction de chaque monde (demande de Nephos du 24/12 : « à part dans le niveau
-- des sables, les pyramides doivent être différentes et être en raccord avec chaque biome »).
-- Il n'y a plus qu'une pyramide, dans le désert (Monuments). Ici : la ferme de la prairie, la
-- cabane dans l'arbre, le phare, le chalet, la hutte de sorcière, la géode, la forge,
-- l'observatoire, l'épave, le château de nuages, la salle d'arcade et la fusée. Les temples
-- (Red Canyon, ruines, jungle) sont dans Temples.
--
-- Tout est en Parts (shared/Sculpt), dessins originaux. L'avant regarde -Z ; Landmarks choisit
-- la place et tourne la construction vers la route.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local Wonders = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD, BULB = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD, Sculpt.BULB
local NEON, METAL = Sculpt.NEON, Sculpt.METAL
local HARD: Look = { solid = true }
local SOFT: Look = { solid = false }
local STONE: Look = { mat = Enum.Material.Slate, solid = true }
local WOOD: Look = { mat = Enum.Material.Wood, solid = true }
local PLANK: Look = { mat = Enum.Material.WoodPlanks, solid = true }

------------------------------------------------------------------------
-- Morceaux de maison
------------------------------------------------------------------------

-- Toit à deux pentes, pignon vers -Z. cf = milieu du bas ; w x d = la maison, h = hauteur.
local function roof(k: Kit, cf: CFrame, w: number, h: number, d: number, tile: Color3, trim: Color3)
	local half = w / 2
	local angle = math.deg(math.atan2(h, half))
	local length = math.sqrt(half * half + h * h) + 1.8
	k:group(cf, function()
		for _, side in { -1, 1 } do
			local slab = at(side * half / 2, h / 2, 0, 0, 0, -side * angle) * at(side * 0.7, 0.5, 0)
			k:box(tile, length, 1.1, d, slab, HARD)
			for i = -1, 1 do
				k:box(
					dark(tile, 0.16),
					0.6,
					1.4,
					d + 0.2,
					slab * at(i * length * 0.3, 0.04, 0),
					SOFT
				)
			end
			for _, z in { -1, 1 } do
				k:box(trim, length + 0.3, 1.6, 0.7, slab * at(0, 0, z * (d / 2 + 0.1)), SOFT)
			end
		end
		k:box(trim, 1.7, 1.7, d + 1.4, at(0, h + 1, 0, 0, 0, 45), SOFT)
	end)
end

-- Fenêtre allumée à croisillons, tournée vers -Z.
local function window(k: Kit, cf: CFrame, w: number, h: number, frame: Color3, glow: Color3?)
	k:box(frame, w + 0.9, h + 0.9, 0.5, cf, SOFT)
	k:box(glow or BULB, w, h, 0.7, cf, NEON)
	k:box(frame, 0.3, h, 0.9, cf, SOFT)
	k:box(frame, w, 0.3, 0.94, cf, SOFT)
	k:box(light(frame, 0.2), w + 1.5, 0.5, 1, cf * at(0, -h / 2 - 0.6, 0), SOFT)
end

-- Porte en planches avec son cadre et sa poignée, posée au sol en cf.
local function door(k: Kit, cf: CFrame, w: number, h: number, color: Color3, frame: Color3)
	k:box(frame, w + 1.4, h + 0.7, 0.6, cf * at(0, h / 2 + 0.35, 0), SOFT)
	k:box(color, w, h, 1, cf * at(0, h / 2, 0), SOFT)
	for i = -1, 1, 2 do
		k:box(dark(color, 0.2), 0.24, h - 0.5, 1.1, cf * at(i * w / 6, h / 2, 0), SOFT)
	end
	k:ball(GOLD, 0.6, cf * at(w * 0.34, h * 0.45, -0.65), METAL)
end

local function lantern(k: Kit, cf: CFrame, color: Color3, range: number?)
	k:box(INK, 1.3, 0.4, 1.3, cf * at(0, 0.95, 0), SOFT)
	local bulb = k:box(color, 1, 1.5, 1, cf, NEON)
	k:box(INK, 1.2, 0.3, 1.2, cf * at(0, -0.9, 0), SOFT)
	if range then
		Build.light(bulb, color, range, 1.1)
	end
end

local function smoke(k: Kit, cf: CFrame, color: Color3)
	local holder = k:box(color, 1, 1, 1, cf, { alpha = 1, solid = false, shadow = false })
	Build.particles(holder, color, {
		Rate = 4,
		Speed = NumberRange.new(2, 3),
		Lifetime = NumberRange.new(3, 4),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 3.4),
		}),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(12, 12),
	})
end

------------------------------------------------------------------------
-- Monde 1, prairie : la ferme (grange rouge, silo, foin et enclos)
------------------------------------------------------------------------

local function farm(k: Kit)
	local red, cream = rgb(214, 66, 60), rgb(255, 244, 222)
	local straw = rgb(250, 206, 92)
	k:box(rgb(176, 172, 180), 25, 1.6, 21, at(0, 0.6, 0), STONE)
	k:box(red, 23, 12, 19, at(0, 7, 0), PLANK)
	-- Toit de grange à quatre pans : une base large et un pignon.
	k:tri(red, 21, 8, 18.9, at(0, 13, 0), PLANK)
	roof(k, at(0, 13, 0), 23, 8.6, 22, rgb(104, 112, 138), cream)
	for _, x in { -11.6, 11.6 } do
		for _, z in { -9.6, 9.6 } do
			k:box(cream, 1.4, 12.2, 1.4, at(x, 7, z), HARD)
		end
	end
	-- Grande porte à croix blanche et porte du grenier.
	k:box(cream, 11, 10, 0.6, at(0, 6.4, -9.6), SOFT)
	for _, side in { -1, 1 } do
		k:box(dark(red, 0.12), 4.8, 9, 0.9, at(side * 2.5, 6, -9.7), SOFT)
		for _, turn in { -1, 1 } do
			k:box(
				cream,
				0.7,
				9.4,
				1.06 + turn * 0.04,
				at(side * 2.5, 6, -9.7, 0, 0, turn * 26),
				SOFT
			)
		end
	end
	k:box(cream, 5, 5, 0.6, at(0, 16, -9.6), SOFT)
	k:box(rgb(70, 44, 48), 4, 4, 0.9, at(0, 16, -9.7), SOFT)
	k:oval(straw, 3.6, 2.2, 1.6, at(0, 14.9, -10), SOFT)
	k:box(dark(cream, 0.4), 0.6, 0.6, 4, at(0, 19.6, -11.6), SOFT)
	-- Silo à dôme.
	k:cyl(rgb(206, 212, 226), 8, 20, at(17, 10, 3), METAL)
	for _, y in { 4, 9, 14 } do
		k:cyl(rgb(168, 176, 198), 8.3, 0.7, at(17, y, 3), METAL)
	end
	k:oval(red, 7.9, 7.6, 7.9, at(17, 20, 3), HARD)
	k:cyl(red, 8.5, 0.8, at(17, 20, 3), HARD)
	k:ball(GOLD, 1.2, at(17, 23.8, 3), METAL)
	-- Bottes de foin, enclos et citrouilles.
	for i, spot in { { -9, 0 }, { -13.6, 1 }, { -11.2, 3.4 } } do
		k:disc(straw, 4.2, 4, at(spot[1], if i == 3 then 5.5 else 2.1, -14, 0, 24, 0), HARD)
		k:disc(
			dark(straw, 0.16),
			2.4,
			4.2,
			at(spot[1], if i == 3 then 5.5 else 2.1, -14, 0, 24, 0),
			SOFT
		)
	end
	for i = 0, 3 do
		k:box(cream, 0.8, 4, 0.8, at(9 + i * 4, 2, -15), HARD)
	end
	for _, y in { 1.6, 3 } do
		k:box(cream, 13, 0.6, 0.4, at(15, y, -15), HARD)
	end
	for i = 0, 2 do
		local size = 2.8 - i * 0.5
		k:oval(
			rgb(255, 144, 46),
			size,
			size * 0.8,
			size,
			at(12 + i * 3.1, size * 0.36, -12.4),
			HARD
		)
		k:cyl(rgb(92, 150, 70), 0.4, 0.8, at(12 + i * 3.1, size * 0.8, -12.4, 10, 0, 0), SOFT)
	end
	-- Girouette en forme de poule.
	k:cyl(INK, 0.4, 3, at(0, 23.4, 0), SOFT)
	k:oval(GOLD, 0.6, 1.8, 2.6, at(0, 25.4, 0), METAL)
	k:oval(GOLD, 0.5, 1.5, 1, at(0, 26.4, -1.1), METAL)
	k:tri(red, 0.7, 0.8, 0.5, at(0, 27, -1.1, 0, 90, 0), SOFT)
end

------------------------------------------------------------------------
-- Monde 2, forêt : la cabane dans l'arbre, avec un escalier en colimaçon
------------------------------------------------------------------------

local function treehouse(k: Kit)
	local bark = rgb(128, 84, 56)
	local plank, trim = rgb(206, 146, 88), rgb(120, 76, 50)
	local leaf = rgb(66, 156, 76)
	-- Tronc et racines (derrière la cabane).
	k:cyl(bark, 9, 34, at(0, 16, 6), WOOD)
	around(6, 5, 1.4, function(cf, i)
		k:oval(
			if i % 2 == 0 then bark else light(bark, 0.08),
			4.4,
			6,
			7,
			at(0, 0, 6) * cf * at(0, 0, 0, 24, 0, 0),
			HARD
		)
	end, 15)
	-- Escalier en colimaçon : 17 marches autour de la plateforme, on peut monter.
	for i = 0, 16 do
		local step = at(0, 1.1 + i * 0.92, 0, 0, 274 - i * 11.5, 0) * at(0, 0, -15.2)
		k:box(if i % 2 == 0 then plank else light(plank, 0.1), 3.5, 0.7, 4.6, step, PLANK)
		if i % 4 == 2 then
			local h = 1.1 + i * 0.92
			k:box(trim, 0.7, h, 0.7, step * at(0, -h / 2, -1.6), HARD)
		end
	end
	-- Plateforme ronde, barrière (ouverte en haut de l'escalier).
	k:cyl(plank, 25, 1.2, at(0, 16, 0), PLANK)
	k:cyl(trim, 26, 0.7, at(0, 15.7, 0), WOOD)
	around(5, 8.4, 11.2, function(cf)
		k:box(trim, 1.2, 10, 1.2, cf * at(0, 0, 1.6, -42, 0, 0), WOOD)
	end)
	around(12, 12, 18.2, function(cf, i)
		if i ~= 3 then
			k:box(trim, 0.7, 3.4, 0.7, cf, HARD)
			k:box(light(plank, 0.14), 6.4, 0.5, 0.5, cf * at(0, 1.4, 0), HARD)
		end
	end)
	-- Cabane.
	k:group(at(0.4, 16.6, -1.6), function()
		k:box(plank, 13, 8, 10, at(0, 4, -0.5), PLANK)
		for _, x in { -6.6, 6.6 } do
			k:box(trim, 1.1, 8.2, 1.1, at(x, 4, -5.6), WOOD)
		end
		k:tri(light(plank, 0.1), 12, 6, 9.9, at(0, 8, -0.5), PLANK)
		roof(k, at(0, 8, -1), 13.6, 6.8, 11.4, rgb(98, 176, 84), trim)
		door(k, at(-2.6, 0, -5.6), 3.2, 5.4, rgb(224, 86, 74), trim)
		window(k, at(3, 4.4, -5.6), 3, 3, trim)
		window(k, at(6.6, 4.4, 1, 0, -90, 0), 3.4, 3, trim)
		k:disc(BULB, 2, 0.8, at(0, 11, -5.5), NEON)
		k:disc(trim, 2.8, 0.6, at(0, 11, -5.5), SOFT)
		lantern(k, at(0.4, 5.6, -6.4), BULB, 26)
	end)
	-- Feuillage au-dessus et sur les côtés.
	for i, spot in
		{
			{ 0, 41, 1, 25, 14 },
			{ -11, 36, 4, 17, 11 },
			{ 11, 37, 5, 17, 11 },
			{ 1, 36, 12, 18, 12 },
			{ -4, 48, 2, 15, 9 },
			{ 6, 45.5, -3, 13, 8 },
		}
	do
		k:oval(
			if i % 2 == 0 then light(leaf, 0.1) else leaf,
			spot[4],
			spot[5],
			spot[4] * 0.94,
			at(spot[1], spot[2], spot[3]),
			SOFT
		)
	end
	for i, spot in { { -7, 33, -4 }, { 9, 34, -3 }, { -2, 47, -5 }, { 4, 40, -11.4 } } do
		k:ball(
			if i % 2 == 0 then rgb(255, 214, 80) else rgb(255, 104, 96),
			1.8,
			at(spot[1], spot[2], spot[3]),
			SOFT
		)
	end
	-- Balançoire et panier.
	for _, x in { -11.6, -8.8 } do
		k:cyl(rgb(236, 214, 160), 0.24, 11, at(x, 9.8, -4), SOFT)
	end
	k:box(plank, 4, 0.5, 1.8, at(-10.2, 4.2, -4), PLANK)
end

------------------------------------------------------------------------
-- Monde 3, plage : le phare et sa barque
------------------------------------------------------------------------

local function lighthouse(k: Kit)
	local red, white = rgb(232, 74, 72), rgb(255, 250, 242)
	local rock = rgb(160, 156, 172)
	for i, spot in
		{
			{ 0, 0, 22, 6 },
			{ -9, -4, 11, 5 },
			{ 9, 3, 12, 5.4 },
			{ 4, -9, 9, 3.6 },
			{ -6, 8, 11, 4.6 },
		}
	do
		k:oval(
			if i % 2 == 0 then light(rock, 0.1) else rock,
			spot[3],
			spot[4],
			spot[3] * 0.9,
			at(spot[1], 0.6, spot[2]),
			STONE
		)
	end
	-- Tour : sept anneaux rouges et blancs, de plus en plus fins.
	for i = 0, 6 do
		k:cyl(if i % 2 == 0 then white else red, 13 - i * 0.8, 5.04, at(0, 5 + i * 5, 0), HARD)
	end
	door(k, at(0, 2.8, -6.5), 3.4, 5.6, rgb(60, 130, 200), white)
	for _, spot in { { 14, -5.6 }, { 24, -4.8 } } do
		window(k, at(0, spot[1], spot[2]), 2, 2.6, rgb(80, 96, 140))
	end
	-- Balcon.
	k:cyl(rgb(70, 78, 112), 12.6, 1, at(0, 37.9, 0), HARD)
	around(8, 5.8, 39.8, function(cf)
		k:cyl(white, 0.4, 3, cf, SOFT)
		k:box(white, 4.8, 0.4, 0.4, cf * at(0, 1.4, 0), SOFT)
	end)
	-- Lanterne : verre, lumière et deux faisceaux qui tournent.
	k:cyl(rgb(196, 236, 255), 7, 5.6, at(0, 41.2, 0), { glass = true, alpha = 0.55, solid = false })
	around(4, 3.5, 41.2, function(cf)
		k:box(rgb(70, 78, 112), 0.5, 5.6, 0.5, cf, SOFT)
	end, 45)
	local model = k.parent :: Model
	local beam = Sculpt.model("Faisceau", model)
	k:into(beam, function()
		local bulb = k:ball(rgb(255, 236, 150), 3, at(0, 41, 0), NEON)
		beam.PrimaryPart = bulb
		Build.light(bulb, rgb(255, 230, 160), 40, 1.4)
		for _, side in { 0, 180 } do
			for i = 0, 2 do
				k:disc(
					rgb(255, 240, 170),
					2.6 + i * 1.7,
					8,
					at(0, 41, 0, 0, side, 0) * at(0, 0, -7.6 - i * 7.9),
					{ neon = true, alpha = 0.72 + i * 0.08 }
				)
			end
		end
	end)
	Build.spin(beam, 0.5)
	k:cone(red, 9.4, 5.4, at(0, 44, 0), 8, HARD)
	k:ball(GOLD, 1.4, at(0, 49.8, 0), METAL)
	-- Petite maison du gardien.
	k:group(at(11.6, 1.8, -2.6, 0, -18, 0), function()
		k:box(white, 8.6, 6.4, 8, at(0, 3.2, 0), HARD)
		k:tri(white, 8, 4, 7.9, at(0, 6.4, 0), HARD)
		roof(k, at(0, 6.4, 0), 9, 4.4, 9.8, rgb(72, 150, 220), white)
		door(k, at(-1.8, 0, -4), 2.4, 4.4, rgb(255, 176, 64), rgb(80, 96, 140))
		window(k, at(2, 3.4, -4), 2.2, 2.2, rgb(80, 96, 140))
	end)
	-- Barque, bouée et coquillages.
	k:group(at(-11, 0.6, -10, 0, 34, 8), function()
		k:oval(rgb(72, 150, 220), 5.4, 4, 11, at(0, 1.2, 0), HARD)
		k:oval(white, 5.7, 1, 11.4, at(0, 2.5, 0), SOFT)
		k:oval(rgb(178, 120, 74), 4.2, 0.8, 9.4, at(0, 2.8, 0), SOFT)
		k:box(rgb(206, 146, 88), 4.6, 0.4, 1.4, at(0, 3.2, 0.6), PLANK)
	end)
	around(8, 1.4, 0, function(cf, i)
		k:box(
			if i % 2 == 0 then red else white,
			1.5,
			1 + (i % 2) * 0.1,
			1 + (i % 2) * 0.1,
			at(4.6, 4.6, -8.6, 68, 0, 0) * cf,
			SOFT
		)
	end)
end

------------------------------------------------------------------------
-- Monde 6, neige : le chalet, sa cheminée qui fume et la luge
------------------------------------------------------------------------

local function chalet(k: Kit)
	local logs, beam = rgb(176, 112, 68), rgb(110, 68, 48)
	local snow = rgb(250, 252, 255)
	k:box(rgb(150, 154, 176), 24, 4, 19, at(0, 2, 0), STONE)
	k:oval(snow, 34, 3, 28, at(0, 0, 0), SOFT)
	-- Murs en rondins.
	k:box(logs, 21, 10, 16, at(0, 9, 0), WOOD)
	for i = 0, 3 do
		k:box(light(logs, 0.12), 21.6, 1.5, 16.6, at(0, 5.2 + i * 2.5, 0), WOOD)
	end
	k:tri(light(logs, 0.06), 20, 11, 15.9, at(0, 14, 0), WOOD)
	-- Grand toit couvert de neige.
	roof(k, at(0, 13.6, 0), 23, 12, 21, rgb(196, 70, 74), beam)
	local angle = math.deg(math.atan2(12, 11.5))
	for _, side in { -1, 1 } do
		local slab = at(side * 5.75, 19.6, 0, 0, 0, -side * angle)
		k:box(snow, 13.4, 1.5, 21.8, slab * at(-side * 1.2, 1.7, 0), SOFT)
		for i = -2, 2 do
			k:oval(snow, 5, 2, 4.8, slab * at(side * 5.4, 1.5, i * 4.3), SOFT)
		end
	end
	k:oval(snow, 5, 3, 23.4, at(0, 27.4, 0), SOFT)
	-- Balcon fleuri.
	k:box(beam, 17, 0.9, 4.6, at(0, 14, -10), PLANK)
	k:box(light(logs, 0.2), 17, 0.6, 0.6, at(0, 17, -12), HARD)
	for i = -4, 4 do
		k:box(light(logs, 0.2), 0.9, 2.4, 0.4, at(i * 2, 15.6, -12), HARD)
	end
	for i = -2, 2 do
		k:oval(
			if i % 2 == 0 then rgb(255, 92, 112) else rgb(255, 200, 80),
			2.6,
			1.5,
			1.5,
			at(i * 3, 17.7, -12.2),
			SOFT
		)
	end
	door(k, at(0, 14.4, -8), 3, 5, rgb(110, 170, 214), beam)
	for _, x in { -5.4, 5.4 } do
		window(k, at(x, 17, -8), 2.6, 3, beam)
		window(k, at(x * 1.1, 9, -8.4), 3.6, 3.8, beam)
	end
	-- Porte du bas, marches, lanternes.
	door(k, at(0, 4, -8.3), 4, 7, rgb(70, 142, 96), beam)
	for i = 0, 2 do
		k:box(rgb(176, 180, 200), 7, 1.4, 2.4, at(0, 0.7 + i * 1.24, -14 + i * 2.1), STONE)
	end
	for _, x in { -3.6, 3.6 } do
		lantern(k, at(x, 9.6, -9.2), rgb(255, 206, 110), if x > 0 then 28 else nil)
	end
	-- Couronne de sapin sur la porte.
	around(8, 1.1, 0, function(cf, i)
		k:ball(
			if i % 4 == 0 then rgb(255, 84, 84) else rgb(64, 140, 82),
			0.9,
			at(0, 9.2, -9.1, 90, 0, 0) * cf,
			SOFT
		)
	end)
	-- Cheminée.
	k:box(rgb(166, 120, 110), 4, 12, 4, at(6.4, 25, 4), STONE)
	k:box(snow, 4.8, 1.2, 4.8, at(6.4, 31.4, 4), SOFT)
	smoke(k, at(6.4, 32.4, 4), rgb(240, 244, 255))
	-- Luge, skis et tas de bûches.
	k:group(at(-10.6, 1.4, -13.4, 0, 28, 0), function()
		for _, x in { -1.3, 1.3 } do
			k:box(rgb(222, 70, 74), 0.4, 0.5, 7, at(x, 0.3, 0), SOFT)
			k:oval(rgb(222, 70, 74), 0.44, 1.8, 1.4, at(x, 0.9, -3.4), SOFT)
		end
		for i = -1, 1 do
			k:box(rgb(236, 186, 118), 3.4, 0.4, 1.6, at(0, 1.4, i * 1.9), PLANK)
		end
	end)
	for i, x in { 10, 11.4 } do
		k:box(
			if i == 1 then rgb(80, 160, 240) else rgb(255, 190, 60),
			0.8,
			11,
			0.4,
			at(x, 6.6, -9.4, -8, 0, 4 - i * 5),
			SOFT
		)
	end
	for i, spot in { { 0, 0 }, { 2, 0 }, { 1, 1.7 } } do
		k:disc(
			if i == 2 then light(logs, 0.1) else logs,
			2,
			5,
			at(10 + spot[1], 2.4 + spot[2], -13),
			WOOD
		)
		k:disc(rgb(244, 208, 150), 1.4, 5.2, at(10 + spot[1], 2.4 + spot[2], -13), SOFT)
	end
end

------------------------------------------------------------------------
-- Monde 8, marais : la hutte de sorcière sur pilotis
------------------------------------------------------------------------

local function witchHut(k: Kit)
	local wood, old = rgb(120, 92, 82), rgb(86, 64, 66)
	local purple = rgb(122, 78, 176)
	local slime = rgb(150, 255, 110)
	k:oval(rgb(84, 108, 66), 32, 2, 28, at(0, 0, 0), SOFT)
	for i, spot in { { -8, -6 }, { 8, -6.6 }, { -7.4, 7 }, { 8.2, 6.6 } } do
		k:cyl(old, 1.8, 10, at(spot[1], 4.6, spot[2], (i % 3 - 1) * 5, 0, (i % 2) * 8 - 4), WOOD)
	end
	k:box(wood, 21, 1.2, 19, at(0, 9.4, 0, 0, 0, 1.4), PLANK)
	-- Maison de travers : le bas penche à gauche, le haut à droite.
	k:group(at(0, 10, 1, 0, 0, 2.4), function()
		k:box(light(wood, 0.12), 14, 9, 12, at(0, 4.5, 0), PLANK)
		for _, x in { -7, 7 } do
			k:box(old, 1.4, 9.4, 1.4, at(x, 4.6, -6), WOOD)
		end
		door(k, at(-2.8, 0, -6.04), 3.6, 6.4, rgb(88, 58, 122), old)
		window(k, at(3.6, 4.8, -6), 3.2, 3.4, old, slime)
		k:disc(old, 3, 0.8, at(-2.8, 7.6, -6.1), SOFT)
		k:disc(slime, 2, 1, at(-2.8, 7.6, -6.1), NEON)
		-- Chapeau pointu : quatre étages qui penchent de plus en plus.
		k:box(dark(purple, 0.1), 19, 1.4, 17, at(0, 9.4, 0), HARD)
		k:cone(purple, 18, 10, at(0, 10, 0), 8, HARD)
		k:cone(light(purple, 0.12), 10, 10, at(0.6, 15.6, 0, 0, 20, -9), 8, HARD)
		k:cone(purple, 5.6, 8.6, at(2.2, 22.6, 0, 0, 0, -26), 6, HARD)
		k:cyl(GOLD, 11.4, 1, at(0.4, 15.4, 0, 0, 0, -4), METAL)
		k:ball(slime, 1.6, at(6, 30.4, 0), NEON)
		-- Cheminée tordue.
		k:cyl(rgb(110, 106, 126), 2.4, 7, at(-6, 15, 3, 0, 0, 14), STONE)
		k:cyl(rgb(80, 76, 96), 3, 1, at(-6.9, 18.6, 3, 0, 0, 14), STONE)
		smoke(k, at(-7, 19.6, 3), rgb(170, 255, 140))
	end)
	-- Ponton et échelle.
	for i = 0, 5 do
		k:box(
			if i % 2 == 0 then wood else light(wood, 0.1),
			5.4,
			0.7,
			2.8,
			at(-2.8, 8.4 - i * 1.5, -11 - i * 2.4),
			PLANK
		)
	end
	for _, x in { -5.8, 0.2 } do
		k:cyl(old, 0.7, 4, at(x, 11.4, -9.4), SOFT)
		lantern(k, at(x, 14.2, -9.4), slime, if x < 0 then 22 else nil)
	end
	-- Chaudron qui bout.
	k:group(at(9.6, 0.6, -13), function()
		around(5, 2, 0.6, function(cf)
			k:cyl(old, 0.9, 3.4, cf * at(0, 0, 0, 90, 0, 0), SOFT)
		end)
		k:flame(2.6, at(0, 0.4, 0), rgb(255, 130, 40), rgb(255, 230, 120))
		k:oval(rgb(56, 50, 72), 6, 4.6, 6, at(0, 4, 0), HARD)
		k:cyl(rgb(76, 70, 96), 6.2, 1, at(0, 5.6, 0), HARD)
		local soup = k:cyl(slime, 5, 0.5, at(0, 6, 0), NEON)
		for i, spot in { { -1.2, 0.6, 1.5 }, { 1.1, -0.8, 1.1 }, { 0.4, 1.4, 0.8 } } do
			k:ball(
				if i == 2 then light(slime, 0.4) else slime,
				spot[3],
				at(spot[1], 6.4, spot[2]),
				NEON
			)
		end
		Build.particles(
			soup,
			slime,
			{ Rate = 6, Speed = NumberRange.new(2, 3), EmissionDirection = Enum.NormalId.Top }
		)
		Build.light(soup, slime, 20, 1.2)
		k:cyl(rgb(196, 150, 98), 0.5, 7, at(1.6, 7.4, 0.4, 0, 0, -28), SOFT)
	end)
	-- Bocaux, balai et champignons.
	for i, c in { rgb(255, 120, 190), rgb(90, 220, 255) } do
		k:cyl(c, 1.4, 1.8, at(4 + i * 2, 11, -8.2), { glass = true, alpha = 0.2, solid = false })
		k:cyl(rgb(180, 130, 84), 1, 0.5, at(4 + i * 2, 12.1, -8.2), SOFT)
	end
	k:cyl(rgb(196, 150, 98), 0.5, 8, at(-9.6, 13.6, -6, 14, 0, 10), SOFT)
	k:cone(rgb(232, 190, 96), 2.6, 3, at(-9, 9.9, -7.2, 14, 0, 10), 6)
	for i, spot in { { -12, -9, 3 }, { -14.4, -6.4, 2 }, { 13.6, -6, 2.4 } } do
		k:cyl(rgb(240, 226, 210), spot[3] * 0.4, spot[3], at(spot[1], spot[3] / 2, spot[2]), HARD)
		k:oval(
			if i == 2 then rgb(150, 110, 220) else rgb(214, 74, 108),
			spot[3] * 1.4,
			spot[3] * 0.7,
			spot[3] * 1.4,
			at(spot[1], spot[3] * 1.05, spot[2]),
			HARD
		)
	end
end

------------------------------------------------------------------------
-- Monde 10, cristaux : la géode géante ouverte en deux
------------------------------------------------------------------------

local function geode(k: Kit)
	local shell = rgb(96, 88, 132)
	local tones = { rgb(214, 130, 255), rgb(130, 220, 255), rgb(255, 150, 226) }
	-- Coquille : un anneau de gros rochers debout, ouvert vers l'avant.
	for i = 0, 11 do
		local a = i * 30
		local turn = at(0, 13.4, 0, 0, 0, a) * at(0, 12.6, 0)
		k:oval(
			if i % 2 == 0 then shell else light(shell, 0.1),
			10,
			7.6 + (i % 3),
			13 - (i % 2) * 2,
			turn * at(0, 0, 1),
			STONE
		)
	end
	-- Couches de couleur, du bord vers le fond.
	for i, tone in { rgb(236, 226, 255), rgb(196, 150, 250), rgb(148, 92, 226), rgb(98, 54, 176) } do
		k:disc(tone, 24 - i * 3.4, 3, at(0, 13.4, 3 - i * 0.3), if i == 1 then HARD else SOFT)
	end
	k:disc(shell, 21, 6, at(0, 13.4, 9.8), STONE)
	-- Cristaux qui poussent vers le milieu et vers nous.
	for i = 0, 9 do
		local a = i * 36 + 12
		local size = 1.9 + (i % 3) * 0.7
		k:crystal(
			tones[i % 3 + 1],
			size,
			7 + (i % 4) * 1.4,
			at(0, 13.4, 0.6, 0, 0, a)
				* at(0, 10, 0, 0, 0, 180)
				* at(0, 0, 0, 30, 0, 0)
				* at(0, 0, 0, 0, i * 30, 0)
		)
	end
	for i, spot in { { 0, 0, 3.4, 13 }, { -2.6, -2, 2.2, 9 }, { 2.8, 1.6, 2.4, 10 } } do
		k:crystal(
			tones[i],
			spot[3],
			spot[4],
			at(spot[1], 13.4 + spot[2], 1.6, -74, 0, spot[1] * -5) * at(0, 0, 0, 0, i * 25, 0)
		)
	end
	local heart = k:ball(rgb(255, 236, 255), 2.4, at(0, 17.4, -2), { neon = true, alpha = 0.2 })
	Build.light(heart, rgb(226, 160, 255), 34, 1.6)
	Build.particles(
		heart,
		rgb(240, 200, 255),
		{ Rate = 6, Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(180, 180) }
	)
	-- Éclats tombés au pied, et un chemin de petits cristaux.
	for i, spot in
		{
			{ -14, -4, 1.8, 6 },
			{ -16.6, -1, 1.3, 4 },
			{ 14.6, -5, 2, 7 },
			{ 17.4, -1.6, 1.4, 4.6 },
			{ 11.4, -9, 1.1, 3.2 },
			{ -10.6, -9, 1.2, 3.6 },
		}
	do
		k:crystal(
			tones[i % 3 + 1],
			spot[3],
			spot[4],
			at(spot[1], -0.4, spot[2], (i % 2) * 20 - 10, i * 40, if spot[1] < 0 then 14 else -14),
			{ neon = true, alpha = 0.1, solid = true }
		)
	end
	for i, spot in { { -9, -3, 7, 4 }, { 8.6, -3.6, 8, 4.4 }, { 0, 4, 20, 5 } } do
		k:oval(
			if i == 3 then shell else light(shell, 0.12),
			spot[3],
			spot[4],
			spot[3] * 0.7,
			at(spot[1], 0.4, spot[2]),
			STONE
		)
	end
end

------------------------------------------------------------------------
-- Monde 13, cendres : la forge, son enclume géante et ses coulées de lave
------------------------------------------------------------------------

local function forge(k: Kit)
	local basalt, iron = rgb(78, 72, 88), rgb(120, 122, 142)
	local lava, hot = rgb(255, 104, 34), rgb(255, 206, 90)
	k:box(dark(basalt, 0.2), 28, 1.6, 22, at(0, 0.7, 0), STONE)
	-- Bâtiment en pierre noire aux joints de lave.
	k:box(basalt, 22, 13, 15, at(0, 8, 2), STONE)
	for _, x in { -11, 11 } do
		k:box(light(basalt, 0.12), 3, 16, 3, at(x, 9, -5.4), STONE)
		k:box(iron, 3.6, 1.4, 3.6, at(x, 17.4, -5.4), METAL)
		k:flame(3.4, at(x, 18, -5.4))
	end
	k:box(iron, 24, 1.8, 16.4, at(0, 15, 2), HARD)
	k:tri(light(basalt, 0.08), 23, 8, 14.6, at(0, 15.8, 2), STONE)
	roof(k, at(0, 15.8, 2), 23, 8.4, 17, rgb(92, 50, 58), iron)
	-- Grande bouche de feu : une arche avec le brasier dedans.
	k:box(dark(basalt, 0.3), 11, 9, 0.8, at(0, 6, -5.6), SOFT)
	k:disc(dark(basalt, 0.3), 11, 0.9, at(0, 10.4, -5.6), SOFT)
	local fire = k:box(lava, 8.6, 8, 1, at(0, 5.6, -5.7), NEON)
	k:disc(lava, 8.6, 1.1, at(0, 9.6, -5.7), NEON)
	k:oval(hot, 6, 7, 1, at(0, 5.6, -6), NEON)
	Build.light(fire, rgb(255, 140, 60), 38, 1.8)
	Build.particles(fire, hot, { Rate = 9, Speed = NumberRange.new(2, 5) })
	for i = -2, 2 do
		k:box(iron, 0.6, 3.4, 0.8, at(i * 2, 3.2, -6.7), METAL)
	end
	k:box(iron, 10.4, 0.6, 1, at(0, 4.9, -6.7), METAL)
	-- Fissures de lave sur les murs.
	for i, spot in { { -8, 9, 22 }, { -7.2, 5.6, -20 }, { 7.8, 10, -24 }, { 8.4, 6.4, 18 } } do
		k:box(
			if i % 2 == 0 then hot else lava,
			0.5,
			3.8,
			0.5,
			at(spot[1], spot[2], -5.5, 0, 0, spot[3]),
			NEON
		)
	end
	-- Hautes cheminées.
	for i, x in { 5.4, 9 } do
		local h = 22 - i * 4
		k:cyl(light(basalt, 0.06), 4 - i * 0.4, h, at(x, 14 + h / 2, 5), STONE)
		k:cyl(iron, 4.6 - i * 0.4, 1.4, at(x, 14 + h, 5), METAL)
		k:cyl(lava, 3 - i * 0.4, 1.6, at(x, 14 + h, 5), NEON)
		if i == 1 then
			smoke(k, at(x, 15.6 + h, 5), rgb(90, 84, 98))
		end
	end
	-- Enclume géante, marteau et épée sur le devant.
	k:group(at(-9, 1.4, -12, 0, 16, 0), function()
		k:box(iron, 5, 1.6, 4, at(0, 0.8, 0), HARD)
		k:box(dark(iron, 0.2), 3, 2.2, 2.6, at(0, 2.6, 0), HARD)
		k:box(light(iron, 0.16), 7, 2.2, 3.6, at(0, 4.6, 0), { solid = true, shine = 0.2 })
		k:tri(light(iron, 0.16), 2.1, 3.4, 3, at(-3.4, 4.6, 0, 0, 0, 90), METAL)
		k:box(hot, 4.6, 0.4, 1.2, at(0.4, 5.9, 0), NEON)
		k:cyl(rgb(140, 92, 60), 0.8, 8, at(2.6, 8.4, 0.6, 0, 0, -36), WOOD)
		k:box(iron, 3.6, 2.2, 2.2, at(0.5, 11.2, 0.6, 0, 0, -36), METAL)
	end)
	k:group(at(10.4, 1.4, -11.6), function()
		k:cyl(rgb(150, 98, 64), 4.6, 4, at(0, 2, 0), WOOD)
		k:cyl(iron, 4.9, 0.6, at(0, 3.2, 0), METAL)
		k:cyl(rgb(90, 190, 255), 4, 0.4, at(0, 4, 0), NEON)
		for i = -1, 1 do
			k:box(rgb(214, 220, 236), 0.8, 7, 0.3, at(i * 1.1, 6.4, i * 0.6, 0, 0, i * -12), METAL)
			k:box(GOLD, 2.2, 0.5, 0.6, at(i * 1.75, 9.4, i * 0.6, 0, 0, i * -12), METAL)
			k:cyl(rgb(196, 60, 60), 0.5, 1.8, at(i * 2, 10.6, i * 0.6, 0, 0, i * -12), SOFT)
		end
	end)
	-- Rigole de lave devant.
	k:box(lava, 3, 0.3, 9, at(0, 1.5, -10), NEON)
	for _, x in { -2, 2 } do
		k:box(iron, 0.8, 0.8, 9.4, at(x, 1.7, -10), HARD)
	end
end

------------------------------------------------------------------------
-- Monde 15, étoiles : l'observatoire et son grand télescope
------------------------------------------------------------------------

local function observatory(k: Kit)
	local wall, night = rgb(232, 226, 255), rgb(74, 62, 150)
	local gold = rgb(255, 214, 96)
	k:cyl(rgb(150, 138, 214), 32, 1.6, at(0, 0.7, 0), HARD)
	k:cyl(rgb(176, 166, 234), 28, 1.6, at(0, 1.9, 0), HARD)
	k:cyl(wall, 22, 12, at(0, 8, 0), HARD)
	k:cyl(gold, 22.8, 1.2, at(0, 14, 0), METAL)
	around(10, 11.2, 8, function(cf, i)
		k:box(light(wall, 0.4), 1.6, 11, 1.2, cf, HARD)
		if i % 2 == 1 then
			k:star(gold, 2, 0.4, cf * at(0, 7.3, -0.5), NEON)
		end
	end, 18)
	-- Coupole bleu nuit, fente dorée et constellations.
	k:oval(night, 21.6, 22, 21.6, at(0, 14.4, 0), HARD)
	for i = 0, 9 do
		local cf = at(0, 14.4, 0, 0, i * 36 + 40, 0)
			* at(0, 0, 0, 22 + (i % 3) * 16, 0, 0)
			* at(0, 0, -10.7)
		k:star(rgb(255, 240, 170), 1.2 + (i % 3) * 0.5, 0.3, cf, NEON)
	end
	-- Télescope.
	k:group(at(0, 20.6, -6.8, 40, 0, 0), function()
		k:disc(gold, 7.4, 1.2, at(0, 0, -1.6), METAL)
		k:disc(rgb(38, 30, 92), 6.2, 1.5, at(0, 0, -1.6), SOFT)
		k:disc(light(night, 0.25), 4.4, 10, at(0, 0, -4), HARD)
		k:disc(gold, 4.8, 0.9, at(0, 0, -5), METAL)
		k:disc(gold, 5.6, 1.2, at(0, 0, -9), METAL)
		k:disc(rgb(150, 230, 255), 4.4, 1.4, at(0, 0, -9.2), NEON)
	end)
	-- Porte, marches et lune au-dessus.
	door(k, at(0, 2.7, -11.2), 4.2, 7, night, gold)
	for i = 0, 1 do
		k:box(rgb(196, 188, 246), 9, 1, 3, at(0, 0.6 + i * 0.9, -17 + i * 2.6), HARD)
	end
	for _, side in { -1, 1 } do
		window(k, at(0, 8, 0, 0, side * 36, 0) * at(0, 0, -11), 2.6, 4, gold, rgb(255, 236, 160))
		k:group(at(side * 7, 1.6, -15.6), function()
			k:cyl(night, 1.6, 6, at(0, 3, 0), HARD)
			k:cyl(gold, 2.2, 0.6, at(0, 6, 0), METAL)
			local star = k:ball(rgb(255, 236, 150), 2.2, at(0, 7.6, 0), NEON)
			if side == 1 then
				Build.light(star, rgb(255, 230, 160), 26, 1.2)
			end
		end)
	end
	-- Système solaire en or qui tourne au-dessus de la coupole.
	local orrery = Sculpt.model("Planetes", k.parent)
	k:into(orrery, function()
		orrery.PrimaryPart = k:ball(rgb(255, 210, 90), 3.4, at(0, 31, 0), NEON)
		for i, c in { rgb(110, 200, 255), rgb(255, 130, 170), rgb(150, 240, 150) } do
			local r = 3.6 + i * 2
			local cf = at(0, 31, 0, 0, i * 130, 0)
			k:box(gold, 0.3, 0.3, r, cf * at(0, 0, -r / 2), METAL)
			k:ball(c, 1.3 + (i % 2) * 0.7, cf * at(0, 0, -r), SOFT)
		end
	end)
	Build.spin(orrery, 0.6)
	k:cyl(gold, 0.6, 5, at(0, 27.6, 0), METAL)
end

------------------------------------------------------------------------
-- Monde 17, récif : l'épave d'un galion, prise dans le corail
------------------------------------------------------------------------

local function shipwreck(k: Kit)
	local hull, deck = rgb(150, 96, 66), rgb(206, 154, 102)
	local trim = rgb(96, 62, 52)
	local sail = rgb(250, 240, 220)
	k:oval(rgb(250, 228, 168), 46, 3, 30, at(0, 0, 0), SOFT)
	-- La coque penche sur le côté. Vue de profil depuis la route : la proue à gauche.
	k:group(at(0, 5.4, 2, -10, 0, 7), function()
		for i = 0, 6 do
			local x = -15 + i * 5
			local belly = 11.6 - math.abs(i - 3.4) * 1.1
			k:oval(
				if i % 2 == 0 then hull else light(hull, 0.08),
				7.6,
				11,
				belly,
				at(x, -1.6, 0),
				WOOD
			)
		end
		k:box(hull, 33, 5.4, 11, at(0, 2, 0), PLANK)
		for _, z in { -5.6, 5.6 } do
			k:box(trim, 34, 1, 0.9, at(0, 4.6, z), HARD)
			k:box(GOLD, 32, 0.5, 0.7, at(0, 1.4, z), METAL)
		end
		k:box(deck, 32, 0.6, 10.4, at(0, 4.5, 0), PLANK)
		-- Château arrière avec fenêtres.
		k:box(light(hull, 0.06), 9, 7, 11.6, at(13.6, 7.6, 0), PLANK)
		k:box(trim, 10, 1, 12.6, at(13.6, 11.4, 0), HARD)
		for i = -1, 1 do
			window(k, at(13.6 + i * 2.8, 7.8, -5.9), 1.6, 2.4, GOLD, rgb(150, 240, 255))
		end
		for i = 0, 3 do
			k:cyl(trim, 0.7, 2, at(10 + i * 2.4, 12.8, -5.6), SOFT)
		end
		k:box(GOLD, 9, 0.5, 0.6, at(13.6, 13.8, -5.6), METAL)
		lantern(k, at(18.4, 15, 0), rgb(255, 214, 110), 24)
		-- Trou dans la coque, avec le trésor qui déborde.
		k:oval(rgb(52, 34, 44), 7, 5, 1.4, at(-3.4, -1.4, -5.4), SOFT)
		for i = 0, 4 do
			k:tri(
				light(hull, 0.16),
				1.6,
				2,
				0.6,
				at(-3.4, -1.4, -5.9, 0, 0, i * 72) * at(0, 2, 0),
				WOOD
			)
		end
		-- Canons.
		for _, x in { 3.4, 7.6 } do
			k:box(rgb(52, 34, 44), 2.2, 2.2, 0.5, at(x, 0, -5.6), SOFT)
			k:disc(rgb(74, 76, 98), 1.5, 3, at(x, 0, -6.4), METAL)
		end
		-- Proue : pointe et beaupré.
		k:wedge(hull, 10, 7, 8, at(-19.6, 2.4, 0, 0, 90, 0) * at(0, 0, 0, 0, 0, 180), PLANK)
		k:cyl(trim, 1.2, 14, at(-24, 8, 0, 0, 0, 58), WOOD)
		-- Grand mât cassé et voile déchirée.
		k:cyl(trim, 1.8, 26, at(-1, 17, 0), WOOD)
		k:cyl(
			trim,
			1,
			17,
			at(-1, 25, 0, 90, 0, 0) * at(0, 0, 0, 0, 0, 90) * at(0, 0, 0, 0, 0, 4),
			WOOD
		)
		for i, w in { 15, 12.6, 9 } do
			k:box(
				if i % 2 == 0 then rgb(236, 92, 92) else sail,
				w,
				4.2,
				0.5,
				at(-1 + (i - 1) * 0.6, 26.4 - i * 4.1, -1.2 - i * 0.24, -8, 0, 4 - i * 2),
				SOFT
			)
		end
		k:cyl(trim, 1.4, 10, at(8, 9, 1, 0, 0, -30), WOOD)
		k:cyl(rgb(176, 122, 78), 4, 2.4, at(-1, 30, 0), WOOD)
		-- Drapeau avec un poisson (pas de tête de mort).
		k:box(rgb(60, 150, 214), 5, 3.2, 0.3, at(1.8, 33.4, 0), SOFT)
		k:oval(WHITE, 2, 1.2, 0.5, at(1.6, 33.4, 0), SOFT)
		k:tri(WHITE, 1.2, 1, 0.44, at(3, 33.4, 0, 0, 0, 90), SOFT)
		k:cyl(trim, 0.6, 5, at(-1, 33, 0), WOOD)
	end)
	-- Coffre et pièces dans le sable.
	k:coins(4.4, 9, 1.8, at(-6, 1.4, -9))
	for i, c in { rgb(255, 80, 120), rgb(90, 220, 255), rgb(150, 255, 140) } do
		k:gem(c, 1.4, at(-9 + i * 2, 2, -10.4 - (i % 2)))
	end
	-- Coraux et algues qui ont poussé dessus.
	local corals = { rgb(255, 128, 150), rgb(255, 178, 90), rgb(190, 120, 255), rgb(90, 226, 200) }
	for i, spot in { { -17, -8, 6 }, { 6, -11, 5 }, { 19, -7, 7 }, { 12, 10, 6 }, { -12, 11, 6.6 } } do
		local color = corals[i % 4 + 1]
		for j = -1, 1 do
			local bend = at(spot[1], 0, spot[2], 0, i * 40, 0) * at(j * 1.1, 0, 0, 0, 0, j * -24)
			local h = spot[3] - math.abs(j) * 1.6
			k:cyl(color, 1.3, h, bend * at(0, h / 2, 0), HARD)
			k:ball(light(color, 0.24), 1.9, bend * at(0, h, 0), SOFT)
		end
	end
	for i = 0, 3 do
		k:tube(
			{ rgb(70, 180, 110) },
			{ 0.7, 0.6, 0.45, 0.3 },
			8 + i,
			40,
			at(21 - i * 14, 0, -12 + (i % 2) * 3, 0, i * 70, 0)
		)
	end
end

------------------------------------------------------------------------
-- Monde 18, arc-en-ciel : le château posé sur les nuages
------------------------------------------------------------------------

local function cloudCastle(k: Kit)
	local cloud = rgb(255, 255, 255)
	local pastel = {
		rgb(255, 150, 176),
		rgb(255, 206, 120),
		rgb(140, 226, 160),
		rgb(130, 200, 255),
		rgb(196, 160, 255),
	}
	for i, spot in
		{
			{ 0, 0, 30, 10 },
			{ -13, -5, 17, 9 },
			{ 13, -4, 18, 9.6 },
			{ -10, 9, 17, 9 },
			{ 11, 9, 17, 8.6 },
			{ -20, 2, 12, 6 },
			{ 20, 3, 13, 6.6 },
			{ 10.6, -11, 12, 6 },
			{ -10.4, -11.6, 12, 5.4 },
		}
	do
		k:oval(
			if i % 3 == 0 then rgb(236, 240, 255) else cloud,
			spot[3],
			spot[4],
			spot[3] * 0.86,
			at(spot[1], spot[4] * 0.3, spot[2]),
			{ solid = true, smooth = true }
		)
	end
	local function tower(cf: CFrame, d: number, h: number, i: number)
		local roofColor = pastel[i % 5 + 1]
		k:group(cf, function()
			k:cyl(rgb(255, 250, 255), d, h, at(0, h / 2, 0), HARD)
			k:cyl(light(roofColor, 0.4), d * 1.05, 1.1, at(0, h * 0.56, 0), SOFT)
			k:cyl(light(roofColor, 0.3), d * 1.2, 1.5, at(0, h, 0), HARD)
			k:cone(roofColor, d * 1.24, d * 1.4, at(0, h + 0.7, 0), 7, HARD)
			k:ball(GOLD, d * 0.2, at(0, h + 0.8 + d * 1.4, 0), METAL)
			k:box(rgb(120, 170, 240), d * 0.28, d * 0.5, 0.6, at(0, h * 0.78, -d / 2), NEON)
			k:disc(rgb(120, 170, 240), d * 0.28, 0.66, at(0, h * 0.78 + d * 0.25, -d / 2), NEON)
		end)
	end
	-- Murs, porte et tours.
	k:box(rgb(255, 250, 255), 20, 12, 12, at(0, 10, 2), HARD)
	for i = -3, 3 do
		k:box(rgb(255, 250, 255), 2, 2, 1.6, at(i * 3, 17, -3.6), HARD)
	end
	k:box(pastel[4], 20.6, 1, 12.6, at(0, 15.4, 2), HARD)
	tower(at(-10.4, 4, -3), 6.6, 17, 0)
	tower(at(10.4, 4, -3), 6.6, 17, 3)
	tower(at(-9, 4, 8), 6, 21, 2)
	tower(at(9, 4, 8), 6, 21, 1)
	tower(at(0, 10, 4), 8.6, 22, 4)
	k:box(GOLD, 6.6, 7.4, 0.8, at(0, 7.8, -4.2), METAL)
	k:disc(GOLD, 6.6, 0.84, at(0, 11.4, -4.2), METAL)
	k:box(rgb(255, 170, 200), 5.2, 7.2, 1.1, at(0, 7.6, -4.3), SOFT)
	k:disc(rgb(255, 170, 200), 5.2, 1.14, at(0, 11.2, -4.3), SOFT)
	k:star(rgb(255, 236, 130), 2.8, 0.4, at(0, 9.6, -5), NEON)
	-- Chemin arc-en-ciel qui descend du château jusqu'au sol.
	for i, c in
		{
			rgb(255, 104, 112),
			rgb(255, 170, 80),
			rgb(255, 228, 100),
			rgb(120, 224, 130),
			rgb(110, 190, 255),
			rgb(180, 136, 255),
		}
	do
		for j = 0, 3 do
			k:box(
				c,
				1.24,
				1,
				4.4,
				at(-3.75 + (i - 0.5) * 1.25, 4.3 - j * 1.1 - i * 0.004, -6.4 - j * 4.2, -15, 0, 0),
				HARD
			)
		end
	end
	local glow = k:ball(GOLD, 1.4, at(0, 48, 4), NEON)
	k:star(rgb(255, 236, 130), 6, 0.7, at(0, 48.4, 4), NEON)
	Build.light(glow, rgb(255, 230, 200), 30, 1)
	Build.particles(
		glow,
		rgb(255, 220, 250),
		{ Rate = 5, Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(180, 180) }
	)
end

------------------------------------------------------------------------
-- Monde 19, néon : la salle d'arcade
------------------------------------------------------------------------

-- Dessin en pixels lumineux : "#" allumé, le reste éteint. Un seul bloc par suite de pixels.
local function pixels(k: Kit, rows: { string }, size: number, cf: CFrame, color: Color3)
	for y, row in rows do
		local x = 1
		while x <= #row do
			if string.sub(row, x, x) == "#" then
				local from = x
				while string.sub(row, x, x) == "#" do
					x += 1
				end
				local n = x - from
				local middle = from + (n - 1) / 2 - (#row + 1) / 2
				-- Vu de face (depuis -Z), la droite de l'écran est du côté -X.
				k:box(
					color,
					n * size,
					size * 0.96,
					0.6,
					cf * at(-middle * size, ((#rows + 1) / 2 - y) * size, 0),
					NEON
				)
			else
				x += 1
			end
		end
	end
end

local HEART = { ".##.##.", "#######", "#######", ".#####.", "..###..", "...#..." }
local ROBOT = { "..#.#..", ".#####.", "##.#.##", "#######", ".#.#.#.", "#.....#" }

local function arcade(k: Kit)
	local wall, deep = rgb(62, 44, 118), rgb(36, 26, 76)
	local cyan, pink, yellow = rgb(60, 240, 255), rgb(255, 80, 200), rgb(255, 232, 80)
	k:box(deep, 32, 1.4, 26, at(0, 0.6, 0), HARD)
	k:box(wall, 28, 20, 20, at(0, 11, 2), HARD)
	k:box(deep, 29, 2, 21, at(0, 21.6, 2), HARD)
	-- Arêtes lumineuses.
	for _, x in { -14.1, 14.1 } do
		k:box(cyan, 0.7, 20, 0.7, at(x, 11, -8.1), NEON)
	end
	k:box(pink, 29, 0.7, 0.7, at(0, 21.6, -8.7), NEON)
	k:box(cyan, 28.6, 0.6, 0.6, at(0, 12.6, -8.3), NEON)
	-- Entrée vitrée.
	k:box(deep, 13, 9.4, 0.8, at(0, 6, -8.2), SOFT)
	for _, x in { -3, 3 } do
		k:box(rgb(120, 220, 255), 5.2, 8.2, 1, at(x, 5.6, -8.3), { neon = true, alpha = 0.35 })
		k:cyl(WHITE, 0.4, 3, at(x * 0.24, 5.6, -9), SOFT)
	end
	-- Auvent rayé.
	for i = -4, 4 do
		k:wedge(if i % 2 == 0 then pink else WHITE, 1.7, 2.2, 4, at(i * 1.7, 11.8, -10.2), SOFT)
	end
	-- Enseigne et dessins en pixels.
	local board = k:box(deep, 20, 5, 1.2, at(0, 17, -8.7), HARD)
	Build.label(board, "ARCADE", { Enum.NormalId.Front }, yellow, rgb(120, 30, 110))
	for _, y in { 14.3, 19.7 } do
		k:box(yellow, 20.6, 0.5, 1.4, at(0, y, -8.7), NEON)
	end
	pixels(k, HEART, 0.8, at(-11.4, 25.6, -7), pink)
	pixels(k, ROBOT, 0.8, at(11.4, 25.6, -7), rgb(130, 255, 130))
	-- Manette géante sur le toit.
	k:group(at(0, 23.4, 1), function()
		k:box(rgb(240, 240, 255), 17, 3.4, 10, at(0, 1.4, 0), HARD)
		k:cyl(INK, 5, 0.8, at(-4.2, 3.3, 0), SOFT)
		k:cyl(rgb(120, 122, 148), 1.2, 6, at(-4.2, 6, 0, 0, 0, 14), METAL)
		k:ball(rgb(255, 70, 90), 4.4, at(-5, 9.6, 0), { solid = true, shine = 0.14, smooth = true })
		for i, spot in { { 2.4, 1.8 }, { 5.6, 1.8 }, { 2.4, -1.8 }, { 5.6, -1.8 } } do
			k:cyl(
				({ cyan, pink, yellow, rgb(130, 255, 130) })[i],
				2.4,
				1.2,
				at(spot[1], 3.4, spot[2]),
				NEON
			)
		end
	end)
	-- Deux bornes de jeu dehors, à écran allumé.
	for i, x in { -10.6, 10.6 } do
		k:group(at(x, 1.3, -12.4, 0, x * 1.6, 0), function()
			local body = if i == 1 then pink else cyan
			k:box(deep, 4.4, 8.2, 3.4, at(0, 4.1, 0.56), HARD)
			k:box(body, 4.8, 1.6, 4, at(0, 8.4, 0.2), HARD)
			k:box(rgb(150, 255, 210), 3.6, 2.8, 0.4, at(0, 6, -1.2, 10, 0, 0), NEON)
			k:box(body, 4.6, 0.8, 2, at(0, 3.8, -1.8, 12, 0, 0), HARD)
			k:ball(rgb(255, 70, 90), 0.8, at(1.2, 5, -1.9), SOFT)
			k:cyl(yellow, 0.6, 0.4, at(-0.8, 4.4, -1.9), NEON)
			for _, side in { -1, 1 } do
				k:box(body, 0.3, 8.6, 3.7, at(side * 2.3, 4.2, 0.6), SOFT)
			end
		end)
	end
	local lamp = k:ball(pink, 1.4, at(0, 11.2, -11), NEON)
	Build.light(lamp, pink, 32, 1.4)
end

------------------------------------------------------------------------
-- Monde 20, galaxie : la fusée sur son pas de tir
------------------------------------------------------------------------

local function rocket(k: Kit)
	local body, accent = rgb(246, 244, 255), rgb(142, 92, 240)
	local steel = rgb(130, 126, 168)
	local fire = rgb(120, 230, 255)
	k:cyl(rgb(74, 62, 118), 32, 1.6, at(0, 0.7, 0), HARD)
	k:cyl(rgb(100, 86, 152), 26, 1.4, at(0, 1.7, 0), HARD)
	around(12, 12.4, 2.5, function(cf, i)
		k:box(if i % 2 == 0 then rgb(255, 214, 80) else INK, 5.4, 0.3, 1.2, cf, SOFT)
	end)
	-- Fusée : corps rond, bandes, hublots, nez pointu et trois ailerons.
	k:cyl(accent, 8, 3, at(0, 8.4, 0), HARD)
	k:cyl(body, 9.4, 17, at(0, 18, 0), HARD)
	k:oval(body, 9.4, 8, 9.4, at(0, 26.4, 0), HARD)
	k:cone(accent, 8.6, 11, at(0, 28, 0), 8, HARD)
	k:ball(rgb(255, 214, 80), 1.6, at(0, 39, 0), NEON)
	for _, y in { 11, 24.6 } do
		k:cyl(accent, 9.7, 1.4, at(0, y, 0), HARD)
	end
	for i, y in { 21, 15.4 } do
		local d = 4.6 - i * 0.8
		k:disc(rgb(255, 214, 80), d, 1, at(0, y, -4.5), METAL)
		k:disc(rgb(140, 230, 255), d * 0.72, 1.2, at(0, y, -4.6), NEON)
	end
	around(3, 5.4, 9.6, function(cf)
		k:wedge(accent, 1.4, 11, 7, cf * at(0, 0, -1), HARD)
		k:oval(rgb(255, 214, 80), 1.8, 1.8, 3, cf * at(0, -5.6, -4), METAL)
	end, 60)
	-- Réacteurs et flammes.
	k:cyl(steel, 6, 2.2, at(0, 6, 0), METAL)
	local flame = k:oval(fire, 4.6, 5.6, 4.6, at(0, 3.8, 0), { neon = true, alpha = 0.15 })
	k:oval(WHITE, 2.4, 4, 2.4, at(0, 4.4, 0), NEON)
	Build.light(flame, fire, 34, 1.6)
	Build.particles(
		flame,
		rgb(214, 220, 255),
		{ Rate = 10, Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(80, 80) }
	)
	-- Tour de lancement avec sa passerelle.
	k:group(at(12.6, 2.2, 3), function()
		for _, x in { -2, 2 } do
			for _, z in { -2, 2 } do
				k:box(rgb(255, 122, 92), 0.9, 34, 0.9, at(x, 17, z), HARD)
			end
		end
		for i = 0, 5 do
			k:box(rgb(255, 122, 92), 5, 0.7, 5, at(0, 3 + i * 6, 0), HARD)
			k:box(
				light(rgb(255, 122, 92), 0.25),
				0.5,
				6.6,
				0.4,
				at(0, 6 + i * 5.6, -2.1, 0, 0, if i % 2 == 0 then 36 else -36),
				SOFT
			)
		end
		k:box(steel, 7, 0.8, 3, at(-5, 22, -1), HARD)
		k:ball(rgb(255, 70, 90), 1.6, at(0, 34.8, 0), NEON)
	end)
	-- Tuyaux, caisses et antenne.
	k:tube({ steel }, { 0.7, 0.7, 0.7, 0.7 }, 9, 80, at(-9, 2, 4, 0, -110, 34))
	for i, spot in { { -12, -6, 3.4 }, { -9, -9, 2.6 } } do
		k:box(
			if i == 1 then accent else rgb(255, 214, 80),
			spot[3],
			spot[3],
			spot[3],
			at(spot[1], 2.4 + spot[3] / 2, spot[2], 0, i * 24, 0),
			HARD
		)
		k:box(
			WHITE,
			spot[3] * 1.04,
			0.5,
			spot[3] * 1.04,
			at(spot[1], 2.4 + spot[3] / 2, spot[2], 0, i * 24, 0),
			SOFT
		)
	end
	k:group(at(-11.6, 2.4, 7), function()
		k:cyl(steel, 1, 6, at(0, 3, 0), HARD)
		k:oval(body, 7, 7, 1.8, at(0, 7.6, -0.6, 34, 0, 0), HARD)
		k:cyl(rgb(255, 214, 80), 0.4, 4, at(0, 8.8, -2.2, -56, 0, 0), METAL)
	end)
end

------------------------------------------------------------------------

type Draw = (Kit) -> ()
local DRAW: { [string]: { name: string, draw: Draw } } = {
	prairie = { name = "Ferme", draw = farm },
	foret = { name = "CabaneArbre", draw = treehouse },
	plage = { name = "Phare", draw = lighthouse },
	neige = { name = "Chalet", draw = chalet },
	marais = { name = "HutteSorciere", draw = witchHut },
	cristaux = { name = "Geode", draw = geode },
	cendres = { name = "Forge", draw = forge },
	etoiles = { name = "Observatoire", draw = observatory },
	recif = { name = "Epave", draw = shipwreck },
	arcenciel = { name = "ChateauDuCiel", draw = cloudCastle },
	neon = { name = "Arcade", draw = arcade },
	galaxie = { name = "Fusee", draw = rocket },
}

-- Construit la merveille d'un monde (rien si ce monde a déjà son grand monument ailleurs).
function Wonders.build(worldId: string, frame: CFrame, parent: Instance, scale: number?)
	local entry = DRAW[worldId]
	if not entry then
		return
	end
	local model = Sculpt.model(entry.name, parent)
	-- Place à garder libre devant la porte (voir WorldSystem).
	model:SetAttribute("Devant", (frame * CFrame.new(0, 0, -24 * (scale or 1))).Position)
	entry.draw(Sculpt.new(model, frame, scale or 1, { shine = 0.05 }))
end

return Wonders
