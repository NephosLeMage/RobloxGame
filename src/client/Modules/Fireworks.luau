--!strict
-- Un feu d'artifice : une fusée qui monte, puis une grande boule d'étincelles. Chez le joueur
-- seulement (rien à envoyer par le serveur). Particules par défaut de Roblox, aucune image.

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Sfx = require(script.Parent:WaitForChild("Sfx"))

local RISE = 0.9 -- secondes de montée
local HEAR = 260 -- distance à laquelle on l'entend

local WHITE = Color3.new(1, 1, 1)

local Fireworks = {}

Fireworks.COLORS = table.freeze({
	Color3.fromRGB(255, 86, 96),
	Color3.fromRGB(255, 206, 70),
	Color3.fromRGB(110, 236, 130),
	Color3.fromRGB(90, 190, 255),
	Color3.fromRGB(196, 120, 255),
	Color3.fromRGB(255, 130, 210),
})

local function sparks(parent: Instance, color: Color3, props: { [string]: any }): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color:Lerp(WHITE, 0.45), color)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.SpreadAngle = Vector2.new(180, 180)
	for key, value in props do
		(emitter :: any)[key] = value
	end
	emitter.Parent = parent
	return emitter
end

-- Lance une fusée de `from` jusqu'à `to`. Attend la fin : à appeler dans un task.spawn.
function Fireworks.launch(from: Vector3, to: Vector3, color: Color3)
	local rocket = Instance.new("Part")
	rocket.Name = "Fusee"
	rocket.Shape = Enum.PartType.Ball
	rocket.Size = Vector3.one * 0.7
	rocket.Color = color:Lerp(WHITE, 0.5)
	rocket.Material = Enum.Material.Neon
	rocket.Anchored = true
	rocket.CanCollide = false
	rocket.CanQuery = false
	rocket.CanTouch = false
	rocket.CastShadow = false
	rocket.Position = from
	local tail = sparks(rocket, Color3.fromRGB(255, 200, 110), {
		Rate = 45,
		Speed = NumberRange.new(1, 3),
		Lifetime = NumberRange.new(0.3, 0.6),
		Size = NumberSequence.new(0.5, 0),
	})
	rocket.Parent = Workspace
	TweenService:Create(
		rocket,
		TweenInfo.new(RISE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = to }
	):Play()
	task.wait(RISE)
	tail.Enabled = false
	rocket.Transparency = 1

	local burst = {
		Enabled = false,
		Speed = NumberRange.new(26, 34),
		Drag = 1.8,
		Acceleration = Vector3.new(0, -9, 0),
		Lifetime = NumberRange.new(1.2, 2),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.5),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 0),
		}),
	}
	sparks(rocket, color, burst):Emit(70)
	burst.Speed = NumberRange.new(10, 18)
	sparks(rocket, color:Lerp(WHITE, 0.6), burst):Emit(30)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 60
	light.Brightness = 3
	light.Parent = rocket
	TweenService:Create(light, TweenInfo.new(1), { Brightness = 0 }):Play()
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - to).Magnitude < HEAR then
		Sfx.play("firework")
	end
	task.wait(2.2)
	rocket:Destroy()
end

return Fireworks
