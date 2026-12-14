--!strict
-- Les monuments de chaque monde : moulin, pyramide, château de glace, volcan, arc-en-ciel...
-- Tout est construit en Parts (aucune image), avec des particules et des animations
-- (étiquettes "Spin" et "Float" animées par le client, voir AmbientController).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(script.Parent:WaitForChild("Build"))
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

-- hollow = vrai : la pyramide a une salle secrète à l'intérieur (porte côté -Z).
local function pyramid(position: Vector3, parent: Instance, hollow: boolean?)
	local m = model("Pyramide", parent)
	local layers = 10
	local roomLayers = if hollow then 4 else 0 -- 4 étages de 5 = salle de 20 de haut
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
					Material = Enum.Material.Sandstone,
				}, m)
			end
			part({
				Size = Vector3.new(size - thick * 2, 5, thick),
				Position = position + Vector3.new(0, y, (size - thick) / 2),
				Color = color,
				Material = Enum.Material.Sandstone,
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
						Material = Enum.Material.Sandstone,
					}, m)
				end
			else
				part({
					Size = Vector3.new(size - thick * 2, 5, thick),
					Position = position + Vector3.new(0, y, -(size - thick) / 2),
					Color = color,
					Material = Enum.Material.Sandstone,
				}, m)
			end
		else
			part({
				Size = Vector3.new(size, 5, size),
				Position = position + Vector3.new(0, y, 0),
				Color = color,
				Material = Enum.Material.Sandstone,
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
	if not hollow then
		part({
			Size = Vector3.new(8, 10, 2),
			Position = position + Vector3.new(0, 5, -40.5),
			Color = rgb(60, 45, 30),
		}, m)
		return
	end
	-- La salle secrète : sol en dalles, torches et frise de hiéroglyphes lumineux.
	part({
		Size = Vector3.new(60, 0.4, 60),
		Position = position + Vector3.new(0, 0.2, 0),
		Color = rgb(200, 160, 90),
		Material = Enum.Material.Slate,
	}, m)
	for _, x in { -22, 22 } do
		for _, z in { -20, 22 } do
			part({
				Size = Vector3.new(1, 6, 1),
				Position = position + Vector3.new(x, 3, z),
				Color = rgb(90, 60, 40),
			}, m)
			local flame = ball(position + Vector3.new(x, 6.6, z), 1.6, rgb(255, 170, 50), m, false)
			flame.Material = Enum.Material.Neon
			Build.light(flame, rgb(255, 180, 90), 22, 1.6)
			Build.particles(flame, rgb(255, 150, 50), { Rate = 10, Speed = NumberRange.new(1, 2) })
		end
	end
	for _, side in { -1, 1 } do
		part({
			Size = Vector3.new(0.3, 1.2, 40),
			Position = position + Vector3.new(side * 26.3, 12, 0),
			Color = rgb(60, 220, 255),
			Material = Enum.Material.Neon,
		}, m)
	end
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
-- Petite astuce sous le nom de chaque bâtiment.
local HINTS: { [string]: string } = {
	shop = "Passes, boosts and Robux eggs!",
	upgrades = "Run faster, crack faster!",
	pets = "Equip and sell your pets!",
}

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
			Size = Vector3.new(1.2, 9.6, 9.6),
			CFrame = signCenter * CFrame.new(0, 0, -0.1) * CFrame.Angles(0, math.rad(90), 0),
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
					* CFrame.new(x * 1.9, 10.5, -8.7)
					* CFrame.Angles(0, 0, math.rad(tilt)),
				Color = rgb(255, 230, 90),
				Material = Enum.Material.Neon,
				CanCollide = false,
			}, m)
		end
	end
	-- Rond lumineux devant la porte, avec son nom au-dessus : on s'y place et on appuie sur E.
	local pad = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 10, 10),
		CFrame = base * CFrame.new(0, 0.3, -15) * CFrame.Angles(0, 0, math.rad(90)),
		Color = roofColor:Lerp(rgb(255, 255, 255), 0.35),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Transparency = 0.15,
	}, m)
	Build.particles(pad, roofColor:Lerp(rgb(255, 255, 255), 0.5), {
		Rate = 6,
		EmissionDirection = Enum.NormalId.Right,
		Speed = NumberRange.new(1, 2),
		Lifetime = NumberRange.new(1, 1.5),
	})
	-- Nom en 2 lignes au-dessus du rond : le titre en couleur, puis une petite astuce.
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(240, 62)
	billboard.StudsOffset = Vector3.new(0, 7, 0)
	billboard.MaxDistance = 80
	billboard.LightInfluence = 0
	billboard.Parent = pad
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.fromScale(1, 0.6)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.TextScaled = true
	titleLabel.TextColor3 = roofColor:Lerp(rgb(255, 255, 255), 0.25)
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
	prompt.ActionText = "Enter"
	prompt.ObjectText = title
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OpenPanel", panel)
	prompt.Parent = pad
