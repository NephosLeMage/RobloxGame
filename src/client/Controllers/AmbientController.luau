--!strict
-- Effets visuels côté joueur (ne coûtent rien au serveur) :
--   - anime les décors étiquetés "Spin" (tourne) et "Float" (flotte) : ailes de moulin,
--     montgolfières, œufs, îles volantes...
--   - météo selon la zone : neige, braises, spores, paillettes dorées
--   - ciel de chaque monde, mélangé près des frontières entre deux mondes (20/12)
--   - explosion de confettis quand on gagne quelque chose (AmbientController.burst)

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local Settings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Settings"))

local player = Players.LocalPlayer

local ANIMATION_DISTANCE = 350 -- on n'anime que ce qui est proche (économie de calcul)
local NEAR_DISTANCE = 140 -- plus loin : une image sur trois suffit
local REFRESH_TIME = 2 -- secondes entre deux lectures des réglages d'un décor

local AmbientController = {}

type Animated = {
	base: CFrame,
	phase: number,
	turn: number, -- 0, 1 ou 2 : son tour quand il est loin
	readAt: number, -- dernière lecture des réglages (attributs)
	float: number, -- hauteur du flottement (0 = ne flotte pas)
	spin: number, -- vitesse de rotation (0 = ne tourne pas)
	spinZ: boolean, -- tourne comme une roue (axe Z) au lieu d'une toupie
}

local animated: { [Instance]: Animated } = {}
local frame = 0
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
		animated[instance] = {
			base = base,
			phase = math.random() * 10,
			turn = math.random(0, 2),
			readAt = 0,
			float = 0,
			spin = 0,
			spinZ = false,
		}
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

-- Les réglages d'un décor (attributs posés par le serveur), relus de temps en temps : les
-- lire à chaque image pour des centaines de décors coûtait cher sur téléphone.
local function readSettings(instance: Instance, info: Animated, now: number)
	info.readAt = now
	local amplitude = instance:GetAttribute("FloatAmplitude")
	info.float = if typeof(amplitude) == "number"
			and CollectionService:HasTag(instance, "Float")
		then amplitude
		else 0
	local speed = instance:GetAttribute("SpinSpeed")
	info.spin = if typeof(speed) == "number" and CollectionService:HasTag(instance, "Spin")
		then speed
		else 0
	info.spinZ = instance:GetAttribute("SpinAxis") == "Z"
end

local function animate()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local cameraPosition = camera.CFrame.Position
	local t = os.clock()
	frame = (frame + 1) % 3
	for instance, info in animated do
		if instance.Parent == nil then
			animated[instance] = nil -- sorti du jeu (streaming) : on l'oublie
			continue
		end
		local distance = (info.base.Position - cameraPosition).Magnitude
		if distance > ANIMATION_DISTANCE or (distance > NEAR_DISTANCE and info.turn ~= frame) then
			continue
		end
		if t - info.readAt > REFRESH_TIME then
			readSettings(instance, info, t)
		end
		local cf = info.base
		if info.float ~= 0 then
			cf *= CFrame.new(0, math.sin(t * 1.2 + info.phase) * info.float, 0)
		end
		if info.spin ~= 0 then
			local angle = (t + info.phase) * info.spin
			cf *= if info.spinZ then CFrame.Angles(0, 0, angle) else CFrame.Angles(0, angle, 0)
		end
		if instance:IsA("Model") then
			instance:PivotTo(cf)
		elseif instance:IsA("BasePart") then
			instance.CFrame = cf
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

-- Le ciel affiché change en douceur vers le ciel du monde où l'on est. Depuis le 20/12
-- (« une transition entre les mondes, comme les biomes Minecraft ») : près de la frontière
-- entre deux mondes de la route, le ciel est un mélange des deux (moitié-moitié sur la
-- frontière), et il change peu à peu en marchant.
local SKY_BLEND = 60 -- studs de chaque côté de la frontière
local SKY_SPEED = 2 -- vitesse du changement (plus grand = plus rapide)

