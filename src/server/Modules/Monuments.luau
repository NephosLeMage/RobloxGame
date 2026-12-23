--!strict
-- Le dessin des grands monuments des mondes : moulin, montgolfière, étang, arbre ancien,
-- pyramide, château de glace, volcan, arc-en-ciel, îles volantes... (redessinés le 23/12,
-- demande de Nephos : « refais ça avec toutes les textures du jeu »). Tout est en Parts
-- (shared/Sculpt), dessins originaux. Landmarks choisit leurs places.
--
-- Par défaut l'avant regarde -Z. Ce qui est solide l'est exprès (murs, marches) ; les feuilles,
-- les lumières et les petites décorations ne le sont pas.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local Monuments = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local random = Random.new(77)

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD, BULB = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD, Sculpt.BULB
local NEON, METAL, WOOD = Sculpt.NEON, Sculpt.METAL, Sculpt.WOOD
local HARD: Look = { solid = true }
local SOFT: Look = { solid = false }
local STONE: Look = { mat = Enum.Material.Slate, solid = true }
local SAND: Look = { mat = Enum.Material.Sandstone, solid = true }
local WOOD_HARD: Look = { mat = Enum.Material.Wood, solid = true }
local GOLD_HARD: Look = { shine = 0.28, solid = true }
local LEAF = rgb(96, 190, 80)

