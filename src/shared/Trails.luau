--!strict
-- Traînées cosmétiques derrière le joueur (demande de Nephos du 20/12 : « une boutique de
-- traînées cosmétiques dont la moitié coûte des Robux, et un damier pour les admins »).
-- Elles ne donnent aucun bonus : c'est seulement pour le style. Achetées une fois, gardées
-- pour toujours. Celles en pièces s'achètent dans la fenêtre Skins (TrailSystem) ; celles en
-- Robux sont des Developer Products (Monetization, clé « trail... »), donnés par ShopSystem.

local Trails = {}

export type TrailInfo = {
	id: string,
	name: string,
	colors: { Color3 }, -- couleurs le long de la traînée (de la tête à la queue)
	price: number, -- prix en pièces (0 si Robux ou admin)
	product: string?, -- clé du Developer Product (traînée en Robux)
	adminOnly: boolean?, -- seulement pour les admins (le damier)
	glow: number?, -- LightEmission (0 à 1)
	width: number?, -- largeur en studs (2 par défaut)
	checker: boolean?, -- cases noires et blanches (damier des admins)
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

Trails.List = table.freeze({
	-- En pièces (de plus en plus chères, pour avoir un but à chaque étape du jeu).
	{
		id = "mint",
		name = "Mint Breeze",
		colors = { rgb(170, 255, 210), rgb(90, 220, 170) },
		price = 25000,
	},
	{
		id = "sunset",
		name = "Sunset",
		colors = { rgb(255, 210, 90), rgb(255, 120, 80), rgb(220, 70, 140) },
		price = 2000000,
	},
	{
		id = "ocean",
		name = "Deep Ocean",
		colors = { rgb(120, 230, 255), rgb(40, 120, 230), rgb(30, 50, 160) },
		price = 250000000,
	},
	{
		id = "toxic",
		name = "Toxic Slime",
		colors = { rgb(200, 255, 60), rgb(80, 210, 40) },
		price = 50000000000,
		glow = 0.6,
	},
	{
		id = "royal",
		name = "Royal Gold",
		colors = { rgb(255, 245, 170), rgb(255, 200, 40), rgb(200, 130, 20) },
		price = 10000000000000,
		glow = 0.5,
	},
	-- En Robux.
	{
		id = "rainbow",
		name = "Rainbow",
		colors = {
			rgb(255, 80, 80),
			rgb(255, 200, 60),
			rgb(90, 230, 110),
			rgb(80, 170, 255),
			rgb(190, 100, 255),
		},
		price = 0,
		product = "trailRainbow",
		glow = 0.4,
	},
	{
		id = "flame",
		name = "Blazing Flame",
		colors = { rgb(255, 250, 180), rgb(255, 160, 40), rgb(230, 50, 30) },
		price = 0,
		product = "trailFlame",
		glow = 0.8,
	},
	{
		id = "galaxy",
		name = "Galaxy Dust",
		colors = { rgb(255, 255, 255), rgb(190, 120, 255), rgb(60, 30, 140) },
		price = 0,
		product = "trailGalaxy",
		glow = 0.7,
		width = 2.6,
	},
	{
		id = "neon",
		name = "Neon Pulse",
		colors = { rgb(0, 255, 230), rgb(255, 40, 200) },
		price = 0,
		product = "trailNeon",
		glow = 1,
	},
	{
		id = "candy",
		name = "Candy Swirl",
		colors = { rgb(255, 255, 255), rgb(255, 90, 160), rgb(255, 255, 255), rgb(255, 90, 160) },
		price = 0,
		product = "trailCandy",
		glow = 0.3,
		width = 2.4,
	},
	-- Admins seulement : le damier des échecs (comme la déco Brilliant Move et le Blunder).
	{
		id = "checker",
		name = "Checkmate",
		colors = { rgb(245, 240, 230), rgb(25, 22, 30) },
		price = 0,
		adminOnly = true,
		checker = true,
		width = 2.4,
	},
} :: { TrailInfo })

function Trails.get(id: string): TrailInfo?
	for _, trail in Trails.List do
		if trail.id == id then
			return trail
		end
	end
	return nil
end

-- La traînée vendue par ce Developer Product, ou nil.
function Trails.byProduct(productKey: string): TrailInfo?
	for _, trail in Trails.List do
		if trail.product == productKey then
			return trail
		end
	end
	return nil
end

-- Les couleurs de la traînée (le damier : cases nettes noires et blanches).
function Trails.colorSequence(trail: TrailInfo): ColorSequence
	local colors = trail.colors
	if trail.checker then
		local points = {}
		local cases = 8
		for i = 0, cases - 1 do
			local color = colors[(i % 2) + 1]
			table.insert(points, ColorSequenceKeypoint.new(i / cases, color))
			table.insert(
				points,
				ColorSequenceKeypoint.new(math.min(1, (i + 1) / cases - 0.001), color)
			)
		end
		points[#points] = ColorSequenceKeypoint.new(1, colors[((cases - 1) % 2) + 1])
		return ColorSequence.new(points)
	end
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local points = {}
	for i, color in colors do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color))
	end
	return ColorSequence.new(points)
end

return Trails
