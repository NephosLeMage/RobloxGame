--!strict
-- Tour d'hôtel derrière le casino (amélioration "Casino Upgrade", liste de Nephos du 15/12 :
-- « Upgrade casino, plus grand, plus d'options »). Elle grandit à chaque niveau : 3, 5 puis
-- 7 étages, avec des fenêtres allumées et des ampoules sur le toit. Niveau 2 : grande
-- enseigne HOTEL à ampoules. Niveau 3 : couronne dorée et deux projecteurs qui balaient le
-- ciel. Les murs prennent la couleur du skin du casino.
--
-- Repère : celui de la base (centre du terrain au sol, -Z vers la ville). Le mur du fond du
-- casino est à z = 19 : la tour va de z = 21,5 à z = 31,5.

local Build = require(script.Parent:WaitForChild("Build"))

local CasinoTower = {}

local FLOOR_HEIGHT = 7
local HALF_WIDTH = 9
local FRONT_Z = 21.5
local DEPTH = 10
local PODIUM_HEIGHT = 1.6
local GOLD = Color3.fromRGB(255, 205, 60)
local WINDOW_ON = Color3.fromRGB(255, 225, 140)
local WINDOW_OFF = Color3.fromRGB(70, 80, 110)

export type Colors = {
	wall: Color3,
	wallMaterial: Enum.Material,
	roof: Color3,
	accent: Color3,
}

local function part(props: { [string]: any }, parent: Instance): Part
	return Build.part(props, parent)
end

local function bulb(at: CFrame, color: Color3, parent: Instance)
	part({
		Name = "Ampoule",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.6,
		CFrame = at,
		Color = color,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CastShadow = false,
	}, parent)
end

-- Projecteur sur le toit : un rayon de lumière penché qui tourne autour de la verticale.
local function searchlight(at: CFrame, tilt: number, parent: Instance)
	part({
		Name = "Projecteur",
		Size = Vector3.new(1.4, 1.2, 1.4),
		CFrame = at * CFrame.new(0, 0.6, 0),
		Color = Color3.fromRGB(50, 50, 60),
	}, parent)
	local beam = Instance.new("Model")
	beam.Name = "Rayon"
	local pivot = part({
		Name = "Pivot",
		Size = Vector3.one * 0.3,
		CFrame = at * CFrame.new(0, 1.3, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	}, beam)
	part({
		Name = "Lumiere",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(60, 2.2, 2.2),
		CFrame = pivot.CFrame
			* CFrame.Angles(0, 0, math.rad(tilt))
			* CFrame.new(0, 30, 0)
			* CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 245, 205),
		Material = Enum.Material.Neon,
		Transparency = 0.78,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	}, beam)
	beam.PrimaryPart = pivot
	beam.Parent = parent
	Build.spin(beam, 0.35)
end

