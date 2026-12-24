--!strict
-- Panneaux des œufs qui suivent la progression du joueur (19/12) : l'œuf du Jardin VIP et
-- les deux œufs Robux de la ville. Leur prix et leurs chances dépendent du meilleur monde
-- ouvert de CE joueur (attribut « BestWorld », posé par le serveur) : le serveur pose un
-- panneau vide, et on le remplit ici, chez ce joueur seulement. Le serveur refait le même
-- calcul au moment d'ouvrir l'œuf (GameData.resolveEgg), le client n'a aucun pouvoir.
--
-- De loin, le panneau est au-dessus de l'œuf. De près, il se range À CÔTÉ (23/12 : il sortait en
-- haut de l'écran et passait derrière la barre des mondes, on ne lisait plus les chances). Tous
-- les panneaux d'œufs sont concernés : le serveur leur met l'étiquette « EggBoard ».
--
-- On allume aussi l'invite « Buy » des œufs Robux seulement si les achats au hasard sont
-- permis dans le pays du joueur (PolicyService, attribut « RandomItemsRestricted »).

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Format = require(Shared:WaitForChild("Format"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local LuckyHour = require(Shared:WaitForChild("LuckyHour"))
local PetFollowController = require(script.Parent:WaitForChild("PetFollowController"))
local HudController = require(script.Parent:WaitForChild("HudController"))

local player = Players.LocalPlayer

local EggBoardController = {}

local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 215, 70)
local SOFT = Color3.fromRGB(200, 210, 235)
local CARD = Color3.fromRGB(38, 28, 62) -- le fond des cartes du HUD
local STUDS_PER_POINT = 0.04
local WIDTH_POINTS = 200 -- largeur d'un panneau (8 studs)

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

------------------------------------------------------------------------
-- Place du panneau : au-dessus de l'œuf, ou à côté quand le joueur est devant
------------------------------------------------------------------------

local NEAR_LAYER = "PanneauOeufProche"
local EDGE = 10 -- pixels entre le panneau et ce qui l'entoure
local HAND = 40 -- demi-hauteur de la bulle des boutons « Hatch » (PromptController)

-- Panneaux près du joueur, et le côté où chacun est rangé (1 = à droite de l'œuf).
local near: { [BillboardGui]: { stand: BasePart, side: number? } } = {}
local following = false -- `followNear` tourne
local hatching = false -- pendant l'éclosion, les panneaux proches se cachent

local function numberOf(board: BillboardGui, name: string, default: number): number
	local value = board:GetAttribute(name)
	return if typeof(value) == "number" then value else default
end

local function placeAbove(board: BillboardGui)
	local height = numberOf(board, "Points", 150) * STUDS_PER_POINT
	board.AlwaysOnTop = false
	board.Enabled = board.Adornee ~= nil
	board.Size = UDim2.fromScale(WIDTH_POINTS * STUDS_PER_POINT, height)
	-- Le bas du panneau reste au-dessus du chapeau de l'œuf (comme EggSystem).
	board.StudsOffset = Vector3.new(0, numberOf(board, "EggHalfHeight", 3.4) + 1.4 + height / 2, 0)
end

-- Où mettre le panneau à l'écran (en pixels) : à côté de l'œuf, sous le haut de l'écran et
-- au-dessus des boutons « Hatch ». Renvoie son centre et la taille d'un point.
function EggBoardController.layout(
	view: Vector2, -- taille de l'écran
	inset: number, -- barre de Roblox, en haut
	egg: Vector2, -- centre de l'œuf à l'écran
	eggHalf: number, -- sa demi-largeur
	handY: number, -- hauteur des boutons « Hatch »
	points: number, -- hauteur du contenu
	side: number
): (Vector2, number)
	local highest = inset + EDGE
	local lowest = handY - HAND - EDGE
	-- Regardé de haut ou de très près, l'œuf laisse peu de place : le panneau descend un peu à
	-- côté des boutons plutôt que de devenir illisible.
	local wanted = math.clamp(view.Y / 720, 0.8, 1.5) * 1.15
	local point = math.clamp((lowest - highest) / points, wanted * 0.72, wanted)
	local width, height = WIDTH_POINTS * point, points * point
	local x = egg.X + side * (eggHalf + EDGE + width / 2)
	local y = math.min(egg.Y, lowest - height / 2)
	y = math.max(y, highest + height / 2)
	return Vector2.new(
		math.clamp(x, width / 2 + EDGE, math.max(width / 2 + EDGE, view.X - width / 2 - EDGE)),
		math.min(y, view.Y - height / 2 - EDGE)
	),
		point
end

-- À chaque image, tant qu'un œuf est tout près : le panneau suit la caméra.
local function followNear()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local view = camera.ViewportSize
	local inset = GuiService:GetGuiInset().Y
	for board, info in near do
		local shell = board.Adornee
		if not (shell and shell:IsA("BasePart") and board:IsDescendantOf(game)) then
			near[board] = nil -- l'œuf n'est plus chargé (streaming)
			continue
		end
		local egg = camera:WorldToViewportPoint(shell.Position)
		if egg.Z < 1 then
			continue -- derrière la caméra
		end
		local studsPerPixel = 2 * egg.Z * math.tan(math.rad(camera.FieldOfView / 2)) / view.Y
		-- Du côté où il y a de la place. Deux œufs côte à côte : chacun son côté.
		local side = info.side
		local alone = true
		for other in near do
			local otherShell = other.Adornee
			if other ~= board and otherShell and otherShell:IsA("BasePart") then
				alone = false
				side = if camera:WorldToViewportPoint(otherShell.Position).X > egg.X then -1 else 1
			end
		end
		if not side or (alone and math.abs(egg.X / view.X - 0.5) > 0.12) then
			side = if egg.X > view.X / 2 then -1 else 1
		end
		info.side = side
		local hand = camera:WorldToViewportPoint(info.stand.Position)
		local center, point = EggBoardController.layout(
			view,
			inset,
			Vector2.new(egg.X, egg.Y),
			shell.Size.X / 2 / studsPerPixel,
			if hand.Z > 0 then hand.Y else view.Y,
			numberOf(board, "Points", 150),
			side :: number
		)
		board.AlwaysOnTop = true
		board.Enabled = not hatching
		board.Size = UDim2.fromOffset(WIDTH_POINTS * point, numberOf(board, "Points", 150) * point)
		board.StudsOffset =
			Vector3.new((center.X - egg.X) * studsPerPixel, (egg.Y - center.Y) * studsPerPixel, 0)
	end
	if next(near) == nil then
		following = false
		RunService:UnbindFromRenderStep(NEAR_LAYER)
	end
end

-- Le joueur arrive devant un œuf (ses boutons apparaissent) ou s'en va.
local function setNear(prompt: ProximityPrompt, isNear: boolean)
	local eggId = prompt:GetAttribute("EggId") or prompt:GetAttribute("RobuxEgg")
	local stand = prompt.Parent
	if typeof(eggId) ~= "string" then
		return
	end
	for _, board in CollectionService:GetTagged("EggBoard") do
		if not (board:IsA("BillboardGui") and board:GetAttribute("EggId") == eggId) then
			continue
		end
		if isNear and stand and stand:IsA("BasePart") then
			if not following then
				following = true
				RunService:BindToRenderStep(
					NEAR_LAYER,
					Enum.RenderPriority.Camera.Value + 1,
					followNear
				)
			end
			near[board] = near[board] or { stand = stand }
		elseif near[board] then
			near[board] = nil
			placeAbove(board)
		end
	end
end

------------------------------------------------------------------------
-- Contenu des panneaux qui suivent la progression
------------------------------------------------------------------------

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

	local total = 12
	for _, line in lines do
		total += line.height
	end
	board:SetAttribute("Points", total)
	if not near[board] then
		placeAbove(board)
	end

	for _, child in board:GetChildren() do
		child:Destroy()
	end
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = CARD
	frame.BackgroundTransparency = 0 -- opaque : on lisait les enseignes derrière (test du 19/12)
	frame.Parent = board
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 12)
	round.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = if isRobux then Color3.fromRGB(90, 200, 255) else GOLD
	stroke.Thickness = 2.5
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

-- Œufs des mondes : leur panneau et leur bouton sont écrits par le serveur, au prix normal.
-- Pendant Egg Sale (-30 %), le serveur fait payer moins : on montre le vrai prix.
local function refreshPrices()
	local factor = LuckyHour.eggPriceFactor()
	local function priceOf(object: Instance): string?
		local eggId = object:GetAttribute("EggId")
		local egg = typeof(eggId) == "string" and GameData.getEgg(eggId) or nil
		if not egg or egg.dynamic or egg.product then
			return nil
		end
		return Format.number(math.max(1, math.floor(egg.price * factor)))
	end
	for _, board in CollectionService:GetTagged("EggBoard") do
		local label = board:FindFirstChild("Prix", true)
		local price = priceOf(board)
		if price and label and label:IsA("TextLabel") then
			label.Text = if factor < 1 then `{price} coins (SALE!)` else `{price} coins`
		end
	end
	for _, prompt in CollectionService:GetTagged("EggPrompt") do
		local price = priceOf(prompt)
		if price and prompt:IsA("ProximityPrompt") then
			prompt.ActionText = `Hatch ({price} coins)`
		end
	end
end

local function refreshAll()
	refreshPrices()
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
	-- Un œuf a jusqu'à 3 boutons : on compte ceux qui sont affichés.
	local shownPrompts: { [ProximityPrompt]: boolean } = {}
	local function onPrompt(prompt: ProximityPrompt, shown: boolean)
		shownPrompts[prompt] = if shown then true else nil
		if not shown then
			for other in shownPrompts do
				if other.Parent == prompt.Parent then
					return
				end
			end
		end
		setNear(prompt, shown)
	end
	ProximityPromptService.PromptShown:Connect(function(prompt)
		onPrompt(prompt, true)
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		onPrompt(prompt, false)
	end)
	HudController.onHatching(function(value: boolean)
		hatching = value
	end)
	player.AttributeChanged:Connect(function(name)
		if name == "BestWorld" or name == "RandomItemsRestricted" then
			refreshAll()
		end
	end)
	task.spawn(function()
		while true do
			-- Un œuf déchargé pendant que le joueur était devant ne prévient pas toujours.
			for prompt in shownPrompts do
				if not prompt:IsDescendantOf(Workspace) then
					onPrompt(prompt, false)
				end
			end
			-- Egg Sale commence ou finit : les prix changent.
			refreshAll()
			task.wait(2)
		end
	end)
end

return EggBoardController
