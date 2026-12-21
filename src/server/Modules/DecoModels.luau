--!strict
-- Modèles 3D des décorations du casino (liste de Nephos du 15/12). Style « blocs » (voxel),
-- comme les props gratuits de la Toolbox que Nephos a montrés : bloc de terre avec de l'herbe,
-- sapin en étages, stand de marché à auvent rayé, caisses en bois, tableau... Tout est refait
-- ici en Parts : aucune image et aucun script importé.
--
-- Repère d'une déco : `at` = le dessus du socle, y vers le haut, -Z vers la ville (l'avant).
-- Les décos ne sont pas solides : on ne reste jamais coincé dedans.
-- Les blocs qui se touchent n'ont jamais deux faces au même endroit qui regardent du même
-- côté (sinon les textures « clignotent ») : les tailles sont décalées de quelques centièmes.

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent:WaitForChild("Build"))

local DecoModels = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

type Ctx = {
	at: CFrame,
	model: Model,
	rng: Random,
}

-- Petite variation de teinte, bloc par bloc : c'est elle qui donne l'aspect « voxel ».
local function shade(ctx: Ctx, color: Color3): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * ctx.rng:NextNumber(0.9, 1.05), 0, 1))
end

-- Un bloc droit : x, z = centre ; y = bas du bloc ; sx, sy, sz = taille.
local function block(
	ctx: Ctx,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3
): Part
	return Build.part({
		Name = "Bloc",
		Size = Vector3.new(sx, sy, sz),
		CFrame = ctx.at * CFrame.new(x, y + sy / 2, z),
		Color = shade(ctx, color),
		CanCollide = false,
	}, ctx.model)
end

-- Un bloc tourné : cf = centre du bloc dans le repère de la déco.
local function blockAt(ctx: Ctx, cf: CFrame, size: Vector3, color: Color3, parent: Instance?): Part
	return Build.part({
		Name = "Bloc",
		Size = size,
		CFrame = ctx.at * cf,
		Color = shade(ctx, color),
		CanCollide = false,
	}, parent or ctx.model)
end

local function neon(p: Part): Part
	p.Material = Enum.Material.Neon
	p.CastShadow = false
	return p
end

local function glass(p: Part, transparency: number): Part
	p.Material = Enum.Material.Glass
	p.Transparency = transparency
	p.Reflectance = 0.2
	return p
end

