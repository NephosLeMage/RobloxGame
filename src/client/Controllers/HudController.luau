--!strict
-- Le HUD : tout ce qui reste affiché à l'écran pendant qu'on joue. Refait de zéro le 21/12
-- (Nephos : « Refais l'HUD de A à Z, qu'il soit clean »). Les fenêtres sont dans
-- UIController, le style dans Modules/HudKit.
--
--   - bloc de gauche : pièces, revenu et chance, puis 6 boutons (« More » ouvre les autres) ;
--   - bloc de droite : ce qui se réclame (quêtes, pass, cadeaux) et l'offre du moment ;
--   - en haut : la barre des mondes, puis l'événement et le Boost ;
--   - en bas : l'objectif du moment, Auto Hatch, la barre de niveau, la barre d'objets
--     (InventoryController).
--
-- Les deux blocs font la même hauteur. Sur PC, ils sont en bas (le chat et la liste des
-- joueurs sont en haut) ; sur téléphone, en haut (le joystick et le saut sont en bas).
-- Le client n'a aucun pouvoir : il affiche ce que le serveur envoie.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local GameData = require(Shared:WaitForChild("GameData"))
local Levels = require(Shared:WaitForChild("Levels"))
local LuckyHour = require(Shared:WaitForChild("LuckyHour"))
local Mimic = require(Shared:WaitForChild("Mimic"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local Modules = script.Parent.Parent:WaitForChild("Modules")
local HudKit = require(Modules:WaitForChild("HudKit"))
local Toast = require(Modules:WaitForChild("Toast"))
local UIController = require(script.Parent:WaitForChild("UIController"))

local player = Players.LocalPlayer
local create = HudKit.create
local Color = HudKit.Color
local TILE, GAP, MARGIN = HudKit.TILE, HudKit.GAP, HudKit.MARGIN
local touch = HudKit.touch

local LEFT_WIDTH = HudKit.span(3)
local RIGHT_WIDTH = HudKit.span(2)
local BLOCK_HEIGHT = HudKit.span(3) -- une carte et 2 rangées de boutons
-- La carte des mondes, plus petite sur téléphone (24/12 : le haut du HUD y prenait 40 % de
-- l'écran et cachait les noms des joueurs).
local WORLD_BAR = if touch then 72 else 80 -- hauteur de la carte
local NODE = if touch then 36 else 42 -- taille du rond d'un monde
local NODE_STEP = if touch then 52 else 60 -- distance entre deux mondes sur la barre
local CHIP = 26 -- hauteur des pastilles
local TOP_WIDTH, TOP_HEIGHT = HudKit.TOP_WIDTH, HudKit.TOP_HEIGHT -- la carte, 7 d'espace, les pastilles
local AD_TIME = 10 -- secondes entre deux offres

local HudController = {}

local screen: ScreenGui
local uiScale: UIScale
local top: Frame -- barre des mondes, événement, Boost
local bottom: Frame -- objectif, niveau
local left: Frame -- pièces et menus
local right: Frame -- récompenses et offre
local menuGrid: Frame -- les 6 boutons de gauche
local levelBar: Frame
local objective: Frame

-- Ce que fait le joueur en ce moment : le HUD range ce qui gênerait.
local windowOpen = false
local nearEgg = false
local hatching = false
local objectiveWanted = false
local guideStep = 0 -- étape du début où en est un nouveau joueur (0 = il connaît le jeu)

local function refreshVisible()
	left.Visible = not hatching
	right.Visible = not hatching
	-- Téléphone, près d'un œuf : les 6 boutons couvraient les boutons « Hatch ».
	menuGrid.Visible = not (touch and nearEgg)
	-- Près d'un œuf, le panneau de ses chances prend le haut (EggBoardController) ; une fenêtre
	-- ouverte le prend aussi.
	top.Visible = not (hatching or nearEgg or windowOpen)
	bottom.Visible = not (windowOpen or (touch and nearEgg))
	levelBar.Visible = not hatching
	objective.Visible = objectiveWanted and not hatching
end

-- Pendant l'éclosion d'un œuf, il ne reste que l'œuf à l'écran (23/12 : on voyait tout le HUD,
-- la barre d'objets et les boutons « Hatch » derrière les pets).
local hatchCallbacks: { (hatching: boolean) -> () } = {}
local hatchToken = 0

local function applyHatching(value: boolean)
	if hatching == value then
		return
	end
	hatching = value
	refreshVisible()
	Toast.setHatching(value)
	for _, callback in hatchCallbacks do
		task.spawn(callback, value)
	end
end

function HudController.setHatching(value: boolean)
	hatchToken += 1
	local mine = hatchToken
	if value or player:GetAttribute("AutoHatch") == nil then
		applyHatching(value)
		return
	end
	-- Auto Hatch : l'œuf suivant arrive tout de suite, le HUD ne clignote pas entre les deux.
	task.delay(1.2, function()
		if mine == hatchToken then
			applyHatching(false)
		end
	end)
end

-- Appelle `callback` quand une éclosion commence et quand elle finit.
function HudController.onHatching(callback: (hatching: boolean) -> ())
	table.insert(hatchCallbacks, callback)
end

local function attributeNumber(name: string, default: number): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else default
end

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- Appelle `callback` tout de suite, puis à chaque changement de l'attribut du joueur.
local function onAttribute(name: string, callback: () -> ())
	player:GetAttributeChangedSignal(name):Connect(callback)
	callback()
end

-- Bloc de gauche ou de droite : une colonne collée à son coin de l'écran.
local function makeBlock(name: string, side: number, width: number): Frame
	local y = if touch then 0 else 1
	return create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(side, y),
		Position = UDim2.new(
			side,
			if side == 0 then MARGIN else -MARGIN,
			y,
			if touch then GAP else -MARGIN
		),
		Size = UDim2.fromOffset(width, BLOCK_HEIGHT),
		BackgroundTransparency = 1,
		Parent = screen,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = if touch
				then Enum.VerticalAlignment.Top
				else Enum.VerticalAlignment.Bottom,
		}),
	})
