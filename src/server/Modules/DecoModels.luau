--!strict
-- Modèles 3D des décorations de la base (redessinés le 23/12, demande de Nephos : « refais ça
-- avec toutes les textures du jeu »). Une petite scène par déco, avec les outils de
-- shared/Sculpt : tout est en Parts, aucune image et aucun modèle importé.
--
-- Repère d'une déco : (0, 0, 0) = le dessus du socle, y vers le haut, -Z vers la ville
-- (l'avant). Une déco tient dans 3,6 studs de large. Elles ne sont pas solides : on ne reste
-- jamais coincé dedans.
-- Deux faces ne sont jamais au même niveau (sinon elles « clignotent »).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(script.Parent:WaitForChild("Build"))
local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local DecoModels = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, INK, GOLD, BULB = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD, Sculpt.BULB
local NEON, METAL, WOOD, STONE = Sculpt.NEON, Sculpt.METAL, Sculpt.WOOD, Sculpt.STONE
local PLANKS: Look = { mat = Enum.Material.WoodPlanks }
local GLASS: Look = { glass = true, alpha = 0.5, shine = 0.15 }
local WATER: Look = { glass = true, alpha = 0.2, shine = 0.15 }
local LEAF = rgb(94, 190, 78)

local function sparkles(part: BasePart, color: Color3, rate: number)
	Build.particles(part, color, {
		Rate = rate,
		Speed = NumberRange.new(0.5, 1.5),
		Lifetime = NumberRange.new(1, 2),
	})
end

-- Petite fleur debout.
local function flower(k: Kit, color: Color3, h: number, cf: CFrame)
	k:cyl(dark(LEAF, 0.1), 0.12, h, cf * at(0, h / 2, 0))
	k:oval(LEAF, 0.36, 0.1, 0.2, cf * at(0.18, h * 0.45, 0, 0, 0, 26))
	k:bloom(color, 0.72, cf * at(0, h, 0, -34, 0, 0))
end

-- Dessine un modèle à part (étoile, planète...) qui tournera autour de sa première pièce.
local function turning(k: Kit, name: string, speed: number, axis: string?, draw: () -> ())
	local m = Sculpt.model(name, k.parent)
	k:into(m, draw)
	local first = m:FindFirstChildWhichIsA("BasePart")
	if first then
		m.PrimaryPart = first
	end
	if axis then
		m:SetAttribute("SpinAxis", axis)
	end
	Build.spin(m, speed)
end

-- Chaque dessin renvoie sa hauteur (son nom est écrit au-dessus).
local builders: { [string]: (k: Kit) -> number } = {}

-- Monde 1 : bloc de terre et d'herbe avec un petit arbre, des fleurs et un lapin.
builders.herbe = function(k: Kit): number
	local dirt = rgb(158, 102, 62)
	local grass = rgb(112, 204, 74)
	k:box(dirt, 3.2, 2, 3.2, at(0, 1, 0))
	k:box(dark(dirt, 0.14), 3.26, 0.5, 3.26, at(0, 0.7, 0))
	for i, p in { { -1, 1.3 }, { 0.7, 0.35 }, { 1, 1.5 }, { -0.4, 0.3 } } do
		k:oval(
			if i % 2 == 0 then light(dirt, 0.25) else rgb(176, 172, 180),
			0.6,
			0.42,
			0.3,
			at(p[1], p[2], -1.62)
		)
	end
	k:box(grass, 3.5, 0.6, 3.5, at(0, 2.3, 0))
	-- Herbe qui coule sur les bords.
	for turn = 0, 3 do
		k:group(at(0, 0, 0, 0, turn * 90, 0), function()
			for i, p in { { -1.2, 0.8, 0.7 }, { 0, 0.6, 0.45 }, { 1.05, 0.9, 0.85 } } do
				k:box(
					if i == 2 then light(grass, 0.12) else grass,
					p[2],
					p[3],
					0.3,
					at(p[1], 2.1 - p[3] / 2, -1.68)
				)
			end
		end)
	end
	-- Petit arbre rond.
	k:cyl(rgb(140, 92, 58), 0.4, 1.4, at(-0.8, 3.2, 0.7), WOOD)
	k:oval(dark(LEAF, 0.1), 1.9, 1.5, 1.8, at(-0.8, 4.2, 0.7))
	k:oval(light(LEAF, 0.12), 1.4, 1.2, 1.4, at(-0.7, 4.8, 0.6))
	for _, p in { { -1.3, 4.2 }, { -0.4, 4.5 }, { -0.9, 3.9 } } do
		k:ball(rgb(240, 70, 80), 0.32, at(p[1], p[2], -0.1))
	end
	flower(k, rgb(255, 120, 170), 0.6, at(1.2, 2.6, 0.9))
	flower(k, rgb(255, 220, 80), 0.5, at(0.4, 2.6, 1.2))
	-- Lapin blanc.
	k:group(at(0.7, 2.6, -0.8, 0, 20, 0), function()
		k:oval(WHITE, 0.8, 0.7, 1, at(0, 0.35, 0.1))
		k:ball(WHITE, 0.68, at(0, 0.85, -0.35))
		k:ball(WHITE, 0.3, at(0, 0.4, 0.62))
		for _, side in { -1, 1 } do
			k:oval(WHITE, 0.2, 0.7, 0.16, at(side * 0.16, 1.35, -0.25, 0, 0, side * -10))
			k:oval(
				rgb(255, 176, 196),
				0.1,
				0.46,
				0.1,
				at(side * 0.16, 1.35, -0.31, 0, 0, side * -10)
			)
			k:ball(INK, 0.12, at(side * 0.17, 0.92, -0.66))
		end
		k:ball(rgb(255, 130, 160), 0.1, at(0, 0.82, -0.7))
	end)
	return 5.6
end

-- Monde 2 : sapin décoré, étages de branches, boules, étoile et cadeaux au pied.
builders.sapin = function(k: Kit): number
	local green = rgb(52, 142, 74)
	k:cyl(rgb(196, 70, 70), 1.7, 0.7, at(0, 0.35, 0))
	k:cyl(GOLD, 1.8, 0.2, at(0, 0.62, 0), METAL)
	k:cyl(rgb(124, 82, 50), 0.6, 1, at(0, 1, 0), WOOD)
	for i, spec in { { 3.4, 1.7, 1.1 }, { 2.7, 1.5, 2.1 }, { 2, 1.4, 3 }, { 1.3, 1.3, 3.8 } } do
		k:cone(
			if i % 2 == 0 then light(green, 0.1) else green,
			spec[1],
			spec[2],
			at(0, spec[3], 0, 0, i * 18, 0),
			8
		)
	end
	local balls = { rgb(255, 90, 100), rgb(255, 214, 80), rgb(100, 190, 255), rgb(255, 150, 220) }
	for i = 0, 10 do
		local y = 1.35 + i * 0.3
		local r = 1.62 - i * 0.125
		k:ball(balls[i % 4 + 1], 0.34, at(0, 0, 0, 0, i * 137, 0) * at(0, y, -r))
	end
	k:star(rgb(255, 226, 100), 1.2, 0.25, at(0, 5.4, 0), NEON)
	local glow = k:ball(BULB, 0.3, at(0, 5.4, 0), NEON)
	Build.light(glow, rgb(255, 225, 140), 9, 0.8)
	for i, p in { { 1.25, -1.1, 0.7 }, { -1.2, -1.2, 0.85 } } do
		local c = if i == 1 then rgb(100, 170, 255) else rgb(255, 110, 140)
		k:box(c, p[3], p[3], p[3], at(p[1], p[3] / 2, p[2], 0, i * 24, 0))
		k:box(WHITE, p[3] + 0.06, p[3] + 0.04, 0.2, at(p[1], p[3] / 2, p[2], 0, i * 24, 0))
		k:box(WHITE, 0.2, p[3] + 0.08, p[3] + 0.06, at(p[1], p[3] / 2, p[2], 0, i * 24, 0))
	end
	return 6.2
end

-- Monde 3 : stand de plage à auvent rayé, fruits, citronnade et planche de surf.
builders.stand = function(k: Kit): number
	local wood = rgb(206, 146, 88)
	local red = rgb(240, 80, 80)
	k:cyl(rgb(250, 226, 166), 4, 0.2, at(0, 0.1, 0), { mat = Enum.Material.Sand })
	k:box(wood, 3, 1.1, 1.1, at(0, 0.75, -0.6), PLANKS)
	k:box(light(wood, 0.25), 3.4, 0.2, 1.5, at(0, 1.4, -0.65), WOOD)
	for i = -1, 1 do
		k:tri(if i == 0 then WHITE else red, 1, 0.7, 0.1, at(i, 1.25, -1.2, 0, 0, 180))
	end
	for _, x in { -1.5, 1.5 } do
		k:cyl(rgb(150, 98, 60), 0.24, 3.2, at(x, 1.7, -1.1), WOOD)
		k:cyl(rgb(150, 98, 60), 0.24, 3.8, at(x, 2, 1.1), WOOD)
	end
	for i = 0, 5 do
		local c = if i % 2 == 0 then red else WHITE
		local x = (i - 2.5) * 0.64
		k:box(c, 0.64, 0.16, 3.2, at(x, 3.65, -0.1, -13, 0, 0))
		k:oval(c, 0.62, 0.6, 0.2, at(x, 3.18, -1.68))
	end
	-- Ananas, orange, pastèque et verre de citronnade.
	k:oval(rgb(255, 190, 70), 0.5, 0.7, 0.5, at(-1.1, 1.85, -0.6))
	for i = -1, 1 do
		k:oval(LEAF, 0.16, 0.6, 0.12, at(-1.1 + i * 0.1, 2.4, -0.6, 0, 0, i * -26))
	end
	k:ball(rgb(255, 150, 60), 0.44, at(-0.5, 1.7, -0.9))
	k:ball(rgb(255, 170, 70), 0.4, at(-0.35, 1.7, -0.4))
	k:tri(rgb(240, 80, 96), 0.8, 0.5, 0.2, at(0.25, 2.05, -0.8, 0, 0, 180))
	k:box(rgb(80, 170, 80), 0.86, 0.12, 0.26, at(0.25, 2.08, -0.8))
	k:cyl(rgb(255, 230, 110), 0.46, 0.6, at(1, 1.85, -0.8), NEON)
	k:cyl(rgb(230, 245, 255), 0.56, 0.8, at(1, 1.92, -0.8), GLASS)
	k:cyl(red, 0.1, 0.8, at(1.08, 2.35, -0.8, 0, 0, -14))
	-- Planche de surf contre le poteau et ballon.
	k:oval(rgb(90, 200, 240), 0.9, 3.6, 0.24, at(2, 1.8, 0.3, 8, -60, 8))
	k:oval(WHITE, 0.3, 3.4, 0.3, at(2, 1.8, 0.3, 8, -60, 8))
	k:ball(WHITE, 0.8, at(-1.75, 0.5, -1.3))
	k:cyl(red, 0.82, 0.2, at(-1.75, 0.5, -1.3, 20, 0, 30))
	return 4.6
end

-- Monde 4 : cactus souriant dans un pot peint, avec un chapeau et une fleur.
builders.cactus = function(k: Kit): number
	local green = rgb(92, 188, 96)
	local clay = rgb(224, 126, 82)
	k:cyl(clay, 1.7, 1, at(0, 0.5, 0))
	k:cyl(light(clay, 0.15), 2, 0.36, at(0, 1.1, 0))
	for i = 0, 7 do
		k:tri(
			if i % 2 == 0 then rgb(70, 200, 200) else WHITE,
			0.6,
			0.46,
			0.1,
			at(0, 0.25, 0, 0, i * 45, 0) * at(0, 0, -0.84)
		)
	end
	k:cyl(rgb(116, 78, 54), 1.7, 0.1, at(0, 1.27, 0))
	k:oval(green, 1.5, 3.1, 1.5, at(0, 2.6, 0))
	around(8, 0.68, 2.6, function(cf, i)
		if i ~= 0 then
			k:oval(light(green, 0.18), 0.14, 2.5, 0.2, cf)
		end
	end)
	for _, side in { -1, 1 } do
		-- Bras : il part sur le côté puis remonte.
		local arm = CFrame.fromMatrix(
			Vector3.new(side * 0.5, 2.3 + side * 0.25, 0),
			Vector3.new(0, 0, side),
			Vector3.new(side, 0, 0),
			Vector3.yAxis
		)
		k:tube({ green }, { 0.28, 0.28, 0.27, 0.25 }, 1.7, 100, arm)
	end
	k:eyes(0.3, 0.42, at(0, 2.95, -0.7))
	k:smile(0.5, at(0, 2.55, -0.76))
	for _, side in { -1, 1 } do
		k:oval(rgb(255, 150, 160), 0.26, 0.16, 0.1, at(side * 0.5, 2.62, -0.62, 0, side * -34, 0))
	end
	-- Chapeau de paille.
	k:cyl(rgb(244, 212, 128), 2.1, 0.14, at(0.1, 4, 0, 6, 0, -8))
	k:oval(rgb(244, 212, 128), 1.1, 1, 1.1, at(0.13, 4.2, 0, 6, 0, -8))
	k:cyl(rgb(230, 80, 80), 1.16, 0.2, at(0.11, 4.14, 0, 6, 0, -8))
	k:bloom(rgb(255, 120, 180), 0.8, at(0.55, 4.2, -0.62, -70, -20, 0))
	return 5.1
end

-- Une caisse en bois : planches, cadre foncé et croix devant.
local function crate(k: Kit, cf: CFrame, s: number, draw: (() -> ())?)
	k:group(cf, function()
		local body, edge = rgb(206, 148, 88), rgb(140, 92, 56)
		k:box(body, s * 0.94, s * 0.94, s * 0.94, at(0, s / 2, 0), PLANKS)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				k:box(edge, s * 0.14, s, s * 0.14, at(x * s * 0.44, s / 2, z * s * 0.44), WOOD)
			end
			k:box(edge, s * 0.98, s * 0.13, s * 0.13, at(0, s / 2 + x * s * 0.42, -s * 0.44), WOOD)
			k:box(edge, s * 0.13, s * 0.12, s * 0.98, at(x * s * 0.44, s * 0.92, 0), WOOD)
		end
		if draw then
			draw()
		else
			k:box(edge, s * 1.06, s * 0.13, s * 0.08, at(0, s / 2, -s * 0.48, 0, 0, 45), WOOD)
		end
	end)
end

-- Monde 5 : caisses de prospecteur, pépites d'or, lanterne et pioche.
builders.caisses = function(k: Kit): number
	crate(k, at(-0.45, 0, 0.35, 0, 6, 0), 2.1)
	crate(k, at(1.1, 0, -0.75, 0, -14, 0), 1.3, function()
		k:star(rgb(230, 90, 70), 0.8, 0.12, at(0, 0.65, -0.62))
	end)
	crate(k, at(-0.6, 2.1, 0.4, 0, 24, 0), 1.3)
	-- Pépites qui débordent de la petite caisse.
	for i, p in { { 0.85, -0.6 }, { 1.35, -0.85 }, { 1.1, -0.45 }, { 1, -0.95 } } do
		k:ball(
			if i % 2 == 0 then light(GOLD, 0.3) else GOLD,
			0.5,
			at(p[1], 1.4 + (i % 2) * 0.1, p[2]),
			METAL
		)
	end
	k:ball(GOLD, 0.36, at(0.4, 0.18, -1.5), METAL)
	-- Lanterne posée sur la grosse caisse.
	k:group(at(0.35, 2.1, -0.3), function()
		k:cyl(rgb(70, 66, 84), 0.6, 0.16, at(0, 0.08, 0))
		local bulb = k:cyl(rgb(255, 214, 110), 0.42, 0.6, at(0, 0.44, 0), NEON)
		k:cyl(rgb(230, 240, 255), 0.54, 0.56, at(0, 0.44, 0), GLASS)
		k:cone(rgb(70, 66, 84), 0.7, 0.4, at(0, 0.74, 0), 6)
		Build.light(bulb, rgb(255, 200, 110), 10, 1)
	end)
	-- Pioche appuyée contre les caisses.
	k:group(at(-1.6, 0, -0.9, 14, 0, -12), function()
		k:cyl(rgb(150, 98, 60), 0.2, 3, at(0, 1.5, 0), WOOD)
		k:tri(rgb(170, 176, 196), 0.36, 1.1, 0.26, at(0.1, 2.85, 0, 0, 0, -78), METAL)
		k:tri(rgb(170, 176, 196), 0.36, 1.1, 0.26, at(-0.1, 2.85, 0, 0, 0, 78), METAL)
	end)
	return 4
end

-- Monde 6 : bonhomme de neige rond, chapeau, écharpe, balai et oiseau.
builders.bonhomme = function(k: Kit): number
	local snow = rgb(246, 250, 255)
	local red = rgb(232, 64, 76)
	k:oval(snow, 3.6, 0.7, 3.4, at(0, 0.1, 0))
	k:oval(snow, 2.5, 2.2, 2.4, at(0, 1.15, 0))
	k:oval(snow, 1.9, 1.7, 1.8, at(0, 2.7, 0))
	k:oval(snow, 1.6, 1.5, 1.5, at(0, 4, 0))
	for _, y in { 1.5, 2.45, 2.95 } do
		k:ball(rgb(50, 44, 62), 0.24, at(0, y, if y < 2 then -1.16 else -0.88))
	end
	k:eyes(0.27, 0.34, at(0, 4.15, -0.7))
	k:cone(rgb(255, 150, 50), 0.34, 0.9, at(0, 3.92, -0.7, -90, 0, 0), 6)
	k:smile(0.44, at(0, 3.66, -0.71))
	-- Écharpe rayée.
	k:cyl(red, 1.7, 0.42, at(0, 3.35, 0))
	k:cyl(WHITE, 1.74, 0.14, at(0, 3.35, 0))
	k:box(red, 0.42, 1.1, 0.2, at(0.45, 2.85, -0.95, -8, 0, 8))
	k:box(WHITE, 0.44, 0.18, 0.24, at(0.5, 2.5, -1, -8, 0, 8))
	-- Haut-de-forme et brin de houx.
	k:cyl(rgb(56, 48, 72), 1.9, 0.16, at(0, 4.72, 0, 0, 0, -6))
	k:cyl(rgb(56, 48, 72), 1.2, 1.1, at(0.05, 5.3, 0, 0, 0, -6))
	k:cyl(red, 1.26, 0.26, at(0.02, 4.95, 0, 0, 0, -6))
	k:oval(LEAF, 0.5, 0.24, 0.12, at(-0.32, 5.05, -0.6, 0, 0, 24))
	k:ball(rgb(255, 80, 90), 0.2, at(-0.12, 5, -0.66))
	-- Bras en branches, balai et petit oiseau bleu.
	for _, side in { -1, 1 } do
		k:cyl(rgb(130, 88, 58), 0.15, 1.4, at(side * 1.4, 3.1, 0, 0, 0, side * -58), WOOD)
		k:cyl(rgb(130, 88, 58), 0.1, 0.5, at(side * 1.85, 3.6, 0, 0, 0, side * -14), WOOD)
	end
	k:cyl(rgb(170, 112, 70), 0.14, 3, at(1.95, 1.9, -0.2, 0, 0, -4), WOOD)
	k:cone(rgb(236, 196, 104), 0.9, 0.9, at(1.86, 0.1, -0.2), 6)
	k:group(at(-1.9, 3.95, 0, 0, 30, 0), function()
		k:oval(rgb(90, 176, 255), 0.5, 0.5, 0.62, at(0, 0.1, 0))
		k:ball(rgb(90, 176, 255), 0.4, at(0, 0.4, -0.2))
		k:tri(rgb(255, 180, 60), 0.14, 0.2, 0.1, at(0, 0.38, -0.38, -90, 0, 0))
		k:ball(INK, 0.09, at(0.12, 0.46, -0.36))
		k:ball(INK, 0.09, at(-0.12, 0.46, -0.36))
	end)
	return 6.1
end

-- Monde 7 : grands cristaux de glace sur un rocher enneigé, avec un petit manchot.
builders.glacon = function(k: Kit): number
	local ice = rgb(140, 216, 255)
	local look: Look = { glass = true, alpha = 0.12, shine = 0.25 }
	k:oval(rgb(150, 170, 200), 3.6, 1.2, 3.3, at(0, 0.2, 0), STONE)
	k:oval(rgb(246, 250, 255), 3.2, 0.9, 2.9, at(0, 0.5, 0))
	k:crystal(ice, 0.95, 4, at(0.2, 0.6, 0.3, 4, 30, -4), look)
	k:crystal(light(ice, 0.3), 0.7, 2.7, at(-0.7, 0.6, 0.5, 8, 60, 18), look)
	k:crystal(light(ice, 0.2), 0.62, 2.3, at(1, 0.6, 0.1, -6, 10, -22), look)
	k:crystal(ice, 0.46, 1.5, at(0.4, 0.6, -0.7, -22, 40, -6), look)
	k:crystal(rgb(190, 160, 255), 0.4, 1.3, at(1.35, 0.5, -0.6, -20, 0, -26), look)
	local heart = k:ball(rgb(220, 246, 255), 0.6, at(0.2, 1.8, 0.3), NEON)
	Build.light(heart, rgb(150, 220, 255), 12, 1.2)
	sparkles(heart, rgb(225, 245, 255), 3)
	-- Manchot.
	k:group(at(-0.8, 0.85, -0.85, 0, 16, 0), function()
		local coat = rgb(56, 66, 110)
		k:oval(coat, 0.95, 1.2, 0.9, at(0, 0.6, 0))
		k:oval(WHITE, 0.7, 0.95, 0.4, at(0, 0.52, -0.3))
		k:ball(coat, 0.75, at(0, 1.3, 0))
		k:oval(WHITE, 0.52, 0.42, 0.3, at(0, 1.26, -0.26))
		k:eyes(0.14, 0.17, at(0, 1.36, -0.4))
		k:tri(rgb(255, 170, 60), 0.22, 0.26, 0.14, at(0, 1.2, -0.4, -90, 0, 0))
		for _, side in { -1, 1 } do
			k:oval(coat, 0.2, 0.75, 0.4, at(side * 0.5, 0.65, 0, 0, 0, side * 20))
			k:oval(rgb(255, 170, 60), 0.32, 0.14, 0.44, at(side * 0.22, 0.05, -0.25))
		end
		k:cyl(rgb(255, 96, 110), 0.72, 0.16, at(0, 1.02, 0))
	end)
	return 5
end

-- Monde 8 : mare aux grenouilles, nénuphar en fleur, roseaux et libellule.
builders.mare = function(k: Kit): number
	local green = rgb(116, 206, 80)
	k:cyl(rgb(120, 168, 84), 3.8, 0.3, at(0, 0.15, 0))
	around(10, 1.6, 0.4, function(cf, i)
		k:oval(
			({ rgb(168, 170, 186), rgb(146, 150, 168), rgb(188, 186, 196) })[i % 3 + 1],
			1,
			0.7 + (i % 2) * 0.2,
			0.7,
			cf,
			STONE
		)
	end)
	k:cyl(rgb(70, 176, 226), 3, 0.3, at(0, 0.42, 0), WATER)
	k:cyl(rgb(150, 220, 250), 1.4, 0.32, at(-0.4, 0.43, -0.4), WATER)
	k:cyl(rgb(84, 184, 90), 1.4, 0.1, at(0.45, 0.64, 0.1))
	k:cyl(rgb(110, 204, 104), 0.8, 0.1, at(-0.8, 0.63, 0.6))
	k:bloom(rgb(255, 150, 206), 0.8, at(-0.8, 0.8, 0.6))
	-- Grenouille assise.
	k:group(at(0.45, 0.7, 0, 0, 14, 0), function()
		k:oval(green, 1.1, 0.95, 1.1, at(0, 0.42, 0.1))
		k:oval(rgb(244, 250, 208), 0.8, 0.7, 0.4, at(0, 0.36, -0.3))
		k:oval(green, 1.1, 0.75, 0.9, at(0, 0.95, -0.1))
		for _, side in { -1, 1 } do
			k:ball(green, 0.46, at(side * 0.32, 1.35, -0.15))
			k:oval(dark(green, 0.12), 0.5, 0.5, 0.9, at(side * 0.52, 0.22, 0.12, 0, side * 24, 0))
			k:oval(dark(green, 0.12), 0.3, 0.12, 0.42, at(side * 0.34, 0.04, -0.52))
			k:oval(rgb(255, 160, 160), 0.2, 0.12, 0.08, at(side * 0.4, 0.92, -0.5))
		end
		k:eyes(0.32, 0.34, at(0, 1.4, -0.32))
		k:smile(0.5, at(0, 0.86, -0.54))
	end)
	-- Roseaux et libellule.
	for i, p in { { -1.15, 1.1, 2.6 }, { -0.75, 1.3, 2 }, { 1.2, 1.1, 2.3 } } do
		k:cyl(rgb(100, 166, 76), 0.14, p[3], at(p[1], p[3] / 2 + 0.3, p[2], 0, 0, i * 4 - 8))
		k:cyl(rgb(132, 84, 50), 0.32, 0.7, at(p[1], p[3] + 0.3, p[2], 0, 0, i * 4 - 8))
		k:oval(rgb(120, 190, 86), 0.2, 1.7, 0.1, at(p[1] + 0.25, 0.9, p[2], 0, 0, -18))
	end
	k:oval(rgb(80, 190, 230), 0.14, 0.14, 0.8, at(-0.5, 2.5, -0.6, 10, 30, 0), NEON)
	for _, side in { -1, 1 } do
		k:oval(
			rgb(220, 245, 255),
			0.75,
			0.05,
			0.22,
			at(-0.5, 2.56, -0.66, 0, 30, 0) * at(side * 0.36, 0, 0, 0, side * 12, side * 16),
			GLASS
		)
	end
	return 3.6
end

-- Monde 9 : champignon lumineux avec une petite maison dedans et des petits autour.
builders.champignon = function(k: Kit): number
	local cap = rgb(255, 84, 128)
	local cream = rgb(255, 244, 222)
	k:oval(rgb(122, 196, 98), 3.6, 0.6, 3.4, at(0, 0, 0))
	k:oval(cream, 1.8, 2.8, 1.7, at(0, 1.2, 0))
	k:oval(light(cap, 0.6), 2.9, 0.6, 2.9, at(0, 2.5, 0), NEON)
	k:oval(cap, 3.6, 2.3, 3.6, at(0, 2.9, 0))
	k:oval(light(cap, 0.14), 2.7, 1.6, 2.7, at(0, 3.5, 0))
	local spots = {
		{ 0, 50, 0.95 },
		{ 72, 44, 0.8 },
		{ 144, 50, 0.9 },
		{ 216, 42, 0.8 },
		{ 288, 48, 0.9 },
		{ 36, 14, 0.6 },
		{ 324, 16, 0.6 },
		{ 180, 14, 0.6 },
	}
	for _, s in spots do
		local up = math.rad(s[2])
		k:oval(
			WHITE,
			s[3],
			0.24,
			s[3],
			at(0, 2.95, 0, 0, s[1], 0)
				* at(0, 1.16 * math.sin(up), -1.8 * math.cos(up), s[2] - 90 + 14, 0, 0),
			NEON
		)
	end
	-- Porte, fenêtre et lumière.
	k:oval(rgb(150, 94, 60), 0.8, 1.2, 0.3, at(0, 0.85, -0.82), WOOD)
	k:ball(GOLD, 0.13, at(-0.22, 0.85, -0.99), METAL)
	local window = k:ball(rgb(255, 224, 120), 0.44, at(0.42, 1.75, -0.66), NEON)
	Build.light(window, rgb(255, 130, 175), 12, 1.2)
	for i, p in { { 1.35, -1, 0.7 }, { -1.3, -0.9, 0.9 }, { -1.5, 0.4, 0.55 } } do
		local c = ({ rgb(120, 200, 255), rgb(190, 130, 255), rgb(255, 200, 90) })[i]
		k:oval(cream, p[3] * 0.4, p[3] * 1.2, p[3] * 0.4, at(p[1], p[3] * 0.6, p[2]))
		k:oval(c, p[3] * 1.2, p[3] * 0.8, p[3] * 1.2, at(p[1], p[3] * 1.2, p[2]))
		k:ball(WHITE, p[3] * 0.26, at(p[1] + 0.1, p[3] * 1.42, p[2] - p[3] * 0.44), NEON)
	end
	sparkles(window, rgb(255, 200, 230), 2)
	return 4.6
end

-- Monde 10 : géode ouverte, cristaux d'améthyste qui brillent.
builders.amethyste = function(k: Kit): number
	local rock = rgb(104, 92, 128)
	local purple = rgb(178, 96, 240)
	k:oval(dark(rock, 0.15), 3.6, 1.6, 3.2, at(0, 0.4, 0.1), STONE)
	-- Coque de la géode, derrière.
	k:oval(rock, 3.4, 3.6, 1.3, at(0, 1.9, 0.95, 12, 0, 0), STONE)
	k:oval(light(purple, 0.45), 2.8, 2.9, 0.9, at(0, 1.95, 0.62, 12, 0, 0))
	k:oval(dark(purple, 0.35), 2.3, 2.4, 0.9, at(0, 1.95, 0.45, 12, 0, 0))
	k:crystal(purple, 0.8, 3.4, at(0, 0.8, 0, 2, 30, -4))
	k:crystal(light(purple, 0.2), 0.62, 2.5, at(-0.8, 0.8, 0, 2, 10, 20))
	k:crystal(rgb(220, 130, 255), 0.6, 2.3, at(0.85, 0.8, 0, -4, 50, -22))
	k:crystal(light(purple, 0.3), 0.44, 1.5, at(-0.35, 0.8, -0.7, -24, 20, 10))
	k:crystal(rgb(255, 150, 235), 0.4, 1.3, at(0.5, 0.8, -0.75, -26, 0, -12))
	k:crystal(purple, 0.34, 1, at(-1.2, 0.7, -0.6, -20, 0, 32))
	for i, p in { { 1.35, -1.1 }, { -1, -1.3 }, { 0.1, -1.55 } } do
		k:gem(if i == 2 then rgb(255, 150, 235) else light(purple, 0.2), 0.5, at(p[1], 0.28, p[2]))
	end
	local core = k:ball(rgb(240, 210, 255), 0.7, at(0, 1.7, 0.2), NEON)
	Build.light(core, rgb(190, 120, 255), 12, 1.3)
	sparkles(core, rgb(230, 190, 255), 3)
	return 4.6
end

-- Sucre d'orge : tige rayée qui se recourbe vers +X (side = 1) ou -X (side = -1).
local function cane(k: Kit, side: number, color: Color3, cf: CFrame)
	k:group(cf, function()
		for i = 0, 6 do
			k:cyl(if i % 2 == 0 then color else WHITE, 0.56, 0.46, at(0, 0.23 + i * 0.45, 0))
		end
		for i = 0, 6 do
			local a = math.rad(180 - i * 32)
			k:cyl(
				if i % 2 == 1 then color else WHITE,
				0.56,
				0.42,
				at(
					side * (0.7 + math.cos(a) * 0.7),
					3.3 + math.sin(a) * 0.7,
					0,
					0,
					0,
					side * (180 - i * 32 - 180)
				)
			)
		end
	end)
end

-- Monde 11 : deux sucres d'orge en cœur avec un ruban, des bonbons et un gâteau dessous.
builders.sucres = function(k: Kit): number
	local pink = rgb(255, 110, 160)
	k:cyl(rgb(255, 196, 218), 3.7, 0.5, at(0, 0.25, 0))
	k:cyl(WHITE, 3.4, 0.3, at(0, 0.55, 0))
	around(10, 1.72, 0.45, function(cf, i)
		k:oval(WHITE, 0.9, 0.5 + (i % 3) * 0.16, 0.34, cf)
	end)
	cane(k, 1, rgb(240, 56, 80), at(-1.45, 0.6, 0.1, 0, 0, -6))
	cane(k, -1, rgb(70, 190, 110), at(1.45, 0.6, 0.2, 0, 0, 6))
	-- Nœud au milieu.
	for _, side in { -1, 1 } do
		k:oval(pink, 1.1, 0.8, 0.36, at(side * 0.55, 2.3, -0.3, 0, 0, side * 20))
		k:oval(dark(pink, 0.12), 0.36, 1, 0.24, at(side * 0.3, 1.7, -0.25, 0, 0, side * 22))
	end
	k:ball(light(pink, 0.3), 0.5, at(0, 2.25, -0.4))
	-- Bonbons emballés et boules de gomme.
	for i, p in { { -0.7, -1.2, 40 }, { 0.8, -1.1, -20 }, { 0, -0.7, 10 } } do
		local c = ({ rgb(110, 200, 255), rgb(255, 206, 80), rgb(196, 140, 255) })[i]
		k:group(at(p[1], 0.95, p[2], 0, p[3], 0), function()
			k:ball(c, 0.62, at(0, 0, 0))
			for _, side in { -1, 1 } do
				k:tri(light(c, 0.3), 0.5, 0.42, 0.24, at(side * 0.66, 0, 0, 0, 0, side * 90))
			end
		end)
	end
	k:oval(rgb(255, 150, 90), 0.8, 0.7, 0.8, at(1.1, 0.95, -0.35), { alpha = 0.08 })
	k:oval(rgb(130, 226, 120), 0.7, 0.6, 0.7, at(-1.15, 0.9, -0.4), { alpha = 0.08 })
	return 5.1
end

-- Monde 12 : colonne antique cassée, lierre, oiseau et amphore.
builders.colonne = function(k: Kit): number
	local stone = rgb(236, 228, 208)
	local shade = rgb(204, 192, 168)
	k:box(shade, 2.6, 0.5, 2.6, at(-0.3, 0.25, 0.2), STONE)
	k:cyl(stone, 2.2, 0.4, at(-0.3, 0.7, 0.2), STONE)
	k:cyl(stone, 1.5, 3.2, at(-0.3, 2.5, 0.2), STONE)
	around(8, 0.74, 2.5, function(cf)
		k:box(shade, 0.22, 3, 0.12, at(-0.3, 0, 0.2) * cf)
	end)
	-- Haut cassé de travers.
	k:cyl(stone, 1.62, 0.7, at(-0.34, 4.2, 0.2, 8, 0, 13), STONE)
	k:box(shade, 0.8, 0.5, 0.7, at(-0.65, 4.7, 0.35, 10, 30, 18), STONE)
	k:oval(rgb(130, 186, 90), 1.2, 0.3, 1.1, at(-0.1, 4.5, 0, 6, 0, 13))
	-- Morceau tombé avec sa volute.
	k:group(at(1.25, 0.45, -1, 0, 28, 0), function()
		k:cyl(stone, 0.9, 1.3, at(0, 0, 0, 0, 0, 90), STONE)
		k:disc(shade, 0.8, 0.2, at(0.68, 0, 0, 0, 90, 0))
		k:disc(stone, 0.4, 0.26, at(0.68, 0, 0, 0, 90, 0))
	end)
	-- Lierre qui grimpe en spirale.
	local vine = rgb(92, 176, 82)
	for i = 0, 9 do
		local cf = at(-0.3, 0.9 + i * 0.36, 0.2, 0, 50 - i * 34, 0) * at(0, 0, -0.84)
		k:oval(
			if i % 2 == 0 then vine else light(vine, 0.18),
			0.6,
			0.46,
			0.2,
			cf * at(0, 0, 0, 0, 0, i * 40)
		)
	end
	-- Amphore et tourterelle.
	k:group(at(-1.45, 0, -1.25), function()
		k:oval(rgb(218, 128, 78), 0.9, 1.1, 0.9, at(0, 0.55, 0))
		k:cyl(rgb(70, 190, 190), 0.93, 0.2, at(0, 0.62, 0))
		k:cyl(rgb(218, 128, 78), 0.4, 0.4, at(0, 1.2, 0))
		k:cyl(rgb(236, 160, 108), 0.6, 0.12, at(0, 1.42, 0))
	end)
	k:group(at(0, 4.65, -0.25, 0, 30, 0), function()
		k:oval(rgb(240, 240, 250), 0.6, 0.55, 0.95, at(0, 0.25, 0.1))
		k:ball(rgb(240, 240, 250), 0.46, at(0, 0.62, -0.28))
		k:tri(rgb(255, 170, 80), 0.14, 0.2, 0.1, at(0, 0.6, -0.48, -90, 0, 0))
		k:oval(rgb(210, 214, 232), 0.12, 0.4, 0.7, at(0.3, 0.3, 0.15))
		k:ball(INK, 0.09, at(0.14, 0.68, -0.46))
		k:ball(INK, 0.09, at(-0.14, 0.68, -0.46))
	end)
	return 5.8
end

-- Monde 13 : rocher de magma qui dort, avec un petit visage de lave et des cornes de basalte.
builders.magma = function(k: Kit): number
	local rock = rgb(72, 56, 60)
	local lava = rgb(255, 120, 34)
	local hot = rgb(255, 214, 90)
	k:cyl(lava, 3.7, 0.16, at(0, 0.08, 0), NEON)
	k:cyl(hot, 3, 0.2, at(0, 0.08, 0), NEON)
	k:ball(lava, 2.7, at(0, 1.4, 0), NEON)
	-- Plaques de roche autour du cœur de lave.
	for i, p in { { 66, 6 }, { 122, 14 }, { 180, 0 }, { 238, 12 }, { 294, 4 } } do
		k:box(
			if i % 2 == 0 then rock else dark(rock, 0.2),
			1.5,
			1.7,
			0.8,
			at(0, 1.2, 0, 0, p[1], 0) * at(0, 0, -1.12, p[2], 0, i * 9 - 20),
			STONE
		)
	end
	for i, p in { { 58, 50 }, { 180, 44 }, { 302, 50 } } do
		k:box(
			if i == 2 then light(rock, 0.1) else rock,
			1.3,
			1.2,
			0.7,
			at(0, 1.5, 0, 0, p[1], 0) * at(0, 0, 0, p[2], 0, 0) * at(0, 0, -1.2, 0, 0, i * 14),
			STONE
		)
	end
	-- Visage.
	for _, side in { -1, 1 } do
		k:oval(INK, 0.3, 0.42, 0.2, at(side * 0.38, 1.7, -1.27))
		k:ball(WHITE, 0.12, at(side * 0.38 + 0.06, 1.82, -1.36), NEON)
		k:cone(dark(rock, 0.3), 0.7, 1.4, at(side * 0.8, 2.4, 0.1, 10, 0, side * -28), 6)
	end
	k:smile(0.5, at(0, 1.32, -1.3))
	local top = k:box(rock, 0.9, 0.4, 0.9, at(0, 2.8, 0.1, 0, 30, 0), STONE)
	k:flame(1.5, at(0, 2.9, 0.1))
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 6
	fire.Color = rgb(255, 110, 30)
	fire.SecondaryColor = rgb(255, 210, 80)
	fire.Parent = top
	Build.light(top, rgb(255, 120, 40), 14, 1.5)
	-- Éclats au pied.
	for i, p in { { 1.4, -1 }, { -1.5, -0.9 }, { 0.5, -1.6 } } do
		k:box(dark(rock, i * 0.08), 0.6, 0.5, 0.5, at(p[1], 0.3, p[2], i * 20, i * 40, 10), STONE)
	end
	return 4.6
end

-- Monde 14 : lampe à lave (les bulles montent et descendent dans le verre).
builders.lampelave = function(k: Kit): number
	local metal = rgb(200, 204, 226)
	local shine: Look = { shine = 0.3 }
	k:cyl(dark(metal, 0.4), 2.2, 0.3, at(0, 0.15, 0), shine)
	k:cone(metal, 2.6, 1.75, at(0, 0.25, 0), 12, shine)
	k:cyl(rgb(255, 120, 70), 1.9, 0.2, at(0, 0.7, 0), NEON)
	k:cyl(metal, 1.3, 0.5, at(0, 1.35, 0), shine)
	local body =
		k:cyl(rgb(255, 170, 110), 1.5, 3, at(0, 3, 0), { glass = true, alpha = 0.55, shine = 0.15 })
	k:cyl(rgb(255, 90, 50), 1.2, 0.5, at(0, 1.8, 0), NEON)
	k:cyl(metal, 1.6, 0.24, at(0, 1.6, 0), shine)
	k:cyl(metal, 1.6, 0.24, at(0, 4.5, 0), shine)
	k:cone(metal, 1.5, 1.1, at(0, 4.6, 0), 12, shine)
	k:ball(rgb(255, 150, 80), 0.44, at(0, 5.6, 0), NEON)
	for i, blob in { { -0.2, 2.4, 0.62 }, { 0.22, 3.1, 0.48 }, { -0.1, 3.8, 0.54 } } do
		local bubble = k:oval(
			if i == 2 then rgb(255, 170, 70) else rgb(255, 84, 44),
			blob[3],
			blob[3] * 1.2,
			blob[3],
			at(blob[1], blob[2], 0),
			NEON
		)
		Build.float(bubble, 0.3)
	end
	Build.light(body, rgb(255, 110, 50), 12, 1.4)
	return 6
end

-- Monde 15 : statue d'étoile dorée qui tourne sur une colonne avec des étoiles autour.
builders.etoile = function(k: Kit): number
	local marble = rgb(240, 236, 250)
	local night = rgb(92, 76, 168)
	k:cyl(night, 2.8, 0.4, at(0, 0.2, 0))
	k:cyl(marble, 2.3, 0.4, at(0, 0.55, 0))
	k:cyl(marble, 1.3, 1.6, at(0, 1.4, 0))
	around(6, 0.62, 1.4, function(cf)
		k:box(rgb(212, 206, 232), 0.24, 1.5, 0.12, cf)
	end)
	k:cyl(GOLD, 1.7, 0.24, at(0, 2.2, 0), METAL)
	k:cyl(night, 1.9, 0.3, at(0, 2.4, 0))
	around(5, 1.2, 0.86, function(cf, i)
		k:star(
			if i % 2 == 0 then rgb(255, 226, 110) else rgb(190, 170, 255),
			0.6,
			0.14,
			cf * at(0, -0.3, -0.18),
			NEON
		)
	end)
	local centerY = 4.2
	turning(k, "Etoile", 0.8, nil, function()
		local hub = k:ball(rgb(255, 236, 140), 0.9, at(0, centerY, 0), NEON)
		k:star(rgb(255, 206, 60), 3.1, 0.5, at(0, centerY, 0), METAL)
		k:star(rgb(255, 236, 140), 2, 0.72, at(0, centerY, 0), METAL)
		Build.light(hub, rgb(255, 220, 90), 14, 1.4)
		sparkles(hub, rgb(255, 235, 150), 3)
	end)
	return 6
end

-- Monde 16 : petit arbre de la jungle, balançoire, fruits et toucan.
builders.palmier = function(k: Kit): number
	local bark = rgb(146, 100, 64)
	local leaf = rgb(66, 172, 74)
	k:oval(rgb(108, 178, 82), 3.6, 0.7, 3.4, at(0, 0, 0))
	k:tube(
		{ bark, dark(bark, 0.1) },
		{ 0.42, 0.36, 0.32, 0.3, 0.3 },
		3.2,
		24,
		at(0.5, 0, 0, 0, 90, 0) * at(0, 0, 0, -20, 0, 0),
		WOOD
	)
	for i = 0, 3 do
		k:oval(
			dark(bark, 0.12),
			0.5,
			0.5,
			1.3,
			at(0.45, 0.25, 0, 0, i * 90 + 30, 0) * at(0, 0, -0.5, -18, 0, 0),
			WOOD
		)
	end
	k:oval(dark(leaf, 0.12), 3.5, 1.5, 3.3, at(0.1, 3.5, 0))
	k:oval(leaf, 2.8, 1.5, 2.7, at(0.15, 4.1, 0.1))
	k:oval(light(leaf, 0.15), 1.8, 1.1, 1.8, at(0, 4.7, 0))
	-- Grandes feuilles qui dépassent.
	around(6, 1.5, 3.3, function(cf, i)
		k:oval(
			if i % 2 == 0 then light(leaf, 0.1) else leaf,
			0.7,
			0.16,
			1.6,
			at(0.1, 0, 0) * cf * at(0, 0, -0.2, 26, 0, 0)
		)
	end)
	for i, p in { { -0.9, 2.9, -1 }, { 1.1, 2.85, -0.9 }, { 0.2, 2.8, -1.3 } } do
		k:ball(if i == 2 then rgb(255, 90, 110) else rgb(255, 176, 60), 0.46, at(p[1], p[2], p[3]))
	end
	-- Balançoire.
	for _, x in { -1.35, -0.65 } do
		k:cyl(rgb(116, 180, 80), 0.1, 2, at(x, 2.1, 0.2))
	end
	k:box(rgb(196, 138, 86), 1, 0.14, 0.5, at(-1, 1.1, 0.2), WOOD)
	-- Toucan.
	k:group(at(-1, 1.18, 0.15, 0, -14, 0), function()
		k:oval(rgb(44, 40, 60), 0.62, 0.95, 0.7, at(0, 0.5, 0))
		k:oval(WHITE, 0.44, 0.5, 0.3, at(0, 0.66, -0.24))
		k:oval(rgb(255, 170, 40), 0.24, 0.34, 0.8, at(0, 0.8, -0.6, 10, 0, 0))
		k:oval(INK, 0.16, 0.24, 0.24, at(0, 0.74, -0.95))
		k:ball(rgb(90, 200, 255), 0.18, at(0.2, 0.92, -0.26))
		k:ball(rgb(90, 200, 255), 0.18, at(-0.2, 0.92, -0.26))
		k:oval(rgb(230, 70, 80), 0.3, 0.2, 0.5, at(0, 0.1, 0.3, 30, 0, 0))
	end)
	return 5.6
end

-- Monde 17 : coquillage ouvert avec une perle, corail, étoile de mer et bernard-l'ermite.
builders.perle = function(k: Kit): number
	local shell = rgb(255, 164, 196)
	k:cyl(rgb(250, 226, 170), 3.8, 0.3, at(0, 0.15, 0), { mat = Enum.Material.Sand })
	k:oval(shell, 2.9, 1.1, 2.5, at(0, 0.6, -0.1))
	k:oval(rgb(255, 232, 240), 2.4, 0.5, 2, at(0, 1.02, -0.2))
	for i = -3, 3 do
		k:oval(
			if i % 2 == 0 then light(shell, 0.35) else shell,
			0.62,
			2.7 - math.abs(i) * 0.16,
			0.5,
			at(0, 0.8, 0.85, 22, 0, i * -17) * at(0, 1.2, 0)
		)
	end
	k:ball(dark(shell, 0.1), 0.6, at(0, 0.8, 1))
	local pearl = k:ball(
		rgb(252, 250, 255),
		1.1,
		at(0, 1.6, -0.2),
		{ shine = 0.35, smooth = true, name = "Perle" }
	)
	k:ball(WHITE, 0.26, at(0.22, 1.9, -0.6), NEON)
	Build.light(pearl, rgb(255, 240, 255), 10, 1)
	sparkles(pearl, WHITE, 2)
	-- Corail, étoile de mer et petit crabe.
	for _, spec in { { -1.5, 0.7, 20 }, { -1.35, 0.9, -16 }, { -1.6, 0.9, 0 } } do
		k:oval(
			rgb(255, 130, 90),
			0.32,
			1.7 - math.abs(spec[3]) * 0.02,
			0.32,
			at(spec[1], 0.9, spec[2], 0, 0, spec[3])
		)
	end
	k:star(rgb(255, 190, 90), 1, 0.2, at(1.3, 0.38, -1.2, 90, 0, 20))
	k:group(at(-1.05, 0.3, -1.4, 0, 20, 0), function()
		local red = rgb(240, 92, 84)
		k:oval(red, 0.75, 0.45, 0.55, at(0, 0.25, 0))
		k:eyes(0.15, 0.18, at(0, 0.52, -0.16))
		for _, side in { -1, 1 } do
			k:oval(red, 0.3, 0.36, 0.24, at(side * 0.5, 0.35, -0.2, 0, 0, side * -30))
			k:oval(dark(red, 0.12), 0.4, 0.1, 0.12, at(side * 0.45, 0.1, 0.1, 0, 0, side * -20))
		end
	end)
	return 3.9
end

-- Monde 18 : arc-en-ciel lisse sur deux nuages, soleil souriant et chaudron d'or.
builders.arcenciel = function(k: Kit): number
	local colors = {
		rgb(255, 96, 100),
		rgb(255, 172, 72),
		rgb(255, 232, 92),
		rgb(116, 222, 122),
		rgb(104, 178, 255),
		rgb(180, 128, 255),
	}
	local n = 9
	for band, color in colors do
		local r = 2.1 - (band - 1) * 0.24
		for i = 0, n - 1 do
			local extra = (i % 2) * 0.05
			k:box(
				color,
				0.25,
				2 * (r + 0.13) * math.tan(math.pi / n / 2) + 0.02,
				0.62 - band * 0.03 + extra,
				at(0, 0.7, 0, 0, 0, (i + 0.5) / n * 180) * at(r, 0, 0)
			)
		end
	end
	for _, side in { -1, 1 } do
		for i, p in
			{
				{ 0, 0.55, 0, 1.25 },
				{ -0.6, 0.4, 0.1, 0.9 },
				{ 0.6, 0.4, -0.1, 0.9 },
				{ 0.1, 0.45, -0.5, 0.9 },
			}
		do
			k:oval(
				if i == 3 then rgb(232, 242, 255) else WHITE,
				p[4],
				p[4] * 0.84,
				p[4],
				at(side * 1.45 + p[1] * 0.8, p[2], p[3]),
				{ smooth = true }
			)
		end
	end
	-- Soleil au milieu.
	k:group(at(0, 1.35, 0.1), function()
		for i = 0, 7 do
			k:tri(rgb(255, 196, 70), 0.3, 0.3, 0.2, at(0, 0, 0, 0, 0, i * 45) * at(0, 0.5, 0))
		end
		k:ball(rgb(255, 224, 96), 1, at(0, 0, 0), { smooth = true })
		k:eyes(0.18, 0.2, at(0, 0.1, -0.44))
		k:smile(0.32, at(0, -0.14, -0.47))
	end)
	-- Chaudron d'or.
	k:group(at(1.05, 0, -1.25), function()
		local iron = rgb(62, 56, 78)
		k:oval(iron, 1.1, 0.95, 1.1, at(0, 0.5, 0))
		k:cyl(light(iron, 0.15), 1, 0.16, at(0, 0.86, 0))
		k:cyl(GOLD, 0.84, 0.18, at(0, 0.9, 0), METAL)
		k:coins(0.34, 5, 0.42, at(0, 0.98, 0))
	end)
	return 3.6
end

-- Monde 19 : tableau à cadre néon sur un chevalet : une ville la nuit, avec la palette du
-- peintre au pied.
builders.tableau = function(k: Kit): number
	local wood = rgb(150, 100, 62)
	for _, side in { -1, 1 } do
		k:cyl(wood, 0.24, 4.3, at(side * 1.05, 2.1, 0, 8, 0, side * -7), WOOD)
	end
	k:cyl(wood, 0.24, 4, at(0, 1.9, 1, -20, 0, 0), WOOD)
	k:box(wood, 2.7, 0.2, 0.5, at(0, 1.25, -0.3), WOOD)
	k:group(at(0, 2.75, -0.2, 8, 0, 0), function()
		k:box(rgb(30, 24, 60), 3.1, 2.6, 0.24, at(0, 0, 0))
		k:box(rgb(52, 36, 110), 2.8, 2.3, 0.3, at(0, 0, 0))
		k:box(rgb(150, 70, 190), 2.8, 0.7, 0.33, at(0, -0.25, 0))
		k:box(rgb(255, 120, 170), 2.8, 0.34, 0.36, at(0, -0.62, 0))
		k:disc(rgb(255, 232, 150), 0.62, 0.38, at(0.75, 0.62, 0), NEON)
		for i, p in { { -1, 0.8 }, { -0.4, 0.95 }, { 0.15, 0.6 }, { -0.75, 0.4 } } do
			k:box(WHITE, 0.09, 0.09, 0.36 + i * 0.01, at(p[1], p[2], 0, 0, 0, 45), NEON)
		end
		-- Immeubles avec leurs fenêtres.
		for i, b in
			{
				{ -1.1, 1.1, 0.5 },
				{ -0.55, 1.5, 0.46 },
				{ 0, 0.95, 0.5 },
				{ 0.55, 1.35, 0.46 },
				{ 1.1, 0.8, 0.5 },
			}
		do
			k:box(rgb(34, 28, 66), b[3], b[2], 0.4 + i * 0.012, at(b[1], -1.14 + b[2] / 2, 0))
			local c = ({ rgb(0, 240, 230), rgb(255, 90, 210), rgb(255, 230, 90) })[i % 3 + 1]
			for row = 0, math.floor(b[2] / 0.34) - 1 do
				k:box(c, b[3] * 0.6, 0.12, 0.5, at(b[1], -0.95 + row * 0.34, 0), NEON)
			end
		end
		-- Cadre néon.
		local frame = rgb(0, 235, 235)
		for _, y in { -1.3, 1.3 } do
			k:box(frame, 3.3, 0.2, 0.44, at(0, y, 0), NEON)
		end
		for _, x in { -1.55, 1.55 } do
			k:box(rgb(255, 80, 210), 0.2, 2.42, 0.42, at(x, 0, 0), NEON)
		end
		local lamp = k:ball(frame, 0.34, at(0, 1.5, 0), NEON)
		Build.light(lamp, frame, 10, 1)
	end)
	-- Palette et pinceau.
	k:oval(rgb(222, 170, 112), 1.4, 0.14, 1, at(1, 0.12, -1.2, 0, 20, 0), WOOD)
	for i, c in { rgb(255, 90, 110), rgb(255, 214, 80), rgb(90, 210, 130), rgb(90, 170, 255) } do
		k:ball(c, 0.26, at(0.6 + i * 0.22, 0.22, -1.35 + (i % 2) * 0.3))
	end
	k:cyl(wood, 0.1, 1.2, at(-0.6, 0.12, -1.3, 90, 40, 0))
	return 4.5
end

-- Monde 20 : petite planète à anneaux qui tourne, sa lune, une fusée et des étoiles.
builders.planete = function(k: Kit): number
	local purple = rgb(138, 98, 246)
	k:cyl(rgb(48, 38, 86), 2.5, 0.3, at(0, 0.15, 0))
	k:cyl(GOLD, 2.1, 0.16, at(0, 0.34, 0), METAL)
	k:cyl(rgb(70, 54, 124), 1.8, 0.3, at(0, 0.4, 0))
	k:cone(rgb(180, 130, 255), 1.3, 1.1, at(0, 0.5, 0), 10, { neon = true, alpha = 0.35 })
	for i, p in { { -1.5, 1.9, -0.6 }, { 1.6, 4.4, -0.4 }, { -1.3, 4.7, 0.3 } } do
		k:star(
			if i == 2 then WHITE else rgb(255, 236, 140),
			0.5,
			0.12,
			at(p[1], p[2], p[3], 0, 0, i * 20),
			NEON
		)
	end
	local center = 3.1
	turning(k, "Planete", 0.5, nil, function()
		local core = k:ball(purple, 2.3, at(0, center, 0))
		k:cyl(light(purple, 0.28), 2.26, 0.34, at(0, center + 0.35, 0, 0, 0, 12))
		k:cyl(rgb(255, 140, 220), 2.3, 0.26, at(0, center - 0.25, 0, 0, 0, 12))
		k:oval(dark(purple, 0.16), 0.7, 0.5, 0.2, at(-0.4, center + 0.72, -0.78, 42, 20, 0))
		k:group(at(0, center, 0, 14, 0, 20), function()
			k:cyl(rgb(255, 214, 100), 3.7, 0.08, at(0, 0, 0), { neon = true, alpha = 0.15 })
			k:cyl(rgb(255, 160, 210), 4.2, 0.05, at(0, 0, 0), { neon = true, alpha = 0.35 })
			for i = 0, 7 do
				k:ball(
					if i % 2 == 0 then WHITE else rgb(255, 226, 130),
					0.2,
					at(0, 0, 0, 0, i * 45, 0) * at(0, 0.05, -1.95),
					NEON
				)
			end
		end)
		-- Lune et petite fusée en orbite.
		k:ball(rgb(214, 214, 232), 0.62, at(1.7, center + 1.1, 0.3))
		k:ball(rgb(182, 182, 206), 0.2, at(1.75, center + 1.15, 0.03))
		k:group(at(-1.6, center + 1, -0.5, 0, 0, 58), function()
			k:oval(WHITE, 0.42, 1, 0.42, at(0, 0, 0))
			k:cone(rgb(255, 90, 100), 0.4, 0.4, at(0, 0.28, 0), 6)
			k:ball(rgb(90, 200, 255), 0.2, at(0, 0.06, -0.17), NEON)
			for _, side in { -1, 1 } do
				k:tri(rgb(255, 90, 100), 0.4, 0.4, 0.1, at(side * 0.18, -0.5, 0))
			end
			k:oval(rgb(255, 190, 70), 0.24, 0.5, 0.24, at(0, -0.66, 0), NEON)
		end)
		Build.light(core, rgb(160, 110, 255), 12, 1.3)
	end)
	return 5.4
end

-- Jardin VIP : fontaine de marbre à deux vasques sur des nuages, jet d'eau et cygne doré.
builders.fontaine = function(k: Kit): number
	local marble = rgb(250, 246, 238)
	local blue = rgb(126, 210, 255)
	around(7, 1.55, 0.3, function(cf, i)
		k:oval(
			if i % 2 == 0 then WHITE else rgb(230, 240, 255),
			1.3,
			0.8,
			1.1,
			cf,
			{ smooth = true }
		)
	end)
	k:cyl(marble, 3.1, 0.8, at(0, 0.7, 0))
	k:cyl(GOLD, 3.24, 0.2, at(0, 1, 0), METAL)
	k:cyl(blue, 2.7, 0.2, at(0, 1.08, 0), WATER)
	k:cyl(marble, 0.7, 1.6, at(0, 1.8, 0))
	k:oval(marble, 1.9, 0.7, 1.9, at(0, 2.5, 0))
	k:cyl(GOLD, 1.96, 0.16, at(0, 2.66, 0), METAL)
	k:cyl(blue, 1.66, 0.16, at(0, 2.74, 0), WATER)
	around(6, 0.98, 1.8, function(cf)
		k:oval(light(blue, 0.4), 0.3, 1.6, 0.16, cf, { glass = true, alpha = 0.3 })
	end)
	k:cyl(marble, 0.36, 0.6, at(0, 3, 0))
	k:gem(GOLD, 0.7, at(0, 3.5, 0), METAL)
	local jet = k:ball(rgb(255, 236, 170), 0.3, at(0, 3.75, 0), NEON)
	Build.particles(jet, rgb(180, 230, 255), {
		Rate = 25,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(4, 6),
		SpreadAngle = Vector2.new(18, 18),
		Acceleration = Vector3.new(0, -14, 0),
		Lifetime = NumberRange.new(0.7, 1),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(1, 0.1),
		}),
	})
	-- Cygne et nénuphar.
	k:group(at(0.5, 1.2, -1, 0, 70, 0), function()
		local look: Look = { smooth = true }
		k:oval(WHITE, 0.5, 0.4, 0.8, at(0, 0.1, 0), look)
		k:tube({ WHITE }, { 0.1, 0.09, 0.08, 0.08 }, 0.7, 80, at(0, 0.15, -0.32, -40, 0, 0), look)
		k:ball(WHITE, 0.24, at(0, 0.7, -0.44), look)
		k:oval(rgb(255, 170, 60), 0.12, 0.08, 0.22, at(0, 0.68, -0.6))
	end)
	k:cyl(rgb(100, 196, 104), 0.6, 0.06, at(-0.75, 1.21, -0.75))
	k:bloom(rgb(255, 150, 206), 0.5, at(-0.75, 1.3, -0.75))
	return 4.4