local function pick<T>(list: { T }): T
	return list[random:NextInteger(1, #list)]
end

local function start(
	name: string,
	parent: Instance,
	frame: CFrame,
	solid: boolean?,
	scale: number?
): Kit
	return Sculpt.new(
		Sculpt.model(name, parent),
		frame,
		scale or 1,
		{ shine = 0.05, solid = solid }
	)
end

-- Pièce invisible qui porte des particules ou une lumière.
local function holder(k: Kit, size: number, cf: CFrame): Part
	return k:box(WHITE, size, 1, size, cf, { alpha = 1, solid = false, shadow = false })
end

------------------------------------------------------------------------
-- Prairie
------------------------------------------------------------------------

-- Moulin : tour ronde à colombages, balcon, toit pointu, porte fleurie et ailes en toile.
function Monuments.windmill(position: Vector3, parent: Instance)
	local k = start("Moulin", parent, CFrame.new(position), true)
	local plaster = rgb(252, 244, 228)
	local beam = rgb(132, 86, 54)
	local red = rgb(226, 82, 76)
	local rock = rgb(170, 170, 182)
	k:cyl(rock, 17, 2.4, at(0, 1.2, 0), STONE)
	k:cyl(plaster, 14, 10, at(0, 7, 0), HARD)
	k:cyl(plaster, 12.6, 9, at(0, 16, 0), HARD)
	k:cyl(plaster, 11, 8, at(0, 24, 0), HARD)
	for i, spec in { { 14.6, 2.9 }, { 13.7, 11.9 }, { 12, 20.6 }, { 11.7, 27.72 } } do
		k:cyl(if i == 4 then red else beam, spec[1], 0.8, at(0, spec[2], 0), WOOD)
	end
	-- Colombages en croix et pierres apparentes.
	around(6, 6.95, 7.4, function(cf, i)
		if i ~= 0 then
			k:box(beam, 0.7, 8.6, 0.5, cf * at(0, 0, 0, 0, 0, if i % 2 == 0 then 24 else -24), WOOD)
		end
	end)
	for i, a in { 35, 100, 200, 250, 320 } do
		k:box(
			if i % 2 == 0 then rock else light(rock, 0.2),
			2,
			1.1,
			0.5,
			at(0, 0, 0, 0, a, 0) * at(0, 13.6 + i * 1.1, -6.2),
			STONE
		)
	end
	-- Balcon.
	k:cyl(beam, 17.4, 0.7, at(0, 12.6, 0), WOOD_HARD)
	around(10, 8.2, 14, function(cf)
		k:box(light(beam, 0.12), 0.5, 2.4, 0.5, cf, WOOD)
	end)
	k:ring({ light(beam, 0.12) }, 8.2, 0.4, 0.4, 10, at(0, 15.2, 0, 0, 18, 0), WOOD)
	-- Toit pointu et girouette.
	k:cone(red, 15, 10, at(0, 28, 0), 12, HARD)
	k:cone(light(red, 0.16), 9.4, 6.6, at(0, 31.8, 0), 12)
	k:cyl(GOLD, 0.4, 3.4, at(0, 39, 0), METAL)
	k:ball(GOLD, 1.7, at(0, 38, 0), METAL)
	k:tri(GOLD, 1.6, 2.4, 0.3, at(0.6, 40.2, 0, 0, 0, -90), METAL)
	-- Porte ronde, marches, lanterne et fenêtres fleuries.
	k:box(beam, 5.4, 7, 0.8, at(0, 5.3, -6.9), WOOD)
	k:disc(beam, 5.4, 0.8, at(0, 8.6, -6.9), WOOD)
	k:box(rgb(96, 150, 210), 4.2, 6.6, 1.1, at(0, 5.1, -6.95))
	k:disc(rgb(96, 150, 210), 4.2, 1.18, at(0, 8.4, -6.95))
	k:ball(GOLD, 0.6, at(-1.4, 5.4, -7.7), METAL)
	k:box(light(rock, 0.15), 6.4, 1.2, 2.6, at(0, 0.7, -9), STONE)
	k:gem(rgb(255, 224, 130), 1.3, at(3.7, 9, -6.6))
	for _, side in { -1, 1 } do
		k:group(at(0, 9.4, 0, 0, side * 62, 0) * at(0, 0, -6.9), function()
			k:disc(beam, 3.4, 0.6, at(0, 0, 0), WOOD)
			k:disc(rgb(255, 226, 140), 2.6, 0.8, at(0, 0, 0), NEON)
			k:box(beam, 0.4, 2.8, 0.95, at(0, 0, 0), WOOD)
			k:box(beam, 2.8, 0.4, 0.9, at(0, 0, 0), WOOD)
			k:box(red, 3.6, 0.9, 1.4, at(0, -2.1, -0.4))
			for i = -1, 1 do
				k:ball(
					if i == 0 then rgb(255, 230, 110) else rgb(255, 150, 190),
					1,
					at(i * 1.1, -1.4, -0.5)
				)
			end
		end)
	end
	-- Bottes de foin.
	for i, p in { { 9.6, -6 }, { 11.2, -3.2 } } do
		k:cyl(rgb(240, 204, 104), 3.4, 2.8, at(p[1], 1.7, p[2], 90, i * 50, 0), HARD)
		k:cyl(rgb(200, 150, 70), 3.5, 0.5, at(p[1], 1.7, p[2], 90, i * 50, 0))
	end
	k:disc(beam, 1.4, 4, at(0, 24, -6.8), WOOD)
	-- Ailes (elles tournent autour de leur axe : SpinAxis = "Z").
	local blades = Sculpt.model("Ailes", k.parent)
	k:into(blades, function()
		k:group(at(0, 24, -8.6), function()
			local hub = k:ball(GOLD, 2.8, at(0, 0, 0), { shine = 0.28, solid = false })
			blades.PrimaryPart = hub
			for i = 0, 3 do
				k:group(at(0, 0, 0, 0, 0, i * 90), function()
					k:box(
						beam,
						0.7,
						15.6,
						0.7,
						at(0, 7.8, 0),
						{ mat = Enum.Material.Wood, solid = false }
					)
					k:box(rgb(255, 250, 240), 3.4, 11.6, 0.24, at(1.9, 9.4, 0), SOFT)
					k:box(red, 3.44, 1.9, 0.32, at(1.9, 14.2, 0), SOFT)
					for step = 0, 2 do
						k:box(
							beam,
							3.7,
							0.36,
							0.44,
							at(1.9, 4.4 + step * 4, 0),
							{ mat = Enum.Material.Wood, solid = false }
						)
					end
				end)
			end
		end)
	end)
	blades:SetAttribute("SpinAxis", "Z")
	Build.spin(blades, 0.6)
end

-- Montgolfière : ballon rayé, nacelle en osier, sacs de sable et flamme.
function Monuments.balloon(position: Vector3, color: Color3, parent: Instance)
	local k = start("Montgolfiere", parent, CFrame.new(position), false)
	local wicker = rgb(206, 148, 88)
	local envelope = k:oval(color, 14, 15.6, 14, at(0, 0, 0))
	k:oval(color, 9.6, 12, 9.6, at(0, -3, 0))
	for i = 0, 3 do
		k:oval(WHITE, 4.6, 15.9, 14.5, at(0, 0, 0, 0, i * 45, 0))
	end
	k:cyl(rgb(255, 215, 80), 14.4, 1, at(0, -0.4, 0))
	k:oval(rgb(255, 215, 80), 5, 1.6, 5, at(0, 7.4, 0))
	k:cyl(dark(color, 0.2), 4.4, 1, at(0, -8.8, 0))
	k:flame(2, at(0, -10.6, 0))
	for _, x in { -1.7, 1.7 } do
		for _, z in { -1.7, 1.7 } do
			k:cyl(rgb(100, 74, 52), 0.22, 4.4, at(x, -11.2, z))
		end
	end
	k:cyl(wicker, 4.8, 2.8, at(0, -14.4, 0), { mat = Enum.Material.WoodPlanks })
	k:cyl(dark(wicker, 0.2), 5.3, 0.6, at(0, -13, 0))
	around(4, 2.6, -14.4, function(cf)
		k:oval(rgb(232, 214, 176), 1, 1.5, 0.9, cf)
	end, 45)
	local m = k.parent :: Model
	m.PrimaryPart = envelope
	Build.float(m, 3)
end

------------------------------------------------------------------------
-- Eau
------------------------------------------------------------------------

-- Surface d'eau plate et solide (on marche dessus), un peu transparente, avec une couche plus
-- foncée en dessous pour donner de la profondeur (liste de Nephos du 15/12 : « l'eau doit
-- être plate, bug de collision »). center = milieu de la surface.
function Monuments.flatWater(
	center: Vector3,
	diameter: number,
	parent: Instance,
	color: Color3?
): Part
	local water = color or rgb(60, 180, 240)
	local k = Sculpt.new(parent, CFrame.new(center), 1, { shadows = false })
	k:cyl(water:Lerp(rgb(10, 40, 90), 0.45), diameter - 1, 0.4, at(0, -1.2, 0))
	local surface = k:cyl(water, diameter, 0.4, at(0, 0, 0), {
		glass = true,
		alpha = 0.25,
		shine = 0.15,
		solid = true,
		name = "Eau",
	})
	return surface
end

local POND_DEPTH = 10
local POND_SIDES = 18
local POND_WALL = 1.2

-- Étang : un vrai trou dans le sol avec une plage, des nénuphars en fleur, des roseaux, un
-- ponton et une grenouille. Renvoie le demi-côté du trou (WorldSystem découpe le sol là).
function Monuments.pond(position: Vector3, size: number, parent: Instance, shore: Color3?): number
	local k = start("Etang", parent, CFrame.new(position), false)
	local r = size / 2
	local half = r + POND_WALL + 0.6 -- demi-côté du trou carré découpé dans le sol
	local outer = half * math.sqrt(2) + 1.5 -- la plage recouvre les coins du trou
	local sand = shore or rgb(246, 224, 166)
	local step = math.pi * 2 / POND_SIDES
	around(POND_SIDES, 0, 0, function(turn, i)
		k:box(
			rgb(120, 170, 180),
			2 * (r + POND_WALL) * math.tan(step / 2) + 0.2,
			POND_DEPTH,
			POND_WALL,
			turn * at(0, -POND_DEPTH / 2 - 1, -(r + POND_WALL / 2)),
			{
				solid = true,
				name = "Bassin",
			}
		)
		-- Un morceau de plage sur deux un peu plus haut : ils ne clignotent pas.
		local extra = (i % 2) * 0.05
		k:box(
			if i % 2 == 0 then sand else light(sand, 0.06),
			2 * outer * math.tan(step / 2) + 0.2,
			1.1 + extra,
			outer - r + extra,
			turn * at(0, -0.45, -(r + outer) / 2),
			{
				mat = Enum.Material.Sand,
				solid = true,
				name = "Plage",
			}
		)
	end)
	k:cyl(
		rgb(235, 215, 160),
		2 * (r + POND_WALL) / math.cos(step / 2) + 1,
		1,
		at(0, -POND_DEPTH - 1.5, 0),
		{
			solid = true,
			name = "Fond",
		}
	)
	Monuments.flatWater(position + Vector3.new(0, -0.7, 0), 2 * (r + POND_WALL) + 0.4, k.parent)
	-- Nénuphars, chacun à sa hauteur ; un sur deux en fleur, une grenouille sur le premier.
	local lily = rgb(92, 190, 96)
	for i = 1, math.floor(size / 5) do
		local cf = at(0, -0.44 + i * 0.03, 0, 0, i * 137 + random:NextNumber(-20, 20), 0)
			* at(0, 0, -r * random:NextNumber(0.3, 0.72))
		k:cyl(if i % 2 == 0 then lily else light(lily, 0.14), random:NextNumber(3, 4.4), 0.22, cf)
		if i == 1 then
			k:group(cf * at(0, 0.6, 0, 0, 130, 0), function()
				k:oval(rgb(120, 206, 80), 1.6, 1.2, 1.8, at(0, 0, 0))
				k:oval(rgb(246, 250, 210), 1.2, 0.7, 0.8, at(0, -0.1, -0.6))
				for _, side in { -1, 1 } do
					k:ball(rgb(120, 206, 80), 0.7, at(side * 0.45, 0.66, -0.45))
					k:oval(
						rgb(100, 184, 70),
						0.6,
						0.5,
						1.4,
						at(side * 0.85, -0.3, 0.2, 0, side * 24, 0)
					)
				end
				k:eyes(0.45, 0.42, at(0, 0.72, -0.72))
			end)
		elseif i % 2 == 0 then
			k:bloom(
				pick({ rgb(255, 160, 210), WHITE, rgb(255, 206, 120) }),
				1.8,
				cf * at(0.3, 0.24, 0)
			)
		end
	end
	-- Galets et algues au fond, vus à travers l'eau.
	for i = 1, 5 do
		local cf = at(0, -POND_DEPTH - 0.6, 0, 0, i * 72, 0)
			* at(0, 0, -r * random:NextNumber(0.2, 0.75))
		k:oval(if i % 2 == 0 then rgb(150, 152, 165) else rgb(215, 170, 135), 2.4, 1.4, 2, cf)
		k:oval(rgb(60, 170, 90), 0.7, random:NextNumber(4, 7), 0.5, cf * at(1.6, 1.6, 0, 0, 0, 8))
	end
	-- Rochers et roseaux sur la plage.
	for i = 0, 5 do
		local cf = at(0, 0, 0, 0, i * 60 + random:NextNumber(10, 34), 0) * at(0, 0.3, -(r + 2.7))
		if i % 2 == 0 then
			k:oval(rgb(150, 154, 168), 3.2, 2, 2.6, cf, { mat = Enum.Material.Slate, solid = true })
			k:oval(
				rgb(172, 176, 188),
				1.9,
				1.3,
				1.7,
				cf * at(1.8, -0.1, 0.4),
				{ mat = Enum.Material.Slate }
			)
		else
			for j = -1, 1 do
				local h = 4.4 - math.abs(j) * 0.9
				k:cyl(rgb(112, 168, 80), 0.24, h, cf * at(j * 0.7, h / 2, 0, 0, 0, -j * 7))
				k:cyl(rgb(126, 80, 48), 0.6, 1.2, cf * at(j * 0.7 + j * 0.24, h, 0, 0, 0, -j * 7))
			end
		end
	end
	-- Ponton en bois vers le milieu (côté route : un bout sur la plage).
	local plank: Look = { mat = Enum.Material.WoodPlanks, solid = true }
	k:group(at(0, 0, 0, 0, 200, 0), function()
		for i = 0, 3 do
			k:box(
				if i % 2 == 0 then rgb(176, 122, 74) else rgb(196, 140, 88),
				4.2,
				0.4,
				2,
				at(0, 0.5 + (i % 2) * 0.05, -(r + 1.4) + i * 1.9),
				plank
			)
		end
		for _, x in { -2, 2 } do
			k:cyl(rgb(140, 94, 58), 0.7, 3.4, at(x, 0.6, -(r - 4.4)), WOOD_HARD)
			k:ball(rgb(250, 240, 220), 0.8, at(x, 2.4, -(r - 4.4)))
		end
	end)
	return half
end

------------------------------------------------------------------------
-- Arbre ancien
------------------------------------------------------------------------

-- Géant de la forêt : racines, porte et fenêtres dans le tronc, cabane, lianes et lucioles.
function Monuments.ancientTree(position: Vector3, parent: Instance)
	local k = start("ArbreAncien", parent, CFrame.new(position), false)
	local bark = rgb(128, 86, 54)
	local plank = rgb(186, 132, 82)
	k:cyl(bark, 11, 13, at(0, 6.5, 0), WOOD_HARD)
	k:cyl(light(bark, 0.05), 9.4, 13, at(0.3, 18.5, 0, 0, 0, -2), WOOD_HARD)
	k:cyl(bark, 8, 12, at(0.7, 30, 0, 0, 0, -2), WOOD_HARD)
	around(7, 6.2, 1.6, function(cf, i)
		k:oval(dark(bark, 0.12), 4, 5, 10, cf * at(0, 0, -0.6, -16, i * 5 - 14, 0), WOOD)
	end)
	around(6, 5.3, 9, function(cf, i)
		if i ~= 0 then
			k:oval(dark(bark, 0.16), 1.8, 15, 1.4, cf * at(0, 0, 0, 0, 0, i * 3 - 8), WOOD)
		end
	end)
	-- Porte ronde, fenêtres allumées et champignons en étagère.
	k:disc(dark(bark, 0.35), 5.6, 0.7, at(0, 3.6, -5.5), WOOD)
	k:disc(rgb(196, 92, 74), 4.6, 1, at(0, 3.6, -5.55))
	k:ball(GOLD, 0.6, at(-1.4, 3.5, -6.2), METAL)
	for i, p in { { 2.2, 9.6 }, { -2.4, 12.4 } } do
		k:group(at(p[1], p[2], -4.6, 0, p[1] * -11, 0), function()
			k:disc(dark(bark, 0.35), 2.8, 0.9, at(0, 0, 0), WOOD)
			k:disc(rgb(255, 222, 130), 2.1, 1.2, at(0, 0, 0), NEON)
		end)
		k:oval(rgb(240, 110 + i * 40, 80), 3.4, 0.9, 2.6, at(p[1] * -1.2, 7 + i * 3.6, -4.7))
	end
	-- Trois grosses branches et leur feuillage en étages.
	local green = rgb(92, 192, 82)
	for i, spec in { { 70, 13, 33, 17 }, { 190, 13, 35, 18 }, { 310, 12, 31, 15 } } do
		k:group(at(0, 26, 0, 0, spec[1], 0), function()
			k:oval(bark, 3, 16, 3, at(0, 5, -5.5, -46, 0, 0), WOOD)
			k:oval(
				dark(green, 0.16),
				spec[4],
				spec[4] * 0.6,
				spec[4],
				at(0, spec[3] - 27, -spec[2])
			)
			k:oval(
				if i == 2 then light(green, 0.12) else green,
				spec[4] * 0.8,
				spec[4] * 0.6,
				spec[4] * 0.8,
				at(0.6, spec[3] - 24, -spec[2] + 0.6)
			)
		end)
	end
	k:oval(dark(green, 0.14), 32, 15, 31, at(0, 39, 0))
	k:oval(green, 26, 15, 25, at(0.8, 44, 0.6))
	k:oval(light(green, 0.14), 17, 11, 17, at(-1, 50, 0))
	around(5, 13, 41, function(cf, i)
		k:oval(if i % 2 == 0 then light(green, 0.08) else green, 11, 9, 11, cf)
	end, 20)
	-- Cabane : plancher, garde-corps, murs et toit pointu.
	k:cyl(plank, 17, 0.8, at(0.4, 21, 0), { mat = Enum.Material.WoodPlanks, solid = true })
	around(9, 8.1, 22.6, function(cf)
		k:box(dark(plank, 0.15), 0.5, 2.6, 0.5, cf, WOOD)
	end)
	k:ring({ dark(plank, 0.15) }, 8.1, 0.45, 0.45, 9, at(0.4, 23.9, 0, 0, 20, 0), WOOD)
	k:group(at(0.4, 21.4, -6.2), function()
		k:box(light(plank, 0.18), 5, 4.4, 4, at(0, 2.2, 0.8), { mat = Enum.Material.WoodPlanks })
		k:tri(rgb(214, 92, 80), 6.6, 3.4, 5, at(0, 4.4, 0.8))
		k:box(rgb(255, 222, 130), 1.4, 1.4, 0.4, at(0, 2.6, -1.25), NEON)
	end)
	-- Lianes, balançoire et lanternes.
	for i, a in { 30, 120, 230, 320 } do
		local cf = at(0, 0, 0, 0, a, 0) * at(0, 28 - i, -11.5)
		k:cyl(rgb(104, 170, 70), 0.4, 12 + i * 1.6, cf)
		k:gem(rgb(255, 226, 120), 1.7, cf * at(0, -7.2 - i * 0.8, 0))
	end
	local glow = holder(k, 1, at(0, 26, 0))
	Build.particles(glow, rgb(255, 250, 140), {
		Rate = 6,
		Speed = NumberRange.new(0.5, 1.5),
		Lifetime = NumberRange.new(3, 5),
	})
end

------------------------------------------------------------------------
-- Pyramides
------------------------------------------------------------------------

local SAND_LIGHT = rgb(244, 218, 154)
local SAND_DARK = rgb(218, 182, 112)
local TURQUOISE = rgb(40, 200, 200)
local LAPIS = rgb(46, 96, 196)
local CAT = rgb(44, 38, 56)

-- Chat sacré assis, noir et or, sur un socle.
local function sacredCat(k: Kit, cf: CFrame)
	k:group(cf * CFrame.new(), function()
		k:box(GOLD, 3, 1, 3, at(0, 0.5, 0), GOLD_HARD)
		k:oval(CAT, 2.5, 3.8, 2.6, at(0, 2.7, 0.3), { solid = true, shine = 0.14 })
		k:oval(CAT, 2.2, 2.2, 2, at(0, 5.2, -0.2), { shine = 0.14 })
		k:cyl(GOLD, 2.1, 0.5, at(0, 4.2, 0), METAL)
		k:gem(TURQUOISE, 0.7, at(0, 3.9, -1.1))
		for _, side in { -1, 1 } do
			k:tri(CAT, 0.9, 1.3, 0.5, at(side * 0.62, 5.9, -0.1, 0, 0, side * -10))
			k:oval(
				rgb(120, 255, 200),
				0.5,
				0.34,
				0.2,
				at(side * 0.45, 5.35, -1.12, 0, 0, side * 18),
				NEON
			)
			k:oval(CAT, 0.8, 2.6, 0.9, at(side * 0.6, 2.1, -1), { shine = 0.14 })
		end
		k:tube({ CAT }, { 0.3, 0.28, 0.26 }, 3, 60, at(1.1, 1.2, 1.3, 40, 0, -20))
	end)
end

-- Salle décorée à l'intérieur des pyramides : sol en damier, tapis, colonnes en fleur de
-- lotus, sarcophage, trésors, chats sacrés, vases, torches et frises lumineuses.
-- mode = "temple" (Red Canyon) : le Temple de Midas, pas de sarcophage sur l'estrade (le
-- présentoir du pet Midas Cursed y est posé par TempleSystem, et l'autel au milieu).
local function pyramidRoom(k: Kit, mode: string?)
	for ix = -3, 2 do
		for iz = -3, 2 do
			k:box(
				if (ix + iz) % 2 == 0 then SAND_LIGHT else SAND_DARK,
				10,
				0.4,
				10,
				at((ix + 0.5) * 10, 0.2, (iz + 0.5) * 10),
				SAND
			)
		end
	end
	-- Tapis rouge bordé d'or, de la porte jusqu'à l'estrade.
	k:box(rgb(196, 44, 64), 7, 0.2, 47, at(0, 0.5, -10.5), SOFT)
	for _, x in { -3.8, 3.8 } do
		k:box(GOLD, 0.6, 0.22, 47, at(x, 0.51, -10.5), { shine = 0.28, solid = false })
	end
	-- Colonnes : socle, fût peint, chapiteau en lotus.
	for _, z in { -24, -10, 4 } do
		for _, x in { -11, 11 } do
			k:group(at(x, 0.4, z), function()
				k:box(SAND_DARK, 4.2, 1, 4.2, at(0, 0.5, 0), SAND)
				k:cyl(SAND_LIGHT, 2.8, 16, at(0, 9, 0), SAND)
				for i, y in { 3, 9, 14.6 } do
					k:cyl(if i == 2 then LAPIS else TURQUOISE, 3.1, 0.9, at(0, y, 0), SOFT)
				end
				around(6, 1.5, 17.2, function(cf, i)
					k:oval(
						if i % 2 == 0 then TURQUOISE else GOLD,
						1.7,
						3.4,
						0.7,
						cf * at(0, 0, 0, -24, 0, 0),
						SOFT
					)
				end)
				k:box(GOLD, 4.4, 0.9, 4.4, at(0, 19.1, 0), GOLD_HARD)
			end)
		end
	end
	-- Estrade au fond, et le sarcophage doré (sauf dans le temple).
	k:box(SAND_DARK, 14, 1.2, 10, at(0, 1, 20), SAND)
	if mode == nil then
		k:group(at(0, 1.6, 20), function()
			k:box(GOLD, 6, 2.4, 9, at(0, 1.2, 0), GOLD_HARD)
			k:oval(GOLD, 5.6, 3.4, 8.8, at(0, 2.4, 0), { shine = 0.28, solid = false })
			for i, z in { -0.6, 0.9, 2.4 } do
				k:box(
					if i % 2 == 0 then TURQUOISE else LAPIS,
					5.2,
					0.5,
					0.7,
					at(0, 3.5 - i * 0.12, z),
					SOFT
				)
			end
			-- Masque du pharaon : coiffe rayée et visage.
			k:oval(LAPIS, 4.4, 2.6, 3.4, at(0, 3.4, -2.7), SOFT)
			k:oval(
				light(GOLD, 0.2),
				2.5,
				2,
				2.4,
				at(0, 4.2, -2.7),
				{ shine = 0.2, solid = false, smooth = true }
			)
			for _, side in { -1, 1 } do
				k:oval(INK, 0.6, 0.3, 0.34, at(side * 0.55, 5.1, -2.9), SOFT)
			end
		end)
	end
	for _, x in { -10, 10 } do
		sacredCat(k, at(x, 0.4, 18))
	end
	-- Trésors dans les coins du fond : coffre ouvert, tas de pièces et pierres.
	for _, x in { -19, 19 } do
		k:group(at(x, 0.4, 20), function()
			k:oval(GOLD, 8, 4, 7, at(0, 0.4, 0), GOLD_HARD)
			k:coins(4, 9, 1.8, at(0, 1.6, -1.4))
			for i, c in { rgb(255, 60, 90), rgb(60, 200, 255), rgb(120, 255, 120) } do
				k:gem(c, 1.5, at(-3.4 + i * 1.6, 2.9 - (i % 2) * 0.4, -1.4))
			end
			k:cyl(GOLD, 1.7, 1.6, at(1.8, 3, 0.6, 14, 0, 10), METAL)
			k:cyl(GOLD, 1.1, 0.5, at(2, 2, 0.4), METAL)
		end)
	end
	-- Vases peints le long des murs.
	for _, spot in { { -26, -18 }, { 26, -18 }, { -26, 2 }, { 26, 2 } } do
		k:group(at(spot[1], 0.4, spot[2]), function()
			local clay = rgb(208, 118, 68)
			k:oval(clay, 2.9, 3.6, 2.9, at(0, 1.7, 0), HARD)
			k:cyl(TURQUOISE, 2.96, 0.6, at(0, 1.9, 0), SOFT)
			k:cyl(clay, 1.3, 1.2, at(0, 3.7, 0), SOFT)
			k:cyl(GOLD, 1.8, 0.4, at(0, 4.3, 0), METAL)
		end)
	end
	-- Torches.
	for _, x in { -24, 24 } do
		for _, z in { -28, 12 } do
			k:cyl(rgb(96, 66, 44), 1, 5.6, at(x, 3.2, z), WOOD_HARD)
			k:cyl(GOLD, 2, 0.8, at(x, 6.2, z), METAL)
			local flame = k:oval(rgb(255, 170, 50), 1.5, 2.4, 1.5, at(x, 7.6, z), NEON)
			k:oval(rgb(255, 232, 130), 0.8, 1.3, 0.8, at(x, 7.4, z - 0.45), NEON)
			Build.light(flame, rgb(255, 180, 90), 22, 1.6)
			Build.particles(flame, rgb(255, 150, 50), { Rate = 10, Speed = NumberRange.new(1, 2) })
		end
	end
	-- Frises lumineuses sur les murs et soleil doré au plafond.
	for _, side in { -1, 1 } do
		k:box(light(TURQUOISE, 0.3), 0.3, 1.2, 40, at(side * 26.3, 12, 0), NEON)
		for i = -3, 3 do
			k:box(GOLD, 0.44, 1.5, 1.5, at(side * 26.3, 9.6, i * 5.5, 45, 0, 0), NEON)
		end
	end
	for i = -4, 4 do
		k:box(
			if i % 2 == 0 then GOLD else TURQUOISE,
			1.4,
			1.4,
			0.3,
			at(i * 4, 12, 26.3, 0, 0, 45),
			NEON
		)
	end
	local sun = k:ball(rgb(255, 220, 120), 3, at(0, 18, 0), NEON)
	around(6, 2.4, 18, function(cf)
		k:oval(GOLD, 0.6, 0.6, 1.8, cf * at(0, 0, -0.4), NEON)
	end)
	Build.light(sun, rgb(255, 215, 150), 45, 1.4)
end

-- Pyramide à marches, creuse, avec sa salle décorée (porte côté -Z). mode : voir pyramidRoom.
function Monuments.pyramid(position: Vector3, parent: Instance, mode: string?)
	local k = start("Pyramide", parent, CFrame.new(position), true)
	local m = k.parent :: Model
	-- Place à garder libre devant la porte (un cactus la bouchait, vu le 21/12 ; WorldSystem).
	m:SetAttribute("Devant", position + Vector3.new(0, 0, -52))
	local layers = 10
	local roomLayers = 4 -- 4 étages de 5 = salle de 20 de haut
	local edge = rgb(252, 228, 166)
	for i = 0, layers - 1 do
		local size = 80 - i * 7.5
		local color = if i % 2 == 0 then rgb(240, 205, 122) else rgb(224, 186, 102)
		local y = 2.5 + i * 5
		if i < roomLayers then
			-- Murs épais autour de la salle, avec une porte dans le mur -Z. Chaque marche a un
			-- bord clair qui dépasse un peu.
			local thick = 6
			local lip = size + 0.9
			for _, side in { -1, 1 } do
				k:box(color, thick, 5, size, at(side * (size - thick) / 2, y, 0), SAND)
				k:box(edge, 1.6, 1, lip, at(side * (lip - 1.6) / 2, y + 2.08, 0), SAND)
			end
			k:box(color, size - thick * 2, 5, thick, at(0, y, (size - thick) / 2), SAND)
			k:box(edge, lip - 3.2, 1.04, 1.6, at(0, y + 2.09, (lip - 1.6) / 2), SAND)
			local door = 10
			if i < 2 then
				for _, side in { -1, 1 } do
					local w = (size - thick * 2 - door) / 2
					k:box(
						color,
						w,
						5,
						thick,
						at(side * (door / 2 + w / 2), y, -(size - thick) / 2),
						SAND
					)
					local lw = (lip - 3.2 - 14.6) / 2
					k:box(
						edge,
						lw,
						1.04,
						1.6,
						at(side * (7.3 + lw / 2), y + 2.09, -(lip - 1.6) / 2),
						SAND
					)
				end
			else
				k:box(color, size - thick * 2, 5, thick, at(0, y, -(size - thick) / 2), SAND)
				k:box(edge, lip - 3.2, 1.04, 1.6, at(0, y + 2.09, -(lip - 1.6) / 2), SAND)
			end
		else
			-- Décalé de 0,03 : le plafond ne tremble plus contre le haut des murs (contrôle
			-- du 20/12, faces au même niveau à y = 20).
			local lift = 0.03 * (i - roomLayers + 1)
			k:box(color, size, 5, size, at(0, y + lift, 0), SAND)
			k:box(edge, size + 0.9, 1, size + 0.9, at(0, y + 2.06 + lift, 0), SAND)
		end
	end
	-- Pointe en or : socle turquoise, pyramide dorée et soleil qui brille.
	k:box(TURQUOISE, 6.6, 1.4, 6.6, at(0, 51.2, 0), HARD)
	for i = 0, 3 do
		k:wedge(GOLD, 6, 5.6, 3, at(0, 54.6, 0, 0, i * 90, 0) * at(0, 0, -1.5), GOLD_HARD)
	end
	local top = k:ball(rgb(255, 224, 110), 2.8, at(0, 58.6, 0), NEON)
	Build.particles(top, rgb(255, 220, 100), { Rate = 8 })
	-- Entrée : un couloir avec deux murs et un toit, de la face de la pyramide à la salle.
	-- (Murs à 5,95 et cadre à 5,5 : pas au même niveau que le mur de la pyramide, à 5.)
	local entrance = rgb(214, 172, 94)
	for _, side in { -1, 1 } do
		k:box(entrance, 2, 12, 8.5, at(side * 5.95, 6, -37.25), SAND)
	end
	k:box(entrance, 14, 2.4, 8.5, at(0, 12.6, -37.25), SAND)
	k:box(edge, 15.4, 1.4, 4, at(0, 14.4, -39.9), SAND)
	-- Soleil ailé au-dessus de la porte.
	k:disc(GOLD, 5, 1.2, at(0, 17.2, -40.4), METAL)
	k:disc(rgb(255, 110, 70), 3.4, 1.5, at(0, 17.2, -40.4), NEON)
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			k:oval(
				({ TURQUOISE, GOLD, LAPIS })[i + 1],
				6 - i,
				1.3,
				0.9,
				at(
					side * (4.6 - i * 0.5),
					17.9 - i * 1.1,
					-40.4 + i * 0.1,
					0,
					0,
					side * (16 - i * 6)
				),
				SOFT
			)
		end
		-- Colonnes de la porte et chats de garde.
		k:cyl(SAND_LIGHT, 2, 11, at(side * 6.2, 5.5, -42.4), SAND)
		for i, y in { 2.6, 5.6, 8.6 } do
			k:cyl(if i == 2 then LAPIS else TURQUOISE, 2.24, 0.8, at(side * 6.2, y, -42.4), SOFT)
		end
		k:box(GOLD, 3, 1.1, 3, at(side * 6.2, 11.4, -42.4), GOLD_HARD)
		sacredCat(k, at(side * 12.4, 0, -43.4))
		k:oval(rgb(255, 230, 168), 16, 3, 9, at(side * 33, 0, -40), SOFT)
	end
	-- (Elle finit à 12,1 : l'enseigne du temple est juste au-dessus, voir TempleSystem.)
	k:box(GOLD, 14.6, 1.2, 1.5, at(0, 11.5, -42.2), GOLD_HARD)
	pyramidRoom(k, mode)
end

-- Mesa du canyon : grands plateaux de roche en couches et une petite arche naturelle.
function Monuments.mesa(position: Vector3, height: number, width: number, parent: Instance)
	local k = start("Mesa", parent, CFrame.new(position), true)
	local tones = {
		rgb(190, 92, 60),
		rgb(226, 132, 84),
		rgb(168, 80, 56),
		rgb(240, 166, 112),
		rgb(204, 106, 70),
	}
	local layers = 6
	local h = height / layers
	for i = 0, layers - 1 do
		local w = width * (1 - i * 0.105) * (if i % 2 == 0 then 1 else 0.93)
		-- Deux blocs tournés : le plateau a huit coins.
		for turn = 0, 1 do
			local extra = turn * 0.08
			k:box(
				if turn == 0 then tones[i % 5 + 1] else light(tones[i % 5 + 1], 0.05),
				w * 0.9,
				h + 0.4 + extra,
				w * 0.9,
				at(0, h * (i + 0.5), 0, 0, turn * 45 + i * 7, 0),
				SAND
			)
		end
	end
	local top = height
	k:cyl(rgb(196, 176, 92), width * 0.4, 0.9, at(0, top + 0.2, 0), SOFT)
	for i = 0, 2 do
		local cf = at(0, top, 0, 0, i * 120 + 20, 0) * at(0, 0, -width * 0.12)
		k:oval(rgb(94, 176, 100), 1.8, 6 - i, 1.8, cf * at(0, 2.4, 0), SOFT)
		k:oval(rgb(255, 130, 170), 1, 0.8, 1, cf * at(0, 5.4 - i * 0.5, 0), SOFT)
	end
	-- Éboulis au pied et arche naturelle devant.
	for i = 0, 4 do
		k:box(
			tones[i % 5 + 1],
			6 - i * 0.6,
			4.4,
			5,
			at(0, 0, 0, 0, i * 72 + 30, 0) * at(0, 1.4, -width * 0.53, i * 9, i * 30, 8),
			SAND
		)
	end
end

------------------------------------------------------------------------
-- Neige
------------------------------------------------------------------------

local SNOW = rgb(250, 252, 255)
local ICE: Look = { glass = true, alpha = 0.12, shine = 0.22 }

-- Tour ronde du château : murs de glace, couronne de créneaux, toit pointu, drapeau.
local function iceTower(k: Kit, cf: CFrame, d: number, h: number, roof: Color3)
	local ice, iceDark = rgb(212, 240, 255), rgb(150, 204, 245)
	k:group(cf * CFrame.new(), function()
		k:cyl(iceDark, d * 1.14, 2.4, at(0, 1.2, 0), HARD)
		k:cyl(ice, d, h, at(0, h / 2, 0), { solid = true, shine = 0.14 })
		k:cyl(iceDark, d * 1.03, 0.9, at(0, h * 0.5, 0))
		k:cyl(iceDark, d * 1.18, 1.8, at(0, h + 0.6, 0), HARD)
		around(8, d * 0.55, h + 2.3, function(piece)
			k:box(ice, d * 0.24, 1.9, d * 0.12, piece)
		end)
		k:cone(roof, d * 1.12, d * 1.15, at(0, h + 1.5, 0), 10)
		k:cone(SNOW, d * 0.62, d * 0.66, at(0, h + 1.5 + d * 0.53, 0), 10)
		k:cyl(GOLD, 0.4, 5, at(0, h + 1.5 + d * 1.3, 0), METAL)
		k:tri(rgb(255, 110, 150), 2, 3.4, 0.2, at(0.2, h + 2.9 + d * 1.3, 0, 0, 0, -90))
		-- Stalactites sous les créneaux.
		around(6, d * 0.53, h - 1.2, function(piece, i)
			k:oval(SNOW, 1.1, 2.6 + (i % 3), 1, piece)
		end)
	end)
end

-- Fenêtre en ogive allumée, tournée vers -Z.
local function iceWindow(k: Kit, cf: CFrame, w: number, h: number)
	local glow = rgb(150, 236, 255)
	k:box(rgb(120, 180, 235), w + 0.9, h + 0.5, 0.5, cf * at(0, 0, 0.1), SOFT)
	k:box(glow, w, h, 0.7, cf, NEON)
	k:disc(glow, w, 0.76, cf * at(0, h / 2, 0), NEON)
end

-- Château de glace : donjon, grande tour, 4 tours rondes, pont-levis, douves et cristaux. Il
-- regarde la route (+X).
function Monuments.iceCastle(position: Vector3, parent: Instance)
	local k =
		start("ChateauDeGlace", parent, CFrame.lookAt(position, position + Vector3.xAxis), true)
	local ice, iceDark = rgb(212, 240, 255), rgb(150, 204, 245)
	local roof = rgb(92, 146, 250)
	k:box(SNOW, 54, 1.4, 46, at(0, 0.7, 0), HARD)
	k:box(iceDark, 50, 2.6, 42, at(0, 1.3, 0), HARD)
	k:box(ice, 38, 18, 30, at(0, 11, 0), { solid = true, shine = 0.14 })
	k:box(iceDark, 39, 1.2, 31, at(0, 10.4, 0), SOFT)
	k:box(iceDark, 40, 1.6, 32, at(0, 19.6, 0), HARD)
	k:box(SNOW, 36, 1, 28, at(0, 20.5, 0), HARD)
	-- Créneaux coiffés de neige.
	for x = -15, 15, 6 do
		for _, z in { -15, 15 } do
			k:box(ice, 3.2, 2.6, 1.8, at(x, 21.6, z), HARD)
			k:oval(SNOW, 3.5, 1.1, 2.1, at(x, 22.9, z), SOFT)
		end
	end
	for z = -9, 9, 6 do
		for _, x in { -19, 19 } do
			k:box(ice, 1.8, 2.6, 3.2, at(x, 21.6, z), HARD)
		end
	end
	-- Grande tour au milieu, son étoile de glace et ses fenêtres.
	iceTower(k, at(0, 20, 3), 15, 17, roof)
	local star = k:ball(rgb(170, 238, 255), 3, at(0, 62.4, 3), NEON)
	k:star(rgb(225, 250, 255), 6.4, 0.8, at(0, 62.4, 3), NEON)
	Build.particles(star, rgb(220, 245, 255), { Rate = 10 })
	Build.light(star, rgb(180, 230, 255), 40, 2)
	iceWindow(k, at(0, 29, -4.6), 2.4, 3.6)
	for _, x in { -20, 20 } do
		for _, z in { -16, 16 } do
			iceTower(k, at(x, 0, z), 10, 27, roof)
			if z < 0 then
				iceWindow(k, at(x, 11, z - 5.1), 1.8, 3)
				iceWindow(k, at(x, 20, z - 5.1), 1.8, 3)
			end
		end
	end
	-- Grande porte en ogive, herse et pont.
	k:box(iceDark, 13, 12, 1.4, at(0, 8, -15.4), HARD)
	k:disc(iceDark, 13, 1.4, at(0, 13.6, -15.4), HARD)
	k:box(rgb(66, 112, 196), 8.4, 10.4, 1.5, at(0, 7.4, -15.8), HARD)
	k:disc(rgb(66, 112, 196), 8.4, 1.5, at(0, 12.6, -15.8), HARD)
	for i = -1, 1 do
		k:box(GOLD, 0.5, 12.5, 0.4, at(i * 2.3, 8.6, -16.7), METAL)
		k:box(GOLD, 8, 0.5, 0.5, at(0, 6 + i * 3, -16.7), METAL)
	end
	k:crystal(rgb(190, 240, 255), 1.6, 5, at(0, 17.4, -16.4), { neon = true, alpha = 0.05 })
	for _, x in { -13, 13 } do
		iceWindow(k, at(x, 6.6, -15.2), 2.4, 3.4)
		iceWindow(k, at(x, 14.2, -15.2), 2.4, 3.4)
		-- Étendards.
		k:box(rgb(255, 110, 150), 3, 7, 0.3, at(x * 0.62, 12.6, -15.4), SOFT)
		k:tri(rgb(255, 110, 150), 3, 2, 0.34, at(x * 0.62, 9.1, -15.4, 0, 0, 180), SOFT)
		k:star(WHITE, 1.9, 0.3, at(x * 0.62, 13, -15.66), SOFT)
	end
	for _, x in { -19.1, 19.1 } do
		for _, z in { -6, 6 } do
			iceWindow(k, at(x, 12, z, 0, if x < 0 then 90 else -90, 0), 2.4, 3.4)
		end
	end
	-- Allée de glace vers la route, bordée de congères et de cristaux.
	k:box(iceDark, 8, 0.3, 48, at(0, 0.15, -46), HARD)
	k:box(light(iceDark, 0.4), 5.6, 0.34, 47.6, at(0, 0.16, -46), HARD)
	for _, side in { -1, 1 } do
		for i = 0, 3 do
			k:oval(SNOW, 4.4, 2.2 - (i % 2) * 0.6, 8, at(side * 5.6, 0.2, -29 - i * 11), SOFT)
		end
		k:crystal(rgb(168, 228, 255), 2.6, 11, at(side * 24, 0, -25, -8, 20, side * 10), ICE)
		k:crystal(rgb(205, 244, 255), 1.9, 7, at(side * 27, 0, -23, 0, 50, side * -20), ICE)
		k:crystal(rgb(168, 228, 255), 1.6, 5.4, at(side * 21.6, 0, -27, -20, 0, side * 14), ICE)
	end
end

-- Igloo : dôme en blocs de neige, entrée en tunnel, lanterne, traîneau et trou de pêche.
function Monuments.igloo(position: Vector3, parent: Instance)
	local k = start("Igloo", parent, CFrame.new(position), false)
	local shade = rgb(204, 224, 244)
	k:oval(SNOW, 23, 19, 23, at(0, 0, 0), HARD)
	-- Joints des blocs de neige.
	for i, spec in { { 2, 22.7 }, { 4.6, 20.3 }, { 7, 15.7 } } do
		k:cyl(shade, spec[2], 0.3, at(0, spec[1], 0))
		-- Joints debout, penchés comme le dôme à cette hauteur.
		local lean = ({ 23, 43, 63 })[i]
		around(8, ({ 10.7, 9.05, 6 })[i], spec[1] + 1.12, function(cf)
			k:box(shade, 0.3, 2.6, 0.5, cf * at(0, 0, 0, lean, 0, 0))
		end, i * 22)
	end
	-- Entrée en tunnel.
	k:disc(SNOW, 9.4, 7, at(0, 2, -11), HARD)
	k:disc(shade, 9.8, 1.6, at(0, 2, -14.2), HARD)
	k:disc(rgb(70, 92, 140), 6.6, 1.9, at(0, 1.6, -14.2))
	k:disc(rgb(255, 214, 130), 4.6, 2, at(0, 1.4, -14.2), NEON)
	for i = -2, 2 do
		k:oval(
			rgb(186, 230, 255),
			0.6,
			1.8 - math.abs(i) * 0.3,
			0.6,
			at(i * 1.3, 4.9 - math.abs(i) * 0.5, -15.2)
		)
	end
	k:oval(SNOW, 30, 1.8, 30, at(0, 0, 0))
	-- Fanion au sommet et lanterne.
	k:cyl(rgb(140, 96, 60), 0.4, 5, at(0, 11.4, 0), WOOD)
	k:tri(rgb(255, 96, 110), 2, 3.4, 0.2, at(0.2, 12.8, 0, 0, 0, -90))
	k:gem(rgb(255, 220, 120), 1.6, at(-6, 3, -13.6))
	k:cyl(rgb(110, 90, 80), 0.4, 3, at(-6, 1.2, -13.6))
	-- Traîneau et trou de pêche.
	k:group(at(9, 0.8, -12, 0, 24, 0), function()
		for i = -1, 1 do
			k:box(rgb(206, 140, 84), 0.9, 0.3, 6, at(i * 1.1, 0.8, 0), WOOD)
		end
		for _, side in { -1, 1 } do
			k:box(rgb(214, 70, 76), 0.4, 0.4, 6.6, at(side * 1.3, 0, 0))
			k:oval(rgb(214, 70, 76), 0.42, 1.6, 0.8, at(side * 1.3, 0.6, -3.4, -30, 0, 0))
		end
	end)
	k:cyl(shade, 5, 0.5, at(-13, 0.25, -9))
	k:cyl(rgb(50, 130, 200), 3.8, 0.6, at(-13, 0.25, -9))
	k:oval(rgb(255, 160, 80), 1.6, 0.7, 0.8, at(-13, 0.8, -9, 0, 40, 30))
end

------------------------------------------------------------------------
-- Cristaux et récif
------------------------------------------------------------------------

-- Arche de cristal : des cristaux de deux couleurs plantés en arc-en-ciel, sur deux rochers.
function Monuments.crystalArch(position: Vector3, parent: Instance)
	local k = start("ArcheDeCristal", parent, CFrame.new(position), false)
	local colors = { rgb(186, 116, 255), rgb(126, 212, 255), rgb(255, 146, 232) }
	local n = 13
	for i = 0, n do
		local a = i / n * 180
		local cf = at(0, 0, 0, 0, 0, a - 90) * at(0, 25, 0)
		local color = colors[i % 3 + 1]
		k:box(
			dark(color, 0.3),
			6.4,
			4,
			4.4 + (i % 2) * 0.2,
			cf * at(0, -0.6, 0, 0, i * 20, 0),
			STONE
		)
		k:crystal(
			color,
			2.9,
			7.6 + (i % 3) * 1.6,
			cf * at(0, 0.6, 0, (i % 3 - 1) * 9, i * 32, (i % 2) * 16 - 8),
			{ neon = true, alpha = 0.08 }
		)
		if i % 4 == 0 then
			local spark = holder(k, 2, cf)
			Build.particles(spark, color, { Rate = 3 })
		end
	end
	for _, side in { -1, 1 } do
		k:oval(rgb(104, 88, 146), 13, 7, 11, at(side * 25, 0, 0), HARD)
		k:crystal(colors[2], 2.2, 7, at(side * 29, 1.6, -3, -14, 20, side * -22), ICE)
		k:crystal(colors[3], 1.7, 5, at(side * 21.5, 1.6, -3.4, -20, 40, side * 18), ICE)
	end
	k:gem(rgb(255, 235, 255), 4.4, at(0, 17, 0))
end

-- Méduse lumineuse qui flotte au-dessus du récif.
function Monuments.jellyfish(position: Vector3, parent: Instance)
	local size = random:NextNumber(0.9, 1.7)
	local k = start("Meduse", parent, CFrame.new(position), false, size)
	local color = pick({ rgb(150, 255, 225), rgb(255, 160, 225), rgb(170, 190, 255) })
	local bell = k:oval(color, 4, 2.8, 4, at(0, 0, 0), { neon = true, alpha = 0.25 })
	k:oval(light(color, 0.5), 2.2, 1.6, 2.2, at(0, 0.2, 0), NEON)
	k:cyl(light(color, 0.3), 3.9, 0.4, at(0, -0.5, 0), { alpha = 0.1 })
	around(6, 1.3, -2.2, function(cf, i)
		k:oval(
			light(color, 0.25),
			0.34,
			3.4 + (i % 3) * 0.7,
			0.34,
			cf * at(0, 0, 0, 0, 0, (i % 3 - 1) * 9),
			{ neon = true, alpha = 0.2 }
		)
	end)
	Build.light(bell, color, 14, 1)
	local m = k.parent :: Model
	m.PrimaryPart = bell
	Build.float(m, random:NextNumber(2, 5))
end

-- Jardin de corail géant : tubes, éventails, coraux cerveaux et un bénitier avec sa perle.
function Monuments.coralGarden(position: Vector3, parent: Instance)
	local k = start("CorailGeant", parent, CFrame.new(position), false)
	local colors = { rgb(255, 108, 146), rgb(255, 162, 70), rgb(182, 116, 255), rgb(84, 220, 202) }
	for i = 0, 6 do
		local c = colors[i % 4 + 1]
		k:group(at(0, 0, 0, 0, i * 51 + 12, 0) * at(0, 0, -(8 + (i % 3) * 6)), function()
			k:oval(rgb(222, 196, 172), 9, 3, 8, at(0, 0, 0), HARD)
			if i % 3 == 0 then
				-- Corail en tubes, solide au milieu.
				local h = random:NextNumber(14, 22)
				k:cyl(c, 3, h, at(0, h / 2, 0), HARD)
				k:oval(light(c, 0.4), 4, 2.6, 4, at(0, h, 0))
				for j = 0, 3 do
					local tip = k:tube(
						{ c },
						{ 1.4, 1.2, 1 },
						8,
						34,
						at(0, h * (0.3 + j * 0.14), 0, 0, j * 100, 0) * at(0, 0, 0, 50, 0, 0)
					)
					k:ball(light(c, 0.4), 2.8, tip)
				end
			elseif i % 3 == 1 then
				-- Éventail.
				for j = -2, 2 do
					k:oval(
						if j % 2 == 0 then c else light(c, 0.2),
						3.4,
						15 - math.abs(j) * 1.6,
						1.4,
						at(0, 1, 0, 0, 0, j * 22) * at(0, 7, j * 0.1)
					)
				end
				k:oval(dark(c, 0.12), 3, 5, 2.6, at(0, 2, 0))
			else
				-- Corail cerveau.
				k:oval(c, 9, 8, 9, at(0, 2.6, 0), HARD)
				for j = 0, 3 do
					k:oval(light(c, 0.28), 1.2, 8.2, 9.3, at(0, 2.64, 0, 0, j * 45, 0))
				end
			end
		end)
	end
	-- Bénitier et sa perle.
	k:group(at(0, 0, 30), function()
		local shell = rgb(255, 206, 222)
		k:oval(shell, 18, 5, 14, at(0, 1.8, 0), HARD)
		k:oval(rgb(255, 238, 242), 15, 2.4, 11, at(0, 3.6, 0))
		for i = -3, 3 do
			k:oval(
				if i % 2 == 0 then shell else light(shell, 0.4),
				3.4,
				13 - math.abs(i),
				2.2,
				at(0, 3, 5.4, 16, 0, i * 17) * at(0, 5.4, 0)
			)
		end
		local pearl = k:ball(WHITE, 5, at(0, 6.2, 0), NEON)
		Build.light(pearl, rgb(255, 240, 255), 18, 1.5)
		Build.particles(pearl, WHITE, { Rate = 4 })
	end)
	-- Algues et étoiles de mer.
	for i = 0, 4 do
		local cf = at(0, 0, 0, 0, i * 72 + 40, 0) * at(0, 0, -24)
		k:tube({ rgb(66, 190, 120) }, { 0.7, 0.6, 0.5, 0.36 }, 10, 26, cf)
		k:star(rgb(255, 170, 90), 2.6, 0.5, cf * at(2.4, 0.4, 0, 90, 0, i * 30))
	end
end

------------------------------------------------------------------------
-- Terres de lave
------------------------------------------------------------------------

-- Volcan : montagne à facettes, cratère en rochers, coulées de lave et blocs tombés au pied.
function Monuments.volcano(position: Vector3, parent: Instance)
	local k = start("Volcan", parent, CFrame.new(position), true)
	local height, radius = 92, 72
	local rock = rgb(78, 62, 66)
	local slopes = k:cone(rock, radius * 2, height, at(0, 0, 0), 20, HARD)
	for i, slope in slopes do
		if i % 3 == 0 then
			slope.Color = light(rock, 0.08)
		elseif i % 3 == 1 then
			slope.Color = dark(rock, 0.18)
		end
	end
	-- Dôme de lave au sommet : il crache des boules de lave (HazardSystem) et y toucher tue.
	local crater =
		k:ball(rgb(255, 110, 30), 18, at(0, height - 7, 0), { neon = true, solid = true })
	CollectionService:AddTag(crater, "Volcano")
	crater:SetAttribute("Deadly", true)
	CollectionService:AddTag(crater, "Lava")
	Build.particles(crater, rgb(255, 140, 40), {
		Rate = 25,
		Speed = NumberRange.new(10, 20),
		Lifetime = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -8, 0),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.5),
			NumberSequenceKeypoint.new(1, 0),
		}),
	})
	local smoke = Instance.new("Smoke")
	smoke.Color = rgb(80, 70, 70)
	smoke.Size = 30
	smoke.RiseVelocity = 15
	smoke.Opacity = 0.15
	smoke.Parent = crater
	Build.light(crater, rgb(255, 120, 40), 60, 3)
	k:oval(rgb(255, 206, 80), 9, 5, 9, at(0, height + 0.8, 0), NEON)
	-- Bord du cratère : rochers de travers, pas tous de la même hauteur.
	around(9, 11.5, height - 9, function(cf, i)
		k:box(
			if i % 2 == 0 then dark(rock, 0.2) else light(rock, 0.06),
			8.6,
			8 + (i * 5 % 4) * 2,
			5,
			cf * at(0, 0, 0, 14, i * 8, (i % 3 - 1) * 9),
			STONE
		)
	end)
	-- Coulées de lave posées sur 4 faces du cône (elles tuent aussi), plus claires au milieu.
	for i, slope in slopes do
		local dir = ((slope.Position - position) * Vector3.new(1, 0, 1)).Unit
		local normal = (dir * height + Vector3.yAxis * radius).Unit
		if i % 5 == 3 then
			local high = position + dir * 8 + Vector3.yAxis * height * (1 - 8 / radius)
			local low = position + dir * (radius - 2) + Vector3.yAxis * height * (2 / radius)
			local flow = Build.part({
				Name = "CouleeDeLave",
				Size = Vector3.new(6, 0.5, (high - low).Magnitude),
				CFrame = CFrame.lookAt((high + low) / 2 + normal * 0.35, low + normal * 0.35),
				Color = rgb(255, 112, 28),
				Material = Enum.Material.Neon,
				CanCollide = false,
				CastShadow = false,
			}, k.parent)
			flow:SetAttribute("Deadly", true)
			CollectionService:AddTag(flow, "Lava")
			Build.part({
				Size = Vector3.new(2.4, 0.5, (high - low).Magnitude * 0.96),
				CFrame = flow.CFrame * CFrame.new(0, 0.14, 0),
				Color = rgb(255, 206, 80),
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
			}, k.parent)
		elseif i % 5 == 0 or i % 5 == 1 then
			-- Arêtes de basalte qui sortent de la pente.
			local share = if i % 2 == 0 then 0.34 else 0.6
			local spot = position + dir * radius * share + Vector3.yAxis * height * (1 - share)
			local ledge = CFrame.lookAt(spot, spot + dir)
			Build.part({
				Name = "Arete",
				Size = Vector3.new(9, 13, 7),
				CFrame = ledge * CFrame.Angles(math.rad(-20), math.rad(i * 13), math.rad(8)),
				Color = if i % 2 == 0 then dark(rock, 0.22) else light(rock, 0.1),
				Material = Enum.Material.Slate,
			}, k.parent)
		end
	end
	-- Rochers tombés et fumerolles au pied.
	for i = 0, 6 do
		local cf = at(0, 0, 0, 0, i * 51 + 14, 0) * at(0, 0, -radius * 0.985)
		k:box(
			if i % 2 == 0 then rock else dark(rock, 0.2),
			7 + i % 3,
			6,
			6,
			cf * at(0, 1.6, 0, i * 11, i * 33, 9),
			STONE
		)
		k:oval(rgb(255, 130, 40), 4, 0.8, 3, cf * at(4, 0.2, -3), NEON)
	end
