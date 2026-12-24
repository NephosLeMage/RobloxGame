--!strict
-- Boutons d'action stylisés à la place des boutons gris de Roblox (ProximityPrompt).
-- Demande de Nephos du 15/12 : « les boutons pour les œufs, et les boutons en général,
-- doivent être stylisés ». Et sur téléphone, les 3 boutons des œufs (x1, x3, x10)
-- passaient l'un sous l'autre et sortaient de l'écran : ici, tous les boutons posés sur la
-- même pièce sont dans UNE bulle, côte à côte.
--
-- Les touches du clavier (E, T, Y...) et la manette marchent comme avant : Roblox s'en
-- occupe. On dessine seulement l'interface, et un appui sur un bouton déclenche le prompt.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local HudController = require(script.Parent:WaitForChild("HudController"))

local PromptController = {}

local DARK = Color3.fromRGB(45, 30, 70)
local FONT = Enum.Font.FredokaOne
-- Couleur du bouton selon sa place dans la bulle (1er vert, 2e bleu, 3e violet...).
local COLORS = {
	Color3.fromRGB(70, 200, 100),
	Color3.fromRGB(70, 160, 255),
	Color3.fromRGB(180, 100, 255),
	Color3.fromRGB(255, 150, 60),
}

type Group = {
	gui: BillboardGui,
	prompts: { ProximityPrompt },
	connections: { RBXScriptConnection },
}

local container: Folder
local groups: { [Instance]: Group } = {}
local touch = UserInputService.TouchEnabled
local hatching = false

-- Nom court de la touche du clavier (E, T, Y...).
local function keyName(prompt: ProximityPrompt): string
	local name = prompt.KeyboardKeyCode.Name
	return if #name <= 3 then name else ""
end

local function makeButton(prompt: ProximityPrompt, index: number, parent: Instance)
	local height = if touch then 40 else 46
	local textSize = if touch then 17 else 20
	-- Largeur selon la longueur du texte.
	local width = math.clamp(#prompt.ActionText * (textSize * 0.55) + 34, 96, 230)
	local button = Instance.new("TextButton")
	button.Name = prompt.Name
	button.AutoButtonColor = true
	button.Size = UDim2.fromOffset(width, height)
	button.BackgroundColor3 = COLORS[(index - 1) % #COLORS + 1]
	button.Font = FONT
	button.Text = prompt.ActionText
	button.TextSize = textSize
	button.TextColor3 = Color3.new(1, 1, 1)
	button.LayoutOrder = index
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	local border = Instance.new("UIStroke")
	border.Color = DARK
	border.Thickness = 3
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Parent = button
	local textStroke = Instance.new("UIStroke")
	textStroke.Color = DARK
	textStroke.Thickness = 2
	textStroke.Parent = button
	-- Reflet clair en haut du bouton (effet bonbon).
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 210))
	gradient.Parent = button

	-- Petite pastille avec la touche du clavier (pas sur téléphone).
	local key = keyName(prompt)
	if not touch and key ~= "" then
		local badge = Instance.new("TextLabel")
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Position = UDim2.fromOffset(4, 4)
		badge.Size = UDim2.fromOffset(22, 22)
		badge.BackgroundColor3 = Color3.new(1, 1, 1)
		badge.Font = FONT
		badge.Text = key
		badge.TextSize = 15
		badge.TextColor3 = DARK
		badge.ZIndex = 3
		badge.Parent = button
		local badgeCorner = Instance.new("UICorner")
		badgeCorner.CornerRadius = UDim.new(1, 0)
		badgeCorner.Parent = badge
		local badgeStroke = Instance.new("UIStroke")
		badgeStroke.Color = DARK
		badgeStroke.Thickness = 2
		badgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		badgeStroke.Parent = badge
	end

	-- Barre qui se remplit pour les boutons à maintenir (ouvrir un coffre...).
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BackgroundTransparency = 0.55
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 2
	fill.Parent = button
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 12)
	fillCorner.Parent = fill

	local holding = false
	local function stop()
		if holding then
			holding = false
			prompt:InputHoldEnd()
		end
	end
	button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			holding = true
			prompt:InputHoldBegin()
		end
	end)
	button.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			stop()
		end
	end)
	button.MouseLeave:Connect(stop)
	return button, fill
end

local function destroyGroup(parent: Instance)
	local group = groups[parent]
	if not group then
		return
	end
	groups[parent] = nil
	for _, connection in group.connections do
		connection:Disconnect()
	end
	group.gui:Destroy()
end