end

-- Déco admin (demande de Nephos du 19/12) : le « coup brillant » des échecs, un rond
-- turquoise avec « !! » en blanc, qui tourne et brille, sur un socle noir et or. Fait en
-- Parts (aucune image). Seulement via la fenêtre Admin.
builders.coupe = function(k: Kit): number
	local teal = rgb(30, 185, 170)
	-- Socle en damier d'échecs noir et or.
	k:box(rgb(40, 34, 48), 2.8, 0.4, 2.8, at(0, 0.2, 0))
	for x = -1, 1 do
		for z = -1, 1 do
			if (x + z) % 2 == 0 then
				k:box(rgb(250, 244, 230), 0.86, 0.1, 0.86, at(x * 0.86, 0.4, z * 0.86))
			end
		end
	end
	k:cyl(GOLD, 1.9, 0.24, at(0, 0.6, 0), METAL)
	k:cyl(rgb(56, 48, 66), 1.6, 0.4, at(0, 0.8, 0))
	k:cyl(GOLD, 0.44, 0.9, at(0, 1.3, 0), METAL)
	-- Deux petites pièces d'échecs : un pion blanc et une tour noire.
	k:group(at(-1.05, 0.45, -1), function()
		local ivory = rgb(252, 246, 230)
		k:cyl(ivory, 0.6, 0.16, at(0, 0.08, 0))
		k:cone(ivory, 0.54, 0.9, at(0, 0.14, 0), 8)
		k:ball(ivory, 0.36, at(0, 0.95, 0))
	end)
	k:group(at(1.05, 0.45, -1), function()
		local ebony = rgb(62, 54, 76)
		k:cyl(ebony, 0.62, 0.16, at(0, 0.08, 0))
		k:cyl(ebony, 0.4, 0.8, at(0, 0.5, 0))
		k:cyl(ebony, 0.56, 0.18, at(0, 0.92, 0))
		around(4, 0.19, 1.08, function(cf)
			k:box(ebony, 0.18, 0.2, 0.12, cf)
		end)
	end)
	-- Le badge, dans son propre modèle pour tourner : bord doré, rond turquoise et « !! »
	-- visibles des deux côtés.
	turning(k, "Brillant", 0.6, nil, function()
		k:group(at(0, 3.5, 0), function()
			local face = k:disc(teal, 3.2, 0.6, at(0, 0, 0), { neon = true, shadow = false })
			k:disc(GOLD, 3.9, 0.4, at(0, 0, 0), METAL)
			k:disc(WHITE, 3.6, 0.5, at(0, 0, 0))
			for _, x in { -0.45, 0.45 } do
				k:box(WHITE, 0.48, 1.3, 0.86, at(x, 0.4, 0))
				k:disc(WHITE, 0.62, 0.88, at(x, 1, 0))
				k:disc(WHITE, 0.62, 0.86, at(x, -0.85, 0))
			end
			for i = 0, 7 do
				k:gem(
					if i % 2 == 0 then rgb(150, 255, 240) else rgb(255, 230, 130),
					0.34,
					at(0, 0, 0, 0, 0, i * 45 + 22) * at(0, 1.88, 0)
				)
			end
			Build.light(face, teal, 14, 1.6)
			Build.particles(face, rgb(150, 255, 240), {
				Rate = 10,
				Speed = NumberRange.new(1, 2),
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(0.8, 1.3),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.25),
					NumberSequenceKeypoint.new(1, 0),
				}),
			})
		end)
	end)
	return 5.9
