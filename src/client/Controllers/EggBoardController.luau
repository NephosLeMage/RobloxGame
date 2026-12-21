--!strict
-- Panneaux des œufs qui suivent la progression du joueur (19/12) : l'œuf du Jardin VIP et
-- les deux œufs Robux de la ville. Leur prix et leurs chances dépendent du meilleur monde
-- ouvert de CE joueur (attribut « BestWorld », posé par le serveur) : le serveur pose un
-- panneau vide, et on le remplit ici, chez ce joueur seulement. Le serveur refait le même
-- calcul au moment d'ouvrir l'œuf (GameData.resolveEgg), le client n'a aucun pouvoir.
--
-- On allume aussi l'invite « Buy » des œufs Robux seulement si les achats au hasard sont
-- permis dans le pays du joueur (PolicyService, attribut « RandomItemsRestricted »).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Format = require(Shared:WaitForChild("Format"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local LuckyHour = require(Shared:WaitForChild("LuckyHour"))
local PetFollowController = require(script.Parent:WaitForChild("PetFollowController"))

local player = Players.LocalPlayer

local EggBoardController = {}

local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 215, 70)
local SOFT = Color3.fromRGB(200, 210, 235)
local STUDS_PER_POINT = 0.04

-- Roblox n'affiche pas un ViewportFrame dans un BillboardGui rangé dans le Workspace
-- (test du 20/12 : les pets 3D des panneaux restaient invisibles). On range donc le panneau
-- dans le PlayerGui de ce joueur, toujours accroché à l'œuf par Adornee.
local mounted: { [BillboardGui]: boolean } = {}
local function mount(board: BillboardGui)
	if mounted[board] then
		return
	end
	mounted[board] = true
	local function place()
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		-- Sans son œuf (pas encore chargé), un panneau se dessine au point (0, 0, 0) : caché.
		board.Enabled = board.Adornee ~= nil
		if playerGui and board.Adornee and board.Parent ~= playerGui then
			board.ResetOnSpawn = false
			board.Parent = playerGui
		end
	end
	board:GetPropertyChangedSignal("Adornee"):Connect(place)
	-- L'œuf revient (streaming) et le serveur remet le panneau dans son modèle : on le
	-- range de nouveau dans le PlayerGui.
	board:GetPropertyChangedSignal("Parent"):Connect(function()
		if board.Parent then
			task.defer(place)
		end
	end)
	place()
end

-- Le pet en 3D au début d'une ligne de chances (test du 20/12 : « les pets bien en icône » ;
-- les panneaux des œufs n'avaient que du texte). Modèles construits une fois puis copiés.
local templates: { [string]: Model | false } = {}
local function addPetIcon(label: TextLabel, petId: string)
	if label:FindFirstChild("IconePet") then
		return
	end
	local cached = templates[petId]
	if cached == nil then
		local built = PetFollowController.buildPreview(petId)
		cached = if built then built else false
		templates[petId] = cached
	end
	if not cached then
		return
	end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "IconePet"
	-- Rond clair derrière le pet : les pets sombres se voyaient à peine (contrôle du 20/12).
	viewport.BackgroundTransparency = 0.35
	viewport.BackgroundColor3 = Color3.fromRGB(235, 235, 245)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = viewport
	viewport.Ambient = Color3.fromRGB(150, 150, 160)
	viewport.LightDirection = Vector3.new(-0.4, -1, 0.6)
	viewport.SizeConstraint = Enum.SizeConstraint.RelativeYY
	viewport.Size = UDim2.fromScale(1.5, 1.5)
	viewport.AnchorPoint = Vector2.new(0, 0.5)
	-- Le UIPadding du texte pousse aussi l'icône : on la ramène au bord gauche du texte
	-- (-0,19 / 0,81 de la zone sans marge). Avant, elle cachait le début du nom (21/12).
	viewport.Position = UDim2.fromScale(-0.19 / 0.81, 0.5)
	local model = (cached :: Model):Clone()
	model.Parent = viewport
	local box, size = model:GetBoundingBox()
	local radius = math.max(size.Magnitude / 2, 0.5)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(
		box.Position + Vector3.new(radius * 0.8, radius * 0.75, -radius * 3.1),
		box.Position
	)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	-- Le texte se pousse à droite pour laisser la place au pet.
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.19, 0)
	padding.Parent = label
	label.TextXAlignment = Enum.TextXAlignment.Left
	viewport.Parent = label
end

local function watchPetLine(label: Instance)
	local petId = label:GetAttribute("PetId")
	if label:IsA("TextLabel") and typeof(petId) == "string" and GameData.Pets[petId] then
		addPetIcon(label, petId)
		local board = label:FindFirstAncestorWhichIsA("BillboardGui")
		if board then
			mount(board)
		end
	end
end

-- Clé de ce qui est affiché sur chaque panneau : on ne redessine que si elle change.
local drawn: { [BillboardGui]: string } = {}

local function bestWorld(): number
	local value = player:GetAttribute("BestWorld")
	return if typeof(value) == "number" then value else 1
end

local function restricted(): boolean
	return player:GetAttribute("RandomItemsRestricted") ~= false
end

