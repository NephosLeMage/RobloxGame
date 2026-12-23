--!strict
-- Petits outils pour construire des décors en Parts (style cartoon, aucune image).
-- Utilisé par Landmarks et par les systèmes qui ajoutent des effets.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local Build = {}

function Build.part(props: { [string]: any }, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	if parent then
		p.Parent = parent
	end
	return p
end

function Build.ball(
	position: Vector3,
	diameter: number,
	color: Color3,
	parent: Instance,
	collide: boolean?
): Part
	return Build.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * diameter,
		Position = position,
		Color = color,
		CanCollide = collide ~= false,
	}, parent)
end

-- Cylindre vertical (dans Roblox, les cylindres sont couchés : on les tourne).
function Build.cylinder(
	position: Vector3,
	height: number,
	diameter: number,
	color: Color3,
	parent: Instance
): Part
	return Build.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
	}, parent)
end

-- Boule déformée (ovale) grâce au maillage "Sphere" intégré à Roblox.
function Build.oval(position: Vector3, size: Vector3, color: Color3, parent: Instance): Part
	local p = Build.part({ Size = size, Position = position, Color = color }, parent)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Style "bonbon" : plastique lisse et un peu brillant, sans picots (pour les objets du décor).
function Build.gloss(p: Part, shine: number?): Part
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Reflectance = shine or 0.12
	return p
end

-- Boule ou ovale brillant (bonbon).
function Build.candy(
	position: Vector3,
	size: Vector3,
	color: Color3,
	parent: Instance,
	collide: boolean?
): Part
	local p = if size.X == size.Y and size.Y == size.Z
		then Build.ball(position, size.X, color, parent, collide)
		else Build.oval(position, size, color, parent)
	if collide == false then
		p.CanCollide = false
	end
	return Build.gloss(p)
end

-- Cylindre vertical brillant (tronc, tige, colonne).
function Build.candyStick(
	position: Vector3,
	height: number,
	diameter: number,
	color: Color3,
	parent: Instance
): Part
	return Build.gloss(Build.cylinder(position, height, diameter, color, parent))
end