end

-- Fabrique la déco `decoId` posée en `place` (le dessus de son socle). Renvoie le modèle et
-- sa hauteur (pour placer son nom au-dessus), ou nil si la déco n'existe pas.
function DecoModels.build(decoId: string, place: CFrame, parent: Instance): (Model?, number)
	local builder = builders[decoId]
	if not builder then
		return nil, 0
	end
	local model = Sculpt.model(decoId)
	local height = builder(Sculpt.new(model, place, 1, { shadows = false }))
	model.Parent = parent
	return model, height
end

-- Un exemplaire de chaque déco, pour les images 3D de la fenêtre « My Base ». Sans lumière, ni
-- feu, ni particule, ni animation : ils ne servent qu'à être copiés dans les cartes.
function DecoModels.previews(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "DecoPreviews"
	for decoId in builders do
		local model = DecoModels.build(decoId, CFrame.identity, folder)
		if model then
			for _, item in model:GetDescendants() do
				if item:IsA("Light") or item:IsA("ParticleEmitter") or item:IsA("Fire") then
					item:Destroy()
				else
					CollectionService:RemoveTag(item, "Spin")
					CollectionService:RemoveTag(item, "Float")
				end
			end
		end
	end
	return folder
end

-- Vrai si la déco a un modèle (toutes les décos de GameData doivent en avoir un).
function DecoModels.has(decoId: string): boolean
	return builders[decoId] ~= nil
end

return DecoModels