end

local function makeGrid(parent: Frame, columns: number, order: number): Frame
	return create("Frame", {
		Name = "Boutons",
		Size = UDim2.fromOffset(HudKit.span(columns), HudKit.span(2)),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = parent,
	}, {
		create("UIGridLayout", {
			CellSize = UDim2.fromOffset(TILE, TILE),
			CellPadding = UDim2.fromOffset(GAP, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

------------------------------------------------------------------------
-- Bloc de gauche : argent et menus
------------------------------------------------------------------------

local function buildWallet(parent: Frame)
	local card = HudKit.card({
		Name = "Argent",
		Size = UDim2.fromOffset(LEFT_WIDTH, TILE),
		LayoutOrder = 1,
		Parent = parent,
	}, 18, 3)
	HudKit.icon("coins", {
		Position = UDim2.fromOffset(10, 11),
		Size = UDim2.fromOffset(50, 50),
		Parent = card,
	})
	local coinsLabel = HudKit.text({
		Name = "Pieces",
		Text = "0",
		Position = UDim2.fromOffset(68, 7),
		Size = UDim2.new(1, -80, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Left,
		Max = 32,
		Parent = card,
	})
	local incomeLabel = HudKit.text({
		Name = "Revenu",
		Text = "+0/s",
		TextColor3 = Color.green,
		Position = UDim2.fromOffset(68, 42),
		Size = UDim2.fromOffset(78, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		Max = 17,
		Parent = card,
	})
	-- Chance totale (pets, niveau, bonus) : le trèfle et son multiplicateur.
	HudKit.smallIcon("luck", {
		Position = UDim2.fromOffset(150, 41),
		Size = UDim2.fromOffset(20, 20),
		Parent = card,
	})
	local luckLabel = HudKit.text({
		Name = "Chance",
		Text = "x1",
		Position = UDim2.fromOffset(174, 42),
		Size = UDim2.new(1, -184, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		Max = 17,
		Parent = card,
	})

	-- Les pièces défilent jusqu'au nouveau total au lieu de sauter.
	local shown = create("NumberValue", { Value = attributeNumber("Coins", 0) })
	local counting: Tween? = nil
	shown.Changed:Connect(function(value: number)
		coinsLabel.Text = Format.number(value)
	end)
	coinsLabel.Text = Format.number(shown.Value)
	onAttribute("Coins", function()
		if counting then
			counting:Cancel()
		end
		local tween = TweenService:Create(
			shown,
			TweenInfo.new(0.35, Enum.EasingStyle.Quad),
			{ Value = attributeNumber("Coins", 0) }
		)
		counting = tween
		tween:Play()
	end)
	onAttribute("Income", function()
		incomeLabel.Text = `+{Format.number(attributeNumber("Income", 0))}/s`
	end)
	onAttribute("Luck", function()
		luckLabel.Text = `x{Format.multiplier(attributeNumber("Luck", 1))}`
	end)
end

-- Un bouton qui ouvre (ou referme) une fenêtre.
local function menuTile(
	grid: Frame,
	order: number,
	panel: string,
	iconName: string,
	text: string,
	color: Color3
): HudKit.Tile
	return HudKit.tile({
		icon = iconName,
		text = text,
		color = color,
		order = order,
		parent = grid,
		onClick = function()
			UIController.togglePanel(panel)
		end,
	})
end

-- Appelle `changed` quand le joueur arrive devant un œuf ou s'en va : quand un de ses boutons
-- (qui portent un de ces attributs) s'affiche ou se cache.
local function watchEggs(attributes: { string }, changed: (near: boolean) -> ())
	local shown: { [ProximityPrompt]: boolean } = {}
	local function forget(prompt: ProximityPrompt)
		if shown[prompt] then
			shown[prompt] = nil
			changed(next(shown) ~= nil)
		end
	end
	ProximityPromptService.PromptShown:Connect(function(prompt)
		for _, name in attributes do
			if prompt:GetAttribute(name) ~= nil then
				shown[prompt] = true
				changed(true)
				return
			end
		end
	end)
	ProximityPromptService.PromptHidden:Connect(forget)
	-- Un œuf déchargé pendant que le joueur était devant (téléportation) ne prévient pas
	-- toujours : sans ça, le haut du HUD restait caché.
	task.spawn(function()
		while true do
			task.wait(1)
			for prompt in shown do
				if not prompt:IsDescendantOf(Workspace) then
					forget(prompt)
				end
			end
		end
	end)
end

local function buildMenus()
	left = makeBlock("Gauche", 0, LEFT_WIDTH)
	buildWallet(left)
	local grid = makeGrid(left, 3, 2)
	menuGrid = grid
	menuTile(grid, 1, "shop", "shop", "Shop", Color.gold)
	menuTile(grid, 2, "pets", "pets", "Pets", Color.blue)
	menuTile(grid, 3, "upgrades", "upgrades", "Upgrades", Color.blue)
	menuTile(grid, 4, "casino", "base", "Base", Color.blue)
	local index = menuTile(grid, 5, "index", "star", "Index", Color.blue)
	local more = menuTile(grid, 6, "more", "more", "More", Color.blue)

	right = makeBlock("Droite", 1, RIGHT_WIDTH)
	local rewards = makeGrid(right, 2, if touch then 1 else 2)
	local quests = menuTile(rewards, 1, "quests", "quests", "Quests", Color.purple)
	local pass = menuTile(rewards, 2, "battlepass", "trophy", "Pass", Color.purple)
	local daily = menuTile(rewards, 3, "daily", "calendar", "Daily", Color.purple)
	local gifts = menuTile(rewards, 4, "gifts", "gift", "Rewards", Color.purple)

	-- Pastilles rouges : combien de choses attendent le joueur derrière chaque bouton.
	local function refreshBadges()
		local ready = UIController.getReady()
		index.setBadge(ready.index)
		more.setBadge(ready.spins + ready.rebirth)
		quests.setBadge(ready.quests)
		pass.setBadge(ready.battlepass)
		daily.setBadge(ready.daily, "!")
		gifts.setBadge(ready.gifts)
	end
	UIController.onStateChanged(refreshBadges)
	task.spawn(function()
		-- Les cadeaux deviennent prêts avec le temps, sans message du serveur.
		while true do
			refreshBadges()
			task.wait(1)
		end
	end)

	watchEggs({ "EggId", "RobuxEgg" }, function(near: boolean)
		nearEgg = near
		refreshVisible()
	end)
end

------------------------------------------------------------------------
-- Bloc de droite : l'offre du moment (demande de Nephos : « des pubs de pass sur le HUD »)
------------------------------------------------------------------------

-- Les Game Pass montrés à tour de rôle (seulement ceux que le joueur n'a pas).
local PASS_ADS = {
	"coins2x",
	"vipWorld",
	"autoHatch",
	"superOffline",
	"tenHatch",
	"tripleHatch",
	"fastCrack",
	"slots",
	"carrier",
	"offline",
	"starter",
}

local function buildAd(parent: Frame)
	local cell = create("Frame", {
		Name = "Offre",
		Size = UDim2.fromOffset(RIGHT_WIDTH, TILE),
		BackgroundTransparency = 1,
		LayoutOrder = if touch then 2 else 1,
		Visible = false,
		Parent = parent,
	})
	local card = create("TextButton", {
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = Color.gold,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Parent = cell,
	}, {
		HudKit.corner(17),
		HudKit.border(),
		create("UIGradient", {
			Color = ColorSequence.new(Color.white, Color3.fromRGB(255, 200, 150)),
			Rotation = 90,
		}),
	})
	HudKit.react(card)
	local picture = HudKit.icon("", {
		Position = UDim2.fromOffset(8, 14),
		Size = UDim2.fromOffset(44, 44),
		Parent = card,
	})
	local name = HudKit.text({
		Position = UDim2.fromOffset(56, 9),
		Size = UDim2.new(1, -64, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Max = 16,
		Parent = card,
	})
	local price = HudKit.text({
		Position = UDim2.fromOffset(56, 38),
		Size = UDim2.new(1, -66, 0, 24),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(52, 178, 92),
		Text = "",
		Max = 16,
		Parent = card,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = price })

	local currentKey: string? = nil
	local step = 0
	local function showNext(animate: boolean)
		local missing: { string } = {}
		for _, key in PASS_ADS do
			if Monetization.getPass(key) and player:GetAttribute(`Pass_{key}`) ~= true then
				table.insert(missing, key)
			end
		end
		cell.Visible = #missing > 0
		if #missing == 0 then
			currentKey = nil
			return
		end
		step = step % #missing + 1
		local pass = Monetization.getPass(missing[step])
		if not pass then
			return
		end
		currentKey = pass.key
		HudKit.setIcon(picture, pass.icon)
		name.Text = pass.name
		price.Text = `R$ {pass.price}`
		if animate then
			HudKit.pop(card, 0.92)
		end
	end
	card.Activated:Connect(function()
		if currentKey then
			Remotes.RequestPurchase:FireServer("pass", currentKey)
		end
	end)
	player.AttributeChanged:Connect(function(attribute)
		-- Pass acheté : on passe tout de suite au suivant.
		if currentKey and attribute == `Pass_{currentKey}` then
			step = math.max(0, step - 1)
			showNext(true)
		end
	end)
	showNext(false)
	task.spawn(function()
		while true do
			task.wait(AD_TIME)
			showNext(true)
		end
	end)
end

------------------------------------------------------------------------
-- En haut : la barre des mondes, l'événement et le Boost
------------------------------------------------------------------------

-- Une petite pastille d'info : une icône et un texte. Largeur fixe, pour que le compte à
-- rebours ne la fasse pas trembler.
local function makeChip(order: number, iconName: string, width: number): (Frame, TextLabel)
	local chip = HudKit.card({
		Size = UDim2.fromOffset(width, CHIP),
		LayoutOrder = order,
	}, 13, 2.5)
	HudKit.smallIcon(iconName, {
		Name = "Icone",
		Position = UDim2.fromOffset(7, 2),
		Size = UDim2.fromOffset(22, 22),
		Parent = chip,
	})
	local text = HudKit.text({
		Text = "",
		Position = UDim2.fromOffset(32, 3),
		Size = UDim2.new(1, -42, 1, -6),
		Max = 16,
		Parent = chip,
	})
	return chip, text
end

-- La barre des mondes (24/12, Nephos : « tu pourrais faire un mini truc par monde sur la barre,
-- car là c'est juste une barre quasi vide »). Une route qui défile avec le joueur, avec un rond
-- et un petit dessin par monde : en couleur quand il est ouvert, en ombre avant. Le monde où l'on
-- est reste au milieu, en plus gros.
type Node = { frame: Frame, icon: ViewportFrame, scale: UIScale, border: UIStroke }

local function buildWorldBar()
	top = create("Frame", {
		Name = "Haut",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, GAP),
		Size = UDim2.fromOffset(TOP_WIDTH, TOP_HEIGHT),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	local bar = HudKit.card({
		Name = "Mondes",
		Size = UDim2.new(1, 0, 0, WORLD_BAR),
		BackgroundTransparency = 0,
		Parent = top,
	}, 18, 3)
	local window = create("Frame", {
		Name = "Route",
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.new(1, -12, 0, NODE + 12),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = bar,
	})
	-- `strip` glisse : son point 0 est la ville, puis un monde tous les NODE_STEP.
	local strip = create("Frame", {
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Parent = window,
	})
	local count = GameData.WORLD_COUNT
	local vip: GameData.WorldInfo? = nil
	for _, world in GameData.Worlds do
		if world.vip then
			vip = world
		end
	end
	local first = if vip then -1 else 0
	local function line(from: number, to: number, color: Color3, zIndex: number): Frame
		return create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(from * NODE_STEP, 0),
			Size = UDim2.fromOffset((to - from) * NODE_STEP, 10),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = zIndex,
			Parent = strip,
		}, { HudKit.corner(5) })
	end
	line(first, count, Color3.fromRGB(84, 72, 118), 1)
	local opened = line(first, 0, Color.gold, 2) -- la partie déjà ouverte

	local nodes: { [number]: Node } = {}
	local function addNode(k: number, world: GameData.WorldInfo)
		local border = HudKit.border(3)
		local scale = create("UIScale", {})
		local frame = create("Frame", {
			Name = world.id,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(k * NODE_STEP, 0),
			Size = UDim2.fromOffset(NODE, NODE),
			BackgroundColor3 = world.portalColor,
			ZIndex = 3,
			Parent = strip,
		}, {
			create("UICorner", { CornerRadius = UDim.new(1, 0) }),
			create("UIGradient", {
				Color = ColorSequence.new(Color.white, Color3.fromRGB(190, 180, 215)),
				Rotation = 90,
			}),
			border,
			scale,
		})
		local icon = HudKit.icon(`monde_{world.id}`, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.84, 0.84),
			Parent = frame,
		})
		nodes[k] = { frame = frame, icon = icon, scale = scale, border = border }
	end
	if vip then
		addNode(-1, vip)
	end
	addNode(0, GameData.Worlds[1])
	for k = 1, count do
		local world = GameData.getRoadWorld(k)
		if world then
			addNode(k, world)
		end
	end
	-- Le cadenas du prochain monde à ouvrir.
	local lock = HudKit.smallIcon("lock", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.86, 0.84),
		Size = UDim2.fromOffset(22, 22),
		ZIndex = 4,
		Visible = false,
	})
	-- Les bords s'effacent : la route continue des deux côtés.
	for _, side in { 0, 1 } do
		create("Frame", {
			AnchorPoint = Vector2.new(side, 0),
			Position = UDim2.fromScale(side, 0),
			Size = UDim2.new(0, 46, 1, 0),
			BackgroundColor3 = Color.card,
			BorderSizePixel = 0,
			ZIndex = 5,
			Parent = window,
		}, {
			create("UIGradient", {
				Transparency = NumberSequence.new(0, 1),
				Rotation = if side == 0 then 0 else 180,
			}),
		})
	end

	-- Dessous : où l'on est (à gauche) et le prochain monde à ouvrir (à droite).
	local here = HudKit.text({
		Name = "Ici",
		Text = "Base Town",
		Position = UDim2.fromOffset(14, WORLD_BAR - 24),
		Size = UDim2.new(0.42, -16, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		Max = 17,
		Parent = bar,
	})
	local goal = HudKit.text({
		Name = "Prochain",
		Text = "",
		TextColor3 = Color.soft,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, WORLD_BAR - 24),
		Size = UDim2.new(0.58, -16, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
		Max = 17,
		Parent = bar,
	})
	local function setOpen(k: number, world: GameData.WorldInfo, open: boolean)
		local node = nodes[k]
		if node then
			node.frame.BackgroundColor3 = if open
				then world.portalColor
				else Color3.fromRGB(92, 82, 128)
			-- Fermé : une ombre, pour donner envie de savoir ce qu'il y a dedans.
			node.icon.ImageColor3 = if open then Color.white else Color3.fromRGB(52, 42, 84)
		end
	end
	local function refreshWorlds()
		local worlds = UIController.getState().worlds
		local nextWorld: GameData.WorldInfo? = nil
		local last = 0
		for k = 1, count do
			local world = GameData.getRoadWorld(k)
			if world then
				local open = world.unlockPrice <= 0 or worlds[world.id] == true
				setOpen(k, world, open)
				if not open and not nextWorld then
					nextWorld = world
					local node = nodes[k]
					lock.Parent = if node then node.frame else nil
				elseif open and not nextWorld then
					last = k
				end
			end
		end
		if vip then
			setOpen(-1, vip, player:GetAttribute("Pass_vipWorld") == true)
		end
		lock.Visible = nextWorld ~= nil
		opened.Size = UDim2.fromOffset((last - first) * NODE_STEP, 10)
		goal.Text = if nextWorld
			then `Next: {nextWorld.name} {Format.number(nextWorld.unlockPrice)}`
			else "All worlds open!"
	end
	UIController.onStateChanged(refreshWorlds)
	onAttribute("Pass_vipWorld", refreshWorlds)

	-- Le monde où l'on est : plus gros, contour blanc.
	local current: number? = nil
	local function setCurrent(k: number)
		if k == current then
			return
		end
		for index, node in nodes do
			local mine = index == k
			node.border.Color = if mine then Color.white else Color.ink
			node.frame.ZIndex = if mine then 4 else 3
			TweenService:Create(node.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), {
				Scale = if mine then 1.14 else 0.86,
			}):Play()
		end
		current = k
	end
	setCurrent(0)

	-- La route avance avec le joueur, et un message s'affiche quand il entre ou sort de la ville
	-- (zone sûre).
	local wasTown: boolean? = nil
	local place = 0
	task.spawn(function()
		while true do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local z = root.Position.Z
				local world = GameData.getZoneAt(root.Position)
				local wanted = if z < GameData.CITY_HALF
					then math.max(0, z / GameData.CITY_HALF * 0.5)
					else math.min(
						(z - GameData.CITY_HALF) / GameData.WORLD_SIZE + 0.5,
						count + 0.3
					)
				if world and world.vip then
					wanted = -1
				end
				if math.abs(wanted - place) > 0.004 then
					-- Loin (téléportation) : on y va d'un coup, sinon ça glisse.
					local far = math.abs(wanted - place) > 3
					place = wanted
					local target = UDim2.new(0.5, -place * NODE_STEP, 0.5, 0)
					if far then
						strip.Position = target
					else
						TweenService:Create(
							strip,
							TweenInfo.new(0.22, Enum.EasingStyle.Linear),
							{ Position = target }
						):Play()
					end
				end
				if world then
					here.Text = world.name
					setCurrent(world.index)
					local town = world.index == 0
					if wasTown ~= nil and town ~= wasTown then
						Toast.show(
							if town
								then "Safe zone: no bonking in town."
								else "PvP zone: bonked players drop their chest!"
						)
					end
					wasTown = town
				end
			end
			task.wait(0.2)
		end
	end)
end

-- Le Giant Mimic dans l'horloge des événements : texte et couleur quand il est là ou quand c'est
-- lui qui arrive en premier, sinon nil.
local function mimicEvent(): (string?, Color3)
	local now = Workspace:GetServerTimeNow()
	local folder = Workspace:FindFirstChild(Mimic.FOLDER)
	local phase = folder and folder:GetAttribute("Phase")
	if folder and (phase == "fight" or phase == "soon") then
		local at = folder:GetAttribute(if phase == "fight" then "EndsAt" else "Land")
		local left = if typeof(at) == "number" then at - now else 0
		return `{if phase == "fight" then "Beat it!" else Mimic.NAME} {clock(left)}`, Mimic.COLOR
	end
	local left = Mimic.nextLanding(now) - now
	if not LuckyHour.current() and left < LuckyHour.secondsLeft() then
		return `{Mimic.NAME} {clock(left)}`, Color.card
	end
	return nil, Color.card
end

local function buildChips()
	local row = create("Frame", {
		Name = "Infos",
		Position = UDim2.fromOffset(0, WORLD_BAR + 7),
		Size = UDim2.new(1, 0, 0, CHIP),
		BackgroundTransparency = 1,
		Parent = top,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	-- Événement du serveur : « Coin Rush 12:34 » avant, « Coins x2 4:12 » pendant (coloré).
	-- Le Giant Mimic a la même place quand c'est son tour.
	local EVENT_ICONS = { luck = "luck", coins = "coins", eggs = "egg" }
	local event, eventText = makeChip(1, "luck", 184)
	event.Parent = row
	local eventIcon = event:FindFirstChild("Icone") :: Frame
	local boost, boostText = makeChip(2, "boost", 156)
	boost.Visible = false
	boost.Parent = row
	task.spawn(function()
		while true do
			local mimicText, mimicColor = mimicEvent()
			if mimicText then
				HudKit.setSmallIcon(eventIcon, "mimic")
				eventText.Text = mimicText
				event.BackgroundColor3 = mimicColor
			else
				local active = LuckyHour.current()
				local shown = active or LuckyHour.nextEvent()
				HudKit.setSmallIcon(eventIcon, EVENT_ICONS[shown.id] or "gift")
				local name = if active then shown.effect else shown.name
				eventText.Text = `{name} {clock(LuckyHour.secondsLeft())}`
				event.BackgroundColor3 = if active then shown.color else Color.card
			end

			local left = attributeNumber("BoostUntil", 0) - Workspace:GetServerTimeNow()
			boost.Visible = left > 0
			boostText.Text = `Boost x2 {clock(left)}`
			task.wait(1)
		end
	end)
end

------------------------------------------------------------------------
-- En bas : niveau, objectif, Auto Hatch
------------------------------------------------------------------------

local function buildLevel()
	local bar = HudKit.card({
		Name = "Niveau",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 12, 1, 0),
		Size = UDim2.fromOffset(276, 22),
		Parent = bottom,
	}, 11, 2.5)
	levelBar = bar
	local fill = create("Frame", {
		BackgroundColor3 = Color.purple,
		Size = UDim2.fromScale(0, 1),
		Parent = bar,
	}, { HudKit.corner(10) })
	local xpText = HudKit.text({
		Text = "",
		Position = UDim2.fromOffset(24, 2),
		Size = UDim2.new(1, -36, 1, -4),
		Max = 15,
		ZIndex = 3,
		Parent = bar,
	})
	local badge = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = Color.purple,
		ZIndex = 4,
		Parent = bar,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }), HudKit.border() })
	local levelText = HudKit.text({
		Text = "1",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.78, 0.6),
		Max = 20,
		Parent = badge,
	})
	local function refresh()
		local state = UIController.getState()
		levelText.Text = tostring(state.level)
		local part = 1
		if state.level >= Levels.MAX_LEVEL then
			xpText.Text = "Max level"
		else
			local need = Levels.xpToNext(state.level)
			part = math.clamp(state.xp / need, 0, 1)
			xpText.Text = `{Format.number(state.xp)} / {Format.number(need)} XP`
		end
		-- Trop court, l'arrondi se déforme : rien du tout sous 8 %.
		fill.Visible = part > 0
		TweenService:Create(fill, TweenInfo.new(0.3), {
			Size = UDim2.fromScale(math.max(part, 0.08), 1),
		}):Play()
	end
	UIController.onStateChanged(refresh)
	refresh()
	Remotes.LevelUp.OnClientEvent:Connect(function(level: number)
		Toast.show(`Level up! You are now level {level}`, Color.gold)
		HudKit.pop(badge, 0.5)
	end)
end

-- L'objectif du moment, une seule phrase : les 4 étapes du début, puis « ramène ton coffre »
-- quand on en porte un.
local function buildObjective(parent: Instance)
	local card = HudKit.card({
		Name = "Objectif",
		Size = UDim2.new(1, 0, 0, 52),
		LayoutOrder = 2,
		Visible = false,
		Parent = parent,
	}, 18, 3)
	objective = card
	local picture = HudKit.icon("chest", {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.fromOffset(36, 36),
		Parent = card,
	})
	local text = HudKit.text({
		Text = "",
		Size = UDim2.new(1, -122, 1, -18),
		Position = UDim2.fromOffset(58, 9),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Max = 20,
		Parent = card,
	})
	local stepText = HudKit.text({
		Text = "",
		TextColor3 = Color.gold,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(40, 24),
		TextXAlignment = Enum.TextXAlignment.Right,
		Max = 20,
		Parent = card,
	})

	local chestOpened = false
	local shownText = ""
	Remotes.RewardGiven.OnClientEvent:Connect(function(reward: Types.Reward)
		if reward.chest then
			chestOpened = true
		end
	end)
	local function refresh()
		local state = UIController.getState()
		local carried = player:GetAttribute("Carrying")
		local learned = chestOpened
			or state.rebirths > 0
			or next(state.worlds) ~= nil
			or #state.pets >= 4
		local step, message, iconName = 0, "", "chest"
		if typeof(carried) == "string" then
			-- Sans le nom du coffre (écrit au-dessus de la tête) : la phrase tient sur une ligne.
			step, message, iconName = 3, "Bring your chest back to your base!", "base"
		elseif learned or not UIController.isSynced() then
			step = 0
		elseif #state.pets == 0 then
			step, message, iconName = 1, "Hatch an egg at the start of the Meadow!", "egg"
		elseif attributeNumber("Income", 0) > 0 then
			-- Seul un coffre posé sur un établi rapporte. (Avant : il suffisait d'en avoir porté
			-- un, donc le message restait même quand l'ennemi l'avait pris, vu le 21/12.)
			step, message, iconName = 4, "Crack the chest on your workbench!", "unlock"
		else
			step, message = 2, "Follow the road and grab a chest!"
		end
		guideStep = if learned then 0 else step
		objectiveWanted = message ~= ""
		refreshVisible()
		stepText.Text = if learned then "" else `{step}/4`
		if message ~= shownText then
			shownText = message
			text.Text = message
			HudKit.setIcon(picture, iconName)
			HudKit.pop(card, 0.9)
		end
	end
	UIController.onStateChanged(refresh)
	onAttribute("Income", refresh)
	-- Un court délai : quand on pose le coffre, le revenu arrive juste après.
	onAttribute("Carrying", function()
		task.delay(0.3, refresh)
	end)
end

-- Bouton « Auto Hatch » (pass du même nom) : visible près d'un œuf déjà utilisé, et tant
-- qu'il est allumé pour pouvoir l'éteindre. Pendant l'éclosion, il passe dans son propre écran,
-- devant le fond sombre et sous les pets (test du 23/12 : les noms des pets le couvraient).
local HATCH_GAP = 12 -- entre le bas de l'écran, le bouton et les pets
local autoHatchHeight = 0

-- Où en est un nouveau joueur : 1 = premier œuf, 2 = trouver un coffre, 3 = le ramener,
-- 4 = l'ouvrir, 0 = il n'a plus besoin d'aide (GuideController).
function HudController.getGuideStep(): number
	return guideStep
end

-- Place à laisser en bas de l'écran pendant l'éclosion, en pixels.
function HudController.autoHatchSpace(): number
	if player:GetAttribute("AutoHatch") == nil then
		return 0
	end
	return (autoHatchHeight + 2 * HATCH_GAP) * uiScale.Scale
end

local function buildAutoHatch(parent: Instance, size: UDim2)
	autoHatchHeight = size.Y.Offset
	local above = HudKit.screen("AutoHatchDevant", 21, 1.2) -- l'éclosion est à 20
	above.Parent = player:WaitForChild("PlayerGui")
	local front = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -HATCH_GAP),
		Size = size,
		BackgroundTransparency = 1,
		Parent = above,
	})
	local button = create("TextButton", {
		Name = "AutoHatch",
		Text = "",
		AutoButtonColor = true,
		Size = size,
		LayoutOrder = 1,
		Visible = false,
		Parent = parent,
	}, { HudKit.corner(14), HudKit.border() })
	local text = HudKit.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -24, 0, 28),
		Text = "",
		Max = 22,
		Parent = button,
	})
	local lastEgg: string? = nil
	local nearEggs = false
	local function refresh()
		local on = player:GetAttribute("AutoHatch") ~= nil
		local near = lastEgg ~= nil and nearEggs
		button.Visible = player:GetAttribute("Pass_autoHatch") == true
			and (on or (near and not hatching))
			and not UIController.isPanelOpen()
		button.Parent = if hatching then front else parent
		text.Text = if on then "Auto Hatch: ON" else "Auto Hatch: OFF"
		button.BackgroundColor3 = if on
			then Color3.fromRGB(52, 178, 92)
			else Color3.fromRGB(128, 122, 156)
	end
	button.Activated:Connect(function()
		if player:GetAttribute("AutoHatch") ~= nil then
			Remotes.SetAutoHatch:FireServer(nil)
		elseif lastEgg then
			Remotes.SetAutoHatch:FireServer(lastEgg)
		end
	end)
	watchEggs({ "EggId" }, function(near: boolean)
		nearEggs = near
		refresh()
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local eggId = prompt:GetAttribute("EggId")
		if typeof(eggId) == "string" then
			lastEgg = eggId
			refresh()
		end
	end)
	UIController.onPanelChanged(refresh)
	HudController.onHatching(refresh)
	onAttribute("AutoHatch", refresh)
	onAttribute("Pass_autoHatch", refresh)