end

-- Pic d'obsidienne : lames noires et violettes avec une veine qui brille.
function Monuments.obsidianSpike(position: Vector3, parent: Instance)
	local k = start(
		"PicObsidienne",
		parent,
		CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6), 0),
		false
	)
	local h = random:NextNumber(11, 24)
	local glassy: Look = { glass = true, shine = 0.2, solid = true }
	local stone = rgb(46, 34, 60)
	k:oval(rgb(70, 58, 66), 9, 3, 8, at(0, 0, 0), HARD)
	k:crystal(stone, 4, h, at(0, -0.6, 0, 6, 0, -5), glassy)
	k:crystal(light(stone, 0.1), 2.6, h * 0.6, at(2.8, -0.4, -0.8, -6, 30, -20), glassy)
	k:crystal(stone, 2, h * 0.42, at(-2.6, -0.4, -1, -12, 60, 22), glassy)
	k:box(rgb(196, 90, 255), 0.4, h * 0.5, 0.4, at(0.3, h * 0.36, -2.1, 6, 0, 9), NEON)
end

-- Brasero : colonne de pierre à marches, vasque dorée et grandes flammes.
function Monuments.brazier(position: Vector3, parent: Instance)
	local k = start("Brasero", parent, CFrame.new(position), true)
	local stone = rgb(92, 80, 88)
	k:cyl(dark(stone, 0.2), 5.4, 1, at(0, 0.5, 0), STONE)
	k:cyl(stone, 3, 4, at(0, 2.6, 0), STONE)
	around(4, 1.5, 2.8, function(cf)
		k:box(rgb(255, 150, 60), 0.4, 1.8, 0.24, cf, NEON)
	end)
	k:cyl(GOLD, 3.7, 0.6, at(0, 4.4, 0), GOLD_HARD)
	local bowl = k:cyl(stone, 5.6, 1.3, at(0, 5.3, 0), STONE)
	k:ring({ GOLD }, 2.8, 0.5, 0.5, 10, at(0, 6, 0), { shine = 0.28, solid = false })
	around(5, 1.3, 6.1, function(cf, i)
		k:oval(
			if i % 2 == 0 then rgb(255, 120, 40) else rgb(60, 46, 48),
			1.8,
			1.1,
			1.6,
			cf,
			if i % 2 == 0 then NEON else SOFT
		)
	end)
	k:flame(3.4, at(0, 5.9, 0))
	local fire = Instance.new("Fire")
	fire.Heat = 8
	fire.Size = 5
	fire.Parent = bowl
	Build.light(bowl, rgb(255, 150, 60), 20, 2)
