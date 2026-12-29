--!strict
-- Les fenêtres du jeu (Pets, Shop, Quests, More...), construites par le code, et les gains
-- affichés au milieu de l'écran. Ce qui reste toujours à l'écran (pièces, boutons, barres)
-- est dans HudController, qui lit l'état et ouvre les fenêtres avec les fonctions de la fin.
-- Le client n'a aucun pouvoir : il demande au serveur, qui vérifie et répond.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local Format = require(Shared:WaitForChild("Format"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local Trails = require(Shared:WaitForChild("Trails"))
local LuckyWheel = require(Shared:WaitForChild("LuckyWheel"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local Settings = require(Shared:WaitForChild("Settings"))
local Animations = require(Shared:WaitForChild("Animations"))
local Quests = require(Shared:WaitForChild("Quests"))
local BattlePass = require(Shared:WaitForChild("BattlePass"))
local PetIndex = require(Shared:WaitForChild("PetIndex"))
local Titles = require(Shared:WaitForChild("Titles"))
local Rebirths = require(Shared:WaitForChild("Rebirths"))

local AmbientController = require(script.Parent:WaitForChild("AmbientController"))
local PetFollowController = require(script.Parent:WaitForChild("PetFollowController"))
local Modules = script.Parent.Parent:WaitForChild("Modules")
local HudKit = require(Modules:WaitForChild("HudKit"))
local MenuKit = require(Modules:WaitForChild("MenuKit"))
local RebirthWindow = require(Modules:WaitForChild("RebirthWindow"))
local SkinPreview = require(Modules:WaitForChild("SkinPreview"))
local Toast = require(Modules:WaitForChild("Toast"))

local player = Players.LocalPlayer

local UIController = {}

-- Couleurs des boutons et des textes, et couleur de chaque menu (voir MenuKit).
local C = MenuKit.Color
local A = MenuKit.Accents
local PANEL_TOP = 132 -- haut des fenêtres sur PC, sous la barre des mondes du HUD
local TOUCH = UserInputService.TouchEnabled

local state: Types.ClientState = {
	pets = {},
	upgrades = {},
	maxEquipped = GameData.BASE_EQUIPPED,
	worlds = {},
	pendingChests = 0,
	skins = { "cottage" },
	houseSkin = "cottage",
	trails = {},
	trail = "",
	spins = 0,
	robuxSpent = 0,
	decos = {},
	placedDecos = {},
	dailyStreak = 0,
	lastDailyDay = 0,
	quests = {},
	questsDone = 0,
	level = 1,
	xp = 0,
	passXp = 0,
	passClaimed = {},
	index = {},
	indexClaimed = {},
	titles = {},
	title = "newbie",
	stats = {},
	totalEarned = 0,
	templeOpen = false,
	rebirths = 0,
}
local synced = false -- premier état reçu du serveur
local screen: ScreenGui
local panels: { [string]: Frame } = {}
local panelLists: { [string]: ScrollingFrame } = {}
local panelHints: { [string]: TextLabel } = {}
local currentPanel: string? = nil
-- Boutons d'achat affichés, pour les recolorer quand l'argent change.
local priceButtons: { { button: TextButton, price: number } } = {}
-- Appelés quand le serveur envoie un nouvel état (HudController).
local stateChanged: { () -> () } = {}
-- Redessine la fenêtre ouverte (définie plus bas, avec la liste des fenêtres).
local renderCurrent: (onlyIfChanged: boolean?) -> ()

-- Roue Robux (Lucky Wheel) : petite scène 3D dans la fenêtre, et ce qui change à l'écran.
local WHEEL_PIXELS = 250 -- taille de la roue à l'écran
local WHEEL_RADIUS = 5 -- rayon de la roue dans sa scène 3D (studs)
local WHEEL_HALF_VIEW = 6.3 -- demi-hauteur de la scène vue par la caméra (studs)
local WHEEL_FOV = 12 -- petit angle : presque pas de perspective, les icônes collent à la roue
local WHEEL_ICON_RADIUS = WHEEL_RADIUS * 0.64 * (WHEEL_PIXELS / 2) / WHEEL_HALF_VIEW
local wheelCamera: Camera? = nil
local wheelAngle = 0 -- rotation actuelle, en degrés, dans le sens des aiguilles d'une montre
local wheelIcons: { GuiObject } = {}
local wheelBusy = false -- un tour est demandé ou la roue tourne
local wheelSpinButton: TextButton? = nil
local wheelSpinsLabel: TextLabel? = nil
local wheelLockedLabel: TextLabel? = nil
local wheelParts: { GuiObject } = {} -- caché si la roue est interdite dans le pays du joueur
local wheelRandom = Random.new()

-- Fenêtre admin.
local adminTarget: TextBox? = nil
local adminSearch: TextBox? = nil
local adminCount: TextBox? = nil
local adminTier = 0
local adminPetList: Frame? = nil

-- Les briques des fenêtres sont dans MenuKit (cadre, lignes, cartes, boutons, couleurs).
local create = HudKit.create
local corner = HudKit.corner
local label = MenuKit.label
local note = MenuKit.note
local button = MenuKit.button
local icon = MenuKit.icon
local px = MenuKit.px

-- Largeur utile d'une liste (calculée avec la taille des fenêtres, voir build).
local listWidth = 660
-- Grilles de la fenêtre Admin (construite une seule fois) : `width` = largeur minimum d'un bouton.
local adminGrids: { { layout: UIGridLayout, width: number } } = {}

-- Combien de cartes de cette largeur minimum tiennent côte à côte.
local function columns(minimum: number, most: number?): number
	local gap = MenuKit.GAP
	return math.clamp(math.floor((listWidth + gap) / (minimum + gap)), 2, most or 8)
end
local TILE_WIDTH = if TOUCH then 200 else 156 -- cartes des pets, cadeaux, décos...
local WIDE_TILE = if TOUCH then 210 else 200 -- cartes avec un texte plus long (boutique)

local function coins(): number
	local value = player:GetAttribute("Coins")
	return if typeof(value) == "number" then value else 0
end

------------------------------------------------------------------------
-- Messages et récompenses
------------------------------------------------------------------------

-- Image d'un gain : un pet en 3D, ou une icône.
type Prize = { pet: string?, tier: number?, icon: string? }
local showPopup: (source: string, title: string, detail: string, color: Color3, prize: Prize) -> ()

-- Couleur d'un pet dans les fenêtres : celle de son niveau de fusion, sinon de sa rareté.
local function petColor(petId: string, tier: number?): Color3
	if tier and tier > 0 then
		return GameData.PetTiers[tier].color
	end
	return GameData.Rarities[GameData.Pets[petId].rarity].color
end

-- Nom d'un pet avec son niveau de fusion (« Golden Gloupi »).
local function petName(petId: string, tier: number?): string
	local name = GameData.Pets[petId].name
	return if tier and tier > 0 then `{GameData.PetTiers[tier].name} {name}` else name
end

local function showReward(reward: Types.Reward)
	local source = reward.source or ""
	if reward.source then
		source = reward.source
	elseif reward.chest then
		source = GameData.Chests[reward.chest].name
	elseif reward.egg then
		local egg = GameData.getEgg(reward.egg)
		source = if egg then egg.name else ""
	end
	local title, detail, color
	local petId: string? = nil -- le pet à montrer en 3D, sinon une icône
	local iconName = "coinBag"
	if reward.pet then
		local pet = GameData.Pets[reward.pet]
		if reward.chest then
			title = "A rare item!"
		elseif reward.egg or string.find(string.lower(source), "egg") then
			title = "The egg hatched!"
		elseif reward.tier then
			-- Machine de fusion ou Temple de Midas : le nouveau pet, avec son niveau.
			title = `{GameData.PetTiers[reward.tier].name}!`
		else
			title = "Gift!"
		end
		local luck = GameData.getPetLuck(reward.pet, reward.tier)
		detail = `{petName(reward.pet, reward.tier)} ({pet.rarity}) +{luck}% luck`
		if reward.coins and reward.coins > 0 then
			detail ..= `\n+{Format.number(reward.coins)} coins`
		end
		local extra = reward.deco and GameData.Decos[reward.deco]
		if extra then
			detail ..= `\n+ {extra.name} decoration`
		end
		color = petColor(reward.pet, reward.tier)
		petId = reward.pet
	elseif reward.deco and GameData.Decos[reward.deco] then
		local deco = GameData.Decos[reward.deco]
		title = "A decoration!"
		detail = `{deco.name} ({deco.rarity}) +{deco.bonus}% coins`
		if reward.coins and reward.coins > 0 then
			detail ..= `\n+{Format.number(reward.coins)} coins`
		end
		color = GameData.Rarities[deco.rarity].color
		iconName = "deco"
	else
		title = if reward.chest
			then "Code cracked!"
			elseif string.match(source, "^Level %d") then "Level up!"
			else "Thank you!"
		detail = `+{Format.number(reward.coins or 0)} coins`
		color = C.gold
	end
	showPopup(source, title, detail, color, { pet = petId, tier = reward.tier, icon = iconName })
	if reward.deco then
		task.delay(1.5, function()
			Toast.show("New decoration! Open My Base to place it.")
		end)
	end
end

------------------------------------------------------------------------
-- Fenêtres (Pets, Améliorations)
------------------------------------------------------------------------

local function clearList(list: ScrollingFrame)
	table.clear(priceButtons)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- Met un modèle dans une image 3D et place la caméra pour qu'il la remplisse sans dépasser.
-- Les pets sont filmés d'un peu plus loin que nécessaire ; whole = true : juste au bord
-- (décorations et bases, souvent très hautes).
local function film(viewport: ViewportFrame, model: Model, whole: boolean?)
	model.Parent = viewport
	local box, size = model:GetBoundingBox()
	local radius = math.max(size.Magnitude / 2, 0.5)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	-- Le modèle regarde vers -Z : la caméra est devant lui, un peu au-dessus.
	-- Caméra plus proche (test du 20/12 : pets trop petits dans les cartes).
	local offset = Vector3.new(radius * 0.8, radius * 0.75, -radius * 3.1)
	local view = CFrame.lookAt(box.Position + offset, box.Position)
	-- Chaque coin de la boîte du modèle doit rester dans le champ (avec 4 % de marge). Même pour
	-- un pet : la couronne d'un pet fusionné, au-dessus de longues oreilles, était coupée.
	local reach = math.tan(math.rad(camera.FieldOfView / 2)) * 0.96
	local distance = if whole then 0 else offset.Magnitude
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				local side = box:VectorToWorldSpace(size * Vector3.new(x, y, z))
				local aside = math.max(
					math.abs(side:Dot(view.RightVector)),
					math.abs(side:Dot(view.UpVector))
				)
				distance = math.max(distance, aside / reach - side:Dot(view.LookVector))
			end
		end
	end
	camera.CFrame = CFrame.lookAt(box.Position - view.LookVector * distance, box.Position)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	HudKit.keepDrawn(viewport)
end

-- Image 3D d'un pet (19/12 : les listes montraient un simple rond de couleur) : le vrai
-- modèle du pet dans un ViewportFrame. Les modèles sont construits une fois puis copiés.
-- known = false : silhouette noire (pets pas encore découverts dans l'Index).
local previewTemplates: { [string]: Model | false } = {}
local function petPreview(
	petId: string,
	tier: number?,
	props: { [string]: any },
	known: boolean?
): ViewportFrame
	local viewport = create("ViewportFrame", {
		BackgroundTransparency = 1,
		-- Lumière moins forte (test du 20/12 : pets pâles dans la fenêtre Pets).
		Ambient = Color3.fromRGB(150, 150, 160),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.4, -1, 0.6),
	})
	for key, value in props do
		if key ~= "Parent" then
			(viewport :: any)[key] = value
		end
	end
	local key = `{petId}:{tier or 0}`
	local cached = previewTemplates[key]
	if cached == nil then
		local built = PetFollowController.buildPreview(petId, tier)
		cached = if built then built else false
		previewTemplates[key] = cached
	end
	if cached then
		film(viewport, (cached :: Model):Clone())
	end
	if known == false then
		viewport.ImageColor3 = Color3.new(0, 0, 0)
		viewport.ImageTransparency = 0.15
	end
	viewport.Parent = props.Parent
	return viewport
end

-- Le pet en 3D dans l'image d'une carte.
local function petPicture(
	picture: Frame,
	petId: string,
	tier: number?,
	known: boolean?
): ViewportFrame
	return petPreview(petId, tier, {
		Size = UDim2.fromScale(1.25, 1.25),
		Position = UDim2.fromScale(-0.125, -0.125),
		Parent = picture,
	}, known)
end

-- Longues listes de pets (Pets, Index, Fusion, Temple). Un pet en 3D, c'est une cinquantaine de
-- pièces, et l'Index en montre 138 (24/12, « optimiser le jeu tout en le gardant beau ») :
--   - les images sont faites quelques-unes à la fois : la fenêtre s'ouvre tout de suite ;
--   - quand la fenêtre est redessinée, celles qui sont prêtes sont reprises, pas refaites.
local IMAGE_TIME = 0.004 -- secondes de travail par image d'écran
type PetImage = { picture: Frame, petId: string, tier: number?, known: boolean?, key: string }
local waitingImages: { PetImage } = {}
local readyImages: { [ViewportFrame]: string } = {} -- celles de la fenêtre ouverte
local spareImages: { [string]: { ViewportFrame } } = {} -- à reprendre pendant un redessin

local function listPicture(picture: Frame, petId: string, tier: number?, known: boolean?)
	local key = `{petId}:{tier or 0}:{known ~= false}`
	local spares = spareImages[key]
	local view = spares and table.remove(spares)
	if view then
		view.Parent = picture
		HudKit.redraw(view)
		readyImages[view] = key
		return
	end
	table.insert(waitingImages, {
		picture = picture,
		petId = petId,
		tier = tier,
		known = known,
		key = key,
	})
end

-- À chaque image d'écran (voir build) : dessine les suivantes.
local function drawWaitingImages()
	local start = os.clock()
	while #waitingImages > 0 and os.clock() - start < IMAGE_TIME do
		local one = table.remove(waitingImages, 1) :: PetImage
		readyImages[petPicture(one.picture, one.petId, one.tier, one.known)] = one.key
	end
end

-- Redessine une fenêtre en gardant ses images.
local function keepImages(render: () -> ())
	for view, key in readyImages do
		view.Parent = nil
		spareImages[key] = spareImages[key] or {}
		table.insert(spareImages[key], view)
	end
	table.clear(readyImages)
	table.clear(waitingImages)
	render()
	for _, views in spareImages do
		for _, view in views do
			view:Destroy()
		end
	end
	table.clear(spareImages)
end

-- Texte de couleur, éclairci pour rester lisible sur le fond violet : plus la couleur est
-- sombre (Soulbound, Epic...), plus on l'éclaircit.
local function light(color: Color3): Color3
	local shine = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	return color:Lerp(
		Color3.new(1, 1, 1),
		math.clamp((0.8 - shine) / (1 - shine + 0.01), 0.1, 0.75)
	)
end

-- Les fenêtres de gain passent une par une : avant, deux gains en même temps se cachaient.
local POPUP_TIME = 2.8 -- secondes à l'écran
local POPUP_SHORT = 1.6 -- quand une autre attend
local POPUP_WAITING = 6 -- au plus dans la file : la plus vieille laisse sa place
local popupQueue: { () -> () } = {}
local popupBusy = false

-- Fenêtre de gain au milieu de l'écran : l'image du gain, un titre et le détail.
local function drawPopup(source: string, title: string, detail: string, color: Color3, prize: Prize)
	local popup = create("Frame", {
		Name = "Gain",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromOffset(px(360), px(232)),
		BackgroundTransparency = 1,
		ZIndex = 20,
		Parent = screen,
	})
	MenuKit.surface(popup, 26, color)
	local disc = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(px(180), px(22)),
		Size = UDim2.fromOffset(px(112), px(112)),
		BackgroundColor3 = color,
		ZIndex = 4,
		Parent = popup,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		HudKit.border(4),
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 180, 220)),
			Rotation = 90,
		}),
	})
	if prize.pet then
		petPicture(disc, prize.pet, prize.tier)
	else
		icon(prize.icon or "gift", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.7, 0.7),
			Parent = disc,
		})
	end
	note({
		Text = source,
		Position = UDim2.fromOffset(20, px(82)),
		Size = UDim2.new(1, -40, 0, px(22)),
		ZIndex = 3,
		Parent = popup,
	})
	label({
		Text = title,
		Position = UDim2.fromOffset(20, px(104)),
		Size = UDim2.new(1, -40, 0, px(44)),
		Max = px(34),
		ZIndex = 3,
		Parent = popup,
	})
	label({
		Text = detail,
		TextColor3 = light(color),
		Position = UDim2.fromOffset(20, px(150)),
		Size = UDim2.new(1, -40, 0, px(66)),
		Max = px(21),
		ZIndex = 3,
		Parent = popup,
	})
	local scale = create("UIScale", { Scale = 0.2, Parent = popup })
	TweenService:Create(
		scale,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	local shown = 0
	repeat
		shown += task.wait(0.1)
	until shown >= if #popupQueue > 0 then POPUP_SHORT else POPUP_TIME
	TweenService:Create(scale, TweenInfo.new(0.25), { Scale = 0 }):Play()
	task.wait(0.25)
	popup:Destroy()
end

function showPopup(source: string, title: string, detail: string, color: Color3, prize: Prize)
	table.insert(popupQueue, function()
		drawPopup(source, title, detail, color, prize)
	end)
	if #popupQueue > POPUP_WAITING then
		table.remove(popupQueue, 1)
	end
	if popupBusy then
		return
	end
	popupBusy = true
	task.spawn(function()
		while #popupQueue > 0 do
			local nextPopup = table.remove(popupQueue, 1) :: () -> ()
			-- Un dessin raté ne doit pas bloquer les suivants.
			local ok, problem = pcall(nextPopup)
			if not ok then
				warn("[UIController] Fenêtre de gain :", problem)
			end
		end
		popupBusy = false
	end)
end

-- Petit rond avec le pet en 3D, pour les lignes (fusion, fenêtre admin).
-- `listed` : dans une longue liste (voir listPicture).
local function petSlot(
	parent: Instance,
	petId: string,
	tier: number?,
	side: number,
	x: number,
	listed: boolean?
)
	local slot = MenuKit.slot({
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, x, 0.5, 0),
		Size = UDim2.fromOffset(side, side),
		Parent = parent,
	}, petColor(petId, tier))
	if listed then
		listPicture(slot, petId, tier)
	else
		petPicture(slot, petId, tier)
	end
