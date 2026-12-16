--!strict
-- Effets visuels côté joueur (ne coûtent rien au serveur) :
--   - anime les décors étiquetés "Spin" (tourne) et "Float" (flotte) : ailes de moulin,
--     montgolfières, œufs, îles volantes...
--   - météo selon la zone : neige, braises, spores, paillettes dorées
--   - explosion de confettis quand on gagne quelque chose (AmbientController.burst)

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local Settings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Settings"))

local player = Players.LocalPlayer

local ANIMATION_DISTANCE = 350 -- on n'anime que ce qui est proche (économie de calcul)

local AmbientController = {}

type Animated = { base: CFrame, phase: number }

local animated: { [Instance]: Animated } = {}
local weatherPart: Part
local weatherEmitter: ParticleEmitter
local currentWeather = ""

------------------------------------------------------------------------
-- Décors animés
------------------------------------------------------------------------

-- La position d'origine vient du serveur (attribut "BaseCFrame") : avec le StreamingEnabled,
-- le modèle peut arriver avant ses pièces, et sa position serait fausse (au centre du monde).
local function track(instance: Instance)
	if animated[instance] then
		return
	end
	local base = instance:GetAttribute("BaseCFrame")
	if typeof(base) == "CFrame" then
		animated[instance] = { base = base, phase = math.random() * 10 }
	else
		-- Pas encore reçu : on attend l'attribut.
		local connection: RBXScriptConnection? = nil
		connection = instance:GetAttributeChangedSignal("BaseCFrame"):Connect(function()
			if connection then
				connection:Disconnect()
			end
			track(instance)
		end)
	end
end

local function untrack(instance: Instance)
	animated[instance] = nil
end

local function animate()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local cameraPosition = camera.CFrame.Position
	local t = os.clock()
	for instance, info in animated do
		if instance.Parent == nil then
			animated[instance] = nil -- sorti du jeu (streaming) : on l'oublie
		elseif (info.base.Position - cameraPosition).Magnitude < ANIMATION_DISTANCE then
			local cf = info.base
			local amplitude = instance:GetAttribute("FloatAmplitude")
			if typeof(amplitude) == "number" and CollectionService:HasTag(instance, "Float") then
				cf *= CFrame.new(0, math.sin(t * 1.2 + info.phase) * amplitude, 0)
			end
			local speed = instance:GetAttribute("SpinSpeed")
			if typeof(speed) == "number" and CollectionService:HasTag(instance, "Spin") then
				local angle = (t + info.phase) * speed
				if instance:GetAttribute("SpinAxis") == "Z" then
					cf *= CFrame.Angles(0, 0, angle)
				else
					cf *= CFrame.Angles(0, angle, 0)
				end
			end
			if instance:IsA("Model") then
				instance:PivotTo(cf)
			elseif instance:IsA("BasePart") then
				instance.CFrame = cf
			end
		end
	end
end

local function watchTag(tag: string)
	for _, instance in CollectionService:GetTagged(tag) do
		track(instance)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(track)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		if
			not CollectionService:HasTag(instance, "Spin")
			and not CollectionService:HasTag(instance, "Float")
		then
			untrack(instance)
		end
	end)
end

------------------------------------------------------------------------
-- Météo
------------------------------------------------------------------------

type Weather = {
	color: Color3,
	rate: number,
	speed: NumberRange,
	acceleration: Vector3,
	size: number,
	lifetime: NumberRange,
	height: number, -- hauteur de la zone d'apparition au-dessus de la caméra
}

local WEATHER: { [string]: Weather } = {
	neige = {
		color = Color3.fromRGB(255, 255, 255),
		rate = 60,
		speed = NumberRange.new(4, 7),
		acceleration = Vector3.new(1, -2, 0),
		size = 0.35,
		lifetime = NumberRange.new(5, 7),
		height = 30,
	},
	glacier = {
		color = Color3.fromRGB(255, 255, 255),
		rate = 30,
		speed = NumberRange.new(4, 7),
		acceleration = Vector3.new(1, -2, 0),
		size = 0.35,
		lifetime = NumberRange.new(5, 7),
		height = 30,
	},
	champignons = {
		color = Color3.fromRGB(255, 170, 230),
		rate = 15,
		speed = NumberRange.new(0.5, 1.5),
		acceleration = Vector3.new(0, -0.5, 0),
		size = 0.3,
		lifetime = NumberRange.new(6, 9),
		height = 15,
	},
	cristaux = {
		color = Color3.fromRGB(190, 140, 255),
		rate = 15,
		speed = NumberRange.new(0.5, 1.5),
		acceleration = Vector3.new(0, 0.3, 0),
		size = 0.3,
		lifetime = NumberRange.new(6, 9),
		height = 10,
	},
	cendres = {
		color = Color3.fromRGB(255, 140, 50),
		rate = 20,
		speed = NumberRange.new(1, 3),
		acceleration = Vector3.new(0, 2, 0),
		size = 0.25,
		lifetime = NumberRange.new(4, 6),
		height = -5,
	},
	volcan = {
		color = Color3.fromRGB(255, 110, 30),
		rate = 40,
		speed = NumberRange.new(1, 3),
		acceleration = Vector3.new(0, 3, 0),
		size = 0.3,
		lifetime = NumberRange.new(4, 6),
		height = -5,
	},
	vip = {
		color = Color3.fromRGB(255, 225, 120),
		rate = 25,
		speed = NumberRange.new(0.5, 1.5),
		acceleration = Vector3.new(0, -0.3, 0),
		size = 0.35,
		lifetime = NumberRange.new(5, 8),
		height = 15,
	},
	etoiles = {
		color = Color3.fromRGB(220, 210, 255),
		rate = 25,
		speed = NumberRange.new(0.5, 1.5),
		acceleration = Vector3.new(0, -0.3, 0),
		size = 0.35,
		lifetime = NumberRange.new(5, 8),
		height = 15,
	},
	recif = {
		color = Color3.fromRGB(220, 250, 255),
		rate = 20,
		speed = NumberRange.new(1, 2),
		acceleration = Vector3.new(0, 0.6, 0),
		size = 0.4,
		lifetime = NumberRange.new(4, 6),
		height = 2,
	},
	galaxie = {
		color = Color3.fromRGB(200, 150, 255),
		rate = 30,
		speed = NumberRange.new(0.5, 1.5),
		acceleration = Vector3.new(0, -0.3, 0),
		size = 0.35,
		lifetime = NumberRange.new(5, 8),
		height = 15,
	},
}