end

------------------------------------------------------------------------
-- Ciel, jardin VIP, espace
------------------------------------------------------------------------

-- Arc-en-ciel : six grandes bandes, deux nuages au pied et un chaudron de pièces d'or.
function Monuments.rainbow(position: Vector3, parent: Instance)
	local k = start("ArcEnCiel", parent, CFrame.new(position), false)
	local colors = {
		rgb(255, 90, 96),
		rgb(255, 168, 66),
		rgb(255, 232, 86),
		rgb(112, 220, 116),
		rgb(94, 172, 255),
		rgb(172, 116, 255),
	}
	local n = 15
	for band, color in colors do
		local r = 60 - band * 3
		for i = 0, n - 1 do
			-- Les morceaux sont coupés juste à la bonne longueur ; un sur deux plus épais.
			local extra = (i % 2) * 0.1
			k:box(
				color,
				3 + extra,
				2 * (r + 1.5) * math.tan(math.pi / n / 2) + 0.05,
				3.4 - band * 0.12 + extra,
				at(0, 0, 0, 0, 0, (i + 0.5) / n * 180) * at(r, 0, 0),
				{
					neon = true,
					alpha = 0.12,
				}
			)
		end
	end
	for _, side in { -1, 1 } do
		for i, p in
			{
				{ 0, 3, 0, 13 },
				{ -7, 2, 1, 10 },
				{ 7, 2, -1, 10.5 },
				{ -3, 2, -5, 9 },
				{ 4, 2, 5, 9.4 },
				{ 1, 7.5, 0, 9 },
			}
		do
			k:oval(
				if i % 3 == 0 then rgb(232, 242, 255) else WHITE,
				p[4],
				p[4] * 0.78,
				p[4],
				at(side * 51 + p[1], p[2], p[3]),
				{ solid = true, smooth = true }
			)
		end
	end
	-- Chaudron du bout de l'arc-en-ciel (côté route).
	k:group(at(0, 0, -11) * at(if position.X < 0 then 51 else -51, 0, 0), function()
		local iron = rgb(58, 52, 72)
		k:oval(iron, 7, 6, 7, at(0, 3.2, 0), HARD)
		k:cyl(light(iron, 0.12), 6.6, 0.9, at(0, 5.7, 0), HARD)
		k:cyl(GOLD, 5.6, 0.9, at(0, 5.9, 0), METAL)
		k:coins(2.4, 9, 1.9, at(0, 6.3, 0))
		k:gem(rgb(120, 225, 255), 1.5, at(0.8, 7.7, -0.6))
	end)