end

-- Bouton « acheter avec des pièces » : vert si on a assez, gris sinon (mis à jour en direct).
local function priceProps(price: number?, props: { [string]: any }): { [string]: any }
	if price then
		props.Text = Format.number(price)
		props.Icon = "coins"
		props.BackgroundColor3 = if coins() >= price then C.green else C.off
	else
		props.Text = "MAX"
		props.BackgroundColor3 = C.gold
	end
	return props
end

-- Prix de revente d'un pet pour ce joueur (voir shared/Rebirths.luau).
local function sellPrice(petId: string, tier: number?): number
	return Rebirths.sellPrice(petId, tier, state.rebirths, GameData.getBestWorldIndex(state.worlds))
end

-- « Quick Sell » : une carte par rareté qu'on peut vendre d'un coup, en 2 appuis.
local quickSell = false -- les cartes sont affichées
local quickSellSure = "" -- rareté qui attend le 2e appui

local function renderQuickSell(list: ScrollingFrame, order: number)
	local height = 10 + MenuKit.NAME + MenuKit.NOTE + 8 + MenuKit.BUTTON + 12
	local grid = MenuKit.grid(list, order, #GameData.QUICK_SELL, #GameData.QUICK_SELL, height)
	for index, rarity in GameData.QUICK_SELL do
		local count, total = 0, 0
		for _, owned in state.pets do
			if
				GameData.Pets[owned.id].rarity == rarity
				and GameData.canQuickSell(owned.id, owned.tier, owned.equipped)
			then
				count += 1
				total += sellPrice(owned.id, owned.tier)
			end
		end
		local color = GameData.Rarities[rarity].color
		local sure = quickSellSure == rarity and count > 0
		local card =
			MenuKit.card({ LayoutOrder = index, Parent = grid }, if count > 0 then color else nil)
		label({
			Text = rarity,
			TextColor3 = light(color),
			Position = UDim2.fromOffset(8, 10),
			Size = UDim2.new(1, -16, 0, MenuKit.NAME),
			Parent = card,
		})
		note({
			Text = if count == 0
				then "Nothing to sell"
				elseif count == 1 then "1 pet"
				else `{count} pets`,
			Position = UDim2.fromOffset(8, 10 + MenuKit.NAME),
			Size = UDim2.new(1, -16, 0, MenuKit.NOTE),
			Parent = card,
		})
		local sell = MenuKit.tileAction(card, {
			Text = if sure then "Sure?" else Format.number(total),
			Icon = if sure then nil else "coins",
			BackgroundColor3 = if count == 0 then C.off elseif sure then C.gold else C.red,
		})
		sell.Activated:Connect(function()
			if count == 0 then
				return
			end
			if sure then
				quickSellSure = ""
				Remotes.SellRarity:FireServer(rarity)
			else
				quickSellSure = rarity
			end
			renderCurrent()
		end)
	end
	MenuKit.line(
		list,
		order + 1,
		"Never sells equipped or fused pets. Keep 10 identical pets to fuse them!",
		if TOUCH then 2 else 1
	)
end

local function renderPets()
	local list = panelLists.pets
	if not list then
		return
	end
	clearList(list)
	local equipped = 0
	for _, owned in state.pets do
		if owned.equipped then
			equipped += 1
		end
	end
	local luck = player:GetAttribute("Luck")
	local luckText = Format.multiplier(if typeof(luck) == "number" then luck else 1)
	MenuKit.chips(list, 0, {
		{ icon = "pets", text = `Equipped {equipped}/{state.maxEquipped}` },
		{ icon = "luck", text = `Luck x{luckText}`, color = C.greenText },
		{
			icon = "inventory",
			text = `Bag {#state.pets}/{GameData.getMaxInventory(state.upgrades.bag or 0)}`,
			color = if #state.pets >= GameData.getMaxInventory(state.upgrades.bag or 0)
				then C.goldText
				else nil,
		},
	})

	-- Les équipés d'abord, puis les meilleurs revenus.
	local sorted = table.clone(state.pets)
	table.sort(sorted, function(a, b)
		if a.equipped ~= b.equipped then
			return a.equipped
		end
		return GameData.getPetLuck(a.id, a.tier) > GameData.getPetLuck(b.id, b.tier)
	end)
	-- Combien de pets identiques (même pet, même niveau) : à 10, on peut les fusionner.
	local groupCount: { [string]: number } = {}
	for _, owned in state.pets do
		local key = `{owned.id}:{owned.tier or 0}`
		groupCount[key] = (groupCount[key] or 0) + 1
	end
	local fuseShown: { [string]: boolean } = {}

	if #sorted == 0 then
		quickSell = false
		MenuKit.empty(
			list,
			1,
			"egg",
			A.pets.from,
			"No pets yet",
			"Hatch an egg in town, or find a pet in a chest!"
		)
		return
	end
	local tools = create("Frame", {
		Name = "Outils",
		Size = UDim2.new(1, 0, 0, MenuKit.BUTTON + 8),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = list,
	})
	local function tool(text: string, color: Color3, x: number, onClick: () -> ())
		button({
			Text = text,
			BackgroundColor3 = color,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.5),
			Size = UDim2.new(0.5, -10, 0, MenuKit.BUTTON),
			Parent = tools,
		}).Activated:Connect(function()
			onClick()
		end)
	end
	tool("Equip Best", C.green, 0.25, function()
		Remotes.EquipBest:FireServer()
	end)
	tool(
		if quickSell then "Close Quick Sell" else "Quick Sell",
		if quickSell then C.off else C.red,
		0.75,
		function()
			quickSell = not quickSell
			quickSellSure = ""
			renderCurrent()
		end
	)
	if quickSell then
		renderQuickSell(list, 2)
	end
	local picture = px(84)
	local small = px(32) -- bouton Sell, sous Equip
	local between = 14 -- entre les deux boutons (leurs contours prennent 6)
	local grid = MenuKit.grid(
		list,
		4,
		#sorted,
		columns(TILE_WIDTH),
		MenuKit.tileHeight(picture, 1) + small + between
	)
	for index, owned in sorted do
		local pet = GameData.Pets[owned.id]
		local tier = owned.tier or 0
		local groupKey = `{owned.id}:{tier}`
		-- Rappel « Fuse! » sur la première carte d'un groupe de 10 pets identiques (on fusionne
		-- à la machine de fusion, sur la place de la ville).
		local canFuse = tier < GameData.FUSE_MAX_TIER
			and (groupCount[groupKey] or 0) >= GameData.FUSE_COUNT
			and not fuseShown[groupKey]
		if canFuse then
			fuseShown[groupKey] = true
		end
		local color = petColor(owned.id, tier)
		local tile = MenuKit.tile(grid, index, {
			name = petName(owned.id, tier),
			nameColor = if tier > 0 then light(color) else nil,
			color = color,
			picture = picture,
			badge = if canFuse then "Fuse!" else nil,
		})
		listPicture(tile.picture, owned.id, tier)
		if owned.equipped then
			icon("accept", {
				Name = "Equipe",
				Position = UDim2.fromOffset(8, 8),
				Size = UDim2.fromOffset(px(26), px(26)),
				ZIndex = 5,
				Parent = tile.card,
			})
			local edge = tile.card:FindFirstChildOfClass("UIStroke")
			if edge then
				edge.Color = C.greenText
				edge.Transparency = 0
				edge.Thickness = 2.5
			end
		end
		note({
			Text = `{pet.rarity} · +{GameData.getPetLuck(owned.id, owned.tier)}% luck`,
			TextColor3 = light(GameData.Rarities[pet.rarity].color),
			Position = UDim2.fromOffset(6, 16 + picture + MenuKit.NAME),
			Size = UDim2.new(1, -12, 0, MenuKit.NOTE),
			ZIndex = 2,
			Parent = tile.card,
		})
		local equipButton = MenuKit.tileAction(tile.card, {
			Text = if owned.equipped then "Unequip" else "Equip",
			BackgroundColor3 = if owned.equipped then C.off else C.green,
			Position = UDim2.new(0.5, 0, 1, -12 - small - between),
		})
		equipButton.Activated:Connect(function()
			Remotes.SetEquipped:FireServer(owned.uid, not owned.equipped)
		end)
		local sellButton = MenuKit.tileAction(tile.card, {
			Text = `Sell {Format.number(sellPrice(owned.id, owned.tier))}`,
			BackgroundColor3 = C.red,
			Size = UDim2.new(1, -20, 0, small),
			Max = px(16),
		})
		sellButton.Activated:Connect(function()
			Remotes.SellPet:FireServer(owned.uid)
		end)
	end
end

-- Fenêtre de la machine de fusion (place de la ville) : un groupe par pet et par niveau,
-- avec combien on en a et le bouton pour en fusionner 10. Le serveur prend d'abord les pets
-- rangés, puis les équipés, et vérifie qu'on est bien devant la machine.
type FuseGroup = { id: string, tier: number, count: number }

local function renderFuse()
	local list = panelLists.fuse
	if not list then
		return
	end
	clearList(list)
	local groups: { [string]: FuseGroup } = {}
	local order: { FuseGroup } = {}
	for _, owned in state.pets do
		local tier = owned.tier or 0
		if tier < GameData.FUSE_MAX_TIER then
			local key = `{owned.id}:{tier}`
			local group = groups[key]
			if not group then
				group = { id = owned.id, tier = tier, count = 0 }
				groups[key] = group
				table.insert(order, group)
			end
			group.count += 1
		end
	end
	-- Ceux qu'on peut fusionner d'abord, puis ceux dont on a le plus, puis les meilleurs.
	table.sort(order, function(a, b)
		local readyA = a.count >= GameData.FUSE_COUNT
		local readyB = b.count >= GameData.FUSE_COUNT
		if readyA ~= readyB then
			return readyA
		end
		if a.count ~= b.count then
			return a.count > b.count
		end
		return GameData.getPetLuck(a.id, a.tier) > GameData.getPetLuck(b.id, b.tier)
	end)
	if #order == 0 then
		MenuKit.empty(
			list,
			1,
			"egg",
			A.fuse.from,
			"No pets to fuse yet",
			"Hatch some eggs first: 10 identical pets make 1 better pet!"
		)
	end
	local side = px(66)
	-- Écran étroit : on montre seulement le résultat, pour garder de la place au texte.
	local both = listWidth >= 560
	for index, group in order do
		local tierInfo = GameData.PetTiers[group.tier]
		local nextTier = GameData.PetTiers[group.tier + 1]
		local ready = group.count >= GameData.FUSE_COUNT
		local card = MenuKit.card({
			Size = UDim2.new(1, 0, 0, px(86)),
			LayoutOrder = index,
			Parent = list,
		}, if ready then nextTier.color else nil)
		-- Le pet qu'on a, une flèche, et ce qu'il devient.
		local left = 10
		if both then
			petSlot(card, group.id, group.tier, side, left, true)
			label({
				Text = ">",
				TextColor3 = light(nextTier.color),
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, left + side, 0.5, 0),
				Size = UDim2.fromOffset(px(28), px(34)),
				Max = px(30),
				Parent = card,
			})
			left += side + px(28)
		end
		petSlot(card, group.id, group.tier + 1, side, left, true)
		left += side + 14
		local room = UDim2.new(0.73, -left - 12, 0, MenuKit.NAME)
		label({
			Text = petName(group.id, group.tier),
			TextColor3 = if group.tier > 0 then light(tierInfo.color) else nil,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = room,
			Position = UDim2.fromOffset(left, 7),
			Parent = card,
		})
		note({
			Text = `{nextTier.name}: +{GameData.getPetLuck(group.id, group.tier + 1)}% luck`,
			TextColor3 = light(nextTier.color),
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(room.X.Scale, room.X.Offset, 0, MenuKit.NOTE),
			Position = UDim2.fromOffset(left, 8 + MenuKit.NAME),
			Parent = card,
		})
		MenuKit.progress(
			{
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, left, 1, -10),
				Size = UDim2.new(room.X.Scale, room.X.Offset, 0, px(18)),
				Parent = card,
			},
			group.count / GameData.FUSE_COUNT,
			A.fuse.from,
			A.fuse.to,
			`{group.count}/{GameData.FUSE_COUNT}`
		)
		local fuseButton = MenuKit.action(card, {
			Text = if ready then "Fuse!" else `Need {GameData.FUSE_COUNT}`,
			BackgroundColor3 = if ready then C.green else C.off,
		})
		fuseButton.Activated:Connect(function()
			if ready then
				Remotes.FusePet:FireServer(group.id, group.tier)
			end
		end)
	end
	MenuKit.line(
		list,
		100000,
		"After Soulbound: Midas Cursed, at the Red Canyon temple!",
		if TOUCH then 2 else 1
	).TextColor3 =
		light(GameData.PetTiers[GameData.MIDAS_TIER].color)
end

-- Fenêtre du Temple de Midas (autel du rituel, falaise du Red Canyon) : on touche les pets
-- Soulbound à sacrifier (20 au plus), la chance s'affiche, puis « Sacrifice » et « Confirm ».
-- Réussi : le meilleur des pets choisis revient en Midas Cursed. Le serveur vérifie tout.
local templeSelected: { [number]: boolean } = {}
local templeConfirm = false

local function renderTemple()
	local list = panelLists.temple
	if not list then
		return
	end
	clearList(list)
	local midas = GameData.PetTiers[GameData.MIDAS_TIER]
	local soulbound = GameData.PetTiers[GameData.FUSE_MAX_TIER]
	-- Garde seulement les pets encore possédés et Soulbound.
	local pets: { Types.OwnedPet } = {}
	local stillThere: { [number]: boolean } = {}
	for _, owned in state.pets do
		if (owned.tier or 0) == GameData.FUSE_MAX_TIER then
			table.insert(pets, owned)
			stillThere[owned.uid] = true
		end
	end
	local count = 0
	for uid in templeSelected do
		if stillThere[uid] then
			count += 1
		else
			templeSelected[uid] = nil
		end
	end
	if #pets == 0 then
		templeConfirm = false
		MenuKit.empty(
			list,
			1,
			"crown",
			A.temple.from,
			"You need Soulbound pets",
			"Fuse 10 identical Best Friend pets at the Fusion Machine to make one."
		)
		return
	end
	local chance = GameData.getMidasChance(math.max(count, 1))
	local chanceText = if count == 0
		then "Pick the pets to sacrifice"
		elseif chance >= 1 then "Success: 100%"
		else `Success: 1 in {math.floor(1 / chance + 0.5)}`
	-- En haut : la chance, la barre des pets choisis et les boutons (tout choisir, rien, et
	-- sacrifier en 2 appuis : Sacrifice puis Confirm).
	local hero = MenuKit.card({
		Size = UDim2.new(1, 0, 0, px(76) + MenuKit.BUTTON + 24),
		LayoutOrder = 1,
		Parent = list,
	}, A.temple.to)
	label({
		Text = chanceText,
		TextColor3 = C.goldText,
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, px(34)),
		Max = px(28),
		Parent = hero,
	})
	MenuKit.progress(
		{
			Position = UDim2.new(0, 14, 0, 14 + px(34)),
			Size = UDim2.new(1, -28, 0, px(22)),
			Parent = hero,
		},
		count / GameData.TEMPLE_MAX_SACRIFICE,
		A.temple.from,
		A.temple.to,
		`{count}/{GameData.TEMPLE_MAX_SACRIFICE} pets`
	)
	local function action(text: string, color: Color3, x: number, width: number, onClick: () -> ())
		local b = button({
			Text = text,
			BackgroundColor3 = color,
			AnchorPoint = Vector2.new(0.5, 1),
			Size = UDim2.new(width, -10, 0, MenuKit.BUTTON),
			Position = UDim2.new(x + width / 2, 0, 1, -12),
			Parent = hero,
		})
		b.Activated:Connect(function()
			onClick()
		end)
	end
	action("Select max", C.purple, 0.01, 0.29, function()
		local picked = count
		for _, owned in pets do
			if picked >= GameData.TEMPLE_MAX_SACRIFICE then
				break
			end
			if not templeSelected[owned.uid] then
				templeSelected[owned.uid] = true
				picked += 1
			end
		end
		templeConfirm = false
		renderCurrent()
	end)
	action("Clear", C.off, 0.3, 0.21, function()
		table.clear(templeSelected)
		templeConfirm = false
		renderCurrent()
	end)
	action(
		if templeConfirm then "Confirm?" else "Sacrifice",
		if count > 0 then (if templeConfirm then C.red else C.gold) else C.off,
		0.51,
		0.48,
		function()
			if count == 0 then
				return
			end
			if not templeConfirm then
				templeConfirm = true
				renderCurrent()
				return
			end
			local uids: { number } = {}
			for uid in templeSelected do
				table.insert(uids, uid)
			end
			table.clear(templeSelected)
			templeConfirm = false
			Remotes.TempleRitual:FireServer(uids)
			renderCurrent()
		end
	)

	local picture = px(76)
	local grid = MenuKit.grid(list, 2, #pets, columns(TILE_WIDTH), MenuKit.tileHeight(picture, 2))
	for index, owned in pets do
		local selected = templeSelected[owned.uid] == true
		local tile = MenuKit.tile(grid, index, {
			name = GameData.Pets[owned.id].name,
			nameColor = light(soulbound.color),
			note = `Midas Cursed: +{GameData.getPetLuck(owned.id, GameData.MIDAS_TIER)}% luck`,
			color = soulbound.color,
			picture = picture,
			glow = if selected then midas.color else nil,
		})
		listPicture(tile.picture, owned.id, owned.tier)
		local pick = MenuKit.tileAction(tile.card, {
			Text = if selected then "Selected" else "Select",
			BackgroundColor3 = if selected then C.gold else C.purple,
		})
		pick.Activated:Connect(function()
			if selected then
				templeSelected[owned.uid] = nil
			elseif count < GameData.TEMPLE_MAX_SACRIFICE then
				templeSelected[owned.uid] = true
			end
			templeConfirm = false
			renderCurrent()
		end)
	end
end

-- Une icône par amélioration (images de shared/Icons).
local UPGRADE_ICONS: { [string]: string } = {
	crack = "key",
	speed = "speed",
	slots = "slots",
	bag = "inventory",
	treasure = "chest",
	luck = "luck",
	doubleLoot = "coinStack",
	strength = "hammer",
	benches = "unlock",
	expand = "zone",
	casino = "base",
}

local function renderUpgrades()
	local list = panelLists.upgrades
	if not list then
		return
	end
	clearList(list)
	for index, upgrade in GameData.Upgrades do
		local level = state.upgrades[upgrade.id] or 0
		local isMax = level >= upgrade.maxLevel
		local price = GameData.getUpgradePrice(upgrade, level)
		local bar = px(18)
		local item = MenuKit.item(list, index, {
			name = upgrade.name,
			note = upgrade.description,
			icon = UPGRADE_ICONS[upgrade.id] or "upgrades",
			color = A.upgrades.to,
			height = MenuKit.ITEM + bar + (if TOUCH then 0 else -6),
			button = 0.29,
		})
		MenuKit.progress(
			{
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, item.left, 1, -9),
				Size = UDim2.new(0.71, -item.left - 14, 0, bar),
				Parent = item.card,
			},
			level / upgrade.maxLevel,
			A.upgrades.from,
			A.upgrades.to,
			`Level {level}/{upgrade.maxLevel}`
		)
		local buy = MenuKit.action(
			item.card,
			priceProps(
				if isMax then nil else price,
				{ Size = UDim2.new(0.26, 0, 0, MenuKit.BUTTON) }
			)
		)
		if not isMax then
			table.insert(priceButtons, { button = buy, price = price })
		end
		buy.Activated:Connect(function()
			if not isMax then
				Remotes.BuyUpgrade:FireServer(upgrade.id)
			end
		end)
	end
