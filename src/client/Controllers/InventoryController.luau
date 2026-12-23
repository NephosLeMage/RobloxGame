--!strict
-- Barre d'objets, en bas au centre (liste de Nephos du 15/12). Elle remplace la barre d'outils
-- de Roblox : une case par outil, avec son numéro et l'objet en 3D ; touches 1 à 9 ou clic pour
-- prendre et ranger l'outil. Mêmes boutons que le reste du HUD (Modules/HudKit).

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local HudKit = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("HudKit"))
local UIController = require(script.Parent:WaitForChild("UIController"))
local HudController = require(script.Parent:WaitForChild("HudController"))

local player = Players.LocalPlayer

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
local slots: { { cell: Frame, button: TextButton, tool: Tool } } = {}
local tools: { Tool } = {}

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

-- La case de l'outil tenu devient dorée.
local function refreshSelection()
	local current = equipped()
	for _, entry in slots do
		entry.button.BackgroundColor3 = if entry.tool == current
			then HudKit.Color.gold
			else HudKit.Color.blue
	end
end

-- L'image de la case : le vrai objet en 3D (23/12 : le pack d'icônes n'a pas de marteau, on
-- voyait un bras). L'icône reste tant que les pièces de l'objet ne sont pas arrivées.
local function showModel(button: TextButton, tool: Tool)
	local icon = button:FindFirstChild("Icone") :: ImageLabel?
	local handle = tool:WaitForChild("Handle", 10)
	if not handle or not icon or not button.Parent then
		return
	end
	local model = Instance.new("Model")
	for _, child in tool:GetChildren() do
		if child:IsA("BasePart") then
			local copy = child:Clone()
			for _, inside in copy:GetChildren() do
				if not inside:IsA("SpecialMesh") then
					inside:Destroy()
				end
			end
			copy.Anchored = true
			copy.Parent = model
		end
	end
	local viewport = HudKit.create("ViewportFrame", {
		Name = "Objet",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.03),
		Size = UDim2.fromScale(0.74, 0.7),
		Ambient = Color3.fromRGB(165, 160, 175),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.4, -1, -0.7),
		Parent = button,
	})
	model.Parent = viewport
	-- L'objet penché, vu de trois quarts, bien cadré.
	local box, size = model:GetBoundingBox()
	local camera = HudKit.create("Camera", { FieldOfView = 25, Parent = viewport })
	local distance = size.Magnitude / 2 / math.tan(math.rad(12.5)) * 0.92
	camera.CFrame = CFrame.new(box.Position)
		* CFrame.Angles(0, math.rad(35), 0)
		* CFrame.Angles(math.rad(-12), 0, math.rad(32))
		* CFrame.new(0, 0, distance)
	viewport.CurrentCamera = camera
	icon.Visible = false
end

local function addSlot(index: number, tool: Tool)
	local iconName = tool:GetAttribute("Icon")
	local shortName = tool:GetAttribute("ShortName") -- nom court, lisible dans la case
	local tile = HudKit.tile({
		icon = if typeof(iconName) == "string" then iconName else nil,
		image = if tool.TextureId ~= "" then tool.TextureId else nil,
		text = if typeof(shortName) == "string" then shortName else tool.Name,
		order = index,
		parent = bar,
		onClick = function()
			toggle(tool)
		end,
	})
	-- Numéro de la touche (pas de clavier sur téléphone).
	if not HudKit.touch then
		HudKit.text({
			Text = tostring(index),
			TextColor3 = HudKit.Color.gold,
			Position = UDim2.fromOffset(6, 4),
			Size = UDim2.fromOffset(16, 18),
			Max = 17,
			ZIndex = 3,
			Parent = tile.button,
		})
	end
	table.insert(slots, { cell = tile.cell, button = tile.button, tool = tool })
	if tool.TextureId == "" then
		task.spawn(showModel, tile.button, tool)
	end
end

-- Reconstruit la barre : les outils du sac et celui qu'on tient, dans un ordre fixe.
local function rebuild()
	for _, entry in slots do
		entry.cell:Destroy()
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
		addSlot(index, tool)
	end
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

	local screen = HudKit.screen("Inventaire", 0, 1.2)
	screen.Parent = player:WaitForChild("PlayerGui")
	bar = HudKit.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -HudKit.MARGIN),
		Size = UDim2.fromOffset(HudKit.span(MAX_SLOTS), HudKit.TILE),
		BackgroundTransparency = 1,
		Parent = screen,
	}, {
		HudKit.create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, HudKit.GAP),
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
	-- La barre se cache quand une fenêtre est ouverte (elle couvrait des boutons) et pendant
	-- l'éclosion d'un œuf.
	local windowOpen, hatching = false, false
	UIController.onPanelChanged(function(name: string?)
		windowOpen = name ~= nil
		screen.Enabled = not (windowOpen or hatching)
	end)
	HudController.onHatching(function(value: boolean)
		hatching = value
		screen.Enabled = not (windowOpen or hatching)
	end)
	-- Les touches et les clics changent l'outil tenu : on met la case en surbrillance.
	task.spawn(function()
		while true do
			refreshSelection()
			task.wait(0.15)
		end
	end)
end

return InventoryController