------------------------------------------------------------------------
-- Ciel de chaque monde (heure, couleur de l'air, étoiles)
------------------------------------------------------------------------

type SkyStyle = {
	clock: number, -- heure du jour (13.5 = plein jour, 0 = nuit)
	air: Color3, -- couleur de l'atmosphère
	density: number,
	tint: Color3, -- teinte de l'image
	stars: number, -- nombre d'étoiles
}

local function sky(
	clock: number,
	air: Color3,
	density: number,
	tint: Color3,
	stars: number?
): SkyStyle
	return { clock = clock, air = air, density = density, tint = tint, stars = stars or 0 }
end
local rgb = Color3.fromRGB
local DAY = sky(13.5, rgb(210, 235, 255), 0.18, rgb(255, 250, 240))
local SKIES: { [string]: SkyStyle } = {
	ville = DAY,
	prairie = DAY,
	foret = sky(12, rgb(200, 235, 210), 0.25, rgb(245, 255, 240)),
	plage = sky(14, rgb(190, 235, 255), 0.15, rgb(255, 250, 235)),
	desert = sky(15, rgb(255, 225, 180), 0.25, rgb(255, 240, 215)),
	canyon = sky(17, rgb(255, 190, 140), 0.3, rgb(255, 225, 200)), -- fin d'après-midi
	neige = sky(12, rgb(230, 240, 255), 0.35, rgb(235, 245, 255)),
	glacier = sky(11, rgb(200, 230, 255), 0.3, rgb(225, 240, 255)),
	marais = sky(18, rgb(170, 200, 150), 0.45, rgb(225, 240, 210)), -- brume verte
	champignons = sky(19.5, rgb(220, 170, 230), 0.35, rgb(245, 225, 255), 800), -- crépuscule
	cristaux = sky(21, rgb(170, 150, 255), 0.3, rgb(225, 215, 255), 1500),
	bonbons = sky(14, rgb(255, 210, 235), 0.25, rgb(255, 240, 248)),
	ruines = sky(17.5, rgb(240, 210, 170), 0.3, rgb(255, 235, 210)),
	cendres = sky(18.5, rgb(140, 110, 100), 0.45, rgb(240, 215, 200)),
	volcan = sky(19, rgb(200, 90, 60), 0.4, rgb(255, 215, 195)),
	etoiles = sky(0, rgb(70, 60, 140), 0.2, rgb(220, 215, 255), 5000), -- nuit étoilée
	jungle = sky(12.5, rgb(190, 235, 190), 0.35, rgb(240, 255, 235)),
	recif = sky(13, rgb(110, 200, 240), 0.4, rgb(215, 240, 255)), -- comme sous l'eau
	arcenciel = sky(13, rgb(255, 225, 250), 0.2, rgb(255, 245, 255)),
	neon = sky(22, rgb(90, 40, 150), 0.25, rgb(235, 215, 255), 2000), -- ville de nuit
	galaxie = sky(0, rgb(40, 20, 80), 0.15, rgb(210, 195, 255), 5000),
	vip = sky(16, rgb(255, 230, 190), 0.2, rgb(255, 245, 225)),
}

local skyObject: Sky? = nil
local currentSky = ""
local SKY_TWEEN = TweenInfo.new(2.5, Enum.EasingStyle.Sine)

local function updateSky(worldId: string)
	local style = SKIES[worldId] or DAY
	local key = if SKIES[worldId] then worldId else "ville"
	if key == currentSky then
		return
	end
	currentSky = key
	-- La nuit tombe en douceur (on passe par l'heure la plus courte).
	TweenService:Create(Lighting, SKY_TWEEN, { ClockTime = style.clock }):Play()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		TweenService:Create(atmosphere, SKY_TWEEN, {
			Color = style.air,
			Decay = style.air:Lerp(Color3.new(0, 0, 0), 0.2),
			Density = style.density,
		}):Play()
	end
	local correction = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if correction then
		TweenService:Create(correction, SKY_TWEEN, { TintColor = style.tint }):Play()
	end
	-- Mondes de nuit ou de soir (test du 16/12 : Black Hole et Star Kingdom presque noirs
	-- depuis la lumière plus douce) : plus d'exposition et une lumière ambiante plus claire.
	local night = style.clock >= 18.5 or style.clock <= 5
	TweenService:Create(Lighting, SKY_TWEEN, {
		ExposureCompensation = if night then 0.55 else -0.25,
		OutdoorAmbient = if night
			then Color3.fromRGB(165, 160, 200)
			else Color3.fromRGB(125, 125, 130),
		Ambient = if night then Color3.fromRGB(130, 125, 160) else Color3.fromRGB(105, 105, 110),
	}):Play()
	if not skyObject then
		local created = Instance.new("Sky")
		created.Name = "CielDuMonde"
		created.SunAngularSize = 14
		created.MoonAngularSize = 9
		created.Parent = Lighting
		skyObject = created
	end
	if skyObject then
		skyObject.StarCount = style.stars
	end
end

local function setupWeather()
	weatherPart = Instance.new("Part")
	weatherPart.Name = "Meteo"
	weatherPart.Anchored = true
	weatherPart.CanCollide = false
	weatherPart.CanQuery = false
	weatherPart.CanTouch = false
	weatherPart.Transparency = 1
	weatherPart.Size = Vector3.new(120, 1, 120)
	weatherPart.Parent = Workspace

	weatherEmitter = Instance.new("ParticleEmitter")
	weatherEmitter.Shape = Enum.ParticleEmitterShape.Box
	weatherEmitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	weatherEmitter.EmissionDirection = Enum.NormalId.Bottom
	weatherEmitter.LightEmission = 0.6
	weatherEmitter.Enabled = false
	weatherEmitter.Parent = weatherPart
end

local function updateWeather()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local world, zone = GameData.getZoneAt(camera.CFrame.Position)
	if world then
		updateSky(world.id)
	end
	local key = if zone and WEATHER[zone.id] then zone.id else ""
	-- Réglage « Weather effects » coupé : pas de météo.
	if not Settings.get(player, "weather") then
		key = ""
	end
	local weather = WEATHER[key]
	if key ~= currentWeather then
		currentWeather = key
		weatherEmitter.Enabled = weather ~= nil
		if weather then
			weatherEmitter.Color = ColorSequence.new(weather.color)
			weatherEmitter.Rate = weather.rate
			weatherEmitter.Speed = weather.speed
			weatherEmitter.Acceleration = weather.acceleration
			weatherEmitter.Lifetime = weather.lifetime
			weatherEmitter.Size = NumberSequence.new(weather.size)
			weatherEmitter.EmissionDirection = if weather.acceleration.Y > 0
				then Enum.NormalId.Top
				else Enum.NormalId.Bottom
		end
	end
	if weather then
		local position = camera.CFrame.Position
		weatherPart.CFrame = CFrame.new(position.X, position.Y + weather.height, position.Z)
	end
end

------------------------------------------------------------------------
-- Confettis
------------------------------------------------------------------------

local CONFETTI = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 70)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 220, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 110, 255)),
})