-- Dessin en pixels (une ligne de texte par rangée, en commençant par le haut) : les pixels
-- voisins de même couleur sont réunis en un seul bloc. cell = taille d'un pixel ;
-- origin = centre du dessin (dans le repère de la déco) ; le dessin est face à -Z.
local function pixelArt(
	ctx: Ctx,
	rows: { string },
	palette: { [string]: Color3 },
	cell: number,
	depth: number,
	origin: CFrame,
	parent: Instance?,
	decorate: ((Part) -> ())?
)
	local width = #rows[1]
	for j, text in rows do
		local i = 1
		while i <= #text do
			local key = string.sub(text, i, i)
			local start = i
			while i <= #text and string.sub(text, i, i) == key do
				i += 1
			end
			local color = palette[key]
			if color then
				local count = i - start
				local x = ((start - 1) + count / 2 - width / 2) * cell
				local y = (#rows / 2 - (j - 0.5)) * cell
				local p = blockAt(
					ctx,
					origin * CFrame.new(x, y, 0),
					Vector3.new(count * cell, cell, depth),
					color,
					parent
				)
				if decorate then
					decorate(p)
				end
			end
		end
	end
end

local builders: { [string]: (ctx: Ctx) -> number } = {}

-- Monde 1 : bloc de terre avec de l'herbe dessus (comme le gros bloc de la capture).
builders.herbe = function(ctx: Ctx): number
	local dirt = rgb(150, 95, 55)
	local grass = rgb(105, 195, 65)
	block(ctx, 0, 0, 0, 3.2, 2.2, 3.2, dirt)
	-- Bosses de terre sur les côtés : le bloc n'est pas tout lisse.
	block(ctx, -1.75, 0.3, 0.5, 0.4, 0.9, 1, dirt)
	block(ctx, 1.75, 0.9, -0.7, 0.4, 0.7, 0.8, dirt)
	block(ctx, 0.6, 0.2, -1.75, 1, 0.7, 0.4, dirt)
	block(ctx, -0.8, 1, 1.75, 0.9, 0.6, 0.4, dirt)
	-- Couche d'herbe qui dépasse un peu, avec des coulures sur les bords.
	block(ctx, 0, 2.2, 0, 3.5, 0.6, 3.5, grass)
	block(ctx, -1, 1.85, -1.8, 1.1, 0.4, 0.3, grass)
	block(ctx, 1.1, 1.9, 1.8, 0.9, 0.35, 0.3, grass)
	block(ctx, 1.8, 1.85, 0.3, 0.3, 0.4, 1.2, grass)
	block(ctx, -1.8, 1.95, -0.6, 0.3, 0.3, 0.8, grass)
	-- Petit buisson, fleurs et caillou sur le dessus.
	block(ctx, -0.8, 2.8, 0.6, 1, 0.8, 1, rgb(70, 160, 60))
	block(ctx, -0.7, 3.6, 0.5, 0.6, 0.5, 0.6, rgb(90, 180, 70))
	for _, flower in
		{
			{ x = 0.9, z = -0.7, color = rgb(255, 80, 90) },
			{ x = 0.3, z = -1.15, color = rgb(255, 220, 60) },
			{ x = 1.15, z = 0.2, color = rgb(255, 255, 255) },
		}
	do
		block(ctx, flower.x, 2.8, flower.z, 0.12, 0.45, 0.12, rgb(70, 150, 60))
		block(ctx, flower.x, 3.25, flower.z, 0.32, 0.32, 0.32, flower.color)
	end
	block(ctx, 1, 2.8, 1, 0.55, 0.35, 0.45, rgb(150, 150, 160))
	return 4.2
end

-- Monde 2 : sapin en étages carrés, avec des pointes aux coins (comme le sapin de la capture).
builders.sapin = function(ctx: Ctx): number
	block(ctx, 0, 0, 0, 0.7, 1.3, 0.7, rgb(120, 80, 45))
	local greens = {
		rgb(40, 115, 60),
		rgb(50, 135, 65),
		rgb(60, 150, 70),
		rgb(75, 165, 80),
		rgb(90, 180, 90),
	}
	local y = 1
	for layer = 1, 5 do
		local width = 3.2 - (layer - 1) * 0.6
		block(ctx, 0, y, 0, width, 0.75, width, greens[layer])
		if width > 1.5 then
			local half = width / 2
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					block(
						ctx,
						sx * (half - 0.1),
						y - 0.2,
						sz * (half - 0.1),
						0.45,
						0.35,
						0.45,
						greens[layer]
					)
				end
			end
		end
		y += 0.75
	end
	block(ctx, 0, y, 0, 0.4, 0.4, 0.4, greens[5])
	return y + 0.8
end

-- Monde 3 : stand de plage à auvent rayé rouge et blanc (comme le stand de la capture).
builders.stand = function(ctx: Ctx): number
	local wood = rgb(195, 135, 75)
	local dark = rgb(140, 90, 50)
	local red = rgb(225, 45, 45)
	local white = rgb(255, 255, 255)
	-- Comptoir et ses planches.
	block(ctx, 0, 0, -0.7, 3.4, 1.2, 1.2, wood)
	block(ctx, 0, 1.2, -0.75, 3.7, 0.2, 1.5, rgb(225, 175, 110))
	for k = -1, 1 do
		block(ctx, k * 1.1, 0.1, -1.33, 0.12, 1, 0.06, dark)
	end
	-- Poteaux : ceux de derrière sont plus hauts (l'auvent penche vers l'avant).
	for _, side in { -1, 1 } do
		block(ctx, side * 1.65, 0, -1.4, 0.25, 2.9, 0.25, dark)
		block(ctx, side * 1.65, 0, 1.4, 0.25, 3.5, 0.25, dark)
	end
	-- Auvent : 8 lattes rouges et blanches, puis des festons sur le devant.
	for i = 0, 7 do
		blockAt(
			ctx,
			CFrame.new(-1.75 + 0.5 * i, 3.25, 0) * CFrame.Angles(math.rad(-12), 0, 0),
			Vector3.new(0.5, 0.15, 3.5),
			if i % 2 == 0 then red else white
		)
		block(ctx, -1.75 + 0.5 * i, 2.6, -1.8, 0.5, 0.3, 0.12, if i % 2 == 0 then red else white)
	end
	-- Fruits et citronnade sur le comptoir.
	block(ctx, -1, 1.4, -0.8, 0.4, 0.4, 0.4, rgb(255, 150, 40))
	block(ctx, -0.45, 1.4, -0.55, 0.35, 0.35, 0.35, rgb(255, 225, 60))
	block(ctx, 0.1, 1.4, -0.9, 0.33, 0.33, 0.33, rgb(120, 210, 80))
	glass(block(ctx, 0.95, 1.4, -0.75, 0.45, 0.65, 0.45, rgb(255, 235, 120)), 0.25)
	return 4
end

-- Monde 4 : cactus en blocs dans un pot en terre cuite.
builders.cactus = function(ctx: Ctx): number
	local green = rgb(80, 170, 80)
	block(ctx, 0, 0, 0, 1.6, 1, 1.6, rgb(205, 110, 70))
	block(ctx, 0, 1, 0, 1.85, 0.3, 1.85, rgb(225, 135, 90))
	block(ctx, 0, 1.3, 0, 1.45, 0.08, 1.45, rgb(90, 60, 40))
	block(ctx, 0, 1.3, 0, 0.8, 2.7, 0.8, green)
	block(ctx, 0, 4, 0, 0.6, 0.3, 0.6, green)
	-- Bras : un morceau qui sort du tronc, puis un morceau qui monte.
	block(ctx, -0.65, 2.2, 0, 0.5, 0.45, 0.45, green)
	block(ctx, -0.95, 2.15, 0, 0.5, 1.2, 0.5, green)
	block(ctx, 0.65, 2.9, 0, 0.5, 0.45, 0.45, green)
	block(ctx, 0.95, 2.85, 0, 0.5, 0.9, 0.5, green)
	for _, spine in
		{
			Vector3.new(0.41, 1.8, -0.2),
			Vector3.new(-0.41, 3.2, 0.1),
			Vector3.new(0.2, 2.5, -0.41),
			Vector3.new(-0.15, 3.6, -0.41),
			Vector3.new(0.1, 1.6, 0.41),
		}
	do
		block(ctx, spine.X, spine.Y, spine.Z, 0.1, 0.1, 0.1, rgb(255, 245, 200))
	end
	block(ctx, 0, 4.3, 0, 0.45, 0.25, 0.45, rgb(255, 110, 170))
	block(ctx, 0, 4.55, 0, 0.2, 0.12, 0.2, rgb(255, 220, 80))
	return 4.9
end

-- Une caisse en bois : corps clair, planches foncées sur les arêtes et une en diagonale.
local function crate(ctx: Ctx, cf: CFrame, size: number)
	local body = rgb(190, 130, 70)
	local edge = rgb(125, 80, 45)
	local half = size / 2
	local bar = 0.22
	blockAt(ctx, cf * CFrame.new(0, half, 0), Vector3.one * (size - 0.1), body)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			blockAt(
				ctx,
				cf * CFrame.new(sx * (half - bar / 2), half, sz * (half - bar / 2)),
				Vector3.new(bar, size, bar),
				edge
			)
		end
	end
	-- Planches du bas et du haut, un tout petit peu en retrait des poteaux des coins.
	for _, y in { bar / 2, size - bar / 2 } do
		for _, s in { -1, 1 } do
			blockAt(
				ctx,
				cf * CFrame.new(0, y, s * (half - 0.11)),
				Vector3.new(size - 0.02, 0.2, 0.2),
				edge
			)
			blockAt(
				ctx,
				cf * CFrame.new(s * (half - 0.11), y, 0),
				Vector3.new(0.2, 0.2, size - 0.02),
				edge
			)
		end
	end
	blockAt(
		ctx,
		cf * CFrame.new(0, half, -half + 0.02) * CFrame.Angles(0, 0, math.rad(45)),
		Vector3.new(size * 1.2, bar, 0.1),
		edge
	)
end

-- Monde 5 : caisses en bois empilées (comme la caisse de la capture).
builders.caisses = function(ctx: Ctx): number
	crate(ctx, CFrame.new(-0.3, 0, 0.3), 2.2)
	crate(ctx, CFrame.new(-0.2, 2.2, 0.35) * CFrame.Angles(0, math.rad(18), 0), 1.4)
	crate(ctx, CFrame.new(1.25, 0, -0.95) * CFrame.Angles(0, math.rad(-12), 0), 1.1)
	return 3.9
end

-- Monde 6 : bonhomme de neige en cubes, avec écharpe et chapeau.
builders.bonhomme = function(ctx: Ctx): number
	local snow = rgb(240, 245, 255)
	local black = rgb(30, 30, 40)
	local red = rgb(220, 40, 50)
	block(ctx, 0, 0, 0, 2.2, 2.1, 2.2, snow)
	block(ctx, 0, 2.1, 0, 1.6, 1.6, 1.6, snow)
	block(ctx, 0, 3.7, 0, 1.25, 1.2, 1.25, snow)
	for _, x in { -0.28, 0.28 } do
		block(ctx, x, 4.45, -0.66, 0.2, 0.2, 0.1, black)
	end
	block(ctx, 0, 4.12, -0.92, 0.22, 0.22, 0.62, rgb(255, 140, 30))
	for _, x in { -0.25, 0, 0.25 } do
		block(ctx, x, if x == 0 then 3.88 else 3.95, -0.66, 0.14, 0.12, 0.08, black)
	end
	for _, y in { 2.5, 3.1 } do
		block(ctx, 0, y, -0.83, 0.26, 0.26, 0.1, black)
	end
	block(ctx, 0, 3.55, 0, 1.75, 0.3, 1.75, red)
	block(ctx, 0.45, 2.85, -0.93, 0.36, 0.8, 0.14, red)
	block(ctx, 0, 4.9, 0, 1.5, 0.15, 1.5, black)
	block(ctx, 0, 5.05, 0, 0.95, 0.85, 0.95, black)
	block(ctx, 0, 5.12, 0, 1, 0.16, 1, red)
	for _, side in { -1, 1 } do
		blockAt(
			ctx,
			CFrame.new(side * 1.25, 3.05, 0) * CFrame.Angles(0, 0, math.rad(side * 25)),
			Vector3.new(1.1, 0.14, 0.14),
			rgb(120, 80, 45)
		)
	end
	return 6.2
end

-- Monde 7 : cristaux de glace en escalier sur un tas de neige, qui brillent.
builders.glacon = function(ctx: Ctx): number
	local snow = rgb(235, 245, 255)
	local ice = rgb(160, 225, 255)
	block(ctx, 0, 0, 0, 3, 0.4, 3, snow)
	block(ctx, -1.1, 0.4, -0.9, 0.7, 0.3, 0.6, snow)
	block(ctx, 1, 0.4, 0.9, 0.6, 0.25, 0.7, snow)
	local first: Part? = nil
	local function crystal(
		x: number,
		z: number,
		width: number,
		height: number,
		tiltX: number,
		tiltZ: number
	)
		local base = CFrame.new(x, 0.35, z)
			* CFrame.Angles(math.rad(tiltX), 0, math.rad(tiltZ))
			* CFrame.Angles(0, math.rad(45), 0)
		local steps = { { width, height }, { width * 0.62, 0.45 }, { width * 0.3, 0.35 } }
		local y = 0
		for _, step in steps do
			local p = glass(
				blockAt(
					ctx,
					base * CFrame.new(0, y + step[2] / 2, 0),
					Vector3.new(step[1], step[2], step[1]),
					ice
				),
				0.15
			)
			first = first or p
			y += step[2]
		end
	end
	crystal(0, 0, 1, 3.2, 0, 0)
	crystal(-0.85, 0.3, 0.7, 2, 8, 18)
	crystal(0.85, -0.25, 0.6, 1.7, -6, -20)
	crystal(0.15, 0.9, 0.5, 1.3, 20, 4)
	if first then
		Build.light(first, rgb(150, 220, 255), 12, 1.2)
		Build.particles(first, rgb(225, 245, 255), {
			Rate = 3,
			Speed = NumberRange.new(0.5, 1.5),
			Lifetime = NumberRange.new(1, 2),
		})
	end
	return 4.6
end

-- Monde 8 : petite mare avec un nénuphar, une grenouille et des roseaux.
builders.mare = function(ctx: Ctx): number
	local stone = rgb(150, 150, 160)
	local green = rgb(95, 195, 75)
	for _, z in { -1.45, 1.45 } do
		block(ctx, -0.85, 0, z, 1.7, 0.5, 0.5, stone)
		block(ctx, 0.85, 0, z, 1.7, 0.45, 0.5, stone)
	end
	for _, x in { -1.45, 1.45 } do
		block(ctx, x, 0, 0, 0.5, 0.55, 2.4, stone)
	end
	glass(block(ctx, 0, 0.05, 0, 2.38, 0.3, 2.38, rgb(70, 150, 230)), 0.15)
	block(ctx, 0.4, 0.35, 0.2, 1, 0.08, 1, rgb(70, 170, 70))
	-- La grenouille, assise sur le nénuphar.
	block(ctx, 0.4, 0.43, 0.25, 0.62, 0.42, 0.62, green)
	block(ctx, 0.4, 0.85, 0.05, 0.5, 0.3, 0.42, green)
	for _, side in { -1, 1 } do
		block(ctx, 0.4 + side * 0.17, 1.12, -0.02, 0.18, 0.18, 0.18, rgb(255, 255, 255))
		block(ctx, 0.4 + side * 0.17, 1.17, -0.12, 0.08, 0.08, 0.04, rgb(20, 20, 25))
		block(ctx, 0.4 + side * 0.36, 0.43, 0.35, 0.16, 0.2, 0.4, green)
	end
	-- Roseaux au fond et une fleur rose sur l'eau.
	for _, reed in { { x = -1, z = 0.95, height = 2 }, { x = -0.7, z = 0.7, height = 1.6 } } do
		block(ctx, reed.x, 0.35, reed.z, 0.12, reed.height, 0.12, rgb(80, 150, 60))
		block(ctx, reed.x, 0.35 + reed.height, reed.z, 0.24, 0.55, 0.24, rgb(120, 75, 40))
	end
	block(ctx, -0.5, 0.35, -0.6, 0.3, 0.18, 0.3, rgb(255, 130, 190))
	return 3.1
end

-- Monde 9 : gros champignon à chapeau en escalier, avec des points blancs qui brillent.
builders.champignon = function(ctx: Ctx): number
	local cap = rgb(235, 60, 100)
	local cream = rgb(245, 235, 215)
	local white = rgb(255, 250, 245)
	local stem = block(ctx, 0, 0, 0, 0.9, 2.2, 0.9, cream)
	block(ctx, 0, 2.2, 0, 3, 0.8, 3, cap)
	block(ctx, 0, 3, 0, 2.1, 0.5, 2.1, cap)
	block(ctx, 0, 3.5, 0, 1.1, 0.3, 1.1, cap)
	for _, dot in
		{
			Vector3.new(1.3, 2.99, 0.4),
			Vector3.new(-1.3, 2.99, -0.5),
			Vector3.new(0.3, 2.99, -1.3),
			Vector3.new(-0.5, 2.99, 1.3),
			Vector3.new(0.8, 3.49, 0.3),
			Vector3.new(-0.3, 3.49, -0.8),
		}
	do
		neon(block(ctx, dot.X, dot.Y, dot.Z, 0.42, 0.06, 0.42, white))
	end
	for _, side in { -1, 1 } do
		neon(block(ctx, side * 0.6, 2.45, -1.52, 0.42, 0.42, 0.06, white))
		neon(block(ctx, side * 1.52, 2.4, side * 0.5, 0.06, 0.42, 0.42, white))
	end
	-- Un petit champignon à côté.
	block(ctx, 1.35, 0, -1.1, 0.3, 0.6, 0.3, cream)
	block(ctx, 1.35, 0.6, -1.1, 0.85, 0.3, 0.85, cap)
	Build.light(stem, rgb(255, 120, 170), 12, 1.2)
	return 4.3
end

-- Monde 10 : amas de cristaux d'améthyste sur un rocher, avec des pointes lumineuses.
builders.amethyste = function(ctx: Ctx): number
	local rock = rgb(95, 80, 110)
	local purple = rgb(170, 90, 230)
	block(ctx, 0, 0, 0, 3, 0.6, 2.6, rock)
	block(ctx, -0.9, 0.6, 0.6, 1, 0.35, 0.9, rock)
	block(ctx, 1, 0.6, -0.5, 0.8, 0.3, 0.9, rock)
	local function crystal(
		x: number,
		z: number,
		width: number,
		height: number,
		tiltX: number,
		tiltZ: number
	): Part
		local base = CFrame.new(x, 0.55, z) * CFrame.Angles(math.rad(tiltX), 0, math.rad(tiltZ))
		local body = blockAt(
			ctx,
			base * CFrame.new(0, height / 2, 0),
			Vector3.new(width, height, width),
			purple
		)
		body.Reflectance = 0.25
		neon(
			blockAt(
				ctx,
				base * CFrame.new(0, height + 0.2, 0),
				Vector3.new(width * 0.55, 0.4, width * 0.55),
				rgb(225, 170, 255)
			)
		)
		return body
	end
	local main = crystal(0, 0, 0.8, 2.6, 0, 6)
	crystal(-0.85, 0.45, 0.6, 1.8, 10, 24)
	crystal(0.9, -0.3, 0.6, 1.6, -8, -22)
	crystal(0.35, 0.85, 0.45, 1.2, 22, -6)
	crystal(-0.45, -0.85, 0.4, 0.9, -22, 10)
	Build.light(main, rgb(190, 120, 255), 12, 1.3)
	Build.particles(main, rgb(230, 190, 255), {
		Rate = 3,
		Speed = NumberRange.new(0.5, 1.5),
		Lifetime = NumberRange.new(1, 2),
	})
	return 3.9
end

-- Monde 11 : deux sucres d'orge en cubes rouges et blancs, et des bonbons.
builders.sucres = function(ctx: Ctx): number
	local red = rgb(225, 40, 60)
	local white = rgb(255, 250, 250)
	local u = 0.42
	local function cane(x0: number, z0: number, direction: number)
		local cells: { Vector2 } = {}
		for y = 0, 8 do
			table.insert(cells, Vector2.new(0, y))
		end
		for _, cell in
			{ Vector2.new(1, 9), Vector2.new(2, 9), Vector2.new(3, 8), Vector2.new(3, 7) }
		do
			table.insert(cells, cell)
		end
		for index, cell in cells do
			block(
				ctx,
				x0 + direction * cell.X * u,
				0.3 + cell.Y * u,
				z0,
				u,
				u,
				u,
				if index % 2 == 0 then red else white
			)
		end
	end
	block(ctx, 0, 0, 0, 3.2, 0.3, 1.8, white)
	cane(-1.2, -0.25, 1)
	cane(1.2, 0.3, -1)
	block(ctx, 0.2, 0.3, -0.6, 0.45, 0.3, 0.45, rgb(90, 200, 255))
	block(ctx, -0.3, 0.3, 0.6, 0.4, 0.3, 0.4, rgb(255, 200, 60))
	block(ctx, 0.7, 0.3, -0.1, 0.35, 0.28, 0.35, rgb(120, 230, 120))
	return 0.3 + 10 * u + 0.5
end

-- Monde 12 : colonne antique cassée, avec du lierre et un morceau tombé.
builders.colonne = function(ctx: Ctx): number
	local stone = rgb(225, 215, 190)
	local dark = rgb(190, 178, 150)
	block(ctx, 0, 0, 0, 2.3, 0.5, 2.3, stone)
	block(ctx, 0, 0.5, 0, 1.85, 0.3, 1.85, stone)
	block(ctx, 0, 0.8, 0, 1.2, 3, 1.2, stone)
	for _, face in
		{ Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0) }
	do
		local size = if face.X ~= 0
			then Vector3.new(0.08, 2.6, 0.2)
			else Vector3.new(0.2, 2.6, 0.08)
		blockAt(ctx, CFrame.new(face.X * 0.618, 2.3, face.Z * 0.618), size, dark)
	end
	block(ctx, 0, 3.8, 0, 1.8, 0.4, 1.8, stone)
	blockAt(
		ctx,
		CFrame.new(-0.3, 4.45, 0.2) * CFrame.Angles(0, 0, math.rad(12)),
		Vector3.new(1, 0.5, 0.8),
		stone
	)
	blockAt(
		ctx,
		CFrame.new(1.3, 0.38, -1.2) * CFrame.Angles(0, math.rad(30), 0),
		Vector3.new(1.2, 0.75, 0.75),
		stone
	)
	for index, y in { 0.9, 1.4, 1.9, 2.3, 2.8, 3.3 } do
		block(
			ctx,
			if index % 2 == 0 then -0.45 else -0.22,
			y,
			-0.66,
			0.32,
			0.32,
			0.14,
			rgb(80, 165, 70)
		)
	end
	return 5.2
