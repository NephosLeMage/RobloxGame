--!strict
-- Les familles de pets (chien, chat, renard, dragon, golem, Dominus...) : la base commune que
-- plusieurs pets partagent. Chaque pet y ajoute ensuite ses propres détails (PetsWorlds...).

local PetKit = require(script.Parent:WaitForChild("PetKit"))

type Kit = PetKit.Kit
type Look = PetKit.Look
local at, light, dark = PetKit.at, PetKit.light, PetKit.dark
local WHITE, INK, PINK = PetKit.WHITE, PetKit.INK, PetKit.PINK
local NEON, METAL, ROCK = PetKit.NEON, PetKit.METAL, PetKit.ROCK
local rgb = Color3.fromRGB

local Species = {}

-- Chien (quatre pattes, oreilles tombantes).
function Species.dog(k: Kit, fur: Color3, cream: Color3, ears: Color3, iris: Color3)
	k:quad({ color = fur, belly = cream, paw = cream })
	k:head(1.02, 0.92, 0.9, fur)
	k:eyes({ iris = iris, lid = fur })
	k:snout(cream)
	k:floppyEars(ears)
	k:thinTail(fur, cream, 0.15, -120)
end

-- Chat ou lynx. earH = hauteur des oreilles.
function Species.cat(
	k: Kit,
	fur: Color3,
	cream: Color3,
	iris: Color3,
	inner: Color3?,
	earH: number?,
	kind: string?
)
	k:quad({ color = fur, belly = cream, paw = cream, w = 0.62, h = 0.54 })
	k:head(1.06, 0.88, 0.88, fur)
	k:eyes({ iris = iris, lid = fur, kind = kind, x = 0.24 })
	k:puffs(cream)
	k:pointyEars(fur, inner or PINK, 0.4, earH or 0.4, 0.29, 0.29, 14)
end

-- Renard : joues blanches, museau fin. La queue est à part (elle change à chaque fois).
function Species.fox(k: Kit, fur: Color3, cream: Color3, paw: Color3, iris: Color3, earH: number?)
	k:quad({ color = fur, belly = cream, paw = paw, w = 0.62, h = 0.54 })
	k:head(1.02, 0.86, 0.86, fur)
	k:sides(function(side)
		k:oval(cream, 0.38, 0.3, 0.36, at(side * 0.25, -0.21, -0.16))
	end)
	k:eyes({ iris = iris, lid = fur, y = 0.07, cheeks = false })
	k:snout(cream, 0.3, 0.23, 0.42)
	k:pointyEars(fur, light(cream, 0.2), 0.44, earH or 0.56, 0.29, 0.26, 18)
end

-- Fauve (jaguar, lion) : tête large, oreilles rondes, longue queue.
function Species.feline(
	k: Kit,
	fur: Color3,
	cream: Color3,
	iris: Color3,
	tip: Color3,
	kind: string?
)
	k:quad({ color = fur, belly = cream, paw = cream, w = 0.74, h = 0.62, leg = 0.25 })
	k:head(1.08, 0.9, 0.9, fur)
	k:eyes({ iris = iris, lid = fur, x = 0.24, kind = kind })
	k:puffs(cream, rgb(200, 90, 100), nil, 1.15)
	k:roundEars(fur, cream, 0.32, 0.36, 0.34)
	k:thinTail(fur, tip, 0.18)
end

