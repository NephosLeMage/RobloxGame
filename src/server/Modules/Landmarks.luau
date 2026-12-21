--!strict
-- Les monuments de chaque monde : moulin, pyramide, château de glace, volcan, arc-en-ciel...
-- Tout est construit en Parts (aucune image), avec des particules et des animations
-- (étiquettes "Spin" et "Float" animées par le client, voir AmbientController).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(script.Parent:WaitForChild("Build"))
local WorldProps = require(script.Parent:WaitForChild("WorldProps"))
local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))

local part, ball, cylinder, oval = Build.part, Build.ball, Build.cylinder, Build.oval

local Landmarks = {}

local random = Random.new(77)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function model(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- Cône fait de cylindres empilés de plus en plus petits.
local function cone(
	base: Vector3,
	height: number,
	diameter: number,
	color: Color3,
	steps: number,
	parent: Instance
)
	-- Pyramide à marches (style blocs à picots).
	for i = 0, steps - 1 do
		local t = i / steps
		local d = diameter * (1 - t)
		local h = height / steps
		part({
			Size = Vector3.new(d, h, d),
			Position = base + Vector3.new(0, h * i + h / 2, 0),
			Color = color,
		}, parent)
	end
end

-- Feuillage en cubes.
local function voxelCanopy(center: Vector3, size: number, color: Color3, parent: Instance)
	-- Feuillage rond et brillant (style bonbon) : une grosse boule et des boules autour.
	Build.candy(center, Vector3.new(size, size * 0.85, size), color, parent)
	for _ = 1, 5 do
		local angle = random:NextNumber(0, math.pi * 2)
		Build.candy(
			center
				+ Vector3.new(
					math.cos(angle) * size * 0.4,
					random:NextNumber(-0.1, 0.3) * size,
					math.sin(angle) * size * 0.4
				),
			Vector3.one * size * random:NextNumber(0.45, 0.6),
			color:Lerp(Color3.new(1, 1, 1), random:NextNumber(0, 0.15)),
			parent
		)
	end
end

------------------------------------------------------------------------
-- Monde des coffres
------------------------------------------------------------------------

local function lamp(position: Vector3, parent: Instance)
	part({
		Size = Vector3.new(1, 8, 1),
		Position = position + Vector3.new(0, 4, 0),
		Color = rgb(70, 70, 90),
	}, parent)
	local bulb = part({
		Size = Vector3.new(2, 2, 2),
		Position = position + Vector3.new(0, 8.8, 0),
		Color = rgb(255, 235, 160),
		Material = Enum.Material.Neon,
	}, parent)
	Build.light(bulb, rgb(255, 220, 150), 22, 1.2)
end

local function windmill(position: Vector3, parent: Instance)
	local m = model("Moulin", parent)
	local white = rgb(250, 245, 235)
	local red = rgb(230, 90, 80)
	-- Tour ronde en deux étages, bande rouge et toit pointu lisse.
	Build.gloss(cylinder(position + Vector3.new(0, 10, 0), 20, 14, white, m), 0.08)
	Build.gloss(cylinder(position + Vector3.new(0, 24, 0), 8, 11, white, m), 0.08)
	cylinder(position + Vector3.new(0, 20.2, 0), 0.8, 14.6, red, m).CanCollide = false
	Build.cone(position + Vector3.new(0, 28, 0), 11, 7.5, red, m, 14)
	Build.gloss(ball(position + Vector3.new(0, 39, 0), 1.8, rgb(255, 220, 90), m), 0.2)
	part({
		Size = Vector3.new(4, 7, 1),
		Position = position + Vector3.new(0, 3.5, -6.8),
		Color = rgb(150, 100, 60),
	}, m)
	for _, x in { -6.95, 6.95 } do
		part({
			Size = Vector3.new(0.6, 2.8, 2.4),
			Position = position + Vector3.new(x, 12, 0),
			Color = rgb(170, 225, 255),
			Material = Enum.Material.Glass,
		}, m)
	end
	-- Axe et ailes (elles tournent autour de leur axe : SpinAxis = "Z").
	part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3, 1.2, 1.2),
		CFrame = CFrame.new(position + Vector3.new(0, 24, -6.5))
			* CFrame.Angles(0, math.rad(90), 0),
		Color = rgb(120, 80, 50),
	}, m)
	local blades = model("Ailes", m)
	local hub = position + Vector3.new(0, 24, -8.2)
	local hubPart = ball(hub, 3, rgb(150, 100, 60), blades)
	for i = 0, 3 do
		local angle = i * math.pi / 2
		part({
			Size = Vector3.new(3, 14, 0.4),
			CFrame = CFrame.new(hub) * CFrame.Angles(0, 0, angle) * CFrame.new(0, 8, 0),
			Color = rgb(255, 255, 255),
		}, blades)
		part({
			Size = Vector3.new(0.5, 14, 0.5),
			CFrame = CFrame.new(hub) * CFrame.Angles(0, 0, angle) * CFrame.new(-1.5, 8, 0),
			Color = red,
			CanCollide = false,
		}, blades)
	end
	blades.PrimaryPart = hubPart
	blades:SetAttribute("SpinAxis", "Z")
	Build.spin(blades, 0.6)
end

local function balloon(position: Vector3, color: Color3, parent: Instance)
	local m = model("Montgolfiere", parent)
	local envelope = Build.candy(position, Vector3.new(13, 15, 13), color, m)
	-- Bande blanche autour du ballon.
	Build.candy(position + Vector3.new(0, -1, 0), Vector3.new(13.6, 3, 13.6), rgb(255, 255, 255), m)
	for _, x in { -2.5, 2.5 } do
		Build.candyStick(position + Vector3.new(x, -10, 0), 5, 0.3, rgb(90, 70, 50), m)
	end
	Build.candyStick(position + Vector3.new(0, -13.5, 0), 3, 5, rgb(200, 140, 80), m)
	m.PrimaryPart = envelope
	Build.float(m, 3)
end

-- Étangs : un vrai trou dans le sol, rempli d'eau (l'eau du terrain Roblox : on peut nager
-- et plonger). Landmarks.build renvoie la liste des trous ; WorldSystem découpe le sol là.
export type Hole = { center: Vector3, half: number }
local holes: { Hole } = {}

local POND_DEPTH = 10
local POND_SIDES = 20
local POND_WALL = 1.2

local function pond(position: Vector3, size: number, parent: Instance, shore: Color3?)
	local m = model("Etang", parent)
	local r = size / 2
	local half = r + POND_WALL + 0.6 -- demi-côté du trou carré découpé dans le sol
	local outer = half * math.sqrt(2) + 1.5 -- la plage recouvre les coins du trou
	local sand = shore or rgb(240, 220, 165)
	local step = math.pi * 2 / POND_SIDES
	for i = 0, POND_SIDES - 1 do
		local turn = CFrame.new(position) * CFrame.Angles(0, i * step, 0)
		-- Mur du bassin (sous l'eau).
		part({
			Name = "Bassin",
			Size = Vector3.new(
				2 * (r + POND_WALL) * math.tan(step / 2) + 0.2,
				POND_DEPTH,
				POND_WALL
			),
			CFrame = turn * CFrame.new(0, -POND_DEPTH / 2 - 1, -(r + POND_WALL / 2)),
			Color = rgb(120, 170, 180),
		}, m)
		-- Plage autour de l'eau (elle cache le bord du trou).
		part({
			Name = "Plage",
			Size = Vector3.new(2 * outer * math.tan(step / 2) + 0.2, 1.1, outer - r),
			CFrame = turn * CFrame.new(0, -0.45, -(r + outer) / 2),
			Color = sand,
		}, m)
	end
	local floorSize = 2 * (r + POND_WALL) / math.cos(step / 2) + 1
	part({
		Name = "Fond",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, floorSize, floorSize),
		CFrame = CFrame.new(position + Vector3.new(0, -POND_DEPTH - 1.5, 0))
			* CFrame.Angles(0, 0, math.rad(90)),
		Color = rgb(235, 215, 160),
	}, m)
	-- L'eau : une surface plate et solide, un peu sous le bord (liste de Nephos du 15/12 :
	-- « l'eau doit être plate, bug de collision ». L'eau du terrain faisait des bosses et on
	-- restait coincé dedans).
	WorldProps.flatWater(position + Vector3.new(0, -0.7, 0), 2 * (r + POND_WALL) + 0.4, m)
	local bottom = -POND_DEPTH - 1 -- fond du bassin (cailloux et algues, vus à travers l'eau)
	-- Nénuphars sur l'eau, cailloux et algues au fond, rochers sur la plage.
	for _ = 1, math.floor(size / 6) do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(0.25, 0.7) * r
		local spot = position
			+ Vector3.new(math.cos(angle) * distance, -0.55, math.sin(angle) * distance)
		oval(spot, Vector3.new(3.2, 0.25, 3.2), rgb(90, 190, 90), m).CanCollide = false
		if random:NextNumber() < 0.4 then
			WorldProps.blockFlower(spot + Vector3.new(0.4, 0, 0.2), rgb(255, 150, 200), m, 0.7)
		end
	end
	for _ = 1, 6 do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(0, 0.8) * r
		WorldProps.pebble(
			position
				+ Vector3.new(math.cos(angle) * distance, bottom + 0.3, math.sin(angle) * distance),
			random:NextNumber(1, 2.4),
			if random:NextNumber() < 0.5 then rgb(150, 152, 165) else rgb(215, 170, 135),
			m
		)
	end
	for _ = 1, 5 do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(0.2, 0.85) * r
		local height = random:NextNumber(3, 6)
		local weed = Build.candyStick(
			position
				+ Vector3.new(
					math.cos(angle) * distance,
					bottom + height / 2,
					math.sin(angle) * distance
				),
			height,
			0.5,
			rgb(60, 170, 90),
			m
		)
		weed.CanCollide = false
	end
	for _ = 1, 6 do
		local angle = random:NextNumber(0, math.pi * 2)
		local diameter = random:NextNumber(2, 3.5)
		WorldProps.pebble(
			position
				+ Vector3.new(math.cos(angle), 0, math.sin(angle)) * (r + 2.5)
				+ Vector3.new(0, diameter * 0.25, 0),
			diameter,
			rgb(120, 123, 138),
			m
		)
	end
	table.insert(holes, { center = position, half = half })
end

local function ancientTree(position: Vector3, parent: Instance)
	local m = model("ArbreAncien", parent)
	part({
		Size = Vector3.new(9, 36, 9),
		Position = position + Vector3.new(0, 18, 0),
		Color = rgb(120, 80, 50),
	}, m)
	for i = 0, 3 do
		local angle = i / 4 * math.pi * 2
		part({
			Size = Vector3.new(3, 3, 10),
			CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0))
				* CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 0, 7),
			Color = rgb(110, 75, 45),
		}, m)
	end
	voxelCanopy(position + Vector3.new(0, 40, 0), 32, rgb(90, 195, 80), m)
	voxelCanopy(position + Vector3.new(14, 34, 6), 16, rgb(120, 210, 75), m)
	voxelCanopy(position + Vector3.new(-13, 35, -7), 18, rgb(70, 180, 95), m)
	-- Lucioles.
	local glow = part({
		Size = Vector3.one,
		Position = position + Vector3.new(0, 30, 0),
		Transparency = 1,
		CanCollide = false,
	}, m)
	Build.particles(glow, rgb(255, 250, 140), {
		Rate = 6,
		Speed = NumberRange.new(0.5, 1.5),
		Lifetime = NumberRange.new(3, 5),
	})