end

-- Îles volantes aux couleurs du sol de leur monde.
export type IslandStyle = { top: Color3, soil: Color3, rim: Color3, crystals: boolean? }

function Monuments.floatingIsland(position: Vector3, parent: Instance, style: IslandStyle)
	local k = start(
		"IleVolante",
		parent,
		CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6), 0),
		false
	)
	local top = k:cyl(style.top, 26, 3, at(0, 0, 0), HARD)
	k:oval(light(style.top, 0.1), 23, 3, 22, at(0, 1.3, 0))
	k:cyl(style.rim, 26.8, 0.7, at(0, -1.7, 0), NEON)
	-- Herbe qui déborde et roche qui pend en dessous.
	around(9, 12.6, -0.9, function(cf, i)
		k:oval(
			if i % 2 == 0 then style.top else light(style.top, 0.12),
			8,
			4 + (i % 3) * 1.6,
			2.4,
			cf
		)
	end)
	for i, spec in { { 23, 7, -3.4 }, { 17, 8, -6.6 }, { 11, 8, -10 }, { 5.6, 8, -13.6 } } do
		k:oval(
			if i % 2 == 0 then light(style.soil, 0.1) else style.soil,
			spec[1],
			spec[2],
			spec[1] * 0.94,
			at((i % 2) * 0.8, spec[3], 0)
		)
	end
	for i = 0, 2 do
		k:crystal(
			style.rim,
			1.3,
			5 - i,
			at(0, 0, 0, 0, i * 120, 0) * at(0, -6 - i, -7.6, 160, 0, 0)
		)
	end
	if style.crystals then
		k:crystal(style.rim, 2.6, 10, at(0, 2, 0, 4, 20, -4))
		k:crystal(rgb(120, 220, 255), 1.9, 7, at(3.4, 1.8, -1, -6, 40, -18))
		k:crystal(rgb(255, 140, 225), 1.7, 6, at(-3.2, 1.8, -1.4, -10, 0, 20))
		k:crystal(style.rim, 1.2, 4, at(0.6, 1.8, 4.6, 24, 0, 6))
	else
		-- Petite maison ronde, arbre doré et étoile.
		k:cyl(rgb(255, 250, 240), 2, 8, at(-4, 5, 1), HARD)
		local gold = rgb(255, 210, 84)
		k:oval(dark(gold, 0.12), 11, 7, 10.6, at(-4, 10, 1))
		k:oval(gold, 8.4, 6.4, 8.2, at(-3.6, 12.6, 1.2))
		k:oval(light(gold, 0.25), 5, 4, 5, at(-4.4, 15, 1))
		k:cyl(WHITE, 5.4, 4.4, at(5.4, 4.2, -1), HARD)
		k:cone(style.rim, 7.4, 4.6, at(5.4, 6.4, -1), 8)
		k:box(rgb(150, 100, 70), 1.7, 2.8, 0.5, at(5.4, 3.6, -3.7), WOOD)
		k:disc(rgb(255, 226, 140), 1.2, 0.4, at(3.8, 5, -3.2, 0, 34, 0), NEON)
		k:star(rgb(255, 236, 130), 2.8, 0.5, at(5.4, 12.4, -1), NEON)
	end
	local m = k.parent :: Model
	m.PrimaryPart = top
	Build.float(m, 4)
	Build.particles(top, style.rim, { Rate = 3 })
