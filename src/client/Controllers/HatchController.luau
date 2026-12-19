--!strict
-- Animation d'éclosion des œufs : l'œuf apparaît au milieu de l'écran, tremble de plus en plus,
-- flash blanc, puis le pet apparaît en tournant avec son nom et sa rareté.
-- Avec le pass Triple Hatch, 3 œufs s'ouvrent côte à côte.
-- Gère aussi le bouton "Auto Hatch" (pass Auto Hatch).

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local PetFollowController = require(script.Parent:WaitForChild("PetFollowController"))
local UIController = require(script.Parent:WaitForChild("UIController"))

local player = Players.LocalPlayer
local DARK = Color3.fromRGB(35, 25, 45)

local HatchController = {}

local screen: ScreenGui
local playing = false

-- L'œuf de l'animation : le même dessin que les œufs posés dans le monde (EggSystem) :
-- coquille brillante, bande en zigzag, gros pois et reflet blanc.
local function makeEgg(color: Color3): Model
	local model = Instance.new("Model")
	local a, b = 1.3, 1.7 -- demi-largeur et demi-hauteur
	local function piece(props: { [string]: any }): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.Material = Enum.Material.SmoothPlastic
		for key, value in props do
			(p :: any)[key] = value
		end
		p.Parent = model
		return p
	end
	local shell =
		piece({ Size = Vector3.new(a * 2, b * 2, a * 2), Color = color, Reflectance = 0.18 })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = shell
	local light = color:Lerp(Color3.new(1, 1, 1), 0.55)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.25)
	local function bead(normal: Vector3, diameter: number, beadColor: Color3)
		local surface = Vector3.new(normal.X * a, normal.Y * b, normal.Z * a)
		piece({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * diameter,
			Position = surface - normal.Unit * diameter * 0.3,
			Color = beadColor,
			Reflectance = 0.1,
		})
	end
	-- Bande en zigzag autour du milieu.
	for i = 0, 17 do
		local angle = i / 18 * math.pi * 2
		local y = if i % 2 == 0 then 0.12 else -0.12
		local horizontal = math.sqrt(1 - y * y)
		bead(Vector3.new(math.cos(angle) * horizontal, y, math.sin(angle) * horizontal), 0.4, light)
	end
	-- Gros pois en haut et en bas.
	for i = 1, 8 do
		local theta = i / 8 * math.pi * 2 + (if i % 2 == 0 then 0.4 else 0)
		local phi = if i % 2 == 0 then math.rad(42) else math.rad(128)
		local normal = Vector3.new(
			math.cos(theta) * math.sin(phi),
			math.cos(phi),
			math.sin(theta) * math.sin(phi)
		)
		bead(normal, 0.6, if i % 3 == 0 then dark else Color3.new(1, 1, 1))
	end
	-- Reflet blanc (face à la caméra, qui regarde depuis -Z).
	local shine = piece({
		Size = Vector3.new(0.35, 0.65, 0.2),
		Position = Vector3.new(-0.6, 0.8, -0.95),
		Color = Color3.new(1, 1, 1),
		Material = Enum.Material.Neon,
		Transparency = 0.15,
	})
	local shineMesh = Instance.new("SpecialMesh")
	shineMesh.MeshType = Enum.MeshType.Sphere
	shineMesh.Parent = shine
	model.PrimaryPart = shell
	return model
end

-- Une case d'animation (un œuf) dans le cadre central.
local function playOne(parent: Frame, index: number, total: number, eggColor: Color3, petId: string)
	-- Jusqu'à 3 œufs : une rangée. Au-delà (pass Ten Hatch) : une grille de 5 colonnes.
	local columns = if total > 3 then 5 else total
	local rows = math.ceil(total / columns)
	local column = (index - 1) % columns + 1
	local row = math.floor((index - 1) / columns) + 1
	local size = if total > 3 then 0.13 elseif total > 1 then 0.32 else 0.6
	local viewport = Instance.new("ViewportFrame")
	viewport.AnchorPoint = Vector2.new(0.5, 0.5)
	viewport.Position =
		UDim2.fromScale((column - 0.5) / columns, if rows == 1 then 0.45 else (row - 0.5) / rows)
	viewport.Size = UDim2.fromScale(size, size * 1.6)
	viewport.SizeConstraint = Enum.SizeConstraint.RelativeXX
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(200, 200, 200)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.Parent = parent
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.6, -8), Vector3.zero)
	camera.FieldOfView = 40
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local egg = makeEgg(eggColor)
	egg.Parent = viewport
	local start = os.clock()
	-- L'œuf tremble de plus en plus fort pendant 0,9 s.
	while os.clock() - start < 0.9 do
		local t = os.clock() - start
		local strength = t / 0.9
		local angle = math.sin(t * (12 + 30 * strength)) * math.rad(8 + 22 * strength)
		egg:PivotTo(CFrame.Angles(0, t * 1.5, angle))
		RunService.RenderStepped:Wait()
	end
	egg:Destroy()

	local pet = GameData.Pets[petId]
	local model = PetFollowController.buildPreview(petId)
	if model then
		model.Parent = viewport
		local spawnAt = os.clock()
		task.spawn(function()
			while model.Parent do
				local t = os.clock() - spawnAt
				local grow = math.min(1, t / 0.25)
				model:PivotTo(CFrame.new(0, 0.3, 0) * CFrame.Angles(0, t * 1.2, 0))
				model:ScaleTo(math.max(0.05, grow))
				RunService.RenderStepped:Wait()
			end
		end)
	end
	local rarityColor = GameData.Rarities[pet.rarity].color
	local nameLabel = Instance.new("TextLabel")
	nameLabel.AnchorPoint = Vector2.new(0.5, 0)
	nameLabel.Position = UDim2.fromScale(0.5, 0.82)
	nameLabel.Size = UDim2.fromScale(1.2, 0.14)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.Text = pet.name
	nameLabel.Parent = viewport
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = DARK
	stroke.Parent = nameLabel
	local rarityLabel = nameLabel:Clone()
	rarityLabel.Position = UDim2.fromScale(0.5, 0.95)
	rarityLabel.Size = UDim2.fromScale(1.2, 0.1)
	rarityLabel.TextColor3 = rarityColor
	rarityLabel.Text = `{pet.rarity}  ·  +{pet.luck}% luck`
	rarityLabel.Parent = viewport
