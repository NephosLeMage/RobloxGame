--!strict
-- Le Giant Mimic, vu par le joueur (règles : shared/Mimic, décisions : MimicSystem). Tout est
-- dessiné ici à partir des attributs de Workspace.GiantMimic et de l'heure du serveur : les
-- joueurs le voient au même endroit au même moment, sans rien envoyer à chaque image.
-- Un cercle au sol montre où il va retomber : on a le temps de reculer, ou de sauter.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Mimic = require(Shared:WaitForChild("Mimic"))
local MimicModel = require(Shared:WaitForChild("MimicModel"))

local Modules = script.Parent.Parent:WaitForChild("Modules")
local Fireworks = require(Modules:WaitForChild("Fireworks"))
local HudKit = require(Modules:WaitForChild("HudKit"))
local Sfx = require(Modules:WaitForChild("Sfx"))

local SEE = 420 -- plus loin (dans les mondes), on ne dessine rien
local HEAR = 190
local TARGET_TIME = 12 -- le cercle apparaît ce temps avant son arrivée
local CIRCLE_Y = Mimic.GROUND + 0.16
local PURPLE = Mimic.COLOR
local RED = Color3.fromRGB(255, 70, 80)
local GOLD = Color3.fromRGB(255, 200, 50)
local WHITE = Color3.new(1, 1, 1)
local COINS = 26 -- pièces qui jaillissent quand il est battu
local GRAVITY = 70

local player = Players.LocalPlayer
local random = Random.new()

local MimicController = {}

type Panel = {
	gui: BillboardGui,
	title: TextLabel,
	fill: Frame,
	bar: Frame,
	hp: TextLabel,
	clock: TextLabel,
}
type Coin = { part: BasePart, from: Vector3, speed: Vector3, spin: number, at: number }

local folder: Instance
local phase = ""
local phaseAt = 0 -- heure du dernier changement de phase
local hop: Mimic.Hop? = nil
local built: MimicModel.Built? = nil
local anchor: BasePart -- porte le panneau au-dessus de sa tête
local wall: BasePart -- on ne passe pas à travers lui
local target: BasePart -- cercle au sol : là où il va retomber
local danger: BasePart -- et jusqu'où il repousse
local glow: Highlight
local panel: Panel
local coins: { Coin } = {}

local look = Vector3.new(0, 0, 1) -- là où il regarde
local landed = true -- a-t-on déjà joué l'atterrissage du saut en cours ?
local hitAt = 0 -- dernier coup reçu
local lastHp = 0
local running: RBXScriptConnection? = nil

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function localPart(props: { [string]: any }): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	for key, value in props do
		(part :: any)[key] = value
	end
	return part
end

local function flat(position: Vector3): CFrame
	return CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
end

local function distanceTo(position: Vector3): number
	local camera = Workspace.CurrentCamera
	return if camera then (camera.CFrame.Position - position).Magnitude else math.huge
end

------------------------------------------------------------------------
-- Ce qu'on prépare une seule fois
------------------------------------------------------------------------

local function circle(name: string, radius: number, color: Color3, y: number): Part
	return localPart({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.12, radius * 2, radius * 2),
		CFrame = flat(Vector3.new(0, y, 0)),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 1,
	})
end

local function buildPanel(): Panel
	local touch = HudKit.touch
	local width, height = if touch then 190 else 260, if touch then 50 else 66
	local gui = Instance.new("BillboardGui")
	gui.Name = "MimicVie"
	gui.Size = UDim2.fromOffset(width, height)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = SEE
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Adornee = anchor
	local title = HudKit.text({
		Name = "Nom",
		Size = UDim2.fromScale(1, 0.44),
		Text = Mimic.NAME,
		TextColor3 = PURPLE:Lerp(WHITE, 0.45),
		Max = 24,
		Parent = gui,
	})
	local bar = HudKit.card({
		Name = "Vie",
		Position = UDim2.fromScale(0, 0.48),
		Size = UDim2.fromScale(1, 0.44),
		ClipsDescendants = true,
		Parent = gui,
	}, 10, 2.5)
	local fill = HudKit.create("Frame", {
		Name = "Reste",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = PURPLE,
		BorderSizePixel = 0,
		Parent = bar,
	}, { HudKit.corner(8) })
	local hp = HudKit.text({
		Name = "Points",
		Position = UDim2.fromScale(0.05, 0.1),
		Size = UDim2.fromScale(0.5, 0.8),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Max = 18,
		ZIndex = 3,
		Parent = bar,
	})
	local clock = HudKit.text({
		Name = "Temps",
		Position = UDim2.fromScale(0.6, 0.1),
		Size = UDim2.fromScale(0.35, 0.8),
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
		Max = 18,
		ZIndex = 3,
		Parent = bar,
	})
	return { gui = gui, title = title, fill = fill, bar = bar, hp = hp, clock = clock }