end

-- Salle décorée à l'intérieur des pyramides : sol en damier, tapis, colonnes, sarcophage,
-- trésors, statues de chats, vases, torches et frises lumineuses.
-- mode = "eggs" : le milieu et le fond restent libres pour des œufs (plus utilisé depuis
-- que les œufs admin sont retirés, 20/12). mode = "temple" (Red Canyon) : le Temple
-- de Midas, pas de sarcophage sur l'estrade (le présentoir du pet Midas Cursed y est posé
-- par TempleSystem, et l'autel du rituel au milieu).
local SAND_LIGHT = rgb(240, 215, 150)
local SAND_DARK = rgb(215, 180, 110)
local TURQUOISE = rgb(40, 200, 200)
local GOLD = rgb(255, 205, 60)
local CAT = rgb(40, 34, 50)

local function pyramidRoom(position: Vector3, m: Model, mode: string?)
	local withEgg = mode == "eggs"
	local tile = 10
	for ix = -3, 2 do
		for iz = -3, 2 do
			part({
				Size = Vector3.new(tile, 0.4, tile),
				Position = position + Vector3.new((ix + 0.5) * tile, 0.2, (iz + 0.5) * tile),
				Color = if (ix + iz) % 2 == 0 then SAND_LIGHT else SAND_DARK,
			}, m)
		end
	end
	-- Tapis rouge bordé d'or, de la porte jusqu'à l'œuf (ou jusqu'au sarcophage).
	local carpetEnd = if withEgg then -9 else 13
	local length = carpetEnd + 34
	part({
		Size = Vector3.new(7, 0.2, length),
		Position = position + Vector3.new(0, 0.5, -34 + length / 2),
		Color = rgb(190, 40, 60),
		CanCollide = false,
	}, m)
	for _, x in { -3.8, 3.8 } do
		part({
			Size = Vector3.new(0.6, 0.22, length),
			Position = position + Vector3.new(x, 0.51, -34 + length / 2),
			Color = GOLD,
			CanCollide = false,
		}, m)
	end
	-- Colonnes peintes le long du tapis.
	for _, z in { -24, -10, 4 } do
		for _, x in { -11, 11 } do
			local base = position + Vector3.new(x, 0.4, z)
			part({
				Size = Vector3.new(4, 1, 4),
				Position = base + Vector3.new(0, 0.5, 0),
				Color = SAND_DARK,
			}, m)
			Build.gloss(cylinder(base + Vector3.new(0, 10, 0), 18.6, 3, SAND_LIGHT, m), 0.05)
			for _, y in { 4, 14 } do
				cylinder(base + Vector3.new(0, y, 0), 0.8, 3.3, TURQUOISE, m).CanCollide = false
			end
			Build.gloss(
				part({
					Size = Vector3.new(4.4, 1, 4.4),
					Position = base + Vector3.new(0, 19.1, 0),
					Color = GOLD,
				}, m),
				0.2
			)
		end
	end
	-- Sarcophage doré sur une estrade, au fond (pas dans les pyramides des admins ni du temple).
	local back = position + Vector3.new(0, 0.4, 20)
	if mode ~= "eggs" then
		part({
			Size = Vector3.new(14, 1.2, 10),
			Position = back + Vector3.new(0, 0.6, 0),
			Color = SAND_DARK,
		}, m)
	end
	if mode == nil then
		Build.gloss(
			part({
				Size = Vector3.new(6, 3, 9),
				Position = back + Vector3.new(0, 2.7, 0),
				Color = GOLD,
			}, m),
			0.25
		)
		part({
			Size = Vector3.new(5.2, 1, 8.2),
			Position = back + Vector3.new(0, 4.7, 0),
			Color = TURQUOISE,
		}, m)
		for _, z in { -3, 0, 3 } do
			part({
				Size = Vector3.new(5.4, 0.4, 0.6),
				Position = back + Vector3.new(0, 5.25, z),
				Color = GOLD,
				CanCollide = false,
			}, m)
		end
	end
	-- Statues de chats noirs de chaque côté du sarcophage (ils regardent la porte).
	for _, x in { -10, 10 } do
		local cat = position + Vector3.new(x, 0.4, 18)
		Build.gloss(
			part({
				Size = Vector3.new(2.8, 1, 2.8),
				Position = cat + Vector3.new(0, 0.5, 0),
				Color = GOLD,
			}, m),
			0.2
		)
		Build.gloss(oval(cat + Vector3.new(0, 3, 0.3), Vector3.new(2.4, 3.6, 2.8), CAT, m), 0.15)
		Build.gloss(ball(cat + Vector3.new(0, 5.4, -0.2), 2, CAT, m), 0.15)
		cylinder(cat + Vector3.new(0, 4.5, 0.1), 0.4, 2.3, GOLD, m).CanCollide = false
		for _, side in { -1, 1 } do
			part({
				Size = Vector3.new(0.5, 0.9, 0.3),
				CFrame = CFrame.new(cat + Vector3.new(side * 0.55, 6.4, -0.2))
					* CFrame.Angles(0, 0, -side * 0.35),
				Color = CAT,
				CanCollide = false,
			}, m)
			local eye =
				ball(cat + Vector3.new(side * 0.4, 5.6, -1.15), 0.4, rgb(120, 255, 200), m, false)
			eye.Material = Enum.Material.Neon
		end
	end
	-- Tas de trésor (pièces et pierres précieuses) dans les coins du fond.
	for _, x in { -19, 19 } do
		local pile = position + Vector3.new(x, 0.4, 20)
		Build.candy(pile + Vector3.new(0, 1, 0), Vector3.new(7, 3, 6), GOLD, m)
		for k = 1, 6 do
			local angle = k / 6 * math.pi * 2
			cylinder(
				pile
					+ Vector3.new(
						math.cos(angle) * 3.6,
						0.15 + (k % 2) * 0.3,
						math.sin(angle) * 3.2
					),
				0.25,
				1.6,
				GOLD,
				m
			).CanCollide =
				false
		end
		for k = 1, 3 do
			local gem = ball(
				pile + Vector3.new(-2 + k * 1.2, 2.3, random:NextNumber(-1, 1)),
				1,
				({ rgb(255, 60, 90), rgb(60, 200, 255), rgb(120, 255, 120) })[k],
				m,
				false
			)
			gem.Material = Enum.Material.Neon
		end
	end
	-- Vases le long des murs.
	for _, spot in
		{ Vector2.new(-26, -18), Vector2.new(26, -18), Vector2.new(-26, 2), Vector2.new(26, 2) }
	do
		local vase = position + Vector3.new(spot.X, 0.4, spot.Y)
		Build.candy(vase + Vector3.new(0, 1.6, 0), Vector3.new(2.6, 3.2, 2.6), rgb(205, 115, 65), m)
		cylinder(vase + Vector3.new(0, 3.6, 0), 1.2, 1.2, rgb(205, 115, 65), m)
		cylinder(vase + Vector3.new(0, 1.8, 0), 0.5, 2.7, TURQUOISE, m).CanCollide = false
	end
	-- Torches.
	for _, x in { -24, 24 } do
		for _, z in { -28, 12 } do
			part({
				Size = Vector3.new(1, 6, 1),
				Position = position + Vector3.new(x, 3.4, z),
				Color = rgb(90, 60, 40),
			}, m)
			local flame = ball(position + Vector3.new(x, 7, z), 1.6, rgb(255, 170, 50), m, false)
			flame.Material = Enum.Material.Neon
			Build.light(flame, rgb(255, 180, 90), 22, 1.6)
			Build.particles(flame, rgb(255, 150, 50), { Rate = 10, Speed = NumberRange.new(1, 2) })
		end
	end
	-- Frises de hiéroglyphes lumineux sur les murs et soleil doré au plafond.
	for _, side in { -1, 1 } do
		part({
			Size = Vector3.new(0.3, 1.2, 40),
			Position = position + Vector3.new(side * 26.3, 12, 0),
			Color = TURQUOISE:Lerp(rgb(255, 255, 255), 0.3),
			Material = Enum.Material.Neon,
		}, m)
	end
	for i = -4, 4 do
		part({
			Size = Vector3.new(1.4, 1.4, 0.3),
			CFrame = CFrame.new(position + Vector3.new(i * 4, 12, 26.3))
				* CFrame.Angles(0, 0, math.rad(45)),
			Color = if i % 2 == 0 then GOLD else TURQUOISE,
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, m)
	end
	local sun = ball(
		position + Vector3.new(0, 18, if withEgg then 8 else 0),
		3,
		rgb(255, 220, 120),
		m,
		false
	)
	sun.Material = Enum.Material.Neon
	Build.light(sun, rgb(255, 215, 150), 45, 1.4)
end

-- Pyramide à marches, creuse, avec sa salle décorée (porte côté -Z). mode : voir pyramidRoom.
local function pyramid(position: Vector3, parent: Instance, mode: string?)
	local m = model("Pyramide", parent)
	-- Place à garder libre devant la porte (un cactus la bouchait, vu le 21/12 ; WorldSystem).
	m:SetAttribute("Devant", position + Vector3.new(0, 0, -52))
	local layers = 10
	local roomLayers = 4 -- 4 étages de 5 = salle de 20 de haut
	for i = 0, layers - 1 do
		local size = 80 - i * 7.5
		local color = if i % 2 == 0 then rgb(240, 205, 120) else rgb(225, 190, 105)
		local y = 2.5 + i * 5
		if i < roomLayers then
			-- Murs épais autour de la salle, avec une porte dans le mur -Z.
			local thick = 6
			for _, side in { -1, 1 } do
				part({
					Size = Vector3.new(thick, 5, size),
					Position = position + Vector3.new(side * (size - thick) / 2, y, 0),
					Color = color,
				}, m)
			end
			part({
				Size = Vector3.new(size - thick * 2, 5, thick),
				Position = position + Vector3.new(0, y, (size - thick) / 2),
				Color = color,
			}, m)
			local door = 10
			if i < 2 then
				for _, side in { -1, 1 } do
					local w = (size - thick * 2 - door) / 2
					part({
						Size = Vector3.new(w, 5, thick),
						Position = position
							+ Vector3.new(side * (door / 2 + w / 2), y, -(size - thick) / 2),
						Color = color,
					}, m)
				end
			else
				part({
					Size = Vector3.new(size - thick * 2, 5, thick),
					Position = position + Vector3.new(0, y, -(size - thick) / 2),
					Color = color,
				}, m)
			end
		else
			-- Décalé de 0,03 : le plafond ne tremble plus contre le haut des murs (contrôle
			-- du 20/12, faces au même niveau à y = 20).
			part({
				Size = Vector3.new(size, 5, size),
				Position = position + Vector3.new(0, y + 0.03 * (i - roomLayers + 1), 0),
				Color = color,
			}, m)
		end
	end
	local top = part({
		Size = Vector3.new(5, 5, 5),
		Position = position + Vector3.new(0, 53, 0),
		Color = rgb(255, 215, 70),
		Material = Enum.Material.Neon,
	}, m)
	Build.particles(top, rgb(255, 220, 100), { Rate = 8 })
	-- Entrée finie (capture de Nephos du 15/12 : « la porte n'est pas finie ») : un couloir
	-- avec deux murs et un toit, de la face de la pyramide jusqu'à la salle. Avant, on
	-- voyait les marches en escalier à travers l'ouverture.
	local entrance = rgb(215, 175, 95)
	-- (Murs à 5,95 et cadre à 5,5 : pas au même niveau que le mur de la pyramide, à 5.)
	for _, side in { -1, 1 } do
		part({
			Size = Vector3.new(2, 12, 8.5),
			Position = position + Vector3.new(side * 5.95, 6, -37.25),
			Color = entrance,
		}, m)
	end
	part({
		Size = Vector3.new(14, 2.4, 8.5),
		Position = position + Vector3.new(0, 12.6, -37.25),
		Color = entrance,
	}, m)
	-- Petit fronton en marches au-dessus de l'entrée.
	part({
		Size = Vector3.new(10, 1.6, 3),
		Position = position + Vector3.new(0, 14.6, -40),
		Color = rgb(240, 205, 120),
	}, m)
	part({
		Size = Vector3.new(5, 1.6, 3),
		Position = position + Vector3.new(0, 16.2, -40),
		Color = rgb(255, 215, 70),
		Material = Enum.Material.Neon,
	}, m)
	-- Cadre doré autour de la porte.
	for _, x in { -5.5, 5.5 } do
		part({
			Size = Vector3.new(1.2, 11.4, 1.2),
			Position = position + Vector3.new(x, 5.7, -41.7),
			Color = GOLD,
		}, m)
	end
	part({
		Size = Vector3.new(14.4, 1.4, 1.4),
		Position = position + Vector3.new(0, 11.4, -41.7),
		Color = GOLD,
	}, m)
	pyramidRoom(position, m, mode)
end

-- Palmier : tronc courbé en anneaux, grandes feuilles qui retombent et noix de coco.
local function palm(position: Vector3, parent: Instance)
	local m = model("Palmier", parent)
	local lean = random:NextNumber(0, math.pi * 2)
	local dir = Vector3.new(math.cos(lean), 0, math.sin(lean))
	local side = dir:Cross(Vector3.yAxis).Unit
	local barkA, barkB = rgb(195, 145, 90), rgb(165, 120, 75)
	local p = position + Vector3.new(0, 0.1, 0)
	local segments = random:NextInteger(6, 8)
	for i = 0, segments - 1 do
		local axis = (Vector3.yAxis * math.cos(i * 0.08) + dir * math.sin(i * 0.08)).Unit
		local diameter = 2.4 - i * 0.1
		Build.gloss(
			part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2.3, diameter, diameter),
				CFrame = CFrame.fromMatrix(p + axis * 1.1, axis, side),
				Color = if i % 2 == 0 then barkA else barkB,
			}, m),
			0.05
		)
		-- Anneau plus foncé à chaque jointure.
		part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.5, diameter + 0.35, diameter + 0.35),
			CFrame = CFrame.fromMatrix(p + axis * 2.2, axis, side),
			Color = rgb(135, 95, 60),
			CanCollide = false,
		}, m)
		p += axis * 2.2
	end
	local top = p
	Build.candy(top, Vector3.one * 2.4, rgb(90, 160, 70), m)
	local greens = { rgb(70, 185, 80), rgb(90, 200, 85), rgb(60, 170, 75) }
	for k = 0, 6 do
		local angle = k / 7 * math.pi * 2 + random:NextNumber(-0.2, 0.2)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local q = top
		local color = greens[k % 3 + 1]
		for s, pitch in { 25, -15, -50 } do
			local length = ({ 4.2, 4, 3.2 })[s]
			local width = ({ 2.6, 2.4, 1.6 })[s]
			local d = (out * math.cos(math.rad(pitch)) + Vector3.yAxis * math.sin(math.rad(pitch))).Unit
			local center = q + d * (length / 2)
			local leaf = oval(
				center,
				Vector3.new(width, 0.35, length + 0.8),
				if s == 3 then color:Lerp(rgb(255, 255, 200), 0.2) else color,
				m
			)
			Build.gloss(leaf, 0.08)
			leaf.CFrame = CFrame.lookAt(center, center + d)
			leaf.CanCollide = false
			q += d * length
		end
	end
	for k = 0, 2 do
		local angle = k / 3 * math.pi * 2 + 0.5
		Build.candy(
			top + Vector3.new(math.cos(angle) * 1.1, -1.2, math.sin(angle) * 1.1),
			Vector3.one * 1.3,
			rgb(110, 75, 45),
			m,
			false
		)
	end
