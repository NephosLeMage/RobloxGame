--!strict
-- Petits outils pour construire des décors en Parts (style cartoon, aucune image).
-- Utilisé par Landmarks et par les systèmes qui ajoutent des effets.

local CollectionService = game:GetService("CollectionService")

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
function Build.spin(instance: Instance, speed: number?)
	instance:SetAttribute("SpinSpeed", speed or 1)
	CollectionService:AddTag(instance, "Spin")
end

function Build.float(instance: Instance, amplitude: number?)
	instance:SetAttribute("FloatAmplitude", amplitude or 1)
	CollectionService:AddTag(instance, "Float")
end

return Build
