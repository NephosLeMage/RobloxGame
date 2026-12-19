--!strict
-- Barre d'objets personnalisée (liste de Nephos du 15/12, idée du kit gratuit « Full Custom
-- Inventory », refaite ici sans ses scripts). Elle remplace la barre d'outils de Roblox :
--   - une case par outil (le marteau), avec son numéro, son icône et son nom ;
--   - touches 1 à 9 ou clic pour prendre / ranger l'outil ;
--   - une dernière case « Pets » qui ouvre l'inventaire des pets.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIController = require(script.Parent:WaitForChild("UIController"))
local Icons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Icons"))

local player = Players.LocalPlayer

local DARK = Color3.fromRGB(45, 30, 70)
local SLOT = Color3.fromRGB(80, 150, 240)
local SELECTED = Color3.fromRGB(255, 215, 60)
local FONT = Enum.Font.FredokaOne
local SLOT_SIZE = 62
local MAX_SLOTS = 9
local KEYS = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
	Enum.KeyCode.Eight,
	Enum.KeyCode.Nine,
}

local InventoryController = {}

local bar: Frame
local slots: { { frame: TextButton, tool: Tool? } } = {}
local tools: { Tool } = {}

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(instance :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

local function text(props: { [string]: any }): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		Font = FONT,
		TextScaled = true,
	}
	for key, value in props do
		base[key] = value
	end
	return make("TextLabel", base, {
		make("UIStroke", { Color = DARK, Thickness = 2 }),
	})
end

local function equipped(): Tool?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Tool")
end

local function toggle(tool: Tool)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if equipped() == tool then
		humanoid:UnequipTools()
	else
		humanoid:EquipTool(tool)
	end
end

local function pop(frame: GuiObject)
	local scale = frame:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = frame })
	scale.Scale = 0.85
	TweenService:Create(
		scale,
		TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
end

-- Une case de la barre.
local function slot(
	order: number,
	iconName: string,
	image: string,
	name: string,
	key: string
): TextButton
	local frame = make("TextButton", {
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = SLOT,
		Size = UDim2.fromOffset(SLOT_SIZE, SLOT_SIZE),
		LayoutOrder = order,
		Parent = bar,
	}, {
		make("UICorner", { CornerRadius = UDim.new(0, 12) }),
		make("UIStroke", {
			Name = "Contour",
			Color = DARK,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		make("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 185)),
			Rotation = 90,
		}),
	})
	-- Image de l'outil, sinon son icône du pack (Icons.luau) : plus aucun emoji (15/12).
	local id = Icons[iconName]
	if image == "" and id and id ~= 0 then
		image = `rbxassetid://{id}`
	end
	if image ~= "" then
		make("ImageLabel", {
			Image = image,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(36, 36),
			Position = UDim2.new(0.5, -18, 0, 6),
			Parent = frame,
		})
	else
		text({
			Text = string.upper(string.sub(name, 1, 1)),
			Size = UDim2.fromOffset(36, 36),
			Position = UDim2.new(0.5, -18, 0, 5),
			Parent = frame,
		})
	end
	text({
		Text = name,
		Size = UDim2.new(1, -6, 0, 16),
		Position = UDim2.new(0, 3, 1, -19),
		Parent = frame,
	})
	if key ~= "" then
		text({
			Text = key,
			TextColor3 = SELECTED,
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.fromOffset(4, 2),
			Parent = frame,
		})
	end
	return frame
end

local function refreshSelection()
	local current = equipped()
	for _, entry in slots do
		local stroke = entry.frame:FindFirstChild("Contour") :: UIStroke?
		local selected = entry.tool ~= nil and entry.tool == current
		if stroke then
			stroke.Color = if selected then SELECTED else DARK
			stroke.Thickness = if selected then 4 else 3
		end
		entry.frame.BackgroundColor3 = if selected then Color3.fromRGB(255, 170, 60) else SLOT
	end
end

-- Reconstruit la barre : les outils du sac et celui qu'on tient, dans un ordre fixe.
local function rebuild()
	for _, entry in slots do
		entry.frame:Destroy()
	end
	table.clear(slots)
	-- On garde l'ordre des outils déjà connus, les nouveaux vont à la fin.
	local present: { Tool } = {}
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, container in { backpack, player.Character } do
		if container then
			for _, child in (container :: Instance):GetChildren() do
				if child:IsA("Tool") then
					table.insert(present, child)
				end
			end
		end
	end
	local ordered: { Tool } = {}
	for _, tool in tools do
		if table.find(present, tool) then
			table.insert(ordered, tool)
		end
	end
	for _, tool in present do
		if not table.find(ordered, tool) then
			table.insert(ordered, tool)
		end
	end
	tools = ordered
	for index, tool in tools do
		if index > MAX_SLOTS then
			break
		end
		local iconName = tool:GetAttribute("Icon")
		local frame = slot(
			index,
			if typeof(iconName) == "string" then iconName else "",
			tool.TextureId,
			tool.Name,
			tostring(index)
		)
		frame.Activated:Connect(function()
			pop(frame)
			toggle(tool)
		end)
		table.insert(slots, { frame = frame, tool = tool })
	end
	-- Case des pets (l'inventaire du jeu).
	local pets = slot(100, "pets", "", "Pets", "")
	pets.Activated:Connect(function()
		pop(pets)
		UIController.openPanel("pets")
	end)
	table.insert(slots, { frame = pets, tool = nil })
	refreshSelection()
end

local function watch(container: Instance)
	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(rebuild)
		end
	end)
	container.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(rebuild)
		end
	end)
end

function InventoryController.start()
	-- On cache la barre d'outils de Roblox (réessaie : StarterGui peut ne pas être prêt).
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end

	local screen = make("ScreenGui", {
		Name = "Inventaire",
		ResetOnSpawn = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	-- Même échelle que le reste du HUD (dessiné pour 1280 x 720).
	local uiScale = make("UIScale", { Parent = screen })
	local function updateScale()
		local camera = Workspace.CurrentCamera
		if camera then
			local size = camera.ViewportSize
			local floor = if UserInputService.TouchEnabled then 0.62 else 0.5
			uiScale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), floor, 1)
		end
	end
	updateScale()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end

	-- En bas au centre (la barre de la route est passée en haut de l'écran le 15/12).
	bar = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(600, SLOT_SIZE),
		BackgroundTransparency = 1,
		Parent = screen,
	}, {
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local backpack = player:WaitForChild("Backpack")
	watch(backpack)
	player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			watch(child)
			task.defer(rebuild)
		end
	end)
	local function onCharacter(character: Model)
		watch(character)
		task.defer(rebuild)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
	rebuild()

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UserInputService:GetFocusedTextBox() then
			return
		end
		local index = table.find(KEYS, input.KeyCode)
		if index and tools[index] then
			toggle(tools[index])
		end
	end)
	-- Les touches 1 à 9 et les clics changent l'outil tenu : on met la case en surbrillance.
	-- La barre se cache quand une fenêtre est ouverte (test Studio du 15/12 : elle couvrait
	-- des boutons, comme le don de 1000 R$).
	task.spawn(function()
		while true do
			screen.Enabled = not UIController.isPanelOpen()
			refreshSelection()
			task.wait(0.15)
		end
	end)
end

return InventoryController