end
Landmarks.palm = palm

local function oasis(position: Vector3, parent: Instance)
	local m = model("Oasis", parent)
	pond(position, 30, m)
	for i = 0, 5 do
		local angle = i / 6 * math.pi * 2 + 0.3
		palm(position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 21, m)
	end
end

-- Château de glace : donjon blanc-bleu avec créneaux, grande tour, 4 tours rondes à toits
-- pointus, porte, fenêtres lumineuses et cristaux. Il regarde la route (+X).
local function iceCastle(position: Vector3, parent: Instance)
	local m = model("ChateauDeGlace", parent)
	local base = CFrame.lookAt(position, position + Vector3.xAxis)
	local ice = rgb(210, 240, 255)
	local iceDark = rgb(150, 205, 245)
	local roof = rgb(90, 150, 255)
	local glow = rgb(150, 235, 255)
	local function block(size: Vector3, offset: Vector3, color: Color3, collide: boolean?): Part
		return Build.gloss(
			part({
				Size = size,
				CFrame = base * CFrame.new(offset),
				Color = color,
				CanCollide = collide ~= false,
			}, m),
			0.15
		)
	end
	local function at(offset: Vector3): Vector3
		return (base * CFrame.new(offset)).Position
	end
	block(Vector3.new(52, 2, 44), Vector3.new(0, 1, 0), iceDark)
	block(Vector3.new(40, 18, 32), Vector3.new(0, 11, 0), ice)
	block(Vector3.new(38, 0.4, 30), Vector3.new(0, 20.2, 0), rgb(250, 252, 255)) -- neige
	-- Créneaux.
	for x = -18, 18, 6 do
		for _, z in { -15, 15 } do
			block(Vector3.new(3, 3, 2), Vector3.new(x, 21.5, z), iceDark)
		end
	end
	for z = -9, 9, 6 do
		for _, x in { -19, 19 } do
			block(Vector3.new(2, 3, 3), Vector3.new(x, 21.5, z), iceDark)
		end
	end
	-- Grande tour au milieu avec son étoile.
	Build.gloss(cylinder(at(Vector3.new(0, 29, 3)), 18, 16, ice, m), 0.15)
	cylinder(at(Vector3.new(0, 38.4, 3)), 0.8, 18, iceDark, m)
	Build.cone(at(Vector3.new(0, 38.8, 3)), 16, 9.5, roof, m, 16)
	local star = ball(at(Vector3.new(0, 56.5, 3)), 3.5, glow, m, false)
	star.Material = Enum.Material.Neon
	Build.particles(star, rgb(220, 245, 255), { Rate = 10 })
	Build.light(star, rgb(180, 230, 255), 40, 2)
	for _, y in { 26, 32 } do
		local window = block(Vector3.new(2, 3, 0.4), Vector3.new(0, y, 3 - 8.05), glow, false)
		window.Material = Enum.Material.Neon
	end
	-- 4 tours rondes aux coins.
	for _, corner in
		{
			Vector3.new(-20, 0, -16),
			Vector3.new(20, 0, -16),
			Vector3.new(-20, 0, 16),
			Vector3.new(20, 0, 16),
		}
	do
		Build.gloss(cylinder(at(corner + Vector3.new(0, 16, 0)), 28, 10, ice, m), 0.15)
		cylinder(at(corner + Vector3.new(0, 30.3, 0)), 0.8, 11.5, iceDark, m)
		Build.cone(at(corner + Vector3.new(0, 30.7, 0)), 11, 6.2, roof, m, 14)
		local tip = ball(at(corner + Vector3.new(0, 42.2, 0)), 1.6, glow, m, false)
		tip.Material = Enum.Material.Neon
		local facing = math.sign(corner.Z) * 5.05
		for _, y in { 12, 22 } do
			local window =
				block(Vector3.new(1.8, 3.2, 0.4), corner + Vector3.new(0, y, facing), glow, false)
			window.Material = Enum.Material.Neon
		end
	end
	-- Porte en arc.
	block(Vector3.new(12, 14, 1), Vector3.new(0, 9, -16.3), iceDark)
	local doorColor = rgb(70, 120, 200)
	part({
		Size = Vector3.new(8, 10, 1),
		CFrame = base * CFrame.new(0, 7, -16.6),
		Color = doorColor,
	}, m)
	part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.94, 8, 8),
		CFrame = base * CFrame.new(0, 12, -16.6) * CFrame.Angles(0, math.rad(90), 0),
		Color = doorColor,
	}, m)
	-- Fenêtres lumineuses du donjon.
	for _, x in { -14, 14 } do
		for _, y in { 8, 15 } do
			local window = block(Vector3.new(2.4, 3.6, 0.4), Vector3.new(x, y, -16.1), glow, false)
			window.Material = Enum.Material.Neon
		end
	end
	for _, x in { -20.1, 20.1 } do
		for _, z in { -6, 6 } do
			local window = block(Vector3.new(0.4, 3.6, 2.4), Vector3.new(x, 12, z), glow, false)
			window.Material = Enum.Material.Neon
		end
	end
	-- Allée de glace vers la route et cristaux devant le château.
	block(Vector3.new(8, 0.3, 48), Vector3.new(0, 0.15, -46), iceDark)
	for _, x in { -24, 24 } do
		for k = 1, 3 do
			local height = random:NextNumber(4, 9)
			local shard = part({
				Size = Vector3.new(1.8, height, 1.8),
				CFrame = base * CFrame.new(
					x + random:NextNumber(-2, 2),
					height / 2 - 0.5,
					-24 + random:NextNumber(-2, 2)
				) * CFrame.Angles(
					random:NextNumber(-0.35, 0.35),
					k,
					random:NextNumber(-0.35, 0.35)
				),
				Color = glow,
				Material = Enum.Material.Glass,
				Transparency = 0.15,
			}, m)
			Build.gloss(shard, 0.3).Material = Enum.Material.Glass
		end
	end