end

-- Déco admin « Brilliant Move » : son image est le rond turquoise « !! », et son nom est en
-- turquoise clair (la couleur Levy se lit mal).
local function decoColor(deco: GameData.DecoInfo): Color3
	return if deco.adminOnly
		then Color3.fromRGB(120, 240, 225)
		else GameData.Rarities[deco.rarity].color
end

-- Carte d'une décoration : un rond de SA couleur (le pinceau est le même pour toutes).
local function decoTile(
	grid: Frame,
	order: number,
	deco: GameData.DecoInfo,
	text: string,
	badge: string?
): MenuKit.Tile
	local picture = px(66)
	local tile = MenuKit.tile(grid, order, {
		name = deco.name,
		nameColor = light(decoColor(deco)),
		note = text,
		color = deco.color,
		picture = picture,
		badge = badge,
	})
	-- La vraie déco en 3D (modèles préparés par le serveur, DecoModels.previews).
	local previews = ReplicatedStorage:FindFirstChild("DecoPreviews")
	local model = if previews then previews:FindFirstChild(deco.id) else nil
	if model and model:IsA("Model") then
		film(
			create("ViewportFrame", {
				BackgroundTransparency = 1,
				Ambient = Color3.fromRGB(150, 150, 160),
				LightColor = Color3.new(1, 1, 1),
				LightDirection = Vector3.new(-0.4, -1, 0.6),
				Size = UDim2.fromScale(1.25, 1.25),
				Position = UDim2.fromScale(-0.125, -0.125),
				Parent = tile.picture,
			}),
			model:Clone(),
			true
		)
		return tile
	end
	-- Pas encore arrivée sur ce joueur : un pinceau dans un rond de sa couleur.
	local disc = create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = if deco.adminOnly then Color3.fromRGB(30, 185, 170) else deco.color,
		Parent = tile.picture,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.25, Thickness = 3 }),
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 186, 222)),
			Rotation = 90,
		}),
	})
	if deco.adminOnly then
		label({
			Text = "!!",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.8, 0.8),
			Max = px(48),
			Parent = disc,
		})
	else
		icon("deco", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.66, 0.66),
			Parent = disc,
		})
	end
	return tile
end

-- Définies plus bas (la boutique a des boutons qui ouvrent la roue et les dons).
local renderWheel: () -> ()
local renderMore: () -> ()
local openWheel: () -> ()
local openDonate: () -> ()

-- Chances de la roue, affichées avant l'achat comme Roblox le demande : une carte sur deux
-- colonnes. (Contrôle du 21/12 : tout sur une ligne, elles faisaient 6 à 10 px de haut.)
local function wheelOdds(list: ScrollingFrame, order: number): Frame
	local sorted = table.clone(LuckyWheel.Segments)
	table.sort(sorted, function(a: LuckyWheel.Segment, b: LuckyWheel.Segment): boolean
		return a.weight > b.weight
	end)
	local height = px(34)
	local grid = MenuKit.grid(list, order, #sorted, 2, height)
	grid.Name = "Chances"
	for index, segment in sorted do
		local line = MenuKit.card({ LayoutOrder = index, Parent = grid }, nil, 11)
		create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 9, 0.5, 0),
			Size = UDim2.fromOffset(px(16), px(16)),
			BackgroundColor3 = segment.color,
			Parent = line,
		}, { corner(6), create("UIStroke", { Color = C.ink, Thickness = 2 }) })
		label({
			Text = segment.name,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, px(16) + 18, 0.5, 0),
			Size = UDim2.new(0.76, -px(16) - 20, 0.72, 0),
			Max = px(16),
			Parent = line,
		})
		label({
			Text = LuckyWheel.percent(segment),
			TextColor3 = C.goldText,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0.24, -10, 0.72, 0),
			Max = px(16),
			Parent = line,
		})
	end
	return grid
end

-- Chances affichées pour les œufs Robux (pets Dominus, les mêmes que sur le serveur) :
-- « Stone 1/2 », sans répéter « Dominus » partout.
local function robuxEggOdds(key: string): { string }
	local egg = GameData.getEgg(if key == "eggBig" then "robuxBig" else "robuxSmall")
	local parts: { string } = {}
	if egg then
		for _, odd in GameData.getOdds(egg.drops) do
			local short = string.gsub(GameData.Pets[odd.pet].name, " Dominus", "")
			table.insert(parts, `{short} {Format.odds(odd.percent)}`)
		end
	end
	return parts
end

-- Couleur et texte du bouton d'un objet qu'on achète une fois puis qu'on porte.
local function wearProps(wearing: boolean, owned: boolean, coinPrice: number?, text: string)
	local props: { [string]: any }
	if wearing then
		props = { Text = "Wearing", BackgroundColor3 = C.on }
	elseif owned then
		props = { Text = "Wear", BackgroundColor3 = C.blue }
	elseif coinPrice and coinPrice > 0 then
		props = priceProps(coinPrice, {})
	else
		props = { Text = text }
	end
	return props
end

-- Traînées visibles pour ce joueur (celle des admins est cachée aux autres).
local function visibleTrails(isAdmin: boolean): { Trails.TrailInfo }
	local shown = {}
	for _, trail in Trails.List do
		if not trail.adminOnly or isAdmin then
			table.insert(shown, trail)
		end
	end
	return shown
end

-- Grille des traînées (fenêtre Skins & Trails, et boutique des traînées de la ville). La
-- moitié en pièces, la moitié en Robux (demande du 20/12). Chaque carte montre la traînée.
local function trailGrid(list: ScrollingFrame, order: number, isAdmin: boolean)
	local trails = visibleTrails(isAdmin)
	local picture = px(64)
	local grid =
		MenuKit.grid(list, order, #trails, columns(TILE_WIDTH), MenuKit.tileHeight(picture, 1))
	for index, trail in trails do
		local owned = isAdmin or table.find(state.trails, trail.id) ~= nil
		local wearing = state.trail == trail.id
		local product = trail.product and Monetization.getProduct(trail.product)
		local tile = MenuKit.tile(grid, index, {
			name = trail.name,
			note = if trail.adminOnly
				then "Admins only"
				elseif product then "Robux trail"
				else "Coin trail",
			color = trail.colors[math.min(2, #trail.colors)],
			picture = picture,
			glow = if wearing then C.green else nil,
		})
		-- La traînée : une bande qui s'efface, avec un rond clair devant.
		local band = create("Frame", {
			Name = "Trainee",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 10 + picture / 2),
			Size = UDim2.new(0.8, 0, 0, px(24)),
			Rotation = -12,
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 2,
			Parent = tile.card,
		}, {
			corner(20),
			create("UIGradient", {
				Color = Trails.colorSequence(trail),
				Transparency = NumberSequence.new(0, 0.85),
				Rotation = 180,
			}),
		})
		create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -px(12), 0.5, 0),
			Size = UDim2.fromOffset(px(32), px(32)),
			BackgroundColor3 = trail.colors[1],
			ZIndex = 3,
			Parent = band,
		}, { corner(20), create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }) })
		local props = wearProps(
			wearing,
			owned,
			if product then nil else trail.price,
			if product then `R$ {product.price}` else "Free"
		)
		if wearing then
			props.Text = "Remove"
			props.BackgroundColor3 = C.red
		end
		local buy = MenuKit.tileAction(tile.card, props)
		if not owned and not product and trail.price > 0 then
			table.insert(priceButtons, { button = buy, price = trail.price })
		end
		buy.Activated:Connect(function()
			if wearing then
				Remotes.TrailAction:FireServer("remove", trail.id)
			elseif owned then
				Remotes.TrailAction:FireServer("equip", trail.id)
			elseif product then
				Remotes.RequestPurchase:FireServer("product", product.key)
			else
				Remotes.TrailAction:FireServer("buy", trail.id)
			end
		end)
	end
end

-- Boutique des traînées (stand près du spawn, demande du 21/12).
local function renderTrails()
	local list = panelLists.trails
	if not list then
		return
	end
	clearList(list)
	trailGrid(list, 1, player:GetAttribute("IsAdmin") == true)
end

-- La base du skin en 3D (Modules/SkinPreview), construite une fois puis copiée.
local skinModels: { [string]: Model } = {}
local function housePicture(picture: Frame, skin: GameData.HouseSkin)
	local model = skinModels[skin.id]
	if not model then
		model = SkinPreview.build(skin)
		skinModels[skin.id] = model
	end
	film(
		create("ViewportFrame", {
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(165, 160, 175),
			LightColor = Color3.new(1, 1, 1),
			LightDirection = Vector3.new(-0.4, -1, 0.6),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.6, 1.6),
			Parent = picture,
		}),
		model:Clone(),
		true
	)
end