end

------------------------------------------------------------------------
-- Vallée des champignons
------------------------------------------------------------------------

local function giantMushroom(position: Vector3, parent: Instance)
	local m = model("ChampignonGeant", parent)
	Build.candyStick(position + Vector3.new(0, 25, 0), 50, 14, rgb(255, 240, 225), m)
	local cap =
		Build.candy(position + Vector3.new(0, 56, 0), Vector3.new(70, 30, 70), rgb(240, 70, 120), m)
	for _ = 1, 10 do
		local angle = random:NextNumber(0, math.pi * 2)
		local r = random:NextNumber(6, 22)
		Build.candy(
			position + Vector3.new(math.cos(angle) * r, 69, math.sin(angle) * r),
			Vector3.new(7, 3, 7),
			rgb(255, 255, 255),
			m,
			false
		)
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
	-- Le cratère crache des boules de lave (HazardSystem), et tomber dedans tue.
	CollectionService:AddTag(crater, "Volcano")
	crater:SetAttribute("Deadly", true)
	CollectionService:AddTag(crater, "Lava")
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
		local flow = part({
			Size = Vector3.new(4, 0.6, 70),
			CFrame = CFrame.new(position + Vector3.new(0, 52, 0))
				* CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 0, 38)
				* CFrame.Angles(math.rad(-48), 0, 0),
			Color = rgb(255, 120, 30),
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, m)
		-- Les coulées du volcan tuent (les mares de lave du monde brûlent seulement).
		flow:SetAttribute("Deadly", true)
		CollectionService:AddTag(flow, "Lava")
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
		part({
			Size = Vector3.new(d, 3, d),
			Position = position - Vector3.new(0, 3 * i, 0),
			Color = rgb(170, 130, 90),
		}, m)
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