end

local function igloo(position: Vector3, parent: Instance)
	local m = model("Igloo", parent)
	oval(position, Vector3.new(22, 18, 22), rgb(245, 250, 255), m)
	oval(position + Vector3.new(0, 0, -10), Vector3.new(8, 10, 8), rgb(235, 245, 255), m)
end

-- Petit bâtiment de la place (boutique, atelier...). Toucher E devant la porte ouvre
-- la fenêtre correspondante (le client lit l'attribut "OpenPanel" de l'invite).
-- Petite astuce sous le nom de chaque bâtiment.
local HINTS: { [string]: string } = {
	shop = "Passes, boosts and Robux eggs!",
	upgrades = "Run faster, crack faster!",
	pets = "Equip and sell your pets!",
	fuse = "Fuse 10 pets into a better one!",
	trails = "Cool trails behind you!",
}

-- Réglages facultatifs du rond lumineux :
--   lighten : mélange de la couleur avec du blanc (0,35 par défaut, 0 = couleur pure) ;
--   labelOn / labelOffset : pièce qui porte le nom flottant, et sa hauteur (par défaut : le
--   rond, 7 studs au-dessus). Utile quand le nom cacherait le bâtiment vu depuis le rond.
type PadOptions = { lighten: number?, labelOn: BasePart?, labelOffset: Vector3? }

-- Rond lumineux posé au sol (avec son nom au-dessus) : on s'y place et on appuie sur E pour
-- ouvrir la fenêtre `panel` (le client lit l'attribut "OpenPanel" du ProximityPrompt).
local function panelPad(
	at: CFrame,
	color: Color3,
	title: string,
	panel: string,
	actionText: string,
	parent: Instance,
	options: PadOptions?
)
	local lighten = if options and options.lighten then options.lighten else 0.35
	local pad = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 10, 10),
		CFrame = at * CFrame.Angles(0, 0, math.rad(90)),
		Color = color:Lerp(rgb(255, 255, 255), lighten),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Transparency = 0.15,
	}, parent)
	Build.particles(pad, color:Lerp(rgb(255, 255, 255), 0.5), {
		Rate = 6,
		EmissionDirection = Enum.NormalId.Right,
		Speed = NumberRange.new(1, 2),
		Lifetime = NumberRange.new(1, 1.5),
	})
	-- Nom en 2 lignes au-dessus du rond : le titre en couleur, puis une petite astuce.
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(240, 62)
	billboard.StudsOffset = if options and options.labelOffset
		then options.labelOffset
		else Vector3.new(0, 7, 0)
	billboard.MaxDistance = 80
	billboard.LightInfluence = 0
	billboard.Parent = if options and options.labelOn then options.labelOn else pad
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.fromScale(1, 0.6)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.TextScaled = true
	titleLabel.TextColor3 = color:Lerp(rgb(255, 255, 255), 0.25)
	titleLabel.Text = string.upper(string.sub(title, 1, 1)) .. string.lower(string.sub(title, 2))
	titleLabel.Parent = billboard
	local titleStroke = Instance.new("UIStroke")
	titleStroke.Color = rgb(45, 30, 70)
	titleStroke.Thickness = 3
	titleStroke.Parent = titleLabel
	local hint = Instance.new("TextLabel")
	hint.Position = UDim2.fromScale(0, 0.6)
	hint.Size = UDim2.fromScale(1, 0.4)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.FredokaOne
	hint.TextScaled = true
	hint.TextColor3 = rgb(255, 255, 255)
	hint.Text = HINTS[panel] or ""
	hint.Parent = billboard
	local hintStroke = Instance.new("UIStroke")
	hintStroke.Color = rgb(45, 30, 70)
	hintStroke.Thickness = 2
	hintStroke.Parent = hint
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = title
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OpenPanel", panel)
	prompt.Parent = pad
end

