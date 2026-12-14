--!strict
-- Les monuments de chaque monde : moulin, pyramide, château de glace, volcan, arc-en-ciel...
-- Tout est construit en Parts (aucune image), avec des particules et des animations
-- (étiquettes "Spin" et "Float" animées par le client, voir AmbientController).

local Build = require(script.Parent:WaitForChild("Build"))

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
	part({ Size = Vector3.new(size, size * 0.6, size), Position = center, Color = color }, parent)
	for _ = 1, 7 do
		local cube = size * random:NextNumber(0.35, 0.55)
		part({
			Size = Vector3.one * cube,
			Position = center + Vector3.new(
				random:NextNumber(-0.5, 0.5) * size,
				random:NextNumber(-0.1, 0.45) * size,
				random:NextNumber(-0.5, 0.5) * size
			),
			Color = color:Lerp(Color3.new(1, 1, 1), random:NextNumber(0, 0.15)),
		}, parent)
	end
	for _ = 1, 4 do
		part({
			Size = Vector3.new(size * 0.2, size * 0.4, size * 0.2),
			Position = center + Vector3.new(
				random:NextNumber(-0.45, 0.45) * size,
				-size * 0.45,
				random:NextNumber(-0.45, 0.45) * size
			),
			Color = color:Lerp(Color3.new(0, 0, 0), 0.15),
			CanCollide = false,
		}, parent)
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
	part({
		Size = Vector3.new(14, 20, 14),
		Position = position + Vector3.new(0, 10, 0),
		Color = rgb(250, 245, 235),
	}, m)
	part({
		Size = Vector3.new(11, 8, 11),
		Position = position + Vector3.new(0, 24, 0),
		Color = rgb(250, 245, 235),
	}, m)
	cone(position + Vector3.new(0, 28, 0), 10, 14, rgb(230, 90, 80), 5, m)
	part({
		Size = Vector3.new(4, 7, 1),
		Position = position + Vector3.new(0, 3.5, -7),
		Color = rgb(150, 100, 60),
	}, m)
	-- Les ailes tournent autour de leur axe (SpinAxis = "Z").
	local blades = model("Ailes", m)
	local hub = position + Vector3.new(0, 22, -7.5)
	local hubPart = ball(hub, 3, rgb(150, 100, 60), blades)
	for i = 0, 3 do
		local angle = i * math.pi / 2
		part({
			Size = Vector3.new(3, 14, 0.4),
			CFrame = CFrame.new(hub) * CFrame.Angles(0, 0, angle) * CFrame.new(0, 8, 0),
			Color = rgb(255, 255, 255),
		}, blades)
	end
	blades.PrimaryPart = hubPart
	blades:SetAttribute("SpinAxis", "Z")
	Build.spin(blades, 0.6)
end

local function balloon(position: Vector3, color: Color3, parent: Instance)
	local m = model("Montgolfiere", parent)
	local envelope = part({ Size = Vector3.new(12, 10, 12), Position = position, Color = color }, m)
	part({
		Size = Vector3.new(14, 4, 14),
		Position = position + Vector3.new(0, -1, 0),
		Color = rgb(255, 255, 255),
	}, m)
	part(
		{ Size = Vector3.new(9, 4, 9), Position = position + Vector3.new(0, 7, 0), Color = color },
		m
	)
	part(
		{ Size = Vector3.new(7, 3, 7), Position = position + Vector3.new(0, -7, 0), Color = color },
		m
	)
	for _, x in { -2.5, 2.5 } do
		part({
			Size = Vector3.new(0.3, 5, 0.3),
			Position = position + Vector3.new(x, -11, 0),
			Color = rgb(90, 70, 50),
		}, m)
	end
	part({
		Size = Vector3.new(5, 3, 5),
		Position = position + Vector3.new(0, -14.5, 0),
		Color = rgb(170, 115, 70),
	}, m)
	m.PrimaryPart = envelope
	Build.float(m, 3)
end

local function pond(position: Vector3, size: number, parent: Instance)
	local m = model("Etang", parent)
	part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, size + 4, size + 4),
		CFrame = CFrame.new(position + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = rgb(190, 170, 130),
	}, m)
	part({
		Name = "Eau",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, size, size),
		CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = rgb(90, 190, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		CanCollide = false,
	}, m)
	for _ = 1, 6 do
		local offset = Vector3.new(
			random:NextNumber(-0.35, 0.35) * size,
			0.6,
			random:NextNumber(-0.35, 0.35) * size
		)
		oval(position + offset, Vector3.new(3, 0.3, 3), rgb(90, 190, 90), m).CanCollide = false
	end
	for _ = 1, 8 do
		local angle = random:NextNumber(0, math.pi * 2)
		ball(
			position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (size / 2 + 2),
			random:NextNumber(2, 4),
			rgb(160, 160, 170),
			m
		)
	end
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