-- Fenêtre des skins de base (bouton "Skins"). Les admins ont tous les skins gratuitement.
local function renderSkins()
	local list = panelLists.skins
	if not list then
		return
	end
	clearList(list)
	local isAdmin = player:GetAttribute("IsAdmin") == true
	local skins = {}
	for _, skin in GameData.HouseSkins do
		if not skin.adminOnly or isAdmin then -- skin admin : invisible pour les autres joueurs
			table.insert(skins, skin)
		end
	end
	MenuKit.section(list, 1, "Base skins", A.skins.from)
	local picture = px(74)
	local grid = MenuKit.grid(list, 2, #skins, columns(TILE_WIDTH), MenuKit.tileHeight(picture, 1))
	for index, skin in skins do
		local owned = isAdmin or table.find(state.skins, skin.id) ~= nil
		local wearing = state.houseSkin == skin.id
		local product = skin.product and Monetization.getProduct(skin.product)
		-- Fond : ciel de jour, ou nuit pour les bases aux murs sombres.
		local wall = skin.wall
		local isNight = wall ~= nil and wall.R + wall.G + wall.B < 1.22
		local tile = MenuKit.tile(grid, index, {
			name = skin.name,
			note = if skin.adminOnly
				then "Admins only"
				elseif product then "Robux skin"
				else "Coin skin",
			color = if isNight then Color3.fromRGB(72, 52, 140) else Color3.fromRGB(112, 190, 255),
			picture = picture,
			glow = if wearing then C.green else nil,
		})
		housePicture(tile.picture, skin)
		local buy = MenuKit.tileAction(
			tile.card,
			wearProps(
				wearing,
				owned,
				if product then nil else skin.price,
				if product then `R$ {product.price}` else "Free"
			)
		)
		if not owned and not product and skin.price > 0 then
			table.insert(priceButtons, { button = buy, price = skin.price })
		end
		buy.Activated:Connect(function()
			if wearing then
				return
			elseif owned then
				Remotes.SkinAction:FireServer("equip", skin.id)
			elseif product then
				Remotes.RequestPurchase:FireServer("product", product.key)
			else
				Remotes.SkinAction:FireServer("buy", skin.id)
			end
		end)
	end
	MenuKit.section(list, 3, "Trails", A.trails.from)
	trailGrid(list, 4, isAdmin)
end

-- Fenêtre Base (liste de Nephos du 15/12) : amélioration de la base (tour et places
-- de déco), décorations posées et décorations à poser.
local function renderCasino()
	local list = panelLists.casino
	if not list then
		return
	end
	clearList(list)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local upgrade = GameData.getUpgrade("casino")
	local level = state.upgrades.casino or 0
	local spots = GameData.getDecoSpots(level)
	local placed = state.placedDecos
	local bonus = GameData.getDecoBonus(placed)
	local decoHeight = MenuKit.tileHeight(px(66), 1)

	-- Résumé et bouton d'amélioration.
	if upgrade then
		local isMax = level >= upgrade.maxLevel
		local price = GameData.getUpgradePrice(upgrade, level)
		local bar = px(18)
		local item = MenuKit.item(list, nextOrder(), {
			name = `Base level {level}/{upgrade.maxLevel}`,
			nameColor = C.goldText,
			note = if isMax
				then `Decorations give +{bonus}% coins from chests`
				else "Next: a taller tower, +2 deco spots",
			icon = "base",
			color = A.casino.from,
			height = MenuKit.ITEM + bar + (if TOUCH then 0 else -6),
			button = 0.29,
		})
		MenuKit.progress({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, item.left, 1, -9),
			Size = UDim2.new(0.71, -item.left - 14, 0, bar),
			Parent = item.card,
		}, #placed / math.max(1, spots), A.casino.from, A.casino.to, `{#placed}/{spots} placed`)
		local buy = MenuKit.action(
			item.card,
			priceProps(
				if isMax then nil else price,
				{ Size = UDim2.new(0.26, 0, 0, MenuKit.BUTTON) }
			)
		)
		if not isMax then
			table.insert(priceButtons, { button = buy, price = price })
		end
		buy.Activated:Connect(function()
			if not isMax then
				Remotes.BuyUpgrade:FireServer("casino")
			end
		end)
	end

	-- Décorations posées (dans l'ordre des places).
	if #placed > 0 then
		MenuKit.section(list, nextOrder(), "At your base", A.casino.from, `+{bonus}% coins`)
		local grid = MenuKit.grid(list, nextOrder(), #placed, columns(TILE_WIDTH), decoHeight)
		for index, decoId in placed do
			local deco = GameData.Decos[decoId]
			if deco then
				local tile = decoTile(grid, index, deco, `Spot {index} · +{deco.bonus}% coins`)
				local remove = MenuKit.tileAction(tile.card, {
					Text = "Remove",
					BackgroundColor3 = C.red,
				})
				remove.Activated:Connect(function()
					Remotes.DecoAction:FireServer("remove", index)
				end)
			end
		end
	end

	-- Décorations possédées (celle des admins ne compte pas dans le total à trouver).
	local found, findable = 0, 0
	local mine: { string } = {}
	for _, decoId in GameData.DecoOrder do
		local count = state.decos[decoId] or 0
		if count > 0 then
			table.insert(mine, decoId)
		end
		if not GameData.Decos[decoId].adminOnly then
			findable += 1
			if state.decos[decoId] then
				found += 1
			end
		end
	end
	MenuKit.section(
		list,
		nextOrder(),
		"Your decorations",
		A.casino.from,
		`{found}/{findable} found`
	)
	if #mine == 0 then
		MenuKit.empty(
			list,
			nextOrder(),
			"deco",
			A.casino.from,
			"No decorations yet",
			"Crack chests to find some! Each world has its own, and luck helps."
		)
		return
	end
	local freeSpot = #placed < spots
	local grid = MenuKit.grid(list, nextOrder(), #mine, columns(TILE_WIDTH), decoHeight)
	for index, decoId in mine do
		local deco = GameData.Decos[decoId]
		local count = state.decos[decoId] or 0
		local used = 0
		for _, id in placed do
			if id == decoId then
				used += 1
			end
		end
		local available = count - used
		local tile = decoTile(
			grid,
			index,
			deco,
			`{deco.rarity} · +{deco.bonus}% coins`,
			if count > 1 then `x{count}` else nil
		)
		local canPlace = freeSpot and available > 0
		local place = MenuKit.tileAction(tile.card, {
			Text = if available <= 0 then "Placed" elseif freeSpot then "Place" else "No spot",
			BackgroundColor3 = if canPlace then C.green else C.off,
		})
		place.Activated:Connect(function()
			if canPlace then
				Remotes.DecoAction:FireServer("place", decoId)
			elseif available > 0 then
				Toast.show("No free spot! Remove a decoration or upgrade your base.")
			end
		end)
	end
end

------------------------------------------------------------------------
-- Boutique
------------------------------------------------------------------------

-- Onglets de la boutique : ils font défiler la liste jusqu'à la bonne partie.
local SHOP_TABS: { { key: string, text: string, icon: string } } = {
	{ key = "packs", text = "Packs", icon = "gift" },
	{ key = "passes", text = "Passes", icon = "ticket" },
	{ key = "items", text = "Items", icon = "egg" },
	{ key = "wheel", text = "Wheel", icon = "wheel" },
	{ key = "donate", text = "Donate", icon = "crown" },
}
local shopSections: { [string]: Frame } = {}
local shopTabs: { [string]: TextButton } = {}

local function shopSection(list: ScrollingFrame, order: number, key: string, text: string)
	shopSections[key] = MenuKit.section(list, order, text, A.shop.from)
end

-- Partage la largeur entre les onglets (pas de roue dans les pays où c'est interdit).
local function placeShopTabs(wheelShown: boolean)
	local count = #SHOP_TABS - (if wheelShown then 0 else 1)
	local index = 0
	for _, tab in SHOP_TABS do
		local b = shopTabs[tab.key]
		if b then
			b.Visible = wheelShown or tab.key ~= "wheel"
			if b.Visible then
				index += 1
				b.Position = UDim2.fromScale((index - 0.5) / count, 0.5)
				b.Size = UDim2.new(1 / count, -8, 1, 0)
				-- Écran étroit : juste le mot, sans la petite icône.
				local wide = listWidth >= 560
				local picture = b:FindFirstChild("Icone")
				local padding = b:FindFirstChildOfClass("UIPadding")
				if picture and picture:IsA("GuiObject") and padding then
					picture.Visible = wide
					padding.PaddingLeft = UDim.new(0, if wide then px(30) else 6)
				end
			end
		end
	end
end

local function buildShopTabs(panel: Frame, list: ScrollingFrame)
	local height = px(38)
	local top = list.Position.Y.Offset
	local bar = create("Frame", {
		Name = "Onglets",
		Position = UDim2.fromOffset(16, top),
		Size = UDim2.new(1, -36, 0, height),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = panel,
	})
	for _, tab in SHOP_TABS do
		local b = button({
			Text = tab.text,
			Icon = tab.icon,
			BackgroundColor3 = C.purple,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Max = px(16),
			Parent = bar,
		})
		shopTabs[tab.key] = b
		b.Activated:Connect(function()
			local target = shopSections[tab.key]
			if target and target.Parent then
				local y = target.AbsolutePosition.Y
					- list.AbsolutePosition.Y
					+ list.CanvasPosition.Y
				TweenService:Create(
					list,
					TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ CanvasPosition = Vector2.new(0, math.max(0, y - 4)) }
				):Play()
			end
		end)
	end
	placeShopTabs(true)
	local shift = height + 8
	list.Position += UDim2.fromOffset(0, shift)
	list.Size -= UDim2.fromOffset(0, shift)
end

-- Une couleur par carte de la boutique, à tour de rôle : la grille est plus gaie.
local SHOP_COLORS = { C.gold, C.pink, C.blue, Color3.fromRGB(64, 220, 150), C.purple, C.red }
local function shopColor(index: number): Color3
	return SHOP_COLORS[(index - 1) % #SHOP_COLORS + 1]
end

local PACK_COLORS: { [string]: { Color3 } } = {
	packAdventurer = { Color3.fromRGB(110, 226, 132), Color3.fromRGB(28, 158, 128) },
	packTreasure = { Color3.fromRGB(255, 204, 70), Color3.fromRGB(240, 116, 44) },
	packMega = { Color3.fromRGB(232, 124, 255), Color3.fromRGB(112, 66, 236) },
}

-- Grande carte colorée d'un pack : ce qu'il contient en petites lignes, « SAVE x% », prix.
local function packCard(
	list: ScrollingFrame,
	order: number,
	product: Monetization.ProductInfo,
	save: number
)
	local colors = PACK_COLORS[product.key] or { C.purple, C.blue }
	-- « A + B + C » : une petite ligne cochée par cadeau, sur deux colonnes (une seule si
	-- l'écran est étroit).
	local pieces = string.split(product.description, " + ")
	local perRow = if listWidth >= 560 then 2 else 1
	local line = px(if perRow == 2 then 24 else 20)
	local side = px(if perRow == 2 then 84 else 66)
	local share = 0.73 / perRow
	local card = create("Frame", {
		Size = UDim2.new(
			1,
			0,
			0,
			10 + MenuKit.NAME + 6 + math.max(2, math.ceil(#pieces / perRow)) * line + 12
		),
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = order,
		Parent = list,
	}, {
		corner(18),
		HudKit.border(3),
		create("UIGradient", {
			Color = ColorSequence.new(colors[1], colors[2]),
			Rotation = 15,
		}),
	})
	MenuKit.slot({
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(side, side),
		Parent = card,
	}, colors[1]:Lerp(Color3.new(1, 1, 1), 0.55), product.icon)
	local left = side + 26
	label({
		Text = product.name,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(left, 10),
		Size = UDim2.new(0.73, -left - 10, 0, MenuKit.NAME),
		Max = px(24),
		Parent = card,
	})
	for index, piece in pieces do
		local column, row = (index - 1) % perRow, (index - 1) // perRow
		local cell = create("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(
				share * column,
				left - left / perRow * column,
				0,
				10 + MenuKit.NAME + 6 + row * line
			),
			Size = UDim2.new(share, -left / perRow - 6, 0, line),
			Parent = card,
		})
		icon("accept", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(line - 6, line - 6),
			Parent = cell,
		})
		label({
			Text = piece,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(line, 0),
			Size = UDim2.new(1, -line, 1, 0),
			Max = px(16),
			Parent = cell,
		})
	end
	-- Ruban « SAVE » qui penche et qui bat.
	local ribbon = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.865, -6, 0, 8 + px(14)),
		Size = UDim2.fromOffset(px(104), px(28)),
		Rotation = 4,
		BackgroundColor3 = Color3.fromRGB(255, 62, 88),
		ZIndex = 4,
		Parent = card,
	}, { corner(9), HudKit.border(2.5) })
	label({
		Text = `SAVE {save}%`,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.8),
		Max = px(18),
		ZIndex = 5,
		Parent = ribbon,
	})
	local pulse = create("UIScale", { Parent = ribbon })
	TweenService:Create(
		pulse,
		TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.08 }
	):Play()
	local buy = MenuKit.action(card, {
		Text = `R$ {product.price}`,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.865, -6, 1, -12),
	})
	buy.Activated:Connect(function()
		Remotes.RequestPurchase:FireServer("product", product.key)
	end)
end

-- Œuf Robux : le plus rare de ses Dominus en 3D, et toutes les chances en dessous (Roblox
-- demande de les montrer avant l'achat).
local function eggCard(list: ScrollingFrame, order: number, product: Monetization.ProductInfo)
	local odds = robuxEggOdds(product.key)
	local perRow = if TOUCH then 3 else 5
	local pill = px(26)
	local rows = math.ceil(#odds / perRow)
	local item = MenuKit.item(list, order, {
		name = product.name,
		nameColor = C.goldText,
		note = product.description,
		icon = "",
		color = GameData.Rarities.Dominus.color,
		height = MenuKit.ITEM + rows * (pill + 6) + 6,
	})
	local slot = item.slot
	if slot then
		slot.AnchorPoint = Vector2.zero
		slot.Position = UDim2.fromOffset(10, 10)
		petPicture(slot, if product.key == "eggBig" then "dominusrobux" else "dominusdore")
	end
	for index, text in odds do
		local column, row = (index - 1) % perRow, (index - 1) // perRow
		local cell = create("Frame", {
			Name = "Chance",
			BackgroundColor3 = C.ink,
			BackgroundTransparency = 0.45,
			Position = UDim2.new(
				column / perRow,
				if column == 0 then 10 else 6,
				0,
				MenuKit.ITEM + row * (pill + 6)
			),
			Size = UDim2.new(1 / perRow, -14, 0, pill),
			Parent = item.card,
		}, { corner(9) })
		label({
			Text = text,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -8, 0.8, 0),
			Max = px(15),
			Parent = cell,
		})
	end
	local buy = MenuKit.action(item.card, {
		Text = `R$ {product.price}`,
		Position = UDim2.new(1, -12, 0, MenuKit.ITEM / 2),
	})
	buy.Activated:Connect(function()
		Remotes.RequestPurchase:FireServer("product", product.key)
	end)
end

local function renderShop()
	local list = panelLists.shop
	if not list then
		return
	end
	clearList(list)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	-- Packs (21/12) : grandes cartes colorées.
	shopSection(list, nextOrder(), "packs", "Packs (best value!)")
	for _, product in Monetization.Products do
		local pack = Monetization.Packs[product.key]
		if pack then
			packCard(list, nextOrder(), product, pack.save)
		end
	end

	local picture = px(64)
	local lines = 3
	shopSection(list, nextOrder(), "passes", "Game Pass (forever)")
	local passGrid = MenuKit.grid(
		list,
		nextOrder(),
		#Monetization.GamePasses,
		columns(WIDE_TILE, 4),
		MenuKit.tileHeight(picture, lines)
	)
	for index, pass in Monetization.GamePasses do
		local owned = player:GetAttribute(`Pass_{pass.key}`) == true
		-- Pass qui donne un pet (Starter pack) : le pet en 3D à la place de l'icône (20/12).
		local pet = if pass.pet and GameData.Pets[pass.pet] then pass.pet else nil
		local tile = MenuKit.tile(passGrid, index, {
			name = pass.name,
			note = pass.description,
			icon = if pet then nil else pass.icon,
			color = shopColor(index),
			picture = picture,
			glow = if owned then C.green else nil,
		})
		if pet then
			petPicture(tile.picture, pet)
		end
		local buy = MenuKit.tileAction(tile.card, {
			Text = if owned then "Owned" else `R$ {pass.price}`,
			BackgroundColor3 = if owned then C.on else C.green,
		})
		buy.Activated:Connect(function()
			if not owned then
				Remotes.RequestPurchase:FireServer("pass", pass.key)
			end
		end)
	end

	shopSection(list, nextOrder(), "items", "Eggs, coins and boosts")
	local randomAllowed = player:GetAttribute("RandomItemsRestricted") == false
	local simple: { Monetization.ProductInfo } = {}
	for _, product in Monetization.Products do
		if Monetization.kindOf(product.key) ~= "" then
			continue -- skins, roue et dons ont leur propre fenêtre ou partie
		end
		if not product.randomItem then
			table.insert(simple, product)
		elseif randomAllowed then -- interdit dans le pays du joueur : on n'affiche pas
			eggCard(list, nextOrder(), product)
		end
	end
	local itemGrid = MenuKit.grid(
		list,
		nextOrder(),
		#simple,
		columns(WIDE_TILE, 4),
		MenuKit.tileHeight(picture, lines)
	)
	local ITEM_ICONS: { [string]: string } =
		{ coinsSmall = "coins", coinsMedium = "coinStack", coinsLarge = "coinBag" }
	for index, product in simple do
		local tile = MenuKit.tile(itemGrid, index, {
			name = product.name,
			note = product.description,
			icon = ITEM_ICONS[product.key] or product.icon,
			color = shopColor(index),
			picture = picture,
			badge = if product.key == "legendaryChest" and state.pendingChests > 0
				then `{state.pendingChests} waiting`
				else nil,
		})
		local buy = MenuKit.tileAction(tile.card, { Text = `R$ {product.price}` })
		buy.Activated:Connect(function()
			Remotes.RequestPurchase:FireServer("product", product.key)
		end)
	end

	-- Roue Robux : un achat au hasard, donc chances affichées et cachée si c'est interdit.
	placeShopTabs(randomAllowed)
	if randomAllowed then
		shopSection(list, nextOrder(), "wheel", "Lucky Wheel")
		local open = MenuKit.item(list, nextOrder(), {
			name = "Lucky Wheel",
			note = "Exclusive pets, chests and passes. All the odds are below!",
			icon = "wheel",
			color = A.wheel.from,
		})
		local openButton = MenuKit.action(open.card, { Text = "Open", BackgroundColor3 = C.pink })
		openButton.Activated:Connect(function()
			openWheel()
		end)
		wheelOdds(list, nextOrder())
		for _, key in { "spin1", "spin5" } do
			local product = Monetization.getProduct(key)
			if product then
				local item = MenuKit.item(list, nextOrder(), {
					name = product.name,
					note = product.description,
					icon = product.icon,
					color = A.wheel.to,
				})
				local buy = MenuKit.action(item.card, { Text = `R$ {product.price}` })
				buy.Activated:Connect(function()
					Remotes.RequestPurchase:FireServer("product", key)
				end)
			end
		end
	end

	shopSection(list, nextOrder(), "donate", "Support the game")
	local donate = MenuKit.item(list, nextOrder(), {
		name = "Donations",
		note = "From 10 to 1000 Robux. Thank you!",
		icon = "gift",
		color = A.donate.from,
	})
	local donateButton = MenuKit.action(donate.card, { Text = "Donate", BackgroundColor3 = C.pink })
	donateButton.Activated:Connect(function()
		openDonate()
	end)
end

------------------------------------------------------------------------
-- Roue Robux, dons et admin : contenu qui change
------------------------------------------------------------------------

local function wheelAllowed(): boolean
	return player:GetAttribute("RandomItemsRestricted") == false
end

-- Met à jour la fenêtre de la roue (tours restants, bouton, pays où c'est interdit).
function renderWheel()
	local allowed = wheelAllowed()
	for _, item in wheelParts do
		item.Visible = allowed
	end
	if wheelLockedLabel then
		wheelLockedLabel.Visible = not allowed
	end
	if wheelSpinsLabel then
		wheelSpinsLabel.Text = if state.spins == 1
			then "You have 1 spin"
			else `You have {state.spins} spins`
	end
	if wheelSpinButton then
		wheelSpinButton.Text = if wheelBusy then "Spinning..." else "SPIN!"
		wheelSpinButton.BackgroundColor3 = if state.spins > 0 and not wheelBusy
			then C.green
			else C.off
	end
end

local DONATIONS: { { key: string, icon: string, text: string } } = {
	{ key = "donate10", icon = "coins", text = "Thanks!" },
	{ key = "donate50", icon = "coinStack", text = "Nice!" },
	{ key = "donate100", icon = "coinBag", text = "Wow!" },
	{ key = "donate500", icon = "gem", text = "Amazing!" },
	{ key = "donate1000", icon = "crown", text = "Legend!" },
}

local function renderDonate()
	local list = panelLists.donate
	if not list then
		return
	end
	clearList(list)
	MenuKit.line(
		list,
		1,
		"Donations give nothing in the game: they help us make it even better. Thank you!",
		2
	)
	local picture = px(62)
	local grid = MenuKit.grid(
		list,
		2,
		#DONATIONS,
		columns(if TOUCH then 124 else 110, 5),
		MenuKit.tileHeight(picture, 0)
	)
	for index, info in DONATIONS do
		local product = Monetization.getProduct(info.key)
		if product then
			local tile = MenuKit.tile(grid, index, {
				name = info.text,
				icon = info.icon,
				color = A.donate.from:Lerp(A.donate.to, index / #DONATIONS),
				picture = picture,
			})
			local b = MenuKit.tileAction(tile.card, {
				Text = `R$ {product.price}`,
				BackgroundColor3 = C.pink,
			})
			b.Activated:Connect(function()
				Remotes.RequestPurchase:FireServer("product", info.key)
			end)
		end
	end
	MenuKit.item(list, 3, {
		name = `You have spent R$ {Format.number(state.robuxSpent)} in the game`,
		nameColor = C.goldText,
		note = "The top donators are on the big board in town!",
		icon = "trophy",
		color = C.gold,
		button = 0,
	})
end

local function adminSend(command: string)
	Remotes.AdminCommand:FireServer(command)
end

-- Joueur visé par la fenêtre admin : "me" si la case est vide.
local function adminTargetName(): string
	local box = adminTarget
	local name = if box then (string.gsub(box.Text, "%s", "")) else ""
	return if name == "" then "me" else name
end

local function tierName(tier: number): string
	return if tier > 0 then GameData.PetTiers[tier].name else "Normal"
end

-- Liste des pets de la fenêtre admin (filtrée par la recherche).
local function renderAdminPets()
	local holder = adminPetList
	if not holder then
		return
	end
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local query = if adminSearch then string.lower(adminSearch.Text) else ""
	local ids: { string } = {}
	for id, info in GameData.Pets do
		if
			query == ""
			or string.find(string.lower(info.name), query, 1, true)
			or string.find(id, query, 1, true)
		then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a: string, b: string): boolean
		local orderA = GameData.Rarities[GameData.Pets[a].rarity].order
		local orderB = GameData.Rarities[GameData.Pets[b].rarity].order
		if orderA ~= orderB then
			return orderA > orderB
		end
		return GameData.Pets[a].name < GameData.Pets[b].name
	end)
	local side = px(42)
	for index = 1, math.min(#ids, 60) do
		local id = ids[index]
		local info = GameData.Pets[id]
		local card = MenuKit.card({
			Size = UDim2.new(1, 0, 0, px(54)),
			LayoutOrder = index,
			Parent = holder,
		})
		petSlot(card, id, adminTier, side, 8)
		label({
			Text = `{info.name}  ·  {info.rarity}  ·  +{GameData.getPetLuck(id, adminTier)}%`,
			TextColor3 = light(GameData.Rarities[info.rarity].color),
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, side + 20, 0.5, 0),
			Size = UDim2.new(0.74, -side - 26, 0, px(24)),
			Max = px(18),
			Parent = card,
		})
		local give = MenuKit.action(card, {
			Text = "Give",
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.new(0.22, 0, 0, px(38)),
		})
		give.Activated:Connect(function()
			local count = tonumber(if adminCount then adminCount.Text else "1") or 1
			count = math.clamp(math.floor(count), 1, 50)
			adminSend(`!pet {adminTargetName()} {id} {count} {adminTier}`)
		end)
	end
	if #ids == 0 then
		MenuKit.line(holder, 1, "No pet found")
	end
end

------------------------------------------------------------------------
-- Daily, Codes, Rewards, Settings (liste de Nephos du 15/12, façon « Free Main HUD Kit »)
------------------------------------------------------------------------

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local sec = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, sec)
	end
	return string.format("%d:%02d", m, sec)