local function shopBuilding(
	position: Vector3,
	lookAt: Vector3,
	title: string,
	panel: string,
	wallColor: Color3,
	roofColor: Color3,
	parent: Instance
)
	local m = model(`Batiment_{panel}`, parent)
	local base = CFrame.lookAt(position, Vector3.new(lookAt.X, position.Y, lookAt.Z))
	local white = rgb(255, 255, 255)
	part({
		Size = Vector3.new(22, 1, 18),
		CFrame = base * CFrame.new(0, 0.5, 0),
		Color = rgb(200, 180, 150),
	}, m)
	part(
		{ Size = Vector3.new(20, 12, 16), CFrame = base * CFrame.new(0, 7, 0), Color = wallColor },
		m
	)
	-- Toit en escalier rayé.
	for i = 0, 3 do
		part({
			Size = Vector3.new(23 - i * 4, 2, 19 - i * 3),
			CFrame = base * CFrame.new(0, 14 + i * 2, 0),
			Color = if i % 2 == 0 then roofColor else white,
		}, m)
	end
	-- Porte, fenêtres, auvent.
	part({
		Size = Vector3.new(5, 7, 0.6),
		CFrame = base * CFrame.new(0, 4.5, -8.1),
		Color = rgb(140, 95, 60),
	}, m)
	for _, x in { -6.5, 6.5 } do
		local window = part({
			Size = Vector3.new(4, 4, 0.6),
			CFrame = base * CFrame.new(x, 7.5, -8.1),
			Color = rgb(170, 225, 255),
		}, m)
		window.Material = Enum.Material.Glass
		part({
			Size = Vector3.new(5, 0.8, 1.2),
			CFrame = base * CFrame.new(x, 5.2, -8.5),
			Color = white,
		}, m)
	end
	for i = 0, 5 do
		part({
			Size = Vector3.new(3.4, 0.6, 4),
			CFrame = base
				* CFrame.new(-8.5 + i * 3.4, 12, -10)
				* CFrame.Angles(math.rad(-15), 0, 0),
			Color = if i % 2 == 0 then roofColor else white,
		}, m)
	end
	-- Grande enseigne en arc, bordée d'ampoules, comme une devanture de fête foraine.
	local gold = rgb(255, 200, 60)
	local signCenter = base * CFrame.new(0, 19.5, -10.2)
	Build.gloss(
		part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1, 12, 12),
			CFrame = signCenter * CFrame.Angles(0, math.rad(90), 0),
			Color = gold,
		}, m),
		0.2
	)
	Build.gloss(
		part({
			Shape = Enum.PartType.Cylinder,
			-- Dépasse de 0,1 devant ET derrière le disque doré (avant, l'arrière clignotait).
			Size = Vector3.new(1.2, 9.6, 9.6),
			CFrame = signCenter * CFrame.Angles(0, math.rad(90), 0),
			Color = roofColor,
		}, m),
		0.15
	)
	for i = 0, 12 do
		local angle = math.rad(-10 + i * 200 / 12)
		Build.ball(
			(signCenter * CFrame.new(math.cos(angle) * 5.6, math.sin(angle) * 5.6, -0.7)).Position,
			0.9,
			rgb(255, 245, 200),
			m,
			false
		).Material =
			Enum.Material.Neon
	end
	-- Plaque avec le nom, devant l'arc.
	local sign = part({
		Size = Vector3.new(9, 2.8, 0.4),
		CFrame = signCenter * CFrame.new(0, 0.5, -0.9),
		Color = rgb(150, 40, 40), -- planche opaque derrière le texte
		CanCollide = false,
	}, m)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = sign
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = rgb(255, 245, 200)
	text.TextStrokeTransparency = 0
	text.TextStrokeColor3 = rgb(120, 40, 20)
	text.Text = title
	text.Parent = gui
	-- Colonnes dorées et étoiles lumineuses de chaque côté de la porte.
	for _, x in { -3.6, 3.6 } do
		Build.gloss(
			Build.cylinder((base * CFrame.new(x, 4.5, -8.6)).Position, 9, 1.4, gold, m),
			0.2
		)
		for _, tilt in { 0, 45 } do
			part({
				Size = Vector3.new(1.6, 1.6, 0.4),
				CFrame = base
					* CFrame.new(x * 1.9, 10.5, -8.7 - tilt * 0.0006)
					* CFrame.Angles(0, 0, math.rad(tilt)),
				Color = rgb(255, 230, 90),
				Material = Enum.Material.Neon,
				CanCollide = false,
			}, m)
		end
	end
	-- Rond lumineux devant la porte : on s'y place et on appuie sur E.
	panelPad(base * CFrame.new(0, 0.3, -15), roofColor, title, panel, "Enter", m)
end

------------------------------------------------------------------------
-- Machine de fusion (place de la ville) : 10 pets identiques = 1 pet du niveau au-dessus.
-- Une cuve violette avec un dôme de verre (potion lumineuse et tourbillon qui tourne),
-- deux tubes de verre sur les côtés, les 4 niveaux en boules lumineuses sur le devant,
-- et une enseigne à ampoules. L'avant (-Z) regarde le centre de la ville.
------------------------------------------------------------------------

local function fusionMachine(position: Vector3, lookAt: Vector3, parent: Instance)
	local m = model("MachineFusion", parent)
	local base = CFrame.lookAt(position, Vector3.new(lookAt.X, position.Y, lookAt.Z))
	local purple = rgb(125, 75, 215)
	local dark = rgb(70, 40, 130)
	local gold = rgb(255, 200, 60)
	local pink = rgb(255, 110, 210)
	local cyan = rgb(90, 220, 255)
	local bulb = rgb(255, 245, 200)
	local function at(x: number, y: number, z: number): Vector3
		return (base * CFrame.new(x, y, z)).Position
	end

	-- Socle rond, bordé d'or.
	Build.gloss(cylinder(at(0, 0.6, 0), 1.2, 24, dark, m), 0.1)
	Build.gloss(cylinder(at(0, 1.5, 0), 0.6, 21, gold, m), 0.25)

	-- Cuve violette avec deux bandes dorées.
	Build.gloss(cylinder(at(0, 5.8, 0), 8, 12, purple, m), 0.15)
	for _, y in { 2.6, 9.1 } do
		Build.gloss(cylinder(at(0, y, 0), 0.7, 12.6, gold, m), 0.3)
	end

	-- Dôme de verre, avec la potion lumineuse dedans.
	local dome = ball(at(0, 9.8, 0), 11, rgb(190, 240, 255), m)
	dome.Material = Enum.Material.Glass
	dome.Transparency = 0.45
	local potion = ball(at(0, 9.8, 0), 6, pink, m, false)
	potion.Material = Enum.Material.Neon
	Build.light(potion, pink, 24, 2)
	Build.particles(potion, rgb(255, 190, 240), {
		Rate = 10,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(1.5, 3),
		Lifetime = NumberRange.new(0.8, 1.4),
		SpreadAngle = Vector2.new(35, 35),
	})
	-- Tourbillon de boules (couleurs des niveaux) qui tourne dans le dôme.
	local swirl = model("Tourbillon", m)
	local center = part({
		Name = "Centre",
		Size = Vector3.one * 0.5,
		CFrame = CFrame.new(at(0, 12.6, 0)),
		Transparency = 1,
		CanCollide = false,
	}, swirl)
	swirl.PrimaryPart = center
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local tierInfo = GameData.PetTiers[i % 4 + 1]
		local orb = ball(
			at(0, 0, 0) + Vector3.new(math.cos(angle) * 2.8, 11.6 + i * 0.3, math.sin(angle) * 2.8),
			0.9,
			if tierInfo then tierInfo.color else bulb,
			swirl,
			false
		)
		orb.Material = Enum.Material.Neon
	end
	Build.spin(swirl, 1.6)

	-- Deux tubes de verre sur les côtés : liquide doré à gauche, bleu à droite.
	for _, side in { -1, 1 } do
		local x = side * 8.6
		local color = if side < 0 then gold else cyan
		Build.gloss(cylinder(at(x, 2.2, 0), 0.8, 4.4, gold, m), 0.3)
		local tube = cylinder(at(x, 6.2, 0), 7.2, 3.6, rgb(200, 240, 255), m)
		tube.Material = Enum.Material.Glass
		tube.Transparency = 0.5
		local liquid = cylinder(at(x, 5.2, 0), 5, 2.8, color, m)
		liquid.Material = Enum.Material.Neon
		liquid.CanCollide = false
		Build.gloss(cylinder(at(x, 10.2, 0), 0.8, 4.4, gold, m), 0.3)
		ball(at(x, 11.1, 0), 1.2, color, m, false).Material = Enum.Material.Neon
		-- Tuyau doré entre le tube et la cuve.
		Build.gloss(
			part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(3.4, 1.4, 1.4),
				CFrame = base * CFrame.new(side * 6.6, 7.4, 0),
				Color = gold,
			}, m),
			0.3
		)
		-- Mât de l'enseigne, au-dessus du tube.
		Build.gloss(cylinder(at(x, 14.7, 0), 5.9, 0.7, gold, m), 0.3)
	end

	-- Panneau avant : les 4 niveaux de fusion en boules lumineuses, de gauche à droite.
	part({
		Size = Vector3.new(7.5, 2.4, 2.4),
		CFrame = base * CFrame.new(0, 5.2, -5.3),
		Color = dark,
	}, m)
	for tier = 1, 4 do
		local tierInfo = GameData.PetTiers[tier]
		ball(
			at(-2.7 + (tier - 1) * 1.8, 5.2, -6.5),
			1.1,
			if tierInfo then tierInfo.color else bulb,
			m,
			false
		).Material =
			Enum.Material.Neon
	end

	-- Enseigne à ampoules entre les deux mâts.
	part({
		Size = Vector3.new(17.6, 4, 0.4),
		CFrame = base * CFrame.new(0, 18.4, 0.15),
		Color = gold,
	}, m)
	local board = part({
		Size = Vector3.new(16.8, 3.2, 0.6),
		CFrame = base * CFrame.new(0, 18.4, 0),
		Color = purple,
	}, m)
	Build.label(
		board,
		"FUSION MACHINE",
		{ Enum.NormalId.Front, Enum.NormalId.Back },
		bulb,
		rgb(90, 20, 90)
	)
	for i = 0, 8 do
		for _, y in { 16.6, 20.2 } do
			for _, z in { -0.4, 0.4 } do
				ball(at(-7.2 + i * 1.8, y, z), 0.5, bulb, m, false).Material = Enum.Material.Neon
			end
		end
	end

	-- Rond lumineux rose vif devant la machine (vers le centre de la ville). Son nom flotte
	-- au-dessus de l'enseigne : au-dessus du rond, il cachait l'avant de la cuve.
	panelPad(
		base * CFrame.new(0, 0.3, -17.5),
		rgb(235, 40, 165),
		"FUSION MACHINE",
		"fuse",
		"Fuse",
		m,
		{ lighten = 0, labelOn = board, labelOffset = Vector3.new(0, 5, 0) }
	)
end

------------------------------------------------------------------------
-- Vallée des champignons
------------------------------------------------------------------------

local function crystalArch(position: Vector3, parent: Instance)
	local m = model("ArcheDeCristal", parent)
	local segments = 14
	for i = 0, segments do
		local angle = i / segments * math.pi
		local p = position + Vector3.new(math.cos(angle) * 25, math.sin(angle) * 25, 0)
		local crystal = part({
			Size = Vector3.new(5, 7, 5),
			CFrame = CFrame.new(p) * CFrame.Angles(0, random:NextNumber(0, 6), angle),
			Color = if i % 2 == 0 then rgb(190, 120, 255) else rgb(140, 220, 255),
			Material = Enum.Material.Neon,
			Transparency = 0.1,
		}, m)
		if i % 3 == 0 then
			Build.particles(crystal, crystal.Color, { Rate = 3 })
		end
	end
end

local function sporeOrb(position: Vector3, parent: Instance)
	local orb = ball(position, random:NextNumber(2, 4), rgb(150, 255, 220), parent, false)
	orb.Material = Enum.Material.Neon
	orb.Transparency = 0.2
	Build.light(orb, rgb(150, 255, 220), 14, 1)
	Build.float(orb, random:NextNumber(2, 5))
end

------------------------------------------------------------------------
-- Terres de lave
------------------------------------------------------------------------

local function volcano(position: Vector3, parent: Instance)
	local m = model("Volcan", parent)
	local height, radius = 92, 72
	-- Montagne en cône lisse.
	local slopes = Build.cone(position, height, radius, rgb(70, 55, 55), m, 20)
	-- Dôme de lave au sommet : il crache des boules de lave (HazardSystem) et y toucher tue.
	local crater = ball(position + Vector3.new(0, height - 7, 0), 18, rgb(255, 110, 30), m)
	crater.Material = Enum.Material.Neon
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
	-- Coulées de lave posées sur 4 faces du cône (elles tuent aussi).
	for i, slope in slopes do
		if i % 5 == 3 then
			local dir = ((slope.Position - position) * Vector3.new(1, 0, 1)).Unit
			local normal = (dir * height + Vector3.yAxis * radius).Unit
			local high = position + dir * 8 + Vector3.yAxis * height * (1 - 8 / radius)
			local low = position + dir * (radius - 2) + Vector3.yAxis * height * (2 / radius)
			local flow = part({
				Size = Vector3.new(5, 0.5, (high - low).Magnitude),
				CFrame = CFrame.lookAt((high + low) / 2 + normal * 0.35, low + normal * 0.35),
				Color = rgb(255, 120, 30),
				Material = Enum.Material.Neon,
				CanCollide = false,
			}, m)
			flow:SetAttribute("Deadly", true)
			CollectionService:AddTag(flow, "Lava")
		end
	end
end

local function obsidianSpike(position: Vector3, parent: Instance)
	local height = random:NextNumber(10, 25)
	part({
		Size = Vector3.new(4, height, 4),
		CFrame = CFrame.new(position + Vector3.new(0, height / 2 - 1, 0)) * CFrame.Angles(
			random:NextNumber(-0.25, 0.25),
			random:NextNumber(0, 6),
			random:NextNumber(-0.25, 0.25)
		),
		Color = rgb(40, 30, 50),
		Material = Enum.Material.Glass,
	}, parent)
end

local function brazier(position: Vector3, parent: Instance)
	cylinder(position + Vector3.new(0, 2, 0), 4, 3, rgb(60, 50, 55), parent)
	local bowl = cylinder(position + Vector3.new(0, 4.5, 0), 1, 5, rgb(90, 70, 70), parent)
	local fire = Instance.new("Fire")
	fire.Heat = 8
	fire.Size = 5
	fire.Parent = bowl
	Build.light(bowl, rgb(255, 150, 60), 20, 2)
end

------------------------------------------------------------------------
-- Jardin céleste VIP
------------------------------------------------------------------------