-- Le modèle de l'œuf (celui qui contient le socle).
local function standOf(board: BillboardGui): Instance?
	local current = board.Adornee or board.Parent
	while current and current ~= workspace do
		if current:FindFirstChild("Socle") then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function draw(board: BillboardGui)
	local eggId = board:GetAttribute("EggId")
	local egg = typeof(eggId) == "string" and GameData.getEgg(eggId) or nil
	if not egg then
		return
	end
	local k = bestWorld()
	local saleFactor = LuckyHour.eggPriceFactor()
	local isRobux = egg.product ~= nil
	local blocked = isRobux and restricted()
	local key = `{k}:{saleFactor}:{blocked}`
	if drawn[board] == key then
		return
	end
	drawn[board] = key

	local basePrice, drops = GameData.resolveEgg(egg, k)
	local price = math.max(1, math.floor(basePrice * saleFactor))
	local best = GameData.getWorldEgg(k)
	local lines: { { text: string, color: Color3, height: number, pet: string? } } = {
		{ text = egg.name, color = WHITE, height = 26 },
	}
	if isRobux then
		local product = egg.product and Monetization.getProduct(egg.product)
		table.insert(lines, {
			text = if product then `R$ {product.price}` else "Robux",
			color = Color3.fromRGB(120, 255, 140),
			height = 24,
		})
	else
		table.insert(lines, {
			text = if saleFactor < 1
				then `{Format.number(price)} coins (SALE!)`
				else `{Format.number(price)} coins`,
			color = GOLD,
			height = 24,
		})
	end
	if blocked then
		table.insert(lines, { text = "Not available in your country", color = SOFT, height = 22 })
	else
		table.insert(lines, {
			text = if egg.id == "robuxBig"
				then "THE BEST PETS IN THE GAME!"
				elseif isRobux then "Only Dominus pets! Stronger than Celestials"
				else `Your best egg ({best.name}), more rares + VIP pets`,
			color = SOFT,
			height = 20,
		})
		for _, odd in GameData.getOdds(drops) do
			local info = GameData.Pets[odd.pet]
			table.insert(lines, {
				text = `{info.name} : {Format.odds(odd.percent)}`,
				color = GameData.Rarities[info.rarity].color,
				height = 22,
				pet = odd.pet,
			})
		end
	end

	-- Taille du panneau en studs : son bas reste au-dessus de l'œuf (comme EggSystem).
	local total = 12
	for _, line in lines do
		total += line.height
	end
	local half = board:GetAttribute("EggHalfHeight")
	local eggHalf = if typeof(half) == "number" then half else 3.4
	local height = total * STUDS_PER_POINT
	board.Size = UDim2.fromScale(8, height)
	board.StudsOffset = Vector3.new(0, eggHalf + 1.4 + height / 2, 0)

	for _, child in board:GetChildren() do
		child:Destroy()
	end
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = if isRobux
		then Color3.fromRGB(30, 50, 80)
		else Color3.fromRGB(70, 50, 30)
	frame.BackgroundTransparency = 0 -- opaque : on lisait les enseignes derrière (test du 19/12)
	frame.Parent = board
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 12)
	round.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = if isRobux then Color3.fromRGB(90, 200, 255) else GOLD
	stroke.Thickness = 2
	stroke.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	for index, line in lines do
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(0.95, 0, line.height / total, 0)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = line.color
		label.Text = line.text
		label.LayoutOrder = index
		label.Parent = frame
		local petId = line.pet
		if petId then
			addPetIcon(label, petId)
		end
	end

	-- Prix de l'œuf VIP sur le bouton (x1). Les boutons x3 et x10 gardent leur texte.
	if not isRobux then
		local stand = standOf(board)
		local socle = stand and stand:FindFirstChild("Socle")
		if socle then
			for _, prompt in socle:GetChildren() do
				if prompt:IsA("ProximityPrompt") and not string.find(prompt.Name, "Hatch") then
					prompt.ActionText = `Hatch ({Format.number(price)} coins)`
				end
			end
		end
	end
end

local function refreshAll()
	for _, board in CollectionService:GetTagged("DynamicEggBoard") do
		if board:IsA("BillboardGui") then
			draw(board)
		end
	end
	local allowed = not restricted()
	for _, prompt in CollectionService:GetTagged("RobuxEggPrompt") do
		if prompt:IsA("ProximityPrompt") then
			prompt.Enabled = allowed
		end
	end
end

function EggBoardController.start()
	for _, board in CollectionService:GetTagged("DynamicEggBoard") do
		if board:IsA("BillboardGui") then
			mount(board)
		end
	end
	CollectionService:GetInstanceAddedSignal("EggPetLine"):Connect(watchPetLine)
	for _, label in CollectionService:GetTagged("EggPetLine") do
		watchPetLine(label)
	end
	CollectionService:GetInstanceAddedSignal("DynamicEggBoard"):Connect(function(board)
		if board:IsA("BillboardGui") then
			drawn[board] = nil
			-- L'attribut EggId peut arriver juste après le panneau.
			task.defer(function()
				mount(board)
				draw(board)
			end)
		end
	end)
	CollectionService:GetInstanceRemovedSignal("DynamicEggBoard"):Connect(function(board)
		if board:IsA("BillboardGui") then
			drawn[board] = nil
		end
	end)
	CollectionService:GetInstanceAddedSignal("RobuxEggPrompt"):Connect(function()
		task.defer(refreshAll)
	end)
	player.AttributeChanged:Connect(function(name)
		if name == "BestWorld" or name == "RandomItemsRestricted" then
			refreshAll()
		end
	end)
	-- Egg Sale commence ou finit : le prix de l'œuf VIP change.
	task.spawn(function()
		while true do
			refreshAll()
			task.wait(2)
		end
	end)
end

return EggBoardController