-- Particules avec la texture par défaut de Roblox (petites étincelles, pas d'image à envoyer).
function Build.particles(
	parent: Instance,
	color: Color3,
	props: { [string]: any }?
): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.8
	emitter.Rate = 4
	emitter.Lifetime = NumberRange.new(1, 2)
	emitter.Speed = NumberRange.new(1, 3)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new(0.2)
	if props then
		for key, value in props do
			(emitter :: any)[key] = value
		end
	end
	emitter.Parent = parent
	return emitter
end

function Build.light(parent: Instance, color: Color3, range: number, brightness: number?)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness or 1.5
	light.Parent = parent
end

-- Étiquettes lues par le client pour animer : "Spin" (tourne) et "Float" (flotte).
-- speed / amplitude se règlent avec des attributs.
-- Le client anime ces objets à partir de leur position d'origine. Avec le StreamingEnabled,
-- le client peut recevoir un modèle avant ses pièces : on lui donne donc la position
-- d'origine dans l'attribut "BaseCFrame" (posé juste après la construction), et les modèles
-- arrivent en entier d'un coup (Atomic).
local function rememberBase(instance: Instance)
	if instance:IsA("Model") then
		instance.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end
	task.defer(function()
		if instance:IsA("Model") then
			instance:SetAttribute("BaseCFrame", instance:GetPivot())
		elseif instance:IsA("BasePart") then
			instance:SetAttribute("BaseCFrame", instance.CFrame)
		end
	end)
end

------------------------------------------------------------------------
-- Cônes lisses (toits de tours, sapins)
------------------------------------------------------------------------

-- Un WedgePart est un coin : haut d'un côté, sa pente descend vers l'autre. On mesure une
-- seule fois de quel côté il est haut (deux rayons sur un coin d'essai), pour poser les
-- coins des cônes dans le bon sens sans dépendre d'une convention.
local wedgeOutward: number? = nil -- -1 : la pente descend vers -Z (le haut est en +Z)

local function measureWedge(): number
	local probe = Instance.new("WedgePart")
	probe.Anchored = true
	probe.Size = Vector3.new(4, 4, 4)
	probe.CFrame = CFrame.new(0, 3000, 0) -- loin de tout
	probe.Parent = Workspace
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { probe }
	local function top(z: number): number
		local hit = Workspace:Raycast(Vector3.new(0, 3010, z), Vector3.new(0, -20, 0), params)
		return if hit then hit.Position.Y else -math.huge
	end
	local back, front = top(1.5), top(-1.5)
	probe:Destroy()
	return if front > back then 1 else -1
end

-- Triangle plat fait d'un seul coin (WedgePart), avec l'angle droit en m : o et p sont les
-- deux autres sommets. Sert aux parts de roue (Lucky Wheel).
function Build.rightTriangle(
	o: Vector3,
	m: Vector3,
	p: Vector3,
	thickness: number,
	color: Color3,
	parent: Instance
): WedgePart
	local outward = wedgeOutward or measureWedge()
	wedgeOutward = outward
	-- outward = -1 : le haut du coin est en +Z (le cas habituel).
	local up = (p - m).Unit
	local back = if outward < 0 then (m - o).Unit else (o - m).Unit
	local wedge = Instance.new("WedgePart")
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.CastShadow = false
	wedge.Material = Enum.Material.SmoothPlastic
	wedge.TopSurface = Enum.SurfaceType.Smooth
	wedge.BottomSurface = Enum.SurfaceType.Smooth
	wedge.Color = color
	wedge.Size = Vector3.new(thickness, (p - m).Magnitude, (m - o).Magnitude)
	wedge.CFrame = CFrame.fromMatrix((p + o) / 2, up:Cross(back), up)
	wedge.Parent = parent
	return wedge
end

-- Cône fait de coins disposés en rond, la pente vers l'extérieur.
-- base = centre du bas du cône. Renvoie les pièces (pour changer leur couleur, etc.).
function Build.cone(
	base: Vector3,
	height: number,
	radius: number,
	color: Color3,
	parent: Instance,
	segments: number?,
	turn: number?
): { BasePart }
	local outward = wedgeOutward or measureWedge()
	wedgeOutward = outward
	local count = segments or 12
	local width = 2 * radius * math.tan(math.pi / count) + 0.1
	local pieces: { BasePart } = {}
	for i = 0, count - 1 do
		local wedge = Instance.new("WedgePart")
		wedge.Anchored = true
		wedge.Material = Enum.Material.SmoothPlastic
		wedge.TopSurface = Enum.SurfaceType.Smooth
		wedge.BottomSurface = Enum.SurfaceType.Smooth
		wedge.Size = Vector3.new(width, height, radius)
		-- Le côté haut du coin est sur l'axe du cône, le côté bas à l'extérieur.
		wedge.CFrame = CFrame.new(base)
			* CFrame.Angles(0, (turn or 0) + i / count * math.pi * 2, 0)
			* CFrame.new(0, height / 2, outward * radius / 2)
		wedge.Color = color
		wedge.Parent = parent
		table.insert(pieces, wedge)
	end
	return pieces
end

------------------------------------------------------------------------
-- Panneaux et arches
------------------------------------------------------------------------

-- Écrit un texte (gros, blanc à contour) sur une ou plusieurs faces d'une pièce.
function Build.label(
	target: BasePart,
	text: string,
	faces: { Enum.NormalId },
	textColor: Color3?,
	strokeColor: Color3?
)
	for _, face in faces do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.Parent = target
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.Text = text
		label.TextColor3 = textColor or Color3.new(1, 1, 1)
		label.Parent = gui
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0.06, 0)
		padding.PaddingRight = UDim.new(0.06, 0)
		padding.PaddingTop = UDim.new(0.12, 0)
		padding.PaddingBottom = UDim.new(0.12, 0)
		padding.Parent = label
		local stroke = Instance.new("UIStroke")
		stroke.Color = strokeColor or Color3.fromRGB(50, 30, 80)
		stroke.Thickness = 3
		stroke.Parent = label
	end
end

-- Panneau au sommet d'une arche, lisible des deux côtés : deux plaques dos à dos (une par face),
-- qui dépassent bien du cadre (et du mur lumineux des barrières). y = hauteur du milieu.
function Build.archSign(
	k: Sculpt.Kit,
	y: number,
	width: number,
	color: Color3,
	ribbon: Color3,
	title: string
)
	local at = Sculpt.at
	local height, depth = width * 0.272, 2.6
	k:box(Sculpt.GOLD, width + 1.2, height + 1.2, depth, at(0, y, 0), {
		shine = 0.28,
		shadow = false,
		name = "CadrePanneau",
	})
	for _, side in { -1, 1 } do
		-- La face avant (-Z) de chaque plaque regarde vers l'extérieur.
		local board = k:box(
			Sculpt.dark(color, 0.3),
			width,
			height,
			0.3,
			at(0, y, 0, 0, if side < 0 then 0 else 180, 0) * at(0, 0, -(depth / 2 + 0.15)),
			{ name = "Panneau" }
		)
		Build.label(board, title, { Enum.NormalId.Front })
		-- Boucles de ruban aux deux bouts du panneau.
		k:oval(
			ribbon,
			1.6,
			height * 1.1,
			depth * 0.8,
			at(side * (width / 2 + 1), y, 0, 0, 0, side * -10)
		)
		k:ball(Sculpt.GOLD, 1.7, at(side * (width / 2 + 1.1), y - height * 0.44, 0), Sculpt.METAL)
	end
end

-- Grande arche de fête : deux colonnes sur socle, un arc rayé avec des ampoules et un
-- panneau en haut (redessinée le 23/12, avec presque deux fois moins de pièces qu'avant).
-- cframe = milieu du sol sous l'arche ; l'arche s'étend le long de son axe X.
function Build.arch(
	cframe: CFrame,
	radius: number,
	colorA: Color3,
	colorB: Color3,
	parent: Instance,
	title: string?
): Model
	local m = Instance.new("Model")
	m.Name = "Arche"
	local at = Sculpt.at
	local k = Sculpt.new(m, cframe, 1, { shine = 0.05 })
	local solid: Sculpt.Look = { solid = true }
	local gold: Sculpt.Look = { solid = true, shine = 0.28 }
	local deep = Sculpt.dark(colorA, 0.3)
	local thick = math.max(3.5, radius * 0.2)
	local pillar = radius * 0.8 -- hauteur des colonnes
	for _, side in { -1, 1 } do
		local x = side * radius
		k:box(deep, thick * 1.9, 1, thick * 1.9, at(x, 0.5, 0), solid)
		k:box(Sculpt.WHITE, thick * 1.6, 1.4, thick * 1.6, at(x, 1.6, 0), solid)
		k:cyl(colorA, thick * 1.12, pillar - 2, at(x, 1 + pillar / 2, 0), solid)
		k:cyl(Sculpt.GOLD, thick * 1.3, 0.7, at(x, 2.6, 0), gold)
		-- Ruban en spirale autour de la colonne.
		local turns = if pillar > 13 then 3 else 2
		for i = 1, turns do
			local y = 2.6 + (pillar - 4) * (i / (turns + 0.6))
			k:cyl(colorB, thick * 1.18, 0.9, at(x, y, 0, 0, i * 40, 14))
		end
		k:box(Sculpt.GOLD, thick * 1.5, 1.2, thick * 1.5, at(x, pillar - 0.4, 0), gold)
		-- Boule lumineuse de chaque côté, sur un petit socle.
		local far = x + side * thick * 1.02
		k:cyl(deep, thick * 0.5, 1.6, at(far, 1.8, 0), solid)
		k:ball(Sculpt.BULB, thick * 0.56, at(far, 3.2, 0), Sculpt.NEON)
	end
	-- L'arc : des morceaux posés le long d'un demi-cercle, couleurs alternées.
	local count = if radius > 17 then 17 else 15
	local outer = radius + thick / 2
	for i = 0, count - 1 do
		-- Un morceau sur deux un peu plus épais : les faces ne sont plus au même endroit, donc
		-- plus de clignotement là où deux morceaux se touchent (capture de Nephos du 15/12).
		local extra = (i % 2) * 0.12
		local length = 2 * (outer + extra / 2) * math.tan(math.pi / count / 2)
		k:box(
			if i % 2 == 0 then colorA else colorB,
			thick + extra,
			length,
			thick + extra,
			at(0, pillar, 0, 0, 0, (i + 0.5) / count * 180) * at(radius, 0, 0),
			solid
		)
	end
	-- Une ampoule sur un joint sur deux, visible des deux côtés (une seule boule étirée qui
	-- traverse).
	for i = 1, count - 1, 2 do
		k:oval(
			Sculpt.BULB,
			1.5,
			1.5,
			thick + 1.3,
			at(0, pillar, 0, 0, 0, i / count * 180) * at(radius, 0, 0),
			{ neon = true, shadow = false }
		)
	end
	if title then
		Build.archSign(
			k,
			pillar + radius + thick / 2 + radius * 0.1,
			radius * 1.25,
			colorA,
			colorB,
			title
		)
		local y = pillar + radius * 1.27 + thick / 2 + 2.6
		local star = k:ball(Color3.fromRGB(255, 240, 150), 1.4, at(0, y, 0), Sculpt.NEON)
		k:star(Color3.fromRGB(255, 226, 100), 4.6, 1.5, at(0, y, 0), Sculpt.NEON)
		Build.light(star, colorA, 24, 1.2)
	end
	m.Parent = parent
	return m
end

function Build.spin(instance: Instance, speed: number?)
	instance:SetAttribute("SpinSpeed", speed or 1)
	rememberBase(instance)
	CollectionService:AddTag(instance, "Spin")
end

function Build.float(instance: Instance, amplitude: number?)
	instance:SetAttribute("FloatAmplitude", amplitude or 1)
	rememberBase(instance)
	CollectionService:AddTag(instance, "Float")
end

return Build