end

local function play(reward: Types.Reward)
	local egg = reward.egg and GameData.getEgg(reward.egg)
	local pets = reward.pets or (if reward.pet then { reward.pet } else {})
	if not egg or #pets == 0 or playing then
		return
	end
	playing = true
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.45)
	frame.Size = UDim2.fromScale(0.8, 0.6)
	frame.BackgroundTransparency = 1
	frame.Parent = screen
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(900, 520)
	constraint.Parent = frame

	-- Fond sombre derrière les œufs.
	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 1
	shade.ZIndex = 0
	shade.Parent = screen
	TweenService:Create(shade, TweenInfo.new(0.2), { BackgroundTransparency = 0.5 }):Play()

	for index, petId in pets do
		task.spawn(playOne, frame, index, #pets, egg.color, petId)
	end
	-- Flash blanc au moment où l'œuf s'ouvre.
	task.delay(0.9, function()
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.BackgroundTransparency = 0
		flash.ZIndex = 10
		flash.Parent = screen
		TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		task.delay(0.6, function()
			flash:Destroy()
		end)
	end)
	task.delay(1.9, function()
		frame:Destroy()
		shade:Destroy()
		playing = false
	end)
end

-- Bouton "Auto Hatch" : visible avec le pass, après avoir utilisé un œuf.
local function setupAutoButton()
	local lastEgg: string? = nil
	local buttonGui = Instance.new("TextButton")
	buttonGui.Name = "AutoHatch"
	-- En bas au centre, au-dessus de la barre d'objets (à droite, il cachait « Passes »).
	buttonGui.AnchorPoint = Vector2.new(0.5, 1)
	buttonGui.Position = UDim2.new(0.5, 0, 1, -100)
	buttonGui.Size = UDim2.fromOffset(170, 40)
	if UserInputService.TouchEnabled then
		-- Sur téléphone, les boutons des œufs prennent le milieu : Auto Hatch va à droite,
		-- à côté de la colonne des boutons (test du 15/12).
		buttonGui.AnchorPoint = Vector2.new(1, 0.5)
		buttonGui.Position = UDim2.new(1, -100, 0.74, 0)
		buttonGui.Size = UDim2.fromOffset(150, 36)
	end
	buttonGui.Font = Enum.Font.FredokaOne
	buttonGui.TextScaled = true
	buttonGui.TextColor3 = Color3.new(1, 1, 1)
	buttonGui.Visible = false
	buttonGui.Parent = screen
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = buttonGui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = DARK
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = buttonGui

	local function refresh()
		local on = player:GetAttribute("AutoHatch") ~= nil
		-- Caché quand une fenêtre est ouverte (test du 15/12 : il cachait des boutons).
		buttonGui.Visible = player:GetAttribute("Pass_autoHatch") == true
			and (lastEgg ~= nil or on)
			and not UIController.isPanelOpen()
		buttonGui.Text = if on then "Auto Hatch: ON" else "Auto Hatch: OFF"
		buttonGui.BackgroundColor3 = if on
			then Color3.fromRGB(60, 190, 90)
			else Color3.fromRGB(120, 120, 140)
	end
	buttonGui.Activated:Connect(function()
		if player:GetAttribute("AutoHatch") ~= nil then
			Remotes.SetAutoHatch:FireServer(nil)
		elseif lastEgg then
			Remotes.SetAutoHatch:FireServer(lastEgg)
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local eggId = prompt:GetAttribute("EggId")
		if typeof(eggId) == "string" then
			lastEgg = eggId
			refresh()
		end
	end)
	player:GetAttributeChangedSignal("AutoHatch"):Connect(refresh)
	player:GetAttributeChangedSignal("Pass_autoHatch"):Connect(refresh)
	refresh()
	task.spawn(function()
		while true do
			task.wait(0.2)
			refresh()
		end
	end)
end

function HatchController.start()
	screen = Instance.new("ScreenGui")
	screen.Name = "Eclosion"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 20
	screen.IgnoreGuiInset = true
	screen.Parent = player:WaitForChild("PlayerGui")
	Remotes.RewardGiven.OnClientEvent:Connect(function(reward: Types.Reward)
		if reward.egg then
			play(reward)
		end
	end)
	setupAutoButton()
end

return HatchController