-- Crinière : des boules autour du visage, en couleurs qui alternent.
function Species.mane(k: Kit, colors: { Color3 }, r: number?, d: number?, n: number?, look: Look?)
	local count = n or 12
	local radius, size = r or 0.48, d or 0.38
	for i = 0, count - 1 do
		local a = i / count * math.pi * 2
		k:oval(
			colors[i % #colors + 1],
			size,
			size * 1.15,
			size,
			at(math.sin(a) * radius, math.cos(a) * radius * 0.96 - 0.02, 0.1, 0, 0, -math.deg(a)),
			look
		)
	end
end

-- Lapin à quatre pattes.
function Species.bunny(
	k: Kit,
	fur: Color3,
	cream: Color3,
	iris: Color3,
	inner: Color3?,
	fold: boolean?
)
	k:quad({ color = fur, belly = cream, paw = cream, w = 0.72, h = 0.64, l = 0.86 })
	k:head(1.02, 0.92, 0.9, fur)
	k:eyes({ iris = iris, lid = fur })
	k:puffs(cream)
	k:longEars(fur, inner or PINK, 0.82, fold)
	k:ball(cream, 0.32, at(0, -0.42, 0.78))
end

-- Singe debout, avec son masque clair et sa queue en crochet.
function Species.monkey(k: Kit, fur: Color3, face: Color3, iris: Color3)
	k:stand({ color = fur, belly = face, paw = dark(face, 0.12), w = 0.62 })
	k:head(1.04, 0.94, 0.9, fur)
	k:sides(function(side)
		k:oval(face, 0.46, 0.5, 0.3, at(side * 0.19, 0.04, -0.33))
	end)
	k:oval(face, 0.62, 0.4, 0.4, at(0, -0.18, -0.33))
	k:eyes({ iris = iris, y = 0.05, x = 0.2 })
	k:group(at(0, 0, -0.1), function()
		k:mouth("open", -0.24)
	end)
	k:oval(dark(face, 0.45), 0.1, 0.05, 0.05, at(0, -0.1, -0.535), { keep = true })
	k:roundEars(fur, face, 0.38, 0.52, 0.03)
	k:tube(fur, { 0.07, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07 }, 1.15, -290, at(0, -0.82, 0.3, 110))
end

-- Poney debout sur ses quatre pattes. mane = couleurs de la crinière et de la queue.
function Species.pony(k: Kit, coat: Color3, hoof: Color3, mane: { Color3 }, iris: Color3)
	k:quad({ color = coat, belly = light(coat, 0.5), paw = hoof, w = 0.64, h = 0.58, leg = 0.21 })
	k:head(0.96, 0.92, 0.88, coat)
	k:oval(light(coat, 0.4), 0.56, 0.38, 0.44, at(0, -0.2, -0.33))
	k:sides(function(side)
		k:oval(dark(coat, 0.45), 0.04, 0.05, 0.04, at(side * 0.09, -0.15, -0.545), { keep = true })
	end)
	k:group(at(0, -0.01, -0.13), function()
		k:mouth("smile", -0.26)
	end)
	k:eyes({ iris = iris, y = 0.08, x = 0.25 })
	k:pointyEars(coat, PINK, 0.24, 0.34, 0.25, 0.32, 10)
	-- Crinière : une mèche devant, puis des boucles sur la nuque.
	k:oval(mane[1], 0.3, 0.24, 0.3, at(0.06, 0.43, -0.22, 0, 0, -20))
	for i = 1, 5 do
		local a = math.rad(i * 32 - 20)
		k:oval(
			mane[(i - 1) % #mane + 1],
			0.3,
			0.38,
			0.32,
			at(0, math.cos(a) * 0.44, math.sin(a) * 0.46 + 0.06, -math.deg(a))
		)
	end
	-- Queue en mèches.
	k:wag(at(0, -0.4, 0.8, 80), 14, 3, function()
		for i, color in mane do
			if i <= 3 then
				k:tube(
					color,
					{ 0.1, 0.13, 0.12, 0.07 },
					0.75,
					70,
					at((i - 2) * 0.09, 0, 0, 0, 0, -(i - 2) * 10)
				)
			end
		end
	end)
end

-- Mouton : laine en boules, visage et pattes d'une autre couleur.
function Species.sheep(k: Kit, wool: { Color3 }, skin: Color3, iris: Color3)
	k:quad({ color = wool[1], paw = skin, w = 0.86, h = 0.74, l = 1.02, leg = 0.2 })
	local puffs = {
		{ -0.34, -0.36, 0.1 },
		{ 0.34, -0.36, 0.1 },
		{ -0.38, -0.4, 0.5 },
		{ 0.38, -0.4, 0.5 },
		{ 0, -0.16, 0.4 },
		{ -0.2, -0.24, 0.78 },
		{ 0.2, -0.24, 0.78 },
	}
	for i, p in puffs do
		k:ball(wool[i % #wool + 1], 0.46, at(p[1], p[2], p[3]))
	end
	k:head(0.9, 0.84, 0.82, skin)
	k:eyes({ iris = iris, y = 0 })
	k:mouth("open", -0.2, 0.8)
	k:sides(function(side)
		k:oval(skin, 0.36, 0.18, 0.12, at(side * 0.5, 0.1, 0.02, 0, 0, -side * 18))
	end)
	for i, p in { { 0, 0.42, -0.08 }, { -0.26, 0.36, 0 }, { 0.26, 0.36, 0 }, { 0, 0.34, 0.24 } } do
		k:ball(wool[i % #wool + 1], 0.4, at(p[1], p[2], p[3]))
	end
	k:ball(wool[#wool], 0.26, at(0, -0.36, 0.96))
end

-- Dragon debout : cornes, ailes, ventre clair, queue à piquants.
export type DragonLook = {
	belly: Color3,
	horn: Color3 | { Color3 },
	bone: Color3,
	skin: Color3,
	iris: Color3,
	spike: Color3,
	wings: number?,
	eyes: string?,
	skinLook: Look?,
	hornLook: Look?,
	spikeLook: Look?,
}
function Species.dragon(k: Kit, c: Color3, o: DragonLook)
	k:stand({ color = c, belly = o.belly, w = 0.8, h = 0.74, l = 0.66, paw = dark(c, 0.2) })
	k:head(1.06, 0.9, 0.92, c)
	k:eyes({ iris = o.iris, lid = c, kind = o.eyes, cheeks = o.eyes == nil })
	-- Museau large, narines et petits crocs.
	local snout = light(c, 0.12)
	k:oval(snout, 0.6, 0.32, 0.44, at(0, -0.17, -0.36))
	k:sides(function(side)
		k:oval(dark(c, 0.6), 0.05, 0.04, 0.05, at(side * 0.12, -0.08, -0.555), { keep = true })
		k:tri(WHITE, 0.07, 0.1, 0.05, at(side * 0.16, -0.27, -0.48, 0, 0, 180), { keep = true })
	end)
	k:horns(o.horn, 0.3, 0.3, 0.56, 0.1, 22, 60, 0.05, o.hornLook)
	k:batWings(o.bone, o.skin, o.wings or 1.05, at(0.2, -0.42, 0.34), o.skinLook)
	-- Queue, et piquants de la nuque jusqu'à la queue.
	k:wag(at(0, -0.82, 0.24, 100), 10, 3, function()
		k:tube(c, { 0.21, 0.18, 0.14, 0.1, 0.06 }, 0.95, -70, at(0, 0, 0))
		k:tri(o.spike, 0.26, 0.28, 0.08, at(0, 0.72, -0.52, -75, 0, 0), o.spikeLook)
	end)
	for i, p in { { 0.46, 0.14, 20 }, { 0.28, 0.42, 55 }, { -0.02, 0.5, 90 } } do
		k:tri(
			o.spike,
			0.24,
			0.24 - i * 0.02,
			0.08,
			at(0, p[1] - 0.04, p[2], p[3]) * CFrame.Angles(0, math.pi / 2, 0),
			o.spikeLook
		)
	end
end

-- Golem de pierre : des blocs, de gros poings, des fissures lumineuses.
function Species.golem(k: Kit, rock: Color3, glow: Color3, big: number?)
	local e = big or 1
	local shade = dark(rock, 0.18)
	k:box(rock, 0.86, 0.72, 0.74, at(0, 0, 0), ROCK)
	k.skull = { cf = CFrame.new(), size = Vector3.new(0.86, 0.72, 0.74), box = true }
	k:box(shade, 0.98, 0.2, 0.84, at(0, 0.3, 0, 0, 4, 0), ROCK)
	k:box(light(rock, 0.12), 0.6, 0.2, 0.2, at(0, -0.3, -0.32), ROCK)
	k:eyes({ kind = "glow", iris = glow, x = 0.2, y = 0.04, size = 1.05 })
	k:box(rock, 1.14 * e, 0.68, 0.76, at(0, -0.68, 0.06, 0, 0, 0), ROCK)
	k:box(shade, 0.8 * e, 0.34, 0.66, at(0, -1.08, 0.06), ROCK)
	k.torso = { cf = at(0, -0.68, 0.06), size = Vector3.new(1.14 * e, 0.68, 0.76), box = true }
	k:sides(function(side)
		k:box(shade, 0.42 * e, 0.38, 0.5, at(side * 0.66 * e, -0.5, 0.04, 0, 0, side * -12), ROCK)
		k:box(rock, 0.3 * e, 0.42, 0.34, at(side * 0.74 * e, -0.82, 0, 0, 0, side * 6), ROCK)
		k:box(
			light(rock, 0.1),
			0.46 * e,
			0.38,
			0.48,
			at(side * 0.76 * e, -1.12, -0.04, 0, side * 8, 0),
			ROCK
		)
		k:leg(if side == 1 then 0 else math.pi, function()
			k:box(rock, 0.36, 0.34, 0.46, at(side * 0.26, -1.36, 0), ROCK)
		end)
	end)
	-- Fissures lumineuses sur le torse.
	for _, p in { { -0.18, -0.6, 28, 0.34 }, { 0.02, -0.72, -36, 0.3 }, { 0.2, -0.6, 30, 0.26 } } do
		k:box(glow, 0.055, p[4], 0.04, at(p[1] * e, p[2], -0.33, 0, 0, p[3]), NEON)
	end
end

-- Coiffe égyptienne (némès) : calotte, pans rayés sur les côtés et dans le dos.
function Species.nemes(k: Kit, gold: Color3, blue: Color3)
	k:oval(gold, 1.12, 0.66, 1.04, at(0, 0.3, 0.08), METAL)
	k:sides(function(side)
		k:group(at(side * 0.5, 0.2, 0.1, 0, side * 8, side * 13), function()
			for i = 0, 4 do
				k:box(
					if i % 2 == 0 then gold else blue,
					0.17 + i * 0.035,
					0.17,
					0.5 - i * 0.03,
					at(side * i * 0.015, -i * 0.165, -i * 0.02),
					METAL
				)
			end
		end)
	end)
	for i = 0, 3 do
		k:box(
			if i % 2 == 0 then blue else gold,
			0.92 - i * 0.12,
			0.19,
			0.16,
			at(0, 0.06 - i * 0.185, 0.5 - i * 0.02, 8),
			METAL
		)
	end
	k:oval(blue, 1.02, 0.13, 0.96, at(0, 0.2, -0.02, 6), METAL)
	-- Le cobra d'or au front.
	k:tube(gold, { 0.075, 0.07, 0.085 }, 0.3, -50, at(0, 0.26, -0.47, -6), METAL)
	k:ball(rgb(255, 60, 80), 0.09, at(0, 0.42, -0.62), NEON)
end

-- Hibou d'une seule pièce, avec ses grands yeux.
function Species.owl(k: Kit, c: Color3, cream: Color3, iris: Color3, beak: Color3, look: Look?)
	k:head(1.24, 1.36, 1.08, c, look)
	k:oval(cream, 0.86, 0.8, 0.5, at(0, -0.3, -0.32), look)
	for i, p in { { -0.2, -0.36 }, { 0, -0.42 }, { 0.2, -0.36 }, { -0.1, -0.53 }, { 0.1, -0.53 } } do
		k:oval(
			dark(c, if i > 3 then 0 else 0.1),
			0.13,
			0.09,
			0.05,
			at(p[1], p[2], -0.56 + math.abs(p[1]) * 0.25 + (if i > 3 then 0.05 else 0))
		)
	end
	k:sides(function(side)
		k:oval(cream, 0.54, 0.56, 0.12, k:front(k.skull, side * 0.25, 0.2))
	end)
	k:eyes({ kind = "big", iris = iris, x = 0.25, y = 0.2, size = 1.22, cheeks = false })
	k:beak(beak, 0.17, 0.2, 0.2, 0.05)
	k:sides(function(side)
		k:tri(dark(c, 0.2), 0.34, 0.42, 0.2, at(side * 0.4, 0.44, -0.04, -6, 0, -side * 34))
	end)
	k:flippers(dark(c, 0.16), 0.56, 0.12, 0.06, 0.86, 0.56, 14, dark(c, 0.32))
	k:feet(beak, 0.24, -0.68)
	k:birdTail({ dark(c, 0.3), dark(c, 0.16) }, 0.42, at(0, -0.42, 0.42, 125))
end

-- Pingouin d'une seule pièce.
function Species.penguin(k: Kit, c: Color3, cream: Color3, iris: Color3, beak: Color3, look: Look?)
	k:head(1.2, 1.36, 1.06, c, look)
	k:oval(cream, 0.92, 0.82, 0.5, at(0, -0.26, -0.32))
	k:sides(function(side)
		k:oval(cream, 0.5, 0.56, 0.3, at(side * 0.21, 0.16, -0.37, 0, -side * 14, 0))
	end)
	k:eyes({ iris = iris, x = 0.23, y = 0.17, lid = c })
	k:beak(beak, 0.24, 0.13, 0.24, 0.02)
	k:flippers(dark(c, 0.12), 0.55, 0.06, 0.02, 0.74, 0.4, 32)
	k:feet(beak, 0.24, -0.66, 1.1, -0.1)
	k:oval(dark(c, 0.12), 0.3, 0.16, 0.34, at(0, -0.56, 0.46, 30))
end

-- Phénix ou grand oiseau : grandes ailes, crête et longue queue.
export type BirdLook = {
	belly: Color3,
	tip: Color3,
	beak: Color3,
	iris: Color3,
	crest: { Color3 },
	tail: { Color3 },
	wings: number?,
	eyes: string?,
	glow: boolean?,
}
function Species.bird(k: Kit, c: Color3, o: BirdLook)
	local shine: Look? = if o.glow then NEON else nil
	k:body(0.78, 0.86, 0.8, at(0, -0.62, 0.14, 14), c)
	k:oval(o.belly, 0.56, 0.62, 0.44, at(0, -0.6, -0.1))
	k:head(0.94, 0.88, 0.86, c)
	k:eyes({ iris = o.iris, lid = c, kind = o.eyes, cheeks = o.eyes ~= "angry" })
	k:beak(o.beak, 0.24, 0.18, 0.36, -0.1)
	for i, color in o.crest do
		local turn = (i - (#o.crest + 1) / 2) * 24
		k:tube(
			color,
			{ 0.08, 0.075, 0.045 },
			0.42 - math.abs(turn) * 0.002,
			70,
			at(0, 0.36, 0.02, 12 + math.abs(turn) * 0.4, 0, -turn),
			shine
		)
	end
	k:featherWings(c, o.tip, o.wings or 1.15, at(0.3, -0.52, 0.2), nil)
	k:wag(at(0, -0.88, 0.42, 105), 10, 3, function()
		for i = -1, 1 do
			local color = o.tail[(i + 1) % #o.tail + 1]
			k:tube(
				color,
				{ 0.09, 0.1, 0.1, 0.06 },
				if i == 0 then 1 else 0.8,
				-35,
				at(i * 0.1, 0, 0, 0, 0, -i * 24),
				shine
			)
			k:oval(
				o.tip,
				0.2,
				0.26,
				0.1,
				at(i * (if i == 0 then 0 else 0.42), if i == 0 then 0.98 else 0.76, -0.26, -32),
				NEON
			)
		end
	end)
	k:feet(o.beak, 0.18, -1.06, 0.9, 0.02)
end

-- Dauphin : dos coloré, ventre clair, aileron et nageoire de queue.
function Species.dolphin(k: Kit, c: Color3, cream: Color3, iris: Color3)
	k:head(0.96, 0.88, 1, c)
	k:body(0.84, 0.76, 1.3, at(0, -0.02, 0.5, 8), c)
	k:oval(cream, 0.7, 0.6, 1.4, at(0, -0.16, 0.28, 6))
	k:oval(c, 0.36, 0.17, 0.46, at(0, -0.1, -0.56, 6))
	k:oval(cream, 0.31, 0.13, 0.42, at(0, -0.18, -0.52, 6))
	k:eyes({ iris = iris, x = 0.32, y = 0.06 })
	k:oval(dark(c, 0.15), 0.12, 0.46, 0.34, at(0, 0.42, 0.44, 32))
	k:flippers(dark(c, 0.15), 0.38, -0.14, 0.18, 0.56, 0.26, 52)
	k:tube(c, { 0.27, 0.2, 0.13 }, 0.62, 24, at(0, -0.02, 1, 72))
	k:fluke(dark(c, 0.15), 0.72, at(0, 0.08, 1.55, -14), true)
end

-- Masque de démon qui flotte, avec ses deux mains griffues.
function Species.mask(k: Kit, c: Color3, glow: Color3, horn: { Color3 })
	local deep, plate = dark(c, 0.55), dark(c, 0.12)
	k.hover = 0.55
	k:oval(deep, 1.24, 1.34, 0.8, at(0, -0.04, 0.12))
	k:head(1.16, 1.24, 0.72, plate, { shine = 0.12 })
	-- Joues, arcades et nez du masque.
	k:sides(function(side)
		k:oval(c, 0.42, 0.34, 0.24, at(side * 0.3, -0.18, -0.28, 0, 0, side * 20))
		k:oval(c, 0.5, 0.17, 0.26, at(side * 0.25, 0.25, -0.3, 0, side * -10, side * 24))
		k:oval(
			INK,
			0.36,
			0.25,
			0.1,
			k:front(k.skull, side * 0.25, 0.07) * at(0, 0, 0, 0, 0, side * 16),
			{ keep = true }
		)
		k:oval(
			glow,
			0.27,
			0.14,
			0.1,
			k:front(k.skull, side * 0.25, 0.07) * at(0, 0, -0.03, 0, 0, side * 20),
			{ neon = true, keep = true }
		)
	end)
	k:oval(c, 0.17, 0.3, 0.24, at(0, 0, -0.36, -8))
	-- Grande bouche à crocs.
	k:oval(INK, 0.62, 0.28, 0.2, at(0, -0.4, -0.23, 12), { keep = true })
	k:oval(glow, 0.4, 0.1, 0.16, at(0, -0.43, -0.27, 12), { neon = true, keep = true })
	for i, x in { -0.22, -0.08, 0.08, 0.22 } do
		local long = if i == 1 or i == 4 then 0.2 else 0.11
		k:tri(WHITE, 0.1, long, 0.06, at(x, -0.3, -0.34, -4, 0, 180), { keep = true })
	end
	-- Grandes cornes.
	k:sides(function(side)
		k:tube(
			horn,
			{ 0.17, 0.15, 0.12, 0.09, 0.05 },
			0.95,
			-95,
			at(side * 0.4, 0.34, 0.06, 0, side * 90, 0) * CFrame.Angles(math.rad(62), 0, 0)
		)
	end)
	-- Mains qui flottent.
	k:sides(function(side)
		k:swinging(at(side * 0.78, -0.62, -0.12, 0, 0, 0), 14, 2.5, side, function()
			k:oval(plate, 0.34, 0.32, 0.26, at(0, 0, 0))
			for i = -1, 1 do
				k:tube(
					{ plate, plate, glow },
					{ 0.06, 0.055, 0.035 },
					0.3,
					-40,
					at(i * 0.1, 0.1, -0.04, -20, 0, -i * 16)
				)
			end
		end)
	end)
end

-- Dominus : une grande capuche au visage noir, une couronne de pointes et une cape.
export type DominusLook = {
	trim: Color3,
	glow: Color3,
	spike: Color3,
	cloth: Look?,
	spikeLook: Look?,
}
function Species.dominus(k: Kit, c: Color3, o: DominusLook)
	local deep = dark(c, 0.4)
	k.hover = 0.35
	-- Capuche, avec sa pointe tombante derrière.
	k:head(1.26, 1.3, 1.14, c, o.cloth)
	local tip = k:tube(c, { 0.36, 0.28, 0.19, 0.1 }, 0.95, 105, at(0, 0.24, 0.28, 48), o.cloth)
	k:ball(o.glow, 0.2, tip, NEON)
	-- Visage vide : noir, avec deux yeux qui brillent.
	k:oval(rgb(12, 8, 18), 0.88, 0.94, 0.44, at(0, -0.06, -0.4), { keep = true })
	k:sides(function(side)
		k:oval(
			o.glow,
			0.24,
			0.12,
			0.08,
			at(side * 0.18, 0.02, -0.6, 0, side * -14, side * 18),
			{ neon = true, keep = true }
		)
	end)
	-- Bord de la capuche.
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		k:oval(
			o.trim,
			0.3,
			0.15,
			0.24,
			at(
				math.sin(a) * 0.47,
				math.cos(a) * 0.51 - 0.05,
				-0.39 - math.cos(a) * 0.03,
				0,
				0,
				-math.deg(a)
			),
			METAL
		)
	end
	-- Couronne de pointes en éventail.
	for i = -2, 2 do
		local long = 0.62 - math.abs(i) * 0.1
		k:group(at(0, 0, -0.02, -6, 0, -i * 27), function()
			k:tri(o.spike, 0.2, long, 0.12, at(0, 0.56, 0), o.spikeLook or METAL)
			if i % 2 == 0 then
				k:ball(o.glow, 0.11, at(0, 0.6 + long, 0), NEON)
			end
		end)
	end
	-- Cape : épaules, buste, bas de la robe.
	k:body(0.92, 0.6, 0.74, at(0, -0.72, 0.08), c, o.cloth)
	k:oval(deep, 1, 0.5, 0.84, at(0, -1.02, 0.1), o.cloth)
	k:oval(o.trim, 0.96, 0.17, 0.8, at(0, -0.54, 0.06), METAL)
	k:sides(function(side)
		k:oval(c, 0.4, 0.3, 0.44, at(side * 0.44, -0.62, 0.04, 0, 0, -side * 18), o.cloth)
		-- Rubans qui pendent devant.
		k:box(o.trim, 0.12, 0.42, 0.04, at(side * 0.16, -0.86, -0.36, 8, 0, side * 4), METAL)
	end)
	k:box(o.glow, 0.17, 0.17, 0.1, at(0, -0.56, -0.36, 0, 0, 45), NEON)
end

-- Fantôme : un drap qui flotte, sans pattes.
function Species.ghost(k: Kit, c: Color3, look: Look?)
	k.hover = 0.45
	k:head(1.14, 1.14, 1, c, look)
	k:body(1.04, 0.86, 0.88, at(0, -0.5, 0.05), c, look)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + 0.5
		k:oval(c, 0.38, 0.46, 0.36, at(math.sin(a) * 0.34, -0.88, math.cos(a) * 0.28 + 0.05), look)
	end
	k:flippers(c, 0.46, -0.24, -0.08, 0.5, 0.26, 62)
end

return Species