end

-- Monde 13 : rocher de magma avec des fissures de lave qui brillent et du feu dessus.
builders.magma = function(ctx: Ctx): number
	local rock = rgb(60, 45, 45)
	local glow = rgb(255, 120, 30)
	block(ctx, 0, 0, 0, 2.6, 1.6, 2.4, rock)
	block(ctx, 0.1, 1.6, 0.1, 1.8, 0.8, 1.6, rock)
	block(ctx, -1.2, 0, 0.8, 0.8, 1, 0.9, rock)
	block(ctx, 1.25, 0, -0.9, 0.7, 0.7, 0.7, rock)
	neon(block(ctx, -0.5, 0.25, -1.24, 0.14, 1.2, 0.1, glow))
	neon(block(ctx, -0.1, 0.95, -1.24, 0.9, 0.14, 0.1, glow))
	neon(block(ctx, 0.5, 0.3, -1.24, 0.14, 0.7, 0.1, glow))
	neon(block(ctx, 1.32, 0.4, 0.3, 0.1, 0.14, 1, glow))
	neon(block(ctx, 0.1, 2.38, 0.1, 1.2, 0.06, 0.14, glow))
	neon(block(ctx, 0.4, 2.38, -0.2, 0.14, 0.06, 0.9, glow))
	neon(block(ctx, 0.9, 0, -1.65, 0.9, 0.08, 0.6, rgb(255, 90, 20)))
	local top = block(ctx, 0.1, 2.4, 0.1, 0.5, 0.2, 0.5, rock)
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 6
	fire.Color = rgb(255, 110, 30)
	fire.SecondaryColor = rgb(255, 210, 80)
	fire.Parent = top
	Build.light(top, rgb(255, 120, 40), 14, 1.5)
	return 4.4