local function rainbow(position: Vector3, parent: Instance)
	local m = model("ArcEnCiel", parent)
	local colors = {
		rgb(255, 90, 90),
		rgb(255, 170, 60),
		rgb(255, 235, 80),
		rgb(110, 220, 110),
		rgb(90, 170, 255),
		rgb(170, 110, 255),
	}
	for band, color in colors do
		local radius = 60 - band * 3
		local segments = 24
		for i = 0, segments - 1 do
			local angle = (i + 0.5) / segments * math.pi
			part({
				Size = Vector3.new(3, radius * math.pi / segments + 0.5, 3),
				CFrame = CFrame.new(
					position + Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, 0)
				) * CFrame.Angles(0, 0, angle),
				Color = color,
				Material = Enum.Material.Neon,
				Transparency = 0.15,
				CanCollide = false,
			}, m)
		end
	end
	-- Nuages au pied de l'arc-en-ciel.
	for _, x in { -55, 55 } do
		for i = 0, 3 do
			ball(
				position + Vector3.new(x + i * 4 - 6, 3, random:NextNumber(-3, 3)),
				random:NextNumber(8, 12),
				rgb(255, 255, 255),
				m
			)
		end
	end
end

-- Îles volantes aux couleurs du sol de leur monde.
type IslandStyle = { top: Color3, soil: Color3, rim: Color3, crystals: boolean? }
local ISLANDS: { [string]: IslandStyle } = {
	etoiles = { top = rgb(100, 85, 170), soil = rgb(60, 50, 115), rim = rgb(255, 225, 120) },
	galaxie = {
		top = rgb(55, 30, 95),
		soil = rgb(30, 18, 55),
		rim = rgb(160, 90, 255),
		crystals = true,
	},
	vip = { top = rgb(255, 245, 215), soil = rgb(255, 225, 150), rim = rgb(255, 205, 70) },
}

local function floatingIsland(position: Vector3, parent: Instance, style: IslandStyle)
	local m = model("IleVolante", parent)
	local top = Build.gloss(cylinder(position, 3, 26, style.top, m), 0.05)
	-- Bord lumineux juste sous le dessus de l'île.
	local rim = cylinder(position - Vector3.new(0, 1.6, 0), 0.8, 27, style.rim, m)
	rim.Material = Enum.Material.Neon
	rim.CanCollide = false
	-- Dessous arrondi en marches qui rétrécissent.
	for i = 1, 4 do
		local diameter = 24 * (1 - (i - 1) / 4.5)
		Build.gloss(
			cylinder(
				position - Vector3.new(0, 1.5 + 2.6 * i - 1.3, 0),
				2.6,
				diameter,
				if i % 2 == 0 then style.soil else style.soil:Lerp(style.top, 0.25),
				m
			),
			0.05
		)
	end
	if style.crystals then
		for k = 1, 4 do
			local angle = k / 4 * math.pi * 2 + random:NextNumber(0, 1)
			local height = random:NextNumber(4, 8)
			part({
				Size = Vector3.new(1.6, height, 1.6),
				CFrame = CFrame.new(
					position + Vector3.new(math.cos(angle) * 5, 1 + height / 2, math.sin(angle) * 5)
				)
					* CFrame.Angles(
						random:NextNumber(-0.3, 0.3),
						angle,
						random:NextNumber(-0.3, 0.3)
					),
				Color = if k % 2 == 0 then style.rim else rgb(120, 220, 255),
				Material = Enum.Material.Neon,
				CanCollide = false,
			}, m)
		end
	else
		Build.gloss(cylinder(position + Vector3.new(0, 6, 0), 9, 2, rgb(255, 250, 240), m), 0.1)
		voxelCanopy(position + Vector3.new(0, 13, 0), 9, rgb(255, 210, 80), m)
	end
	m.PrimaryPart = top
	Build.float(m, 4)
	Build.particles(top, style.rim, { Rate = 3 })
end

local function goldenFountain(position: Vector3, parent: Instance)
	local m = model("FontaineDoree", parent)
	local gold = rgb(255, 205, 70)
	cylinder(position + Vector3.new(0, 1.5, 0), 3, 26, gold, m)
	local water = cylinder(position + Vector3.new(0, 3.1, 0), 0.4, 23, rgb(140, 220, 255), m)
	water.Material = Enum.Material.Glass
	water.Transparency = 0.2
	cylinder(position + Vector3.new(0, 6, 0), 8, 3, gold, m)
	local top = ball(position + Vector3.new(0, 11, 0), 5, gold, m)
	Build.particles(top, rgb(170, 230, 255), {
		Rate = 40,
		Speed = NumberRange.new(10, 14),
		SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -30, 0),
		Lifetime = NumberRange.new(0.8, 1.2),
	})
end

------------------------------------------------------------------------
-- Placement dans chaque monde (positions relatives au centre du monde)
------------------------------------------------------------------------
-- Les mondes font 300 x 300 et la route passe au milieu (x = 0) : les monuments sont
-- placés sur les côtés (x autour de -90 ou +90).

------------------------------------------------------------------------
-- Jouets géants (décor de fond, couleurs vives)
------------------------------------------------------------------------

-- Dé géant, posé un peu de travers, avec des points ronds sur ses faces.
local function giantDie(
	position: Vector3,
	size: number,
	color: Color3,
	dotColor: Color3,
	parent: Instance
)
	local m = model("DeGeant", parent)
	local cf = CFrame.new(position + Vector3.new(0, size / 2, 0))
		* CFrame.Angles(0, random:NextNumber(0, math.pi), 0)
		* CFrame.Angles(math.rad(random:NextNumber(-8, 8)), 0, 0)
	Build.gloss(part({ Size = Vector3.one * size, CFrame = cf, Color = color }, m), 0.15)
	local dot = size * 0.18
	local d = size * 0.27
	local faces: { { normal: Vector3, dots: { Vector2 } } } = {
		{
			normal = Vector3.yAxis,
			dots = {
				Vector2.new(-1, -1),
				Vector2.new(1, 1),
				Vector2.zero,
				Vector2.new(1, -1),
				Vector2.new(-1, 1),
			},
		},
		{ normal = -Vector3.zAxis, dots = { Vector2.new(-1, -1), Vector2.new(1, 1) } },
		{ normal = Vector3.xAxis, dots = { Vector2.new(-1, -1), Vector2.zero, Vector2.new(1, 1) } },
		{
			normal = -Vector3.xAxis,
			dots = {
				Vector2.new(-1, -1),
				Vector2.new(1, 1),
				Vector2.new(1, -1),
				Vector2.new(-1, 1),
			},
		},
		{ normal = Vector3.zAxis, dots = { Vector2.zero } },
	}
	for _, face in faces do
		local n = face.normal
		local u = if math.abs(n.Y) > 0.5 then Vector3.xAxis else Vector3.yAxis
		local v = n:Cross(u)
		for _, spot in face.dots do
			local offset = n * (size / 2) + u * spot.X * d + v * spot.Y * d
			Build.gloss(part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.4, dot, dot),
				CFrame = cf * CFrame.lookAt(offset, offset + n) * CFrame.Angles(0, math.rad(90), 0),
				Color = dotColor,
				CanCollide = false,
			}, m))
		end
	end
end

-- Pile géante de jetons de casino (remplace les sucettes géantes), un peu de travers.
local function giantChips(position: Vector3, color: Color3, parent: Instance)
	local m = model("JetonsGeants", parent)
	local white = rgb(255, 255, 255)
	local count = random:NextInteger(5, 8)
	for i = 0, count - 1 do
		local chipColor = if i % 2 == 0 then color else color:Lerp(rgb(30, 25, 40), 0.55)
		local center = position
			+ Vector3.new(random:NextNumber(-0.8, 0.8), 1.5 + i * 3, random:NextNumber(-0.8, 0.8))
		local turn = CFrame.Angles(0, random:NextNumber(0, math.pi), 0)
		Build.gloss(
			part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2.9, 18, 18),
				CFrame = CFrame.new(center) * turn * CFrame.Angles(0, 0, math.rad(90)),
				Color = chipColor,
			}, m),
			0.15
		)
		-- Bandes blanches sur le bord du jeton et rond clair au milieu.
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			part({
				Size = Vector3.new(2.4, 3, 1.2),
				CFrame = CFrame.new(center) * turn * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 8.6),
				Color = white,
				CanCollide = false,
			}, m)
		end
		part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3, 9, 9),
			CFrame = CFrame.new(center) * turn * CFrame.Angles(0, 0, math.rad(90)),
			Color = chipColor:Lerp(white, 0.5),
			CanCollide = false,
		}, m)
	end
end

------------------------------------------------------------------------
-- Mondes 16 à 20
------------------------------------------------------------------------