end

local function prepare()
	anchor = localPart({ Name = "MimicAncre", Size = Vector3.one, Transparency = 1 })
	wall = localPart({
		Name = "MimicMur",
		Size = Vector3.new(4.2, 4, 3) * Mimic.SCALE,
		Transparency = 1,
	})
	-- La zone rouge un peu plus bas que le rond violet : ils se croisent sans clignoter.
	danger = circle("MimicZone", Mimic.WAVE, RED, CIRCLE_Y)
	target = circle("MimicCible", Mimic.RADIUS, PURPLE, CIRCLE_Y + 0.1)
	glow = Instance.new("Highlight")
	glow.Name = "MimicEclat"
	glow.FillColor = WHITE
	glow.OutlineTransparency = 1
	glow.FillTransparency = 1
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Enabled = false
	panel = buildPanel()
	-- Dans un dossier du PlayerGui, comme les boutons des objets (PromptController).
	local holder = Instance.new("Folder")
	holder.Name = "Mimic"
	panel.gui.Parent = holder
	holder.Parent = player:WaitForChild("PlayerGui")
end

------------------------------------------------------------------------
-- Effets
------------------------------------------------------------------------

-- L'onde qui s'ouvre au sol quand il retombe.
local function wave(center: Vector3, color: Color3, radius: number, height: number)
	local disc = circle("MimicOnde", 3, color, 0)
	disc.CFrame = flat(Vector3.new(center.X, height, center.Z))
	disc.Transparency = 0.3
	disc.Parent = Workspace
	TweenService:Create(
		disc,
		TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.12, radius * 2, radius * 2), Transparency = 1 }
	):Play()
	task.delay(0.7, function()
		disc:Destroy()
	end)
end

-- Le sol tremble un peu pour ceux qui sont près.
local function shake(center: Vector3)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local near = 1 - math.clamp(distanceTo(center) / 90, 0, 1)
	if not humanoid or near <= 0 then
		return
	end
	task.spawn(function()
		for step = 8, 1, -1 do
			local force = near * step / 8 * 0.9
			humanoid.CameraOffset =
				Vector3.new(random:NextNumber(-force, force), random:NextNumber(-force, force), 0)
			task.wait(0.035)
		end
		humanoid.CameraOffset = Vector3.zero
	end)
end

local function land(center: Vector3, big: boolean)
	wave(center, WHITE, Mimic.WAVE, CIRCLE_Y + 0.25)
	task.delay(0.1, wave, center, PURPLE, Mimic.WAVE * 0.8, CIRCLE_Y + 0.45)
	shake(center)
	if distanceTo(center) < HEAR then
		Sfx.play("stomp", if big then 0.8 else nil)
	end
end

-- Battu : ses pièces jaillissent de sa bouche.
local function burst(center: Vector3)
	local now = os.clock()
	for index = 1, COINS do
		local size = random:NextNumber(1.6, 2.4)
		local part = localPart({
			Name = "MimicPiece",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.35, size, size),
			Color = if index % 4 == 0 then Color3.fromRGB(255, 232, 130) else GOLD,
			Material = Enum.Material.SmoothPlastic,
			Reflectance = 0.15,
			Transparency = 1,
		})
		local angle = random:NextNumber(0, math.pi * 2)
		local out = random:NextNumber(8, 26)
		table.insert(coins, {
			part = part,
			from = center + Vector3.new(0, 9, 0),
			speed = Vector3.new(
				math.cos(angle) * out,
				random:NextNumber(38, 62),
				math.sin(angle) * out
			),
			spin = random:NextNumber(4, 11),
			at = now + 0.5 + index * 0.05,
		})
		part.Parent = Workspace
	end
	if distanceTo(center) > SEE then
		return
	end
	Sfx.play("chestOpen")
	Sfx.play("win")
	for index = 1, 5 do
		local angle = index / 5 * math.pi * 2
		local side = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local up = Vector3.new(0, random:NextNumber(48, 66), 0)
		task.delay(
			0.3 + index * 0.25,
			Fireworks.launch,
			center + side * 12,
			center + side * 24 + up,
			Fireworks.COLORS[index],
			0.8
		)
	end
end

local function moveCoins()
	local now = os.clock()
	for index = #coins, 1, -1 do
		local coin = coins[index]
		local t = now - coin.at
		if t < 0 then
			continue
		end
		local y = coin.speed.Y * t - GRAVITY / 2 * t * t
		local place = coin.from + Vector3.new(coin.speed.X * t, y, coin.speed.Z * t)
		if place.Y < Mimic.GROUND or t > 4 then
			coin.part:Destroy()
			table.remove(coins, index)
			continue
		end
		coin.part.Transparency = 0
		coin.part.CFrame = CFrame.new(place) * CFrame.Angles(t * coin.spin, t * coin.spin * 0.7, 0)
	end