end

-- Monde 14 : lampe à lave (des bulles de lave montent et descendent dans le verre).
builders.lampelave = function(ctx: Ctx): number
	local metal = rgb(210, 210, 225)
	block(ctx, 0, 0, 0, 1.5, 0.7, 1.5, metal)
	block(ctx, 0, 0.7, 0, 1.15, 0.35, 1.15, metal)
	local body = glass(block(ctx, 0, 1.05, 0, 1.2, 2.6, 1.2, rgb(255, 150, 70)), 0.45)
	block(ctx, 0, 3.65, 0, 0.95, 0.5, 0.95, metal)
	block(ctx, 0, 4.15, 0, 0.55, 0.3, 0.55, metal)
	for index, blob in { { y = 1.5, size = 0.5 }, { y = 2.3, size = 0.38 }, { y = 3, size = 0.42 } } do
		local part = neon(
			block(
				ctx,
				(index - 2) * 0.2,
				blob.y,
				(index % 2) * 0.15 - 0.05,
				blob.size,
				blob.size,
				blob.size,
				rgb(255, 80, 40)
			)
		)
		Build.float(part, 0.35)
	end
	Build.light(body, rgb(255, 110, 50), 12, 1.4)
	return 4.8
end

-- Monde 15 : étoile en pixels dorés sur une colonne de marbre, qui tourne sur elle-même.
builders.etoile = function(ctx: Ctx): number
	local marble = rgb(245, 240, 235)
	block(ctx, 0, 0, 0, 1.5, 0.4, 1.5, marble)
	block(ctx, 0, 0.4, 0, 0.9, 2.2, 0.9, marble)
	block(ctx, 0, 2.6, 0, 1.3, 0.3, 1.3, marble)
	local star = Instance.new("Model")
	star.Name = "Etoile"
	local rows = {
		"....#....",
		"....#....",
		"...###...",
		"#########",
		".#######.",
		"..#####..",
		"..##.##..",
		".##...##.",
		".#.....#.",
	}
	local cell = 0.36
	local centerY = 2.9 + #rows * cell / 2 + 0.25
	pixelArt(
		ctx,
		rows,
		{ ["#"] = rgb(255, 215, 50) },
		cell,
		0.4,
		CFrame.new(0, centerY, 0),
		star,
		function(p: Part)
			p.Reflectance = 0.25
		end
	)
	local hub = Build.part({
		Name = "Centre",
		Size = Vector3.one * 0.2,
		CFrame = ctx.at * CFrame.new(0, centerY, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	}, star)
	star.PrimaryPart = hub
	star.Parent = ctx.model
	Build.spin(star, 0.8)
	Build.light(hub, rgb(255, 220, 90), 14, 1.4)
	return centerY + #rows * cell / 2 + 0.4
end

-- Monde 16 : petit arbre de la jungle au feuillage en blocs (comme le petit arbre de la
-- capture), avec des fruits.
builders.palmier = function(ctx: Ctx): number
	local bark = rgb(130, 90, 55)
	local leaf = rgb(60, 160, 60)
	local light = rgb(95, 190, 80)
	block(ctx, 0, 0, 0, 0.55, 1.6, 0.55, bark)
	block(ctx, 0.18, 1.6, 0, 0.5, 1.65, 0.5, bark)
	block(ctx, 0.2, 3.2, 0, 2.6, 0.9, 2.6, leaf)
	block(ctx, 0.35, 4.1, -0.15, 1.7, 0.8, 1.7, light)
	block(ctx, 0.3, 4.9, -0.05, 0.8, 0.4, 0.8, light)
	for _, spot in
		{
			Vector2.new(-1.25, 0.5),
			Vector2.new(1.6, -0.6),
			Vector2.new(0.6, 1.45),
			Vector2.new(-0.4, -1.45),
		}
	do
		block(ctx, spot.X, 2.75, spot.Y, 0.55, 0.5, 0.55, leaf)
	end
	for _, spot in { Vector2.new(-0.3, -0.55), Vector2.new(0.65, 0.45), Vector2.new(0.55, -0.6) } do
		block(ctx, spot.X, 2.85, spot.Y, 0.36, 0.36, 0.36, rgb(255, 170, 40))
	end
	return 5.7
end

-- Monde 17 : coquillage ouvert avec une perle qui brille.
builders.perle = function(ctx: Ctx): number
	local shell = rgb(255, 170, 190)
	local ridge = rgb(240, 140, 165)
	block(ctx, 0, 0, 0, 3, 0.3, 2.8, rgb(240, 220, 170))
	block(ctx, 0, 0.3, 0, 2.4, 0.5, 2, shell)
	-- Coquille du haut, ouverte : la charnière est à l'arrière.
	local hinge = CFrame.new(0, 0.8, 1) * CFrame.Angles(math.rad(55), 0, 0)
	blockAt(ctx, hinge * CFrame.new(0, 0.2, -1), Vector3.new(2.4, 0.4, 2), shell)
	for _, x in { -0.7, 0, 0.7 } do
		blockAt(ctx, hinge * CFrame.new(x, 0.42, -1), Vector3.new(0.2, 0.06, 1.8), ridge)
	end
	local pearl = Build.part({
		Name = "Perle",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.95,
		CFrame = ctx.at * CFrame.new(0, 1.26, -0.1),
		Color = rgb(250, 250, 255),
		Reflectance = 0.45,
		CanCollide = false,
	}, ctx.model)
	Build.light(pearl, rgb(255, 240, 255), 10, 1)
	Build.particles(pearl, rgb(255, 255, 255), {
		Rate = 2,
		Speed = NumberRange.new(0.3, 0.8),
		Lifetime = NumberRange.new(1, 1.5),
	})
	return 3.4
end

-- Monde 18 : arc-en-ciel en pixels, posé sur deux nuages.
builders.arcenciel = function(ctx: Ctx): number
	local colors = {
		rgb(240, 60, 60),
		rgb(255, 150, 40),
		rgb(255, 225, 50),
		rgb(80, 200, 90),
		rgb(70, 150, 255),
	}
	local cell = 0.36
	local outer = 6.5 * cell -- 13 pixels de large
	local baseY = 0.3
	for row = 0, 6 do
		local y = (row + 0.5) * cell
		local bands: { number } = {}
		for i = 0, 12 do
			local x = -outer + (i + 0.5) * cell
			local band = math.floor((outer - math.sqrt(x * x + y * y)) / cell)
			bands[i + 1] = if band >= 0 and band < #colors then band else -1
		end
		local i = 1
		while i <= #bands do
			local band = bands[i]
			local start = i
			while i <= #bands and bands[i] == band do
				i += 1
			end
			if band >= 0 then
				local count = i - start
				block(
					ctx,
					-outer + ((start - 1) + count / 2) * cell,
					baseY + row * cell,
					0,
					count * cell,
					cell,
					0.5,
					colors[band + 1]
				)
			end
		end
	end
	local white = rgb(255, 255, 255)
	for _, side in { -1, 1 } do
		block(ctx, side * 1.95, 0, 0, 1, 0.55, 0.9, white)
		block(ctx, side * 1.65, 0.3, -0.15, 0.7, 0.5, 0.7, white)
		block(ctx, side * 2.25, 0.25, 0.2, 0.6, 0.45, 0.6, white)
	end
	return baseY + 7 * cell + 0.5
end

-- Monde 19 : tableau à cadre néon sur un chevalet (comme le tableau de la capture), avec un
-- paysage en pixels : ciel, nuage, soleil et bloc d'herbe.
builders.tableau = function(ctx: Ctx): number
	local wood = rgb(130, 85, 50)
	for _, side in { -1, 1 } do
		blockAt(
			ctx,
			CFrame.new(side * 0.85, 1.65, -0.1)
				* CFrame.Angles(math.rad(10), 0, math.rad(side * -6)),
			Vector3.new(0.2, 3.4, 0.2),
			wood
		)
	end
	blockAt(
		ctx,
		CFrame.new(0, 1.5, 0.75) * CFrame.Angles(math.rad(-22), 0, 0),
		Vector3.new(0.2, 3.1, 0.2),
		wood
	)
	block(ctx, 0, 1.12, -0.32, 2.3, 0.15, 0.4, wood)
	local picture = CFrame.new(0, 2.25, -0.2) * CFrame.Angles(math.rad(10), 0, 0)
	local width, height = 2.4, 1.8
	local frame = rgb(0, 235, 235)
	for _, bar in
		{
			{ x = 0, y = height / 2 + 0.1, sx = width + 0.4, sy = 0.2 },
			{ x = 0, y = -height / 2 - 0.1, sx = width + 0.4, sy = 0.2 },
			{ x = -width / 2 - 0.1, y = 0, sx = 0.2, sy = height },
			{ x = width / 2 + 0.1, y = 0, sx = 0.2, sy = height },
		}
	do
		local p = neon(
			blockAt(
				ctx,
				picture * CFrame.new(bar.x, bar.y, 0),
				Vector3.new(bar.sx, bar.sy, 0.2),
				frame
			)
		)
		if bar.y > 0 and bar.x == 0 then
			Build.light(p, frame, 10, 1)
		end
	end
	blockAt(ctx, picture * CFrame.new(0, 0, 0.1), Vector3.new(width, height, 0.1), rgb(40, 40, 50))
	pixelArt(ctx, {
		"ssssssyy",
		"scccssyy",
		"cccccsss",
		"sssggggs",
		"sssdddds",
		"gggddddg",
	}, {
		s = rgb(110, 190, 255),
		c = rgb(255, 255, 255),
		y = rgb(255, 220, 60),
		g = rgb(100, 195, 70),
		d = rgb(150, 95, 55),
	}, 0.3, 0.1, picture)
	return 3.8
end

-- Monde 20 : petite planète en blocs avec son anneau doré et sa lune, qui tourne.
builders.planete = function(ctx: Ctx): number
	block(ctx, 0, 0, 0, 1.4, 0.3, 1.4, rgb(40, 30, 70))
	neon(block(ctx, 0, 0.3, 0, 0.9, 0.08, 0.9, rgb(170, 120, 255)))
	for _, spot in
		{ Vector3.new(-1.4, 2.2, 0.3), Vector3.new(1.5, 3.6, -0.4), Vector3.new(-0.9, 4.4, -0.6) }
	do
		neon(block(ctx, spot.X, spot.Y, spot.Z, 0.18, 0.18, 0.18, rgb(255, 240, 150)))
	end
	local planet = Instance.new("Model")
	planet.Name = "Planete"
	local center = 2.8
	local purple = rgb(130, 90, 240)
	local lighter = rgb(155, 115, 250)
	-- Une boule en blocs : un cube et trois pavés en croix.
	local core = blockAt(ctx, CFrame.new(0, center, 0), Vector3.one * 1.6, purple, planet)
	blockAt(ctx, CFrame.new(0, center, 0), Vector3.new(2.1, 1.1, 1.1), lighter, planet)
	blockAt(ctx, CFrame.new(0, center, 0), Vector3.new(1.1, 2.1, 1.1), purple, planet)
	blockAt(ctx, CFrame.new(0, center, 0), Vector3.new(1.1, 1.1, 2.1), lighter, planet)
	local tilt = CFrame.new(0, center, 0) * CFrame.Angles(0, 0, math.rad(20))
	for k = 0, 7 do
		blockAt(
			ctx,
			tilt * CFrame.Angles(0, k / 8 * math.pi * 2, 0) * CFrame.new(0, 0, -1.65),
			Vector3.new(1.35, 0.14, 0.32),
			rgb(255, 210, 90),
			planet
		)
	end
	blockAt(ctx, CFrame.new(1.9, center + 0.7, 0), Vector3.one * 0.45, rgb(200, 200, 215), planet)
	planet.PrimaryPart = core
	planet.Parent = ctx.model
	Build.spin(planet, 0.5)
	Build.light(core, rgb(160, 110, 255), 12, 1.3)
	return 4.8
end

-- Jardin VIP : fontaine de marbre posée sur des nuages, avec un jet d'eau.
builders.fontaine = function(ctx: Ctx): number
	local marble = rgb(250, 248, 240)
	local gold = rgb(255, 205, 60)
	block(ctx, 0, 0, 0, 3.3, 0.25, 3.3, marble)
	for _, z in { -1.45, 1.45 } do
		block(ctx, 0, 0.25, z, 3.3, 0.65, 0.4, marble)
	end
	for _, x in { -1.45, 1.45 } do
		block(ctx, x, 0.25, 0, 0.4, 0.7, 2.5, marble)
	end
	glass(block(ctx, 0, 0.25, 0, 2.46, 0.5, 2.46, rgb(120, 200, 255)), 0.25)
	block(ctx, 0, 0.25, 0, 0.6, 1.5, 0.6, marble)
	block(ctx, 0, 1.75, 0, 1.5, 0.3, 1.5, marble)
	glass(block(ctx, 0, 2.05, 0, 1.2, 0.06, 1.2, rgb(120, 200, 255)), 0.2)
	local spout = block(ctx, 0, 2.05, 0, 0.45, 0.55, 0.45, gold)
	spout.Reflectance = 0.25
	Build.particles(spout, rgb(180, 230, 255), {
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
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			block(ctx, sx * 1.55, 0, sz * 1.55, 0.7, 0.5, 0.7, rgb(255, 255, 255))
			block(ctx, sx * 1.45, 0.95, sz * 1.45, 0.3, 0.3, 0.3, gold)
		end
	end
	return 3.6
end

-- Déco admin (demande de Nephos du 19/12) : le « coup brillant » des échecs, un rond
-- turquoise avec « !! » en blanc, qui tourne et brille, sur un socle noir et or. Fait en
-- Parts (aucune image). Seulement via la fenêtre Admin.
builders.coupe = function(ctx: Ctx): number
	local teal = rgb(30, 185, 170)
	local white = rgb(255, 255, 255)
	local goldColor = rgb(255, 205, 50)
	-- Socle noir à deux marches, liseré doré.
	block(ctx, 0, 0, 0, 2.6, 0.4, 2.6, rgb(35, 30, 40))
	block(ctx, 0, 0.4, 0, 2, 0.5, 2, rgb(50, 45, 55))
	local rim = block(ctx, 0, 0.9, 0, 2.1, 0.12, 2.1, goldColor)
	rim.Material = Enum.Material.Metal
	rim.Reflectance = 0.4
	block(ctx, 0, 1.02, 0, 0.4, 0.9, 0.4, goldColor).Reflectance = 0.3

	-- Le badge, dans son propre modèle pour tourner.
	local badge = Instance.new("Model")
	badge.Name = "Brillant"
	local centerY = 3.3
	local function piece(cf: CFrame, size: Vector3, color: Color3, shape: Enum.PartType?): Part
		local p = Build.part({
			Name = "Bloc",
			Size = size,
			CFrame = ctx.at * CFrame.new(0, centerY, 0) * cf,
			Color = color,
			CanCollide = false,
		}, badge)
		if shape then
			p.Shape = shape
		end
		p.CastShadow = false
		return p
	end
	-- Rond blanc (le bord) puis rond turquoise un peu plus petit, face à l'avant.
	local disc = CFrame.Angles(0, math.rad(90), 0)
	local edge = piece(disc, Vector3.new(0.45, 3.6, 3.6), white, Enum.PartType.Cylinder)
	edge.Reflectance = 0.1
	local face = piece(disc, Vector3.new(0.55, 3.2, 3.2), teal, Enum.PartType.Cylinder)
	face.Material = Enum.Material.Neon
	-- « !! » : deux barres et deux points blancs, visibles des deux côtés.
	for _, x in { -0.45, 0.45 } do
		piece(CFrame.new(x, 0.35, 0), Vector3.new(0.38, 1.25, 0.7), white)
		piece(CFrame.new(x, -0.72, 0), Vector3.new(0.38, 0.38, 0.7), white)
	end
	badge.PrimaryPart = face
	badge.Parent = ctx.model
	Build.spin(badge, 0.6)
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
	return 5.4
end

-- Fabrique la déco `decoId` posée en `at` (le dessus de son socle). Renvoie le modèle et sa
-- hauteur (pour placer son nom au-dessus), ou nil si la déco n'existe pas.
-- seed : toujours le même pour une même place, pour que les teintes ne changent pas.
function DecoModels.build(
	decoId: string,
	at: CFrame,
	parent: Instance,
	seed: number
): (Model?, number)
	local builder = builders[decoId]
	if not builder then
		return nil, 0
	end
	local model = Instance.new("Model")
	model.Name = decoId
	local ctx: Ctx = { at = at, model = model, rng = Random.new(seed) }
	local height = builder(ctx)
	model.Parent = parent
	return model, height
end

-- Un exemplaire de chaque déco, pour les images 3D de la fenêtre « My Base ». Sans lumière, ni
-- feu, ni particule, ni animation : ils ne servent qu'à être copiés dans les cartes.
function DecoModels.previews(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "DecoPreviews"
	for decoId in builders do
		local model = DecoModels.build(decoId, CFrame.identity, folder, 1)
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