type SkyState = {
	clock: number,
	air: Color3,
	density: number,
	tint: Color3,
	stars: number,
	night: number, -- 0 = jour, 1 = nuit (plus d'exposition, lumière ambiante plus claire)
}

local function stateOf(style: SkyStyle): SkyState
	return {
		clock = style.clock,
		air = style.air,
		density = style.density,
		tint = style.tint,
		stars = style.stars,
		night = if style.clock >= 18.5 or style.clock <= 5 then 1 else 0,
	}
end

-- Écart d'heure le plus court (de 22 h à 1 h : +3 h, pas -21 h).
local function clockGap(from: number, to: number): number
	return (to - from + 12) % 24 - 12
end

local function mix(a: SkyState, b: SkyState, t: number): SkyState
	return {
		clock = (a.clock + clockGap(a.clock, b.clock) * t) % 24,
		air = a.air:Lerp(b.air, t),
		density = a.density + (b.density - a.density) * t,
		tint = a.tint:Lerp(b.tint, t),
		stars = a.stars + (b.stars - a.stars) * t,
		night = a.night + (b.night - a.night) * t,
	}
end

local function colorGap(a: Color3, b: Color3): number
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)
end

local function close(a: SkyState, b: SkyState): boolean
	return math.abs(clockGap(a.clock, b.clock)) < 0.01
		and math.abs(a.density - b.density) < 0.001
		and math.abs(a.night - b.night) < 0.005
		and math.abs(a.stars - b.stars) < 5
		and colorGap(a.air, b.air) < 0.005
		and colorGap(a.tint, b.tint) < 0.005
end

local neighborCache: { [string]: { GameData.Neighbor } } = {}

-- Le ciel voulu à cette position du monde `world`.
local function skyTarget(world: GameData.WorldInfo, position: Vector3): SkyState
	local here = stateOf(SKIES[world.id] or DAY)
	if world.index < 1 or world.vip then
		return here
	end
	local neighbors = neighborCache[world.id]
	if not neighbors then
		neighbors = GameData.getNeighbors(world)
		neighborCache[world.id] = neighbors
	end
	for _, neighbor in neighbors do
		local other = neighbor.world
		local direction = neighbor.direction.Z
		if other.index >= 1 and not other.vip and direction ~= 0 then
			-- Distance jusqu'à la frontière avec ce voisin (dans le monde : positive).
			local inside = (world.origin.Z + direction * world.half - position.Z) * direction
			if inside < SKY_BLEND then
				local share = 0.5 * (1 - math.max(inside, 0) / SKY_BLEND)
				return mix(here, stateOf(SKIES[other.id] or DAY), share)
			end
		end
	end
	return here
end

local targetSky: SkyState = stateOf(DAY)
local shownSky: SkyState? = nil
local skySettled = false

local function applySky(state: SkyState)
	Lighting.ClockTime = state.clock
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		atmosphere.Color = state.air
		atmosphere.Decay = state.air:Lerp(Color3.new(0, 0, 0), 0.2)
		atmosphere.Density = state.density
	end
	local correction = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if correction then
		correction.TintColor = state.tint
	end
	-- Mondes de nuit ou de soir (test du 16/12 : Black Hole et Star Kingdom presque noirs
	-- depuis la lumière plus douce) : plus d'exposition et une lumière ambiante plus claire.
	local night = state.night
	Lighting.ExposureCompensation = -0.5 + 0.8 * night
	Lighting.OutdoorAmbient = Color3.fromRGB(130, 130, 142)
		:Lerp(Color3.fromRGB(165, 160, 200), night)
	Lighting.Ambient = Color3.fromRGB(112, 112, 122):Lerp(Color3.fromRGB(132, 126, 160), night)
	if not skyObject then
		local created = Instance.new("Sky")
		created.Name = "CielDuMonde"
		created.SunAngularSize = 14
		created.MoonAngularSize = 9
		created.Parent = Lighting
		skyObject = created
	end
	if skyObject then
		skyObject.StarCount = math.floor(state.stars + 0.5)
	end
end

local function setSkyTarget(state: SkyState)
	if not close(state, targetSky) then
		targetSky = state
		skySettled = false
	end
end

-- Chaque image : le ciel affiché se rapproche du ciel voulu.
local function stepSky(dt: number)
	if skySettled then
		return
	end
	local current = shownSky
	if not current then
		shownSky = targetSky
		applySky(targetSky)
		skySettled = true
		return
	end
	local nextSky = mix(current, targetSky, 1 - math.exp(-dt * SKY_SPEED))
	if close(nextSky, targetSky) then
		nextSky = targetSky
		skySettled = true
	end
	shownSky = nextSky
	applySky(nextSky)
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
		setSkyTarget(skyTarget(world, camera.CFrame.Position))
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
	RunService.RenderStepped:Connect(stepSky)
	while true do
		updateWeather()
		task.wait(0.1)
	end
end

return AmbientController