-- Jardin de corail géant : branches colorées et un gros coquillage.
local function coralGarden(position: Vector3, parent: Instance)
	local m = model("CorailGeant", parent)
	local colors = { rgb(255, 110, 150), rgb(255, 160, 60), rgb(180, 110, 255), rgb(90, 220, 200) }
	for i = 1, 7 do
		local base = position
			+ Vector3.new(random:NextNumber(-20, 20), 0, random:NextNumber(-20, 20))
		local color = colors[(i - 1) % #colors + 1]
		local height = random:NextNumber(12, 26)
		Build.gloss(cylinder(base + Vector3.new(0, height / 2, 0), height, 3, color, m))
		for k = 1, 3 do
			local a = random:NextNumber(0, math.pi * 2)
			local y = height * (0.4 + k * 0.15)
			local arm = part({
				Size = Vector3.new(2, 8, 2),
				CFrame = CFrame.new(base + Vector3.new(math.cos(a) * 3, y, math.sin(a) * 3))
					* CFrame.Angles(0, a, math.rad(40)),
				Color = color,
			}, m)
			Build.gloss(arm)
			Build.candy(
				base + Vector3.new(math.cos(a) * 5, y + 4, math.sin(a) * 5),
				Vector3.one * 3,
				color,
				m,
				false
			)
		end
	end
	-- Gros coquillage avec une perle brillante.
	local shellBase = position + Vector3.new(0, 0, 30)
	oval(shellBase + Vector3.new(0, 3, 0), Vector3.new(18, 6, 14), rgb(255, 220, 230), m)
	local pearl = ball(shellBase + Vector3.new(0, 6, 0), 5, rgb(255, 255, 255), m, false)
	pearl.Material = Enum.Material.Neon
	Build.light(pearl, rgb(255, 240, 255), 18, 1.5)
	Build.particles(pearl, rgb(255, 255, 255), { Rate = 4 })
end

-- Tour de la ville néon : bloc sombre avec des bandes lumineuses.
local function neonTower(position: Vector3, height: number, color: Color3, parent: Instance)
	local m = model("TourNeon", parent)
	part({
		Size = Vector3.new(16, height, 16),
		Position = position + Vector3.new(0, height / 2, 0),
		Color = rgb(35, 30, 60),
	}, m)
	for y = 8, height - 4, 10 do
		part({
			Size = Vector3.new(16.4, 1.2, 16.4),
			Position = position + Vector3.new(0, y, 0),
			Color = color,
			Material = Enum.Material.Neon,
		}, m)
	end
	local top = ball(position + Vector3.new(0, height + 3, 0), 5, color, m, false)
	top.Material = Enum.Material.Neon
	Build.light(top, color, 30, 2)
	Build.float(top, 1.5)
end

-- Trou noir : une grosse boule noire entourée d'un anneau qui tourne.
local function blackHole(position: Vector3, parent: Instance)
	local m = model("TrouNoir", parent)
	local core = ball(position, 26, rgb(10, 5, 20), m, false)
	core.Material = Enum.Material.SmoothPlastic
	local ring = Instance.new("Model")
	ring.Name = "Anneau"
	local segments = 28
	local first: BasePart? = nil
	for i = 0, segments - 1 do
		local a = i / segments * math.pi * 2
		local piece = part({
			-- Un morceau sur deux un peu plus épais : ils se croisent sans clignoter.
			Size = Vector3.new(4, 1.2 + (i % 2) * 0.08, 2 * math.pi * 24 / segments + 0.5),
			CFrame = CFrame.new(position)
				* CFrame.Angles(math.rad(20), 0, 0)
				* CFrame.Angles(0, a, 0)
				* CFrame.new(24, 0, 0),
			Color = if i % 2 == 0 then rgb(170, 90, 255) else rgb(255, 120, 230),
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, ring)
		first = first or piece
	end
	ring.PrimaryPart = first
	ring.Parent = m
	Build.spin(ring, 0.3)
	Build.particles(core, rgb(200, 140, 255), { Rate = 8, Speed = NumberRange.new(4, 8) })
end

-- Boutique des traînées (demande de Nephos du 21/12 : « un shop de trail au spawn ») : un
-- petit stand à auvent rayé près du point d'apparition, avec trois rubans de couleur qui
-- tournent au-dessus. Le rond devant ouvre la fenêtre « Trail Shop ».
local function trailStand(position: Vector3, lookAt: Vector3, parent: Instance)
	local m = model("BoutiqueTrainees", parent)
	local facing = CFrame.lookAt(position, Vector3.new(lookAt.X, position.Y, lookAt.Z))
	local wood = rgb(150, 95, 60)
	-- Comptoir.
	Build.gloss(
		part({
			Size = Vector3.new(12, 3.4, 3),
			CFrame = facing * CFrame.new(0, 1.7, 0),
			Color = rgb(255, 245, 230),
		}, m),
		0.1
	)
	part({
		Size = Vector3.new(12.6, 0.5, 3.6),
		CFrame = facing * CFrame.new(0, 3.65, 0),
		Color = wood,
	}, m)
	-- Poteaux et auvent rayé (violet et blanc).
	for _, x in { -5.8, 5.8 } do
		part({
			Size = Vector3.new(0.6, 8, 0.6),
			CFrame = facing * CFrame.new(x, 4, 1.25),
			Color = wood,
		}, m)
	end
	for i = 0, 5 do
		part({
			Size = Vector3.new(2.2, 0.4, 5),
			CFrame = facing
				* CFrame.new(-5.5 + i * 2.2, 8.2, -0.3)
				* CFrame.Angles(math.rad(-12), 0, 0),
			Color = if i % 2 == 0 then rgb(170, 90, 255) else rgb(255, 255, 255),
		}, m)
	end
	-- Enseigne « TRAILS ».
	local sign = part({
		Size = Vector3.new(8, 1.8, 0.4),
		CFrame = facing * CFrame.new(0, 9.8, 1.2),
		Color = rgb(60, 40, 110),
	}, m)
	Build.label(sign, "TRAILS", { Enum.NormalId.Front, Enum.NormalId.Back }, rgb(255, 230, 120))
	-- Trois rubans de couleur qui tournent au-dessus (comme des traînées).
	local ribbons = Instance.new("Model")
	ribbons.Name = "Rubans"
	local colors = { rgb(255, 80, 120), rgb(80, 220, 255), rgb(255, 220, 60) }
	local first: BasePart? = nil
	for k, color in colors do
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2 + k * 0.8
			local piece = part({
				Size = Vector3.new(0.5, 0.5, 1.6),
				CFrame = CFrame.new(position + Vector3.new(0, 11 + k * 0.9, 0))
					* CFrame.Angles(0, a, 0)
					* CFrame.new(2.2 + k * 0.4, math.sin(a * 2) * 0.4, 0),
				Color = color,
				Material = Enum.Material.Neon,
				CanCollide = false,
			}, ribbons)
			first = first or piece
		end
	end
	ribbons.PrimaryPart = first
	ribbons.Parent = m
	Build.spin(ribbons, 0.8)
	-- Au-dessus du sol de la place (à 0,83) : à 0,2, le rond était caché dessous (21/12).
	panelPad(
		facing * CFrame.new(0, 0.95, -6),
		rgb(170, 90, 255),
		"Trail Shop",
		"trails",
		"Open",
		m,
		{ lighten = 0 } -- violet franc : éclairci, il paraissait blanc (21/12)
	)
end

local function city(origin: Vector3, folder: Instance)
	for i = 0, 3 do
		local angle = math.rad(45 + 90 * i)
		lamp(origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 58, folder)
	end
	for _, building in
		{
			{
				angle = 67.5,
				title = "SHOP",
				panel = "shop",
				wall = rgb(255, 225, 150),
				roof = rgb(80, 200, 110),
			},
			{
				angle = 247.5,
				title = "UPGRADES",
				panel = "upgrades",
				wall = rgb(190, 220, 255),
				roof = rgb(255, 150, 50),
			},
			{
				angle = 292.5,
				title = "MY PETS",
				panel = "pets",
				wall = rgb(255, 210, 230),
				roof = rgb(255, 110, 170),
			},
		}
	do
		local angle = math.rad(building.angle)
		local position = origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 95
		shopBuilding(
			position,
			origin,
			building.title,
			building.panel,
			building.wall,
			building.roof,
			folder
		)
	end
	-- Machine de fusion, sur le même cercle que les boutiques (place libre entre SHOP et la
	-- route du VIP). Le serveur vérifie qu'on est près d'elle pour fusionner (PetSystem).
	fusionMachine(origin + GameData.FUSION_MACHINE, origin, folder)
	-- Boutique des traînées, près du point d'apparition (côté opposé à la fontaine).
	trailStand(origin + Vector3.new(-32, 0, -28), origin, folder)
	-- Jouets géants autour de la ville, derrière les bases.
	giantDie(origin + Vector3.new(221, 0, 195), 26, rgb(255, 255, 255), rgb(40, 40, 50), folder)
	giantDie(origin + Vector3.new(-228, 0, 214), 22, rgb(240, 60, 70), rgb(255, 255, 255), folder)
	giantDie(origin + Vector3.new(-214, 0, -208), 24, rgb(40, 40, 55), rgb(255, 255, 255), folder)
	giantDie(origin + Vector3.new(228, 0, -78), 18, rgb(255, 255, 255), rgb(240, 60, 70), folder)
	giantChips(origin + Vector3.new(-234, 0, 52), rgb(230, 50, 70), folder)
	giantChips(origin + Vector3.new(234, 0, 78), rgb(60, 140, 255), folder)
	giantChips(origin + Vector3.new(195, 0, -228), rgb(40, 180, 90), folder)
	-- Arches aux deux sorties de la ville (route des mondes et zone VIP).
	-- Entrée de la route des mondes (liste de Nephos du 15/12 : « entrée à refaire ») : une
	-- grande porte en blocs avec un portail qui tourne et un fanion par monde.
	local worldColors = {}
	for _, world in GameData.Worlds do
		if world.index > 0 and not world.vip then
			table.insert(worldColors, world.portalColor)
		end
	end
	WorldProps.worldsGate(
		CFrame.lookAt(origin + Vector3.new(0, 0, 228), origin),
		worldColors,
		folder
	)
	Build.arch(
		CFrame.lookAt(origin + Vector3.new(0, 0, -228), origin),
		22,
		rgb(255, 205, 50),
		rgb(255, 110, 180),
		folder,
		"VIP GARDEN"
	)
	balloon(origin + Vector3.new(208, 70, -182), Color3.fromRGB(255, 110, 110), folder)
	balloon(origin + Vector3.new(-195, 85, 156), Color3.fromRGB(110, 180, 255), folder)
	balloon(origin + Vector3.new(78, 95, 221), Color3.fromRGB(255, 210, 80), folder)
end

-- Mondes moins larges (demande de Nephos du 20/12) : dans les mondes de la route, les
-- monuments sont rapprochés de la route (x multiplié par GameData.ROAD_X_SCALE). La ville et
-- le Jardin VIP gardent leur taille. Depuis le 20/12 au soir, les mondes sont aussi plus
-- courts : z multiplié par GameData.ROAD_Z_SCALE. Réglés par Landmarks.build.
local xScale = 1
local zScale = 1
local function at(origin: Vector3, x: number, y: number, z: number): Vector3
	return origin + Vector3.new(x * xScale, y, z * zScale)
end

local BUILDERS: { [string]: (Vector3, Instance) -> () } = {
	ville = city,
	prairie = function(o, f)
		windmill(at(o, 95, 0, 40), f)
		windmill(at(o, -100, 0, -60), f)
		balloon(at(o, -60, 80, 80), Color3.fromRGB(255, 150, 80), f)
	end,
	foret = function(o, f)
		ancientTree(at(o, -90, 0, 30), f)
		pond(at(o, 90, 0, -60), 26, f, rgb(215, 200, 145))
	end,
	plage = function(o, f)
		oasis(at(o, 90, 0, 0), f)
		pond(at(o, -90, 0, 40), 40, f)
	end,
	desert = function(o, f)
		-- Pyramide avec sa salle et son sarcophage (les œufs admin sont retirés le 20/12).
		pyramid(o + GameData.DESERT_PYRAMID, f)
		oasis(at(o, 90, 0, 70), f)
	end,
	canyon = function(o, f)
		cone(at(o, 90, 0, -60), 40, 50, rgb(200, 100, 65), 4, f)
		cone(at(o, -95, 0, 50), 55, 60, rgb(185, 90, 60), 5, f)
		-- La « pyramide mesa » : le Temple de Midas est dedans depuis le 20/12 (TempleSystem).
		pyramid(o + GameData.CANYON_PYRAMID, f, "temple")
	end,
	neige = function(o, f)
		igloo(at(o, 80, 0, 40), f)
		igloo(at(o, -80, 0, -50), f)
	end,
	glacier = function(o, f)
		iceCastle(at(o, -90, 0, 20), f)
		igloo(at(o, 85, 0, -70), f)
	end,
	marais = function(o, f)
		pond(at(o, 80, 0, 50), 40, f, rgb(150, 140, 100))
		pond(at(o, -80, 0, -60), 34, f, rgb(150, 140, 100))
		ancientTree(at(o, -90, 0, 70), f)
	end,
	champignons = function(o, f)
		-- Maisons champignons en blocs (liste de Nephos du 15/12 : « champi pas cool »).
		WorldProps.giantMushroom(at(o, 90, 0, -50), f, 8)
		WorldProps.giantMushroom(at(o, -90, 0, 60), f, 6.5)
		WorldProps.giantMushroom(at(o, -100, 0, -90), f, 4)
	end,
	cristaux = function(o, f)
		crystalArch(at(o, -80, 0, -30), f)
		crystalArch(at(o, 80, 0, 60), f)
	end,
	bonbons = function(o, f)
		-- Liste de Nephos du 15/12 : « l'île des bonbons à fix ». Avant, il n'y avait que des
		-- boules de spores et des champignons : maintenant une maison en pain d'épices, des
		-- sucettes géantes et des beignets.
		WorldProps.candyHouse(at(o, -90, 0, -40), f)
		WorldProps.lollipop(at(o, 90, 0, 60), f, 3)
		WorldProps.lollipop(at(o, 85, 0, -80), f, 2.4)
		WorldProps.lollipop(at(o, -95, 0, 85), f, 2.8)
		WorldProps.donut(at(o, 60, 0, -10), f)
		balloon(at(o, 80, 70, 0), Color3.fromRGB(255, 120, 200), f)
		balloon(at(o, -80, 80, -60), Color3.fromRGB(130, 230, 255), f)
	end,
	ruines = function(o, f)
		pyramid(at(o, 95, 0, 40), f)
		for i = 0, 3 do
			brazier(at(o, if i < 2 then 20 else -20, 0, -60 + (i % 2) * 120), f)
		end
	end,
	cendres = function(o, f)
		-- Pics d'obsidienne au hasard, loin du dé et des parterres de fleurs.
		local avoid =
			{ Vector3.new(-120, 0, -110), Vector3.new(45, 0, -60), Vector3.new(-50, 0, 70) }
		local placed = 0
		for _ = 1, 40 do
			local side = if random:NextNumber() < 0.5 then 1 else -1
			local offset =
				Vector3.new(side * random:NextNumber(30, 130), 0, random:NextNumber(-130, 130))
			local free = true
			for _, spot in avoid do
				if (spot - offset).Magnitude < 22 then
					free = false
				end
			end
			if free then
				obsidianSpike(at(o, offset.X, 0, offset.Z), f)
				placed += 1
				if placed >= 12 then
					break
				end
			end
		end
	end,
	volcan = function(o, f)
		-- Mondes moins larges (20/12) : le volcan (72 de rayon) reste loin de la route.
		-- x fixe (pas de xScale) : loin de la route.
		volcano(o + Vector3.new(100, 0, 45 * GameData.ROAD_Z_SCALE), f)
		for i = 0, 3 do
			brazier(at(o, if i < 2 then 20 else -20, 0, -60 + (i % 2) * 120), f)
		end
	end,
	etoiles = function(o, f)
		for i = 1, 4 do
			local side = if i % 2 == 0 then 1 else -1
			floatingIsland(at(o, side * 90, 40 + i * 8, -110 + i * 50), f, ISLANDS.etoiles)
		end
		rainbow(at(o, -90, 0, 0), f)
	end,
	jungle = function(o, f)
		ancientTree(at(o, -90, 0, 60), f)
		ancientTree(at(o, 95, 0, -70), f)
		pond(at(o, 85, 0, 60), 36, f, rgb(215, 200, 145))
		for i = 1, 6 do
			palm(at(o, if i % 2 == 0 then 45 else -45, 0, -120 + i * 38), f)
		end
	end,
	recif = function(o, f)
		coralGarden(at(o, -85, 0, -40), f)
		coralGarden(at(o, 90, 0, 50), f)
		for i = 1, 6 do
			local side = if i % 2 == 0 then 1 else -1
			sporeOrb(
				at(
					o,
					side * random:NextNumber(30, 120),
					random:NextNumber(8, 30),
					random:NextNumber(-130, 130)
				),
				f
			)
		end
	end,
	arcenciel = function(o, f)
		rainbow(at(o, -90, 0, -40), f)
		rainbow(at(o, 90, 0, 60), f)
		balloon(at(o, 70, 75, -60), Color3.fromRGB(255, 140, 220), f)
		balloon(at(o, -70, 85, 80), Color3.fromRGB(140, 220, 255), f)
	end,
	neon = function(o, f)
		local colors = { rgb(0, 255, 220), rgb(255, 60, 200), rgb(255, 230, 60), rgb(120, 90, 255) }
		local spots = {
			Vector2.new(-70, -100),
			Vector2.new(80, -95),
			Vector2.new(-95, -40),
			Vector2.new(110, -20),
			Vector2.new(-70, 20),
			Vector2.new(75, 40),
			Vector2.new(-100, 100),
			Vector2.new(90, 120),
		}
		for i, spot in spots do
			neonTower(
				at(o, spot.X, 0, spot.Y),
				random:NextNumber(30, 70),
				colors[(i - 1) % #colors + 1],
				f
			)
		end
	end,
	galaxie = function(o, f)
		blackHole(at(o, 95, 45, 0), f)
		for i = 1, 3 do
			floatingIsland(at(o, -90, 40 + i * 10, -100 + i * 55), f, ISLANDS.galaxie)
		end
	end,
	vip = function(o, f)
		rainbow(at(o, -90, 0, 0), f)
		goldenFountain(at(o, 80, 0, 50), f)
		-- Entrée du Jardin refaite le 19/12 : une arche dorée « VIP LOUNGE » juste après
		-- l'œuf VIP et le coffre VIP gratuit, et des couronnes dorées sur des colonnes.
		Build.arch(
			CFrame.lookAt(at(o, 0, 0, 105), at(o, 0, 0, 200)),
			20,
			rgb(255, 205, 60),
			rgb(255, 255, 255),
			f,
			"VIP LOUNGE"
		)
		for _, x in { -34, 34 } do
			for _, z in { 70, 20 } do
				local base = at(o, x, 0, z)
				Build.gloss(
					Build.cylinder(base + Vector3.new(0, 4, 0), 8, 3, rgb(255, 255, 255), f)
				)
				Build.gloss(
					Build.cylinder(base + Vector3.new(0, 8.4, 0), 0.8, 4, rgb(255, 205, 60), f),
					0.3
				)
				-- Couronne : un anneau doré et des pointes.
				local ring =
					Build.cylinder(base + Vector3.new(0, 9.4, 0), 1.2, 3.2, rgb(255, 205, 60), f)
				Build.gloss(ring, 0.35)
				for i = 0, 4 do
					local angle = i / 5 * math.pi * 2
					local tip = Build.ball(
						base + Vector3.new(math.cos(angle) * 1.4, 10.6, math.sin(angle) * 1.4),
						0.9,
						if i % 2 == 0 then rgb(255, 90, 140) else rgb(255, 230, 120),
						f
					)
					tip.Material = Enum.Material.Neon
				end
			end
		end
		for i = 1, 3 do
			floatingIsland(
				at(o, if i % 2 == 0 then 90 else -90, 45 + i * 6, -100 + i * 50),
				f,
				ISLANDS.vip
			)
		end
	end,
}

-- Construit les monuments d'un monde. Renvoie leur dossier et les trous d'eau à creuser.
function Landmarks.build(worldId: string, origin: Vector3, parent: Instance): (Folder, { Hole })
	local folder = Instance.new("Folder")
	folder.Name = "Monuments"
	folder.Parent = parent
	holes = {}
	local info = GameData.getWorld(worldId)
	local road = info ~= nil and info.index >= 1 and not info.vip
	xScale = if road then GameData.ROAD_X_SCALE else 1
	zScale = if road then GameData.ROAD_Z_SCALE else 1
	local builder = BUILDERS[worldId]
	if builder then
		builder(origin, folder)
	end
	-- Dans chaque monde : des lampadaires bonbons le long de la route, des parterres de fleurs,
	-- une arche au-dessus de la route avec le nom du monde, et un dé, aux couleurs du monde.
	if info and info.index ~= 0 then
		local accent = info.portalColor
		for z = -info.half + 30, info.half - 30, 40 do
			local side = if (z // 40) % 2 == 0 then 1 else -1
			-- Pas de lampadaire devant le panneau de l'œuf du monde (x = 20, à 30 studs du
			-- bord) : il en cachait le milieu (test du 16/12, mondes 1 et 20).
			if side == 1 and math.abs(math.abs(z) - (info.half - 30)) < 12 then
				continue
			end
			local base = origin + Vector3.new(side * 11, 0, z)
			Build.candyStick(base + Vector3.new(0, 5, 0), 10, 0.9, rgb(255, 255, 255), folder)
			-- Spirale de couleur autour du poteau (anneaux).
			for i = 0, 3 do
				Build.candyStick(base + Vector3.new(0, 1.5 + i * 2.4, 0), 0.6, 1.2, accent, folder)
			end
			local bulb = Build.candy(
				base + Vector3.new(0, 11, 0),
				Vector3.one * 2.4,
				accent:Lerp(rgb(255, 255, 255), 0.4),
				folder
			)
			bulb.Material = Enum.Material.Neon
			Build.light(bulb, accent, 20, 1)
		end
		-- (Les parterres de fleurs ronds sont retirés : demande de Nephos du 19/12.)
		Build.arch(
			CFrame.lookAt(origin, origin + Vector3.zAxis),
			20,
			accent,
			rgb(255, 255, 255),
			folder,
			info.name
		)
		giantDie(at(origin, -120, 0, -110), 16, accent, rgb(255, 255, 255), folder)
	end
	local result = holes
	holes = {}
	xScale = 1
	zScale = 1
	return folder, result
end

return Landmarks