end

local function buildBottom()
	-- Au-dessus de la barre d'objets (InventoryController : un bouton collé en bas).
	bottom = create("Frame", {
		Name = "Bas",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(MARGIN + TILE + 16)),
		Size = UDim2.fromOffset(440, 140),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	buildLevel()
	local stack = create("Frame", {
		Name = "Pile",
		Size = UDim2.new(1, 0, 1, -36),
		BackgroundTransparency = 1,
		Parent = bottom,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
		}),
	})
	buildObjective(stack)
	if touch then
		-- Les boutons « Hatch » prennent le milieu : Auto Hatch va en bas à droite, à côté du
		-- bouton de saut. Plus grand que sur PC : on le touche avec le pouce.
		local size = UDim2.fromOffset(200, 58)
		buildAutoHatch(
			create("Frame", {
				Name = "AutoHatch",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -190, 1, -MARGIN),
				Size = size,
				BackgroundTransparency = 1,
				Parent = screen,
			}),
			size
		)
	else
		buildAutoHatch(stack, UDim2.fromOffset(190, 42))
	end
end

-- Téléphone : ce qui est au milieu ne touche jamais les deux blocs.
local function fitCenter()
	local canvas = screen.AbsoluteSize.X / math.max(uiScale.Scale, 0.01)
	local free = if touch then canvas - 2 * (MARGIN + LEFT_WIDTH + GAP) else canvas
	local width = math.clamp(free, 260, TOP_WIDTH)
	top.Size = UDim2.fromOffset(width, TOP_HEIGHT)
	-- Dans la barre de Roblox quand il y a la place entre ses boutons : le milieu de l'écran, où
	-- est le joueur, reste libre.
	local inBar = HudKit.fitsTopBar(width * uiScale.Scale)
	top.Position = UDim2.new(0.5, 0, 0, if inBar then HudKit.topBarY(uiScale.Scale) else GAP)
	bottom.Size = UDim2.fromOffset(math.clamp(free, 260, 440), 140)
end

function HudController.start()
	screen, uiScale = HudKit.screen("HUD", 0, 1.2)
	screen.Parent = player:WaitForChild("PlayerGui")
	buildMenus()
	buildAd(right)
	buildWorldBar()
	buildChips()
	buildBottom()
	fitCenter()
	refreshVisible()
	uiScale:GetPropertyChangedSignal("Scale"):Connect(fitCenter)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCenter)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitCenter)

	-- Fenêtre ouverte : le haut et le bas du HUD se rangent, elle prend toute la hauteur.
	UIController.onPanelChanged(function(name: string?)
		windowOpen = name ~= nil
		refreshVisible()
		Toast.setWindowOpen(windowOpen)
	end)
end

return HudController
