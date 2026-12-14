--!strict
-- Les œufs : posés sur la place de chaque monde. On s'approche, on appuie sur E,
-- et si on a assez de pièces, un pet sort au hasard (chances affichées au-dessus de l'œuf).
-- Le tirage est fait par le serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local COOLDOWN = 0.6 -- secondes entre deux œufs (le temps de voir l'animation)

local EggSystem = {}

local random = Random.new()
local lastHatch: { [Player]: number } = {}

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function hatch(player: Player, egg: GameData.EggInfo)
	local now = os.clock()
	if lastHatch[player] and now - lastHatch[player] < COOLDOWN then
		return
	end
	lastHatch[player] = now

	local data = DataSystem.get(player)
	if not data then
		return
	end
	if data.coins < egg.price then
		Remotes.Notify:FireClient(player, `You need {Format.number(egg.price)} coins for this egg.`)
		return
	end
	if #data.pets >= GameData.MAX_INVENTORY then
		Remotes.Notify:FireClient(player, "Inventory full! Sell some pets.")
		return
	end
	data.coins -= egg.price
	local petId = GameData.roll(egg.drops, random)
	DataSystem.addPet(player, data, petId)
	DataSystem.replicate(player)
	local reward: Types.Reward = { egg = egg.id, pet = petId }
	Remotes.RewardGiven:FireClient(player, reward)
end

local function buildStand(egg: GameData.EggInfo, cframe: CFrame, parent: Instance)
	local model = Instance.new("Model")
	model.Name = egg.name

	local pedestal = part({
		Name = "Socle",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 9, 9),
		CFrame = cframe * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 255, 255),
	}, model)
	part({
		Name = "Anneau",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 9.6, 9.6),
		CFrame = cframe * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = egg.color,
		Material = Enum.Material.Neon,
	}, model)

	-- L'œuf cartoon : coquille brillante, bande en zigzag, gros pois posés sur la coquille,
	-- reflet blanc et étincelles. Il flotte et tourne (animé par le client).
	local eggVisual = Instance.new("Model")
	eggVisual.Name = "OeufVisuel"
	eggVisual.Parent = model
	local center = cframe * CFrame.new(0, 5.6, 0)
	local a, b = 2.6, 3.4 -- demi-largeur et demi-hauteur de l'œuf
	local shell = Build.gloss(
		Build.oval(center.Position, Vector3.new(a * 2, b * 2, a * 2), egg.color, eggVisual),
		0.18
	)
	shell.Name = "Oeuf"
	local light = egg.color:Lerp(Color3.new(1, 1, 1), 0.55)
	local dark = egg.color:Lerp(Color3.new(0, 0, 0), 0.25)
	-- Bande en zigzag autour du milieu : des petits losanges.
	for i = 0, 13 do
		local angle = i / 14 * math.pi * 2
		local y = if i % 2 == 0 then 0.35 else -0.35
		local r = a * math.sqrt(1 - (y / b) ^ 2) + 0.02
		local position = center.Position + Vector3.new(math.cos(angle) * r, y, math.sin(angle) * r)
		local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local zig = part({
			Name = "Zigzag",
			Size = Vector3.new(1.3, 1.3, 0.25),
			CFrame = CFrame.lookAt(position, position + outward)
				* CFrame.Angles(0, 0, math.rad(45)),
			Color = light,
			CanCollide = false,
		}, eggVisual)
		Build.gloss(zig, 0.1)
	end
	-- Gros pois sur le haut et le bas de la coquille (posés sur la surface de l'ovale).
	for i = 1, 8 do
		local theta = i / 8 * math.pi * 2 + (if i % 2 == 0 then 0.4 else 0)
		local phi = if i % 2 == 0 then math.rad(40) else math.rad(130)
		local normal = Vector3.new(
			math.cos(theta) * math.sin(phi),
			math.cos(phi),
			math.sin(theta) * math.sin(phi)
		)
		local position = center.Position + Vector3.new(normal.X * a, normal.Y * b, normal.Z * a)
		local dot = part({
			Name = "Pois",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, 1.3, 1.3),
			CFrame = CFrame.lookAt(position, position + normal) * CFrame.Angles(0, math.rad(90), 0),
			Color = if i % 3 == 0 then dark else Color3.new(1, 1, 1),
			CanCollide = false,
		}, eggVisual)
		dot.CastShadow = false
	end
	-- Reflet blanc en haut à gauche (donne l'effet "brillant" cartoon).
	local shine = Build.oval(
		(center * CFrame.new(-1.2, 1.6, -1.6)).Position,
		Vector3.new(0.7, 1.3, 0.4),
		Color3.new(1, 1, 1),
		eggVisual
	)
	shine.CanCollide = false
	shine.Transparency = 0.15
	shine.Material = Enum.Material.Neon
	-- Contour noir cartoon autour de l'œuf.
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(35, 25, 45)
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = eggVisual
	eggVisual.PrimaryPart = shell
	Build.float(eggVisual, 0.6)
	Build.spin(eggVisual, 0.5)
	Build.particles(shell, egg.color:Lerp(Color3.new(1, 1, 1), 0.3), { Rate = 4 })

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = `Hatch ({Format.number(egg.price)} coins)`
	prompt.ObjectText = egg.name
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = pedestal
	prompt.Triggered:Connect(function(player)
		hatch(player, egg)
	end)

	-- Panneau avec le prix et les chances.
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(200, 60 + 24 * #egg.drops)
	billboard.StudsOffset = Vector3.new(0, 7, 0)
	billboard.MaxDistance = 70
	billboard.Parent = shell
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(40, 42, 60)
	frame.BackgroundTransparency = 0.15
	frame.Parent = billboard
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 12)
	round.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = frame

	local function line(text: string, color: Color3, height: number)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -10, 0, height)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		label.Parent = frame
	end
	line(egg.name, Color3.new(1, 1, 1), 26)
	line(`💰 {Format.number(egg.price)}`, Color3.fromRGB(255, 215, 70), 24)
	for _, odd in GameData.getOdds(egg.drops) do
		local info = GameData.Pets[odd.pet]
		local percent = if odd.percent < 1
			then string.format("%.1f", odd.percent)
			else tostring(math.floor(odd.percent + 0.5))
		line(`{info.name} : {percent} %`, GameData.Rarities[info.rarity].color, 22)
	end

	model.PrimaryPart = pedestal
	model.Parent = parent
end

function EggSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "Oeufs"
	-- Chaque œuf est posé à l'entrée de son monde, à côté de la route.
	for _, egg in GameData.Eggs do
		local world = GameData.getWorld(egg.world)
		local previous = world and GameData.getPrevious(world)
		if world and previous then
			local toPrevious = (previous.origin - world.origin).Unit
			local position = world.origin + toPrevious * (world.half - 30) + Vector3.new(20, 1, 0)
			buildStand(egg, CFrame.lookAt(position, position - Vector3.new(20, 0, 0)), folder)
		end
	end
	folder.Parent = Workspace

	Players.PlayerRemoving:Connect(function(player)
		lastHatch[player] = nil
	end)
end

return EggSystem