end

-- Fontaine dorée du Jardin VIP : trois vasques, jets d'eau et cygnes.
function Monuments.goldenFountain(position: Vector3, parent: Instance)
	local k = start("FontaineDoree", parent, CFrame.new(position), true)
	local water: Look = { glass = true, alpha = 0.2, shine = 0.15 }
	local blue = rgb(130, 214, 255)
	k:cyl(WHITE, 29, 1, at(0, 0.5, 0), HARD)
	k:cyl(GOLD, 26, 3, at(0, 1.7, 0), GOLD_HARD)
	k:cyl(blue, 23, 0.5, at(0, 3.2, 0), water)
	around(10, 13, 2, function(cf, i)
		k:gem(if i % 2 == 0 then rgb(255, 120, 180) else rgb(120, 215, 255), 1.6, cf)
	end)
	k:cyl(WHITE, 4, 6, at(0, 6, 0), HARD)
	k:cyl(GOLD, 14, 1.4, at(0, 9, 0), GOLD_HARD)
	k:cyl(blue, 12.4, 0.5, at(0, 9.6, 0), water)
	k:cyl(WHITE, 2.8, 4, at(0, 11.6, 0), HARD)
	k:cyl(GOLD, 7.4, 1.1, at(0, 13.8, 0), GOLD_HARD)
	k:cyl(blue, 6.2, 0.5, at(0, 14.2, 0), water)
	-- Filets d'eau qui tombent des vasques.
	around(8, 6.6, 6.2, function(cf)
		k:oval(light(blue, 0.4), 1.3, 6.4, 0.6, cf, { glass = true, alpha = 0.3, solid = false })
	end)
	around(6, 3.4, 11.8, function(cf)
		k:oval(light(blue, 0.4), 1, 4.4, 0.5, cf, { glass = true, alpha = 0.3, solid = false })
	end)
	k:star(rgb(255, 224, 110), 5, 0.9, at(0, 18, 0), NEON)
	local spout = k:ball(GOLD, 3, at(0, 15.4, 0), GOLD_HARD)
	Build.particles(spout, rgb(170, 230, 255), {
		Rate = 40,
		Speed = NumberRange.new(10, 14),
		SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -30, 0),
		Lifetime = NumberRange.new(0.8, 1.2),
	})
	-- Deux cygnes sur l'eau.
	for _, side in { -1, 1 } do
		k:group(at(side * 8.6, 3.6, -3, 0, side * 40, 0), function()
			local smooth: Look = { solid = false, smooth = true }
			k:oval(WHITE, 2.4, 2, 3.8, at(0, 0.5, 0), smooth)
			k:tube(
				{ WHITE },
				{ 0.5, 0.42, 0.38, 0.36 },
				3.4,
				80,
				at(0, 0.8, -1.5, -40, 0, 0),
				smooth
			)
			k:oval(WHITE, 1, 1, 1.3, at(0, 3.6, -2.2), smooth)
			k:oval(rgb(255, 160, 60), 0.5, 0.34, 0.9, at(0, 3.5, -3), smooth)
			k:oval(WHITE, 0.6, 1.4, 2.8, at(side * 1.1, 1, 0.5, 24, 0, side * -12), smooth)
		end)
	end
