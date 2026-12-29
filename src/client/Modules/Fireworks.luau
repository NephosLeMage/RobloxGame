--!strict
-- Un feu d'artifice : une fusée qui monte, un éclair, puis une grande boule d'étincelles de deux
-- couleurs. Chez le joueur seulement (rien à envoyer par le serveur). Particules par défaut de
-- Roblox, aucune image.
-- Il fait toujours jour dans le jeu : les étincelles sont grosses, de couleur franche et presque
-- sans LightEmission (avec, elles devenaient blanches sur le ciel bleu : vu dans Studio).

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Sfx = require(script.Parent:WaitForChild("Sfx"))

local RISE = 0.9 -- secondes de montée
local HEAR = 260 -- distance à laquelle on l'entend

local WHITE = Color3.new(1, 1, 1)

local Fireworks = {}

Fireworks.COLORS = table.freeze({
	-- Pas de bleu : il se perd dans le ciel.
	Color3.fromRGB(255, 40, 60),
	Color3.fromRGB(255, 196, 0),
	Color3.fromRGB(60, 230, 70),
	Color3.fromRGB(255, 120, 0),
	Color3.fromRGB(170, 50, 255),
	Color3.fromRGB(255, 50, 170),
})

local GOLD = Color3.fromRGB(255, 226, 90)
local RED = Color3.fromRGB(255, 60, 40)

local function sparks(parent: Instance, color: Color3, props: { [string]: any }): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.1
	emitter.LightInfluence = 0
	emitter.SpreadAngle = Vector2.new(180, 180)
	for key, value in props do
		(emitter :: any)[key] = value
	end
	emitter.Parent = parent
	return emitter
end

-- L'éclair au moment où la fusée éclate : une boule de lumière qui s'ouvre et s'efface.
local function flash(rocket: BasePart, color: Color3, scale: number)
	rocket.Color = color:Lerp(WHITE, 0.6)
	rocket.Transparency = 0.15
	rocket.Size = Vector3.one * 4 * scale
	TweenService:Create(
		rocket,
		TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.one * 20 * scale, Transparency = 1 }
	):Play()
end

-- Lance une fusée de `from` jusqu'à `to`. scale = taille (1 : dans le ciel de la ville, moins
-- quand elle éclate près du joueur). Attend la fin : à appeler dans un task.spawn.
function Fireworks.launch(from: Vector3, to: Vector3, color: Color3, scale: number)
	local rocket = Instance.new("Part")
	rocket.Name = "Fusee"
	rocket.Shape = Enum.PartType.Ball
	rocket.Size = Vector3.one * 1.6 * scale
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
		Size = NumberSequence.new(2.4 * scale, 0),
	})
	rocket.Parent = Workspace
	TweenService:Create(
		rocket,
		TweenInfo.new(RISE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = to }
	):Play()
	task.wait(RISE)
	tail.Enabled = false

	-- Les particules partent de toute la pièce : la boule d'étincelles a sa propre petite pièce,
	-- sinon elle grandirait avec l'éclair.
	local heart = rocket:Clone()
	heart:ClearAllChildren()
	heart.Name = "Etincelles"
	heart.Transparency = 1
	heart.Size = Vector3.one
	heart.Position = to
	heart.Parent = Workspace
	flash(rocket, color, scale)
	local burst = {
		Enabled = false,
		Speed = NumberRange.new(52 * scale, 60 * scale),
		Drag = 1.8,
		Acceleration = Vector3.new(0, -9, 0),
		Lifetime = NumberRange.new(1.6, 2.4),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 5 * scale),
			NumberSequenceKeypoint.new(0.6, 3.6 * scale),
			NumberSequenceKeypoint.new(1, 0),
		}),
	}
	sparks(heart, color, burst):Emit(80)
	-- Le cœur, dans une autre couleur (doré, ou rouge si la fusée est déjà dorée).
	burst.Speed = NumberRange.new(20 * scale, 32 * scale)
	sparks(heart, if color.G > 0.7 and color.R > 0.7 then RED else GOLD, burst):Emit(35)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 60
	light.Brightness = 3
	light.Parent = heart
	TweenService:Create(light, TweenInfo.new(1), { Brightness = 0 }):Play()
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - to).Magnitude < HEAR then
		Sfx.play("firework")
	end
	task.wait(2.6)
	rocket:Destroy()
	heart:Destroy()
end

return Fireworks