local function pyramid(position: Vector3, parent: Instance)
	local m = model("Pyramide", parent)
	local layers = 10
	for i = 0, layers - 1 do
		local size = 80 - i * 7.5
		part({
			Size = Vector3.new(size, 5, size),
			Position = position + Vector3.new(0, 2.5 + i * 5, 0),
			Color = if i % 2 == 0 then rgb(240, 205, 120) else rgb(225, 190, 105),
		}, m)
	end
	local top = part({
		Size = Vector3.new(5, 5, 5),
		Position = position + Vector3.new(0, 53, 0),
		Color = rgb(255, 215, 70),
		Material = Enum.Material.Neon,
	}, m)
	Build.particles(top, rgb(255, 220, 100), { Rate = 8 })
	part({
		Size = Vector3.new(8, 10, 2),
		Position = position + Vector3.new(0, 5, -40.5),
		Color = rgb(60, 45, 30),
	}, m)
end

local function palm(position: Vector3, parent: Instance)
	for i = 0, 5 do
		ball(
			position + Vector3.new(i * 0.4, 1 + i * 2, 0),
			2.4 - i * 0.15,
			rgb(170, 120, 70),
			parent
		)
	end
	local top = position + Vector3.new(2.4, 13, 0)
	for i = 0, 4 do
		local angle = i / 5 * math.pi * 2
		part({
			Size = Vector3.new(1.5, 0.4, 8),
			CFrame = CFrame.new(top)
				* CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 0, 4)
				* CFrame.Angles(0.35, 0, 0),
			Color = rgb(80, 180, 80),
			CanCollide = false,
		}, parent)
	end
	ball(top - Vector3.new(0, 1, 0), 1.6, rgb(120, 80, 40), parent)
end

local function oasis(position: Vector3, parent: Instance)
	local m = model("Oasis", parent)
	pond(position, 30, m)
	for i = 0, 5 do
		local angle = i / 6 * math.pi * 2
		palm(position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 22, m)
	end
end

local function iceCastle(position: Vector3, parent: Instance)
	local m = model("ChateauDeGlace", parent)
	local ice = rgb(170, 225, 255)
	part({
		Size = Vector3.new(50, 16, 50),
		Position = position + Vector3.new(0, 8, 0),
		Color = ice,
		Material = Enum.Material.Glass,
		Transparency = 0.2,
	}, m)
	for _, corner in
		{
			Vector3.new(1, 0, 1),
			Vector3.new(-1, 0, 1),
			Vector3.new(1, 0, -1),
			Vector3.new(-1, 0, -1),
		}
	do
		local base = position + corner * 25
		cylinder(base + Vector3.new(0, 15, 0), 30, 12, ice, m).Material = Enum.Material.Glass
		cone(base + Vector3.new(0, 30, 0), 14, 13, rgb(110, 170, 255), 5, m)
	end
	local tower = cylinder(position + Vector3.new(0, 26, 0), 20, 16, ice, m)
	tower.Material = Enum.Material.Glass
	cone(position + Vector3.new(0, 36, 0), 18, 17, rgb(110, 170, 255), 6, m)
	local star = ball(position + Vector3.new(0, 56, 0), 4, rgb(200, 240, 255), m)
	star.Material = Enum.Material.Neon
	Build.particles(star, rgb(220, 245, 255), { Rate = 10 })
	Build.light(star, rgb(180, 230, 255), 40, 2)
end

local function igloo(position: Vector3, parent: Instance)
	local m = model("Igloo", parent)
	oval(position, Vector3.new(22, 18, 22), rgb(245, 250, 255), m)
	oval(position + Vector3.new(0, 0, -10), Vector3.new(8, 10, 8), rgb(235, 245, 255), m)
end