end

-- Le cadeau du jour est-il prêt ? Et quel jour (1 à 7) recevra-t-on ?
local function dailyStatus(): (boolean, number)
	local today = Rewards.dayNumber(serverNow())
	local ready = state.lastDailyDay ~= today
	return ready, Rewards.nextDailyIndex(state.dailyStreak, state.lastDailyDay, today)
end

local function giftsClaimed(): { [number]: boolean }
	local claimed = {}
	local value = player:GetAttribute("GiftsClaimed")
	if typeof(value) == "string" then
		for _, piece in string.split(value, ",") do
			local index = tonumber(piece)
			if index then
				claimed[index] = true
			end
		end
	end
	return claimed
end

local function sessionSeconds(): number
	local started = player:GetAttribute("SessionStart")
	if typeof(started) ~= "number" then
		return 0
	end
	return serverNow() - started
end

-- Nombre de cadeaux de temps de jeu prêts à ouvrir.
local function readyGifts(): number
	local claimed = giftsClaimed()
	local elapsed = sessionSeconds()
	local count = 0
	for index, gift in Rewards.GIFTS do
		if not claimed[index] and elapsed >= gift.minutes * 60 then
			count += 1
		end
	end
	return count
end

-- Textes qui changent chaque seconde (comptes à rebours), mis à jour par une boucle.
local dailyTimer: TextLabel? = nil
local giftButtons: { [number]: TextButton } = {}

-- Un cadeau prêt attire l'œil : bord doré.
local function markReady(card: Instance?, ready: boolean)
	local edge = card and card:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color = if ready then C.goldText else Color3.new(1, 1, 1)
		edge.Transparency = if ready then 0 else 0.8
		edge.Thickness = if ready then 3 else 1.5
	end
end

local function refreshTimers()
	if dailyTimer and dailyTimer.Parent then
		if dailyStatus() then
			dailyTimer.Text = "Your gift is ready!"
		else
			local nextDay = (Rewards.dayNumber(serverNow()) + 1) * 86400
			dailyTimer.Text = `Next: {clock(nextDay - serverNow())}`
		end
	end
	local claimed = giftsClaimed()
	local elapsed = sessionSeconds()
	for index, b in giftButtons do
		local gift = Rewards.GIFTS[index]
		if b.Parent and gift then
			local left = gift.minutes * 60 - elapsed
			local ready = left <= 0 and not claimed[index]
			b.Text = if claimed[index] then "Done" elseif ready then "Claim!" else clock(left)
			b.BackgroundColor3 = if ready then C.green else C.off
			markReady(b.Parent, ready)
		end
	end
end

-- Les 7 jours : deux rangées de 4 cases, la 7e (la meilleure) prend deux cases.
local function renderDaily()
	local list = panelLists.daily
	if not list then
		return
	end
	clearList(list)
	local ready, nextIndex = dailyStatus()
	-- Bonus de série (19/12) : semaine 2 = pièces x1.25... jusqu'à x2.
	local streak = if ready
		then (if state.lastDailyDay == Rewards.dayNumber(serverNow()) - 1
			then state.dailyStreak + 1
			else 1)
		else state.dailyStreak
	local chips = MenuKit.chips(list, 1, {
		{ icon = "fire", text = `Streak: {streak} day{if streak > 1 then "s" else ""}` },
		{
			icon = "coinBag",
			text = `Coin gifts x{Format.multiplier(Rewards.streakMultiplier(streak))}`,
			color = C.goldText,
		},
		{ icon = "offline", text = "", color = if ready then C.greenText else nil },
	})
	dailyTimer = chips[3]

	-- Jours déjà pris dans la semaine en cours.
	local claimedUpTo = if ready then nextIndex - 1 else nextIndex
	local gap = MenuKit.GAP
	local height = px(152)
	local holder = create("Frame", {
		Name = "Jours",
		Size = UDim2.new(1, 0, 0, height * 2 + gap),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = list,
	})
	for day, info in Rewards.DAILY do
		local iconName, text = Rewards.describe(info)
		local taken = day <= claimedUpTo
		local today = ready and day == nextIndex
		local last = day == #Rewards.DAILY
		local column, row = (day - 1) % 4, (day - 1) // 4
		local color = if last then C.purple else A.daily.from
		local card = MenuKit.card({
			Position = UDim2.new(column / 4, column * gap / 4, 0, row * (height + gap)),
			Size = UDim2.new(
				if last then 0.5 else 0.25,
				if last then -gap / 2 else -gap * 3 / 4,
				0,
				height
			),
			BackgroundColor3 = if last then C.purple else nil,
			BackgroundTransparency = if last then 0.3 else nil,
			Parent = holder,
		}, if today then C.gold elseif last then C.purple else nil)
		create("Frame", {
			Name = "Halo",
			BackgroundColor3 = if taken then C.green else color,
			Size = UDim2.fromScale(1, 0.7),
			Parent = card,
		}, {
			corner(16),
			create("UIGradient", {
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1)),
				Transparency = NumberSequence.new(0.45, 1),
				Rotation = 90,
			}),
		})
		label({
			Text = `Day {day}`,
			TextColor3 = if today then C.goldText else nil,
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.new(1, -12, 0, px(24)),
			ZIndex = 2,
			Parent = card,
		})
		local side = if today then px(44) else px(68)
		icon(if taken then "accept" else iconName, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, px(24) + 8),
			Size = UDim2.fromOffset(side, side),
			ZIndex = 2,
			Parent = card,
		})
		label({
			Text = if taken then "Taken" else text,
			TextColor3 = if taken then C.greenText else nil,
			Position = UDim2.new(0, 6, 0, px(24) + 8 + side + 3),
			Size = UDim2.new(1, -12, 0, if today then px(20) else px(36)),
			Max = px(17),
			ZIndex = 2,
			Parent = card,
		})
		if today then
			-- Le bouton est dans la case du jour (avant, il était tout en bas de la fenêtre).
			local claim = MenuKit.tileAction(card, {
				Text = "Claim!",
				Position = UDim2.new(0.5, 0, 1, -8),
				Size = UDim2.new(1, -16, 0, px(36)),
			})
			claim.Activated:Connect(function()
				Remotes.ClaimDaily:FireServer()
			end)
		end
	end
	MenuKit.line(
		list,
		3,
		"Every full week: +25% coins, up to x2. Miss a day and you start again from day 1.",
		if TOUCH then 2 else 1
	)
	refreshTimers()
end

local function renderGifts()
	local list = panelLists.gifts
	if not list then
		return
	end
	clearList(list)
	table.clear(giftButtons)
	local picture = px(64)
	local grid =
		MenuKit.grid(list, 1, #Rewards.GIFTS, columns(TILE_WIDTH), MenuKit.tileHeight(picture, 1))
	for index, gift in Rewards.GIFTS do
		local iconName, text = Rewards.describe(gift)
		local hours = gift.minutes / 60
		local when = if gift.minutes >= 60
			then `{Format.multiplier(hours)} hour{if hours > 1 then "s" else ""}`
			else `{gift.minutes} minutes`
		local tile = MenuKit.tile(grid, index, {
			name = text,
			note = `After {when}`,
			icon = iconName,
			color = A.gifts.from:Lerp(A.gifts.to, (index - 1) / #Rewards.GIFTS),
			picture = picture,
		})
		local b = MenuKit.tileAction(tile.card, { BackgroundColor3 = C.off, Text = "" })
		b.Activated:Connect(function()
			Remotes.ClaimGift:FireServer(index)
		end)
		giftButtons[index] = b
	end
	refreshTimers()
end

-- Case où l'on écrit (codes, fenêtre admin).
local function textBox(props: { [string]: any }): TextBox
	local base: { [string]: any } = {
		BackgroundColor3 = Color3.fromRGB(250, 247, 255),
		TextColor3 = C.ink,
		PlaceholderColor3 = Color3.fromRGB(140, 130, 172),
		Font = HudKit.FONT,
		TextScaled = true,
		ClearTextOnFocus = false,
		Text = "",
	}
	for key, value in props do
		base[key] = value
	end
	return create("TextBox", base, {
		corner(14),
		HudKit.border(3),
		HudKit.limit(px(20)),
		create("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
		}),
	})
end

local codeDraft = ""

local function renderCodes()
	local list = panelLists.codes
	if not list then
		return
	end
	clearList(list)
	local height = px(54)
	local card = MenuKit.card({
		Size = UDim2.new(1, 0, 0, height + 28),
		LayoutOrder = 1,
		Parent = list,
	})
	local box = textBox({
		Text = codeDraft,
		PlaceholderText = "Enter a code...",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.new(0.68, -22, 0, height),
		Parent = card,
	})
	box:GetPropertyChangedSignal("Text"):Connect(function()
		codeDraft = string.sub(box.Text, 1, 40)
	end)
	local redeem = MenuKit.action(card, {
		Text = "Redeem",
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.new(0.32, -14, 0, height),
	})
	local function send()
		if box.Text ~= "" then
			Remotes.RedeemCode:FireServer(string.sub(box.Text, 1, 40))
			box.Text = ""
		end
	end
	redeem.Activated:Connect(send)
	box.FocusLost:Connect(function(enter)
		if enter then
			send()
		end
	end)
	MenuKit.item(list, 2, {
		name = "Where to find codes?",
		note = "Join the group and watch for new codes in every update!",
		icon = "gift",
		color = A.codes.to,
		button = 0,
	})
end

local SETTING_ICONS: { [string]: string } = {
	music = "music",
	sfx = "sound",
	otherPets = "pets",
	weather = "zone",
	announcements = "exclaim",
	offers = "cart",
	bestRun = "speed",
}

local function renderSettings()
	local list = panelLists.settings
	if not list then
		return
	end
	clearList(list)
	for index, info in Settings.List do
		local on = Settings.get(player, info.id)
		local description = info.description
		if info.id == "bestRun" and (Animations.RUN or 0) == 0 then
			description ..= " (coming soon)"
		end
		local item = MenuKit.item(list, index, {
			name = info.name,
			note = description,
			icon = SETTING_ICONS[info.id] or "gear",
			color = if on then A.settings.from else A.settings.to,
			button = 0.18,
		})
		local toggle = MenuKit.switch(on, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 0.5, 0),
			Parent = item.card,
		})
		toggle.Activated:Connect(function()
			local value = not Settings.get(player, info.id)
			-- Tout de suite chez le joueur, puis sauvegardé par le serveur.
			player:SetAttribute(`Setting_{info.id}`, value)
			Remotes.SetSetting:FireServer(info.id, value)
			renderSettings()
		end)
	end
end

-- Quêtes (demande de Nephos du 15/12) : 3 quêtes, une barre de progression et Claim.
local function questsReady(): number
	local count = 0
	for _, quest in state.quests do
		if quest.progress >= quest.goal then
			count += 1
		end
	end
	return count
end

local function renderQuests()
	local list = panelLists.quests
	if not list then
		return
	end
	clearList(list)
	MenuKit.chips(list, 0, {
		{ icon = "trophy", text = `Quests done: {state.questsDone}`, color = C.goldText },
		{ icon = "upgrades", text = "Goals get bigger as you go!" },
	})
	-- Sur téléphone, un long titre passe sur deux lignes au lieu de rapetisser.
	local nameHeight = if TOUCH then px(36) else MenuKit.NAME
	for index, questState in state.quests do
		local quest = Quests.get(questState.id)
		if quest then
			local done = questState.progress >= questState.goal
			local _, rewardText = Rewards.describe(quest.reward)
			local bar = px(20)
			local item = MenuKit.item(list, index, {
				name = Quests.describe(quest, questState.goal),
				note = `Reward: {rewardText}`,
				icon = quest.icon,
				color = A.quests.from,
				height = 10 + nameHeight + MenuKit.NOTE + bar + 22,
				glow = if done then C.gold else nil,
			})
			item.name.Size =
				UDim2.new(item.name.Size.X.Scale, item.name.Size.X.Offset, 0, nameHeight)
			local text = item.card:FindFirstChild("Texte")
			if text and text:IsA("TextLabel") then
				text.TextColor3 = C.goldText
				text.Size = UDim2.new(text.Size.X.Scale, text.Size.X.Offset, 0, MenuKit.NOTE)
				text.Position = UDim2.fromOffset(item.left, 10 + nameHeight + 2)
			end
			MenuKit.progress(
				{
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.new(0, item.left, 1, -11),
					Size = UDim2.new(0.73, -item.left - 14, 0, bar),
					Parent = item.card,
				},
				questState.progress / questState.goal,
				if done then C.greenText else A.quests.from,
				if done then C.green else A.quests.to,
				`{Format.number(questState.progress)}/{Format.number(questState.goal)}`
			)
			local claim = MenuKit.action(item.card, {
				Text = if done then "Claim!" else "In progress",
				BackgroundColor3 = if done then C.green else C.off,
			})
			claim.Activated:Connect(function()
				if done then
					Remotes.ClaimQuest:FireServer(index)
				end
			end)
		end
	end
	if #state.quests == 0 then
		MenuKit.empty(
			list,
			1,
			"quests",
			A.quests.from,
			"New quests are coming",
			"Play a little and they will show up here."
		)
	end
end

-- Nombre de récompenses du battle pass prêtes à prendre (pastille du bouton).
local function passReady(): number
	local reached = BattlePass.tierFor(state.passXp)
	local premium = player:GetAttribute(`Pass_{BattlePass.PASS_KEY}`) == true
	local count = 0
	for tier = 1, reached do
		if not table.find(state.passClaimed, BattlePass.key(tier, false)) then
			count += 1
		end
		if premium and not table.find(state.passClaimed, BattlePass.key(tier, true)) then
			count += 1
		end
	end
	return count
end

-- Fenêtre du battle pass : un palier par ligne, gratuit à gauche, Premium à droite.
local function renderBattlePass()
	local list = panelLists.battlepass
	if not list then
		return
	end
	clearList(list)
	local reached = BattlePass.tierFor(state.passXp)
	local premium = player:GetAttribute(`Pass_{BattlePass.PASS_KEY}`) == true
	local pass = Monetization.getPass(BattlePass.PASS_KEY)
	local tiers = #BattlePass.Tiers

	-- En-tête : palier atteint, barre d'XP vers le prochain palier, bouton Premium.
	local into = if reached >= tiers
		then BattlePass.XP_PER_TIER
		else state.passXp - reached * BattlePass.XP_PER_TIER
	local head = MenuKit.item(list, 0, {
		name = `{BattlePass.NAME}: tier {reached}/{tiers}`,
		icon = "trophy",
		color = A.battlepass.from,
		glow = A.battlepass.from,
		button = 0.33,
	})
	head.card.BackgroundColor3 = A.battlepass.to
	head.card.BackgroundTransparency = 0.3
	head.name.Position = UDim2.fromOffset(head.left, 11)
	MenuKit.progress(
		{
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, head.left, 1, -12),
			Size = UDim2.new(0.67, -head.left - 14, 0, px(22)),
			Parent = head.card,
		},
		into / BattlePass.XP_PER_TIER,
		C.goldText,
		Color3.fromRGB(255, 148, 60),
		if reached >= tiers
			then "MAX"
			else `{Format.number(into)}/{Format.number(BattlePass.XP_PER_TIER)} XP`
	)
	local buy = MenuKit.action(head.card, {
		Text = if premium then "Premium" elseif pass then `Premium R$ {pass.price}` else "Premium",
		BackgroundColor3 = if premium then C.on else C.gold,
		Size = UDim2.new(0.31, 0, 0, MenuKit.BUTTON + 6),
	})
	buy.Activated:Connect(function()
		if not premium then
			Remotes.RequestPurchase:FireServer("pass", BattlePass.PASS_KEY)
		end
	end)

	-- Deux colonnes : la place du numéro, puis Free et Premium.
	local number = px(52)
	local gap = 8
	local function place(index: number, height: number): (UDim2, UDim2)
		local position = if index == 1
			then UDim2.fromOffset(number, 0)
			else UDim2.new(0.5, (number + gap) / 2, 0, 0)
		return position, UDim2.new(0.5, -(number + gap) / 2, 0, height)
	end
	local heads = create("Frame", {
		Name = "Colonnes",
		Size = UDim2.new(1, 0, 0, px(26)),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = list,
	})
	for index, text in { "FREE", "PREMIUM" } do
		local position, size = place(index, px(26))
		label({
			Text = text,
			TextColor3 = if index == 2 then C.goldText else C.greenText,
			Position = position,
			Size = size,
			Max = px(18),
			Parent = heads,
		})
	end

	local height = px(66)
	for tier, info in BattlePass.Tiers do
		local open = tier <= reached
		local row = create("Frame", {
			Name = `Palier{tier}`,
			Size = UDim2.new(1, 0, 0, height),
			BackgroundTransparency = 1,
			LayoutOrder = 1 + tier,
			Parent = list,
		})
		local medal = label({
			Text = tostring(tier),
			BackgroundTransparency = 0,
			BackgroundColor3 = if open then A.battlepass.from else C.off,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 2, 0.5, 0),
			Size = UDim2.fromOffset(number - 12, number - 12),
			Max = px(20),
			Parent = row,
		})
		create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = medal })
		HudKit.border(2.5).Parent = medal
		for index, isPremium in { false, true } do
			local reward = if isPremium then info.premium else info.free
			local taken = table.find(state.passClaimed, BattlePass.key(tier, isPremium)) ~= nil
			local locked = not open or (isPremium and not premium)
			local position, size = place(index, height)
			local ready = not taken and not locked
			local cell = MenuKit.card(
				{ Position = position, Size = size, Parent = row },
				if ready then C.green else nil,
				14
			)
			local edge = cell:FindFirstChildOfClass("UIStroke")
			if edge and isPremium and not ready then
				edge.Color = C.goldText
				edge.Transparency = 0.4
				edge.Thickness = 2
			end
			local iconName, text = Rewards.describe(reward)
			local petInfo = if reward.pet then GameData.Pets[reward.pet] else nil
			-- Écran étroit : petites images, pour laisser la place au texte.
			local wide = listWidth >= 560
			local side = if wide then height - 16 else px(42)
			-- Un pet en récompense : le vrai pet en 3D (test du 20/12 : une patte noire).
			if reward.pet and petInfo then
				text = petInfo.name
				petSlot(cell, reward.pet, nil, side, 8)
			else
				MenuKit.slot({
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 8, 0.5, 0),
					Size = UDim2.fromOffset(side, side),
					Parent = cell,
				}, if isPremium then C.gold else A.battlepass.from, iconName)
			end
			local right = if ready then px(if wide then 84 else 62) else px(if wide then 34 else 24)
			label({
				Text = text,
				TextXAlignment = Enum.TextXAlignment.Left,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, side + 16, 0.5, 0),
				Size = UDim2.new(1, -side - 16 - right - 14, 0.72, 0),
				Max = px(17),
				Parent = cell,
			})
			-- À prendre : un bouton. Sinon un petit signe (cadenas ou coche), plus calme.
			if ready then
				local claim = MenuKit.action(cell, {
					Text = "Claim!",
					Position = UDim2.new(1, -8, 0.5, 0),
					Size = UDim2.fromOffset(right, px(40)),
					Max = px(17),
				})
				claim.Activated:Connect(function()
					Remotes.ClaimPassTier:FireServer(tier, isPremium)
				end)
			else
				icon(if taken then "accept" else "lock", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -10, 0.5, 0),
					Size = UDim2.fromOffset(right - 6, right - 6),
					ImageTransparency = if taken then 0 else 0.25,
					Parent = cell,
				})
			end
		end
	end
