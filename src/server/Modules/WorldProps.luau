--!strict
-- Décors des mondes en blocs (style « voxel », comme les props gratuits de la capture de
-- Nephos du 15/12 : bloc d'herbe, sapin en blocs, petit arbre, champignons...). Tout est fait
-- en Parts, rien n'est copié.
--
-- Liste de Nephos du 15/12 : « Lave mieux », « L'île des bonbons à fix », « Champi pas cool »,
-- « Eau doit être plate, bug coli », « Mieux les déco », « Entrée à refaire ».

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent:WaitForChild("Build"))
local TexturePack =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TexturePack"))

local WorldProps = {}

local random = Random.new(2024)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Variation de luminosité de chaque bloc (comme les props en blocs : jamais tout pareil).
local function shade(color: Color3): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * random:NextNumber(0.9, 1.05), 0, 1))
end

local function model(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.Parent = parent
	return m
end

-- Un bloc. cf = centre du bloc.
local function box(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	collide: boolean?,
	material: Enum.Material?
): Part
	return Build.part({
		Size = size,
		CFrame = cf,
		Color = shade(color),
		Material = material or Enum.Material.SmoothPlastic,
		CanCollide = collide == true,
	}, parent)
end

-- Un bloc au style « Stud pack V1 » : plastique avec une texture du pack (variant).
local function stud(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	variant: string,
	collide: boolean?
): Part
	local p = Build.part({
		Size = size,
		CFrame = cf,
		Color = color,
		CanCollide = collide == true,
	}, parent)
	TexturePack.stud(p, variant)
	return p
end

local function neon(part: Part): Part
	part.Material = Enum.Material.Neon
	return part
end

------------------------------------------------------------------------
-- Eau plate (remplace l'eau du terrain : elle n'était pas plate et on restait coincé dedans)
------------------------------------------------------------------------

-- Surface d'eau plate et solide (on marche dessus), un peu transparente, avec une couche plus
-- foncée en dessous pour donner de la profondeur. center = milieu de la surface.
function WorldProps.flatWater(
	center: Vector3,
	diameter: number,
	parent: Instance,
	color: Color3?
): Part
	local water = color or rgb(60, 180, 240)
	local deep = Build.cylinder(
		center - Vector3.new(0, 1.2, 0),
		0.4,
		diameter - 1,
		water:Lerp(rgb(10, 40, 90), 0.45),
		parent
	)
	deep.CanCollide = false
	deep.CastShadow = false
	local surface = Build.cylinder(center, 0.4, diameter, water, parent)
	surface.Name = "Eau"
	surface.Material = Enum.Material.Glass
	surface.Transparency = 0.25
	surface.Reflectance = 0.15
	surface.CastShadow = false
	surface.CanCollide = true
	return surface
end

------------------------------------------------------------------------
-- Prairie, forêt : sapin et arbres en blocs, bloc d'herbe
------------------------------------------------------------------------

-- Sapin en étages carrés, tournés d'un étage à l'autre.
function WorldProps.blockPine(position: Vector3, parent: Instance)
	-- Style « Stud pack V1 » (demande de Nephos du 15/12) : tronc en terre « Universal »,
	-- 6 étages de feuillage à picots (« Studs ») qui rétrécissent, chacun un peu tourné.
	local m = model("SapinBlocs", parent)
	local scale = random:NextNumber(0.55, 0.85)
	stud(
		m,
		CFrame.new(position + Vector3.new(0, 1.5 * scale, 0)),
		Vector3.new(2, 3, 2) * scale,
		rgb(152, 76, 0),
		"Universal",
		true
	)
	stud(
		m,
		CFrame.new(position + Vector3.new(0, 10 * scale, 0)),
		Vector3.new(1.5, 20, 1.5) * scale,
		rgb(177, 95, 51),
		"Universal",
		true
	)
	local y = 6 * scale
	for tier = 0, 5 do
		local width = (8 - tier) * scale
		local height = (if tier < 3 then 4 else 2) * scale
		for block = 0, 1 do
			local color = if (tier + block) % 2 == 0 then rgb(97, 149, 0) else rgb(90, 135, 0)
			stud(
				m,
				CFrame.new(position + Vector3.new(0, y + height / 2 + block * 0.4 * scale, 0))
					* CFrame.Angles(
						math.rad(random:NextNumber(-8, 8)),
						math.rad(random:NextNumber(5, 20) + block * 40),
						math.rad(random:NextNumber(-8, 8))
					),
				Vector3.new(width, height * 0.8, width * 0.9),
				color,
				"Studs",
				tier == 0 and block == 0
			)
		end
		y += height * 0.85
	end
end

-- Petit arbre du pack : tronc à picots, feuillage en blocs « Universal » un peu penché.
function WorldProps.blockTree(position: Vector3, parent: Instance)
	local m = model("ArbreBlocs", parent)
	local scale = random:NextNumber(0.8, 1.1)
	local height = 11 * scale
	stud(
		m,
		CFrame.new(position + Vector3.new(0, height / 2, 0)),
		Vector3.new(1.2, height, 1.2) * scale,
		rgb(177, 95, 51),
		"Studs",
		true
	)
	local top = CFrame.new(position + Vector3.new(0, height + 2 * scale, 0))
		* CFrame.Angles(math.rad(random:NextNumber(-10, 10)), math.rad(random:NextNumber(0, 90)), 0)
	stud(m, top, Vector3.new(7, 7, 6.75) * scale, rgb(87, 149, 6), "Universal")
	for i = 1, 5 do
		local size = random:NextNumber(3, 5) * scale
		stud(
			m,
			top
				* CFrame.new(
					random:NextNumber(-3.5, 3.5) * scale,
					random:NextNumber(-2.5, 3.5) * scale,
					random:NextNumber(-3.4, 3.4) * scale
				)
				-- Chaque cube est un peu tourné : deux faces ne sont jamais au même niveau.
				* CFrame.Angles(math.rad((i - 3.5) * 0.8), math.rad((i - 3.5) * 2), 0),
			Vector3.one * size,
			rgb(73, 125, 5),
			"Universal"
		)
	end
end

-- Gros bloc de terre du pack : cœur en terre, plaques qui dépassent un peu, herbe à picots
-- qui déborde sur le dessus et touffes plus claires qui coulent sur les bords.
function WorldProps.grassBlock(position: Vector3, parent: Instance)
	local m = model("BlocHerbe", parent)
	local w = random:NextNumber(7, 11)
	local d = w * random:NextNumber(0.75, 0.95)
	local h = random:NextNumber(6, 9)
	stud(
		m,
		CFrame.new(position + Vector3.new(0, h / 2 - 0.3, 0)),
		Vector3.new(w, h, d),
		rgb(159, 83, 46),
		"Universal",
		true
	)
	local dirtShades = { rgb(147, 77, 42), rgb(177, 95, 51), rgb(173, 91, 50) }
	for i = 1, 6 do
		local side = CFrame.Angles(0, math.rad(90 * (i % 4)), 0)
		local half = if i % 2 == 0 then d / 2 else w / 2
		local along = if i % 2 == 0 then w else d
		stud(
			m,
			CFrame.new(position)
				* side
				* CFrame.new(
					random:NextNumber(-along / 3, along / 3),
					random:NextNumber(1, h - 2),
					-- Deux plaques du même côté : jamais au même niveau.
					half + random:NextNumber(0.1, 0.28) + (if i > 4 then 0.22 else 0)
				),
			Vector3.new(random:NextNumber(2, 4), random:NextNumber(1.5, 3), 1),
			dirtShades[random:NextInteger(1, #dirtShades)],
			"Universal"
		)
	end
	stud(
		m,
		CFrame.new(position + Vector3.new(0, h + 0.3, 0)),
		Vector3.new(w + 0.8, 1.4, d + 0.8),
		rgb(78, 117, 0),
		"Studs",
		true
	)
	for i = 1, 4 do
		local side = CFrame.Angles(0, math.rad(90 * i), 0)
		local half = if i % 2 == 0 then d / 2 else w / 2
		local along = if i % 2 == 0 then w else d
		for k = 1, 2 do
			local drip = random:NextNumber(1, 2.5)
			stud(m, CFrame.new(position) * side * CFrame.new(
				random:NextNumber(-along / 2.5, along / 2.5),
				h - drip / 2 - k * 0.04,
				half + 0.41 + k * 0.04 -- l'une passe devant l'autre
			), Vector3.new(random:NextNumber(1.2, 2.4), drip, 0.6), rgb(97, 149, 0), "Studs")
		end
	end
end

-- Buisson du pack : quelques blocs à picots, plus clairs sur le dessus.
function WorldProps.studBush(position: Vector3, parent: Instance)
	local m = model("BuissonBlocs", parent)
	for i = 1, random:NextInteger(3, 5) do
		local size = random:NextNumber(2.5, 4.5)
		stud(
			m,
			CFrame.new(
				position
					+ Vector3.new(
						random:NextNumber(-2, 2),
						size / 2 + (if i > 3 then 1.5 else 0),
						random:NextNumber(-2, 2)
					)
			) * CFrame.Angles(0, math.rad(random:NextNumber(0, 90)), 0),
			Vector3.one * size,
			if i > 3 then rgb(97, 149, 0) else rgb(73, 125, 5),
			"Studs"
		)
	end
end

-- Rocher du pack : blocs gris « Universal ».
-- Couleur du sol du monde en construction (posée par WorldSystem) : les rochers en prennent
-- un peu (contrôle du 20/12 : des cubes bleu marine sur le sable et l'herbe).
WorldProps.rockTint = nil :: Color3?

function WorldProps.studRock(position: Vector3, parent: Instance)
	local m = model("RocherBlocs", parent)
	local tint = WorldProps.rockTint
	local dark = if tint then rgb(105, 108, 122):Lerp(tint, 0.4) else rgb(105, 108, 122)
	local light = if tint then rgb(123, 127, 143):Lerp(tint, 0.4) else rgb(123, 127, 143)
	local size = random:NextNumber(3, 6)
	stud(
		m,
		CFrame.new(position + Vector3.new(0, size / 2 - 0.4, 0))
			* CFrame.Angles(0, math.rad(random:NextNumber(0, 90)), 0),
		Vector3.new(size * 1.2, size, size),
		dark,
		"Universal",
		true
	)
	stud(
		m,
		CFrame.new(position + Vector3.new(size * 0.5, size * 0.3, 0))
			* CFrame.Angles(0, math.rad(random:NextNumber(0, 90)), 0),
		Vector3.one * size * 0.55,
		light,
		"Universal",
		true
	)
end

-- Caillou du pack : un bloc gris « Universal » un peu tourné (remplace les boules lisses,
-- demande de Nephos du 16/12 : « des cailloux normaux partout, au moins les texturer »).
function WorldProps.pebble(position: Vector3, size: number, color: Color3, parent: Instance): Part
	return stud(
		parent,
		CFrame.new(position)
			* CFrame.Angles(
				math.rad(random:NextNumber(-12, 12)),
				math.rad(random:NextNumber(0, 90)),
				math.rad(random:NextNumber(-12, 12))
			),
		Vector3.new(size * 1.2, size * 0.7, size),
		color,
		"Universal",
		true
	)
end

-- Fleur en blocs : tige, feuille, fleur en cube tournée et cœur jaune (avant : 4 boules
-- autour d'un cœur, qui faisaient des « étoiles » partout).
function WorldProps.blockFlower(position: Vector3, color: Color3, parent: Instance, scale: number?)
	local s = scale or 1
	local m = parent
	local height = random:NextNumber(1.6, 2.4) * s
	local turn = CFrame.Angles(0, math.rad(random:NextNumber(0, 90)), 0)
	stud(
		m,
		CFrame.new(position + Vector3.new(0, height / 2, 0)),
		Vector3.new(0.3, height, 0.3) * Vector3.new(s, 1, s),
		rgb(85, 170, 60),
		"StudsSmall"
	)
	stud(
		m,
		CFrame.new(position + Vector3.new(0, height * 0.45, 0)) * turn * CFrame.new(0.45 * s, 0, 0),
		Vector3.new(0.7, 0.2, 0.4) * s,
		rgb(105, 190, 70),
		"StudsSmall"
	)
	stud(
		m,
		CFrame.new(position + Vector3.new(0, height + 0.35 * s, 0)) * turn,
		Vector3.new(1.2, 0.6, 1.2) * s,
		color,
		"StudsSmall"
	)
	stud(
		m,
		CFrame.new(position + Vector3.new(0, height + 0.7 * s, 0)) * turn,
		Vector3.new(0.5, 0.25, 0.5) * s,
		rgb(255, 220, 60),
		"StudsSmall"
	)
end

------------------------------------------------------------------------
-- Vallée des champignons
------------------------------------------------------------------------

local MUSHROOM_CAPS = {
	{ cap = rgb(235, 60, 75), spots = rgb(255, 255, 255) },
	{ cap = rgb(160, 90, 240), spots = rgb(140, 255, 230) },
	{ cap = rgb(60, 150, 255), spots = rgb(255, 240, 120) },
	{ cap = rgb(255, 140, 40), spots = rgb(255, 250, 220) },
	{ cap = rgb(255, 110, 200), spots = rgb(255, 255, 255) },
}

-- Champignon en blocs : pied crème, chapeau en marches, pois. scale = taille.
-- Un sur trois brille la nuit (pois en néon et lumière).
local function voxelMushroom(position: Vector3, parent: Instance, scale: number, glow: boolean)
	local m = model("ChampignonBlocs", parent)
	local style = MUSHROOM_CAPS[random:NextInteger(1, #MUSHROOM_CAPS)]
	local stemHeight = 5 * scale
	local stemWidth = 1.8 * scale
	box(
		m,
		CFrame.new(position + Vector3.new(0, stemHeight / 2, 0)),
		Vector3.new(stemWidth, stemHeight, stemWidth),
		rgb(250, 235, 210),
		true
	)
	-- Anneau sous le chapeau.
	box(
		m,
		CFrame.new(position + Vector3.new(0, stemHeight * 0.7, 0)),
		Vector3.new(stemWidth * 1.35, 0.5 * scale, stemWidth * 1.35),
		rgb(255, 245, 230)
	)
	local y = stemHeight
	local widths = { 7.5, 6, 4 }
	local top = 0
	for i, width in widths do
		local w = width * scale
		local h = (if i == 1 then 1.4 else 1.1) * scale
		box(
			m,
			CFrame.new(position + Vector3.new(0, y + h / 2, 0)),
			Vector3.new(w, h, w),
			style.cap:Lerp(rgb(255, 255, 255), (i - 1) * 0.06),
			i == 1
		)
		y += h
		top = y
	end
	-- Dessous du chapeau (lamelles plus claires).
	box(
		m,
		CFrame.new(position + Vector3.new(0, stemHeight + 0.05, 0)),
		Vector3.new(6.6 * scale, 0.12, 6.6 * scale),
		style.cap:Lerp(rgb(255, 240, 220), 0.6)
	)
	-- Pois sur le dessus et sur les côtés du premier étage.
	local spots: { Part } = {}
	for i = 1, 4 do
		local s = random:NextNumber(0.9, 1.4) * scale
		table.insert(
			spots,
			box(
				m,
				CFrame.new(position + Vector3.new(
					random:NextNumber(-1.2, 1.2) * scale,
					top + 0.05 + i * 0.025, -- chacun sa hauteur : ils peuvent se croiser
					random:NextNumber(-1.2, 1.2) * scale
				)),
				Vector3.new(s, 0.2, s),
				style.spots
			)
		)
	end
	for i = 1, 4 do
		local side = CFrame.Angles(0, math.rad(90 * i), 0)
		table.insert(
			spots,
			box(
				m,
				CFrame.new(position + Vector3.new(0, stemHeight + 0.7 * scale, 0))
					* side
					* CFrame.new(random:NextNumber(-2, 2) * scale, 0, 3.75 * scale + 0.08),
				Vector3.new(1.1 * scale, 0.8 * scale, 0.2),
				style.spots
			)
		)
	end
	if glow then
		for _, spot in spots do
			neon(spot)
		end
		Build.light(spots[1], style.spots, 10 * scale, 0.8)
	end
end

function WorldProps.mushroom(position: Vector3, parent: Instance)
	voxelMushroom(position, parent, random:NextNumber(1, 1.5), random:NextNumber() < 0.35)
end

-- Petit groupe de 3 champignons.
function WorldProps.mushroomCluster(position: Vector3, parent: Instance)
	for i = 1, 3 do
		local angle = i / 3 * math.pi * 2 + random:NextNumber(-0.4, 0.4)
		voxelMushroom(
			position + Vector3.new(math.cos(angle) * 2.2, 0, math.sin(angle) * 2.2),
			parent,
			random:NextNumber(0.35, 0.55),
			random:NextNumber() < 0.5
		)
	end
end

-- Champignon géant (monument de la Vallée des champignons) : une maison champignon avec une
-- porte, des fenêtres rondes qui brillent et des spores qui tombent.
function WorldProps.giantMushroom(position: Vector3, parent: Instance, scale: number)
	local m = model("ChampignonGeant", parent)
	voxelMushroom(position, m, scale, true)
	local stemHalf = 0.9 * scale
	-- Porte et fenêtres sur le pied (face -Z, vers la route).
	box(
		m,
		CFrame.new(position + Vector3.new(0, 1.6 * scale / 2, -stemHalf - 0.1)),
		Vector3.new(0.7 * scale, 1.6 * scale, 0.3),
		rgb(130, 80, 45)
	)
	for _, x in { -0.5, 0.5 } do
		neon(
			box(
				m,
				CFrame.new(position + Vector3.new(x * scale, 3.2 * scale, -stemHalf - 0.1)),
				Vector3.new(0.5 * scale, 0.5 * scale, 0.3),
				rgb(255, 220, 120)
			)
		)
	end
	local top = position + Vector3.new(0, 5 * scale + 3.6 * scale, 0)
	local holder = Build.part({
		Size = Vector3.new(7 * scale, 1, 7 * scale),
		CFrame = CFrame.new(top),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	}, m)
	Build.particles(holder, rgb(255, 200, 240), {
		Rate = 10,
		Lifetime = NumberRange.new(4, 7),
		Speed = NumberRange.new(1, 2),
		Acceleration = Vector3.new(0, -1.5, 0),
	})
end

------------------------------------------------------------------------
-- Champs de sucre (île des bonbons)
------------------------------------------------------------------------

local CANDY_COLORS = {
	rgb(255, 90, 130),
	rgb(120, 200, 255),
	rgb(255, 210, 70),
	rgb(150, 230, 120),
	rgb(200, 140, 255),
	rgb(255, 150, 60),
}

-- Disque de sucette en pixels (lignes de même couleur fusionnées), tourné vers « facing ».
local function lollipopDisc(
	center: CFrame,
	radius: number,
	cell: number,
	a: Color3,
	b: Color3,
	parent: Instance
)
	local n = math.floor(radius / cell)
	for row = -n, n do
		local runStart: number? = nil
		local runColor: Color3? = nil
		local function flush(endColumn: number)
			if runStart and runColor then
				local count = endColumn - runStart
				local x = (runStart + endColumn - 1) / 2 * cell
				box(
					parent,
					center * CFrame.new(x, row * cell, 0),
					Vector3.new(count * cell, cell, cell * 0.8),
					runColor
				)
			end
		end
		for column = -n, n + 1 do
			local inside = column <= n and Vector2.new(column, row).Magnitude <= n + 0.35
			local color: Color3? = nil
			if inside then
				local angle = math.atan2(row, column)
				local r = Vector2.new(column, row).Magnitude
				-- Spirale à deux couleurs.
				local band = math.floor((angle / (2 * math.pi) * 3 + r * 0.45) % 2)
				color = if band == 0 then a else b
			end
			if color ~= runColor then
				flush(column)
				runStart = if color then column else nil
				runColor = color
			end
		end
	end
end

-- Sucette : bâton blanc et disque en spirale. scale 1 = décor, plus grand = monument.
function WorldProps.lollipop(position: Vector3, parent: Instance, scale: number?)
	local s = scale or 1
	local m = model("Sucette", parent)
	local height = random:NextNumber(7, 10) * s
	box(
		m,
		CFrame.new(position + Vector3.new(0, height / 2, 0)),
		Vector3.new(0.8 * s, height, 0.8 * s),
		rgb(255, 255, 255),
		true
	)
	local a = CANDY_COLORS[random:NextInteger(1, #CANDY_COLORS)]
	local center = CFrame.new(position + Vector3.new(0, height + 3.2 * s, 0))
		* CFrame.Angles(0, random:NextNumber(0, math.pi), 0)
	lollipopDisc(center, 3.6 * s, 0.9 * s, a, rgb(255, 255, 255), m)
end

-- Bonbon gélifié : cubes empilés, brillants, avec des grains de sucre.
function WorldProps.gumdrop(position: Vector3, parent: Instance)
	local m = model("Gelifie", parent)
	local color = CANDY_COLORS[random:NextInteger(1, #CANDY_COLORS)]
	local y = 0
	for i, w in { 4, 3, 1.8 } do
		local h = if i == 1 then 1.8 else 1.4
		local p = box(
			m,
			CFrame.new(position + Vector3.new(0, y + h / 2, 0)),
			Vector3.new(w, h, w),
			color,
			i == 1
		)
		p.Material = Enum.Material.Glass
		p.Transparency = 0.15
		y += h
	end
	for _ = 1, 5 do
		box(
			m,
			CFrame.new(
				position
					+ Vector3.new(random:NextNumber(-1.6, 1.6), random:NextNumber(0.4, 1.6), -2.05)
			),
			Vector3.new(0.3, 0.3, 0.1),
			rgb(255, 255, 255)
		)
	end
end

-- Petit gâteau : papier rayé, crème en marches et cerise.
function WorldProps.cupcake(position: Vector3, parent: Instance)
	local m = model("Cupcake", parent)
	local paper = CANDY_COLORS[random:NextInteger(1, #CANDY_COLORS)]
	-- Papier : bandes verticales de deux couleurs autour d'un bloc.
	box(m, CFrame.new(position + Vector3.new(0, 1.5, 0)), Vector3.new(4.4, 3, 4.4), paper, true)
	for i = 1, 4 do
		local side = CFrame.Angles(0, math.rad(90 * i), 0)
		for k = -1, 1 do
			box(
				m,
				CFrame.new(position + Vector3.new(0, 1.5, 0)) * side * CFrame.new(k * 1.4, 0, 2.21),
				Vector3.new(0.5, 3, 0.1),
				rgb(255, 255, 255)
			)
		end
	end
	local cream = if random:NextNumber() < 0.5 then rgb(255, 200, 225) else rgb(250, 245, 235)
	local y = 3
	for _, w in { 5, 4, 2.8, 1.6 } do
		box(m, CFrame.new(position + Vector3.new(0, y + 0.55, 0)), Vector3.new(w, 1.1, w), cream)
		y += 1.1
	end
	Build.ball(position + Vector3.new(0, y + 0.5, 0), 1.2, rgb(220, 30, 50), m, false)
	-- Vermicelles colorés.
	for i = 1, 6 do
		box(
			m,
			CFrame.new(
				position
					+ Vector3.new(
						random:NextNumber(-2, 2),
						4.08 + i * 0.015,
						random:NextNumber(-2, 2)
					)
			) * CFrame.Angles(0, random:NextNumber(0, 3), 0),
			Vector3.new(0.6, 0.15, 0.2),
			CANDY_COLORS[random:NextInteger(1, #CANDY_COLORS)]
		)
	end
end

-- Beignet posé à plat : anneau de 8 blocs, glaçage et vermicelles.
function WorldProps.donut(position: Vector3, parent: Instance)
	local m = model("Beignet", parent)
	local icing = CANDY_COLORS[random:NextInteger(1, #CANDY_COLORS)]
	for i = 0, 7 do
		local angle = i / 8 * math.pi * 2
		local cf = CFrame.new(position) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, 3.2)
		-- Un bloc sur deux un peu plus haut : les blocs se croisent sans clignoter.
		local lift = (i % 2) * 0.04
		box(
			m,
			cf * CFrame.new(0, 0.9 + lift / 2, 0),
			Vector3.new(2.9, 1.8 + lift, 2.2),
			rgb(215, 150, 80),
			true
		)
		box(m, cf * CFrame.new(0, 1.9 + lift, 0), Vector3.new(2.95, 0.3, 2.1), icing)
		if i % 2 == 0 then
			box(
				m,
				cf
					* CFrame.new(random:NextNumber(-0.8, 0.8), 2.1, 0)
					* CFrame.Angles(0, random:NextNumber(0, 3), 0),
				Vector3.new(0.6, 0.15, 0.2),
				CANDY_COLORS[random:NextInteger(1, #CANDY_COLORS)]
			)
		end
	end
end

-- Sucre d'orge en blocs rouges et blancs, avec sa crosse.
function WorldProps.candyCane(position: Vector3, parent: Instance)
	local m = model("SucreOrge", parent)
	local cell = 1.3
	local cf = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	local count = random:NextInteger(6, 8)
	for i = 0, count - 1 do
		box(
			m,
			cf * CFrame.new(0, (i + 0.5) * cell, 0),
			Vector3.one * cell,
			if i % 2 == 0 then rgb(235, 40, 60) else rgb(255, 255, 255),
			i < 2
		)
	end
	local hook = { Vector2.new(1, count), Vector2.new(2, count), Vector2.new(2, count - 1) }
	for k, cell2 in hook do
		box(
			m,
			cf * CFrame.new(cell2.X * cell, (cell2.Y + 0.5) * cell, 0),
			Vector3.one * cell,
			if (count + k) % 2 == 0 then rgb(235, 40, 60) else rgb(255, 255, 255)
		)
	end
end

-- Maison en pain d'épices (monument) : murs bruns, toit glacé, bonbons partout.
function WorldProps.candyHouse(position: Vector3, parent: Instance)
	local m = model("MaisonBonbons", parent)
	m:SetAttribute("Devant", position + Vector3.new(0, 0, -22)) -- porte à garder libre
	local wall = rgb(185, 115, 60)
	local cf = CFrame.new(position)
	-- Murs (creux : on peut entrer par la porte).
	local w, d, h = 26, 20, 14
	box(m, cf * CFrame.new(0, 0.5, 0), Vector3.new(w + 2, 1, d + 2), rgb(255, 230, 240), true)
	box(m, cf * CFrame.new(0, h / 2 + 1, d / 2), Vector3.new(w, h, 1.5), wall, true)
	box(m, cf * CFrame.new(-w / 2, h / 2 + 1, 0), Vector3.new(1.5, h, d), wall, true)
	box(m, cf * CFrame.new(w / 2, h / 2 + 1, 0), Vector3.new(1.5, h, d), wall, true)
	-- Façade avec une porte au milieu.
	local doorW = 6
	for _, side in { -1, 1 } do
		local width = (w - doorW) / 2
		box(
			m,
			cf * CFrame.new(side * (doorW / 2 + width / 2), h / 2 + 1, -d / 2),
			Vector3.new(width, h, 1.5),
			wall,
			true
		)
	end
	box(m, cf * CFrame.new(0, h - 1.5, -d / 2), Vector3.new(doorW, 5, 1.5), wall, true)
	-- Glaçage blanc en zigzag le long des murs.
	for i = -5, 5 do
		box(
			m,
			cf * CFrame.new(i * 2.4, h + 0.4 - (i % 2) * 0.6, -d / 2 - 0.8),
			Vector3.new(2.4, 1, 0.3),
			rgb(255, 255, 255)
		)
	end
	-- Fenêtres rondes en sucre (néon) et bonbons collés.
	for _, x in { -8, 8 } do
		neon(
			box(
				m,
				cf * CFrame.new(x, h / 2 + 2, -d / 2 - 0.8),
				Vector3.new(3.4, 3.4, 0.3),
				rgb(255, 235, 140)
			)
		)
		box(
			m,
			cf * CFrame.new(x, h / 2 + 2, -d / 2 - 0.9),
			Vector3.new(0.4, 3.4, 0.3),
			rgb(255, 255, 255)
		)
		box(
			m,
			cf * CFrame.new(x, h / 2 + 2, -d / 2 - 0.93),
			Vector3.new(3.4, 0.4, 0.3),
			rgb(255, 255, 255)
		)
	end
	-- Toit en deux pentes, couvert de glaçage rose, avec des gros bonbons dessus.
	local roofAngle = math.rad(32)
	for _, side in { -1, 1 } do
		local roof = box(
			m,
			cf * CFrame.new(side * w / 4.2, h + 1 + 4.2, 0) * CFrame.Angles(0, 0, -side * roofAngle),
			Vector3.new(w / 2 + 5, 1.6, d + 4 + side * 0.05), -- les deux bouts ne clignotent pas
			rgb(255, 170, 205),
			true
		)
		for k = -2, 2 do
			Build.candy(
				(roof.CFrame * CFrame.new(random:NextNumber(-4, 4), 1.2, k * 4)).Position,
				Vector3.one * 1.8,
				CANDY_COLORS[random:NextInteger(1, #CANDY_COLORS)],
				m,
				false
			)
		end
	end
	-- Pignons (triangles) devant et derrière.
	for _, z in { -d / 2, d / 2 } do
		for step = 0, 4 do
			local width = w - step * 5.4
			box(m, cf * CFrame.new(0, h + 1.8 + step * 1.8, z), Vector3.new(width, 1.8, 1.4), wall)
		end
	end
	-- Cheminée en sucre d'orge.
	for i = 0, 4 do
		box(
			m,
			cf * CFrame.new(7, h + 7 + i * 1.5, 4),
			Vector3.new(2.6, 1.5, 2.6),
			if i % 2 == 0 then rgb(235, 40, 60) else rgb(255, 255, 255),
			true
		)
	end
	-- Sucres d'orge de chaque côté de la porte et allée de bonbons.
	WorldProps.candyCane((cf * CFrame.new(-5, 1, -d / 2 - 3)).Position, m)
	WorldProps.candyCane((cf * CFrame.new(5, 1, -d / 2 - 3)).Position, m)
	Build.light(box(m, cf * CFrame.new(0, 6, 0), Vector3.one, wall), rgb(255, 200, 140), 24, 1)
end

------------------------------------------------------------------------
-- Lave
------------------------------------------------------------------------

-- Mare de lave en blocs : bord de basalte en marches, lave qui brille (plus claire au milieu),
-- croûtes sombres qui flottent, braises et fumée. Elle brûle (tag "Lava", voir HazardSystem).
function WorldProps.lavaPool(position: Vector3, parent: Instance)
	local m = model("MareDeLave", parent)
	local size = random:NextNumber(11, 18)
	local yaw = CFrame.Angles(0, random:NextNumber(0, math.pi), 0)
	local cf = CFrame.new(position) * yaw
	-- Bord en blocs de basalte (8 morceaux, pas tous de la même hauteur).
	for i = 0, 7 do
		local angle = i / 8 * math.pi * 2
		local h = random:NextNumber(0.8, 2)
		box(
			m,
			cf * CFrame.Angles(0, angle, 0) * CFrame.new(0, h / 2 - 0.2, size / 2 + 0.9),
			Vector3.new(size * 0.45, h, 2.2),
			rgb(55, 45, 50),
			true
		)
	end
	-- Lave (carré tourné de 45° posé sur un autre : forme octogonale).
	local lava: { Part } = {}
	for _, turn in { 0, 45 } do
		local p = neon(
			box(
				m,
				cf * CFrame.Angles(0, math.rad(turn), 0) * CFrame.new(0, 0.3 + turn * 0.0008, 0),
				Vector3.new(size * 0.92, 0.5, size * 0.92),
				rgb(255, 95, 20)
			)
		)
		p.CastShadow = false
		table.insert(lava, p)
		CollectionService:AddTag(p, "Lava")
	end
	-- Cœur plus clair au milieu.
	local core = neon(
		box(
			m,
			cf * CFrame.new(0, 0.58, 0),
			Vector3.new(size * 0.4, 0.1, size * 0.4),
			rgb(255, 200, 60)
		)
	)
	core.CastShadow = false
	-- Croûtes sombres qui flottent.
	for i = 1, random:NextInteger(3, 5) do
		box(
			m,
			cf
				* CFrame.new(
					random:NextNumber(-0.3, 0.3) * size,
					0.57 + i * 0.03, -- chacune sa hauteur : elles peuvent se croiser
					random:NextNumber(-0.3, 0.3) * size
				)
				* CFrame.Angles(0, random:NextNumber(0, 3), 0),
			Vector3.new(random:NextNumber(1.2, 2.6), 0.25, random:NextNumber(1, 2)),
			rgb(70, 35, 30)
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

-- Rocher de lave en blocs, avec des fissures qui brillent.
function WorldProps.magmaRock(position: Vector3, parent: Instance)
	local m = model("RocherMagma", parent)
	local size = random:NextNumber(4, 7)
	box(
		m,
		CFrame.new(position + Vector3.new(0, size / 2 - 0.3, 0))
			* CFrame.Angles(0, random:NextNumber(0, 3), 0),
		Vector3.new(size * 1.2, size, size),
		rgb(60, 48, 52),
		true
	)
	box(
		m,
		CFrame.new(position + Vector3.new(size * 0.3, size + size * 0.25 - 0.4, 0)),
		Vector3.new(size * 0.6, size * 0.5, size * 0.6),
		rgb(75, 58, 60),
		true
	)
	for _ = 1, 3 do
		neon(
			box(
				m,
				CFrame.new(position + Vector3.new(0, random:NextNumber(0.5, size - 0.8), 0))
					* CFrame.Angles(0, random:NextNumber(0, 6), 0)
					* CFrame.new(0, 0, size / 2 + 0.02),
				Vector3.new(random:NextNumber(0.3, 0.5), random:NextNumber(1.2, 2.5), 0.1),
				rgb(255, 120, 30)
			)
		)
	end
end

------------------------------------------------------------------------
-- Entrée des mondes (sortie de la ville vers la route des mondes)
------------------------------------------------------------------------

-- Grande porte : deux tours en blocs avec créneaux et torches, un linteau avec « WORLDS »,
-- un anneau de portail qui tourne au-dessus, des fanions aux couleurs des mondes et un tapis.
-- cframe : milieu du sol sous la porte, regard vers la ville (-Z = côté ville).
function WorldProps.worldsGate(cframe: CFrame, colors: { Color3 }, parent: Instance): Model
	local m = model("PorteDesMondes", parent)
	local stone = rgb(235, 225, 205)
	local trim = rgb(255, 205, 50)
	local opening = 30 -- largeur du passage (la route fait 12)
	local towerW, towerH = 11, 34
	for _, side in { -1, 1 } do
		local x = side * (opening / 2 + towerW / 2)
		-- Socle, tour et bandes dorées.
		box(
			m,
			cframe * CFrame.new(x, 1, 0),
			Vector3.new(towerW + 2, 2, towerW + 2),
			rgb(200, 190, 170),
			true
		)
		box(
			m,
			cframe * CFrame.new(x, 2 + towerH / 2, 0),
			Vector3.new(towerW, towerH, towerW),
			stone,
			true
		)
		for _, y in { 10, 22 } do
			box(m, cframe * CFrame.new(x, y, 0), Vector3.new(towerW + 0.4, 1.2, towerW + 0.4), trim)
		end
		-- Créneaux.
		for i = 0, 3 do
			for _, z in { -1, 1 } do
				box(
					m,
					cframe
						* CFrame.new(
							x - towerW / 2 + 1.4 + i * 2.75,
							towerH + 3.5,
							z * (towerW / 2 - 1)
						),
					Vector3.new(1.8, 3, 1.8),
					stone,
					true
				)
			end
		end
		-- Fenêtres qui brillent et torche de chaque côté du passage.
		for _, y in { 15, 27 } do
			neon(
				box(
					m,
					cframe * CFrame.new(x, y, -towerW / 2 - 0.05),
					Vector3.new(2.4, 3.4, 0.2),
					rgb(255, 220, 130)
				)
			)
		end
		local torch = box(
			m,
			cframe * CFrame.new(side * (opening / 2 - 0.4), 8, -towerW / 2 - 0.8),
			Vector3.new(0.9, 3, 0.9),
			rgb(110, 70, 40)
		)
		local flame = neon(
			box(
				m,
				torch.CFrame * CFrame.new(0, 2, 0),
				Vector3.new(1.3, 1.3, 1.3),
				rgb(255, 160, 50)
			)
		)
		local fire = Instance.new("Fire")
		fire.Size = 3
		fire.Heat = 6
		fire.Parent = flame
		Build.light(flame, rgb(255, 170, 80), 18, 1.5)
		-- Drapeau en haut de la tour.
		box(m, cframe * CFrame.new(x, towerH + 9, 0), Vector3.new(0.6, 8, 0.6), rgb(120, 90, 60))
		box(
			m,
			cframe * CFrame.new(x + side * 2.2, towerH + 11.5, 0),
			Vector3.new(4, 2.6, 0.2),
			colors[if side < 0 then 1 else #colors]
		)
	end
	-- Linteau avec le panneau « WORLDS ».
	local lintelY = 26
	box(m, cframe * CFrame.new(0, lintelY, 0), Vector3.new(opening + 2, 7, 8), stone, true)
	box(m, cframe * CFrame.new(0, lintelY - 3.9, 0), Vector3.new(opening + 2.4, 0.8, 8.4), trim)
	local sign = box(
		m,
		cframe * CFrame.new(0, lintelY + 0.2, -4.15),
		Vector3.new(opening - 4, 5, 0.3),
		rgb(90, 60, 170)
	)
	Build.label(sign, "WORLDS", { Enum.NormalId.Front }, Color3.new(1, 1, 1))
	local back = box(
		m,
		cframe * CFrame.new(0, lintelY + 0.2, 4.15),
		Vector3.new(opening - 4, 5, 0.3),
		rgb(90, 60, 170)
	)
	Build.label(back, "TOWN", { Enum.NormalId.Back }, Color3.new(1, 1, 1))
	-- Fanions aux couleurs des mondes sous le linteau.
	for i, color in colors do
		local t = (i - 0.5) / #colors
		local x = (t - 0.5) * (opening - 2)
		local flag = box(
			m,
			cframe
				* CFrame.new(x, lintelY - 5.6 - math.sin(t * math.pi) * 1.2, -2)
				* CFrame.Angles(0, 0, math.rad(45)),
			Vector3.new(1.3, 1.3, 0.15),
			color
		)
		flag.CastShadow = false
	end
	-- Anneau de portail qui tourne au-dessus du linteau.
	local ring = model("Anneau", m)
	local center = cframe * CFrame.new(0, lintelY + 13, 0)
	local hub = Build.part({
		Name = "Centre",
		Size = Vector3.one,
		CFrame = center,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	}, ring)
	ring.PrimaryPart = hub
	for i = 0, 15 do
		local angle = i / 16 * math.pi * 2
		local p = neon(box(
			ring,
			center * CFrame.Angles(0, 0, angle) * CFrame.new(0, 8, 0),
			Vector3.new(3.4, 1.4, 1.4 + (i % 2) * 0.08), -- morceaux croisés sans clignoter
			colors[(i % #colors) + 1]
		))
		p.CastShadow = false
	end
	ring:SetAttribute("SpinAxis", "Z") -- tourne dans son plan, face à la route
	Build.spin(ring, 0.4)
	-- (Plus de tapis rouge : il passait sous la route et dépassait de travers, Nephos 21/12.)
	return m
end

return WorldProps
