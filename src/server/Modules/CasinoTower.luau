--!strict
-- Tour d'hôtel du skin Devil Jackpot, le seul encore casino (les autres bases ont une tour de
-- l'horloge, voir ClockTower). Amélioration "Base Upgrade" (liste de Nephos du 15/12 :
-- « Upgrade casino, plus grand, plus d'options » ; redessinée le 23/12 avec le reste du jeu).
-- Elle grandit à chaque niveau : 3, 5 puis 7 étages, avec des fenêtres allumées, des balcons et
-- des ampoules sur le toit. Niveaux 1 et 2 : un dôme. Niveau 2 : grande enseigne HOTEL à
-- ampoules. Niveau 3 : couronne dorée et deux projecteurs qui balaient le ciel. Les murs prennent
-- la couleur du skin du casino.
--
-- Repère : celui de la base (centre du terrain au sol, -Z vers la ville). Le mur du fond du
-- casino est à z = 19 : la tour va de z = 21,5 à z = 31,5.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sculpt = require(Shared:WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local CasinoTower = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, GOLD, BULB, NEON = Sculpt.WHITE, Sculpt.GOLD, Sculpt.BULB, Sculpt.NEON
local CREAM = rgb(255, 248, 232)
local BRASS: Look = { mat = Enum.Material.Foil, shine = 0.1 }

local FLOOR_HEIGHT = 7
local HALF_WIDTH = 9
local FRONT_Z = 21.5
local DEPTH = 10
local MID_Z = FRONT_Z + DEPTH / 2
local BACK_Z = FRONT_Z + DEPTH
local PODIUM_HEIGHT = 1.6
local WINDOW_OFF = rgb(70, 80, 110)

export type Colors = {
	wall: Color3,
	wallMaterial: Enum.Material,
	roof: Color3,
	accent: Color3,
	window: Color3, -- vitres allumées
}

-- Projecteur sur le toit : un rayon de lumière penché qui tourne autour de la verticale.
local function searchlight(k: Kit, cf: CFrame, tilt: number)
	k:cyl(rgb(58, 54, 72), 1.9, 0.5, cf * at(0, 0.25, 0))
	k:cyl(GOLD, 1.5, 0.3, cf * at(0, 0.6, 0), BRASS)
	local beam = Instance.new("Model")
	beam.Name = "Rayon"
	beam.Parent = k.parent
	k:into(beam, function()
		local pivot = k:box(WHITE, 0.3, 0.3, 0.3, cf * at(0, 1.3, 0), { alpha = 1, shadow = false })
		beam.PrimaryPart = pivot
		local lean = cf * at(0, 1.3, 0, 0, 0, tilt)
		k:cyl(rgb(58, 54, 72), 1.7, 1.8, lean * at(0, 0.1, 0))
		k:cyl(rgb(255, 245, 205), 1.4, 0.2, lean * at(0, 1.02, 0), NEON)
		k:cyl(rgb(255, 245, 205), 2.2, 60, lean * at(0, 31, 0), { neon = true, alpha = 0.78 })
	end)
	Build.spin(beam, 0.35)
end

-- Couronne dorée du niveau 3 : bandeau, velours, six pointes et un gros joyau.
local function crown(k: Kit, cf: CFrame)
	k:group(cf, function()
		k:cyl(CREAM, 8.6, 0.7, at(0, 0.35, 0))
		k:cyl(GOLD, 8, 1.8, at(0, 1.4, 0), BRASS)
		k:oval(rgb(200, 24, 60), 6.8, 4.4, 6.8, at(0, 2.2, 0), { mat = Enum.Material.Fabric })
		around(6, 3.7, 2.2, function(piece, i)
			local spike = piece * at(0, 0, 0, -10, 0, 0)
			k:tri(GOLD, 3.6, 3, 0.5, spike, { shine = 0.2 })
			k:ball(if i % 2 == 0 then rgb(255, 60, 90) else WHITE, 0.9, spike * at(0, 3.2, 0), NEON)
			k:ball(
				if i % 2 == 0 then rgb(90, 220, 255) else rgb(140, 255, 150),
				0.9,
				piece * at(0, -0.8, -0.3),
				NEON
			)
		end)
		k:cyl(GOLD, 1.2, 0.8, at(0, 4.7, 0), BRASS)
		k:gem(rgb(255, 50, 90), 2.4, at(0, 6.2, 0))
	end)
end

-- Dôme des niveaux 1 et 2, avec son drapeau.
local function dome(k: Kit, cf: CFrame, colors: Colors)
	k:group(cf, function()
		k:cyl(colors.wall, 8, 2.4, at(0, 1.2, 0), { mat = colors.wallMaterial })
		around(6, 3.75, 1.2, function(piece)
			k:box(colors.window, 1.3, 1.4, 0.6, piece, NEON)
		end)
		k:cyl(GOLD, 8.7, 0.5, at(0, 2.5, 0), BRASS)
		k:oval(colors.roof, 8, 7, 8, at(0, 2.7, 0))
		k:ball(GOLD, 1.3, at(0, 6.4, 0), BRASS)
		k:cyl(GOLD, 0.3, 4, at(0, 8.4, 0), BRASS)
		k:box(colors.accent, 2.6, 1.5, 0.16, at(1.4, 9.5, 0), { mat = Enum.Material.Fabric })
	end)
end

-- Grande enseigne HOTEL verticale au milieu de la façade (niveaux 2 et 3).
local function hotelSign(k: Kit, bottom: number, top: number)
	local h = top - bottom
	local y = bottom + h / 2
	k:box(GOLD, 4, h + 0.8, 0.5, at(0, y, FRONT_Z - 0.4), BRASS)
	k:disc(GOLD, 4, 0.46, at(0, top + 0.4, FRONT_Z - 0.4), BRASS)
	k:star(rgb(255, 80, 150), 2.4, 0.2, at(0, top + 0.95, FRONT_Z - 0.72), NEON)
	local sign = k:box(rgb(45, 20, 70), 3.2, h, 0.5, at(0, y, FRONT_Z - 0.55), {
		name = "EnseigneHotel",
		smooth = true,
	})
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
	stroke.Color = rgb(255, 80, 150)
	stroke.Thickness = 3
	stroke.Parent = text
	local count = math.floor(h / 2.6)
	for i = 0, count do
		for _, side in { -1, 1 } do
			k:ball(
				if i % 2 == 0 then BULB else WHITE,
				0.62,
				at(side * 1.98, bottom + 0.2 + i * (h - 0.4) / count, FRONT_Z - 0.7),
				NEON
			)
		end
	end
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
	local k = Sculpt.new(model, center, 1, {})
	local rng = Random.new(seed)
	local floors = 1 + 2 * math.clamp(level, 1, 3)
	local height = floors * FLOOR_HEIGHT
	local bottom = PODIUM_HEIGHT
	local top = bottom + height
	local width = HALF_WIDTH * 2

	-- Socle (on peut marcher dessus) et corps de la tour.
	k:box(
		dark(colors.accent, 0.3),
		width + 6,
		PODIUM_HEIGHT,
		DEPTH + 2.8,
		at(0, PODIUM_HEIGHT / 2, MID_Z + 0.1),
		{ solid = true, name = "Socle" }
	)
	k:box(GOLD, width + 6.2, 0.3, DEPTH + 3, at(0, PODIUM_HEIGHT - 0.35, MID_Z + 0.1), BRASS)
	k:box(colors.wall, width, height, DEPTH, at(0, bottom + height / 2, MID_Z), {
		solid = true,
		name = "MurTour",
		mat = colors.wallMaterial,
	})
	-- Piliers clairs aux quatre coins.
	for _, x in { -1, 1 } do
		for _, z in { FRONT_Z, BACK_Z } do
			k:box(CREAM, 1.7, height, 1.7, at(x * HALF_WIDTH, bottom + height / 2, z))
		end
	end

	local function window(cf: CFrame, w: number)
		local lit = rng:NextNumber() < 0.75
		k:box(
			if lit then colors.window else WINDOW_OFF,
			w,
			3.4,
			0.3,
			cf,
			if lit then NEON else { glass = true }
		)
	end
	for floor = 0, floors - 1 do
		local y = bottom + floor * FLOOR_HEIGHT
		-- Bandeau doré et rebord clair sous les fenêtres.
		k:box(GOLD, width + 2.1, 0.5, DEPTH + 2.1, at(0, y + 0.3, MID_Z), BRASS)
		k:box(CREAM, width + 0.8, 0.35, DEPTH + 0.8, at(0, y + 2, MID_Z))
		-- Le milieu de la façade est gardé pour l'enseigne.
		for _, x in { -6, 6 } do
			for _, dx in { -1.15, 1.15 } do
				window(at(x + dx * 0.98, y + 3.9, FRONT_Z), 1.8)
			end
			window(at(x, y + 3.9, BACK_Z), 4)
		end
		for _, side in { -1, 1 } do
			for _, z in { MID_Z - 2.3, MID_Z + 2.3 } do
				window(at(side * HALF_WIDTH, y + 3.9, z, 0, 90, 0), 2.6)
			end
		end
		-- Un étage sur deux : stores de couleur. Les autres : balcons en verre.
		-- (Les deux premiers étages sont cachés par le casino : rien devant.)
		if floor % 2 == 1 then
			for _, x in if floor > 1 then { -6, 6 } else {} do
				k:box(CREAM, 4.8, 0.4, 1.6, at(x, y + 2, FRONT_Z - 0.8))
				k:box(rgb(170, 225, 255), 4.6, 1.3, 0.2, at(x, y + 2.8, FRONT_Z - 1.45), {
					glass = true,
					alpha = 0.35,
				})
				k:box(GOLD, 4.8, 0.2, 0.3, at(x, y + 3.5, FRONT_Z - 1.45), BRASS)
			end
		else
			for _, x in if floor > 1 then { -6, 6 } else {} do
				k:wedge(colors.roof, 4.6, 1, 1.4, at(x, y + 6.1, FRONT_Z - 0.7))
			end
			for _, side in { -1, 1 } do
				k:wedge(
					colors.roof,
					7.6,
					1,
					1.2,
					at(side * (HALF_WIDTH + 0.6), y + 6.1, MID_Z, 0, -side * 90, 0)
				)
			end
		end
	end

	-- Corniche, toit et ampoules tout autour.
	k:box(GOLD, width + 2.3, 0.6, DEPTH + 2.3, at(0, top + 0.1, MID_Z), BRASS)
	k:box(colors.roof, width + 1.6, 1, DEPTH + 1.6, at(0, top + 0.6, MID_Z))
	local rim = top + 0.75
	for i = 0, 6 do
		local tint = if i % 2 == 0 then BULB else WHITE
		k:ball(tint, 0.75, at(-9 + i * 3, rim, FRONT_Z - 0.85), NEON)
		if i % 2 == 0 then
			k:ball(tint, 0.75, at(-9 + i * 3, rim, BACK_Z + 0.85), NEON)
		end
	end
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			k:ball(BULB, 0.75, at(side * (HALF_WIDTH + 0.85), rim, FRONT_Z + 2 + i * 3), NEON)
		end
	end

	if level >= 2 then
		hotelSign(k, bottom + FLOOR_HEIGHT + 1.2, top - 3)
	end
	local roofTop = at(0, top + 1.1, MID_Z)
	if level >= 3 then
		crown(k, roofTop)
		local glow = k:box(WHITE, 0.5, 0.5, 0.5, roofTop * at(0, 8, 0), {
			alpha = 1,
			shadow = false,
		})
		Build.light(glow, GOLD, 40, 2)
		for _, side in { -1, 1 } do
			searchlight(k, at(side * 6.8, top + 1.1, BACK_Z - 1.5), side * 25)
		end
	else
		dome(k, roofTop, colors)
	end
	-- Petites boules aux coins du toit.
	for _, x in { -1, 1 } do
		k:ball(light(colors.accent, 0.1), 1.6, at(x * 8.6, top + 1.6, FRONT_Z + 0.4))
	end
	model.Parent = parent
	return model
end

return CasinoTower