end

-- Paliers de l'Index prêts à prendre (pastille du bouton).
local function indexReady(): number
	local found = PetIndex.count(state.index)
	local count = 0
	for number, milestone in PetIndex.Milestones do
		if found >= milestone.count and not table.find(state.indexClaimed, number) then
			count += 1
		end
	end
	return count
end

-- Fenêtre de l'Index : combien de pets découverts, les paliers, puis tous les pets par
-- rareté (les pets pas encore trouvés sont des silhouettes noires).
local function renderIndex()
	local list = panelLists.index
	if not list then
		return
	end
	clearList(list)
	local found = PetIndex.count(state.index)
	-- Le pet admin n'est montré qu'aux admins (demande de Nephos du 16/12).
	local isAdmin = player:GetAttribute("IsAdmin") == true
	local bySection: { [string]: { string } } = {}
	local total = 0
	for _, petId in PetIndex.Order do
		if isAdmin or not PetIndex.isAdminPet(petId) then
			total += 1
			local name = PetIndex.sectionOf(petId)
			bySection[name] = bySection[name] or {}
			table.insert(bySection[name], petId)
		end
	end
	MenuKit.chips(list, 0, {
		{ icon = "pets", text = `Discovered {found}/{total}` },
		{
			icon = "luck",
			text = `+{PetIndex.luck(state.index)}% luck forever`,
			color = C.greenText,
		},
	})

	-- Paliers : ceux qu'on peut prendre, puis le prochain (verrouillé).
	local order = 1
	for number, milestone in PetIndex.Milestones do
		local ready = found >= milestone.count
		if table.find(state.indexClaimed, number) then
			continue
		end
		local iconName, text = Rewards.describe(milestone.reward)
		local item = MenuKit.item(list, order, {
			name = `Discover {milestone.count} pets`,
			icon = iconName,
			color = A.index.to,
			glow = if ready then C.gold else nil,
		})
		order += 1
		item.name.Position = UDim2.fromOffset(item.left, 11)
		MenuKit.progress({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, item.left, 1, -12),
			Size = UDim2.new(0.73, -item.left - 14, 0, px(22)),
			Parent = item.card,
		}, found / milestone.count, A.index.from, A.index.to, `Reward: {text}`)
		local claim = MenuKit.action(item.card, {
			Text = if ready then "Claim!" else `{found}/{milestone.count}`,
			BackgroundColor3 = if ready then C.green else C.off,
		})
		claim.Activated:Connect(function()
			if ready then
				Remotes.ClaimIndexReward:FireServer(number)
			end
		end)
		if not ready then
			break
		end
	end

	-- Tous les pets, partie par partie.
	local picture = px(64)
	-- Deux lignes pour les longs noms (« Rainbow Dominus » était minuscule sur une seule).
	local nameHeight = px(34)
	local height = picture + nameHeight + 16
	for rank, name in PetIndex.SECTIONS do
		local ids = bySection[name]
		if not ids then
			continue
		end
		local color = if name == "Bonus" then C.gold else GameData.Rarities[name].color
		local known = 0
		for _, petId in ids do
			if state.index[petId] then
				known += 1
			end
		end
		MenuKit.section(
			list,
			100 + rank * 2,
			if name == "Bonus" then "Bonus (Robux, not needed for rewards)" else name,
			color,
			`{known}/{#ids}`
		)
		local grid =
			MenuKit.grid(list, 101 + rank * 2, #ids, columns(if TOUCH then 104 else 86), height)
		for position, petId in ids do
			local pet = GameData.Pets[petId]
			local has = state.index[petId] == true
			local cell = MenuKit.card({ LayoutOrder = position, Parent = grid }, nil, 13)
			create("Frame", {
				Name = "Halo",
				BackgroundColor3 = if has then petColor(petId) else C.ink,
				Size = UDim2.fromScale(1, 0.85),
				Parent = cell,
			}, {
				corner(13),
				create("UIGradient", {
					Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1)),
					Transparency = NumberSequence.new(if has then 0.2 else 0.5, 1),
					Rotation = 90,
				}),
			})
			local image = create("Frame", {
				Name = "Image",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 8),
				Size = UDim2.fromOffset(picture, picture),
				ZIndex = 2,
				Parent = cell,
			})
			-- Le pet en 3D ; pas encore trouvé : sa silhouette noire (19/12, plus de « ? »).
			-- Sur téléphone, seuls les pets trouvés sont en 3D (test du 19/12 : 128 images 3D
			-- d'un coup, c'est lourd) ; les autres ont un cadenas.
			if has or not TOUCH then
				listPicture(image, petId, nil, has)
			else
				icon("lock", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(0.6, 0.6),
					ImageTransparency = 0.3,
					Parent = image,
				})
			end
			label({
				Text = if has then pet.name else "???",
				TextColor3 = if has then nil else C.soft,
				Position = UDim2.new(0, 4, 1, -nameHeight - 5),
				Size = UDim2.new(1, -8, 0, nameHeight),
				Max = px(14),
				ZIndex = 2,
				Parent = cell,
			})
		end
	end
end

-- Fenêtre des titres (16/12) : une étiquette par titre, avec comment l'avoir et le bouton.
-- Ils se gagnent en jouant, ou viennent avec un Game Pass (choix de Nephos du 16/12).
local function renderTitles()
	local list = panelLists.titles
	if not list then
		return
	end
	clearList(list)
	local isAdmin = player:GetAttribute("IsAdmin") == true
	for index, title in Titles.List do
		if title.admin and not isAdmin then
			continue -- titre admin : invisible pour les autres joueurs
		end
		local owned = Titles.has(title, state.level, state.titles)
		local worn = state.title == title.id
		local card = MenuKit.card({
			Size = UDim2.new(1, 0, 0, px(62)),
			LayoutOrder = index,
			Parent = list,
		}, if worn then C.blue else nil)
		-- L'étiquette, comme au-dessus de la tête.
		local tag = create("Frame", {
			Name = "Etiquette",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.new(0.33, -10, 0, px(40)),
			BackgroundColor3 = C.ink,
			BackgroundTransparency = if owned then 0.25 else 0.55,
			Parent = card,
		}, {
			corner(12),
			create("UIStroke", {
				Color = title.color,
				Transparency = if owned then 0 else 0.55,
				Thickness = 2.5,
			}),
		})
		label({
			Text = title.text,
			TextColor3 = title.color,
			TextTransparency = if owned then 0 else 0.3,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -16, 0.76, 0),
			Max = px(19),
			Parent = tag,
		})
		local pass = if title.pass then Monetization.getPass(title.pass) else nil
		note({
			Text = if worn
				then "Shown above your head"
				elseif owned then "Unlocked"
				else Titles.describe(title, state, pass and pass.name),
			TextColor3 = if owned then C.greenText else nil,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0.33, 14, 0.5, 0),
			Size = UDim2.new(0.4, -20, 0, MenuKit.NOTE * 2 + 2),
			Parent = card,
		})
		local canBuyPass = not owned and pass ~= nil
		local action = MenuKit.action(card, {
			Text = if worn
				then "Wearing"
				elseif owned then "Wear"
				elseif pass then "Get pass"
				else "Locked",
			-- Mêmes couleurs que les skins et les traînées ; « Wearing » n'est pas gris, pour ne
			-- pas le confondre avec « Locked » (contrôle du 20/12).
			BackgroundColor3 = if worn
				then C.on
				elseif owned then C.blue
				elseif canBuyPass then C.green
				else C.off,
		})
		action.Activated:Connect(function()
			if worn then
				return
			elseif owned then
				Remotes.TitleAction:FireServer("equip", title.id)
			elseif pass then
				Remotes.RequestPurchase:FireServer("pass", pass.key)
			end
		end)
	end
end

local function rebirthReady(): boolean
	return Rebirths.isReady(state.rebirths, GameData.getBestWorldIndex(state.worlds), coins())
end

-- Rebirth (carte blanche du 29/12) : recommencer du monde 1, plus fort pour toujours.
local function renderRebirth()
	local list = panelLists.rebirth
	if not list then
		return
	end
	clearList(list)
	RebirthWindow.render(list, {
		count = state.rebirths,
		best = GameData.getBestWorldIndex(state.worlds),
		coins = coins(),
		refresh = function()
			if currentPanel == "rebirth" then
				renderCurrent()
			end
		end,
	})
end

-- Fenêtre « More » : les menus qu'on ouvre moins souvent, pour garder un HUD léger.
local MORE: { { panel: string, icon: string, text: string } } = {
	{ panel = "rebirth", icon = "rebirth", text = "Rebirth" },
	{ panel = "wheel", icon = "wheel", text = "Spin" },
	{ panel = "skins", icon = "gem", text = "Skins" },
	{ panel = "trails", icon = "speed", text = "Trails" },
	{ panel = "titles", icon = "crown", text = "Titles" },
	{ panel = "codes", icon = "codes", text = "Codes" },
	{ panel = "settings", icon = "gear", text = "Settings" },
	{ panel = "admin", icon = "admin", text = "Admin" }, -- admins seulement
}
local openPanel: (name: string?) -> ()