-- Petit bâtiment de la place (boutique, atelier...). Toucher E devant la porte ouvre
-- la fenêtre correspondante (le client lit l'attribut "OpenPanel" de l'invite).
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
	-- Enseigne.
	local sign = part(
		{ Size = Vector3.new(14, 3, 0.6), CFrame = base * CFrame.new(0, 14.5, -9.9), Color = white },
		m
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.PixelsPerStud = 40
	gui.Parent = sign
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = roofColor
	text.TextStrokeTransparency = 0
	text.TextStrokeColor3 = rgb(45, 30, 70)
	text.Text = title
	text.Parent = gui
	-- Invite devant la porte.
	local door = part({
		Size = Vector3.new(5, 7, 1),
		CFrame = base * CFrame.new(0, 4.5, -9),
		Transparency = 1,
		CanCollide = false,
	}, m)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Entrer"
	prompt.ObjectText = title
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OpenPanel", panel)
	prompt.Parent = door
end

------------------------------------------------------------------------
-- Vallée des champignons
------------------------------------------------------------------------

local function giantMushroom(position: Vector3, parent: Instance)
	local m = model("ChampignonGeant", parent)
	part({
		Size = Vector3.new(14, 50, 14),
		Position = position + Vector3.new(0, 25, 0),
		Color = rgb(255, 240, 225),
	}, m)
	local cap = part({
		Size = Vector3.new(70, 10, 70),
		Position = position + Vector3.new(0, 52, 0),
		Color = rgb(240, 70, 120),
	}, m)
	part({
		Size = Vector3.new(50, 8, 50),
		Position = position + Vector3.new(0, 61, 0),
		Color = rgb(240, 70, 120),
	}, m)
	part({
		Size = Vector3.new(28, 6, 28),
		Position = position + Vector3.new(0, 68, 0),
		Color = rgb(240, 70, 120),
	}, m)
	for _ = 1, 10 do
		part({
			Size = Vector3.new(6, 2, 6),
			Position = position
				+ Vector3.new(random:NextNumber(-22, 22), 65.5, random:NextNumber(-22, 22)),
			Color = rgb(255, 255, 255),
			CanCollide = false,
		}, m)
	end
	Build.particles(cap, rgb(255, 180, 230), {
		Rate = 15,
		Lifetime = NumberRange.new(4, 7),
		Speed = NumberRange.new(1, 2),
		Acceleration = Vector3.new(0, -1, 0),
	})
	Build.light(cap, rgb(255, 120, 200), 50, 1.5)
end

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
	cone(position, 90, 160, rgb(70, 55, 55), 9, m)
	local crater = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 20, 20),
		CFrame = CFrame.new(position + Vector3.new(0, 90, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = rgb(255, 110, 30),
		Material = Enum.Material.Neon,
	}, m)
	Build.particles(crater, rgb(255, 140, 40), {
		Rate = 25,
		Speed = NumberRange.new(10, 20),
		Lifetime = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Right, -- le haut du cylindre couché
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
	-- Coulées de lave sur les flancs.
	for i = 0, 3 do
		local angle = i / 4 * math.pi * 2 + 0.4
		part({
			Size = Vector3.new(4, 0.6, 70),
			CFrame = CFrame.new(position + Vector3.new(0, 52, 0))
				* CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 0, 38)
				* CFrame.Angles(math.rad(-48), 0, 0),
			Color = rgb(255, 120, 30),
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, m)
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

local function floatingIsland(position: Vector3, parent: Instance)
	local m = model("IleVolante", parent)
	local top =
		part({ Size = Vector3.new(26, 3, 26), Position = position, Color = rgb(140, 220, 110) }, m)
	-- Dessous de l'île en marches qui rétrécissent vers le bas.
	for i = 1, 4 do
		local d = 24 * (1 - (i - 1) / 4)
		part(
			{
				Size = Vector3.new(d, 3, d),
				Position = position - Vector3.new(0, 3 * i, 0),
				Color = rgb(170, 130, 90),
			},
			m
		)
	end
	part({
		Size = Vector3.new(2, 9, 2),
		Position = position + Vector3.new(0, 6, 0),
		Color = rgb(255, 250, 240),
	}, m)
	voxelCanopy(position + Vector3.new(0, 13, 0), 9, rgb(255, 210, 80), m)
	m.PrimaryPart = top
	Build.float(m, 4)
	Build.particles(top, rgb(255, 240, 160), { Rate = 3 })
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

-- Place des autres mondes : 2 bâtiments à thème sur les côtés et des lampadaires.
local HUB_STYLES: { [string]: { wall: Color3, roof: Color3, lamp: Color3 } } = {
	champignons = { wall = rgb(255, 240, 225), roof = rgb(240, 70, 120), lamp = rgb(150, 255, 220) },
	lave = { wall = rgb(90, 75, 75), roof = rgb(255, 110, 40), lamp = rgb(255, 150, 60) },
	vip = { wall = rgb(255, 250, 235), roof = rgb(255, 200, 60), lamp = rgb(255, 235, 150) },
}

local function hub(origin: Vector3, worldId: string, parent: Instance)
	local style = HUB_STYLES[worldId]
	if not style then
		return
	end
	for _, building in
		{
			{ angle = 90, title = "BOUTIQUE", panel = "shop" },
			{ angle = 270, title = "MES PETS", panel = "pets" },
		}
	do
		local angle = math.rad(building.angle)
		local position = origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 52
		shopBuilding(
			position,
			origin,
			building.title,
			building.panel,
			style.wall,
			style.roof,
			parent
		)
	end
	for i = 0, 3 do
		local angle = math.rad(45 + 90 * i)
		local position = origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 36
		part({
			Size = Vector3.new(1, 8, 1),
			Position = position + Vector3.new(0, 4, 0),
			Color = rgb(70, 70, 90),
		}, parent)
		local bulb = part({
			Size = Vector3.new(2, 2, 2),
			Position = position + Vector3.new(0, 8.8, 0),
			Color = style.lamp,
			Material = Enum.Material.Neon,
		}, parent)
		Build.light(bulb, style.lamp, 22, 1.2)
	end
end

------------------------------------------------------------------------
-- Placement dans chaque monde (positions relatives au centre du monde)
------------------------------------------------------------------------

function Landmarks.build(worldId: string, origin: Vector3, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Monuments"
	folder.Parent = parent

	if worldId == "principal" then
		for i = 0, 3 do
			local angle = math.rad(90 * i)
			lamp(origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 48, folder)
		end
		for _, building in
			{
				{
					angle = 67.5,
					title = "BOUTIQUE",
					panel = "shop",
					wall = rgb(255, 225, 150),
					roof = rgb(80, 200, 110),
				},
				{
					angle = 202.5,
					title = "BONUS",
					panel = "upgrades",
					wall = rgb(190, 220, 255),
					roof = rgb(255, 150, 50),
				},
				{
					angle = 322.5,
					title = "MES PETS",
					panel = "pets",
					wall = rgb(255, 210, 230),
					roof = rgb(255, 110, 170),
				},
			}
		do
			local angle = math.rad(building.angle)
			local position = origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 72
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
		windmill(origin + Vector3.new(240, 0, 240), folder)
		windmill(origin + Vector3.new(-240, 0, 220), folder)
		balloon(origin + Vector3.new(160, 70, -200), Color3.fromRGB(255, 110, 110), folder)
		balloon(origin + Vector3.new(-200, 85, -120), Color3.fromRGB(110, 180, 255), folder)
		balloon(origin + Vector3.new(60, 95, 260), Color3.fromRGB(255, 210, 80), folder)
		pond(origin + Vector3.new(-450, 0, 150), 40, folder)
		pond(origin + Vector3.new(380, 0, 460), 28, folder)
		ancientTree(origin + Vector3.new(450, 0, -450), folder)
		pyramid(origin + Vector3.new(-750, 0, -750), folder)
		pyramid(origin + Vector3.new(-820, 0, 640), folder)
		oasis(origin + Vector3.new(760, 0, 60), folder)
		iceCastle(origin + Vector3.new(1050, 0, 1050), folder)
		igloo(origin + Vector3.new(-1000, 0, 300), folder)
		igloo(origin + Vector3.new(300, 0, -1050), folder)
	elseif worldId == "champignons" then
		hub(origin, worldId, folder)
		giantMushroom(origin + Vector3.new(200, 0, -200), folder)
		giantMushroom(origin + Vector3.new(-180, 0, 220), folder)
		crystalArch(origin + Vector3.new(-450, 0, 0), folder)
		crystalArch(origin + Vector3.new(420, 0, 380), folder)
		for _ = 1, 14 do
			local angle = random:NextNumber(0, math.pi * 2)
			local radius = random:NextNumber(60, 520)
			sporeOrb(
				origin
					+ Vector3.new(
						math.cos(angle) * radius,
						random:NextNumber(12, 35),
						math.sin(angle) * radius
					),
				folder
			)
		end
	elseif worldId == "lave" then
		hub(origin, worldId, folder)
		volcano(origin + Vector3.new(0, 0, -440), folder)
		for _ = 1, 30 do
			local angle = random:NextNumber(0, math.pi * 2)
			local radius = random:NextNumber(60, 540)
			obsidianSpike(
				origin + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius),
				folder
			)
		end
		for i = 0, 3 do
			local angle = math.rad(45 + 90 * i)
			brazier(origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 30, folder)
		end
	elseif worldId == "vip" then
		hub(origin, worldId, folder)
		rainbow(origin + Vector3.new(0, 0, -200), folder)
		goldenFountain(origin + Vector3.new(150, 0, 150), folder)
		for i = 1, 6 do
			local angle = i / 6 * math.pi * 2
			floatingIsland(
				origin + Vector3.new(math.cos(angle) * 230, 45 + i * 6, math.sin(angle) * 230),
				folder
			)
		end
	end
end

return Landmarks