end

------------------------------------------------------------------------
-- À chaque image
------------------------------------------------------------------------

local function clockText(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- Les cercles au sol. part = avancée vers l'arrivée (0 à 1), nil = cachés.
local function showCircles(center: Vector3?, part: number)
	if not center then
		target.Parent = nil
		danger.Parent = nil
		return
	end
	local size = Mimic.RADIUS * 2 * math.max(0.15, part)
	target.Size = Vector3.new(0.12, size, size)
	target.CFrame = flat(Vector3.new(center.X, CIRCLE_Y + 0.1, center.Z))
	target.Transparency = 0.35
	danger.CFrame = flat(Vector3.new(center.X, CIRCLE_Y, center.Z))
	danger.Transparency = 0.6 + 0.1 * math.sin(os.clock() * 9)
	target.Parent = Workspace
	danger.Parent = Workspace
end

local function setNumber(name: string): number
	local value = folder:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function showPanel(center: Vector3, height: number, now: number)
	anchor.CFrame = CFrame.new(center + Vector3.new(0, height, 0))
	anchor.Parent = Workspace
	panel.gui.Enabled = true
	local coming = phase == "soon"
	panel.bar.Visible = not coming
	if coming then
		panel.title.Text = `{Mimic.NAME} in {clockText(setNumber("Land") - now)}`
		return
	end
	local hp, max = setNumber("Hp"), math.max(1, setNumber("MaxHp"))
	local part = math.clamp(hp / max, 0, 1)
	panel.title.Text = if part < Mimic.ANGRY then "ANGRY MIMIC" else Mimic.NAME
	-- Trop court, l'arrondi se déforme : rien du tout sous 4 %.
	panel.fill.Visible = part > 0
	panel.fill.Size = UDim2.fromScale(math.max(part, 0.04), 1)
	panel.fill.BackgroundColor3 = if part < Mimic.ANGRY then RED else PURPLE
	panel.hp.Text = `{hp} / {max}`
	panel.clock.Text = clockText(setNumber("EndsAt") - now)
end

-- Le Mimic regarde le joueur quand il est posé, et là où il va quand il saute.
local function turn(position: Vector3, current: Mimic.Hop, moving: boolean, dt: number)
	local wanted: Vector3? = nil
	if moving and current.height < Mimic.FALL_HEIGHT then
		wanted = current.to - current.from
	else
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		wanted = if root and (root.Position - position).Magnitude < 90
			then root.Position - position
			else -position -- personne à regarder : la fontaine
	end
	local flatWay = if wanted then Vector3.new(wanted.X, 0, wanted.Z) else Vector3.zero
	if flatWay.Magnitude > 1 then
		local mixed = look:Lerp(flatWay.Unit, 1 - math.exp(-7 * dt))
		if mixed.Magnitude > 0.05 then
			look = mixed.Unit
		end
	end
end

-- Position, inclinaison (degrés, positive = nez en l'air) et ouverture de la bouche.
local function pose(current: Mimic.Hop, now: number): (Vector3, number, number)
	local position = Mimic.position(current, now)
	local since = now - phaseAt
	if phase == "dead" then
		-- La bouche s'ouvre en grand, les pièces sortent, puis il s'enfonce dans le sol.
		local sink = math.clamp((since - 2.6) / 1, 0, 1)
		return position - Vector3.new(0, sink * sink * 22, 0),
			-8 + math.sin(since * 30) * 3 * math.max(0, 1 - since),
			math.min(95, 20 + since * 170)
	elseif phase == "gone" then
		-- Il se baisse, puis repart dans le ciel.
		if since < 0.6 then
			return position - Vector3.new(0, since * 1.2, 0), 0, 8
		end
		local up = since - 0.6
		return position + Vector3.new(0, 60 * up + 90 * up * up, 0), 10, 40
	end
	local u = Mimic.progress(current, now)
	if u > 0 and u < 1 then
		if current.height >= Mimic.FALL_HEIGHT then
			return position, 0, 46
		end
		return position, (0.5 - u) * 34, 38
	end
	if u == 0 and now > current.at - 0.5 and current.height < Mimic.FALL_HEIGHT then
		-- Il se baisse avant de sauter.
		return position - Vector3.new(0, 0.5, 0), -7, 7
	end
	-- Posé : il mâche. Il vient de retomber, ou de prendre un coup : sa bouche claque.
	local angry = setNumber("Hp") < setNumber("MaxHp") * Mimic.ANGRY
	local chew = 7 + 15 * math.abs(math.sin(now * (if angry then 5.5 else 2.6)))
	local ouch = math.max(0, 1 - (now - hitAt) / 0.22)
	return position, ouch * 5, math.max(chew, ouch * 48)
end

local function hide()
	if built then
		built.model.Parent = nil
	end
	glow.Enabled = false
	glow.Parent = nil
	wall.Parent = nil
	anchor.Parent = nil
	panel.gui.Enabled = false
	showCircles(nil, 0)
end

local function update(dt: number)
	moveCoins()
	local now = serverNow()
	local current = hop
	if phase == "" or not current or distanceTo(current.to) > SEE then
		hide()
		return
	end
	if phase == "soon" then
		local left = setNumber("Land") - now
		showPanel(current.to, 14, now)
		showCircles(
			if left < TARGET_TIME then current.to else nil,
			1 - math.clamp(left / TARGET_TIME, 0, 1)
		)
		return
	end

	local mimic = built
	if not mimic then
		return
	end
	local u = Mimic.progress(current, now)
	local moving = u > 0 and u < 1
	if phase == "fight" then
		showCircles(
			if u < 1 then current.to else nil,
			if current.height >= Mimic.FALL_HEIGHT then 1 else 0.4 + 0.6 * u
		)
		if u >= 1 and not landed then
			landed = true
			land(current.to, current.height >= Mimic.FALL_HEIGHT)
		end
	else
		showCircles(nil, 0)
	end

	local position, tilt, open = pose(current, now)
	turn(position, current, moving, dt)
	local way = CFrame.lookAt(position, position + look)
	MimicModel.pose(mimic, way * CFrame.Angles(math.rad(tilt), 0, 0), open)
	if not mimic.model.Parent then
		mimic.model.Parent = Workspace
	end

	-- Un éclat blanc à chaque coup reçu.
	local flash = math.max(0, 1 - (now - hitAt) / 0.18)
	glow.Enabled = flash > 0
	glow.FillTransparency = 1 - flash * 0.55
	if glow.Parent ~= mimic.model then
		glow.Adornee = mimic.model
		glow.Parent = mimic.model
	end

	-- Le mur n'existe que quand il est posé, et jamais sur un joueur (il resterait coincé).
	wall.CFrame = way * CFrame.new(0, 2 * Mimic.SCALE, 0)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local inside = false
	if root then
		local offset = wall.CFrame:PointToObjectSpace(root.Position)
		local half = wall.Size / 2 + Vector3.new(1.4, 4, 1.4)
		inside = math.abs(offset.X) < half.X
			and math.abs(offset.Y) < half.Y
			and math.abs(offset.Z) < half.Z
	end
	wall.CanCollide = phase == "fight" and u >= 1 and not inside
	wall.Parent = Workspace

	if phase == "fight" then
		showPanel(position, 6.6 * Mimic.SCALE, now)
	else
		panel.gui.Enabled = false
	end
end

------------------------------------------------------------------------
-- Ce qui change sur le serveur
------------------------------------------------------------------------

local function onHop()
	local new = Mimic.decodeHop(folder:GetAttribute("Hop"))
	if new then
		hop = new
		-- Arrivé dans le jeu en plein combat : pas d'onde pour un saut déjà fini.
		landed = serverNow() > new.at + new.time + 0.5
	end
end

local function onHp()
	local hp = setNumber("Hp")
	-- Plus de points d'un coup : un joueur de plus se bat. Moins : il vient d'être touché.
	if phase == "fight" and hp < lastHp then
		hitAt = serverNow()
	end
	lastHp = hp
end

local function onPhase()
	local value = folder:GetAttribute("Phase")
	local new = if typeof(value) == "string" then value else ""
	if new == phase then
		return
	end
	phase = new
	phaseAt = serverNow()
	onHop()
	if new == "" then
		-- Les dernières pièces tombent encore : on s'arrête un peu après.
		hide()
		task.delay(3, function()
			if phase == "" and running then
				running:Disconnect()
				running = nil
				for _, coin in coins do
					coin.part:Destroy()
				end
				table.clear(coins)
			end
		end)
		return
	end
	if not built then
		built = MimicModel.build(Mimic.SCALE)
	end
	if not running then
		running = RunService.RenderStepped:Connect(update)
	end
	if new == "dead" and hop then
		burst(hop.to)
	elseif new == "gone" and hop and distanceTo(hop.to) < HEAR then
		task.delay(0.6, Sfx.play, "whoosh", 0.6)
	end
end

function MimicController.start()
	folder = Workspace:WaitForChild(Mimic.FOLDER)
	prepare()
	folder:GetAttributeChangedSignal("Hop"):Connect(onHop)
	folder:GetAttributeChangedSignal("Hp"):Connect(onHp)
	folder:GetAttributeChangedSignal("Phase"):Connect(onPhase)
	onHop()
	onHp()
	onPhase()
end

return MimicController