function renderMore()
	local list = panelLists.more
	clearList(list)
	local size, gap = 104, 16
	local perRow = 4
	local shown = 0
	local grid = create("Frame", {
		BackgroundTransparency = 1,
		Parent = list,
	}, {
		create("UIGridLayout", {
			CellSize = UDim2.fromOffset(size, size),
			CellPadding = UDim2.fromOffset(gap, gap),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		create("UIPadding", { PaddingTop = UDim.new(0, 10) }),
	})
	for order, entry in MORE do
		local allowed = true
		if entry.panel == "admin" then
			allowed = player:GetAttribute("IsAdmin") == true
		elseif entry.panel == "wheel" then
			allowed = wheelAllowed()
		end
		if allowed then
			shown += 1
			local tile = HudKit.tile({
				icon = entry.icon,
				text = entry.text,
				color = A[entry.panel].to:Lerp(A[entry.panel].from, 0.35), -- la couleur du menu
				size = size,
				order = order,
				parent = grid,
				onClick = function()
					openPanel(entry.panel)
				end,
			})
			if entry.panel == "wheel" then
				tile.setBadge(state.spins)
			elseif entry.panel == "rebirth" then
				tile.setBadge(if rebirthReady() then 1 else 0)
			end
		end
	end
	local rows = math.ceil(shown / perRow)
	grid.Size = UDim2.new(1, 0, 0, rows * size + (rows - 1) * gap + 20)
end

-- Toutes les fenêtres qui montrent l'état du joueur.
type Window = {
	render: () -> (),
	-- Ce qu'elle montre de l'état : elle n'est redessinée que si ça change (24/12 : avant, la
	-- fenêtre ouverte était refaite en entier à chaque message du serveur, même l'Index et ses
	-- 138 pets en 3D). Vide = l'état n'y change rien.
	shows: { string },
	extra: (() -> any)?, -- autre chose qu'elle montre
	heavy: boolean?, -- beaucoup d'images 3D : vidée quand elle se ferme
}
local WINDOWS: { [string]: Window } = {
	pets = {
		render = renderPets,
		shows = { "pets", "maxEquipped", "upgrades", "rebirths", "worlds" },
		extra = function()
			return player:GetAttribute("Luck")
		end,
		heavy = true,
	},
	index = { render = renderIndex, shows = { "index", "indexClaimed" }, heavy = true },
	fuse = { render = renderFuse, shows = { "pets" }, heavy = true },
	temple = { render = renderTemple, shows = { "pets" }, heavy = true },
	shop = { render = renderShop, shows = { "pendingChests" }, heavy = true },
	skins = {
		render = renderSkins,
		shows = { "skins", "houseSkin", "trails", "trail" },
		heavy = true,
	},
	trails = { render = renderTrails, shows = { "trails", "trail" }, heavy = true },
	casino = {
		render = renderCasino,
		shows = { "upgrades", "decos", "placedDecos" },
		heavy = true,
	},
	battlepass = { render = renderBattlePass, shows = { "passXp", "passClaimed" }, heavy = true },
	upgrades = { render = renderUpgrades, shows = { "upgrades" } },
	quests = { render = renderQuests, shows = { "quests", "questsDone" } },
	titles = {
		render = renderTitles,
		shows = { "level", "titles", "title", "stats", "totalEarned", "index" },
	},
	daily = {
		render = renderDaily,
		shows = { "dailyStreak", "lastDailyDay" },
		extra = function()
			return Rewards.dayNumber(serverNow())
		end,
	},
	gifts = { render = renderGifts, shows = {} }, -- ses boutons changent avec refreshTimers
	wheel = { render = renderWheel, shows = { "spins" } },
	rebirth = {
		render = renderRebirth,
		shows = { "rebirths", "worlds" },
		extra = function()
			-- La barre des pièces avance par petits pas.
			local price = Rebirths.price(state.rebirths)
			return if price > 0 then math.floor(coins() / price * 40) else 0
		end,
	},
	more = { render = renderMore, shows = { "spins", "rebirths" }, extra = rebirthReady },
	donate = { render = renderDonate, shows = { "robuxSpent" } },
	settings = { render = renderSettings, shows = {} },
	-- On y écrit : refaites, les cases perdraient le clavier.
	codes = { render = renderCodes, shows = {} },
	admin = { render = renderAdminPets, shows = {} },
}

-- Une valeur de l'état en texte, pour savoir si elle a changé.
local function summary(value: any): string
	if typeof(value) ~= "table" then
		return tostring(value)
	end
	local pieces = {}
	for key, inner in value do
		table.insert(pieces, `{key}={summary(inner)}`)
	end
	table.sort(pieces)
	return `\{{table.concat(pieces, ",")}}`
end

local drawnContent = "" -- ce que montre la fenêtre ouverte

function renderCurrent(onlyIfChanged: boolean?)
	local window = if currentPanel then WINDOWS[currentPanel] else nil
	if not window then
		return
	end
	local pieces = { summary(if window.extra then window.extra() else nil) }
	for _, field in window.shows do
		table.insert(pieces, summary((state :: any)[field]))
	end
	local content = table.concat(pieces, "|")
	if onlyIfChanged and content == drawnContent then
		return
	end
	drawnContent = content
	keepImages(window.render)
end

-- Appelés quand une fenêtre s'ouvre ou se ferme (nil = plus de fenêtre).
local panelChanged: { (string?) -> () } = {}

function openPanel(name: string?)
	if currentPanel == name then
		name = nil -- recliquer sur le bouton referme la fenêtre
	end
	-- La fenêtre d'avant : on vide sa liste si elle est lourde.
	table.clear(readyImages)
	table.clear(waitingImages)
	local before = if currentPanel then WINDOWS[currentPanel] else nil
	if before and before.heavy and currentPanel then
		clearList(panelLists[currentPanel])
	end
	currentPanel = name
	for panelName, panel in panels do
		panel.Visible = panelName == name
		if panelName == name then
			-- La fenêtre "saute" à l'ouverture.
			local scale = panel:FindFirstChildOfClass("UIScale")
				or create("UIScale", { Parent = panel })
			scale.Scale = 0.6
			TweenService:Create(
				scale,
				TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
		end
	end
	for _, callback in panelChanged do
		callback(name)
	end
	renderCurrent()
end

-- Crée une fenêtre vide avec le style de son menu (voir MenuKit.Accents).
local function makePanel(name: string, title: string)
	local window = MenuKit.window(name, title, screen, function()
		openPanel(nil)
	end)
	panels[name] = window.panel
	panelLists[name] = window.list
	panelHints[name] = window.hint
end

function openWheel()
	if currentPanel ~= "wheel" then
		openPanel("wheel")
	end
end

function openDonate()
	if currentPanel ~= "donate" then
		openPanel("donate")
	end
end

-- Petit texte d'explication sous le titre d'une fenêtre.
local function panelHint(name: string, text: string)
	panelHints[name].Text = text
end

------------------------------------------------------------------------
-- Roue Robux : la roue en 3D (dans un ViewportFrame) et son animation
------------------------------------------------------------------------

-- Un WedgePart est un coin. On vérifie une fois de quel côté il est haut (un rayon sur un
-- coin d'essai, comme Build.cone côté serveur), pour poser les parts de roue à l'endroit.
local function wedgeHighAtBack(): boolean
	local probe = Instance.new("WedgePart")
	probe.Anchored = true
	probe.Size = Vector3.new(4, 4, 4)
	probe.CFrame = CFrame.new(0, 5000, 0)
	probe.Parent = Workspace
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { probe }
	local function top(z: number): number
		local hit = Workspace:Raycast(Vector3.new(0, 5010, z), Vector3.new(0, -20, 0), params)
		return if hit then hit.Position.Y else -math.huge
	end
	local back, front = top(1.5), top(-1.5)
	probe:Destroy()
	return back >= front
end

local WHEEL_GOLD = Color3.fromRGB(255, 215, 60)

-- Point de la roue : angle en degrés depuis le haut, dans le sens des aiguilles d'une montre.
local function wheelPoint(degrees: number, radius: number, depth: number): Vector3
	local a = math.rad(degrees)
	return Vector3.new(math.sin(a) * radius, math.cos(a) * radius, depth)
end

-- Triangle plat (un seul coin) avec l'angle droit en m.
local function wheelTriangle(
	o: Vector3,
	m: Vector3,
	p: Vector3,
	color: Color3,
	parent: Instance,
	highAtBack: boolean
)
	local up = (p - m).Unit
	local back = if highAtBack then (m - o).Unit else (o - m).Unit
	local wedge = Instance.new("WedgePart")
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.CastShadow = false
	wedge.Material = Enum.Material.SmoothPlastic
	wedge.Color = color
	wedge.Size = Vector3.new(0.4, (p - m).Magnitude, (m - o).Magnitude)
	wedge.CFrame = CFrame.fromMatrix((p + o) / 2, up:Cross(back), up)
	wedge.Parent = parent
end

local function buildWheelScene(view: ViewportFrame)
	local model = Instance.new("Model")
	model.Name = "Roue"
	local function piece(props: { [string]: any }): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		for key, value in props do
			(p :: any)[key] = value
		end
		p.Parent = model
		return p
	end
	-- Cylindre couché face à la caméra.
	local flat = CFrame.Angles(0, math.rad(90), 0)
	piece({
		Name = "Moyeu",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 1.5, 1.5),
		CFrame = CFrame.new(0, 0, 0.32) * flat,
		Color = WHEEL_GOLD,
	})
	piece({
		Name = "Bord",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, WHEEL_RADIUS * 2 + 1, WHEEL_RADIUS * 2 + 1),
		CFrame = CFrame.new(0, 0, -0.3) * flat,
		Color = C.ink,
	})
	local highAtBack = wedgeHighAtBack()
	local count = #LuckyWheel.Segments
	local step = 360 / count
	local cuts = 3 -- chaque case en 3 morceaux : la roue paraît ronde
	for index, segment in LuckyWheel.Segments do
		local center = (index - 1) * step
		for cut = 0, cuts - 1 do
			local a1 = center - step / 2 + cut * step / cuts
			local p1 = wheelPoint(a1, WHEEL_RADIUS, 0)
			local p2 = wheelPoint(a1 + step / cuts, WHEEL_RADIUS, 0)
			local m = (p1 + p2) / 2
			wheelTriangle(Vector3.zero, m, p1, segment.color, model, highAtBack)
			wheelTriangle(Vector3.zero, m, p2, segment.color, model, highAtBack)
		end
		-- Séparation blanche entre deux cases.
		piece({
			Size = Vector3.new(0.14, WHEEL_RADIUS, 0.06),
			CFrame = CFrame.Angles(0, 0, -math.rad(center - step / 2))
				* CFrame.new(0, WHEEL_RADIUS / 2, 0.24),
			Color = Color3.new(1, 1, 1),
		})
	end
	for k = 0, 15 do
		piece({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.42,
			CFrame = CFrame.new(wheelPoint(k * 22.5, WHEEL_RADIUS + 0.2, 0.25)),
			Color = if k % 2 == 0 then WHEEL_GOLD else Color3.new(1, 1, 1),
			Material = Enum.Material.Neon,
		})
	end
	model.Parent = view
end

-- Place la roue et ses icônes selon wheelAngle.
-- C'est la caméra qui se penche, pas la roue : un ViewportFrame ne se redessine à coup sûr que
-- si sa caméra change (24/12, Nephos : « y a que les images qui tournent et pas la roue »).
local function placeWheel()
	if wheelCamera then
		wheelCamera.CFrame = CFrame.lookAt(
			Vector3.new(0, 0, WHEEL_HALF_VIEW / math.tan(math.rad(WHEEL_FOV / 2))),
			Vector3.zero
		) * CFrame.Angles(0, 0, math.rad(wheelAngle))
	end
	local step = 360 / #LuckyWheel.Segments
	for index, image in wheelIcons do
		local angle = (index - 1) * step + wheelAngle
		local a = math.rad(angle)
		image.Position =
			UDim2.new(0.5, math.sin(a) * WHEEL_ICON_RADIUS, 0.5, -math.cos(a) * WHEEL_ICON_RADIUS)
		image.Rotation = angle
	end
end

-- Fait tourner la roue (au moins 5 tours) pour s'arrêter sur la case "index", sous la flèche.
local function spinWheelTo(index: number, onDone: () -> ())
	local step = 360 / #LuckyWheel.Segments
	local start = wheelAngle % 360
	local target = (-(index - 1) * step + wheelRandom:NextNumber(-0.35, 0.35) * step) % 360
	local finish = start + 360 * 5 + (target - start) % 360
	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local t = math.min(1, (os.clock() - began) / LuckyWheel.SPIN_TIME)
		wheelAngle = start + (finish - start) * (1 - (1 - t) ^ 4)
		placeWheel()
		if t >= 1 then
			if connection then
				connection:Disconnect()
			end
			wheelAngle = finish % 360
			onDone()
		end
	end)
end

local function buildWheelPanel()
	makePanel("wheel", "Lucky Wheel")
	panelHint("wheel", "Spin for rare rewards! All the odds are below.")
	-- Test Studio du 15/12 : sur un écran de 1350 x 662, la roue était coupée et SPIN! caché.
	-- Les boutons sont donc à côté de la roue (plus en dessous) : tout tient sans faire défiler,
	-- même sur téléphone.
	local list = panelLists.wheel
	wheelLockedLabel = label({
		Text = "The Lucky Wheel is not available in your country.",
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 60),
		LayoutOrder = 0,
		Visible = false,
		Parent = list,
	})
	local holder = MenuKit.card({
		Size = UDim2.new(1, 0, 0, WHEEL_PIXELS + 28),
		LayoutOrder = 1,
		Parent = list,
	})
	-- Lumière derrière la roue.
	create("Frame", {
		Name = "Halo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.3, 0, 0.5, 4),
		Size = UDim2.fromOffset(WHEEL_PIXELS + 14, WHEEL_PIXELS + 14),
		BackgroundColor3 = A.wheel.from,
		Parent = holder,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1)),
			Transparency = NumberSequence.new(0.35, 0.8),
			Rotation = 90,
		}),
	})
	local view = create("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.3, 0, 0, 18),
		Size = UDim2.fromOffset(WHEEL_PIXELS, WHEEL_PIXELS),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(170, 170, 170),
		LightColor = Color3.fromRGB(90, 90, 90),
		LightDirection = Vector3.new(0, 0, -1), -- bien en face : la lumière ne tourne pas
		Parent = holder,
	})
	local camera = Instance.new("Camera")
	camera.FieldOfView = WHEEL_FOV
	camera.Parent = view
	wheelCamera = camera
	view.CurrentCamera = camera
	buildWheelScene(view)
	-- Les icônes sont devant la roue, dans leur propre cadre (pas dans son ViewportFrame : ce
	-- sont aussi des images 3D).
	local front = create("Frame", {
		AnchorPoint = view.AnchorPoint,
		Position = view.Position,
		Size = view.Size,
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = holder,
	})
	for index, segment in LuckyWheel.Segments do
		wheelIcons[index] = icon(segment.icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(44, 44),
			ZIndex = 3,
			Parent = front,
		})
	end
	-- Flèche fixe en haut.
	-- (Un carré rouge tourné, la pointe en bas : plus de symbole « ▼ ».)
	create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		-- Assez bas pour que la pointe du haut ne soit pas coupée par le bord de la liste.
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(22, 22),
		Rotation = 45,
		BackgroundColor3 = C.red,
		ZIndex = 4,
		Parent = front,
	}, {
		create("UICorner", { CornerRadius = UDim.new(0, 4) }),
		create("UIStroke", { Color = C.ink, Thickness = 3 }),
	})
	placeWheel()

	-- Boutons à droite de la roue : SPIN!, tours restants, achats.
	local controls = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.new(0.38, 0, 0, 240),
		BackgroundTransparency = 1,
		Parent = holder,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
	local spinRow = create("Frame", {
		Size = UDim2.new(1, 0, 0, 108),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = controls,
	})
	local spinButton = button({
		Text = "SPIN!",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(1, 0, 0, 66),
		Max = px(34),
		Parent = spinRow,
	})
	wheelSpinButton = spinButton
	wheelSpinsLabel = label({
		Text = "",
		TextColor3 = C.goldText,
		Size = UDim2.new(1, 0, 0, 28),
		Position = UDim2.fromOffset(0, 74),
		Parent = spinRow,
	})
	spinButton.Activated:Connect(function()
		if wheelBusy then
			return
		end
		if state.spins <= 0 then
			Toast.show("No spins left: get more with the buttons below!")
			return
		end
		wheelBusy = true
		renderWheel()
		Remotes.Spin:FireServer()
		-- Si le serveur refuse (pas de réponse), on débloque le bouton.
		task.delay(3, function()
			if wheelBusy and not spinButton:GetAttribute("Spinning") then
				wheelBusy = false
				renderWheel()
			end
		end)
	end)

	local buyRow = create("Frame", {
		Size = UDim2.new(1, 0, 0, 112),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = controls,
	})
	for index, key in { "spin1", "spin5" } do
		local product = Monetization.getProduct(key)
		if product then
			local buy = button({
				Text = `{if key == "spin5" then "5 Spins" else "1 Spin"}  ·  R$ {product.price}`,
				BackgroundColor3 = if key == "spin5" then C.gold else C.pink,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.new(1, 0, 0, 50),
				Position = UDim2.new(0.5, 0, 0, (index - 1) * 60),
				Parent = buyRow,
			})
			buy.Activated:Connect(function()
				Remotes.RequestPurchase:FireServer("product", key)
			end)
		end
	end

	local oddsTitle = MenuKit.section(list, 4, "Rewards and odds", A.wheel.from)
	wheelParts = { holder, oddsTitle }
	-- Les cases de la plus fréquente à la plus rare.
	local sorted = table.clone(LuckyWheel.Segments)
	table.sort(sorted, function(a: LuckyWheel.Segment, b: LuckyWheel.Segment): boolean
		return a.weight > b.weight
	end)
	local side = px(40)
	for index, segment in sorted do
		local line = MenuKit.card({
			Size = UDim2.new(1, 0, 0, px(56)),
			LayoutOrder = 4 + index,
			Parent = list,
		})
		MenuKit.slot({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(side, side),
			Parent = line,
		}, segment.color, segment.icon)
		local detail = segment.detail
		if segment.id == "luckyCat" or segment.id == "jackpot" then
			local petId = if segment.id == "jackpot"
				then LuckyWheel.JACKPOT_PET
				else LuckyWheel.LUCKY_PET
			detail ..= `, +{GameData.Pets[petId].luck}% luck`
		end
		label({
			Text = segment.name,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(side + 20, 6),
			Size = UDim2.new(0.8, -side - 28, 0, MenuKit.NAME),
			Max = px(19),
			Parent = line,
		})
		note({
			Text = detail,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(side + 20, 7 + MenuKit.NAME),
			Size = UDim2.new(0.8, -side - 28, 0, MenuKit.NOTE),
			Parent = line,
		})
		label({
			Text = LuckyWheel.percent(segment),
			TextColor3 = C.goldText,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.new(0.2, -14, 0, px(28)),
			Max = px(22),
			Parent = line,
		})
		table.insert(wheelParts, line)
	end

	-- Le serveur a tiré la case : la roue tourne jusqu'à elle, puis on montre le gain.
	Remotes.SpinResult.OnClientEvent:Connect(function(index: any, text: any, petId: any)
		if typeof(index) ~= "number" or not LuckyWheel.Segments[index] then
			return
		end
		openWheel()
		wheelBusy = true
		spinButton:SetAttribute("Spinning", true)
		renderWheel()
		spinWheelTo(index, function()
			spinButton:SetAttribute("Spinning", false)
			wheelBusy = false
			renderWheel()
			local segment = LuckyWheel.Segments[index]
			local title = if typeof(petId) == "string" then "New pet!" else "You won!"
			showPopup(
				"Lucky Wheel",
				title,
				if typeof(text) == "string" then text else segment.name,
				segment.color,
				{ pet = if typeof(petId) == "string" then petId else nil, icon = segment.icon }
			)
			AmbientController.burst(segment.color)
		end)
	end)
	renderWheel()
end

------------------------------------------------------------------------
-- Fenêtres admin et dons
------------------------------------------------------------------------

local function buildDonatePanel()
	makePanel("donate", "Donations")
	panelHint("donate", "Thank you! Join the Top Donators board.")
end

-- Les boutons d'une grille ont tous la même largeur et remplissent la ligne.
local function fitAdminGrids()
	for _, entry in adminGrids do
		local gap = entry.layout.CellPadding.X.Offset
		local count = math.max(1, math.floor((listWidth + gap) / (entry.width + gap)))
		entry.layout.CellSize =
			UDim2.new(1 / count, -math.ceil(gap * (count - 1) / count) - 1, 0, 44)
	end
end