-- (Re)dessine la bulle d'une pièce avec tous ses boutons affichés.
local function render(parent: Instance)
	local group = groups[parent]
	if not group then
		return
	end
	for _, connection in group.connections do
		connection:Disconnect()
	end
	table.clear(group.connections)
	local gui = group.gui
	for _, child in gui:GetChildren() do
		child:Destroy()
	end
	if #group.prompts == 0 then
		destroyGroup(parent)
		return
	end
	-- Ordre stable : celui des noms (« ProximityPrompt », « Hatch10 », « Hatch3 »...) ne
	-- convient pas, on garde l'ordre d'arrivée mais le bouton principal d'abord.
	table.sort(group.prompts, function(a: ProximityPrompt, b: ProximityPrompt)
		local aMain = a.Name == "ProximityPrompt"
		local bMain = b.Name == "ProximityPrompt"
		if aMain ~= bMain then
			return aMain
		end
		-- Hatch3 avant Hatch10 : on compare les nombres, pas le texte.
		local aNumber = tonumber(string.match(a.Name, "%d+")) or 0
		local bNumber = tonumber(string.match(b.Name, "%d+")) or 0
		if aNumber ~= bNumber then
			return aNumber < bNumber
		end
		return a.Name < b.Name
	end)
	local first = group.prompts[1]
	local hasTitle = first.ObjectText ~= ""
	local titleHeight = if hasTitle then 24 else 0
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 1, -titleHeight)
	row.Position = UDim2.fromOffset(0, titleHeight)
	row.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	local width = 0
	local height = 0
	for index, prompt in group.prompts do
		local button, fill = makeButton(prompt, index, row)
		width += button.Size.X.Offset + 8
		height = math.max(height, button.Size.Y.Offset)
		table.insert(
			group.connections,
			prompt.PromptButtonHoldBegan:Connect(function()
				if prompt.HoldDuration > 0 then
					fill.Size = UDim2.fromScale(0, 1)
					TweenService:Create(
						fill,
						TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear),
						{ Size = UDim2.fromScale(1, 1) }
					):Play()
				end
			end)
		)
		table.insert(
			group.connections,
			prompt.PromptButtonHoldEnded:Connect(function()
				TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(0, 1) })
					:Play()
			end)
		)
		-- Le texte change (prix d'un œuf, état d'un coffre...) : on redessine.
		for _, property in { "ActionText", "ObjectText" } do
			table.insert(
				group.connections,
				prompt:GetPropertyChangedSignal(property):Connect(function()
					task.defer(render, parent)
				end)
			)
		end
	end
	if hasTitle then
		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Size = UDim2.new(1, 0, 0, titleHeight)
		title.Font = FONT
		title.Text = first.ObjectText
		title.TextSize = if touch then 18 else 20
		title.TextColor3 = Color3.new(1, 1, 1)
		title.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Color = DARK
		stroke.Thickness = 2.5
		stroke.Parent = title
	end
	gui.Size = UDim2.fromOffset(math.max(width, 160), height + titleHeight + 6)
	-- Petit « pop » à l'apparition.
	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = gui
	TweenService:Create(
		scale,
		TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
end

local function onShown(prompt: ProximityPrompt)
	local parent = prompt.Parent
	if not parent then
		return
	end
	local group = groups[parent]
	if not group then
		local gui = Instance.new("BillboardGui")
		gui.Name = "Bouton"
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		gui.Active = true
		gui.ClipsDescendants = false
		gui.Adornee = parent
		gui.Enabled = not hatching
		gui.Parent = container
		group = { gui = gui, prompts = {}, connections = {} }
		groups[parent] = group
	end
	local current = group :: Group
	if not table.find(current.prompts, prompt) then
		table.insert(current.prompts, prompt)
	end
	render(parent)
end

local function onHidden(prompt: ProximityPrompt)
	for parent, group in groups do
		local index = table.find(group.prompts, prompt)
		if index then
			table.remove(group.prompts, index)
			render(parent)
		end
	end
end

-- Tous les prompts du jeu utilisent nos boutons (réglage local, seulement pour ce joueur).
local function adopt(instance: Instance)
	if instance:IsA("ProximityPrompt") then
		instance.Style = Enum.ProximityPromptStyle.Custom
	end
end

function PromptController.start()
	-- Un dossier (pas un ScreenGui) : les BillboardGui doivent être directement dans le
	-- PlayerGui ou dans un dossier pour s'afficher et recevoir les clics.
	container = Instance.new("Folder")
	container.Name = "Boutons"
	container.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, descendant in Workspace:GetDescendants() do
		adopt(descendant)
	end
	Workspace.DescendantAdded:Connect(adopt)
	ProximityPromptService.PromptShown:Connect(onShown)
	ProximityPromptService.PromptHidden:Connect(onHidden)
	-- Pendant l'éclosion d'un œuf, les boutons « Hatch » ne restent pas derrière les pets.
	HudController.onHatching(function(value: boolean)
		hatching = value
		for _, group in groups do
			group.gui.Enabled = not value
		end
	end)
end

return PromptController
