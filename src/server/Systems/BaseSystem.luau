--!strict
-- Les bases des joueurs. Chaque joueur reçoit une base en arrivant (8 places autour du centre).
-- Sur la base, l'établi sert à craquer le code des coffres :
--   1. le joueur arrive avec un coffre sur la tête et appuie sur E -> le craquage commence ;
--   2. il attend (le temps dépend du coffre et de l'amélioration "Fast Cracking") ;
--   3. il appuie sur E pour récupérer : beaucoup de pièces OU un pet rare.
-- Le craquage continue même si le joueur se déconnecte (c'est sauvegardé).
--
-- Toutes les bases sont au milieu, dans la Ville des bases. Les autres joueurs peuvent VOLER
-- le coffre posé sur ton établi (touche E maintenue) et l'emporter dans leur base.
-- Rattrape le voleur (touche-le) pour reprendre ton coffre ! Le coffre légendaire acheté
-- en Robux ne peut pas être volé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local Format = require(Shared:WaitForChild("Format"))
local TexturePack = require(Shared:WaitForChild("TexturePack"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local ChestSystem = require(Systems:WaitForChild("ChestSystem"))
local PassSystem = require(Systems:WaitForChild("PassSystem"))
local GateSystem = require(Systems:WaitForChild("GateSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local BASE_COUNT = 10 -- 10 joueurs max par serveur : un mini casino chacun
local BASE_RADIUS = 165 -- distance des bases au centre
local HOUSE_BENCHES = 4 -- établis dans la maison (1 au début + amélioration Workbench)
local LOCK_COOLDOWN = 60 -- secondes avant de pouvoir reverrouiller
local BASE_SIZE = 40

local BaseSystem = {}

-- Un établi : un emplacement où craquer un coffre. Les 4 premiers sont dans la maison,
-- les suivants (agrandissement de la base) sont dans le jardin, sous un petit kiosque.
type Bench = {
	slot: string, -- "1" à "8" (clé dans data.benches)
	part: BasePart,
	prompt: ProximityPrompt,
	stealPrompt: ProximityPrompt,
	status: TextLabel,
	bar: Frame, -- barre de progression du craquage
	display: Model?, -- coffre posé sur l'établi
	displayedChest: string?,
	inside: boolean, -- dans la maison (protégé par le verrou)
}

type Base = {
	model: Model,
	center: CFrame, -- centre du sol, tourné vers la place centrale
	owner: Player?,
	sign: TextLabel,
	plate: TextLabel, -- nom écrit sur le panneau jaune de la façade
	benches: { Bench },
	extension: Model?, -- agrandissement (sol + établis du jardin)
	extensionLevel: number,
	lockUntil: number, -- heure os.clock() de fin du verrou
	lockReadyAt: number, -- heure os.clock() où le verrou peut resservir
	barrier: BasePart, -- mur laser de la porte
	lockPrompt: ProximityPrompt,
	lockLabel: TextLabel,
	appliedSkin: string, -- skin de maison affiché en ce moment
}

local bases: { Base } = {}

-- Couleur de chaque base.
local BASE_COLORS = {
	Color3.fromRGB(255, 100, 110),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(255, 180, 60),
	Color3.fromRGB(150, 110, 240),
	Color3.fromRGB(80, 200, 140),
	Color3.fromRGB(255, 130, 200),
	Color3.fromRGB(60, 200, 220),
	Color3.fromRGB(240, 220, 70),
}
local random = Random.new()

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

local function makeBillboard(
	parent: Instance,
	size: UDim2,
	offset: Vector3,
	maxDistance: number
): TextLabel
	local billboard = Instance.new("BillboardGui")
	billboard.Size = size
	billboard.StudsOffset = offset
	billboard.MaxDistance = maxDistance
	billboard.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = ""
	label.Parent = billboard
	return label
end

-- Fabrique un établi (avec ses invites et son minuteur) à l'endroit donné.
local function buildBench(slot: string, cframe: CFrame, inside: boolean, parent: Instance): Bench
	local bench = part({
		Name = "Etabli",
		Material = Enum.Material.WoodPlanks,
		Size = Vector3.new(8, 2.6, 5),
		CFrame = cframe,
		Color = Color3.fromRGB(90, 110, 160),
		-- On passe au travers : un joueur qui campe devant ne bloque plus l'entrée.
		CanCollide = false,
	})
	bench.Parent = parent
	part({
		Name = "Lumiere",
		Size = Vector3.new(8.4, 0.4, 5.4),
		CFrame = cframe * CFrame.new(0, 1.4, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(80, 220, 255),
		CanCollide = false,
	}).Parent =
		parent

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Etabli"
	prompt.ActionText = "Place chest"
	prompt.ObjectText = `Workbench {slot}`
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = bench

	-- Invite pour les autres joueurs : voler le coffre (le client la cache sur sa propre base).
	local stealPrompt = Instance.new("ProximityPrompt")
	stealPrompt.Name = "Voler"
	stealPrompt.ActionText = "Steal chest"
	stealPrompt.ObjectText = `Workbench {slot}`
	stealPrompt.HoldDuration = 2
	stealPrompt.MaxActivationDistance = 8
	stealPrompt.RequiresLineOfSight = false
	stealPrompt.KeyboardKeyCode = Enum.KeyCode.F
	stealPrompt.Enabled = false
	stealPrompt.Parent = bench

	-- Gros minuteur au-dessus du coffre, toujours visible (même à travers la porte).
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(240, 86)
	billboard.StudsOffset = Vector3.new(0, 6.5, 0)
	billboard.MaxDistance = 60
	billboard.AlwaysOnTop = true
	billboard.Parent = bench
	local status = Instance.new("TextLabel")
	status.Size = UDim2.new(1, 0, 0, 58)
	status.BackgroundTransparency = 1
	status.TextColor3 = Color3.new(1, 1, 1)
	status.Font = Enum.Font.FredokaOne
	status.TextScaled = true
	status.Text = ""
	status.Parent = billboard
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(35, 25, 45)
	stroke.Parent = status
	local barBack = Instance.new("Frame")
	barBack.Size = UDim2.new(0.8, 0, 0, 18)
	barBack.Position = UDim2.new(0.1, 0, 0, 62)
	barBack.BackgroundColor3 = Color3.fromRGB(35, 25, 45)
	barBack.Visible = false
	barBack.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = barBack
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(0, 1)
	bar.BackgroundColor3 = Color3.fromRGB(255, 210, 60)
	bar.Parent = barBack
	corner:Clone().Parent = bar

	return {
		slot = slot,
		part = bench,
		prompt = prompt,
		stealPrompt = stealPrompt,
		status = status,
		bar = bar,
		display = nil,
		displayedChest = nil,
		inside = inside,
	}
end

local function buildBase(index: number, folder: Folder): Base
	-- Décalé d'un demi-cran pour laisser la route (axe Z) libre.
	local angle = (index - 0.5) / BASE_COUNT * math.pi * 2
	local position = Vector3.new(math.sin(angle) * BASE_RADIUS, 0, math.cos(angle) * BASE_RADIUS)
	-- La base "regarde" vers le centre.
	local center = CFrame.lookAt(position, Vector3.zero)

	local model = Instance.new("Model")
	model.Name = `Base{index}`

	-- Chaque base a sa couleur (sol, murets, arche).
	local accent = BASE_COLORS[(index - 1) % #BASE_COLORS + 1]
	model:SetAttribute("Accent", accent)

	-- Sol : plateforme à la couleur de la base, avec un bord épais plus foncé.
	local h, sat, v = accent:ToHSV()
	local floor = part({
		Name = "Sol",
		Size = Vector3.new(BASE_SIZE, 1, BASE_SIZE),
		CFrame = center * CFrame.new(0, 0.4, 0),
		Color = Color3.fromHSV(h, sat, v * 0.7),
	})
	floor.Parent = model
	part({
		Name = "Dessus",
		Material = Enum.Material.WoodPlanks,
		Size = Vector3.new(BASE_SIZE - 3, 1, BASE_SIZE - 3),
		CFrame = center * CFrame.new(0, 0.55, 0),
		Color = Color3.fromHSV(h, sat * 0.35, 1),
	}).Parent =
		model

	-- Mini casino au fond du terrain : l'établi est à l'intérieur, la porte regarde la place.
	-- (Repère local : -Z = vers le centre de la ville, +Z = le fond du terrain.)
	local wallColor = Color3.fromHSV(h, sat * 0.45, 1)
	local trim = Color3.fromRGB(255, 255, 255)
	local roofColor = accent
	local houseFront, houseBack = -1, 19 -- de z = -1 à z = 19
	local houseHalfWidth = 15
	local wallHeight = 11
	local depth = houseBack - houseFront
	local midZ = (houseFront + houseBack) / 2
	-- Matières Roblox intégrées pour donner de la texture (crépi, tuiles, briques...).
	local WALL_MATERIALS: { [string]: Enum.Material } = {
		Mur = Enum.Material.Marble,
		Facade = Enum.Material.Marble,
		Linteau = Enum.Material.Marble,
		Pignon = Enum.Material.Marble,
		Corniche = Enum.Material.Foil,
		Cheminee = Enum.Material.Brick,
		Cloture = Enum.Material.Wood,
		Volet = Enum.Material.Wood,
	}
	local function wallPart(name: string, size: Vector3, offset: CFrame, color: Color3)
		part({
			Name = name,
			Size = size,
			CFrame = center * offset,
			Color = color,
			Material = WALL_MATERIALS[name] or Enum.Material.SmoothPlastic,
		}).Parent =
			model
	end
	-- Murs du fond et des côtés.
	wallPart(
		"Mur",
		Vector3.new(houseHalfWidth * 2, wallHeight, 1.2),
		CFrame.new(0, 1 + wallHeight / 2, houseBack),
		wallColor
	)
	for _, side in { -1, 1 } do
		wallPart(
			"Mur",
			Vector3.new(1.2, wallHeight, depth),
			CFrame.new(side * houseHalfWidth, 1 + wallHeight / 2, midZ),
			wallColor
		)
		-- Sur le côté : un gros losange néon (comme le carreau des cartes) au lieu d'une fenêtre.
		for k = -1, 1, 2 do
			part({
				Name = "Losange",
				Size = Vector3.new(0.6, 3.4, 3.4),
				CFrame = center
					* CFrame.new(side * (houseHalfWidth + 0.5), 6.5, midZ + k * 4.5)
					* CFrame.Angles(math.rad(45), 0, 0),
				Color = if k < 0 then Color3.fromRGB(255, 60, 80) else Color3.fromRGB(255, 215, 60),
				Material = Enum.Material.Neon,
				CanCollide = false,
			}).Parent =
				model
		end
	end
	-- Façade avec une grande porte ouverte au milieu (12 de large).
	local doorHalf = 6
	local sideWidth = houseHalfWidth - doorHalf
	for _, side in { -1, 1 } do
		wallPart(
			"Facade",
			Vector3.new(sideWidth, wallHeight, 1.2),
			CFrame.new(side * (doorHalf + sideWidth / 2), 1 + wallHeight / 2, houseFront),
			wallColor
		)
		-- Fenêtre ronde de chaque côté de la porte.
		local round = part({
			Name = "Hublot",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1.4, 3.6, 3.6),
			CFrame = center
				* CFrame.new(side * (doorHalf + sideWidth / 2), 6.5, houseFront)
				* CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.fromRGB(170, 225, 255),
			Material = Enum.Material.Glass,
		})
		round.Parent = model
		-- Cadre de porte blanc.
		wallPart(
			"Cadre",
			Vector3.new(1, 9, 1.6),
			CFrame.new(side * (doorHalf - 0.5), 5.5, houseFront),
			trim
		)
	end
	wallPart(
		"Linteau",
		Vector3.new(doorHalf * 2, wallHeight - 8, 1.2),
		CFrame.new(0, 1 + 8 + (wallHeight - 8) / 2, houseFront),
		wallColor
	)
	wallPart("Cadre", Vector3.new(doorHalf * 2 + 1, 1, 1.6), CFrame.new(0, 9.5, houseFront), trim)
	-- Toit plat de casino, et grand fronton devant (là où sont le nom et l'enseigne).
	local roofRise = 8 -- hauteur du fronton au-dessus des murs
	local gold = Color3.fromRGB(255, 200, 60)
	part({
		Name = "Toit",
		Material = Enum.Material.SmoothPlastic,
		Size = Vector3.new(houseHalfWidth * 2 + 2.4, 1.4, depth + 2.4),
		CFrame = center * CFrame.new(0, 1 + wallHeight + 0.7, midZ),
		Color = roofColor,
	}).Parent =
		model
	wallPart(
		"Pignon",
		Vector3.new(houseHalfWidth * 2 + 2.4, roofRise, 1.2),
		CFrame.new(0, 1 + wallHeight + roofRise / 2, houseFront),
		wallColor
	)
	-- Corniche dorée en haut du fronton et au bord du toit.
	wallPart(
		"Corniche",
		Vector3.new(houseHalfWidth * 2 + 3.4, 1, 2),
		CFrame.new(0, 1 + wallHeight + roofRise + 0.5, houseFront),
		gold
	)
	for _, side in { -1, 1 } do
		wallPart(
			"Corniche",
			Vector3.new(1, 1, depth + 2.4),
			CFrame.new(side * (houseHalfWidth + 1.2), 1 + wallHeight + 1.6, midZ),
			gold
		)
	end
	wallPart(
		"Corniche",
		Vector3.new(houseHalfWidth * 2 + 3.4, 1, 1),
		CFrame.new(0, 1 + wallHeight + 1.6, houseBack + 1.2),
		gold
	)
	-- Colonnes dorées de chaque côté de la porte.
	for _, side in { -1, 1 } do
		local column = part({
			Name = "Colonne",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(wallHeight, 1.6, 1.6),
			CFrame = center
				* CFrame.new(side * 7.6, 1 + wallHeight / 2, houseFront - 1.2)
				* CFrame.Angles(0, 0, math.rad(90)),
			Color = gold,
			Material = Enum.Material.Foil,
		})
		column.Parent = model
	end
	-- Enseigne "CASINO" en haut du fronton (le nom du joueur est juste dessous).
	local marquee = part({
		Name = "Enseigne",
		Size = Vector3.new(14, 2.6, 0.5),
		CFrame = center * CFrame.new(0, 18.6, houseFront - 0.9),
		Color = Color3.fromRGB(150, 20, 40),
		CanCollide = false,
	})
	marquee.Parent = model
	local marqueeGui = Instance.new("SurfaceGui")
	marqueeGui.Face = Enum.NormalId.Front
	marqueeGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	marqueeGui.PixelsPerStud = 40
	marqueeGui.LightInfluence = 0
	marqueeGui.Parent = marquee
	local marqueeText = Instance.new("TextLabel")
	marqueeText.Size = UDim2.fromScale(1, 1)
	marqueeText.BackgroundTransparency = 1
	marqueeText.Font = Enum.Font.FredokaOne
	marqueeText.TextScaled = true
	marqueeText.TextColor3 = Color3.fromRGB(255, 225, 90)
	marqueeText.Text = "★ CASINO ★"
	marqueeText.Parent = marqueeGui
	local marqueeStroke = Instance.new("UIStroke")
	marqueeStroke.Color = Color3.fromRGB(90, 10, 20)
	marqueeStroke.Thickness = 3
	marqueeStroke.Parent = marqueeText

	-- Gros jouets de casino sur le toit : deux dés et une pile de jetons.
	local roofTop = 1 + wallHeight + 1.4
	local function die(offset: Vector3, turn: number)
		local cube = Build.gloss(part({
			Name = "De",
			Size = Vector3.one * 4,
			CFrame = center * CFrame.new(offset + Vector3.new(0, 2, 0)) * CFrame.Angles(0, turn, 0),
			Color = Color3.fromRGB(255, 255, 255),
		}))
		cube.Parent = model
		-- Points noirs sur la face avant et le dessus.
		for _, pip in
			{ Vector3.new(-1, 1, -2.05), Vector3.new(1, -1, -2.05), Vector3.new(0, 0, -2.05) }
		do
			part({
				Name = "Point",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.9, 0.9, 0.3),
				CFrame = cube.CFrame * CFrame.new(pip),
				Color = Color3.fromRGB(30, 25, 35),
				CanCollide = false,
			}).Parent =
				model
		end
		for _, pip in { Vector3.new(-1, 2.05, -1), Vector3.new(1, 2.05, 1) } do
			part({
				Name = "Point",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.9, 0.3, 0.9),
				CFrame = cube.CFrame * CFrame.new(pip),
				Color = Color3.fromRGB(220, 40, 60),
				CanCollide = false,
			}).Parent =
				model
		end
	end
	die(Vector3.new(-8, roofTop, midZ + 2), math.rad(20))
	die(Vector3.new(-3.5, roofTop, midZ + 4), math.rad(-15))
	for k = 0, 3 do
		local chip = part({
			Name = "Jeton",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.9, 5, 5),
			CFrame = center
				* CFrame.new(8, roofTop + 0.45 + k * 0.95, midZ + 3 + k * 0.15)
				* CFrame.Angles(0, 0, math.rad(90)),
			Color = BASE_COLORS[(index + k) % #BASE_COLORS + 1],
		})
		chip.Parent = model
		part({
			Name = "Jeton",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.95, 3, 3),
			CFrame = chip.CFrame,
			Color = Color3.fromRGB(255, 255, 255),
			CanCollide = false,
		}).Parent =
			model
	end

	-- Détails cartoon de la maison.
	local function deco(name: string, props: { [string]: any }, offset: CFrame): Part
		props.Name = name
		props.CFrame = center * offset
		local p = Build.gloss(part(props))
		p.Parent = model
		return p
	end
	local function knob(diameter: number, color: Color3, offset: Vector3, neon: boolean?): Part
		local p = deco("Deco", {
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * diameter,
			Color = color,
			CanCollide = false,
			CastShadow = diameter >= 3,
			Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		}, CFrame.new(offset))
		if neon then
			p.Material = Enum.Material.Neon
		end
		return p
	end
	-- Coins blancs arrondis.
	for _, x in { -houseHalfWidth, houseHalfWidth } do
		for _, z in { houseFront, houseBack } do
			deco(
				"Coin",
				{ Size = Vector3.new(1.8, wallHeight, 1.8), Color = trim },
				CFrame.new(x, 1 + wallHeight / 2, z)
			)
			knob(2.2, accent, Vector3.new(x, 1 + wallHeight + 0.4, z))
		end
	end
	-- Ampoules de casino tout autour du fronton (jaune / blanc, comme une enseigne de Vegas).
	local bulb = 0
	for x = -houseHalfWidth - 0.8, houseHalfWidth + 0.8, 2 do
		knob(
			0.8,
			if bulb % 2 == 0 then Color3.fromRGB(255, 230, 120) else Color3.fromRGB(255, 255, 255),
			Vector3.new(x, 1 + wallHeight + roofRise + 0.4, houseFront - 2.3),
			true
		)
		bulb += 1
	end
	for y = 1 + wallHeight + 0.6, 1 + wallHeight + roofRise - 1, 1.8 do
		for _, side in { -1, 1 } do
			knob(
				0.8,
				Color3.fromRGB(255, 230, 120),
				Vector3.new(side * (houseHalfWidth + 0.6), y, houseFront - 2.3),
				true
			)
		end
	end
	-- Arc de petites ampoules au-dessus de la porte.
	for k = 0, 8 do
		local a = math.rad(k * 22.5)
		knob(
			0.8,
			if k % 2 == 0 then Color3.fromRGB(255, 240, 150) else Color3.fromRGB(255, 255, 255),
			Vector3.new(math.cos(a) * 5.6, 9.6 + math.sin(a) * 2.6, houseFront - 0.9),
			true
		)
	end
	-- Tapis d'entrée et deux pots de fleurs.
	-- Tapis rouge jusqu'à l'entrée du terrain, avec des cordons de velours.
	deco("Tapis", {
		Size = Vector3.new(7, 0.2, 18),
		Color = Color3.fromRGB(200, 25, 45),
		Material = Enum.Material.Fabric,
		CanCollide = false,
	}, CFrame.new(0, 1.15, houseFront - 9))
	for _, side in { -1, 1 } do
		for z = -15, -3, 6 do
			deco("Poteau", {
				Size = Vector3.new(0.5, 3, 0.5),
				Color = Color3.fromRGB(255, 200, 60),
				Material = Enum.Material.Foil,
				CanCollide = false,
			}, CFrame.new(side * 4.4, 2.5, z))
			knob(0.9, Color3.fromRGB(255, 200, 60), Vector3.new(side * 4.4, 4.1, z))
		end
		deco("Cordon", {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(12, 0.35, 0.35),
			Color = Color3.fromRGB(170, 20, 40),
			Material = Enum.Material.Fabric,
			CanCollide = false,
		}, CFrame.new(side * 4.4, 3.5, -9) * CFrame.Angles(0, math.rad(90), 0))
	end
	for _, side in { -1, 1 } do
		deco("Pot", {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2, 2.4, 2.4),
			Color = Color3.fromRGB(215, 120, 80),
		}, CFrame.new(side * 7.5, 2, houseFront - 2) * CFrame.Angles(0, 0, math.rad(90)))
		knob(3, Color3.fromRGB(90, 200, 90), Vector3.new(side * 7.5, 3.8, houseFront - 2))
		knob(
			0.8,
			BASE_COLORS[(index + 2) % #BASE_COLORS + 1],
			Vector3.new(side * 7.2, 5, houseFront - 3)
		)
		-- Jardinière sous chaque fenêtre de côté.
		deco(
			"Jardiniere",
			{ Size = Vector3.new(1.4, 1.2, 6.5), Color = accent },
			CFrame.new(side * (houseHalfWidth + 0.9), 4, midZ)
		)
		for k = -1, 1 do
			knob(
				1.2,
				BASE_COLORS[(index + k + 4) % #BASE_COLORS + 1],
				Vector3.new(side * (houseHalfWidth + 0.9), 4.9, midZ + k * 2)
			)
		end
	end
	-- Grosses boules aux coins du terrain.
	for _, x in { -BASE_SIZE / 2 + 0.5, BASE_SIZE / 2 - 0.5 } do
		for _, z in { -BASE_SIZE / 2 + 0.5, BASE_SIZE / 2 - 0.5 } do
			knob(2.6, accent, Vector3.new(x, 1.6, z))
		end
	end
	-- Lanternes à l'entrée du terrain.
	for _, side in { -1, 1 } do
		deco("Lanterne", {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(5, 0.6, 0.6),
			Color = Color3.fromRGB(60, 50, 70),
		}, CFrame.new(side * 4, 3.5, -19) * CFrame.Angles(0, 0, math.rad(90)))
		knob(1.6, Color3.fromRGB(255, 230, 150), Vector3.new(side * 4, 6.4, -19), true)
	end
	-- Machines à sous : deux devant (décor) et deux à l'intérieur, le long des murs.
	local function slotMachine(offset: Vector3, turn: number)
		local base = center * CFrame.new(offset) * CFrame.Angles(0, turn, 0)
		local body = Build.gloss(part({
			Name = "MachineASous",
			Size = Vector3.new(2.6, 4.4, 2),
			CFrame = base * CFrame.new(0, 2.2, 0),
			Color = Color3.fromRGB(200, 30, 50),
		}))
		body.Parent = model
		part({
			Name = "Ecran",
			Size = Vector3.new(2, 1.2, 0.2),
			CFrame = base * CFrame.new(0, 3.2, -1.05),
			Color = Color3.fromRGB(255, 250, 230),
			Material = Enum.Material.Neon,
			CanCollide = false,
		}).Parent =
			model
		for k = -1, 1 do
			part({
				Name = "Rouleau",
				Size = Vector3.new(0.5, 0.8, 0.1),
				CFrame = base * CFrame.new(k * 0.62, 3.2, -1.17),
				Color = if k == 0
					then Color3.fromRGB(255, 60, 80)
					else Color3.fromRGB(255, 190, 40),
				CanCollide = false,
			}).Parent =
				model
		end
		part({
			Name = "Chapeau",
			Size = Vector3.new(2.8, 0.6, 2.2),
			CFrame = base * CFrame.new(0, 4.7, 0),
			Color = Color3.fromRGB(255, 200, 60),
			Material = Enum.Material.Foil,
		}).Parent =
			model
		-- Le levier sur le côté.
		part({
			Name = "Levier",
			Size = Vector3.new(0.3, 2, 0.3),
			CFrame = base * CFrame.new(1.5, 3.6, 0),
			Color = Color3.fromRGB(220, 220, 230),
			CanCollide = false,
		}).Parent =
			model
		knob(
			0.8,
			Color3.fromRGB(255, 50, 70),
			(center:Inverse() * base * CFrame.new(1.5, 4.7, 0)).Position
		)
	end
	slotMachine(Vector3.new(11, 1, -16), 0)
	slotMachine(Vector3.new(-11, 1, -16), 0)
	slotMachine(Vector3.new(-13, 1, 2.5), math.rad(-90))
	slotMachine(Vector3.new(13, 1, 2.5), math.rad(90))
	-- Buissons ronds dans le jardin.
	for _, side in { -1, 1 } do
		knob(3.4, Color3.fromRGB(80, 195, 95), Vector3.new(side * 12, 2.4, -6))
		knob(2.4, Color3.fromRGB(110, 220, 110), Vector3.new(side * 13.5, 2, -4.5))
	end
	-- Lumière chaude à l'intérieur.
	local lamp = part({
		Name = "Lampe",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.6,
		CFrame = center * CFrame.new(0, wallHeight - 0.5, midZ),
		Color = Color3.fromRGB(255, 230, 160),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	lamp.Parent = model
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 160)
	light.Range = 18
	light.Brightness = 1.5
	light.Parent = lamp

	-- Jardin devant la maison : petite clôture blanche sur les côtés et des fleurs.
	for _, side in { -1, 1 } do
		for z = -19, -3, 4 do
			wallPart("Cloture", Vector3.new(0.6, 2.6, 0.6), CFrame.new(side * 19, 2.3, z), trim)
		end
		wallPart("Cloture", Vector3.new(0.4, 0.5, 17), CFrame.new(side * 19, 3, -11), trim)
		for i = 0, 3 do
			local flower = part({
				Name = "Fleur",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 1.4,
				CFrame = center * CFrame.new(side * 16.5, 2.4, -16 + i * 3.5),
				Color = BASE_COLORS[(index + i) % #BASE_COLORS + 1],
				CanCollide = false,
			})
			flower.Parent = model
			part({
				Name = "Tige",
				Size = Vector3.new(0.25, 1.2, 0.25),
				CFrame = center * CFrame.new(side * 16.5, 1.6, -16 + i * 3.5),
				Color = Color3.fromRGB(80, 170, 70),
				CanCollide = false,
			}).Parent =
				model
		end
	end

	-- Les 4 établis de la maison (2 rangées de 2, une allée au milieu).
	local benches: { Bench } = {}
	for slot, offset in { { -6.5, 6.5 }, { 6.5, 6.5 }, { -6.5, 14.5 }, { 6.5, 14.5 } } do
		table.insert(
			benches,
			buildBench(tostring(slot), center * CFrame.new(offset[1], 2.4, offset[2]), true, model)
		)
	end

	-- Verrou de la base : un gros bouton près de la porte et un mur laser dans l'entrée.
	local barrier = part({
		Name = "MurLaser",
		Size = Vector3.new(12, 9, 0.4),
		CFrame = center * CFrame.new(0, 5.5, houseFront),
		Color = Color3.fromRGB(255, 60, 80),
		Material = Enum.Material.ForceField,
		Transparency = 1,
		CanCollide = false,
		CastShadow = false,
	})
	barrier.Parent = model
	wallPart("PiedBouton", Vector3.new(1.2, 3, 1.2), CFrame.new(-11, 2.5, houseFront - 3), trim)
	local button = part({
		Name = "BoutonVerrou",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, 2.2, 2.2),
		CFrame = center * CFrame.new(-11, 4.3, houseFront - 3) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 70, 80),
		Material = Enum.Material.Neon,
	})
	button.Parent = model
	local lockPrompt = Instance.new("ProximityPrompt")
	lockPrompt.Name = "Verrou"
	lockPrompt.ActionText = "Lock base"
	lockPrompt.ObjectText = "Security"
	lockPrompt.MaxActivationDistance = 8
	lockPrompt.RequiresLineOfSight = false
	lockPrompt.KeyboardKeyCode = Enum.KeyCode.R
	lockPrompt.Parent = button
	local lockLabel = makeBillboard(button, UDim2.fromOffset(170, 36), Vector3.new(0, 3.2, 0), 40)
	-- Toujours devant : la colonne dorée de la porte le cachait à moitié.
	local lockBillboard = lockLabel.Parent
	if lockBillboard and lockBillboard:IsA("BillboardGui") then
		lockBillboard.AlwaysOnTop = true
	end

	-- Panneau avec le nom du propriétaire.
	local post = part({
		Name = "Panneau",
		Size = Vector3.new(12, 4, 0.6),
		CFrame = center * CFrame.new(0, 14.8, -1.9), -- au-dessus de l'arc d'ampoules
		Color = Color3.fromRGB(255, 170, 70),
	})
	post.Parent = model
	part({
		Name = "Cadre",
		Size = Vector3.new(13, 5, 0.4),
		CFrame = post.CFrame * CFrame.new(0, 0, 0.2),
		Color = Color3.fromRGB(255, 205, 60),
		Reflectance = 0.2,
	}).Parent =
		model
	local sign = makeBillboard(post, UDim2.fromOffset(220, 40), Vector3.new(0, 8, 0), 140)
	sign.Text = "" -- base libre : pas de panneau
	-- Texte écrit directement sur le panneau jaune (face vers la place).
	local plateGui = Instance.new("SurfaceGui")
	plateGui.Face = Enum.NormalId.Front
	plateGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	plateGui.PixelsPerStud = 40
	plateGui.Parent = post
	local plate = Instance.new("TextLabel")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundTransparency = 1
	plate.Font = Enum.Font.FredokaOne
	plate.TextScaled = true
	plate.TextColor3 = Color3.new(1, 1, 1)
	plate.Text = "FREE"
	plate.Parent = plateGui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(120, 60, 20)
	stroke.Thickness = 3
	stroke.Parent = plate
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 16)
	padding.PaddingRight = UDim.new(0, 16)
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.Parent = plate

	model.PrimaryPart = floor
	-- Toujours chargée chez les joueurs, même de loin (pour le marqueur "TA BASE").
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = folder

	return {
		model = model,
		center = center,
		owner = nil,
		sign = sign,
		plate = plate,
		benches = benches,
		extension = nil,
		extensionLevel = 0,
		lockUntil = 0,
		lockReadyAt = 0,
		barrier = barrier,
		lockPrompt = lockPrompt,
		lockLabel = lockLabel,
		appliedSkin = "cottage",
	}
end

function BaseSystem.getBase(player: Player): Base?
	for _, base in bases do
		if base.owner == player then
			return base
		end
	end
	return nil
end

-- Vrai si le joueur se tient sur le terrain de sa propre base (là, on ne peut pas le frapper :
-- il peut poser son coffre tranquille).
function BaseSystem.isInOwnBase(player: Player): boolean
	local base = BaseSystem.getBase(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not base or not root then
		return false
	end
	local localPos = base.center:PointToObjectSpace(root.Position)
	local half = BASE_SIZE / 2 + 6 * base.extensionLevel + 2
	return math.abs(localPos.X) < half and math.abs(localPos.Z) < half and localPos.Y < 30
end

local function teleportToBase(player: Player)
	local base = BaseSystem.getBase(player)
	local character = player.Character
	if base and character then
		character:PivotTo(base.center * CFrame.new(0, 5, 0) * CFrame.Angles(0, math.pi, 0))
	end
end

-- Temps de craquage avec l'amélioration et le pass "Crack rapide".
local function crackTimeFor(player: Player, data: Types.PlayerData, chestId: string): number
	local seconds =
		GameData.getCrackTime(GameData.Chests[chestId], DataSystem.getUpgradeLevel(data, "crack"))
	if PassSystem.owns(player, "fastCrack") then
		seconds = math.ceil(seconds / 2)
	end
	return seconds
end

-- Affiche (ou enlève) le coffre posé sur un établi.
local function setDisplay(base: Base, bench: Bench, chestId: string?)
	if bench.displayedChest == chestId then
		return
	end
	if bench.display then
		bench.display:Destroy()
		bench.display = nil
	end
	bench.displayedChest = chestId
	if chestId then
		local model = ChestSystem.buildChestModel(chestId)
		model:PivotTo(bench.part.CFrame * CFrame.new(0, 3.1, 0))
		-- Étincelles pendant le craquage.
		local body = model.PrimaryPart
		if body then
			Build.particles(
				body,
				GameData.Chests[chestId].color,
				{ Rate = 8, Speed = NumberRange.new(2, 4) }
			)
		end
		model.Parent = base.model
		bench.display = model
	end
end

-- Nombre d'établis utilisables : 1 + amélioration "Workbench" + 2 par agrandissement.
local function benchCount(data: Types.PlayerData): number
	return 1
		+ DataSystem.getUpgradeLevel(data, "benches")
		+ 2 * DataSystem.getUpgradeLevel(data, "expand")
end

local function isLocked(base: Base): boolean
	return os.clock() < base.lockUntil
end

local onPromptTriggered: (base: Base, bench: Bench, player: Player) -> ()
local onStealTriggered: (base: Base, bench: Bench, thief: Player) -> ()

local function wireBench(base: Base, bench: Bench)
	bench.prompt.Triggered:Connect(function(player)
		onPromptTriggered(base, bench, player)
	end)
	bench.stealPrompt.Triggered:Connect(function(player)
		onStealTriggered(base, bench, player)
	end)
end

-- Agrandissement de la base : le terrain grandit et des établis apparaissent dans le jardin,
-- sous de petits kiosques (ils ne sont pas protégés par le verrou de la maison !).
local function buildExtension(base: Base, level: number)
	if base.extensionLevel == level then
		return
	end
	if base.extension then
		base.extension:Destroy()
		base.extension = nil
	end
	for i = #base.benches, HOUSE_BENCHES + 1, -1 do
		local bench = base.benches[i]
		if bench.display then
			bench.display:Destroy()
		end
		table.remove(base.benches, i)
	end
	base.extensionLevel = level
	if level <= 0 then
		return
	end
	local accent = base.model:GetAttribute("Accent")
	local color = if typeof(accent) == "Color3" then accent else Color3.fromRGB(255, 180, 60)
	local h, sat, v = color:ToHSV()
	local model = Instance.new("Model")
	model.Name = "Agrandissement"
	local center = base.center
	local inner = BASE_SIZE / 2
	local half = inner + 6 * level
	local band = half - inner
	local function strip(size: Vector3, offset: Vector3)
		part({
			Name = "Sol",
			Size = size,
			CFrame = center * CFrame.new(offset + Vector3.new(0, 0.4, 0)),
			Color = Color3.fromHSV(h, sat, v * 0.7),
		}).Parent =
			model
		part({
			Name = "Dessus",
			Size = size - Vector3.new(1.5, -0.01, 1.5),
			CFrame = center * CFrame.new(offset + Vector3.new(0, 0.55, 0)),
			Color = Color3.fromHSV(h, sat * 0.25, 1),
		}).Parent =
			model
	end
	for _, side in { -1, 1 } do
		strip(Vector3.new(half * 2, 1, band), Vector3.new(0, 0, side * (inner + band / 2)))
		strip(Vector3.new(band, 1, inner * 2), Vector3.new(side * (inner + band / 2), 0, 0))
		for _, z in { -1, 1 } do
			local knob = Build.gloss(part({
				Name = "Boule",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 2.8,
				CFrame = center * CFrame.new(side * (half - 0.5), 1.7, z * (half - 0.5)),
				Color = color,
				CanCollide = false,
			}))
			knob.Parent = model
		end
	end
	-- Les établis du jardin, chacun sous un kiosque.
	local spots = { { 23, 6 }, { 29, -6 } }
	for k = 1, level do
		for _, side in { -1, 1 } do
			local spot = spots[k]
			local cframe = center
				* CFrame.new(side * spot[1], 2.4, spot[2])
				* CFrame.Angles(0, math.rad(90), 0)
			local slot = tostring(HOUSE_BENCHES + (k - 1) * 2 + (if side < 0 then 1 else 2))
			local bench = buildBench(slot, cframe, false, model)
			for _, x in { -4.5, 4.5 } do
				for _, z in { -3, 3 } do
					part({
						Name = "Poteau",
						Size = Vector3.new(0.6, 8, 0.6),
						CFrame = cframe * CFrame.new(x, 2.8, z),
						Color = Color3.new(1, 1, 1),
					}).Parent =
						model
				end
			end
			Build.gloss(part({
				Name = "Toit",
				Size = Vector3.new(11, 0.8, 8),
				CFrame = cframe * CFrame.new(0, 7.2, 0),
				Color = color,
			})).Parent =
				model
			Build.gloss(part({
				Name = "Boule",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 1.6,
				CFrame = cframe * CFrame.new(0, 8.2, 0),
				Color = Color3.fromRGB(255, 230, 120),
				Material = Enum.Material.Neon,
				CanCollide = false,
			})).Parent =
				model
			table.insert(base.benches, bench)
			wireBench(base, bench)
		end
	end
	model.Parent = base.model
end

-- Repeint la maison selon le skin choisi (murs et toit). Les couleurs d'origine sont
-- gardées dans des attributs pour pouvoir revenir au skin de départ.
local SKIN_WALLS = { Mur = true, Facade = true, Linteau = true, Pignon = true }
local function applySkin(base: Base, skinId: string)
	if base.appliedSkin == skinId then
		return
	end
	base.appliedSkin = skinId
	local skin = GameData.getHouseSkin(skinId) or GameData.HouseSkins[1]
	for _, child in base.model:GetChildren() do
		if child:IsA("BasePart") and (SKIN_WALLS[child.Name] or child.Name == "Toit") then
			if child:GetAttribute("OrigColor") == nil then
				child:SetAttribute("OrigColor", child.Color)
				child:SetAttribute("OrigMaterial", child.Material.Name)
			end
			local isRoof = child.Name == "Toit"
			local color = if isRoof then skin.roof else skin.wall
			local material = if isRoof then skin.roofMaterial else skin.wallMaterial
			local origColor = child:GetAttribute("OrigColor")
			local origMaterial = child:GetAttribute("OrigMaterial")
			child.Color = color
				or (if typeof(origColor) == "Color3" then origColor else child.Color)
			-- (Toujours passé par le pack de textures lisses.)
			if material then
				child.Material = TexturePack.material(material)
			elseif typeof(origMaterial) == "string" then
				child.Material = TexturePack.material((Enum.Material :: any)[origMaterial])
			end
		end
	end
	-- Décor propre au skin (lunettes et moustache de la maison Levy).
	local oldDeco = base.model:FindFirstChild("DecoSkin")
	if oldDeco then
		oldDeco:Destroy()
	end
	if skin.id == "levy" then
		local deco = Instance.new("Model")
		deco.Name = "DecoSkin"
		local black = Color3.fromRGB(25, 20, 25)
		for _, child in base.model:GetChildren() do
			if child:IsA("BasePart") and child.Name == "Hublot" then
				-- Monture de lunettes noire autour de chaque hublot.
				part({
					Name = "Lunettes",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(1.2, 4.8, 4.8),
					CFrame = child.CFrame,
					Color = black,
					CanCollide = false,
				}).Parent =
					deco
			end
		end
		-- Moustache au-dessus de la porte, et petite barbiche dessous.
		for _, side in { -1, 1 } do
			part({
				Name = "Moustache",
				Size = Vector3.new(3.2, 0.9, 0.4),
				CFrame = base.center
					* CFrame.new(side * 1.5, 10.8, -1.85)
					* CFrame.Angles(0, 0, math.rad(side * 12)),
				Color = Color3.fromRGB(70, 40, 25),
				CanCollide = false,
			}).Parent =
				deco
		end
		deco.Parent = base.model
	end
end

-- Pousse hors de la maison les autres joueurs quand la base est verrouillée.
local function pushIntruders(base: Base)
	for _, other in Players:GetPlayers() do
		if other ~= base.owner then
			local character = other.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if character and root then
				local localPos = base.center:PointToObjectSpace(root.Position)
				if
					math.abs(localPos.X) < 15
					and localPos.Z > -1
					and localPos.Z < 19
					and localPos.Y < 20
				then
					character:PivotTo(base.center * CFrame.new(0, 4, -12))
					Remotes.Notify:FireClient(other, "🔒 This base is locked!")
				end
			end
		end
	end
end

-- Met à jour les établis, le verrou et l'agrandissement d'une base.
local function refreshBase(base: Base)
	local owner = base.owner
	local data = owner and DataSystem.get(owner)
	local now = os.clock()
	if not owner or not data then
		buildExtension(base, 0)
		applySkin(base, "cottage")
		for _, bench in base.benches do
			bench.status.Text = ""
			local barBack = bench.bar.Parent :: Frame
			barBack.Visible = false
			bench.prompt.Enabled = false
			bench.prompt:SetAttribute("Active", false)
			bench.stealPrompt.Enabled = false
			setDisplay(base, bench, nil)
		end
		base.lockUntil = 0
		base.lockReadyAt = 0
		base.barrier.Transparency = 1
		base.barrier.CanCollide = false
		base.lockPrompt.Enabled = false
		base.lockLabel.Text = ""
		return
	end
	buildExtension(base, DataSystem.getUpgradeLevel(data, "expand"))
	applySkin(base, data.houseSkin)
	local count = benchCount(data)
	local houseOpen = 1 + DataSystem.getUpgradeLevel(data, "benches")

	-- Un coffre légendaire acheté attend : il se pose tout seul sur un établi libre.
	if data.pendingChests > 0 then
		for i = 1, count do
			local slot = tostring(i)
			if not data.benches[slot] then
				data.pendingChests -= 1
				data.benches[slot] = {
					chest = "legendaire",
					finishAt = os.time() + crackTimeFor(owner, data, "legendaire"),
				}
				DataSystem.replicate(owner)
				break
			end
		end
	end

	local locked = isLocked(base)
	for index, bench in base.benches do
		local barBack = bench.bar.Parent :: Frame
		local usable = if bench.inside then index <= houseOpen else index <= count
		bench.prompt.Enabled = usable
		bench.prompt:SetAttribute("Active", usable)
		if not usable then
			bench.stealPrompt.Enabled = false
			setDisplay(base, bench, nil)
			bench.status.Text = "🔒 Buy a Workbench upgrade"
			bench.status.TextColor3 = Color3.fromRGB(200, 200, 210)
			barBack.Visible = false
			continue
		end
		local cracking = data.benches[bench.slot]
		bench.stealPrompt.Enabled = cracking ~= nil
			and cracking.chest ~= "legendaire"
			and not (locked and bench.inside)
		if cracking then
			setDisplay(base, bench, cracking.chest)
			local remaining = cracking.finishAt - os.time()
			if remaining > 0 then
				local total = math.max(remaining, crackTimeFor(owner, data, cracking.chest))
				bench.status.Text = `⏳ {Format.duration(remaining)}`
				bench.status.TextColor3 = Color3.fromRGB(255, 230, 120)
				bench.prompt.ActionText = "Please wait..."
				barBack.Visible = true
				bench.bar.Size = UDim2.fromScale(1 - remaining / total, 1)
			else
				bench.status.Text = "✅ Cracked! Press E"
				bench.status.TextColor3 = Color3.fromRGB(120, 255, 140)
				bench.prompt.ActionText = "Open chest"
				barBack.Visible = false
			end
		else
			setDisplay(base, bench, nil)
			bench.status.Text = "Place a chest here"
			bench.status.TextColor3 = Color3.new(1, 1, 1)
			bench.prompt.ActionText = "Place chest"
			barBack.Visible = false
		end
	end

	-- Le verrou.
	base.lockPrompt.Enabled = true
	if locked then
		base.lockLabel.Text = `🔒 Locked {math.ceil(base.lockUntil - now)}s`
		base.lockLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
		base.lockPrompt.ActionText = "Locked"
		base.barrier.Transparency = 0.2
		base.barrier.CanCollide = true
		pushIntruders(base)
	else
		base.barrier.Transparency = 1
		base.barrier.CanCollide = false
		if now < base.lockReadyAt then
			base.lockLabel.Text = `Recharging {math.ceil(base.lockReadyAt - now)}s`
			base.lockLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
			base.lockPrompt.ActionText = "Recharging..."
		else
			base.lockLabel.Text = "🔓 Lock ready!"
			base.lockLabel.TextColor3 = Color3.fromRGB(120, 255, 140)
			base.lockPrompt.ActionText = "Lock base"
		end
	end
end

local function onLockTriggered(base: Base, player: Player)
	if base.owner ~= player then
		return
	end
	local data = DataSystem.get(player)
	local now = os.clock()
	if not data or isLocked(base) then
		return
	end
	if now < base.lockReadyAt then
		Remotes.Notify:FireClient(
			player,
			`The lock is recharging ({math.ceil(base.lockReadyAt - now)}s)`
		)
		return
	end
	local seconds = 20 + 10 * DataSystem.getUpgradeLevel(data, "security")
	base.lockUntil = now + seconds
	base.lockReadyAt = base.lockUntil + LOCK_COOLDOWN
	Remotes.Notify:FireClient(
		player,
		`🔒 Base locked for {seconds}s! Workbenches inside are safe.`
	)
	refreshBase(base)
end

-- Tire au sort la récompense d'un coffre et la donne au joueur.
local function giveReward(player: Player, data: Types.PlayerData, chestId: string): Types.Reward
	local chest = GameData.Chests[chestId]
	if random:NextNumber() < chest.itemChance and #data.pets < GameData.MAX_INVENTORY then
		local drops = chest.drops
		if chest.dynamic then
			local bestEgg = GameData.getBestEgg(function(world)
				return GateSystem.canEnter(player, world)
			end)
			drops = GameData.getBoostedDrops(bestEgg.drops, "big")
		end
		local petId = GameData.roll(drops, random)
		DataSystem.addPet(player, data, petId)
		return { chest = chestId, pet = petId }
	end
	local coins = random:NextInteger(chest.coinsMin, chest.coinsMax)
	if chest.incomeSeconds then
		coins = math.max(coins, DataSystem.getIncome(data) * chest.incomeSeconds)
	end
	local multiplier = GameData.getCoinMultiplier(DataSystem.getUpgradeLevel(data, "treasure"))
		* DataSystem.getCoinMultiplier(player, data)
	coins = math.floor(coins * multiplier)
	data.coins += coins
	data.totalEarned += coins
	return { chest = chestId, coins = coins }
end

function onPromptTriggered(base: Base, bench: Bench, player: Player)
	if base.owner ~= player then
		Remotes.Notify:FireClient(player, "This is not your base!")
		return
	end
	local data = DataSystem.get(player)
	if not data or not bench.prompt.Enabled then
		return
	end

	local cracking = data.benches[bench.slot]
	if cracking then
		local remaining = cracking.finishAt - os.time()
		if remaining > 0 then
			Remotes.Notify:FireClient(player, `{Format.duration(remaining)} more of cracking...`)
			return
		end
		data.benches[bench.slot] = nil
		local reward = giveReward(player, data, cracking.chest)
		DataSystem.replicate(player)
		Remotes.RewardGiven:FireClient(player, reward)
		refreshBase(base)
		return
	end

	local chestId = ChestSystem.takeCarried(player)
	if not chestId then
		Remotes.Notify:FireClient(player, "Go find a chest out in the worlds! Farther = better.")
		return
	end
	data.benches[bench.slot] =
		{ chest = chestId, finishAt = os.time() + crackTimeFor(player, data, chestId) }
	refreshBase(base)
end

-- Un autre joueur vole le coffre posé sur un établi.
function onStealTriggered(base: Base, bench: Bench, thief: Player)
	local owner = base.owner
	if not owner or owner == thief then
		return
	end
	if isLocked(base) and bench.inside then
		Remotes.Notify:FireClient(thief, "🔒 This base is locked!")
		return
	end
	local data = DataSystem.get(owner)
	local cracking = data and data.benches[bench.slot]
	if not data or not cracking or cracking.chest == "legendaire" then
		return
	end
	if ChestSystem.isCarrying(thief) then
		Remotes.Notify:FireClient(thief, "You are already carrying a chest!")
		return
	end
	if not BaseSystem.getBase(thief) then
		return
	end
	data.benches[bench.slot] = nil
	refreshBase(base)
	ChestSystem.giveCarried(thief, cracking.chest, owner)
	Remotes.Notify:FireClient(
		owner,
		`🚨 {thief.DisplayName} stole your chest! Catch them (touch them) to get it back!`
	)
end

-- Remet un coffre volé sur un établi libre de son propriétaire.
local function returnToBase(owner: Player, chestId: string): boolean
	local base = BaseSystem.getBase(owner)
	local data = DataSystem.get(owner)
	if not base or not data then
		return false
	end
	for i = 1, benchCount(data) do
		local slot = tostring(i)
		if not data.benches[slot] then
			data.benches[slot] =
				{ chest = chestId, finishAt = os.time() + crackTimeFor(owner, data, chestId) }
			refreshBase(base)
			Remotes.Notify:FireClient(owner, "Your stolen chest is back on a workbench!")
			return true
		end
	end
	return false
end

local function assignBase(player: Player)
	if BaseSystem.getBase(player) then
		return
	end
	for _, base in bases do
		if base.owner == nil then
			base.owner = player
			base.sign.Text = `{player.DisplayName}'s Base`
			base.plate.Text = player.DisplayName
			base.model:SetAttribute("OwnerUserId", player.UserId)
			refreshBase(base)
			teleportToBase(player)
			return
		end
	end
	warn(`[BaseSystem] Plus de base libre pour {player.Name}`)
end

local function releaseBase(player: Player)
	local base = BaseSystem.getBase(player)
	if base then
		base.owner = nil
		base.sign.Text = "" -- base libre : pas de panneau
		base.plate.Text = "FREE"
		base.model:SetAttribute("OwnerUserId", nil)
		refreshBase(base)
	end
end

local function onPlayerAdded(player: Player)
	assignBase(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		task.wait() -- laisse Roblox finir de placer le personnage
		teleportToBase(player)
	end)
end

function BaseSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "Bases"
	for index = 1, BASE_COUNT do
		local base = buildBase(index, folder)
		for _, bench in base.benches do
			wireBench(base, bench)
		end
		base.lockPrompt.Triggered:Connect(function(player)
			onLockTriggered(base, player)
		end)
		table.insert(bases, base)
	end
	folder.Parent = Workspace
	ChestSystem.returnToBase = returnToBase

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(releaseBase)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Quand les données arrivent, on affiche l'état du craquage sauvegardé.
	DataSystem.onLoaded(function(player)
		local base = BaseSystem.getBase(player)
		if base then
			refreshBase(base)
		end
	end)

	-- Mise à jour des compteurs de toutes les bases.
	while true do
		task.wait(0.5)
		for _, base in bases do
			refreshBase(base)
		end
	end
end

return BaseSystem
