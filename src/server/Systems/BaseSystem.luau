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

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local ChestSystem = require(Systems:WaitForChild("ChestSystem"))
local PassSystem = require(Systems:WaitForChild("PassSystem"))
local GateSystem = require(Systems:WaitForChild("GateSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local BASE_COUNT = 8
local BASE_RADIUS = 120 -- distance des bases au centre
local BASE_SIZE = 40

local BaseSystem = {}

type Base = {
	model: Model,
	center: CFrame, -- centre du sol, tourné vers la place centrale
	owner: Player?,
	sign: TextLabel,
	plate: TextLabel, -- nom écrit sur le panneau jaune de la façade
	status: TextLabel,
	prompt: ProximityPrompt,
	stealPrompt: ProximityPrompt,
	display: Model?, -- coffre posé sur l'établi
	displayedChest: string?,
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
		Size = Vector3.new(BASE_SIZE - 3, 1, BASE_SIZE - 3),
		CFrame = center * CFrame.new(0, 0.55, 0),
		Color = Color3.fromHSV(h, sat * 0.35, 1),
	}).Parent =
		model

	-- Petite maison au fond du terrain : l'établi est à l'intérieur, la porte regarde la place.
	-- (Repère local : -Z = vers le centre de la ville, +Z = le fond du terrain.)
	local wallColor = Color3.fromHSV(h, sat * 0.3, 1)
	local trim = Color3.fromRGB(255, 255, 255)
	local roofColor = accent
	local houseFront, houseBack = -1, 19 -- de z = -1 à z = 19
	local houseHalfWidth = 15
	local wallHeight = 11
	local depth = houseBack - houseFront
	local midZ = (houseFront + houseBack) / 2
	local function wallPart(name: string, size: Vector3, offset: CFrame, color: Color3)
		part({ Name = name, Size = size, CFrame = center * offset, Color = color }).Parent = model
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
		-- Fenêtre sur le côté.
		local window = part({
			Name = "Fenetre",
			Size = Vector3.new(1.4, 4, 5),
			CFrame = center * CFrame.new(side * houseHalfWidth, 6.5, midZ),
			Color = Color3.fromRGB(170, 225, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.3,
		})
		window.Parent = model
		wallPart(
			"Volet",
			Vector3.new(1.6, 4.4, 0.6),
			CFrame.new(side * houseHalfWidth, 6.5, midZ - 3),
			accent
		)
		wallPart(
			"Volet",
			Vector3.new(1.6, 4.4, 0.6),
			CFrame.new(side * houseHalfWidth, 6.5, midZ + 3),
			accent
		)
	end
	-- Façade avec une grande porte ouverte au milieu (10 de large).
	local doorHalf = 5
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
	-- Toit à deux pentes, avec un rebord blanc et une cheminée.
	local roofRise = 7
	local slope = math.atan2(roofRise, houseHalfWidth)
	local roofLength = math.sqrt(roofRise ^ 2 + houseHalfWidth ^ 2) + 2
	for _, side in { -1, 1 } do
		local roof = part({
			Name = "Toit",
			Size = Vector3.new(roofLength, 1.4, depth + 4),
			CFrame = center
				* CFrame.new(side * houseHalfWidth / 2, 1 + wallHeight + roofRise / 2, midZ)
				* CFrame.Angles(0, 0, -side * slope),
			Color = roofColor,
		})
		roof.Parent = model
	end
	-- Pignons (triangles faits de marches) devant et derrière.
	for _, z in { houseFront, houseBack } do
		for i = 0, 5 do
			local w = (houseHalfWidth * 2) * (1 - i / 6)
			wallPart(
				"Pignon",
				Vector3.new(w, roofRise / 6, 1.2),
				CFrame.new(0, 1 + wallHeight + (i + 0.5) * roofRise / 6, z),
				wallColor
			)
		end
	end
	local chimney = part({
		Name = "Cheminee",
		Size = Vector3.new(3, 6, 3),
		CFrame = center * CFrame.new(8, 1 + wallHeight + 6, houseBack - 5),
		Color = Color3.fromRGB(200, 110, 90),
	})
	chimney.Parent = model
	wallPart(
		"Cheminee",
		Vector3.new(3.8, 0.8, 3.8),
		CFrame.new(8, 1 + wallHeight + 9.2, houseBack - 5),
		trim
	)
	-- Petite fumée qui sort de la cheminée.
	local smokeOut = Instance.new("Attachment")
	smokeOut.Position = Vector3.new(0, 3.6, 0)
	smokeOut.Parent = chimney
	Build.particles(smokeOut, Color3.fromRGB(240, 240, 250), {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		LightEmission = 0,
		LightInfluence = 0.3,
		Rate = 6,
		Lifetime = NumberRange.new(2.5, 3.5),
		Speed = NumberRange.new(2.5, 3.5),
		SpreadAngle = Vector2.new(12, 12),
		EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new(1.8, 4),
		Transparency = NumberSequence.new(0.15, 1),
		RotSpeed = NumberRange.new(-30, 30),
	})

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
	-- Rangée de boules blanches et colorées sous le bord du toit, et faîtage.
	local count = 0
	for z = houseFront - 1.5, houseBack + 1.5, 2.3 do
		for _, side in { -1, 1 } do
			knob(1.4, if count % 2 == 0 then trim else accent, Vector3.new(side * 16, 11.3, z))
		end
		count += 1
	end
	deco("Faitage", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(depth + 4.5, 1.8, 1.8),
		Color = trim,
		CanCollide = false,
	}, CFrame.new(0, 1 + wallHeight + roofRise + 0.4, midZ) * CFrame.Angles(0, math.rad(90), 0))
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
	deco(
		"Tapis",
		{ Size = Vector3.new(8, 0.2, 3), Color = accent, CanCollide = false },
		CFrame.new(0, 1.15, houseFront - 2.2)
	)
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
	-- Chemin de pierres rondes jusqu'à la porte.
	for z = -18, -5, 3.3 do
		deco("Pierre", {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 3, 3),
			Color = Color3.fromRGB(250, 240, 215),
			CanCollide = false,
		}, CFrame.new(0, 1.1, z) * CFrame.Angles(0, 0, math.rad(90)))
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
	-- Boîte aux lettres.
	deco(
		"BoiteLettres",
		{ Size = Vector3.new(0.4, 3, 0.4), Color = trim },
		CFrame.new(10, 2.5, -18)
	)
	deco(
		"BoiteLettres",
		{ Size = Vector3.new(1.4, 1.4, 2.2), Color = accent },
		CFrame.new(10, 4.6, -18)
	)
	deco(
		"Drapeau",
		{ Size = Vector3.new(0.2, 1.2, 0.5), Color = Color3.fromRGB(240, 60, 60) },
		CFrame.new(10.8, 5.2, -17.5)
	)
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

	-- L'établi à coffres, au fond de la base.
	local bench = part({
		Name = "Etabli",
		Size = Vector3.new(10, 3, 6),
		CFrame = center * CFrame.new(0, 2.5, 12),
		Color = Color3.fromRGB(90, 110, 160),
	})
	bench.Parent = model
	part({
		Name = "Lumiere",
		Size = Vector3.new(10.4, 0.4, 6.4),
		CFrame = bench.CFrame * CFrame.new(0, 1.6, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(80, 220, 255),
	}).Parent =
		model

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Etabli"
	prompt.ActionText = "Place chest"
	prompt.ObjectText = "Workbench"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = bench

	-- Invite pour les autres joueurs : voler le coffre (le client la cache sur sa propre base).
	local stealPrompt = Instance.new("ProximityPrompt")
	stealPrompt.Name = "Voler"
	stealPrompt.ActionText = "Steal chest"
	stealPrompt.ObjectText = "Workbench"
	stealPrompt.HoldDuration = 2
	stealPrompt.MaxActivationDistance = 12
	stealPrompt.RequiresLineOfSight = false
	stealPrompt.KeyboardKeyCode = Enum.KeyCode.F
	stealPrompt.Enabled = false
	stealPrompt.Parent = bench

	local status = makeBillboard(bench, UDim2.fromOffset(220, 46), Vector3.new(0, 5, 0), 45)
	-- Toujours visible, même vu à travers la porte (sinon le haut de la porte le coupe).
	local statusGui = status.Parent :: BillboardGui
	statusGui.AlwaysOnTop = true

	-- Panneau avec le nom du propriétaire.
	local post = part({
		Name = "Panneau",
		Size = Vector3.new(12, 4, 0.6),
		CFrame = center * CFrame.new(0, 15.6, -1.9), -- au-dessus de l'arc d'ampoules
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
		status = status,
		prompt = prompt,
		stealPrompt = stealPrompt,
		display = nil,
		displayedChest = nil,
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

-- Affiche (ou enlève) le coffre posé sur l'établi.
local function setDisplay(base: Base, chestId: string?)
	if base.displayedChest == chestId then
		return
	end
	if base.display then
		base.display:Destroy()
		base.display = nil
	end
	base.displayedChest = chestId
	if chestId then
		local model = ChestSystem.buildChestModel(chestId)
		model:PivotTo(base.center * CFrame.new(0, 5.6, 12))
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
		base.display = model
	end
end

-- Met à jour le texte de l'établi selon l'état du craquage.
local function refreshBase(base: Base)
	local owner = base.owner
	local data = owner and DataSystem.get(owner)
	if not owner or not data then
		base.status.Text = ""
		base.prompt.Enabled = false
		base.stealPrompt.Enabled = false
		setDisplay(base, nil)
		return
	end
	base.prompt.Enabled = true
	-- Un coffre légendaire acheté attend : il se pose tout seul sur l'établi libre.
	if not data.cracking and data.pendingChests > 0 then
		data.pendingChests -= 1
		data.cracking =
			{ chest = "legendaire", finishAt = os.time() + crackTimeFor(owner, data, "legendaire") }
		DataSystem.replicate(owner)
	end
	local cracking = data.cracking
	base.stealPrompt.Enabled = cracking ~= nil and cracking.chest ~= "legendaire"
	if cracking then
		setDisplay(base, cracking.chest)
		local remaining = cracking.finishAt - os.time()
		if remaining > 0 then
			base.status.Text = `Cracking the code... {remaining}s`
			base.status.TextColor3 = Color3.fromRGB(255, 230, 120)
			base.prompt.ActionText = "Please wait..."
		else
			base.status.Text = "Code cracked! Press E"
			base.status.TextColor3 = Color3.fromRGB(120, 255, 140)
			base.prompt.ActionText = "Open chest"
		end
	else
		setDisplay(base, nil)
		base.status.Text = "Place a chest here"
		base.status.TextColor3 = Color3.new(1, 1, 1)
		base.prompt.ActionText = "Place chest"
	end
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

local function onPromptTriggered(base: Base, player: Player)
	if base.owner ~= player then
		Remotes.Notify:FireClient(player, "This is not your base!")
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end

	local cracking = data.cracking
	if cracking then
		local remaining = cracking.finishAt - os.time()
		if remaining > 0 then
			Remotes.Notify:FireClient(player, `{remaining} more seconds of cracking...`)
			return
		end
		data.cracking = nil
		local reward = giveReward(player, data, cracking.chest)
		DataSystem.replicate(player)
		Remotes.RewardGiven:FireClient(player, reward)
		if reward.coins then
			print(`[BaseSystem] {player.Name} gagne {Format.number(reward.coins)} pièces`)
		end
		refreshBase(base)
		return
	end

	local chestId = ChestSystem.takeCarried(player)
	if not chestId then
		Remotes.Notify:FireClient(player, "Go find a chest out in the worlds! Farther = better.")
		return
	end
	data.cracking = { chest = chestId, finishAt = os.time() + crackTimeFor(player, data, chestId) }
	refreshBase(base)
end

-- Un autre joueur vole le coffre posé sur l'établi.
local function onStealTriggered(base: Base, thief: Player)
	local owner = base.owner
	if not owner or owner == thief then
		return
	end
	local data = DataSystem.get(owner)
	local cracking = data and data.cracking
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
	data.cracking = nil
	refreshBase(base)
	ChestSystem.giveCarried(thief, cracking.chest, owner)
	Remotes.Notify:FireClient(
		owner,
		`🚨 {thief.DisplayName} stole your chest! Catch them (touch them) to get it back!`
	)
end

-- Remet un coffre volé sur l'établi de son propriétaire (si l'établi est libre).
local function returnToBase(owner: Player, chestId: string): boolean
	local base = BaseSystem.getBase(owner)
	local data = DataSystem.get(owner)
	if not base or not data or data.cracking then
		return false
	end
	data.cracking = { chest = chestId, finishAt = os.time() + crackTimeFor(owner, data, chestId) }
	refreshBase(base)
	Remotes.Notify:FireClient(owner, "Your stolen chest is back on your workbench!")
	return true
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
		base.prompt.Triggered:Connect(function(player)
			onPromptTriggered(base, player)
		end)
		base.stealPrompt.Triggered:Connect(function(player)
			onStealTriggered(base, player)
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