-- Explosion de confettis autour du joueur, avec un éclat de la couleur donnée.
function AmbientController.burst(color: Color3?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.CFrame = root.CFrame * CFrame.new(0, 2, 0)
	holder.Parent = Workspace

	local confetti = Instance.new("ParticleEmitter")
	confetti.Color = CONFETTI
	confetti.Enabled = false
	confetti.Speed = NumberRange.new(15, 28)
	confetti.SpreadAngle = Vector2.new(60, 60)
	confetti.EmissionDirection = Enum.NormalId.Top
	confetti.Acceleration = Vector3.new(0, -30, 0)
	confetti.Lifetime = NumberRange.new(1.5, 2.5)
	confetti.Rotation = NumberRange.new(0, 360)
	confetti.RotSpeed = NumberRange.new(-200, 200)
	confetti.Size = NumberSequence.new(0.35)
	confetti.Parent = holder
	confetti:Emit(70)

	if color then
		local glow = Instance.new("ParticleEmitter")
		glow.Color = ColorSequence.new(color)
		glow.Enabled = false
		glow.LightEmission = 1
		glow.Speed = NumberRange.new(4, 8)
		glow.SpreadAngle = Vector2.new(180, 180)
		glow.Lifetime = NumberRange.new(0.6, 1)
		glow.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2),
			NumberSequenceKeypoint.new(1, 0),
		})
		glow.Parent = holder
		glow:Emit(30)
	end

	task.delay(3, function()
		holder:Destroy()
	end)
end

function AmbientController.start()
	watchTag("Spin")
	watchTag("Float")
	setupWeather()
	RunService.RenderStepped:Connect(animate)
	while true do
		updateWeather()
		task.wait(0.1)
	end
end

return AmbientController