end

-- Colonne blanche avec une couronne en or (allée du Jardin VIP).
function Monuments.crownColumn(position: Vector3, parent: Instance)
	local k = start("ColonneCouronne", parent, CFrame.new(position), true)
	k:box(WHITE, 5, 1, 5, at(0, 0.5, 0), HARD)
	k:cyl(WHITE, 3, 7.4, at(0, 4.6, 0), HARD)
	around(6, 1.44, 4.6, function(cf)
		k:box(rgb(232, 226, 240), 0.5, 7, 0.24, cf, SOFT)
	end)
	k:cyl(GOLD, 3.7, 0.6, at(0, 1.4, 0), METAL)
	k:cyl(GOLD, 4.2, 0.9, at(0, 8.6, 0), GOLD_HARD)
	k:cyl(rgb(226, 60, 96), 2.6, 1.6, at(0, 9.96, 0), SOFT)
	k:cyl(GOLD, 3.4, 1, at(0, 9.6, 0), GOLD_HARD)
	around(6, 1.5, 10, function(cf, i)
		k:tri(GOLD, 1.5, 2, 0.34, cf, { shine = 0.28, solid = false })
		k:ball(
			if i % 2 == 0 then rgb(255, 90, 140) else rgb(120, 220, 255),
			0.7,
			cf * at(0, 2.2, 0),
			NEON
		)
	end)
end

-- Tour de Neon City : immeuble à étages, fenêtres allumées, écrans et antenne.
function Monuments.neonTower(position: Vector3, height: number, color: Color3, parent: Instance)
	local k = start("TourNeon", parent, CFrame.new(position), true)
	local shell = rgb(42, 36, 70)
	local other =
		pick({ rgb(0, 255, 225), rgb(255, 60, 200), rgb(255, 226, 70), rgb(130, 110, 255) })
	local low = height * 0.62
	k:box(light(shell, 0.1), 18.4, 3, 18.4, at(0, 1.5, 0), HARD)
	k:box(shell, 16, low, 16, at(0, low / 2, 0), HARD)
	k:box(light(shell, 0.05), 12.4, height - low, 12.4, at(0, low + (height - low) / 2, 0), HARD)
	k:box(color, 16.8, 0.9, 16.8, at(0, low, 0), NEON)
	k:box(color, 13.2, 0.9, 13.2, at(0, height, 0), NEON)
	k:box(color, 18.8, 0.6, 18.8, at(0, 3, 0), NEON)
	-- Arêtes lumineuses.
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			k:box(other, 0.7, low - 3, 0.7, at(x * 8, low / 2 + 1.5, z * 8), NEON)
		end
	end
	-- Rangées de fenêtres : un bandeau par étage sur les quatre côtés.
	local rows = math.floor((low - 8) / 7)
	for i = 0, rows - 1 do
		k:box(
			if i % 3 == 1 then other else rgb(255, 232, 160),
			16.24 + i * 0.01,
			2.2,
			10.4,
			at(0, 8 + i * 7, 0),
			NEON
		)
		k:box(
			if i % 3 == 2 then color else rgb(255, 232, 160),
			10.4,
			2.2,
			16.24 + i * 0.01,
			at(0, 8 + i * 7, 0),
			NEON
		)
		k:box(shell, 16.5, 2.6, 0.9, at(0, 8 + i * 7, 0), SOFT)
		k:box(shell, 0.9, 2.6, 16.5, at(0, 8 + i * 7, 0), SOFT)
	end
	-- Écran géant avec un visage souriant, côté route.
	local side = if position.X < 0 then 1 else -1
	k:group(at(0, low + (height - low) * 0.45, 0, 0, side * -90, 0) * at(0, 0, -6.6), function()
		k:box(INK, 9.4, 6.4, 0.8, at(0, 0, 0), SOFT)
		k:box(dark(color, 0.55), 8.6, 5.6, 1, at(0, 0, 0), SOFT)
		for _, x in { -1.9, 1.9 } do
			k:box(color, 1.1, 1.7, 0.3, at(x, 0.8, -0.6), NEON)
		end
		k:box(color, 3.4, 0.7, 0.3, at(0, -1.5, -0.6), NEON)
	end)
	k:cyl(rgb(190, 192, 220), 0.7, 9, at(3, height + 4.5, 3), METAL)
	k:ball(rgb(255, 80, 90), 1.4, at(3, height + 9.4, 3), NEON)
	k:gem(color, 5.4, at(-1.4, height + 5, -1.4))
	local orb = k:ball(color, 3, at(-1.4, height + 5, -1.4), NEON)
	Build.light(orb, color, 30, 2)
end

-- Trou noir : boule noire, halo, disque de lumière en spirale et morceaux de planètes.
function Monuments.blackHole(position: Vector3, parent: Instance)
	local k = start("TrouNoir", parent, CFrame.new(position), false)
	local core = k:ball(rgb(8, 4, 16), 24, at(0, 0, 0), { smooth = true })
	k:ball(rgb(150, 80, 255), 27, at(0, 0, 0), { neon = true, alpha = 0.72 })
	local ring = Sculpt.model("Anneau", k.parent)
	k:into(ring, function()
		k:group(at(0, 0, 0, 20, 0, 8), function()
			local first =
				k:cyl(rgb(255, 214, 150), 38, 0.5, at(0, 0, 0), { neon = true, alpha = 0.25 })
			ring.PrimaryPart = first
			k:cyl(rgb(255, 120, 225), 48, 0.36, at(0, 0, 0), { neon = true, alpha = 0.4 })
			k:cyl(rgb(150, 90, 255), 58, 0.22, at(0, 0, 0), { neon = true, alpha = 0.55 })
			-- Bras de la spirale et débris.
			for i = 0, 11 do
				local far = 19 + (i % 4) * 3
				k:oval(
					({
						rgb(255, 240, 200),
						rgb(255, 150, 235),
						rgb(170, 120, 255),
						rgb(120, 220, 255),
					})[i % 4 + 1],
					9,
					1,
					2.6,
					at(0, 0, 0, 0, i * 30, 0) * at(0, 0.1, -far, 0, 16, 0),
					NEON
				)
			end
			for i = 0, 5 do
				k:oval(
					rgb(96, 82, 140),
					3 + i % 3,
					2.6,
					2.8,
					at(0, 0, 0, 0, i * 60 + 15, 0) * at(0, 0.6, -30, i * 30, i * 50, 0)
				)
			end
		end)
	end)
	Build.spin(ring, 0.3)
	Build.particles(core, rgb(200, 140, 255), { Rate = 8, Speed = NumberRange.new(4, 8) })
end

------------------------------------------------------------------------
-- Bonbons
------------------------------------------------------------------------

local CANDY = {
	rgb(255, 96, 140),
	rgb(110, 200, 255),
	rgb(255, 210, 74),
	rgb(140, 226, 120),
	rgb(196, 140, 255),
	rgb(255, 154, 70),
}