local function buildAdminPanel()
	makePanel("admin", "Admin")
	panelHint("admin", "Same as the ! commands in the chat.")
	local list = panelLists.admin
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local function rowFrame(height: number): Frame
		return create("Frame", {
			Size = UDim2.new(1, 0, 0, height),
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(),
			Parent = list,
		})
	end
	local function title(text: string)
		MenuKit.section(list, nextOrder(), text, A.admin.from)
	end
	-- Boutons d'au moins `cellWidth`, qui remplissent toute la ligne (fitAdminGrids).
	local function grid(cellWidth: number): Frame
		local layout = create("UIGridLayout", {
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
		table.insert(adminGrids, { layout = layout, width = cellWidth })
		return create("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(),
			Parent = list,
		}, { layout })
	end
	local function commandButton(
		parent: Instance,
		text: string,
		color: Color3,
		command: () -> string,
		layout: number?
	): TextButton
		local b = button({
			Text = text,
			BackgroundColor3 = color,
			LayoutOrder = layout or 0,
			-- Même taille de texte pour tous (capture du 15/12 : « Town » petit, « VIP » énorme).
			Max = 17,
			Parent = parent,
		})
		b.Activated:Connect(function()
			adminSend(command())
		end)
		return b
	end

	-- Joueur visé.
	local targetRow = rowFrame(48)
	label({
		Text = "Player:",
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(0.24, 0, 0.8, 0),
		Position = UDim2.new(0, 0, 0.1, 0),
		Parent = targetRow,
	})
	adminTarget = textBox({
		Text = "me",
		PlaceholderText = "me / all / name",
		Size = UDim2.new(0.74, 0, 1, 0),
		Position = UDim2.new(0.26, 0, 0, 0),
		Parent = targetRow,
	})

	-- Pièces.
	local coinsRow = rowFrame(48)
	local amountBox = textBox({
		Text = "1000000",
		PlaceholderText = "amount",
		Size = UDim2.new(0.48, 0, 1, 0),
		Parent = coinsRow,
	})
	local giveCoins = commandButton(coinsRow, "Give coins", C.gold, function()
		local amount = (string.gsub(amountBox.Text, "[^%d]", ""))
		return `!coins {adminTargetName()} {if amount == "" then "0" else amount}`
	end)
	giveCoins.Size = UDim2.new(0.5, 0, 1, 0)
	giveCoins.Position = UDim2.new(0.5, 0, 0, 0)

	-- Cadeaux rapides.
	title("Quick gifts")
	local quick = grid(150)
	commandButton(quick, "5 spins", Color3.fromRGB(255, 120, 200), function()
		return `!spins {adminTargetName()} 5`
	end, 1)
	commandButton(quick, "All skins", Color3.fromRGB(170, 130, 255), function()
		return `!skins {adminTargetName()}`
	end, 2)
	commandButton(quick, "All passes", Color3.fromRGB(90, 200, 120), function()
		return `!pass {adminTargetName()} all`
	end, 3)
	commandButton(quick, "All decos", Color3.fromRGB(255, 150, 90), function()
		return `!deco {adminTargetName()} all`
	end, 4)
	-- Déco réservée aux admins (19/12) : seulement ici.
	commandButton(quick, "Brilliant Move", Color3.fromRGB(30, 185, 170), function()
		return `!deco {adminTargetName()} coupe`
	end, 5)

	-- Temple de Midas : l'ouvrir sans coffre Galaxy (pour tester).
	commandButton(quick, "Open temple", Color3.fromRGB(255, 180, 30), function()
		return `!temple {adminTargetName()}`
	end, 6)

	-- Coffre Blunder « ?? » (20/12) : réservé aux admins, il arrive au-dessus de la tête.
	commandButton(quick, "Blunder chest ??", Color3.fromRGB(230, 55, 50), function()
		return `!blunder {adminTargetName()}`
	end, 7)
	commandButton(quick, "Huge Blunder ??", Color3.fromRGB(180, 30, 40), function()
		return `!blunder {adminTargetName()} huge`
	end, 8)

	-- Niveau (19/12 : « les admins doivent pouvoir se give des levels »).
	title("Level")
	local levelRow = rowFrame(48)
	local levelBox = textBox({
		Text = "30",
		PlaceholderText = "level (1-500)",
		Size = UDim2.new(0.48, 0, 1, 0),
		Parent = levelRow,
	})
	local setLevel = commandButton(levelRow, "Set level", Color3.fromRGB(120, 200, 255), function()
		local level = (string.gsub(levelBox.Text, "[^%d]", ""))
		return `!level {adminTargetName()} {if level == "" then "1" else level}`
	end)
	setLevel.Size = UDim2.new(0.5, 0, 1, 0)
	setLevel.Position = UDim2.new(0.5, 0, 0, 0)

	-- Téléportation.
	title("Teleport")
	local teleport = grid(62)
	commandButton(teleport, "Town", Color3.fromRGB(120, 100, 200), function()
		return `!tp town {adminTargetName()}`
	end, 0)
	commandButton(teleport, "VIP", Color3.fromRGB(255, 110, 200), function()
		return `!tp vip {adminTargetName()}`
	end, 1)
	for index = 1, GameData.WORLD_COUNT do
		commandButton(teleport, tostring(index), Color3.fromRGB(70, 150, 255), function()
			return `!tp {index} {adminTargetName()}`
		end, 1 + index)
	end

	-- Game Pass.
	title("Give a Game Pass")
	local passes = grid(150)
	for index, pass in Monetization.GamePasses do
		commandButton(passes, pass.name, Color3.fromRGB(90, 200, 120), function()
			return `!pass {adminTargetName()} {pass.key}`
		end, index)
	end

	-- Pets : recherche, nombre et niveau de fusion.
	title("Give pets")
	local petRow = rowFrame(48)
	local search = textBox({
		PlaceholderText = "Search a pet...",
		Size = UDim2.new(0.44, 0, 1, 0),
		Parent = petRow,
	})
	adminSearch = search
	adminCount = textBox({
		Text = "1",
		PlaceholderText = "count",
		Size = UDim2.new(0.16, 0, 1, 0),
		Position = UDim2.new(0.46, 0, 0, 0),
		Parent = petRow,
	})
	local tierButton = button({
		Text = "Normal",
		BackgroundColor3 = C.gold,
		Size = UDim2.new(0.36, 0, 1, 0),
		Position = UDim2.new(0.64, 0, 0, 0),
		Parent = petRow,
	})
	tierButton.Activated:Connect(function()
		adminTier = (adminTier + 1) % (GameData.MAX_TIER + 1)
		tierButton.Text = tierName(adminTier)
		renderAdminPets()
	end)
	search:GetPropertyChangedSignal("Text"):Connect(renderAdminPets)
	adminPetList = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Parent = list,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

------------------------------------------------------------------------
-- Construction de l'écran
------------------------------------------------------------------------

local function build()
	screen = create("ScreenGui", {
		Name = "JeuUI",
		ResetOnSpawn = false,
		DisplayOrder = 5, -- les fenêtres passent devant le HUD
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})

	-- Les fenêtres sont dessinées pour un écran de 1280 x 720, et réduites sur les petits
	-- écrans (mêmes règles que le HUD).
	local uiScale = create("UIScale", { Scale = HudKit.scaleFor(1.2), Parent = screen })
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			uiScale.Scale = HudKit.scaleFor(1.2)
		end)
	end

	-- Comptes à rebours des fenêtres ouvertes (Daily, Rewards).
	task.spawn(function()
		while true do
			refreshTimers()
			task.wait(1)
		end
	end)
	player:GetAttributeChangedSignal("GiftsClaimed"):Connect(function()
		if currentPanel == "gifts" then
			refreshTimers()
		end
	end)

	makePanel("pets", "My Pets")
	panelHint("pets", "Equip your best pets to get more luck.")
	makePanel("upgrades", "Upgrades")
	panelHint("upgrades", "Get faster and earn more from every chest.")
	makePanel("shop", "Shop")
	panelHint("shop", "Packs, passes, Dominus eggs and more!")
	buildShopTabs(panels.shop, panelLists.shop)
	makePanel("fuse", "Fusion Machine")
	panelHint("fuse", "Fuse 10 identical pets into 1 better pet!")
	makePanel("temple", "Midas Temple")
	panelHint("temple", "20 Soulbound pets = 100% Midas Cursed pet!")
	makePanel("daily", "Daily Gifts")
	panelHint("daily", "A free gift every day. Day 7 is the best!")
	makePanel("gifts", "Playtime Rewards")
	panelHint("gifts", "Free gifts while you play, every time you join!")
	makePanel("codes", "Codes")
	panelHint("codes", "Type a code to get a free reward.")
	makePanel("quests", "Quests")
	panelHint("quests", "A new quest comes after each one you finish!")
	makePanel("battlepass", "Battle Pass")
	panelHint("battlepass", "Earn XP by playing. Premium gets the Royal Lion!")
	makePanel("settings", "Settings")
	panelHint("settings", "Turn effects on or off. Your choices are saved.")
	makePanel("index", "Pet Index")
	panelHint("index", "Every new pet gives +1% luck forever!")
	makePanel("titles", "Titles")
	panelHint("titles", "Pick the title shown above your head.")
	makePanel("casino", "My Base")
	panelHint("casino", "Decorations at your base give more coins!")
	makePanel("trails", "Trail Shop")
	panelHint("trails", "A trail follows you everywhere. Half for coins!")
	makePanel("skins", "Skins & Trails")
	panelHint("skins", "Change your base and get a cool trail!")
	makePanel("rebirth", "Rebirth")
	panelHint("rebirth", "Start again from world 1, stronger forever!")
	makePanel("more", "More")
	panelHint("more", "All the other menus")
	buildWheelPanel()
	buildDonatePanel()
	buildAdminPanel()

	-- Taille des fenêtres (19/12, « corriger toute l'UI ») : le HUD est réduit par le
	-- UIScale sur les petits écrans, et une taille « en part de l'écran » était réduite UNE
	-- 2e FOIS. Sur téléphone, les fenêtres ne prenaient qu'un tiers de l'écran et leur liste
	-- était coupée (Index, quêtes...). On calcule leur taille dans l'espace du HUD.
	local function fitPanels()
		local scale = math.max(uiScale.Scale, 0.01)
		local canvas = screen.AbsoluteSize / scale
		local touch = UserInputService.TouchEnabled
		-- Entre les deux blocs du HUD (240 de large, plus les marges), sans jamais les toucher.
		local width = math.min(canvas.X * (if touch then 0.62 else 0.55), canvas.X - 540)
		local height = canvas.Y - (if touch then 44 else PANEL_TOP + 20)
		-- Fenêtres avec peu de contenu : moins hautes (contrôle du 20/12, Codes presque vide).
		local top = panelLists.more.Position.Y.Offset -- hauteur du bandeau
		local compact: { [string]: number } = {
			codes = top + (if touch then 240 else 206),
			daily = top + (if touch then 520 else 430),
			settings = top + #Settings.List * (MenuKit.ITEM + MenuKit.GAP) + 18,
			quests = top + 420,
			donate = top + (if touch then 380 else 340),
			more = top + 272, -- 2 rangées de 4
		}
		local narrow: { [string]: number } = { more = 536 }
		for name, panel in panels do
			panel.Size = UDim2.fromOffset(
				math.min(width, narrow[name] or width),
				math.min(height, compact[name] or height)
			)
			-- Sur PC, sous la barre des mondes. Sur téléphone, tout en haut : le haut du HUD est
			-- caché quand une fenêtre est ouverte.
			panel.Position = UDim2.new(0.5, 0, 0, if touch then 24 else PANEL_TOP)
		end
		-- Largeur des listes (sans les marges ni la barre de défilement), pour les grilles.
		local before = listWidth
		listWidth = math.clamp(width, 320, 720) - 38
		fitAdminGrids()
		if before ~= listWidth and currentPanel then
			renderCurrent()
		end
	end
	fitPanels()
	RunService.Heartbeat:Connect(drawWaitingImages)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(fitPanels)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanels)

	player.AttributeChanged:Connect(function(name)
		if
			string.sub(name, 1, 5) == "Pass_"
			or name == "IsAdmin"
			or name == "RandomItemsRestricted"
		then
			if currentPanel == "wheel" then
				renderWheel()
			elseif currentPanel == "more" then
				renderMore()
			elseif currentPanel == "battlepass" then
				renderBattlePass()
			end
		end
	end)

	-- Les boutons d'achat changent de couleur selon l'argent.
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		local current = coins()
		for _, entry in priceButtons do
			entry.button.BackgroundColor3 = if current >= entry.price then C.green else C.off
		end
	end)
	-- La boutique se met à jour quand un pass est acheté.
	player.AttributeChanged:Connect(function(name)
		if
			currentPanel == "shop"
			and (string.sub(name, 1, 5) == "Pass_" or name == "RandomItemsRestricted")
		then
			renderShop()
		elseif currentPanel == "skins" and name == "IsAdmin" then
			renderSkins()
		elseif currentPanel == "trails" and name == "IsAdmin" then
			renderTrails()
		elseif (currentPanel == "index" or currentPanel == "titles") and name == "IsAdmin" then
			renderCurrent()
		end
	end)
end

-- Met à jour les barrières pour CE joueur : une barrière ouverte devient traversable
-- (seulement chez ce joueur ; le serveur vérifie aussi, voir GateSystem).
-- Le cadenas d'une barrière. Il gonfle puis disparaît quand le joueur, juste devant, vient
-- d'ouvrir le monde ; sinon (arrivée dans le jeu), il se cache d'un coup.
local lockShown: { [Instance]: boolean } = {}
local function showLock(gate: Instance, shown: boolean)
	local lock = gate:FindFirstChild("Verrou")
	if not lock or not lock:IsA("Model") or lockShown[gate] == shown then
		return
	end
	lockShown[gate] = shown
	local camera = Workspace.CurrentCamera
	local isClose = camera ~= nil
		and (lock:GetPivot().Position - camera.CFrame.Position).Magnitude < 90
	local function fade(value: number)
		for _, part in lock:GetDescendants() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = value
			end
		end
	end
	if shown or not isClose then
		fade(if shown then 0 else 1)
		return
	end
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < 0.45 do
			local t = (os.clock() - start) / 0.45
			lock:ScaleTo(1 + 0.25 * math.sin(math.min(1, t * 1.6) * math.pi / 2))
			fade(math.clamp((t - 0.35) / 0.65, 0, 1))
			task.wait()
		end
		fade(1)
		lock:ScaleTo(1)
	end)
end

local function refreshGates()
	local folder = Workspace:FindFirstChild("Barrieres")
	if not folder then
		return
	end
	local vip = player:GetAttribute("Pass_vipWorld") == true
	for _, gate in folder:GetChildren() do
		local worldId = gate:GetAttribute("World")
		local world = typeof(worldId) == "string" and GameData.getWorld(worldId)
		local wall = gate:FindFirstChild("Mur")
		if world and wall and wall:IsA("BasePart") then
			local unlocked = if world.vip
				then vip
				else (world.unlockPrice <= 0 or state.worlds[world.id] == true)
			wall.CanCollide = not unlocked
			showLock(gate, not unlocked)
			wall.Transparency = if unlocked then 0.85 else 0.1
			local panel = wall:FindFirstChild("Panneau")
			local status = panel and panel:FindFirstChild("Etat")
			if status and status:IsA("TextLabel") then
				status.Text = if unlocked
					then "Open"
					elseif world.vip then "VIP"
					else `{Format.number(world.unlockPrice)} coins`
			end
			local prompt = gate:FindFirstChild("Debloquer", true)
			if prompt and prompt:IsA("ProximityPrompt") then
				prompt.Enabled = not unlocked
			end
		end
	end
end

-- Une fenêtre est-elle ouverte ? (la barre d'objets se cache pour ne pas couvrir ses boutons)
function UIController.isPanelOpen(): boolean
	return currentPanel ~= nil
end

-- Boutons du HUD : ouvre la fenêtre, ou la referme si elle est déjà ouverte.
function UIController.togglePanel(name: string)
	openPanel(name)
end

-- Appelle `callback` quand une fenêtre s'ouvre ou se ferme (nil = plus de fenêtre).
function UIController.onPanelChanged(callback: (string?) -> ())
	table.insert(panelChanged, callback)
end

-- Appelle `callback` à chaque nouvel état envoyé par le serveur (pets, mondes, niveau...).
function UIController.onStateChanged(callback: () -> ())
	table.insert(stateChanged, callback)
end

function UIController.getState(): Types.ClientState
	return state
end

-- Le premier état du serveur est-il arrivé ?
function UIController.isSynced(): boolean
	return synced
end

-- Ce qui attend le joueur derrière chaque bouton (pastilles rouges du HUD).
function UIController.getReady(): { [string]: number }
	if not synced then
		return {
			daily = 0,
			gifts = 0,
			index = 0,
			quests = 0,
			battlepass = 0,
			spins = 0,
			rebirth = 0,
		}
	end
	return {
		daily = if dailyStatus() then 1 else 0,
		gifts = readyGifts(),
		index = indexReady(),
		quests = questsReady(),
		battlepass = passReady(),
		spins = if wheelAllowed() then state.spins else 0,
		rebirth = if rebirthReady() then 1 else 0,
	}
end

-- Prévient une fois quand le prochain Rebirth devient possible (pas à l'arrivée dans le jeu :
-- la pastille rouge du bouton More suffit).
local rebirthTold: number? = nil
local function tellRebirth(first: boolean)
	if rebirthReady() then
		if not first and rebirthTold ~= state.rebirths then
			Toast.show("You can Rebirth! Open More, then Rebirth.")
		end
		rebirthTold = state.rebirths
	end
end

function UIController.init()
	local gateState = ""
	Remotes.StateUpdated.OnClientEvent:Connect(function(newState: Types.ClientState)
		-- Des tours de roue achetés : on ouvre la roue. (Pas pour un cadeau, de niveau par
		-- exemple : elle s'ouvrait toute seule en pleine course avec un coffre.)
		local boughtSpins = synced
			and newState.spins > state.spins
			and (newState.robuxSpent > state.robuxSpent or currentPanel == "shop")
		local first = not synced
		state = newState
		synced = true
		tellRebirth(first)
		renderCurrent(true)
		local worlds = summary(state.worlds)
		if worlds ~= gateState then
			gateState = worlds
			refreshGates()
		end
		for _, callback in stateChanged do
			callback()
		end
		if boughtSpins and screen then
			openWheel()
		end
	end)
	Remotes.Notify.OnClientEvent:Connect(function(message: string)
		if typeof(message) == "string" then
			Toast.show(message)
		end
	end)
	Remotes.Reborn.OnClientEvent:Connect(function(who: Player, count: number)
		if who ~= player or not screen then
			return
		end
		if currentPanel then
			openPanel(nil)
		end
		showPopup(
			`Rebirth {count}`,
			"You are reborn!",
			`Coins x{Format.multiplier(Rebirths.coinMultiplier(count))}\nLuck +{Rebirths.luck(count)}%`,
			A.rebirth.from,
			{ icon = "rebirth" }
		)
		AmbientController.burst(A.rebirth.from)
	end)
	Remotes.RewardGiven.OnClientEvent:Connect(function(reward: Types.Reward)
		if screen then
			-- Les œufs ont leur propre animation (HatchController).
			if not reward.egg then
				showReward(reward)
			end
			local color = if reward.pet
				then petColor(reward.pet, reward.tier)
				else Color3.fromRGB(255, 210, 70)
			AmbientController.burst(color)
		end
	end)
end

function UIController.start()
	build()
	Remotes.RequestSync:FireServer()
	player:GetAttributeChangedSignal("Pass_vipWorld"):Connect(refreshGates)
	-- Les bâtiments de la place ouvrent une fenêtre (Boutique, Bonus, Mes pets).
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local panelName = prompt:GetAttribute("OpenPanel")
		if typeof(panelName) == "string" and panels[panelName] and currentPanel ~= panelName then
			openPanel(panelName)
		end
	end)
	-- Les barrières peuvent arriver un peu après (chargement du monde).
	task.spawn(function()
		local folder = Workspace:WaitForChild("Barrieres", 30)
		if folder then
			folder.ChildAdded:Connect(function()
				task.defer(refreshGates)
			end)
			-- Et de temps en temps, au cas où un morceau de barrière arrive en retard.
			while true do
				refreshGates()
				task.wait(10)
			end
		end
	end)
end

return UIController