-- Arche géante en anneau (moitié haute d'un cercle de boules), assez haute pour passer dessous.
local function giantArch(
	position: Vector3,
	lookAt: Vector3,
	radius: number,
	colorA: Color3,
	colorB: Color3,
	parent: Instance
)
	local m = model("ArcheGeante", parent)
	local base = CFrame.lookAt(position, Vector3.new(lookAt.X, position.Y, lookAt.Z))
	local thickness = radius * 0.35
	local count = 14
	for i = 0, count do
		local angle = math.pi * i / count
		Build.candy(
			(
				base
				* CFrame.new(math.cos(angle) * radius, radius * 0.5 + math.sin(angle) * radius, 0)
			).Position,
			Vector3.one * thickness,
			if i % 2 == 0 then colorA else colorB,
			m
		)
	end
	-- Pieds jusqu'au sol.
	for _, x in { -radius, radius } do
		Build.candyStick(
			(base * CFrame.new(x, radius * 0.25, 0)).Position,
			radius * 0.5,
			thickness * 0.9,
			colorA,
			m
		)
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
			Size = Vector3.new(4, 1.2, 2 * math.pi * 24 / segments + 0.5),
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
	-- Jouets géants autour de la ville, derrière les bases.
	giantDie(origin + Vector3.new(221, 0, 195), 26, rgb(255, 255, 255), rgb(40, 40, 50), folder)
	giantDie(origin + Vector3.new(-228, 0, 214), 22, rgb(240, 60, 70), rgb(255, 255, 255), folder)
	giantDie(origin + Vector3.new(-214, 0, -208), 24, rgb(40, 40, 55), rgb(255, 255, 255), folder)
	giantDie(origin + Vector3.new(228, 0, -78), 18, rgb(255, 255, 255), rgb(240, 60, 70), folder)
	giantChips(origin + Vector3.new(-234, 0, 52), rgb(230, 50, 70), folder)
	giantChips(origin + Vector3.new(234, 0, 78), rgb(60, 140, 255), folder)
	giantChips(origin + Vector3.new(195, 0, -228), rgb(40, 180, 90), folder)
	-- Arches géantes aux deux sorties de la ville (route des mondes et zone VIP).
	giantArch(
		origin + Vector3.new(0, 0, 228),
		origin,
		22,
		rgb(255, 205, 50),
		rgb(90, 170, 255),
		folder
	)
	giantArch(
		origin + Vector3.new(0, 0, -228),
		origin,
		22,
		rgb(255, 205, 50),
		rgb(255, 110, 180),
		folder
	)
	balloon(origin + Vector3.new(208, 70, -182), Color3.fromRGB(255, 110, 110), folder)
	balloon(origin + Vector3.new(-195, 85, 156), Color3.fromRGB(110, 180, 255), folder)
	balloon(origin + Vector3.new(78, 95, 221), Color3.fromRGB(255, 210, 80), folder)
end

local BUILDERS: { [string]: (Vector3, Instance) -> () } = {
	ville = city,
	prairie = function(o, f)
		windmill(o + Vector3.new(95, 0, 40), f)
		windmill(o + Vector3.new(-100, 0, -60), f)
		balloon(o + Vector3.new(-60, 80, 80), Color3.fromRGB(255, 150, 80), f)
	end,
	foret = function(o, f)
		ancientTree(o + Vector3.new(-90, 0, 30), f)
		pond(o + Vector3.new(90, 0, -60), 26, f)
	end,
	plage = function(o, f)
		oasis(o + Vector3.new(90, 0, 0), f)
		pond(o + Vector3.new(-90, 0, 40), 40, f)
	end,
	desert = function(o, f)
		pyramid(o + Vector3.new(-90, 0, -40), f, true) -- avec la salle secrète (œuf Mystery)
		oasis(o + Vector3.new(90, 0, 70), f)
	end,
	canyon = function(o, f)
		cone(o + Vector3.new(90, 0, -60), 40, 50, rgb(200, 100, 65), 4, f)
		cone(o + Vector3.new(-95, 0, 50), 55, 60, rgb(185, 90, 60), 5, f)
		pyramid(o + Vector3.new(-90, 0, -90), f)
	end,
	neige = function(o, f)
		igloo(o + Vector3.new(80, 0, 40), f)
		igloo(o + Vector3.new(-80, 0, -50), f)
	end,
	glacier = function(o, f)
		iceCastle(o + Vector3.new(-90, 0, 20), f)
		igloo(o + Vector3.new(85, 0, -70), f)
	end,
	marais = function(o, f)
		pond(o + Vector3.new(80, 0, 50), 40, f)
		pond(o + Vector3.new(-80, 0, -60), 34, f)
		ancientTree(o + Vector3.new(-90, 0, 70), f)
	end,
	champignons = function(o, f)
		giantMushroom(o + Vector3.new(90, 0, -50), f)
		giantMushroom(o + Vector3.new(-90, 0, 60), f)
	end,
	cristaux = function(o, f)
		crystalArch(o + Vector3.new(-80, 0, -30), f)
		crystalArch(o + Vector3.new(80, 0, 60), f)
	end,
	bonbons = function(o, f)
		for i = 1, 8 do
			local side = if i % 2 == 0 then 1 else -1
			sporeOrb(
				o
					+ Vector3.new(
						side * random:NextNumber(40, 120),
						random:NextNumber(12, 35),
						random:NextNumber(-130, 130)
					),
				f
			)
		end
		balloon(o + Vector3.new(80, 70, 0), Color3.fromRGB(255, 120, 200), f)
		balloon(o + Vector3.new(-80, 80, -60), Color3.fromRGB(130, 230, 255), f)
	end,
	ruines = function(o, f)
		pyramid(o + Vector3.new(95, 0, 40), f)
		for i = 0, 3 do
			brazier(o + Vector3.new(if i < 2 then 20 else -20, 0, -60 + (i % 2) * 120), f)
		end
	end,
	cendres = function(o, f)
		for _ = 1, 12 do
			local side = if random:NextNumber() < 0.5 then 1 else -1
			obsidianSpike(
				o + Vector3.new(side * random:NextNumber(30, 130), 0, random:NextNumber(-130, 130)),
				f
			)
		end
	end,
	volcan = function(o, f)
		volcano(o + Vector3.new(110, 0, 0), f)
		for i = 0, 3 do
			brazier(o + Vector3.new(if i < 2 then 20 else -20, 0, -60 + (i % 2) * 120), f)
		end
	end,
	etoiles = function(o, f)
		for i = 1, 4 do
			local side = if i % 2 == 0 then 1 else -1
			floatingIsland(o + Vector3.new(side * 90, 40 + i * 8, -110 + i * 50), f)
		end
		rainbow(o + Vector3.new(-90, 0, 0), f)
	end,
	jungle = function(o, f)
		ancientTree(o + Vector3.new(-90, 0, 60), f)
		ancientTree(o + Vector3.new(95, 0, -70), f)
		pond(o + Vector3.new(85, 0, 60), 36, f)
		for i = 1, 6 do
			palm(o + Vector3.new(if i % 2 == 0 then 45 else -45, 0, -120 + i * 38), f)
		end
	end,
	recif = function(o, f)
		coralGarden(o + Vector3.new(-85, 0, -40), f)
		coralGarden(o + Vector3.new(90, 0, 50), f)
		for i = 1, 6 do
			local side = if i % 2 == 0 then 1 else -1
			sporeOrb(
				o
					+ Vector3.new(
						side * random:NextNumber(30, 120),
						random:NextNumber(8, 30),
						random:NextNumber(-130, 130)
					),
				f
			)
		end
	end,
	arcenciel = function(o, f)
		rainbow(o + Vector3.new(-90, 0, -40), f)
		rainbow(o + Vector3.new(90, 0, 60), f)
		balloon(o + Vector3.new(70, 75, -60), Color3.fromRGB(255, 140, 220), f)
		balloon(o + Vector3.new(-70, 85, 80), Color3.fromRGB(140, 220, 255), f)
	end,
	neon = function(o, f)
		local colors = { rgb(0, 255, 220), rgb(255, 60, 200), rgb(255, 230, 60), rgb(120, 90, 255) }
		for i = 1, 8 do
			local side = if i % 2 == 0 then 1 else -1
			neonTower(
				o + Vector3.new(side * random:NextNumber(50, 120), 0, -130 + i * 30),
				random:NextNumber(30, 70),
				colors[(i - 1) % #colors + 1],
				f
			)
		end
	end,
	galaxie = function(o, f)
		blackHole(o + Vector3.new(95, 45, 0), f)
		for i = 1, 3 do
			floatingIsland(o + Vector3.new(-90, 40 + i * 10, -100 + i * 55), f)
		end
	end,
	vip = function(o, f)
		rainbow(o + Vector3.new(-90, 0, 0), f)
		goldenFountain(o + Vector3.new(80, 0, 50), f)
		for i = 1, 3 do
			floatingIsland(
				o + Vector3.new(if i % 2 == 0 then 90 else -90, 45 + i * 6, -100 + i * 50),
				f
			)
		end
	end,
}

function Landmarks.build(worldId: string, origin: Vector3, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Monuments"
	folder.Parent = parent
	local builder = BUILDERS[worldId]
	if builder then
		builder(origin, folder)
	end
	-- Dans chaque monde : des lampadaires bonbons le long de la route, des parterres de fleurs,
	-- une arche géante au-dessus de la route et un dé, aux couleurs du monde.
	local info = GameData.getWorld(worldId)
	if info and info.index ~= 0 then
		local accent = info.portalColor
		for z = -info.half + 30, info.half - 30, 40 do
			local side = if (z // 40) % 2 == 0 then 1 else -1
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
		for _, offset in { Vector3.new(45, 0, -60), Vector3.new(-50, 0, 70) } do
			local center = origin + offset
			Build.gloss(
				Build.cylinder(center + Vector3.new(0, 0.5, 0), 1, 14, rgb(255, 255, 255), folder)
			)
			Build.gloss(
				Build.cylinder(center + Vector3.new(0, 0.6, 0), 1.1, 12, rgb(120, 85, 60), folder)
			)
			for i = 1, 10 do
				local angle = i / 10 * math.pi * 2
				local r = if i % 2 == 0 then 3 else 4.5
				Build.candy(
					center + Vector3.new(math.cos(angle) * r, 1.8, math.sin(angle) * r),
					Vector3.one * 1.6,
					if i % 3 == 0
						then rgb(255, 255, 255)
						elseif i % 3 == 1 then accent
						else rgb(255, 220, 80),
					folder,
					false
				)
			end
		end
	end

	-- Dans chaque monde : une arche géante au-dessus de la route, aux couleurs du monde.
	local world = GameData.getWorld(worldId)
	if world and world.index ~= 0 then
		giantArch(origin, origin + Vector3.zAxis, 22, world.portalColor, rgb(255, 255, 255), folder)
		giantDie(
			origin + Vector3.new(-120, 0, -110),
			16,
			world.portalColor,
			rgb(255, 255, 255),
			folder
		)
	end
end

return Landmarks