-- Maison en pain d'épices : murs creux (on peut entrer), toit en glaçage, bonbons partout.
function Monuments.candyHouse(position: Vector3, parent: Instance)
	local k = start("MaisonBonbons", parent, CFrame.new(position), true)
	local m = k.parent :: Model
	m:SetAttribute("Devant", position + Vector3.new(0, 0, -22)) -- porte à garder libre
	local bread = rgb(190, 118, 62)
	local icing = rgb(255, 252, 254)
	local pink = rgb(255, 158, 202)
	local w, d, h = 26, 20, 14
	k:box(icing, w + 4, 0.8, d + 4, at(0, 0.4, 0), HARD)
	k:box(pink, w + 2, 1, d + 2, at(0, 0.55, 0), HARD)
	k:box(bread, w, h, 1.5, at(0, h / 2 + 1, d / 2), HARD)
	for _, side in { -1, 1 } do
		k:box(bread, 1.5, h, d, at(side * w / 2, h / 2 + 1, 0), HARD)
		-- Façade avec une porte de 6 au milieu.
		k:box(bread, 10, h, 1.5, at(side * 8, h / 2 + 1, -d / 2), HARD)
		-- Coins en sucre d'orge.
		for i = 0, 6 do
			k:cyl(
				if i % 2 == 0 then rgb(236, 48, 70) else WHITE,
				2.4,
				2.1,
				at(side * (w / 2 + 0.1), 2 + i * 2.05, -d / 2 - 0.1),
				HARD
			)
		end
		-- Fenêtre ronde en sucre, volets en biscuit et bac de guimauves.
		k:group(at(side * 7.6, h / 2 + 2.2, -d / 2 - 0.9), function()
			k:disc(icing, 5, 0.5, at(0, 0, 0), SOFT)
			k:disc(rgb(255, 232, 140), 4, 0.8, at(0, 0, 0), NEON)
			k:box(icing, 0.5, 4.2, 0.9, at(0, 0, 0), SOFT)
			k:box(icing, 4.2, 0.5, 0.96, at(0, 0, 0), SOFT)
			k:box(pink, 5.4, 1.2, 1.6, at(0, -3.1, -0.5), SOFT)
			for i = -1, 1 do
				k:ball(CANDY[i + 3], 1.5, at(i * 1.6, -2.2, -0.6), SOFT)
			end
		end)
	end
	k:box(bread, 6, 5, 1.5, at(0, h - 1.5, -d / 2), HARD)
	-- Porte en arc bordée de bonbons.
	for i = 0, 8 do
		local a = math.rad(i * 22.5)
		k:ball(
			CANDY[i % 6 + 1],
			1.5,
			at(math.cos(a) * 3.8, 9.4 + math.sin(a) * 3.2, -d / 2 - 0.9),
			SOFT
		)
	end
	-- Glaçage qui coule sous le toit.
	for i = -6, 6 do
		k:oval(icing, 2.6, 2.4 + (i * 5 % 3) * 0.8, 1, at(i * 2.1, h + 0.6, -d / 2 - 0.8), SOFT)
	end
	-- Toit en deux pentes : biscuit, glaçage rose et gros bonbons en rangées.
	for _, side in { -1, 1 } do
		k:group(at(side * w / 4.2, h + 5.2, 0, 0, 0, -side * 32), function()
			k:box(dark(bread, 0.12), w / 2 + 5, 1, d + 4 + side * 0.05, at(0, -0.6, 0), HARD)
			k:box(pink, w / 2 + 5.4, 1.2, d + 4.6 + side * 0.05, at(0, 0.3, 0), HARD)
			for ix = -1, 1 do
				for iz = -1, 1 do
					k:oval(
						CANDY[(ix + iz * 2 + 9) % 6 + 1],
						2.4,
						1.5,
						2.4,
						at(ix * 5 * side, 1.1, iz * 7.4),
						SOFT
					)
				end
			end
			for iz = -4, 4 do
				k:oval(
					icing,
					1.4,
					1.8 + (iz % 2) * 0.6,
					2.8,
					at(side * (w / 4 + 2.7), -0.4, iz * 2.8),
					SOFT
				)
			end
		end)
	end
	-- Faîtage en crème et pignons.
	for i = -4, 4 do
		k:ball(if i % 2 == 0 then icing else rgb(255, 214, 232), 2.7, at(0, h + 9.4, i * 2.9), SOFT)
	end
	for _, z in { -d / 2, d / 2 } do
		k:tri(bread, w + 0.6, 8.2, 1.3, at(0, h + 1, z), HARD)
	end
	k:disc(icing, 4.6, 0.5, at(0, h + 4.2, -d / 2 - 0.8), SOFT)
	k:star(rgb(255, 216, 80), 3.8, 0.6, at(0, h + 4.2, -d / 2 - 1), NEON)
	-- Cheminée en sucre d'orge, avec sa fumée en barbe à papa.
	for i = 0, 3 do
		k:cyl(
			if i % 2 == 0 then rgb(236, 48, 70) else WHITE,
			2.9,
			2,
			at(7, h + 6.4 + i * 1.95, 4),
			HARD
		)
	end
	k:cyl(icing, 3.7, 1, at(7, h + 13.8, 4), HARD)
	for i = 0, 2 do
		k:ball(
			if i % 2 == 0 then rgb(255, 196, 226) else rgb(200, 226, 255),
			2.4 + i * 0.9,
			at(7 + i * 1.1, h + 16 + i * 2.6, 4 + i * 0.5),
			{ solid = false, smooth = true }
		)
	end
	-- Allée en biscuits, sucettes de chaque côté de la porte.
	for i = 0, 3 do
		k:cyl(
			if i % 2 == 0 then rgb(214, 156, 92) else rgb(236, 190, 128),
			3.8,
			0.4,
			at((i % 2) * 1.6 - 0.8, 0.22 + i * 0.03, -d / 2 - 3.6 - i * 3.4),
			HARD
		)
	end
	for _, side in { -1, 1 } do
		k:cyl(WHITE, 0.6, 7, at(side * 5.4, 4, -d / 2 - 3.6), HARD)
		for i, size in { 4.4, 3.2, 2, 0.9 } do
			k:disc(
				if i % 2 == 1 then CANDY[if side < 0 then 1 else 2] else WHITE,
				size,
				0.7 + i * 0.1,
				at(side * 5.4, 8.6, -d / 2 - 3.6),
				SOFT
			)
		end
		k:oval(
			CANDY[if side < 0 then 4 else 5],
			4.4,
			4,
			4.4,
			at(side * 11, 1.4, -d / 2 - 4),
			{ solid = true, alpha = 0.06 }
		)
	end
	local lamp = k:ball(rgb(255, 226, 150), 1.6, at(0, 10, 0), NEON)
	Build.light(lamp, rgb(255, 200, 140), 24, 1)
end

------------------------------------------------------------------------
-- Jouets géants (décor de fond, couleurs vives)
------------------------------------------------------------------------

-- Dé géant aux arêtes adoucies, posé un peu de travers.
function Monuments.giantDie(
	position: Vector3,
	size: number,
	color: Color3,
	dotColor: Color3,
	parent: Instance
)
	local frame = CFrame.new(position + Vector3.new(0, size / 2, 0))
		* CFrame.Angles(0, random:NextNumber(0, math.pi), 0)
		* CFrame.Angles(math.rad(random:NextNumber(-8, 8)), 0, 0)
	local k = start("DeGeant", parent, frame, true)
	local s = size
	local soft = s * 0.88
	k:box(color, s, soft, soft, at(0, 0, 0), { solid = true, shine = 0.12 })
	k:box(color, soft, s, soft, at(0, 0, 0), { solid = true, shine = 0.12 })
	k:box(color, soft, soft, s, at(0, 0, 0), { solid = true, shine = 0.12 })
	k:box(
		dark(color, 0.1),
		s * 0.95,
		s * 0.95,
		s * 0.95,
		at(0, 0, 0),
		{ solid = true, shine = 0.12 }
	)
	local far = s * 0.25
	local faces: { { cf: CFrame, dots: { { number } } } } = {
		{
			cf = at(0, 0, 0, 90, 0, 0),
			dots = { { -1, -1 }, { 1, 1 }, { 0, 0 }, { 1, -1 }, { -1, 1 } },
		},
		{ cf = at(0, 0, 0), dots = { { -1, -1 }, { 1, 1 } } },
		{ cf = at(0, 0, 0, 0, -90, 0), dots = { { -1, -1 }, { 0, 0 }, { 1, 1 } } },
		{ cf = at(0, 0, 0, 0, 90, 0), dots = { { -1, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 } } },
		{ cf = at(0, 0, 0, 0, 180, 0), dots = { { 0, 0 } } },
	}
	for _, face in faces do
		for _, dot in face.dots do
			k:disc(
				dotColor,
				s * 0.19,
				0.5,
				face.cf * at(dot[1] * far, dot[2] * far, -s / 2),
				{ solid = false, shine = 0.12 }
			)
		end
	end
end

-- Pile géante de jetons de casino, un peu de travers, avec un as de pique dessus.
function Monuments.giantChips(position: Vector3, color: Color3, parent: Instance)
	local k = start("JetonsGeants", parent, CFrame.new(position), true)
	local count = random:NextInteger(5, 8)
	for i = 0, count - 1 do
		local c = if i % 2 == 0 then color else color:Lerp(rgb(30, 25, 40), 0.55)
		k:group(
			at(
				random:NextNumber(-0.8, 0.8),
				1.5 + i * 3,
				random:NextNumber(-0.8, 0.8),
				0,
				random:NextNumber(0, 180),
				0
			),
			function()
				k:cyl(c, 18, 2.9, at(0, 0, 0), { solid = true, shine = 0.14 })
				-- Trois barres traversent le jeton : elles font les six bandes blanches du bord.
				for j = 0, 2 do
					k:box(WHITE, 3, 2.3 + j * 0.06, 18.3, at(0, 0, 0, 0, j * 60, 0), SOFT)
				end
				if i == count - 1 then
					k:cyl(c, 14, 3.1, at(0, 0, 0), HARD)
					k:cyl(WHITE, 11, 3.3, at(0, 0, 0), HARD)
					k:cyl(c, 9.4, 3.44, at(0, 0, 0), HARD)
					k:star(
						rgb(255, 224, 110),
						7,
						0.4,
						at(0, 1.8, 0, 90, 0, 0),
						{ shine = 0.2, solid = false }
					)
				end
			end
		)
	end
end

------------------------------------------------------------------------
-- Lampadaires
------------------------------------------------------------------------

-- Lampadaire de la route, aux couleurs du monde : poteau blanc, bagues et lanterne ronde.
function Monuments.roadLamp(position: Vector3, accent: Color3, parent: Instance)
	local k = start("Lampadaire", parent, CFrame.new(position), false)
	k:cyl(dark(accent, 0.2), 2.6, 0.9, at(0, 0.45, 0), HARD)
	k:cyl(WHITE, 0.8, 9.6, at(0, 5, 0), HARD)
	k:cyl(accent, 1.3, 0.7, at(0, 2, 0))
	k:cyl(accent, 1.9, 0.6, at(0, 9.6, 0))
	local bulb = k:ball(light(accent, 0.45), 2.7, at(0, 11, 0), NEON)
	k:cyl(dark(accent, 0.2), 2.7, 0.44, at(0, 12, 0))
	k:oval(accent, 2.3, 1.3, 2.3, at(0, 12.3, 0))
	k:ball(GOLD, 0.7, at(0, 13.1, 0), METAL)
	Build.light(bulb, accent, 20, 1)
end

-- Réverbère de la place de la ville : deux lanternes et un panier de fleurs.
function Monuments.townLamp(position: Vector3, parent: Instance)
	local k = start("Reverbere", parent, CFrame.new(position), false)
	local iron = rgb(64, 60, 92)
	k:cyl(iron, 3, 1.2, at(0, 0.6, 0), HARD)
	k:cyl(GOLD, 2, 0.5, at(0, 1.4, 0), METAL)
	k:cyl(iron, 0.9, 10, at(0, 6, 0), HARD)
	k:oval(iron, 6, 0.6, 0.6, at(0, 10.2, 0))
	k:ball(GOLD, 1.2, at(0, 11.4, 0), METAL)
	for _, side in { -1, 1 } do
		k:cyl(iron, 1.7, 0.4, at(side * 2.7, 9.6, 0))
		local bulb = k:oval(BULB, 1.7, 2.1, 1.7, at(side * 2.7, 8.5, 0), NEON)
		k:cyl(iron, 1.2, 0.4, at(side * 2.7, 7.4, 0))
		if side == 1 then
			Build.light(bulb, rgb(255, 220, 150), 22, 1.2)
		end
	end
	k:oval(rgb(168, 112, 68), 2.6, 1.6, 2.6, at(0, 5, 0), WOOD)
	around(5, 1, 5.8, function(cf, i)
		k:ball(
			({ rgb(255, 120, 150), rgb(255, 214, 80), WHITE, rgb(170, 130, 255), LEAF })[i + 1],
			1.3,
			cf
		)
	end)
end

return Monuments
