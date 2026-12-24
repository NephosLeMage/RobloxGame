--!strict
-- La nature des 20 mondes : arbres, buissons, fleurs, rochers, cristaux, bonbons, coraux...
-- (redessinés le 23/12, demande de Nephos : « refais ça avec toutes les textures du jeu »).
-- Chaque monde a ses propres plantes : chênes dans la prairie, saules au marais, coraux au
-- récif, pylônes à Neon City... Tout est en Parts (shared/Sculpt), dessins originaux.
--
-- Un décor = une fonction (position au sol, parent). Le tronc et les rochers sont solides, les
-- feuilles non. WorldSystem choisit les nombres et trouve les places libres.
-- Attention au nombre de pièces : ces décors sont posés des dizaines de fois.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local Nature = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look
export type Builder = (Vector3, Instance) -> ()

local random = Random.new(2312)

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD
local NEON, METAL = Sculpt.NEON, Sculpt.METAL
local BARK: Look = { mat = Enum.Material.Wood }
local TRUNK: Look = { mat = Enum.Material.Wood, solid = true }
local ROCK: Look = { mat = Enum.Material.Slate, solid = true }
local HARD: Look = { solid = true }
local SNOW = rgb(250, 252, 255)

local function pick<T>(list: { T }): T
	return list[random:NextInteger(1, #list)]
end

-- Prépare un décor : son modèle, tourné au hasard, à une taille au hasard entre a et b.
local function start(name: string, position: Vector3, parent: Instance, a: number, b: number): Kit
	local m = Sculpt.model(name, parent)
	local turn = CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	return Sculpt.new(m, CFrame.new(position) * turn, random:NextNumber(a, b), { shine = 0.04 })
end

------------------------------------------------------------------------
-- Morceaux communs
------------------------------------------------------------------------

-- Tronc évasé avec ses racines, un nœud dans l'écorce et deux grosses branches en Y qui
-- portent le feuillage. Le haut est à y = h.
local function trunk(k: Kit, bark: Color3, h: number, d: number, roots: number?)
	k:cyl(bark, d, h * 0.92, at(0, h * 0.46, 0), TRUNK)
	k:oval(dark(bark, 0.06), d * 1.6, d * 1.7, d * 1.6, at(0, 0.3, 0), BARK)
	around(roots or 3, d * 0.86, 0.3, function(cf, i)
		k:oval(
			if i % 2 == 0 then dark(bark, 0.14) else dark(bark, 0.06),
			d * 0.52,
			d * 0.62,
			d * 1.35,
			cf * at(0, 0, 0, -18, 0, 0),
			BARK
		)
	end, 20)
	for _, side in { -1, 1 } do
		k:oval(
			light(bark, 0.05),
			d * 0.66,
			h * 0.62,
			d * 0.66,
			at(side * h * 0.13, h * 0.94, side * 0.2, 0, 0, side * -34),
			BARK
		)
	end
	k:oval(dark(bark, 0.24), d * 0.5, d * 0.62, d * 0.24, at(d * 0.1, h * 0.46, -d * 0.46), BARK)
end

-- Feuillage touffu : un cœur foncé, une couronne de grosses touffes en bas, une plus claire
-- en haut, et le dessus au soleil. w = largeur.
local function crown(k: Kit, color: Color3, y: number, w: number)
	k:oval(dark(color, 0.2), w * 0.86, w * 0.56, w * 0.86, at(0, y + w * 0.04, 0))
	around(5, w * 0.33, y + w * 0.02, function(cf, i)
		k:oval(
			if i % 2 == 0 then dark(color, 0.09) else color,
			w * 0.5,
			w * 0.42,
			w * 0.46,
			cf * at(0, (i % 2) * w * 0.05, 0, 8, 0, 0)
		)
	end)
	around(4, w * 0.2, y + w * 0.27, function(cf, i)
		k:oval(
			if i % 2 == 0 then light(color, 0.07) else color,
			w * 0.46,
			w * 0.38,
			w * 0.44,
			cf * at(0, (i % 3) * w * 0.02, 0)
		)
	end, 28)
	k:oval(light(color, 0.18), w * 0.44, w * 0.32, w * 0.42, at(w * 0.03, y + w * 0.45, 0))
end

-- Touffe d'herbe : trois brins ovales en éventail.
local function tuft(k: Kit, color: Color3, cf: CFrame, s: number)
	for i = -1, 1 do
		k:oval(
			if i == 0 then light(color, 0.15) else color,
			0.34 * s,
			1.5 * s,
			0.24 * s,
			cf * at(i * 0.24 * s, 0.55 * s, i * 0.05, 0, 0, i * -24)
		)
	end
end

-- Petit champignon : pied, chapeau et un gros pois.
local function toadstool(k: Kit, cf: CFrame, s: number, cap: Color3)
	k:cyl(rgb(255, 240, 215), 0.36 * s, 0.9 * s, cf * at(0, 0.4 * s, 0))
	k:oval(cap, 1.3 * s, 0.75 * s, 1.3 * s, cf * at(0, 0.95 * s, 0))
	k:oval(WHITE, 0.45 * s, 0.2 * s, 0.45 * s, cf * at(0.18 * s, 1.24 * s, -0.2 * s, -20, 0, -14))
end

------------------------------------------------------------------------
-- Arbres
------------------------------------------------------------------------

-- Arbre rond. leaves : couleurs possibles du feuillage ; fruits : couleurs des fruits (ou nil).
local function roundTree(
	name: string,
	bark: Color3,
	leaves: { Color3 },
	fruits: { Color3 }?,
	look: Look?,
	petals: boolean?
): Builder
	return function(position, parent)
		local k = start(name, position, parent, 0.85, 1.2)
		local color = pick(leaves)
		local h = random:NextNumber(7, 9)
		trunk(k, bark, h, 2)
		crown(k, color, h + 1.9, 11)
		-- Une branche basse avec sa touffe.
		k:oval(bark, 0.8, 4.4, 0.8, at(-1.6, h * 0.62, 0.3, 0, 0, 62), BARK)
		k:oval(light(color, 0.05), 3.2, 2.6, 3, at(-3.5, h * 0.62 + 1.2, 0.3))
		if fruits then
			local fruit = pick(fruits)
			around(5, 5.2, h + 1.6, function(cf, i)
				k:ball(fruit, 1, cf * at(0, (i % 2) * 2.4, (i % 2) * 0.9), look)
			end, 40)
		end
		if petals then
			-- Pétales tombés au pied de l'arbre.
			around(4, 3.4, 0.1, function(cf, i)
				k:oval(light(color, 0.25), 1.1, 0.14, 0.7, cf * at(0, 0, i % 2 * 1.4, 0, i * 50, 0))
			end, 15)
		end
	end
end

-- Chêne de la prairie et de la ville : pommes, oranges ou fleurs.
Nature.oak = roundTree(
	"Chene",
	rgb(150, 98, 60),
	{ rgb(104, 200, 78), rgb(128, 212, 74), rgb(84, 184, 88) },
	{ rgb(255, 78, 84), rgb(255, 165, 50), rgb(255, 236, 120) }
)
-- Cerisier en fleurs.
Nature.blossom = roundTree(
	"Cerisier",
	rgb(120, 78, 70),
	{ rgb(255, 160, 204), rgb(255, 184, 218) },
	{ rgb(255, 250, 235) },
	nil,
	true
)
-- Arbre barbe à papa (Rainbow).
Nature.cottonTree = roundTree(
	"ArbreBarbeAPapa",
	rgb(255, 246, 235),
	{ rgb(255, 180, 220), rgb(170, 215, 255), rgb(205, 180, 255), rgb(255, 236, 160) },
	{ rgb(255, 120, 170), rgb(120, 200, 255) },
	NEON
)

-- Grand arbre de la forêt : tronc penché, trois branches qui portent chacune un plateau de
-- feuilles, un trou de hibou ou des champignons.
function Nature.forestTree(position: Vector3, parent: Instance)
	local k = start("ArbreForet", position, parent, 0.85, 1.25)
	local bark = rgb(124, 82, 54)
	local color = pick({ rgb(70, 164, 76), rgb(92, 178, 66), rgb(54, 146, 82) })
	k:cyl(bark, 2.6, 8, at(0, 4, 0), TRUNK)
	k:oval(bark, 2.3, 9, 2.3, at(-0.6, 9.6, 0, 0, 0, 10), BARK)
	k:oval(dark(bark, 0.06), 4.2, 3.6, 4.2, at(0, 0.3, 0), BARK)
	around(4, 2.3, 0.35, function(cf, i)
		k:oval(dark(bark, 0.08 + (i % 2) * 0.08), 1.4, 1.7, 3.6, cf * at(0, 0, 0, -18, 0, 0), BARK)
	end, 20)
	-- Trois branches et leurs plateaux (dessous foncé, dessus clair).
	for i, spec in
		{
			{ 3.6, 9, 0.8, 34, 7.4 },
			{ -4, 11, -0.8, -40, 8 },
			{ 0.4, 10.4, 3.4, 0, 6.6 },
		}
	do
		local x, y, z, w = spec[1], spec[2], spec[3], spec[5]
		k:oval(
			bark,
			1,
			5.4,
			1,
			at(x * 0.45, y - 1.8, z * 0.45, if i == 3 then 40 else 0, 0, -spec[4] * 1.3),
			BARK
		)
		k:oval(dark(color, 0.16), w, w * 0.34, w * 0.92, at(x, y, z))
		k:oval(
			if i == 2 then light(color, 0.08) else color,
			w * 0.8,
			w * 0.4,
			w * 0.76,
			at(x * 1.04, y + w * 0.14, z)
		)
	end
	-- Le sommet.
	k:oval(dark(color, 0.1), 8.6, 3.6, 8.2, at(-1.2, 14, 0))
	k:oval(color, 6.8, 3.4, 6.6, at(-1, 15.4, 0.2))
	k:oval(light(color, 0.18), 4.2, 2.4, 4, at(-1.3, 16.9, 0))
	if random:NextNumber() < 0.4 then
		-- Un hibou regarde depuis son trou.
		k:oval(INK, 1.5, 1.9, 0.6, at(0, 5, -1.12))
		for _, side in { -1, 1 } do
			k:ball(rgb(255, 214, 80), 0.5, at(side * 0.32, 5.2, -1.36), NEON)
		end
	else
		for i = 0, 1 do
			k:oval(
				pick({ rgb(235, 90, 70), rgb(255, 176, 80) }),
				1.9 - i * 0.3,
				0.6,
				1.7 - i * 0.3,
				at(0.5 - i * 1.1, 3 + i * 1.3, -1.35)
			)
		end
	end
end

-- Sapin : un cœur pointu et trois étages de branches qui tombent. snow = neige dessus.
local function pine(name: string, greens: { Color3 }, snow: boolean): Builder
	return function(position, parent)
		local k = start(name, position, parent, 0.8, 1.15)
		local green = pick(greens)
		local bark = rgb(134, 88, 58)
		k:cyl(bark, 1.8, 4, at(0, 2, 0), TRUNK)
		k:oval(dark(bark, 0.08), 3, 1.9, 3, at(0, 0.2, 0), BARK)
		k:oval(dark(green, 0.22), 4.8, 11, 4.8, at(0, 7.4, 0))
		k:oval(dark(green, 0.18), 3, 10, 3, at(0, 12.4, 0))
		for tier, spec in
			{ { 3.7, 7, 5.8 }, { 6.8, 6, 4.8 }, { 9.8, 5, 3.8 }, { 12.6, 4, 2.8 }, { 15, 3, 1.8 } }
		do
			local y, n, long = spec[1], spec[2], spec[3]
			around(n, long * 0.58, y, function(cf, i)
				local tone = if (i + tier) % 2 == 0 then green else light(green, 0.1 + tier * 0.02)
				k:oval(tone, long * 0.86, 1.7, long * 1.24, cf * at(0, 0, 0, -32, 0, 0))
				if snow and (i + tier) % 2 == 0 and tier < 5 then
					k:oval(SNOW, long * 0.66, 0.9, long, cf * at(0, 0.66, -0.15, -32, 0, 0))
				end
			end, tier * 23)
		end
		k:oval(if snow then SNOW else light(green, 0.24), 1.3, 3.8, 1.3, at(0, 17, 0))
	end
end
Nature.pine = pine("Sapin", { rgb(54, 142, 92), rgb(66, 156, 92), rgb(44, 126, 84) }, false)
Nature.snowPine = pine("SapinEnneige", { rgb(64, 142, 122), rgb(54, 130, 112) }, true)

-- Cyprès des ruines : une flamme de feuilles, entourée de lierre, sur un vieux pot de pierre.
function Nature.cypress(position: Vector3, parent: Instance)
	local k = start("Cypres", position, parent, 0.85, 1.2)
	local green = pick({ rgb(88, 140, 72), rgb(104, 152, 78) })
	k:cyl(rgb(188, 182, 160), 4, 1.8, at(0, 0.9, 0), ROCK)
	k:cyl(rgb(168, 162, 140), 4.6, 0.6, at(0, 1.9, 0), ROCK)
	k:cyl(rgb(118, 82, 54), 1.1, 2, at(0, 2.8, 0), BARK)
	k:oval(dark(green, 0.14), 4.4, 9.5, 4.4, at(0, 7.4, 0))
	k:oval(green, 3.6, 8, 3.6, at(0.25, 8.9, -0.2))
	k:oval(light(green, 0.16), 2.1, 5, 2.1, at(0, 11.4, 0))
	around(3, 1.9, 5.2, function(cf, i)
		k:oval(light(green, 0.08), 1.7, 2.6, 1.2, cf * at(0, i * 1.2, 0.15 * i, 12, 0, 0))
	end)
end

-- Saule du marais : tronc tordu, chapeau de feuilles et longues mèches qui pendent.
function Nature.willow(position: Vector3, parent: Instance)
	local k = start("Saule", position, parent, 0.85, 1.1)
	local green = pick({ rgb(112, 150, 72), rgb(94, 138, 78), rgb(130, 158, 70) })
	local bark = rgb(96, 78, 58)
	trunk(k, bark, 8.4, 2.3, 4)
	k:oval(dark(green, 0.18), 10.4, 4.6, 10, at(0, 9.8, 0))
	around(4, 2.7, 11, function(cf, i)
		k:oval(if i % 2 == 0 then green else light(green, 0.08), 5.6, 4, 5.2, cf)
	end)
	k:oval(light(green, 0.18), 5, 2.8, 4.8, at(-0.4, 13, 0))
	-- Mèches : de loin, un rideau ; de près, des pointes plus claires.
	around(9, 4.5, 7, function(cf, i)
		local long = 5 + (i * 2 % 3) * 1.2
		k:oval(
			if i % 2 == 0 then green else light(green, 0.12),
			1.8,
			long,
			0.9,
			cf * at(0, 0, 0, 5, 0, 0)
		)
		if i % 3 == 0 then
			k:oval(light(green, 0.3), 0.9, 1.8, 0.6, cf * at(0.2, -long * 0.42, -0.4, 5, 0, 0))
		end
	end)
	if random:NextNumber() < 0.5 then
		k:ball(rgb(210, 255, 130), 0.6, at(2.4, 5.4, -2.6), NEON)
		k:ball(rgb(210, 255, 130), 0.45, at(-2.8, 4.2, -1.8), NEON)
	end
end

-- Géant de la jungle : tronc à contreforts, parasol de feuilles, lianes et fleurs.
function Nature.jungleTree(position: Vector3, parent: Instance)
	local k = start("ArbreJungle", position, parent, 0.8, 1.15)
	local green = pick({ rgb(56, 156, 66), rgb(76, 172, 58), rgb(40, 136, 76) })
	local bark = rgb(132, 92, 56)
	k:cyl(bark, 2.1, 12, at(0, 6, 0), TRUNK)
	k:oval(dark(bark, 0.06), 3.4, 4.6, 3.4, at(0, 0.6, 0), BARK)
	around(4, 1.6, 1.4, function(cf)
		k:wedge(dark(bark, 0.12), 0.8, 4.2, 2.8, cf * at(0, 0.4, -0.4, 0, 0, 0), BARK)
	end)
	k:oval(dark(green, 0.18), 12, 3.6, 11.6, at(0, 11.8, 0))
	around(5, 3.4, 13, function(cf, i)
		k:oval(
			if i % 2 == 0 then green else light(green, 0.07),
			6,
			3.8,
			5.4,
			cf * at(0, (i % 2) * 0.5, 0)
		)
	end)
	k:oval(light(green, 0.18), 6, 3.2, 5.8, at(-0.3, 15.4, 0))
	-- Grandes feuilles qui dépassent, lianes et fleur.
	around(4, 5.6, 11.2, function(cf, i)
		k:oval(
			if i % 2 == 0 then light(green, 0.2) else green,
			2,
			0.4,
			4,
			cf * at(0, 0, 0, -22, 0, 0)
		)
	end, 30)
	k:cyl(rgb(110, 170, 60), 0.28, 6.4, at(2.6, 8.2, -1.4, 4, 0, 0))
	k:cyl(rgb(110, 170, 60), 0.28, 4.6, at(-2.2, 9, 1.8, -4, 0, 4))
	k:oval(pick({ rgb(255, 90, 140), rgb(255, 190, 60) }), 1.1, 1.1, 1.1, at(2.6, 5.1, -1.5))
end

-- Arbre brûlé des terres de cendres : branches nues et braises.
function Nature.burntTree(position: Vector3, parent: Instance)
	local k = start("ArbreBrule", position, parent, 0.9, 1.3)
	local coal = rgb(52, 44, 50)
	trunk(k, coal, 7, 1.7, 4)
	for i, spec in { { 50, 4.6, 5.2 }, { 170, 4, 6.2 }, { 290, 3.4, 7 } } do
		k:group(at(0, spec[3], 0, 0, spec[1], 0), function()
			k:oval(
				light(coal, 0.06),
				0.7,
				spec[2],
				0.7,
				at(0, spec[2] * 0.32, -spec[2] * 0.3, -44, 0, 0),
				BARK
			)
			k:oval(
				coal,
				0.45,
				2.2,
				0.45,
				at(0.4, spec[2] * 0.55 + 0.8, -spec[2] * 0.52, 8, 0, -20),
				BARK
			)
			k:ball(
				if i == 2 then rgb(255, 205, 90) else rgb(255, 120, 40),
				0.6,
				at(0.7, spec[2] * 0.55 + 1.9, -spec[2] * 0.52),
				NEON
			)
		end)
	end
	k:oval(rgb(255, 120, 40), 0.35, 1.8, 0.3, at(0.1, 2.6, -0.85), NEON)
end

-- Arbre d'or (Jardin VIP) : tronc ivoire, feuilles d'or et gemmes.
function Nature.goldenTree(position: Vector3, parent: Instance)
	local k = start("ArbreDor", position, parent, 0.95, 1.25)
	trunk(k, rgb(255, 246, 228), 9, 2, 4)
	crown(k, rgb(255, 208, 74), 10.6, 9)
	around(4, 3.9, 10.2, function(cf, i)
		k:gem(
			if i % 2 == 0 then rgb(120, 215, 255) else rgb(255, 130, 190),
			1.1,
			cf * at(0, (i % 2) * 1.6, 0)
		)
	end, 35)
end

-- Arbre à étoiles (Starfield) : feuillage couleur nuit, fruits en étoile.
function Nature.starTree(position: Vector3, parent: Instance)
	local k = start("ArbreEtoiles", position, parent, 0.95, 1.2)
	trunk(k, rgb(196, 178, 255), 9, 1.9, 4)
	crown(k, pick({ rgb(108, 92, 220), rgb(140, 100, 232) }), 10.6, 9)
	around(3, 5.1, 10.4, function(cf, i)
		k:star(rgb(255, 236, 130), 2.1, 0.35, cf * at(0, (i % 2) * 1.8, -0.1, 0, 0, i * 20), NEON)
	end, 20)
end

------------------------------------------------------------------------
-- Buissons, fougères, herbes et fleurs
------------------------------------------------------------------------

-- Buisson rond avec des baies ou des fleurs.
local function bush(name: string, leaves: { Color3 }, berries: { Color3 }): Builder
	return function(position, parent)
		local k = start(name, position, parent, 0.85, 1.2)
		local color = pick(leaves)
		k:oval(dark(color, 0.16), 4.8, 3, 4.4, at(0, 1.1, 0))
		around(3, 1.2, 1.7, function(cf, i)
			k:oval(
				if i == 0 then light(color, 0.06) else color,
				2.9,
				2.7 - i * 0.2,
				2.7,
				cf * at(0, i * 0.2, 0)
			)
		end)
		k:oval(light(color, 0.2), 2.1, 1.7, 2, at(0.2, 2.9, 0))
		local berry = pick(berries)
		for i = 0, 3 do
			k:ball(
				berry,
				0.62,
				at(0, 0, 0, 0, i * 90 + 25, 0) * at(0, 1.5 + (i % 2) * 1.1, -2.5 + (i % 2) * 0.7)
			)
		end
	end
end
Nature.bush = bush(
	"Buisson",
	{ rgb(96, 186, 74), rgb(74, 166, 78), rgb(122, 200, 70) },
	{ rgb(255, 92, 120), rgb(255, 255, 255), rgb(120, 130, 255), rgb(255, 214, 80) }
)
Nature.oldBush = bush(
	"BuissonRuines",
	{ rgb(110, 150, 74), rgb(92, 134, 70) },
	{ rgb(190, 130, 230), rgb(255, 240, 200) }
)

-- Fougère de la forêt : feuilles en rosette et un petit champignon.
function Nature.fern(position: Vector3, parent: Instance)
	local k = start("Fougere", position, parent, 0.85, 1.25)
	local green = pick({ rgb(70, 156, 72), rgb(92, 172, 66) })
	around(6, 1.3, 0.95, function(cf, i)
		k:oval(
			if i % 2 == 0 then green else light(green, 0.16),
			1.1,
			0.3,
			3.2,
			cf * at(0, (i % 2) * 0.35, 0, 30, 0, 0)
		)
	end)
	if random:NextNumber() < 0.5 then
		toadstool(k, at(1.6, 0, -1.3), 1, pick({ rgb(240, 74, 66), rgb(255, 176, 80) }))
	end
end

-- Plante à grandes feuilles de la jungle, avec une fleur au milieu.
function Nature.bigLeaf(position: Vector3, parent: Instance)
	local k = start("GrandesFeuilles", position, parent, 0.85, 1.3)
	local green = pick({ rgb(48, 160, 74), rgb(84, 180, 60), rgb(40, 140, 96) })
	around(5, 1.5, 1.5, function(cf, i)
		k:oval(
			if i % 2 == 0 then green else light(green, 0.18),
			1.9,
			0.34,
			3.7,
			cf * at(0, (i % 2) * 0.5, 0, 38, 0, 0)
		)
	end)
	k:oval(
		pick({ rgb(255, 96, 130), rgb(255, 180, 50), rgb(220, 90, 255) }),
		1,
		1.8,
		1,
		at(0, 2, 0)
	)
	k:oval(rgb(255, 236, 140), 0.5, 1.2, 0.5, at(0, 2.8, 0))
end

-- Roseaux du marais et leur nénuphar.
function Nature.reeds(position: Vector3, parent: Instance)
	local k = start("Roseaux", position, parent, 0.85, 1.25)
	local green = pick({ rgb(116, 156, 74), rgb(96, 142, 80) })
	for i = 0, 2 do
		local h = 4 + i * 0.7
		k:group(at(0, 0, 0, 0, i * 120, 0) * at(0, 0, -0.6, -5, 0, 0), function()
			k:cyl(green, 0.22, h, at(0, h / 2, 0))
			k:cyl(rgb(118, 72, 44), 0.62, 1.4, at(0, h, 0))
		end)
	end
	k:oval(light(green, 0.1), 0.5, 3.6, 0.3, at(0.7, 1.7, 0.4, 0, 0, -16))
	k:oval(green, 0.5, 3.2, 0.3, at(-0.7, 1.5, 0.3, 0, 0, 18))
	k:cyl(rgb(74, 158, 88), 2.4, 0.2, at(1.5, 0.16, -1.7))
	k:oval(pick({ rgb(255, 176, 215), WHITE }), 0.95, 0.7, 0.95, at(1.5, 0.45, -1.7))
end

-- Herbe des dunes et coquillage.
function Nature.duneGrass(position: Vector3, parent: Instance)
	local k = start("HerbeDesDunes", position, parent, 0.9, 1.3)
	k:oval(rgb(255, 236, 184), 4.4, 1.2, 3.8, at(0, 0, 0))
	tuft(k, rgb(150, 196, 96), at(-0.4, 0.4, 0.2), 1.7)
	tuft(k, rgb(170, 206, 104), at(0.7, 0.3, -0.5, 0, 70, 0), 1.3)
	k:oval(rgb(255, 180, 190), 0.9, 0.5, 0.8, at(1.2, 0.5, 0.9, 0, 30, 14))
end

-- Fleurs : marguerite (trois pétales doubles croisés), tulipe ou clochette, 5 pièces chacune.
local function flowers(palette: { Color3 }, stem: Color3, glow: boolean?): Builder
	local look: Look? = if glow then NEON else nil
	return function(position, parent)
		local k = start("Fleur", position, parent, 0.95, 1.45)
		local color = pick(palette)
		local h = random:NextNumber(1.4, 2.2)
		k:cyl(stem, 0.24, h, at(0, h / 2, 0))
		k:oval(light(stem, 0.12), 1.2, 0.18, 0.5, at(0.45, h * 0.35, 0, 0, 0, 24))
		local kind = random:NextInteger(1, 3)
		if kind == 1 then
			for i = 0, 2 do
				k:oval(
					if i == 1 then light(color, 0.12) else color,
					0.62,
					0.24 + i * 0.05,
					1.9,
					at(0, h, 0, 12, i * 60, 0),
					look
				)
			end
			k:oval(rgb(255, 220, 80), 0.66, 0.44, 0.66, at(0, h + 0.14, 0))
		elseif kind == 2 then
			for i = 0, 2 do
				k:oval(
					if i == 1 then light(color, 0.14) else color,
					0.72,
					1.3,
					0.5,
					at(0, h + 0.4, 0, 0, i * 120, 0) * at(0, 0, -0.26, -8, 0, 0),
					look
				)
			end
		else
			k:oval(color, 1.3, 0.95, 1.3, at(0, h + 0.2, 0), look)
			k:oval(light(color, 0.3), 0.9, 0.6, 0.9, at(0, h + 0.55, 0), look)
			k:ball(rgb(255, 236, 140), 0.4, at(0, h + 0.88, 0))
		end
	end
end
local GREEN_STEM = rgb(86, 172, 66)
Nature.flower = flowers({
	rgb(255, 120, 150),
	rgb(255, 214, 70),
	rgb(150, 130, 255),
	WHITE,
	rgb(255, 150, 70),
	rgb(110, 190, 255),
}, GREEN_STEM)
Nature.beachFlower =
	flowers({ rgb(255, 110, 130), rgb(255, 170, 70), rgb(255, 235, 120) }, GREEN_STEM)
Nature.candyFlower = flowers(
	{ rgb(255, 120, 180), rgb(120, 215, 255), rgb(255, 225, 90), rgb(190, 140, 255) },
	WHITE
)
Nature.glowFlower = flowers(
	{ rgb(140, 255, 225), rgb(255, 140, 235), rgb(255, 235, 130) },
	rgb(140, 110, 190),
	true
)
Nature.goldFlower = flowers({ rgb(255, 205, 70), WHITE, rgb(255, 170, 200) }, rgb(120, 190, 90))

-- Anémone de mer.
function Nature.anemone(position: Vector3, parent: Instance)
	local k = start("Anemone", position, parent, 0.85, 1.3)
	local color = pick({ rgb(255, 130, 170), rgb(190, 130, 255), rgb(255, 190, 90) })
	k:oval(dark(color, 0.15), 1.5, 1, 1.5, at(0, 0.3, 0))
	around(5, 0.42, 1.1, function(cf, i)
		k:oval(
			if i % 2 == 0 then color else light(color, 0.3),
			0.36,
			1.7,
			0.36,
			cf * at(0, 0, 0, -26, 0, 0)
		)
	end)
end

------------------------------------------------------------------------
-- Rochers
------------------------------------------------------------------------

-- Trois blocs de pierre de travers et ce qui pousse dessus (extra).
local function rock(
	name: string,
	stone: { Color3 },
	cap: Color3?,
	extra: ((k: Kit, s: number) -> ())?
): Builder
	return function(position, parent)
		local k = start(name, position, parent, 0.8, 1.35)
		local color = pick(stone)
		k:box(color, 4.4, 3.4, 3.6, at(0, 1.3, 0, 6, 0, -5), ROCK)
		k:box(light(color, 0.1), 2.5, 2.3, 2.6, at(2.2, 0.8, -0.8, 0, 34, 8), ROCK)
		k:box(dark(color, 0.14), 2, 1.7, 2.1, at(-2.1, 0.5, -1.1, 0, -22, -8), ROCK)
		if cap then
			k:oval(cap, 4.3, 1.1, 3.5, at(0, 2.95, 0, 6, 0, -5))
			k:oval(cap, 2.4, 0.8, 2.4, at(2.2, 1.95, -0.8, 0, 34, 8))
		end
		if extra then
			extra(k, 1)
		end
	end
end

Nature.mossRock = rock(
	"RocherMoussu",
	{ rgb(150, 154, 166), rgb(136, 140, 150) },
	rgb(108, 186, 82),
	function(k)
		tuft(k, rgb(96, 176, 74), at(-1.3, 0, -2.1), 1)
	end
)
Nature.snowRock = rock(
	"RocherEnneige",
	{ rgb(140, 156, 182), rgb(156, 172, 198) },
	SNOW,
	function(k)
		for i = -1, 1 do
			k:oval(
				rgb(190, 232, 255),
				0.34,
				1.3 - math.abs(i) * 0.3,
				0.34,
				at(i * 0.8, 2.1, -1.75),
				{ glass = true, alpha = 0.1, shine = 0.2 }
			)
		end
	end
)
Nature.beachRock = rock("RocherPlage", { rgb(214, 190, 150), rgb(196, 176, 146) }, nil, function(k)
	k:star(rgb(255, 138, 92), 1.6, 0.3, at(0.4, 1.6, -1.98, 6, 0, 12))
	k:oval(rgb(120, 190, 130), 2.2, 0.7, 1.9, at(-0.6, 3, 0.2))
	k:oval(rgb(255, 190, 200), 0.9, 0.5, 0.8, at(-0.6, 0.3, -2.6))
end)
Nature.reefRock = rock("RocherRecif", { rgb(150, 140, 190), rgb(172, 150, 190) }, nil, function(k)
	for i = 0, 3 do
		k:oval(
			pick({ rgb(255, 130, 150), rgb(255, 200, 90), rgb(110, 225, 210) }),
			0.9,
			1.5 + (i % 2) * 0.5,
			0.9,
			at(i * 0.95 - 1.5, 3.3, (i % 2) * 0.8 - 0.4, 0, 0, i * 12 - 18)
		)
	end
end)
Nature.sandRock = rock("RocherDesert", { rgb(222, 178, 116), rgb(236, 194, 130) }, nil, function(k)
	k:box(
		rgb(248, 214, 150),
		4.56,
		0.4,
		3.76,
		at(0, 1.3, 0, 6, 0, -5) * at(0, 0.5, 0),
		{ mat = Enum.Material.Sandstone }
	)
	k:oval(rgb(255, 226, 160), 7.4, 0.9, 6, at(0, 0, 0))
end)
Nature.crystalRock = rock("RocherCristal", { rgb(110, 92, 150), rgb(94, 80, 136) }, nil, function(k)
	k:crystal(rgb(255, 150, 240), 0.9, 2.6, at(0.5, 2.6, 0, 8, 20, -14))
	k:crystal(rgb(150, 215, 255), 0.65, 1.8, at(-1, 2.5, -0.4, -10, 0, 20))
end)

-- Rocher du canyon : dalles empilées en équilibre, de plusieurs couleurs.
function Nature.canyonRock(position: Vector3, parent: Instance)
	local k = start("DallesDuCanyon", position, parent, 0.8, 1.45)
	local tones = { rgb(196, 98, 62), rgb(226, 132, 82), rgb(172, 82, 56), rgb(240, 164, 108) }
	local y = 0
	local w = 5
	for i = 1, random:NextInteger(3, 5) do
		local h = random:NextNumber(1, 1.7)
		k:box(
			tones[(i - 1) % 4 + 1],
			w,
			h,
			w * 0.84,
			at(random:NextNumber(-0.4, 0.4), y + h / 2 - 0.2, 0, 0, i * 24, (i % 2) * 5 - 2.5),
			{
				mat = Enum.Material.Sandstone,
				solid = true,
			}
		)
		y += h - 0.06
		w *= if i == 2 then 1.12 else 0.8
	end
	k:box(
		tones[1],
		1.9,
		1.5,
		1.7,
		at(2.8, 0.6, -1.4, 0, 30, 8),
		{ mat = Enum.Material.Sandstone, solid = true }
	)
	if random:NextNumber() < 0.4 then
		tuft(k, rgb(170, 160, 80), at(-2.6, 0, -1.6), 1.2)
	end
end

-- Roche volcanique : orgues de basalte avec un cœur de lave.
function Nature.volcanicRock(position: Vector3, parent: Instance)
	local k = start("OrguesDeBasalte", position, parent, 0.9, 1.6)
	local stone = rgb(74, 62, 70)
	k:cyl(rgb(255, 120, 36), 3.4, 2.7, at(0, 1.35, 0), NEON)
	around(6, 1.75, 0, function(cf, i)
		local h = 2.6 + (i * 5 % 4) * 1.1
		k:cyl(
			if i % 2 == 0 then stone else light(stone, 0.08),
			1.75,
			h,
			cf * at(0, h / 2 - 0.3, 0, -4, 0, 0),
			ROCK
		)
	end)
	k:cyl(dark(stone, 0.2), 1.6, 5.4, at(0.1, 2.5, 0.2, 0, 0, 3), ROCK)
end

-- Rocher de magma : boule de roche fendue, la lave se voit dans les fentes.
function Nature.magmaRock(position: Vector3, parent: Instance)
	local k = start("RocherMagma", position, parent, 0.85, 1.35)
	local crust = rgb(62, 50, 56)
	k:ball(rgb(255, 108, 30), 4.6, at(0, 1.6, 0), NEON)
	around(5, 1.75, 1.3, function(cf, i)
		k:box(
			if i % 2 == 0 then crust else light(crust, 0.08),
			2.35,
			3.1,
			1.5,
			cf * at(0, 0, 0, 6, 0, (i % 3 - 1) * 8),
			ROCK
		)
	end)
	k:box(light(crust, 0.05), 3, 1.3, 2.8, at(0, 3.5, 0, 6, 28, 5), ROCK)
	k:box(crust, 1.6, 1.3, 1.5, at(3, 0.4, -0.8, 0, 24, 10), ROCK)
end

-- Météorite (Galaxy) : une roche ronde avec des cratères et une traînée de poussière.
function Nature.meteor(position: Vector3, parent: Instance)
	local k = start("Meteorite", position, parent, 0.85, 1.4)
	local stone = pick({ rgb(104, 84, 150), rgb(84, 74, 130), rgb(126, 92, 150) })
	k:oval(dark(stone, 0.25), 7.4, 1, 6.8, at(0, 0, 0), HARD)
	k:oval(stone, 4.9, 4.4, 4.7, at(0, 1.9, 0, 0, 0, 14), HARD)
	for i, spec in
		{ { 10, 24, 1.5 }, { 95, 8, 1.1 }, { 175, 34, 1.7 }, { 260, 12, 1.2 }, { 320, 52, 1 } }
	do
		local cf = at(0, 1.9, 0, 0, spec[1], 0) * at(0, 0, 0, spec[2], 0, 0)
		k:oval(light(stone, 0.22), spec[3] * 1.3, spec[3] * 1.3, 0.5, cf * at(0, 0, -2.22))
		k:oval(
			if i % 2 == 0 then rgb(120, 255, 235) else dark(stone, 0.35),
			spec[3] * 0.85,
			spec[3] * 0.85,
			0.5,
			cf * at(0, 0, -2.34),
			if i % 2 == 0 then NEON else nil
		)
	end
end

-- Colonne cassée des ruines, avec du lierre.
function Nature.brokenColumn(position: Vector3, parent: Instance)
	local k = start("ColonneCassee", position, parent, 0.85, 1.25)
	local stone = rgb(204, 198, 174)
	local vine = rgb(104, 170, 80)
	local h = random:NextNumber(3.5, 8)
	k:box(dark(stone, 0.12), 4.2, 0.9, 4.2, at(0, 0.4, 0), ROCK)
	k:cyl(stone, 3.4, 0.6, at(0, 1.1, 0), ROCK)
	k:cyl(light(stone, 0.12), 2.6, h, at(0, 1.3 + h / 2, 0), ROCK)
	around(6, 1.24, 1.3 + h / 2, function(cf)
		k:box(dark(stone, 0.16), 0.36, h - 0.3, 0.24, cf)
	end)
	k:cyl(dark(stone, 0.1), 2.4, 0.9, at(0.2, 1.4 + h, 0, 0, 0, 14), ROCK)
	k:cyl(light(stone, 0.06), 2.3, 2.6, at(3.2, 1, -1.4, 0, 32, 90), ROCK)
	k:oval(vine, 1.2, 2.6, 0.6, at(-0.5, 2.6, -1.35, 0, 0, 14))
	k:oval(light(vine, 0.15), 0.9, 1.7, 0.5, at(0.7, 1.9, -1.35, 0, 0, -18))
	k:oval(vine, 2.4, 0.6, 2.2, at(0, 0.95, 1.2))
end

------------------------------------------------------------------------
-- Désert, plage
------------------------------------------------------------------------

-- Cactus : candélabre avec ses bras, boule à fleurs ou figuier en raquettes.
function Nature.cactus(position: Vector3, parent: Instance)
	local k = start("Cactus", position, parent, 0.9, 1.3)
	local green = pick({ rgb(88, 190, 104), rgb(74, 172, 110), rgb(112, 196, 92) })
	local flower = pick({ rgb(255, 120, 175), rgb(255, 205, 80), rgb(255, 130, 90) })
	local kind = random:NextNumber()
	if kind < 0.6 then
		k:cyl(green, 2.4, 7, at(0, 3.5, 0), HARD)
		k:oval(green, 2.4, 2.4, 2.4, at(0, 7, 0))
		for i = 0, 3 do
			k:box(
				light(green, 0.2),
				0.34,
				7.2,
				0.3,
				at(0, 3.7, 0, 0, i * 90 + 45, 0) * at(0, 0, -1.14)
			)
		end
		for _, side in { -1, 1 } do
			local y = 3.4 + side * 0.7
			k:oval(green, 2.6, 1.4, 1.4, at(side * 1.7, y, 0))
			k:oval(green, 1.45, 3.4, 1.45, at(side * 2.6, y + 1.3, 0))
			k:oval(flower, 0.8, 0.6, 0.8, at(side * 2.6, y + 3, 0))
		end
		k:bloom(flower, 1.7, at(0, 8.15, 0))
	elseif kind < 0.8 then
		k:oval(green, 4.2, 3.8, 4.2, at(0, 1.6, 0), HARD)
		for i = 0, 3 do
			k:oval(light(green, 0.2), 0.5, 3.95, 4.36, at(0, 1.6, 0, 0, i * 45, 0))
		end
		k:bloom(flower, 2, at(0, 3.45, 0))
	else
		k:oval(green, 2.8, 3.8, 1.1, at(0, 1.7, 0), HARD)
		k:oval(light(green, 0.08), 2.1, 2.8, 0.9, at(1.3, 4, 0.1, 0, 0, -26))
		k:oval(green, 2, 2.6, 0.9, at(-1.3, 3.8, -0.1, 0, 0, 30))
		k:oval(light(green, 0.12), 1.6, 2.1, 0.8, at(-0.1, 5, 0.15, 0, 0, 6))
		for i, p in { { 2.1, 5.2 }, { -2, 5 }, { 0, 6.1 } } do
			k:oval(if i == 2 then light(flower, 0.2) else flower, 0.8, 0.8, 0.8, at(p[1], p[2], 0))
		end
	end
end

-- Palmier : tronc courbé en anneaux, huit palmes et noix de coco.
function Nature.palm(position: Vector3, parent: Instance)
	local k = start("Palmier", position, parent, 0.9, 1.2)
	local bark = rgb(196, 148, 92)
	local green = pick({ rgb(74, 184, 84), rgb(96, 196, 76) })
	k:oval(rgb(250, 226, 160), 5.4, 1.2, 5.2, at(0, 0, 0))
	-- Tronc : morceaux solides qui penchent de plus en plus.
	local here = at(0, 0, 0)
	for i = 0, 5 do
		k:cyl(
			if i % 2 == 0 then bark else dark(bark, 0.14),
			1.7 - i * 0.12,
			2.1,
			here * at(0, 1, 0),
			if i < 3 then TRUNK else BARK
		)
		here = here * at(0, 1.95, 0, 5, 0, 0)
	end
	local top = CFrame.new(here.Position)
	around(8, 0, 0, function(cf, i)
		local tone = if i % 2 == 0 then green else light(green, 0.16)
		k:oval(tone, 1.7, 0.4, 4.4, top * cf * at(0, 0.5, -2, 14, 0, 0))
		k:oval(tone, 1.4, 0.36, 3.4, top * cf * at(0, 0, -4.9, -34, 0, 0))
	end)
	for i = 0, 2 do
		k:ball(rgb(124, 80, 48), 1.2, top * at(0, -0.6, 0, 0, i * 120, 0) * at(0, 0, -0.95))
	end
	k:oval(light(green, 0.25), 1.2, 1.8, 1.2, top * at(0, 0.7, 0))
end

-- Parasol, serviette et ballon.
function Nature.parasol(position: Vector3, parent: Instance)
	local k = start("Parasol", position, parent, 1, 1.15)
	local a = pick({ rgb(255, 96, 110), rgb(60, 180, 235), rgb(255, 180, 50) })
	k:cyl(WHITE, 0.4, 8, at(0, 3.9, 0, 0, 0, 6), HARD)
	k:group(at(-0.4, 7.5, 0, 0, 0, 6), function()
		around(8, 1.9, 0, function(cf, i)
			k:oval(if i % 2 == 0 then a else WHITE, 3.1, 0.5, 4, cf * at(0, 0, 0, -20, 0, 0))
		end)
		k:ball(a, 0.8, at(0, 0.8, 0))
	end)
	k:box(light(a, 0.25), 3, 0.2, 5.4, at(2.9, 0.2, 0.3, 0, 12, 0))
	k:box(WHITE, 3.06, 0.24, 1, at(2.9, 0.2, 0.3, 0, 12, 0))
	k:ball(rgb(255, 225, 90), 1.7, at(-2.4, 0.85, -1.6))
	k:oval(rgb(60, 180, 235), 0.7, 1.74, 1.74, at(-2.4, 0.85, -1.6, 0, 30, 20))
end

-- Château de sable avec son seau.
function Nature.sandCastle(position: Vector3, parent: Instance)
	local k = start("ChateauDeSable", position, parent, 1, 1.3)
	local sand = rgb(240, 206, 136)
	local soft: Look = { mat = Enum.Material.Sand, solid = true }
	k:oval(light(sand, 0.2), 7, 1, 6.4, at(0, 0, 0))
	k:box(sand, 3.6, 2, 3.2, at(0, 1.1, 0), soft)
	for _, x in { -1.9, 1.9 } do
		k:cyl(light(sand, 0.08), 1.6, 3, at(x, 1.6, -1.3), soft)
		k:cone(dark(sand, 0.1), 1.9, 1.3, at(x, 3.1, -1.3), 6)
	end
	k:cyl(light(sand, 0.08), 1.9, 2.4, at(0, 3, 0.4), soft)
	k:cyl(rgb(150, 110, 70), 0.14, 1.8, at(0, 5, 0.4))
	k:tri(rgb(255, 90, 110), 0.8, 1.1, 0.12, at(0.12, 5.4, 0.4, 0, 0, -90))
	k:oval(INK, 0.9, 1.5, 0.3, at(0, 0.8, -1.62))
	k:cyl(rgb(60, 180, 235), 1.3, 1.3, at(3, 0.9, -1.9, 0, 0, -16))
end

------------------------------------------------------------------------
-- Neige
------------------------------------------------------------------------

-- Bonhomme de neige gentil : bonnet, écharpe, carotte, bras en branches.
function Nature.snowman(position: Vector3, parent: Instance)
	local k = start("BonhommeDeNeige", position, parent, 0.95, 1.2)
	local wool =
		pick({ rgb(236, 72, 88), rgb(70, 150, 240), rgb(120, 200, 100), rgb(255, 170, 60) })
	k:oval(SNOW, 5.2, 4.6, 5.2, at(0, 1.9, 0), HARD)
	k:oval(SNOW, 4, 3.7, 4, at(0, 5.1, 0))
	k:oval(SNOW, 3.1, 2.9, 3.1, at(0, 7.7, 0))
	k:oval(wool, 3.25, 2.2, 3.25, at(0, 8.5, 0.1))
	k:cyl(light(wool, 0.55), 3.35, 0.6, at(0, 8.15, 0.05, 4, 0, 0))
	k:ball(WHITE, 1.1, at(0, 9.8, 0.1))
	k:cyl(wool, 3.3, 0.7, at(0, 6.55, 0, 5, 0, 0))
	k:box(light(wool, 0.15), 0.8, 2.1, 0.4, at(-0.9, 5.4, -1.85, 14, 0, -6))
	k:tube({ rgb(255, 142, 44) }, { 0.3, 0.22, 0.14 }, 1.5, 0, at(0, 7.6, -1.3, -90, 0, 0))
	for _, side in { -1, 1 } do
		k:ball(INK, 0.42, at(side * 0.55, 7.9, -1.38))
		k:oval(
			rgb(112, 76, 46),
			2.8,
			0.3,
			0.3,
			at(side * 2.7, 5.7, 0, 0, side * -10, side * 28),
			BARK
		)
		k:ball(wool, 0.9, at(side * 3.9, 6.4, 0))
	end
	for i = 0, 1 do
		k:ball(INK, 0.45, at(0, 5.5 - i * 1, -1.95 - i * 0.02))
	end
end

-- Pics de glace serrés les uns contre les autres.
function Nature.iceCrystal(position: Vector3, parent: Instance)
	local k = start("PicsDeGlace", position, parent, 0.9, 1.5)
	local look: Look = { glass = true, alpha = 0.12, shine = 0.22, solid = true }
	local ice = pick({ rgb(168, 228, 255), rgb(196, 240, 255), rgb(140, 205, 255) })
	k:oval(SNOW, 5.4, 1.4, 5, at(0, 0, 0))
	k:crystal(ice, 1.7, 7.4, at(0, -0.3, 0, 4, 20, 3), look)
	k:crystal(light(ice, 0.3), 1.2, 4.6, at(1.2, -0.3, -0.5, -8, 50, -18), look)
	k:crystal(ice, 1.1, 3.8, at(-1.2, -0.3, -0.3, -10, 10, 20), look)
	k:crystal(light(ice, 0.4), 0.8, 2.6, at(0.2, -0.2, -1.5, -26, 30, 0), look)
end

------------------------------------------------------------------------
-- Cristaux, néon, espace
------------------------------------------------------------------------

-- Grappe de cristaux sur un socle de roche, un d'eux brille.
local function crystals(name: string, stone: Color3, colors: { Color3 }): Builder
	return function(position, parent)
		local k = start(name, position, parent, 0.9, 1.5)
		local color = pick(colors)
		local glassy: Look = { glass = true, alpha = 0.12, shine = 0.25, solid = true }
		k:oval(stone, 4.8, 2, 4.4, at(0, 0.2, 0), HARD)
		k:crystal(color, 1.5, 6.6, at(0, 0.3, 0, 4, 20, -3), glassy)
		k:crystal(light(color, 0.25), 1.05, 4.4, at(1, 0.2, -0.5, -10, 45, -20), glassy)
		k:crystal(color, 0.95, 3.6, at(-1.1, 0.2, -0.2, -8, 10, 24), glassy)
		k:crystal(light(color, 0.35), 0.7, 2.4, at(0.1, 0.4, -1.3, -30, 20, 0))
	end
end
Nature.crystal = crystals(
	"Cristaux",
	rgb(92, 78, 128),
	{ rgb(186, 116, 255), rgb(126, 206, 255), rgb(255, 136, 228) }
)
Nature.spaceCrystal = crystals(
	"CristauxDeLune",
	rgb(70, 60, 112),
	{ rgb(150, 120, 255), rgb(110, 235, 255), rgb(255, 120, 210) }
)

-- Lampadaire à étoile (Starfield).
function Nature.starLamp(position: Vector3, parent: Instance)
	local k = start("LampeEtoile", position, parent, 0.95, 1.3)
	k:oval(rgb(92, 80, 160), 3.6, 1.6, 3.6, at(0, 0.1, 0), HARD)
	k:tube({ rgb(215, 205, 255) }, { 0.34, 0.3, 0.27, 0.25 }, 7, 40, at(0, 0.4, 0), METAL)
	k:star(rgb(255, 234, 120), 3, 0.5, at(0, 6.4, 2.6, 0, 0, 8), NEON)
	k:crystal(rgb(190, 170, 255), 0.7, 2, at(1, 0.3, -0.6, -12, 20, -20))
end

-- Pylône de Neon City : colonne sombre, anneaux de lumière et panneau qui flotte.
function Nature.neonPylon(position: Vector3, parent: Instance)
	local k = start("PyloneNeon", position, parent, 0.9, 1.35)
	local shell = rgb(52, 46, 84)
	local a = pick({ rgb(0, 255, 225), rgb(255, 60, 200), rgb(255, 225, 60) })
	local b = pick({ rgb(120, 110, 255), rgb(0, 200, 255) })
	k:cyl(light(shell, 0.12), 3.2, 0.9, at(0, 0.45, 0), HARD)
	k:cyl(a, 2.7, 0.24, at(0, 1, 0), NEON)
	k:cyl(shell, 1.3, 6.6, at(0, 4, 0), HARD)
	for i = 0, 2 do
		k:cyl(if i == 1 then b else a, 1.75, 0.26, at(0, 2.6 + i * 1.5, 0), NEON)
	end
	k:box(shell, 2.9, 1.9, 0.34, at(0, 8.3, 0, 0, 0, 0))
	k:box(b, 2.5, 1.5, 0.44, at(0, 8.3, 0), NEON)
	k:gem(a, 1.3, at(0, 10.3, 0))
end

-- Cubes d'hologramme empilés de travers.
function Nature.neonCubes(position: Vector3, parent: Instance)
	local k = start("CubesNeon", position, parent, 0.9, 1.3)
	local shell = rgb(46, 40, 76)
	for i, spec in { { 0, 1.5, 0, 3 }, { 2.4, 0.9, -1, 1.8 }, { -0.3, 3.8, 0.2, 1.7 } } do
		local glow = pick({ rgb(0, 255, 225), rgb(255, 60, 200), rgb(130, 120, 255) })
		local s = spec[4]
		local cf = at(spec[1], spec[2], spec[3], 0, i * 28, 0)
		k:box(shell, s, s, s, cf, HARD)
		k:box(glow, s * 0.72, s * 0.72, s + 0.16, cf, NEON)
		k:box(shell, s * 0.5, s * 0.5, s + 0.26, cf)
		k:box(glow, s + 0.14, s * 0.12, s + 0.34, cf * at(0, s * 0.42, 0), NEON)
	end
end

-- Petite planète avec son anneau, posée sur un socle.
function Nature.planet(position: Vector3, parent: Instance)
	local k = start("Planete", position, parent, 0.95, 1.4)
	local color =
		pick({ rgb(255, 150, 110), rgb(110, 190, 255), rgb(190, 130, 255), rgb(130, 230, 180) })
	k:cyl(rgb(84, 72, 130), 3, 0.8, at(0, 0.4, 0), HARD)
	k:cyl(rgb(110, 96, 160), 0.8, 2.4, at(0, 1.8, 0), HARD)
	k:ball(color, 4.8, at(0, 5.2, 0))
	k:oval(light(color, 0.25), 4.7, 1.1, 4.7, at(0, 6.1, 0, 10, 0, 8))
	k:oval(dark(color, 0.18), 4.86, 0.9, 4.86, at(0, 4.6, 0, 10, 0, 8))
	k:cyl(light(color, 0.55), 8.2, 0.16, at(0, 5.2, 0, 18, 0, 12), { alpha = 0.25 })
	k:cyl(dark(color, 0.25), 6.8, 0.26, at(0, 5.2, 0, 18, 0, 12))
	k:ball(rgb(255, 240, 190), 0.9, at(3.7, 6.7, -1.4), NEON)
end

-- Corail : branches, éventail ou cerveau, de toutes les couleurs.
function Nature.coral(position: Vector3, parent: Instance)
	local k = start("Corail", position, parent, 0.9, 1.4)
	local color =
		pick({ rgb(255, 112, 130), rgb(255, 160, 80), rgb(190, 120, 255), rgb(80, 215, 205) })
	k:oval(rgb(225, 200, 175), 4.4, 1.4, 4, at(0, 0, 0), HARD)
	local kind = random:NextInteger(1, 3)
	if kind == 1 then
		k:tube({ color }, { 0.62, 0.54, 0.46 }, 4, 6, at(0, 0.4, 0))
		for i = 0, 3 do
			local tip = k:tube(
				{ color },
				{ 0.42, 0.34 },
				2.2,
				50,
				at(0, 1.4 + (i % 2) * 1, 0, 0, i * 90 + 20, 0) * at(0, 0, 0, 52, 0, 0)
			)
			k:ball(light(color, 0.45), 0.85, tip)
		end
	elseif kind == 2 then
		for i = -2, 2 do
			k:oval(
				if i % 2 == 0 then color else light(color, 0.2),
				1.3,
				4.8 - math.abs(i) * 0.5,
				0.6,
				at(0, 0.4, 0, 0, 0, i * 24) * at(0, 2.3, i * 0.04)
			)
		end
		k:oval(dark(color, 0.1), 0.9, 1.6, 0.8, at(0, 0.9, 0))
	else
		k:oval(color, 4, 3.2, 3.8, at(0, 1.2, 0), HARD)
		for i = 0, 3 do
			k:oval(light(color, 0.28), 0.42, 3.3, 3.95, at(0, 1.22, 0, 0, i * 45, 0))
		end
	end
end

-- Nuage posé au sol, avec une étoile ou une goutte.
function Nature.cloud(position: Vector3, parent: Instance)
	local k = start("PetitNuage", position, parent, 0.9, 1.3)
	local y = random:NextNumber(2.4, 5)
	local soft: Look = { smooth = true }
	k:oval(WHITE, 7.4, 5, 5.8, at(0, y + 0.7, 0), soft)
	k:oval(rgb(236, 244, 255), 5, 3.7, 4.6, at(-3.6, y, 0.2), soft)
	k:oval(rgb(236, 244, 255), 5.2, 3.9, 4.6, at(3.6, y + 0.1, -0.2), soft)
	k:oval(WHITE, 4.4, 3.8, 4.2, at(1.3, y + 2.3, 0.3), soft)
	k:oval(rgb(222, 234, 252), 8.4, 1.9, 5, at(0, y - 1.2, 0), soft)
	for _, side in { -1, 1 } do
		k:cyl(rgb(200, 215, 240), 0.12, 2, at(side * 2.4, y - 2.4, 0))
		k:gem(
			if side < 0 then rgb(255, 232, 120) else rgb(150, 215, 255),
			0.95,
			at(side * 2.4, y - 3.3 + side * 0.4, 0)
		)
	end
end

------------------------------------------------------------------------
-- Champignons
------------------------------------------------------------------------

local CAPS = {
	{ cap = rgb(238, 66, 82), spots = WHITE },
	{ cap = rgb(160, 96, 240), spots = rgb(150, 255, 232) },
	{ cap = rgb(66, 150, 255), spots = rgb(255, 242, 130) },
	{ cap = rgb(255, 146, 50), spots = rgb(255, 250, 224) },
	{ cap = rgb(255, 118, 200), spots = WHITE },
}

-- Dessine un champignon dans le kit : pied bombé, jupe, lamelles, chapeau et pois.
-- Le pied fait 5 de haut, le chapeau 7,5 de large.
local function shroom(k: Kit, glow: boolean)
	local style = pick(CAPS)
	local cream = rgb(255, 238, 214)
	k:cyl(cream, 1.9, 5, at(0, 2.5, 0), HARD)
	k:oval(cream, 2.9, 2.6, 2.9, at(0, 0.8, 0))
	k:cyl(rgb(255, 248, 234), 2.7, 0.4, at(0, 3.7, 0, 4, 0, 4))
	k:cyl(style.cap:Lerp(rgb(255, 240, 220), 0.6), 6.4, 0.4, at(0, 5, 0))
	k:oval(style.cap, 7.7, 5, 7.7, at(0, 5.3, 0))
	k:oval(dark(style.cap, 0.14), 7.85, 1.5, 7.85, at(0, 5.2, 0))
	local look: Look? = if glow then NEON else nil
	for _, p in { { 15, 2, 1.7 }, { 100, 2.5, 1.3 }, { 185, 2.1, 1.7 }, { 275, 2.4, 1.4 } } do
		local y = 5.3 + 2.5 * math.sqrt(1 - (p[2] / 3.85) ^ 2)
		k:oval(
			style.spots,
			p[3],
			0.4,
			p[3],
			at(0, 0, 0, 0, p[1], 0) * at(0, y, -p[2], -26, 0, 0),
			look
		)
	end
	local top = k:oval(style.spots, 1.9, 0.42, 1.9, at(0, 7.76, 0), look)
	if glow then
		Build.light(top, style.spots, 11 * k.scale, 0.8)
	end
end

function Nature.mushroom(position: Vector3, parent: Instance)
	shroom(start("Champignon", position, parent, 0.95, 1.45), random:NextNumber() < 0.35)
end

-- Trois petits champignons ensemble.
function Nature.mushroomCluster(position: Vector3, parent: Instance)
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2 + random:NextNumber(-0.4, 0.4)
		local spot = position + Vector3.new(math.cos(a) * 2.3, 0, math.sin(a) * 2.3)
		shroom(start("Champignon", spot, parent, 0.34, 0.56), random:NextNumber() < 0.4)
	end
end

-- Maison champignon géante (monument) : porte ronde, fenêtres, cheminée, marches et spores.
function Nature.giantMushroom(position: Vector3, parent: Instance, scale: number)
	local m = Sculpt.model("ChampignonGeant", parent)
	local k = Sculpt.new(m, CFrame.new(position), scale, { shine = 0.04 })
	shroom(k, true)
	local wood = rgb(142, 88, 50)
	k:oval(rgb(255, 238, 214), 2.7, 3.4, 2.4, at(0, 1.6, 0))
	-- Porte ronde (vers la route, -Z) et son auvent.
	k:disc(dark(wood, 0.25), 1.25, 0.2, at(0, 1, -1.18))
	k:box(dark(wood, 0.25), 1.25, 1, 0.2, at(0, 0.5, -1.18))
	k:disc(wood, 1, 0.28, at(0, 1, -1.2))
	k:box(wood, 1, 1, 0.28, at(0, 0.5, -1.2))
	k:ball(GOLD, 0.14, at(0.32, 0.8, -1.38), METAL)
	k:oval(pick(CAPS).cap, 1.9, 0.5, 0.9, at(0, 1.75, -1.25, -14, 0, 0))
	for _, side in { -1, 1 } do
		k:disc(wood, 0.72, 0.16, at(side * 0.5, 2.75, -1, 14, side * -30, 0))
		k:disc(rgb(255, 224, 130), 0.52, 0.24, at(side * 0.5, 2.75, -1, 14, side * -30, 0), NEON)
		k:oval(rgb(255, 170, 200), 0.6, 0.3, 0.3, at(side * 0.95, 0.16, -1.5))
	end
	k:cyl(rgb(196, 130, 100), 0.6, 1.5, at(1.9, 7.4, 0.8), { mat = Enum.Material.Brick })
	k:cyl(rgb(160, 100, 80), 0.76, 0.24, at(1.9, 8.1, 0.8))
	for i = 1, 3 do
		k:cyl(rgb(214, 200, 184), 0.8, 0.12, at((i % 2) * 0.3 - 0.15, 0.07, -1.5 - i * 0.55), HARD)
	end
	local holder = k:box(WHITE, 7, 0.2, 7, at(0, 8.4, 0), { alpha = 1, shadow = false })
	Build.particles(holder, rgb(255, 200, 240), {
		Rate = 10,
		Lifetime = NumberRange.new(4, 7),
		Speed = NumberRange.new(1, 2),
		Acceleration = Vector3.new(0, -1.5, 0),
	})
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

-- Sucette : grosse roue rayée et nœud de ruban. scale 1 = décor.
function Nature.lollipop(position: Vector3, parent: Instance, scale: number?)
	local s = scale or 1
	local k = start("Sucette", position, parent, 0.95 * s, 1.15 * s)
	local a = pick(CANDY)
	local h = random:NextNumber(6.5, 9)
	k:cyl(WHITE, 0.8, h, at(0, h / 2, 0), HARD)
	k:group(at(0, h + 2.7, 0), function()
		for i, d in { 6.6, 5.3, 4, 2.7, 1.4 } do
			k:disc(if i % 2 == 1 then a else WHITE, d, 0.9 + i * 0.12, at(0, 0, 0))
		end
	end)
	for _, side in { -1, 1 } do
		k:oval(light(a, 0.35), 1.7, 1, 0.6, at(side * 0.95, h - 0.7, -0.45, 0, 0, side * 24))
	end
	k:ball(a, 0.75, at(0, h - 0.75, -0.55))
end

-- Bonbon gélifié en dôme, couvert de sucre.
function Nature.gumdrop(position: Vector3, parent: Instance)
	local k = start("Gelifie", position, parent, 0.85, 1.35)
	local color = pick(CANDY)
	k:cyl(color, 4.2, 1.5, at(0, 0.75, 0), { solid = true, alpha = 0.06, shine = 0.14 })
	k:oval(color, 4.2, 4, 4.2, at(0, 1.5, 0), { alpha = 0.06, shine = 0.14 })
	k:oval(light(color, 0.5), 0.9, 1.3, 0.5, at(-0.9, 2.6, -1.25, 32, 30, 14))
	for i = 0, 6 do
		k:box(
			WHITE,
			0.32,
			0.32,
			0.32,
			at(0, 0.8 + (i % 3) * 0.75, 0, 0, i * 51, 0)
				* at(0, 0, -2.05 + (i % 3) * 0.12, 30, 40, 0)
		)
	end
end

-- Cupcake : caissette plissée, crème en spirale, cerise et vermicelles.
function Nature.cupcake(position: Vector3, parent: Instance)
	local k = start("Cupcake", position, parent, 0.9, 1.2)
	local paper = pick(CANDY)
	local cream = pick({ rgb(255, 214, 232), rgb(255, 250, 240), rgb(214, 240, 255) })
	k:cyl(paper, 4, 2.6, at(0, 1.3, 0), HARD)
	around(8, 2.02, 1.35, function(cf, i)
		k:box(
			if i % 2 == 0 then WHITE else light(paper, 0.2),
			0.85,
			2.7,
			0.35,
			cf * at(0, 0, 0, 8, 0, 0)
		)
	end)
	for i, spec in { { 5.4, 2, 3 }, { 4.2, 1.9, 4.2 }, { 2.9, 1.7, 5.3 }, { 1.6, 1.5, 6.2 } } do
		k:oval(
			if i % 2 == 0 then dark(cream, 0.05) else cream,
			spec[1],
			spec[2],
			spec[1],
			at((i % 2) * 0.16, spec[3], 0, 5, 0, -5)
		)
	end
	k:ball(rgb(232, 40, 64), 1.3, at(0, 7.2, 0), { shine = 0.15 })
	k:tube({ rgb(110, 160, 60) }, { 0.09, 0.08, 0.07 }, 1.2, 40, at(0, 7.7, 0))
	for i = 0, 5 do
		k:box(
			CANDY[i % #CANDY + 1],
			0.7,
			0.22,
			0.22,
			at(0, 3.7 + (i % 3) * 0.85, 0, 0, i * 62, 0)
				* at(0, 0, -2.15 + (i % 3) * 0.5, 0, 0, i * 50)
		)
	end
end

-- Beignet posé à plat : pâte, glaçage qui coule et vermicelles.
function Nature.donut(position: Vector3, parent: Instance)
	local k = start("Beignet", position, parent, 0.95, 1.2)
	local icing = pick(CANDY)
	around(9, 2.9, 1.1, function(cf, i)
		k:oval(rgb(226, 164, 92), 3, 2.2, 2.9, cf, HARD)
		k:oval(icing, 3.05, 1.5, 2.5 + (i % 2) * 0.35, cf * at(0, 0.62, 0))
	end)
	around(7, 2.9, 2.5, function(cf, i)
		k:box(
			CANDY[i % #CANDY + 1],
			0.8,
			0.24,
			0.26,
			cf * at(0, 0, (i % 3) * 0.5 - 0.5, 0, i * 55, 0)
		)
	end)
end

-- Sucre d'orge avec un nœud.
function Nature.candyCane(position: Vector3, parent: Instance)
	local k = start("SucreOrge", position, parent, 0.95, 1.3)
	local red = pick({ rgb(236, 48, 70), rgb(236, 48, 70), rgb(80, 190, 110) })
	k:cyl(WHITE, 1.3, 7, at(0, 3.5, 0), HARD)
	for i = 0, 3 do
		k:cyl(red, 1.42, 0.85, at(0, 0.9 + i * 1.7, 0, 0, 0, 16))
	end
	for i = 0, 5 do
		local a = math.rad(i * 36)
		k:oval(
			if i % 2 == 0 then WHITE else red,
			1.42,
			1.5,
			1.42,
			at(1.6 - math.cos(a) * 1.6, 7.1 + math.sin(a) * 1.6, 0, 0, 0, -i * 36)
		)
	end
	for _, side in { -1, 1 } do
		k:oval(rgb(120, 214, 130), 1.6, 0.9, 0.5, at(side * 0.85, 4.6, -0.75, 0, 0, side * 24))
	end
	k:ball(rgb(255, 214, 80), 0.7, at(0, 4.55, -0.85))
end

------------------------------------------------------------------------
-- Butte de terre et lave
------------------------------------------------------------------------

-- Butte : gros bloc de terre à cailloux, herbe épaisse qui déborde, fleurs et champignon.
function Nature.mound(position: Vector3, parent: Instance)
	local k = start("Butte", position, parent, 0.85, 1.2)
	local dirt = rgb(162, 98, 58)
	local grass = pick({ rgb(104, 184, 66), rgb(122, 198, 70) })
	k:box(dirt, 9, 5.6, 7.4, at(0, 2.6, 0), { mat = Enum.Material.Sand, solid = true })
	k:box(dark(dirt, 0.14), 9.14, 1.3, 7.54, at(0, 1.2, 0), { mat = Enum.Material.Sand })
	k:box(grass, 9.9, 1.6, 8.3, at(0, 6, 0), HARD)
	k:oval(light(grass, 0.1), 8.6, 1.7, 7, at(0, 6.8, 0))
	-- Herbe qui coule sur les quatre côtés.
	for i = 0, 7 do
		local front = i % 4 < 2
		local cf = at(0, 0, 0, 0, i // 2 * 90, 0)
		local out = if front ~= (i // 2 % 2 == 1) then 3.9 else 4.7
		k:oval(
			if i % 2 == 0 then grass else light(grass, 0.12),
			2.2,
			2.6 + (i % 3) * 0.6,
			0.8,
			cf * at((i % 2) * 3 - 1.6, 5.1, -out)
		)
	end
	-- Cailloux pris dans la terre, fleur et champignon dessus.
	k:box(
		rgb(176, 176, 186),
		1.7,
		1.1,
		0.7,
		at(1.9, 2.8, -3.7, 0, 0, 12),
		{ mat = Enum.Material.Slate }
	)
	k:box(
		rgb(158, 158, 170),
		1.2,
		0.9,
		0.7,
		at(-2.6, 1.9, -3.7, 0, 0, -16),
		{ mat = Enum.Material.Slate }
	)
	toadstool(k, at(2.4, 7.2, -1.2), 1.5, rgb(240, 74, 66))
	tuft(k, grass, at(-2.2, 7.4, 0.8), 1.5)
	k:bloom(pick({ rgb(255, 150, 190), WHITE, rgb(255, 214, 80) }), 1.7, at(-0.6, 7.9, -1.6))
end

-- Mare de lave : bord de gros rochers, lave plus claire au milieu, plaques qui flottent, bulles.
-- Elle brûle (tag "Lava", voir HazardSystem).
function Nature.lavaPool(position: Vector3, parent: Instance)
	local k = start("MareDeLave", position, parent, 1, 1)
	local size = random:NextNumber(12, 18)
	local stone = rgb(66, 54, 62)
	around(10, size / 2 + 0.5, 0, function(cf, i)
		local h = 1.1 + (i * 7 % 4) * 0.45
		k:box(
			if i % 2 == 0 then stone else light(stone, 0.08),
			size * 0.36,
			h,
			2.5,
			cf * at(0, h / 2 - 0.3, 0, 0, i * 9, (i % 3 - 1) * 7),
			{ mat = Enum.Material.Slate, solid = true, shadow = false } -- trop basse pour en faire
		)
	end)
	local lava =
		k:cyl(rgb(255, 96, 22), size * 1.06, 0.5, at(0, 0.3, 0), { neon = true, solid = true })
	CollectionService:AddTag(lava, "Lava")
	local core = k:cyl(rgb(255, 160, 44), size * 0.66, 0.14, at(size * 0.05, 0.56, 0), NEON)
	k:cyl(rgb(255, 214, 84), size * 0.34, 0.14, at(size * 0.08, 0.64, size * 0.03), NEON)
	for i = 1, 4 do
		k:cyl(
			rgb(84, 46, 40),
			random:NextNumber(1.4, 2.6),
			0.3,
			at(0, 0.6 + i * 0.04, 0, 0, i * 90 + random:NextNumber(-25, 25), 0)
				* at(0, 0, -size * random:NextNumber(0.24, 0.4), 0, 0, 3)
		)
	end
	for i = 0, 2 do
		k:oval(
			rgb(255, 190, 70),
			1 + i * 0.4,
			0.8 + i * 0.3,
			1 + i * 0.4,
			at(0, 0.55, 0, 0, i * 130 + 30, 0) * at(0, 0, -size * 0.2),
			NEON
		)
	end
	Build.light(core, rgb(255, 120, 40), size * 1.3, 2)
	Build.particles(core, rgb(255, 160, 60), {
		Rate = 4,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(3, 7),
		SpreadAngle = Vector2.new(25, 25),
		Lifetime = NumberRange.new(1.5, 2.5),
	})
	if random:NextNumber() < 0.4 then
		local smoke = Instance.new("Smoke")
		smoke.Color = rgb(70, 60, 60)
		smoke.Size = 6
		smoke.RiseVelocity = 6
		smoke.Opacity = 0.12
		smoke.Parent = core
	end
end

return Nature