-- Construit la tour du niveau `level` (1 à 3). seed : pour que les fenêtres allumées soient
-- toujours les mêmes.
function CasinoTower.build(
	center: CFrame,
	level: number,
	colors: Colors,
	parent: Instance,
	seed: number
): Model
	local model = Instance.new("Model")
	model.Name = "TourHotel"
	local rng = Random.new(seed)
	local floors = 1 + 2 * math.clamp(level, 1, 3)
	local midZ = FRONT_Z + DEPTH / 2
	local backZ = FRONT_Z + DEPTH
	local height = floors * FLOOR_HEIGHT
	local bottom = PODIUM_HEIGHT
	local top = bottom + height
	local h, s, v = colors.accent:ToHSV()

	-- Socle (on peut marcher dessus) et corps de la tour.
	part({
		Name = "Socle",
		Size = Vector3.new(HALF_WIDTH * 2 + 6, PODIUM_HEIGHT, DEPTH + 2.8),
		CFrame = center * CFrame.new(0, PODIUM_HEIGHT / 2, midZ + 0.1),
		Color = Color3.fromHSV(h, s, v * 0.7),
	}, model)
	part({
		Name = "MurTour",
		Size = Vector3.new(HALF_WIDTH * 2, height, DEPTH),
		CFrame = center * CFrame.new(0, bottom + height / 2, midZ),
		Color = colors.wall,
		Material = colors.wallMaterial,
	}, model)
	-- Bandeaux dorés entre les étages.
	for floor = 0, floors - 1 do
		part({
			Name = "Bandeau",
			Size = Vector3.new(HALF_WIDTH * 2 + 0.4, 0.45, DEPTH + 0.4),
			CFrame = center * CFrame.new(0, bottom + floor * FLOOR_HEIGHT + 0.3, midZ),
			Color = GOLD,
			Reflectance = 0.15,
		}, model)
	end
	-- Fenêtres sur les 4 faces (le milieu de la façade est gardé pour l'enseigne).
	local function window(cf: CFrame, size: Vector3)
		local lit = rng:NextNumber() < 0.75
		part({
			Name = "Fenetre",
			Size = size,
			CFrame = cf,
			Color = if lit then WINDOW_ON else WINDOW_OFF,
			Material = if lit then Enum.Material.Neon else Enum.Material.Glass,
			CanCollide = false,
			CastShadow = false,
		}, model)
	end
	for floor = 0, floors - 1 do
		local y = bottom + floor * FLOOR_HEIGHT + 3.8
		for _, x in { -6.5, -3.5, 3.5, 6.5 } do
			window(center * CFrame.new(x, y, FRONT_Z - 0.06), Vector3.new(1.8, 3.2, 0.2))
			window(center * CFrame.new(x, y, backZ + 0.06), Vector3.new(1.8, 3.2, 0.2))
		end
		for _, side in { -1, 1 } do
			for _, z in { FRONT_Z + 2.5, FRONT_Z + 7.5 } do
				window(
					center * CFrame.new(side * (HALF_WIDTH + 0.06), y, z),
					Vector3.new(0.2, 3.2, 1.8)
				)
			end
		end
	end
	-- Toit et ampoules tout autour.
	part({
		Name = "ToitTour",
		Size = Vector3.new(HALF_WIDTH * 2 + 1.4, 0.8, DEPTH + 1.4),
		CFrame = center * CFrame.new(0, top + 0.4, midZ),
		Color = colors.roof,
	}, model)
	local bulbY = top + 1.1
	local count = 0
	for x = -HALF_WIDTH, HALF_WIDTH, 2.25 do
		for _, z in { FRONT_Z - 0.5, backZ + 0.5 } do
			count += 1
			bulb(
				center * CFrame.new(x, bulbY, z),
				if count % 2 == 0 then WINDOW_ON else Color3.new(1, 1, 1),
				model
			)
		end
	end
	for z = FRONT_Z + 1.75, backZ - 1.5, 2.25 do
		for _, side in { -1, 1 } do
			bulb(center * CFrame.new(side * (HALF_WIDTH + 0.5), bulbY, z), WINDOW_ON, model)
		end
	end

	-- Niveau 2 et plus : grande enseigne HOTEL verticale au milieu de la façade.
	if level >= 2 then
		local signBottom = bottom + FLOOR_HEIGHT + 1
		local signHeight = top - 1 - signBottom
		local sign = part({
			Name = "EnseigneHotel",
			Size = Vector3.new(3.2, signHeight, 0.5),
			CFrame = center * CFrame.new(0, signBottom + signHeight / 2, FRONT_Z - 0.35),
			Color = Color3.fromRGB(45, 20, 70),
			CanCollide = false,
		}, model)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 20
		gui.LightInfluence = 0
		gui.Parent = sign
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.FredokaOne
		text.TextScaled = true
		text.Text = "H\nO\nT\nE\nL"
		text.TextColor3 = GOLD
		text.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 80, 150)
		stroke.Thickness = 3
		stroke.Parent = text
		local k = 0
		for y = signBottom + 0.6, top - 1.6, 2.5 do
			k += 1
			for _, side in { -1, 1 } do
				bulb(
					center * CFrame.new(side * 1.85, y, FRONT_Z - 0.7),
					if k % 2 == 0 then WINDOW_ON else Color3.new(1, 1, 1),
					model
				)
			end
		end
	end

	-- Niveau 3 : couronne dorée sur le toit et deux projecteurs qui balaient le ciel.
	if level >= 3 then
		local crownBase = center * CFrame.new(0, top + 0.8, midZ)
		part({
			Name = "Couronne",
			Size = Vector3.new(6, 1, 6),
			CFrame = crownBase * CFrame.new(0, 0.5, 0),
			Color = GOLD,
			Reflectance = 0.2,
		}, model)
		for i = 0, 7 do
			local angle = i / 8 * math.pi * 2
			local spike = crownBase
				* CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 1, -2.5)
				* CFrame.Angles(math.rad(-15), 0, 0)
			part({
				Name = "Pointe",
				Size = Vector3.new(0.7, 2.6, 0.7),
				CFrame = spike * CFrame.new(0, 1.3, 0),
				Color = GOLD,
				Reflectance = 0.2,
			}, model)
			bulb(
				spike * CFrame.new(0, 2.8, 0),
				if i % 2 == 0 then Color3.fromRGB(255, 60, 90) else Color3.new(1, 1, 1),
				model
			)
		end
		local gem = part({
			Name = "Joyau",
			Size = Vector3.one * 1.6,
			CFrame = crownBase
				* CFrame.new(0, 2.4, 0)
				* CFrame.Angles(math.rad(45), 0, math.rad(45)),
			Color = Color3.fromRGB(255, 50, 90),
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, model)
		Build.light(gem, GOLD, 40, 2)
		for _, side in { -1, 1 } do
			searchlight(center * CFrame.new(side * 6.5, top + 0.8, backZ - 1.5), side * 25, model)
		end
	end
	model.Parent = parent
	return model
end

return CasinoTower
