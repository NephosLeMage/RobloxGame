--!strict
-- Les petits objets posés par terre dans chaque monde (redessinés le 23/12 : avant, surtout des
-- ronds et des bandes de couleur). Coquillages, feuilles mortes, fissures de lave, traces de
-- pattes, bonbons tombés... Chaque monde a les siens.
--
-- Rien n'est solide et rien ne fait d'ombre : on marche à travers, et ça coûte très peu. Une
-- centaine de pièces par monde, pas plus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local GroundDetails = {}

type Kit = Sculpt.Kit

local at, light, dark = Sculpt.at, Sculpt.light, Sculpt.dark
local rgb = Color3.fromRGB
local WHITE, GOLD, NEON, METAL = Sculpt.WHITE, Sculpt.GOLD, Sculpt.NEON, Sculpt.METAL
local M = Enum.Material

-- Tout ce qu'un petit dessin peut utiliser : le kit, un tirage au hasard, la couleur du sol.
type Draw = (k: Kit, pick: (a: number, b: number) -> number, ground: Color3) -> ()

local function choose<T>(pick: (number, number) -> number, list: { T }): T
	return list[math.clamp(math.floor(pick(0, #list)) + 1, 1, #list)]
end

------------------------------------------------------------------------
-- Les dessins
------------------------------------------------------------------------
-- Le sol est à y = 0 et monte jusqu'à 0,1 : ce qui est plat commence à 0,12.

-- Touffe d'herbe : deux ou trois brins en éventail.
local function tuft(shade: number): Draw
	return function(k, pick, ground)
		local color = if shade >= 0 then light(ground, shade) else dark(ground, -shade)
		for i = -1, 1, 2 do
			k:oval(
				if i == 1 then light(color, 0.14) else color,
				0.5,
				pick(1.4, 2),
				0.3,
				at(i * 0.26, 0.6, i * 0.08, 0, 0, i * -pick(16, 28))
			)
		end
	end
end

local function pebbles(color: Color3): Draw
	return function(k, pick)
		local s = pick(0.8, 1.5)
		k:oval(color, s * 1.3, s * 0.8, s, at(0, s * 0.25, 0), { mat = M.Slate })
		k:oval(light(color, 0.16), s * 0.7, s * 0.5, s * 0.6, at(s * 0.85, s * 0.14, s * 0.3))
	end
end

-- Feuille avec sa nervure.
local function leaves(colors: { Color3 }): Draw
	return function(k, pick)
		local color = choose(pick, colors)
		k:oval(color, 1, 0.14, 1.9, at(0, 0.24, 0, 0, 0, pick(-10, 10)))
		k:box(dark(color, 0.25), 0.12, 0.1, 2.3, at(0, 0.3, 0.15))
	end
end

local function petals(colors: { Color3 }): Draw
	return function(k, pick)
		local color = choose(pick, colors)
		for i = 0, 2 do
			k:oval(
				color,
				0.55,
				0.14,
				0.8,
				at(
					math.cos(i * 2.2) * (0.5 + i * 0.4),
					0.2 + i * 0.03,
					math.sin(i * 2.2) * 0.9,
					0,
					i * 70,
					12
				)
			)
		end
	end
end

-- Trèfle à quatre feuilles.
local function clover(k: Kit, _pick: (number, number) -> number, ground: Color3)
	local color = dark(ground, 0.16)
	for i = 0, 3 do
		k:oval(
			color,
			0.62,
			0.16,
			0.7,
			at(0, 0.42, 0, 0, i * 90 + 45, 0) * at(0, 0, -0.42, 12, 0, 0)
		)
	end
end

-- Coccinelle.
local function ladybug(k: Kit)
	k:oval(rgb(236, 58, 62), 1.1, 0.8, 1.3, at(0, 0.36, 0), { shine = 0.1 })
	k:oval(rgb(38, 30, 44), 0.7, 0.55, 0.6, at(0, 0.34, -0.66))
	k:box(rgb(38, 30, 44), 0.08, 0.86, 1.2, at(0, 0.36, 0.03))
	k:oval(rgb(38, 30, 44), 0.34, 0.2, 0.36, at(-0.32, 0.68, 0, 0, 0, 30))
	k:oval(rgb(38, 30, 44), 0.34, 0.2, 0.36, at(0.32, 0.68, 0.1, 0, 0, -30))
end

local function acorn(k: Kit)
	k:oval(rgb(196, 130, 66), 0.8, 0.8, 1.2, at(0, 0.42, 0))
	k:oval(rgb(110, 74, 48), 0.96, 0.96, 0.7, at(0, 0.44, 0.42), { mat = M.Wood })
end

local function twig(color: Color3): Draw
	return function(k, pick)
		k:cyl(color, 0.3, pick(2.6, 3.8), at(0, 0.24, 0, 90, 0, 0), { mat = M.Wood })
		k:cyl(light(color, 0.1), 0.24, 1.2, at(0.4, 0.26, 0.3, 90, 0, 42), { mat = M.Wood })
	end
end

local function toadstool(colors: { Color3 }): Draw
	return function(k, pick)
		local h = pick(0.7, 1.2)
		k:cyl(rgb(250, 238, 222), 0.4, h, at(0, h / 2, 0))
		k:oval(choose(pick, colors), 1.3, 0.8, 1.3, at(0, h + 0.1, 0))
	end
end

-- Vague de sable dessinée par le vent.
local function ripple(k: Kit, pick: (number, number) -> number, ground: Color3)
	k:oval(light(ground, 0.13), 1.7, 0.36, pick(6, 12), at(0, 0.11, 0), { mat = M.Sand })
end

-- Coquillage en éventail.
local function shell(k: Kit, pick: (number, number) -> number)
	local color = choose(pick, { rgb(255, 176, 170), rgb(255, 226, 190), rgb(214, 186, 246) })
	for i = -1, 1 do
		k:oval(
			if i == 0 then light(color, 0.2) else color,
			0.62,
			0.42,
			1.5,
			at(0, 0.24, 0.5, 0, i * 34, 0) * at(0, i == 0 and 0.05 or 0, -0.6, 10, 0, 0)
		)
	end
end

local function starfish(k: Kit, pick: (number, number) -> number)
	local color = choose(pick, { rgb(255, 128, 92), rgb(255, 186, 84), rgb(236, 110, 150) })
	k:star(color, pick(2, 2.8), 0.34, at(0, 0.26, 0, 90, 0, 0))
end

local function bone(k: Kit)
	local ivory = rgb(250, 240, 220)
	k:cyl(ivory, 0.4, 2.2, at(0, 0.32, 0, 90, 0, 0))
	for _, side in { -1, 1 } do
		k:oval(ivory, 0.95, 0.5, 0.6, at(0, 0.34, side * 1.15))
	end
end

-- Fissure en zigzag.
local function crack(color: Color3?, glow: boolean?): Draw
	return function(k, pick, ground)
		local z = 0
		local x = 0
		for i = 1, 3 do
			local long = pick(1.8, 3.6)
			local turn = (if i % 2 == 0 then 1 else -1) * pick(18, 34)
			local r = math.rad(turn)
			k:box(
				color or dark(ground, 0.42),
				0.55 - i * 0.1,
				0.12,
				long + 0.3,
				at(
					x - math.sin(r) * long / 2,
					0.13 + i * 0.012,
					z - math.cos(r) * long / 2,
					0,
					turn,
					0
				),
				if glow then NEON else { smooth = true }
			)
			x -= math.sin(r) * long
			z -= math.cos(r) * long
		end
	end
end

local function lump(color: Color3): Draw
	return function(k, pick)
		local s = pick(1.4, 2.8)
		k:oval(color, s * 1.3, s * 0.5, s, at(0, 0.1, 0), { smooth = true })
	end
end

-- Traces de pattes dans la neige.
local function tracks(k: Kit, _pick: (number, number) -> number, ground: Color3)
	for i = 0, 4 do
		k:oval(
			dark(ground, 0.16),
			0.6,
			0.1,
			0.85,
			at(if i % 2 == 0 then -0.5 else 0.5, 0.13, 3 - i * 1.5)
		)
	end
end

-- Éclats pointus (glace, cristal, obsidienne).
local function shards(colors: { Color3 }, look: Sculpt.Look?): Draw
	return function(k, pick)
		local color = choose(pick, colors)
		k:wedge(color, 0.5, pick(1, 1.8), 0.7, at(0, 0.6, 0, 0, 0, pick(-14, 14)), look)
		k:wedge(light(color, 0.2), 0.4, 0.8, 0.5, at(0.6, 0.35, 0.2, 0, 130, 12), look)
	end
end

local function glow(colors: { Color3 }): Draw
	return function(k, pick)
		k:oval(choose(pick, colors), 0.5, 0.36, 0.5, at(0, pick(0.2, 0.3), 0), NEON)
	end
end

-- Flaque et son nénuphar.
local function puddle(k: Kit, pick: (number, number) -> number)
	local d = pick(5, 9)
	k:cyl(rgb(78, 142, 122), d, 0.12, at(0, 0.12, 0), { glass = true, alpha = 0.15 })
	k:cyl(rgb(104, 172, 84), d * 0.3, 0.12, at(d * 0.18, 0.2, d * 0.1), { smooth = true })
	k:oval(rgb(255, 176, 208), 0.7, 0.6, 0.7, at(d * 0.18, 0.44, d * 0.1))
end

local function bubbles(color: Color3): Draw
	return function(k, pick)
		local s = pick(0.8, 1.4)
		k:ball(color, s, at(0, s * 0.5, 0), { glass = true, alpha = 0.4 })
		k:ball(color, s * 0.55, at(s * 0.8, s * 0.32, 0.2), { glass = true, alpha = 0.4 })
	end
end

-- Pois plat, comme sur du papier cadeau.
local function dot(colors: { Color3 }): Draw
	return function(k, pick)
		k:cyl(
			choose(pick, colors),
			pick(2.4, 4.6),
			0.12,
			at(0, pick(0.11, 0.17), 0),
			{ smooth = true }
		)
	end
end

-- Vermicelles en sucre.
local function sprinkles(k: Kit, pick: (number, number) -> number)
	local colors = { rgb(255, 92, 128), rgb(92, 200, 255), rgb(255, 214, 84), rgb(130, 226, 130) }
	for i = 0, 2 do
		k:cyl(
			colors[(i + math.floor(pick(0, 4))) % 4 + 1],
			0.36,
			1.3,
			at(math.cos(i * 2.1) * 1.1, 0.26, math.sin(i * 2.1) * 1.1, 90, 0, i * 64)
		)
	end
end

-- Bonbon dans son papier.
local function sweet(k: Kit, pick: (number, number) -> number)
	local color = choose(pick, { rgb(255, 92, 140), rgb(120, 180, 255), rgb(170, 226, 110) })
	k:ball(color, 1.2, at(0, 0.6, 0), { shine = 0.1 })
	for _, side in { -1, 1 } do
		k:tri(WHITE, 0.9, 0.7, 0.3, at(side * 1.15, 0.6, 0, 0, 0, side * 90))
	end
end

local function brokenTile(k: Kit, pick: (number, number) -> number, ground: Color3)
	local stone = light(ground, 0.34)
	k:box(stone, 1.7, 0.3, 1.5, at(0, 0.2, 0, 3, 0, pick(-5, 5)), { mat = M.Slate })
	k:box(dark(stone, 0.1), 1, 0.3, 1.2, at(1.5, 0.18, 0.5, 0, 24, -4), { mat = M.Slate })
end

-- Cratère de météorite.
local function crater(k: Kit, pick: (number, number) -> number, ground: Color3)
	local d = pick(3, 6)
	k:cyl(light(ground, 0.2), d, 0.2, at(0, 0.12, 0), { mat = M.Slate })
	k:cyl(dark(ground, 0.45), d * 0.7, 0.2, at(d * 0.03, 0.16, 0), { mat = M.Slate })
end

-- Circuit imprimé : une piste coudée et sa pastille.
local function circuit(k: Kit, pick: (number, number) -> number)
	local color = choose(pick, { rgb(0, 236, 224), rgb(255, 64, 204), rgb(122, 108, 255) })
	local a, b = pick(3, 6), pick(2, 4)
	k:box(color, 0.24, 0.12, a, at(0, 0.13, -a / 2), NEON)
	k:box(color, b, 0.12, 0.24, at(b / 2, 0.145, -a), NEON)
	k:cyl(color, 0.9, 0.14, at(b, 0.15, -a), NEON)
end

local function pixel(k: Kit, pick: (number, number) -> number)
	local s = pick(0.5, 0.9)
	k:box(
		choose(pick, { rgb(0, 236, 224), rgb(255, 64, 204), rgb(255, 230, 100) }),
		s,
		s,
		s,
		at(0, s * 0.5 + 0.1, 0),
		NEON
	)
end

local function puff(k: Kit, pick: (number, number) -> number)
	local s = pick(1.4, 2.2)
	k:oval(WHITE, s * 1.4, s * 0.8, s, at(0, s * 0.3, 0), { smooth = true })
	k:oval(WHITE, s * 0.9, s * 0.6, s * 0.8, at(s * 0.8, s * 0.2, 0.1), { smooth = true })
end

local function fallenStar(k: Kit, pick: (number, number) -> number)
	k:star(rgb(255, 232, 130), pick(1.8, 2.8), 0.24, at(0, 0.22, 0, 90, 0, 0), NEON)
end

local function root(k: Kit, pick: (number, number) -> number)
	local bark = rgb(112, 80, 52)
	k:tube(
		{ bark, light(bark, 0.08) },
		{ 0.36, 0.26 },
		pick(3.4, 5),
		34,
		at(0, 0, 1.8, -74, 0, 0),
		{
			mat = M.Wood,
		}
	)
end

-- Losange de marbre doré incrusté dans le sol.
local function inlay(k: Kit)
	k:box(GOLD, 1.7, 0.12, 1.7, at(0, 0.13, 0, 0, 45, 0), METAL)
end

------------------------------------------------------------------------
-- Quels petits objets dans quel monde : nombre, place (rayon) et dessin
------------------------------------------------------------------------

type Entry = { count: number, radius: number, draw: Draw }
local function some(count: number, radius: number, draw: Draw): Entry
	return { count = count, radius = radius, draw = draw }
end

local GREY = rgb(172, 170, 178)
local PINKS = { rgb(255, 190, 214), rgb(255, 226, 238), rgb(255, 214, 120) }
local STARS = { WHITE, rgb(255, 230, 120), rgb(190, 160, 255) }

local LISTS: { [string]: { Entry } } = {
	ville = {
		some(10, 1.4, petals(PINKS)),
		some(8, 1.2, leaves({ rgb(120, 190, 90), rgb(226, 178, 74) })),
		some(8, 1.6, pebbles(rgb(222, 178, 130))),
	},
	prairie = {
		some(30, 0.8, tuft(-0.18)),
		some(8, 1.4, clover),
		some(8, 1.4, petals(PINKS)),
		some(7, 1.6, pebbles(GREY)),
		some(4, 1, ladybug),
	},
	foret = {
		some(20, 1.2, leaves({ rgb(222, 132, 58), rgb(196, 86, 50), rgb(226, 178, 74) })),
		some(18, 0.8, tuft(-0.18)),
		some(10, 0.9, toadstool({ rgb(226, 62, 62), rgb(214, 156, 92) })),
		some(8, 1, acorn),
		some(7, 2, twig(rgb(118, 82, 56))),
	},
	plage = {
		some(20, 6, ripple),
		some(12, 1, shell),
		some(5, 1.4, starfish),
		some(7, 1.6, pebbles(rgb(226, 206, 176))),
	},
	desert = {
		some(26, 6, ripple),
		some(12, 0.8, tuft(0.1)),
		some(9, 1.6, pebbles(rgb(214, 166, 104))),
		some(5, 1.6, bone),
	},
	canyon = {
		some(16, 4, crack()),
		some(12, 1.6, pebbles(rgb(196, 104, 74))),
		some(8, 0.8, tuft(0.16)),
		some(3, 1.6, bone),
	},
	neige = {
		some(22, 1.8, lump(WHITE)),
		some(7, 3.6, tracks),
		some(9, 0.9, shards({ rgb(176, 226, 250) }, { glass = true, alpha = 0.1 })),
		some(5, 2, twig(rgb(120, 92, 72))),
	},
	glacier = {
		some(14, 4, crack(WHITE)),
		some(
			16,
			0.9,
			shards({ rgb(150, 214, 250), rgb(196, 236, 255) }, { glass = true, alpha = 0.1 })
		),
		some(10, 1.8, lump(WHITE)),
	},
	marais = {
		some(12, 5, puddle),
		some(16, 0.8, tuft(-0.2)),
		some(7, 1.4, bubbles(rgb(170, 226, 160))),
		some(6, 2, twig(rgb(94, 74, 54))),
	},
	champignons = {
		some(20, 2.4, dot({ WHITE, rgb(255, 196, 228), rgb(255, 224, 140) })),
		some(20, 0.9, toadstool({ rgb(240, 74, 90), rgb(104, 122, 244), rgb(255, 170, 60) })),
		some(12, 0.6, glow({ rgb(190, 255, 170), rgb(255, 240, 150) })),
	},
	cristaux = {
		some(
			22,
			0.9,
			shards({ rgb(190, 120, 255), rgb(255, 130, 220), rgb(120, 170, 255) }, { shine = 0.2 })
		),
		some(20, 0.6, glow(STARS)),
		some(6, 4, crack(rgb(206, 140, 255), true)),
	},
	bonbons = {
		some(16, 1.6, sprinkles),
		some(8, 1.6, sweet),
		some(12, 2.4, dot({ rgb(255, 214, 120), rgb(170, 226, 255), rgb(255, 150, 190) })),
	},
	ruines = {
		some(12, 2, brokenTile),
		some(8, 4, crack()),
		some(16, 0.8, tuft(-0.24)),
	},
	cendres = {
		some(12, 4, crack(rgb(196, 74, 32), true)),
		some(14, 1.8, lump(rgb(128, 118, 122))),
		some(8, 2, twig(rgb(46, 38, 40))),
	},
	volcan = {
		some(22, 4, crack(rgb(255, 110, 30), true)),
		some(14, 0.9, shards({ rgb(60, 50, 70), rgb(84, 62, 78) }, { shine = 0.3 })),
	},
	etoiles = {
		some(26, 0.6, glow(STARS)),
		some(7, 1.4, fallenStar),
		some(8, 1.6, pebbles(rgb(150, 136, 206))),
	},
	jungle = {
		some(18, 1.2, leaves({ rgb(68, 160, 72), rgb(128, 196, 82), rgb(224, 190, 70) })),
		some(18, 0.8, tuft(-0.2)),
		some(8, 2.4, root),
		some(7, 1.4, petals({ rgb(255, 96, 120), rgb(255, 170, 60) })),
	},
	recif = {
		some(12, 6, ripple),
		some(12, 1, shell),
		some(13, 1.4, bubbles(rgb(220, 248, 255))),
		some(5, 1.4, starfish),
	},
	arcenciel = {
		some(14, 2, puff),
		some(
			18,
			0.6,
			glow({ rgb(255, 130, 140), rgb(255, 214, 90), rgb(120, 200, 255), rgb(190, 140, 255) })
		),
		some(5, 1.4, fallenStar),
	},
	neon = { some(20, 4, circuit), some(14, 0.8, pixel) },
	galaxie = {
		some(15, 3, crater),
		some(20, 0.6, glow(STARS)),
		some(9, 0.9, shards({ rgb(150, 110, 255), rgb(90, 220, 230) }, { shine = 0.25 })),
	},
	vip = {
		some(18, 1.4, inlay),
		some(12, 1.4, petals({ WHITE, rgb(255, 226, 150), rgb(255, 196, 206) })),
	},
}

-- Pose tous les petits objets d'un monde. place(rayon) donne une position libre au sol.
function GroundDetails.build(
	worldId: string,
	ground: Color3,
	place: (radius: number) -> Vector3?,
	random: Random,
	parent: Instance
)
	local function pick(a: number, b: number): number
		return random:NextNumber(a, b)
	end
	for _, entry in LISTS[worldId] or {} do
		for _ = 1, entry.count do
			local position = place(entry.radius)
			if position then
				local frame = CFrame.new(position) * CFrame.Angles(0, pick(0, math.pi * 2), 0)
				entry.draw(
					Sculpt.new(parent, frame, pick(1.1, 1.5), { shadows = false }),
					pick,
					ground
				)
			end
		end
	end
end

return GroundDetails
