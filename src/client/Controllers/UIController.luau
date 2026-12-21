--!strict
-- Toute l'interface du joueur, construite par le code (aucune image) :
--   - en haut : pièces, revenu par seconde, zone actuelle, coffre porté
--   - à gauche : boutons Pets / Améliorations qui ouvrent des fenêtres
--   - au centre : animation de récompense quand un coffre est ouvert
--   - en bas : petits messages du serveur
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
local Icons = require(Shared:WaitForChild("Icons"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local Trails = require(Shared:WaitForChild("Trails"))
local LuckyWheel = require(Shared:WaitForChild("LuckyWheel"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local Settings = require(Shared:WaitForChild("Settings"))
local Animations = require(Shared:WaitForChild("Animations"))
local Quests = require(Shared:WaitForChild("Quests"))
local Levels = require(Shared:WaitForChild("Levels"))
local BattlePass = require(Shared:WaitForChild("BattlePass"))
local PetIndex = require(Shared:WaitForChild("PetIndex"))
local LuckyHour = require(Shared:WaitForChild("LuckyHour"))
local Titles = require(Shared:WaitForChild("Titles"))

local AmbientController = require(script.Parent:WaitForChild("AmbientController"))
local PetFollowController = require(script.Parent:WaitForChild("PetFollowController"))

local player = Players.LocalPlayer

local UIController = {}

-- Couleurs de l'interface : vives et joyeuses, avec un contour sombre partout (style cartoon).
local DARK = Color3.fromRGB(45, 30, 70) -- contours
local PANEL = Color3.fromRGB(80, 150, 240) -- fond des fenêtres
local CARD = Color3.fromRGB(115, 180, 250) -- lignes dans les fenêtres
local GREEN = Color3.fromRGB(90, 210, 90)
local RED = Color3.fromRGB(255, 90, 90)
local GREY = Color3.fromRGB(150, 150, 175)
local GOLD = Color3.fromRGB(255, 215, 60)
local BANNER = Color3.fromRGB(255, 165, 50) -- bandeau de titre
local FONT = Enum.Font.FredokaOne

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
}
local synced = false -- premier état reçu du serveur
local screen: ScreenGui
local panels: { [string]: Frame } = {}
local panelLists: { [string]: ScrollingFrame } = {}
local currentPanel: string? = nil
local petsHeader: TextLabel
local toastLabel: TextLabel
local toastToken = 0
-- Boutons d'achat affichés, pour les recolorer quand l'argent change.
local priceButtons: { { button: TextButton, price: number } } = {}
-- Colonne de droite (roue, admin, raccourcis des Game Pass) : redessinée quand ça change.
local refreshSideBar: () -> () = function() end

-- Roue Robux (Lucky Wheel) : petite scène 3D dans la fenêtre, et ce qui change à l'écran.
local WHEEL_PIXELS = 250 -- taille de la roue à l'écran
local WHEEL_RADIUS = 5 -- rayon de la roue dans sa scène 3D (studs)
local WHEEL_HALF_VIEW = 6.3 -- demi-hauteur de la scène vue par la caméra (studs)
local WHEEL_FOV = 12 -- petit angle : presque pas de perspective, les icônes collent à la roue
local WHEEL_ICON_RADIUS = WHEEL_RADIUS * 0.64 * (WHEEL_PIXELS / 2) / WHEEL_HALF_VIEW
local wheelModel: Model? = nil
local wheelBase = CFrame.new()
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

-- Petit utilitaire : crée une instance avec ses propriétés et ses enfants.
local function create(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(instance :: any)[key] = value
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

local function corner(radius: number?): UICorner
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

-- Texte blanc avec contour sombre (Stroke = false pour l'enlever).
local function label(props: { [string]: any }): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		Font = FONT,
		TextScaled = true,
	}
	local stroke = true
	for key, value in props do
		if key == "Stroke" then
			stroke = value
		else
			base[key] = value
		end
	end
	local children = {}
	if stroke then
		table.insert(
			children,
			create("UIStroke", {
				Color = DARK,
				Thickness = 2,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			})
		)
	end
	return create("TextLabel", base, children)
end

-- Petit rebond quand on appuie sur un bouton.
local function bounce(target: GuiObject)
	local scale = target:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = create("UIScale", { Parent = target })
	end
	local s = scale :: UIScale
	s.Scale = 0.88
	TweenService
		:Create(
			s,
			TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
		:Play()
end

local function button(props: { [string]: any }): TextButton
	local base = {
		BackgroundColor3 = GREEN,
		TextColor3 = Color3.new(1, 1, 1),
		Font = FONT,
		TextScaled = true,
		AutoButtonColor = true,
		TextStrokeTransparency = 0,
		TextStrokeColor3 = DARK,
	}
	for key, value in props do
		base[key] = value
	end
	-- Style cartoon : contour sombre épais, dégradé et rebond au clic.
	local b = create("TextButton", base, {
		corner(12),
		create("UIStroke", {
			Color = DARK,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 185)),
			Rotation = 90,
		}),
	})
	b.Activated:Connect(function()
		bounce(b)
	end)
	-- Survol à la souris (20/12, « plus d'animations ») : le bouton grossit un peu.
	local function hover(size: number)
		local scale = b:FindFirstChildOfClass("UIScale") or create("UIScale", { Parent = b })
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = size })
			:Play()
	end
	b.MouseEnter:Connect(function()
		hover(1.06)
	end)
	b.MouseLeave:Connect(function()
		hover(1)
	end)
	create("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 3),
		PaddingBottom = UDim.new(0, 3),
		Parent = b,
	})
	return b
end

local function coins(): number
	local value = player:GetAttribute("Coins")
	return if typeof(value) == "number" then value else 0
end

-- Une icône : l'image libre de droits si elle a été envoyée sur Roblox (Icons.luau),
-- sinon l'emoji de secours.
local function icon(name: string, emoji: string, props: { [string]: any }): GuiObject
	local id = Icons[name]
	local base: { [string]: any }
	if id and id ~= 0 then
		base = {
			Image = `rbxassetid://{id}`,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
		}
		for key, value in props do
			base[key] = value
		end
		return create("ImageLabel", base)
	end
	-- Pas encore d'image pour cette icône : une pastille ronde colorée avec l'initiale
	-- (demande de Nephos du 15/12 : plus aucun emoji dans le jeu).
	local _ = emoji
	local hue = 0
	for i = 1, #name do
		hue = (hue * 31 + string.byte(name, i)) % 360
	end
	base = {
		BackgroundColor3 = Color3.fromHSV(hue / 360, 0.55, 0.95),
		BackgroundTransparency = 0,
	}
	for key, value in props do
		base[key] = value
	end
	local badge = create("Frame", base, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = DARK, Thickness = 2 }),
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 210)),
			Rotation = 90,
		}),
	})
	label({
		Text = string.upper(string.sub(name, 1, 1)),
		Size = UDim2.fromScale(0.7, 0.7),
		Position = UDim2.fromScale(0.15, 0.15),
		Parent = badge,
	})
	return badge
end

------------------------------------------------------------------------
-- Messages et récompenses
------------------------------------------------------------------------

local function showToast(message: string)
	toastToken += 1
	local token = toastToken
	toastLabel.Text = message
	toastLabel.Visible = true
	toastLabel.TextTransparency = 0
	toastLabel.BackgroundTransparency = 0
	local stroke = toastLabel:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = 0
	end
	bounce(toastLabel)
	task.delay(3, function()
		if token ~= toastToken then
			return
		end
		local info = TweenInfo.new(0.4)
		TweenService:Create(toastLabel, info, { TextTransparency = 1, BackgroundTransparency = 1 })
			:Play()
		if stroke then
			TweenService:Create(stroke, info, { Transparency = 1 }):Play()
		end
		task.wait(0.45)
		if token == toastToken then
			toastLabel.Visible = false
		end
	end)
end

local showPopup: (source: string, title: string, detail: string, color: Color3) -> ()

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
	if reward.pet then
		local pet = GameData.Pets[reward.pet]
		if reward.chest then
			title = "A rare item!"
		elseif reward.egg or string.find(string.lower(source), "egg") then
			title = "The egg hatched!"
		else
			title = "Gift!"
		end
		detail = `{pet.name} ({pet.rarity}) +{pet.luck}% luck`
		if reward.coins and reward.coins > 0 then
			detail ..= `\n+{Format.number(reward.coins)} coins`
		end
		local extra = reward.deco and GameData.Decos[reward.deco]
		if extra then
			detail ..= `\n+ {extra.name} decoration`
		end
		color = GameData.Rarities[pet.rarity].color
	elseif reward.deco and GameData.Decos[reward.deco] then
		local deco = GameData.Decos[reward.deco]
		title = "A decoration!"
		detail = `{deco.name} ({deco.rarity}) +{deco.bonus}% coins`
		if reward.coins and reward.coins > 0 then
			detail ..= `\n+{Format.number(reward.coins)} coins`
		end
		color = GameData.Rarities[deco.rarity].color
	else
		title = if reward.chest then "Code cracked!" else "Thank you!"
		detail = `+{Format.number(reward.coins or 0)} coins`
		color = GOLD
	end
	showPopup(source, title, detail, color)
	if reward.deco then
		task.delay(1.5, function()
			showToast("New decoration! Open My Base to place it.")
		end)
	end
end

-- Fenêtre de gain au milieu de l'écran : d'où ça vient, un titre et le détail.
function showPopup(source: string, title: string, detail: string, color: Color3)
	local popup = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(0.36, 0.22),
		BackgroundColor3 = DARK,
		Parent = screen,
	}, {
		corner(16),
		create("UIStroke", { Color = color, Thickness = 4 }),
		create("UISizeConstraint", { MinSize = Vector2.new(260, 140) }),
		label({
			Text = source,
			Size = UDim2.fromScale(0.9, 0.2),
			Position = UDim2.fromScale(0.05, 0.06),
			TextColor3 = GREY,
		}),
		label({
			Text = title,
			Size = UDim2.fromScale(0.9, 0.32),
			Position = UDim2.fromScale(0.05, 0.26),
		}),
		label({
			Text = detail,
			Size = UDim2.fromScale(0.9, 0.28),
			Position = UDim2.fromScale(0.05, 0.62),
			TextColor3 = color,
		}),
	})
	local scale = create("UIScale", { Scale = 0.2, Parent = popup })
	TweenService:Create(
		scale,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	task.delay(2.8, function()
		local tween = TweenService:Create(scale, TweenInfo.new(0.25), { Scale = 0 })
		tween:Play()
		tween.Completed:Wait()
		popup:Destroy()
	end)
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
		local model = (cached :: Model):Clone()
		model.Parent = viewport
		local box, size = model:GetBoundingBox()
		local radius = math.max(size.Magnitude / 2, 0.5)
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		-- Le pet regarde vers -Z : la caméra est devant lui, un peu au-dessus.
		-- Caméra plus proche (test du 20/12 : pets trop petits dans les cartes).
		local eye = box.Position + Vector3.new(radius * 0.8, radius * 0.75, -radius * 3.1)
		camera.CFrame = CFrame.lookAt(eye, box.Position)
		camera.Parent = viewport
		viewport.CurrentCamera = camera
	end
	if known == false then
		viewport.ImageColor3 = Color3.new(0, 0, 0)
		viewport.ImageTransparency = 0.15
	end
	viewport.Parent = props.Parent
	return viewport
end

local function petIcon(petId: string, parent: Instance, tier: number?)
	local pet = GameData.Pets[petId]
	-- Pets fusionnés : rond de la couleur du niveau (Golden, Shiny, God-like, Best Friend),
	-- avec un contour de la même teinte.
	local tierInfo = if tier and tier > 0 then GameData.PetTiers[tier] else nil
	local tint = if tierInfo then tierInfo.color else nil
	local disc = create("Frame", {
		Size = UDim2.fromScale(0.8, 0.8),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		BackgroundColor3 = if tint then pet.color:Lerp(tint, 0.8) else pet.color,
		Parent = parent,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", {
			Color = if tint then tint else GameData.Rarities[pet.rarity].color,
			Thickness = if tint then 4 else 3,
		}),
	})
	-- Le rond devient un fond clair, avec le pet en 3D par-dessus.
	-- Fond moins clair : le pet ressort mieux (test du 20/12).
	disc.BackgroundColor3 = (if tint then tint else pet.color):Lerp(Color3.new(1, 1, 1), 0.3)
	petPreview(petId, tier, {
		Size = UDim2.fromScale(1.3, 1.3),
		Position = UDim2.fromScale(-0.15, -0.15),
		Parent = disc,
	})
end

local function row(list: ScrollingFrame, order: number): Frame
	return create("Frame", {
		Size = UDim2.new(1, -8, 0, 64),
		BackgroundColor3 = CARD,
		LayoutOrder = order,
		Parent = list,
	}, { corner(12), create("UIStroke", { Color = DARK, Thickness = 2 }) })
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
	petsHeader.Text =
		`Equipped: {equipped}/{state.maxEquipped}   ·   Luck x{luckText}   ·   Inventory: {#state.pets}/{GameData.MAX_INVENTORY}`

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
		label({
			Text = "No pets yet. Hatch an egg or find one in a chest!",
			Size = UDim2.new(1, -8, 0, 50),
			Parent = list,
		})
	end
	for index, owned in sorted do
		local pet = GameData.Pets[owned.id]
		local card = row(list, index)
		petIcon(owned.id, card, owned.tier)
		local tier = owned.tier or 0
		local tierName = GameData.PetTiers[tier].name
		local groupKey = `{owned.id}:{tier}`
		-- Rappel "Fuse at the machine" sur la première carte d'un groupe de 10 pets identiques.
		local canFuse = tier < GameData.FUSE_MAX_TIER
			and (groupCount[groupKey] or 0) >= GameData.FUSE_COUNT
			and not fuseShown[groupKey]
		label({
			Text = if tier > 0 then `{tierName} {pet.name}` else pet.name,
			TextColor3 = if tier > 0 then GameData.PetTiers[tier].color else Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(if canFuse then 0.26 else 0.4, 0, 0.45, 0),
			Position = UDim2.new(0, 70, 0.08, 0),
			Parent = card,
		})
		if canFuse then
			-- On fusionne à la machine de fusion (place de la ville) : ici, juste un rappel.
			fuseShown[groupKey] = true
			label({
				Text = "Fuse at the machine!",
				TextColor3 = GameData.PetTiers[tier + 1].color,
				Size = UDim2.fromScale(0.2, 0.42),
				Position = UDim2.fromScale(0.35, 0.06),
				Parent = card,
			})
		end
		label({
			Text = `{pet.rarity}  ·  +{GameData.getPetLuck(owned.id, owned.tier)}% luck`,
			TextColor3 = GameData.Rarities[pet.rarity].color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.4, 0, 0.35, 0),
			Position = UDim2.new(0, 70, 0.55, 0),
			Parent = card,
		})
		local equipButton = button({
			Text = if owned.equipped then "Unequip" else "Equip",
			BackgroundColor3 = if owned.equipped then GREY else GREEN,
			Size = UDim2.fromScale(0.2, 0.6),
			Position = UDim2.fromScale(0.56, 0.2),
			Parent = card,
		})
		equipButton.Activated:Connect(function()
			Remotes.SetEquipped:FireServer(owned.uid, not owned.equipped)
		end)
		local sellButton = button({
			Text = `Sell {Format.number(GameData.getSellPrice(owned.id, owned.tier))}`,
			BackgroundColor3 = RED,
			Size = UDim2.fromScale(0.2, 0.6),
			Position = UDim2.fromScale(0.78, 0.2),
			Parent = card,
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
		label({
			Text = "No pets to fuse yet. Hatch some eggs first!",
			Size = UDim2.new(1, -8, 0, 50),
			Parent = list,
		})
	end
	for index, group in order do
		local pet = GameData.Pets[group.id]
		local tierInfo = GameData.PetTiers[group.tier]
		local nextTier = GameData.PetTiers[group.tier + 1]
		local ready = group.count >= GameData.FUSE_COUNT
		local card = row(list, index)
		petIcon(group.id, card, group.tier)
		label({
			Text = if group.tier > 0 then `{tierInfo.name} {pet.name}` else pet.name,
			TextColor3 = if group.tier > 0 then tierInfo.color else Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.5, 0, 0.45, 0),
			Position = UDim2.new(0, 70, 0.08, 0),
			Parent = card,
		})
		local luck = GameData.getPetLuck(group.id, group.tier + 1)
		label({
			Text = `{group.count}/{GameData.FUSE_COUNT}  ·  {nextTier.name}: +{luck}% luck`,
			TextColor3 = nextTier.color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.55, 0, 0.35, 0),
			Position = UDim2.new(0, 70, 0.55, 0),
			Parent = card,
		})
		local fuseButton = button({
			Text = if ready then `Fuse > {nextTier.name}` else `Need {GameData.FUSE_COUNT}`,
			BackgroundColor3 = if ready then nextTier.color:Lerp(DARK, 0.15) else GREY,
			Size = UDim2.fromScale(0.26, 0.6),
			Position = UDim2.fromScale(0.72, 0.2),
			Parent = card,
		})
		fuseButton.Activated:Connect(function()
			if ready then
				Remotes.FusePet:FireServer(group.id, group.tier)
			end
		end)
	end
end

-- Fenêtre du Temple de Midas (autel du rituel, pyramide du Red Canyon) : on touche les pets Soulbound à
-- sacrifier (20 au plus), la chance s'affiche, puis « Sacrifice » et « Confirm ».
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
		label({
			Text = "You need Soulbound pets: fuse 10 Best Friend pets at the Fusion Machine.",
			TextColor3 = Color3.fromRGB(235, 245, 255),
			TextWrapped = true,
			TextScaled = false,
			TextSize = 18,
			Size = UDim2.new(1, -8, 0, 50),
			LayoutOrder = 1,
			Parent = list,
		})
		return
	end
	local chance = GameData.getMidasChance(math.max(count, 1))
	local chanceText = if count == 0
		then "Tap the Soulbound pets to sacrifice"
		elseif chance >= 1 then `{count} selected: 100%`
		else `{count} selected: 1 in {math.floor(1 / chance + 0.5)}`
	label({
		Text = chanceText,
		TextColor3 = midas.color,
		Size = UDim2.new(1, -8, 0, 30),
		LayoutOrder = 1,
		Parent = list,
	})
	-- Boutons : tout choisir (20 au plus), rien, et sacrifier (2 appuis : Sacrifice puis Confirm).
	local actions = create("Frame", {
		Size = UDim2.new(1, -8, 0, 46),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = list,
	})
	local function action(text: string, color: Color3, x: number, width: number, onClick: () -> ())
		local b = button({
			Text = text,
			BackgroundColor3 = color,
			Size = UDim2.new(width, -4, 1, 0),
			Position = UDim2.new(x, 0, 0, 0),
			Parent = actions,
		})
		b.Activated:Connect(function()
			onClick()
		end)
	end
	action("Select max", Color3.fromRGB(120, 100, 200), 0, 0.3, function()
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
		renderTemple()
	end)
	action("Clear", GREY, 0.3, 0.2, function()
		table.clear(templeSelected)
		templeConfirm = false
		renderTemple()
	end)
	action(
		if templeConfirm then "Confirm?" else "Sacrifice",
		if count > 0 then (if templeConfirm then RED else midas.color:Lerp(DARK, 0.15)) else GREY,
		0.5,
		0.5,
		function()
			if count == 0 then
				return
			end
			if not templeConfirm then
				templeConfirm = true
				renderTemple()
				return
			end
			local uids: { number } = {}
			for uid in templeSelected do
				table.insert(uids, uid)
			end
			table.clear(templeSelected)
			templeConfirm = false
			Remotes.TempleRitual:FireServer(uids)
		end
	)

	for index, owned in pets do
		local pet = GameData.Pets[owned.id]
		local selected = templeSelected[owned.uid] == true
		local card = row(list, 2 + index)
		petIcon(owned.id, card, owned.tier)
		label({
			Text = `Soulbound {pet.name}`,
			-- Violet clair : le violet Soulbound se lisait mal sur le fond bleu.
			TextColor3 = soulbound.color:Lerp(Color3.new(1, 1, 1), 0.45),
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.5, 0, 0.45, 0),
			Position = UDim2.new(0, 70, 0.08, 0),
			Parent = card,
		})
		label({
			Text = `Midas Cursed: +{GameData.getPetLuck(owned.id, GameData.MIDAS_TIER)}% luck`,
			TextColor3 = midas.color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.55, 0, 0.35, 0),
			Position = UDim2.new(0, 70, 0.55, 0),
			Parent = card,
		})
		local pick = button({
			Text = if selected then "Selected" else "Select",
			BackgroundColor3 = if selected
				then midas.color:Lerp(DARK, 0.15)
				else Color3.fromRGB(120, 100, 200),
			Size = UDim2.fromScale(0.26, 0.6),
			Position = UDim2.fromScale(0.72, 0.2),
			Parent = card,
		})
		pick.Activated:Connect(function()
			if selected then
				templeSelected[owned.uid] = nil
			elseif count < GameData.TEMPLE_MAX_SACRIFICE then
				templeSelected[owned.uid] = true
			end
			templeConfirm = false
			renderTemple()
		end)
	end
end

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
		local card = row(list, index)
		label({
			Text = `{upgrade.name}  (lvl {level}/{upgrade.maxLevel})`,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.58, 0, 0.45, 0),
			Position = UDim2.new(0, 12, 0.08, 0),
			Parent = card,
		})
		label({
			Text = upgrade.description,
			TextColor3 = Color3.fromRGB(235, 245, 255),
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.58, 0, 0.35, 0),
			Position = UDim2.new(0, 12, 0.55, 0),
			Parent = card,
		})
		local buy = button({
			Text = if isMax then "MAX" else `{Format.number(price)}`,
			BackgroundColor3 = if isMax then GOLD elseif coins() >= price then GREEN else GREY,
			Size = UDim2.fromScale(0.32, 0.6),
			Position = UDim2.fromScale(0.66, 0.2),
			Parent = card,
		})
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

local function shopRow(
	list: ScrollingFrame,
	order: number,
	iconName: string,
	emoji: string,
	name: string,
	description: string
): Frame
	local card = create("Frame", {
		Size = UDim2.new(1, -8, 0, 74),
		BackgroundColor3 = CARD,
		LayoutOrder = order,
		Parent = list,
	}, {
		corner(10),
		-- Boutique plus belle (21/12) : bord sombre et léger dégradé, comme les fenêtres.
		create("UIStroke", { Color = Color3.fromRGB(40, 70, 140), Thickness = 2 }),
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 215, 235)),
			Rotation = 90,
		}),
	})
	icon(iconName, emoji, {
		Name = "Icone",
		Size = UDim2.fromOffset(54, 54),
		Position = UDim2.new(0, 10, 0.5, -27),
		Parent = card,
	})
	label({
		Text = name,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(0.6, -70, 0.4, 0),
		Position = UDim2.new(0, 74, 0.08, 0),
		Parent = card,
	})
	label({
		Text = description,
		TextColor3 = Color3.fromRGB(235, 245, 255),
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(0.66, -70, 0.42, 0),
		Position = UDim2.new(0, 74, 0.5, 0),
		Parent = card,
	})
	return card
end

-- Déco admin « Brilliant Move » : son icône est le rond turquoise « !! » (posé par-dessus
-- l'icône de la ligne), et son nom en turquoise clair (la couleur Levy se lit mal).
local function decoColor(deco: GameData.DecoInfo): Color3
	return if deco.adminOnly
		then Color3.fromRGB(120, 240, 225)
		else GameData.Rarities[deco.rarity].color
end

local function brilliantIcon(card: Frame)
	local badge = create("Frame", {
		Size = UDim2.fromOffset(54, 54),
		Position = UDim2.new(0, 10, 0.5, -27),
		BackgroundColor3 = Color3.fromRGB(30, 185, 170),
		ZIndex = 5,
		Parent = card,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }),
	})
	label({
		Text = "!!",
		Size = UDim2.fromScale(0.8, 0.8),
		Position = UDim2.fromScale(0.1, 0.1),
		ZIndex = 6,
		Parent = badge,
	})
end

local function sectionTitle(list: ScrollingFrame, order: number, text: string)
	label({
		Text = text,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -8, 0, 30),
		LayoutOrder = order,
		Parent = list,
	})
end

-- Définies plus bas (la boutique a des boutons qui ouvrent la roue et les dons).
local renderWheel: () -> ()
local openWheel: () -> ()
local openDonate: () -> ()

-- Chances de la roue en une ligne (affichées avant l'achat, comme Roblox le demande).
local function wheelOddsText(): string
	local parts = {}
	for _, segment in LuckyWheel.Segments do
		table.insert(parts, `{segment.name} {LuckyWheel.percent(segment)}`)
	end
	return table.concat(parts, "  ")
end

-- Chances affichées pour les œufs Robux (pets Dominus, les mêmes que sur le serveur).
local function robuxEggOdds(key: string): string
	local egg = GameData.getEgg(if key == "eggBig" then "robuxBig" else "robuxSmall")
	if not egg then
		return ""
	end
	local parts = {}
	for _, odd in GameData.getOdds(egg.drops) do
		-- « Stone 1/2 » : sans « Dominus » partout, la ligne restait lisible (21/12).
		local short = string.gsub(GameData.Pets[odd.pet].name, " Dominus", "")
		table.insert(parts, `{short} {Format.odds(odd.percent)}`)
	end
	return "Dominus: " .. table.concat(parts, ", ")
end

-- Lignes des traînées (fenêtre Skins & Trails, et boutique des traînées de la ville).
local function renderTrailRows(list: ScrollingFrame, nextOrder: () -> number, isAdmin: boolean)
	-- Traînées cosmétiques (demande du 20/12) : la moitié en pièces, la moitié en Robux, et
	-- le damier des admins. Un dégradé de ses couleurs sert d'aperçu.
	sectionTitle(list, nextOrder(), "Trails")
	local trails = state.trails
	local current = state.trail
	for _, trail in Trails.List do
		if trail.adminOnly and not isAdmin then
			continue
		end
		local owned = isAdmin or table.find(trails, trail.id) ~= nil
		local wearing = current == trail.id
		local product = trail.product and Monetization.getProduct(trail.product)
		local priceText = if trail.adminOnly
			then "Admin"
			elseif product then `R$ {product.price}`
			else Format.number(trail.price)
		local card = shopRow(
			list,
			nextOrder(),
			"star",
			"",
			trail.name,
			if trail.adminOnly
				then "Admin-only checkmate trail"
				elseif product then "Robux trail behind you (forever)"
				else "Coin trail behind you (forever)"
		)
		local iconFrame = card:FindFirstChild("Icone")
		if iconFrame and iconFrame:IsA("GuiObject") then
			iconFrame.Visible = false
		end
		create("Frame", {
			Size = UDim2.fromOffset(54, 54),
			Position = UDim2.new(0, 10, 0.5, -27),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = card,
		}, {
			corner(27),
			create("UIStroke", { Color = DARK, Thickness = 2 }),
			create("UIGradient", { Color = Trails.colorSequence(trail), Rotation = 45 }),
		})
		local buy = button({
			Text = if wearing then "Remove" elseif owned then "Wear" else priceText,
			BackgroundColor3 = if wearing
				then GREY
				elseif owned then Color3.fromRGB(70, 150, 255)
				else Color3.fromRGB(40, 180, 90),
			Size = UDim2.new(0.26, 0, 0.56, 0),
			Position = UDim2.new(0.72, 0, 0.22, 0),
			Parent = card,
		})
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
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	renderTrailRows(list, nextOrder, player:GetAttribute("IsAdmin") == true)
end

-- Fenêtre des skins de casino (bouton "Skins"). Les admins ont tous les skins gratuitement.
local function renderSkins()
	local list = panelLists.skins
	if not list then
		return
	end
	clearList(list)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local isAdmin = player:GetAttribute("IsAdmin") == true
	for _, skin in GameData.HouseSkins do
		if skin.adminOnly and not isAdmin then
			continue -- skin admin : invisible pour les autres joueurs
		end
		local owned = isAdmin or table.find(state.skins, skin.id) ~= nil
		local wearing = state.houseSkin == skin.id
		local product = skin.product and Monetization.getProduct(skin.product)
		local priceText = if skin.adminOnly
			then "Admin"
			elseif product then `R$ {product.price}`
			elseif skin.price > 0 then `{Format.number(skin.price)}`
			else "Free"
		local card = shopRow(
			list,
			nextOrder(),
			"base",
			"",
			skin.name,
			if skin.adminOnly
				then "Admin-only base skin"
				elseif product then "Robux skin for your base"
				else "Coin skin for your base"
		)
		local buy = button({
			Text = if wearing then "Wearing" elseif owned then "Wear" else priceText,
			BackgroundColor3 = if wearing
				then GREY
				elseif owned then Color3.fromRGB(70, 150, 255)
				else Color3.fromRGB(40, 180, 90),
			Size = UDim2.new(0.26, 0, 0.56, 0),
			Position = UDim2.new(0.72, 0, 0.22, 0),
			Parent = card,
		})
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

	renderTrailRows(list, nextOrder, isAdmin)
end

-- Colore le nom d'une ligne de shopRow (couleur de la rareté).
local function tintName(card: Frame, text: string, color: Color3)
	for _, child in card:GetChildren() do
		if child:IsA("TextLabel") and child.Text == text then
			child.TextColor3 = color
			return
		end
	end
end

-- Fenêtre Casino (liste de Nephos du 15/12) : amélioration du casino (tour d'hôtel et places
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

	-- Résumé et bouton d'amélioration.
	if upgrade then
		local isMax = level >= upgrade.maxLevel
		local price = GameData.getUpgradePrice(upgrade, level)
		local card = shopRow(
			list,
			nextOrder(),
			"base",
			"",
			`Base level {level}/{upgrade.maxLevel}`,
			`{#placed}/{spots} decorations placed · +{bonus}% coins from chests`
		)
		local buy = button({
			Text = if isMax then "MAX" else `{Format.number(price)}`,
			BackgroundColor3 = if isMax then GOLD elseif coins() >= price then GREEN else GREY,
			Size = UDim2.new(0.3, 0, 0.56, 0),
			Position = UDim2.new(0.68, 0, 0.22, 0),
			Parent = card,
		})
		if not isMax then
			table.insert(priceButtons, { button = buy, price = price })
		end
		buy.Activated:Connect(function()
			if not isMax then
				Remotes.BuyUpgrade:FireServer("casino")
			end
		end)
		if not isMax then
			label({
				Text = "Next level: a taller hotel tower behind your base and +2 decoration spots",
				TextColor3 = Color3.fromRGB(235, 245, 255),
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, -8, 0, 22),
				LayoutOrder = nextOrder(),
				Parent = list,
			})
		end
	end

	-- Décorations posées (dans l'ordre des places).
	if #placed > 0 then
		sectionTitle(list, nextOrder(), "At your base")
		for index, decoId in placed do
			local deco = GameData.Decos[decoId]
			if deco then
				local card = shopRow(
					list,
					nextOrder(),
					"",
					deco.emoji,
					deco.name,
					`Spot {index} · +{deco.bonus}% coins`
				)
				tintName(card, deco.name, decoColor(deco))
				if deco.adminOnly then
					brilliantIcon(card)
				end
				local remove = button({
					Text = "Remove",
					BackgroundColor3 = RED,
					Size = UDim2.new(0.24, 0, 0.56, 0),
					Position = UDim2.new(0.74, 0, 0.22, 0),
					Parent = card,
				})
				remove.Activated:Connect(function()
					Remotes.DecoAction:FireServer("remove", index)
				end)
			end
		end
	end

	-- Décorations possédées.
	local owned = 0
	for decoId in state.decos do
		local info = GameData.Decos[decoId]
		if info and not info.adminOnly then
			owned += 1
		end
	end
	-- La déco des admins ne compte pas dans le total à trouver.
	local findable = 0
	for _, decoId in GameData.DecoOrder do
		if not GameData.Decos[decoId].adminOnly then
			findable += 1
		end
	end
	sectionTitle(list, nextOrder(), `Your decorations ({owned}/{findable} found)`)
	if next(state.decos) == nil then
		label({
			Text = "Crack chests to find decorations! Each world has its own. Luck helps.",
			TextColor3 = Color3.fromRGB(235, 245, 255),
			TextWrapped = true,
			TextScaled = false,
			TextSize = 18,
			Size = UDim2.new(1, -8, 0, 48),
			LayoutOrder = nextOrder(),
			Parent = list,
		})
		return
	end
	local freeSpot = #placed < spots
	for _, decoId in GameData.DecoOrder do
		local count = state.decos[decoId] or 0
		local deco = GameData.Decos[decoId]
		if count > 0 and deco then
			local used = 0
			for _, id in placed do
				if id == decoId then
					used += 1
				end
			end
			local available = count - used
			local card = shopRow(
				list,
				nextOrder(),
				"deco",
				"",
				deco.name,
				`{deco.rarity} · +{deco.bonus}% coins · {available} to place (x{count})`
			)
			tintName(card, deco.name, decoColor(deco))
			if deco.adminOnly then
				brilliantIcon(card)
			end
			local canPlace = freeSpot and available > 0
			local place = button({
				Text = if available <= 0 then "Placed" elseif freeSpot then "Place" else "No spot",
				BackgroundColor3 = if canPlace then GREEN else GREY,
				Size = UDim2.new(0.24, 0, 0.56, 0),
				Position = UDim2.new(0.74, 0, 0.22, 0),
				Parent = card,
			})
			place.Activated:Connect(function()
				if canPlace then
					Remotes.DecoAction:FireServer("place", decoId)
				elseif available > 0 then
					showToast("No free spot! Remove a decoration or upgrade your base.")
				end
			end)
		end
	end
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

	-- Packs (21/12) : grandes cartes colorées avec « SAVE x% » en haut à droite.
	sectionTitle(list, nextOrder(), "Packs (best value!)")
	local PACK_COLORS: { [string]: { Color3 } } = {
		packAdventurer = { Color3.fromRGB(80, 200, 120), Color3.fromRGB(30, 140, 90) },
		packTreasure = { Color3.fromRGB(255, 190, 60), Color3.fromRGB(230, 120, 30) },
		packMega = { Color3.fromRGB(200, 110, 255), Color3.fromRGB(110, 50, 220) },
	}
	for _, product in Monetization.Products do
		local pack = Monetization.Packs[product.key]
		if not pack then
			continue
		end
		local colors = PACK_COLORS[product.key] or { CARD, PANEL }
		local card = create("Frame", {
			Size = UDim2.new(1, -8, 0, 104),
			BackgroundColor3 = Color3.new(1, 1, 1),
			LayoutOrder = nextOrder(),
			Parent = list,
		}, {
			corner(14),
			create("UIStroke", { Color = DARK, Thickness = 3 }),
			create("UIGradient", {
				Color = ColorSequence.new(colors[1], colors[2]),
				Rotation = 20,
			}),
		})
		icon(product.icon, "", {
			Size = UDim2.fromOffset(64, 64),
			Position = UDim2.new(0, 12, 0.5, -32),
			Parent = card,
		})
		label({
			Text = product.name,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.62, -84, 0, 30),
			Position = UDim2.new(0, 86, 0, 8),
			Parent = card,
		})
		label({
			Text = product.description,
			TextColor3 = Color3.fromRGB(255, 250, 235),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(0.66, -84, 0, 56),
			Position = UDim2.new(0, 86, 0, 40),
			Parent = card,
		})
		-- Ruban « SAVE » qui penche.
		local ribbon = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -66, 0, 8), -- plus à gauche : il était coupé (21/12)
			Size = UDim2.fromOffset(92, 26),
			Rotation = 8,
			BackgroundColor3 = Color3.fromRGB(255, 60, 80),
			ZIndex = 4,
			Parent = card,
		}, { corner(8), create("UIStroke", { Color = DARK, Thickness = 2 }) })
		label({
			Text = `SAVE {pack.save}%`,
			Size = UDim2.fromScale(0.9, 0.8),
			Position = UDim2.fromScale(0.05, 0.1),
			ZIndex = 5,
			Parent = ribbon,
		})
		local pulse = create("UIScale", { Parent = ribbon })
		TweenService:Create(
			pulse,
			TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.1 }
		):Play()
		local buy = button({
			Text = `R$ {product.price}`,
			BackgroundColor3 = Color3.fromRGB(40, 180, 90),
			Size = UDim2.new(0.26, 0, 0, 44),
			Position = UDim2.new(0.72, 0, 1, -54),
			Parent = card,
		})
		buy.Activated:Connect(function()
			Remotes.RequestPurchase:FireServer("product", product.key)
		end)
	end

	sectionTitle(list, nextOrder(), "Game Pass (forever)")
	for _, pass in Monetization.GamePasses do
		local card = shopRow(list, nextOrder(), pass.icon, "", pass.name, pass.description)
		-- Pass qui donne un pet (Starter pack) : le pet en 3D par-dessus l'icône (20/12).
		if pass.pet and GameData.Pets[pass.pet] then
			local iconFrame = card:FindFirstChild("Icone")
			if iconFrame and iconFrame:IsA("GuiObject") then
				iconFrame.Visible = false
			end
			petPreview(pass.pet, nil, {
				Size = UDim2.fromOffset(64, 64),
				Position = UDim2.new(0, 5, 0.5, -32),
				ZIndex = 3,
				Parent = card,
			})
		end
		local owned = player:GetAttribute(`Pass_{pass.key}`) == true
		local buy = button({
			Text = if owned then "Owned" else `R$ {pass.price}`,
			BackgroundColor3 = if owned then GREY else Color3.fromRGB(40, 180, 90),
			Size = UDim2.new(0.26, 0, 0.56, 0),
			Position = UDim2.new(0.72, 0, 0.22, 0),
			Parent = card,
		})
		buy.Activated:Connect(function()
			if not owned then
				Remotes.RequestPurchase:FireServer("pass", pass.key)
			end
		end)
	end

	sectionTitle(list, nextOrder(), "Purchases")
	local randomAllowed = player:GetAttribute("RandomItemsRestricted") == false
	for _, product in Monetization.Products do
		if Monetization.kindOf(product.key) ~= "" then
			continue -- skins, roue et dons ont leur propre fenêtre ou partie
		end
		if product.randomItem and not randomAllowed then
			continue -- interdit dans le pays du joueur : on n'affiche pas
		end
		local description = product.description
		if product.randomItem then
			description ..= "\n" .. robuxEggOdds(product.key)
		elseif product.key == "legendaryChest" and state.pendingChests > 0 then
			description ..= ` ({state.pendingChests} waiting)`
		end
		local card = shopRow(list, nextOrder(), product.icon, "", product.name, description)
		-- Œufs Robux : carte plus haute, les chances étaient illisibles (contrôle du 21/12).
		if product.randomItem then
			card.Size = UDim2.new(1, -8, 0, 120)
			for _, child in card:GetChildren() do
				if child:IsA("TextLabel") and child.Text == description then
					child.Size = UDim2.new(0.68, -70, 0.6, 0)
					child.Position = UDim2.new(0, 74, 0.36, 0)
					child.TextYAlignment = Enum.TextYAlignment.Top
				elseif child:IsA("TextLabel") and child.Text == product.name then
					child.Size = UDim2.new(0.6, -70, 0.28, 0)
				end
			end
		end
		-- Œufs Robux : le plus rare de leurs Dominus en 3D à la place de l'icône (21/12).
		local showcase = if product.key == "eggBig"
			then "dominusrobux"
			elseif product.key == "eggSmall" then "dominusdore"
			else nil
		if showcase then
			local iconFrame = card:FindFirstChild("Icone")
			if iconFrame and iconFrame:IsA("GuiObject") then
				iconFrame.Visible = false
			end
			petPreview(showcase, nil, {
				Size = UDim2.fromOffset(78, 78),
				Position = UDim2.new(0, 0, 0.5, -39),
				ZIndex = 3,
				Parent = card,
			})
		end
		local buy = button({
			Text = `R$ {product.price}`,
			BackgroundColor3 = Color3.fromRGB(40, 180, 90),
			-- Même taille que les autres boutons, même sur les cartes plus hautes.
			Size = UDim2.new(0.26, 0, 0, 42),
			Position = UDim2.new(0.72, 0, 0.5, -21),
			Parent = card,
		})
		buy.Activated:Connect(function()
			Remotes.RequestPurchase:FireServer("product", product.key)
		end)
	end

	-- Roue Robux : un achat au hasard, donc chances affichées et cachée si c'est interdit.
	if randomAllowed then
		sectionTitle(list, nextOrder(), "Lucky Wheel")
		for _, key in { "spin1", "spin5" } do
			local product = Monetization.getProduct(key)
			if product then
				local card = shopRow(
					list,
					nextOrder(),
					product.icon,
					"",
					product.name,
					`{product.description}\nOdds: {wheelOddsText()}`
				)
				local buy = button({
					Text = `R$ {product.price}`,
					BackgroundColor3 = Color3.fromRGB(40, 180, 90),
					Size = UDim2.new(0.26, 0, 0.56, 0),
					Position = UDim2.new(0.72, 0, 0.22, 0),
					Parent = card,
				})
				buy.Activated:Connect(function()
					Remotes.RequestPurchase:FireServer("product", key)
				end)
			end
		end
		local open = shopRow(
			list,
			nextOrder(),
			"wheel",
			"",
			"See the wheel",
			"All the rewards and their odds"
		)
		local openButton = button({
			Text = "Open",
			BackgroundColor3 = Color3.fromRGB(255, 120, 200),
			Size = UDim2.new(0.26, 0, 0.56, 0),
			Position = UDim2.new(0.72, 0, 0.22, 0),
			Parent = open,
		})
		openButton.Activated:Connect(function()
			openWheel()
		end)
	end

	sectionTitle(list, nextOrder(), "Support the game")
	local donate =
		shopRow(list, nextOrder(), "gift", "", "Donations", "From 10 to 1000 Robux. Thank you!")
	local donateButton = button({
		Text = "Donate",
		BackgroundColor3 = Color3.fromRGB(255, 110, 190),
		Size = UDim2.new(0.26, 0, 0.56, 0),
		Position = UDim2.new(0.72, 0, 0.22, 0),
		Parent = donate,
	})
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
		wheelSpinButton.BackgroundColor3 = if state.spins > 0 and not wheelBusy then GREEN else GREY
	end
end

local DONATIONS = { "donate10", "donate50", "donate100", "donate500", "donate1000" }

local function renderDonate()
	local list = panelLists.donate
	if not list then
		return
	end
	clearList(list)
	label({
		Text = "Donations give nothing in the game: they help us make it even better. Thank you!",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		TextWrapped = true,
		Size = UDim2.new(1, -8, 0, 52),
		LayoutOrder = 1,
		Parent = list,
	})
	local grid = create("Frame", {
		Size = UDim2.new(1, -8, 0, 136),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = list,
	}, {
		create("UIGridLayout", {
			CellSize = UDim2.new(0.3, 0, 0, 58),
			CellPadding = UDim2.new(0.03, 0, 0, 12),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for index, key in DONATIONS do
		local product = Monetization.getProduct(key)
		if product then
			local b = button({
				Text = `R$ {product.price}`,
				BackgroundColor3 = Color3.fromRGB(255, 110, 190),
				LayoutOrder = index,
				Parent = grid,
			})
			b.Activated:Connect(function()
				Remotes.RequestPurchase:FireServer("product", key)
			end)
		end
	end
	label({
		Text = `You have spent R$ {Format.number(state.robuxSpent)} in the game. The top donators are on the big board in town!`,
		TextColor3 = GOLD,
		TextWrapped = true,
		Size = UDim2.new(1, -8, 0, 52),
		LayoutOrder = 3,
		Parent = list,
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
	for index = 1, math.min(#ids, 60) do
		local id = ids[index]
		local info = GameData.Pets[id]
		local card = create("Frame", {
			Size = UDim2.new(1, 0, 0, 46),
			BackgroundColor3 = CARD,
			LayoutOrder = index,
			Parent = holder,
		}, { corner(10) })
		petIcon(id, card, adminTier)
		label({
			Text = `{info.name}  ·  {info.rarity}  ·  +{GameData.getPetLuck(id, adminTier)}%`,
			TextColor3 = GameData.Rarities[info.rarity].color:Lerp(Color3.new(1, 1, 1), 0.3),
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.74, -52, 0.62, 0),
			Position = UDim2.new(0, 52, 0.19, 0),
			Parent = card,
		})
		local give = button({
			Text = "Give",
			Size = UDim2.new(0.22, 0, 0.74, 0),
			Position = UDim2.new(0.76, 0, 0.13, 0),
			Parent = card,
		})
		give.Activated:Connect(function()
			local count = tonumber(if adminCount then adminCount.Text else "1") or 1
			count = math.clamp(math.floor(count), 1, 50)
			adminSend(`!pet {adminTargetName()} {id} {count} {adminTier}`)
		end)
	end
	if #ids == 0 then
		label({
			Text = "No pet found",
			Size = UDim2.new(1, 0, 0, 30),
			Parent = holder,
		})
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

local function refreshTimers()
	if dailyTimer and dailyTimer.Parent then
		local ready = dailyStatus()
		if ready then
			dailyTimer.Text = "Your gift is ready!"
		else
			local nextDay = (Rewards.dayNumber(serverNow()) + 1) * 86400
			dailyTimer.Text = `Next gift in {clock(nextDay - serverNow())}`
		end
	end
	local claimed = giftsClaimed()
	local elapsed = sessionSeconds()
	for index, b in giftButtons do
		local gift = Rewards.GIFTS[index]
		if b.Parent and gift then
			local left = gift.minutes * 60 - elapsed
			if claimed[index] then
				b.Text = "Done"
				b.BackgroundColor3 = GREY
			elseif left <= 0 then
				b.Text = "Claim!"
				b.BackgroundColor3 = GREEN
			else
				b.Text = clock(left)
				b.BackgroundColor3 = GREY
			end
		end
	end
end

local function renderDaily()
	local list = panelLists.daily
	if not list then
		return
	end
	clearList(list)
	local ready, nextIndex = dailyStatus()
	-- Jours déjà pris dans la semaine en cours.
	local claimedUpTo = if ready then nextIndex - 1 else nextIndex
	local grid = create("Frame", {
		Size = UDim2.new(1, -8, 0, 150),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = list,
	}, {
		create("UIGridLayout", {
			CellSize = UDim2.new(1 / 7, -6, 1, 0),
			CellPadding = UDim2.fromOffset(6, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for day, info in Rewards.DAILY do
		local emoji, text = Rewards.describe(info)
		local taken = day <= claimedUpTo
		local today = ready and day == nextIndex
		-- Test sur téléphone du 15/12 : on touche directement le jour du cadeau pour le prendre.
		local tile = create("TextButton", {
			Text = "",
			AutoButtonColor = today,
			BackgroundColor3 = if today then GOLD elseif taken then GREEN else CARD,
			LayoutOrder = day,
			Parent = grid,
		}, {
			corner(10),
			create(
				"UIStroke",
				{ Color = if today then Color3.new(1, 1, 1) else DARK, Thickness = 3 }
			),
		})
		label({
			Text = `Day {day}`,
			Size = UDim2.new(1, -6, 0, 22),
			Position = UDim2.fromOffset(3, 4),
			Parent = tile,
		})
		if today then
			tile.Activated:Connect(function()
				bounce(tile)
				Remotes.ClaimDaily:FireServer()
			end)
		end
		icon(if taken then "accept" else emoji, "", {
			Size = UDim2.fromOffset(38, 38),
			Position = UDim2.new(0.5, -19, 0, 28),
			Parent = tile,
		})
		if today then
			label({
				Text = "TAP!",
				TextColor3 = RED,
				Size = UDim2.new(1, -6, 0, 18),
				-- Sous le texte du cadeau (il le cachait sur téléphone).
				Position = UDim2.fromOffset(3, 126),
				ZIndex = 3,
				Parent = tile,
			})
		end
		label({
			Text = text,
			TextWrapped = true,
			Size = UDim2.new(1, -6, 0, 44),
			Position = UDim2.fromOffset(3, 76),
			Parent = tile,
		})
	end
	dailyTimer = label({
		Text = "",
		TextColor3 = GOLD,
		Size = UDim2.new(1, -8, 0, 30),
		LayoutOrder = 2,
		Parent = list,
	})
	-- Bouton centré (test du 19/12 : il était collé à gauche).
	local claimHolder = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -8, 0, 52),
		LayoutOrder = 3,
		Parent = list,
	})
	local claim = button({
		Text = if ready then "Claim!" else "Come back tomorrow",
		BackgroundColor3 = if ready then GREEN else GREY,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		Parent = claimHolder,
	})
	claim.Activated:Connect(function()
		if dailyStatus() then
			Remotes.ClaimDaily:FireServer()
		end
	end)
	-- Bonus de série (19/12) : semaine 2 = pièces x1.25... jusqu'à x2.
	local streak = if ready
		then (if state.lastDailyDay == Rewards.dayNumber(serverNow()) - 1
			then state.dailyStreak + 1
			else 1)
		else state.dailyStreak
	local weekBonus = Rewards.streakMultiplier(streak)
	label({
		Text = `Streak: {streak} day{if streak > 1 then "s" else ""}   ·   Coin gifts x{Format.multiplier(
			weekBonus
		)} (+25% every full week, up to x2)`,
		TextColor3 = GOLD,
		TextWrapped = true,
		Size = UDim2.new(1, -8, 0, 26),
		LayoutOrder = 4,
		Parent = list,
	})
	label({
		Text = "Come back every day! Miss a day and you start again from day 1.",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -8, 0, 24),
		LayoutOrder = 5,
		Parent = list,
	})
	refreshTimers()
end

local function renderGifts()
	local list = panelLists.gifts
	if not list then
		return
	end
	clearList(list)
	table.clear(giftButtons)
	for index, gift in Rewards.GIFTS do
		local emoji, text = Rewards.describe(gift)
		local hours = gift.minutes / 60
		local when = if gift.minutes >= 60
			then `{Format.multiplier(hours)} hour{if hours > 1 then "s" else ""}`
			else `{gift.minutes} minutes`
		local card = shopRow(list, index, emoji, "", text, `After {when} of play`)
		local b = button({
			Text = "",
			BackgroundColor3 = GREY,
			Size = UDim2.new(0.26, 0, 0.56, 0),
			Position = UDim2.new(0.72, 0, 0.22, 0),
			Parent = card,
		})
		b.Activated:Connect(function()
			Remotes.ClaimGift:FireServer(index)
		end)
		giftButtons[index] = b
	end
	refreshTimers()
end

local codeDraft = ""

local function renderCodes()
	local list = panelLists.codes
	if not list then
		return
	end
	clearList(list)
	local row = create("Frame", {
		Size = UDim2.new(1, -8, 0, 64),
		BackgroundColor3 = CARD,
		LayoutOrder = 1,
		Parent = list,
	}, { corner(10) })
	local box = create("TextBox", {
		Text = codeDraft,
		PlaceholderText = "Enter a code...",
		ClearTextOnFocus = false,
		Font = FONT,
		TextScaled = true,
		TextColor3 = DARK,
		PlaceholderColor3 = Color3.fromRGB(130, 130, 150),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(0.66, -12, 1, -16),
		Position = UDim2.fromOffset(8, 8),
		Parent = row,
	}, {
		corner(10),
		create("UIStroke", {
			Color = DARK,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
	}) :: TextBox
	box:GetPropertyChangedSignal("Text"):Connect(function()
		codeDraft = string.sub(box.Text, 1, 40)
	end)
	local redeem = button({
		Text = "Redeem",
		Size = UDim2.new(0.34, -12, 1, -16),
		Position = UDim2.new(0.66, 4, 0, 8),
		Parent = row,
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
	label({
		Text = "Join the group and watch for new codes in updates!",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -8, 0, 26),
		LayoutOrder = 2,
		Parent = list,
	})
end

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
		local card = shopRow(list, index, "gear", "", info.name, description)
		local toggle = button({
			Text = if on then "ON" else "OFF",
			BackgroundColor3 = if on then GREEN else RED,
			Size = UDim2.new(0.2, 0, 0.56, 0),
			Position = UDim2.new(0.78, 0, 0.22, 0),
			Parent = card,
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
	for index, questState in state.quests do
		local quest = Quests.get(questState.id)
		if quest then
			local done = questState.progress >= questState.goal
			local _, rewardText = Rewards.describe(quest.reward)
			local card = shopRow(
				list,
				index,
				quest.icon,
				"",
				Quests.describe(quest, questState.goal),
				`Reward: {rewardText}`
			)
			-- Carte plus haute : la barre de progression cachait le texte de la récompense.
			card.Size = UDim2.new(1, -8, 0, 100)
			for _, child in card:GetChildren() do
				if child:IsA("TextLabel") then
					if string.sub(child.Text, 1, 7) == "Reward:" then
						child.Position = UDim2.new(0, 74, 0.38, 0)
						child.Size = UDim2.new(0.66, -70, 0.28, 0)
					else
						child.Position = UDim2.new(0, 74, 0.06, 0)
						child.Size = UDim2.new(0.66, -70, 0.3, 0)
					end
				end
			end
			-- Barre de progression sous le texte.
			local bar = create("Frame", {
				BackgroundColor3 = Color3.fromRGB(40, 60, 110),
				Size = UDim2.new(0.42, 0, 0, 12),
				Position = UDim2.new(0, 74, 1, -16),
				Parent = card,
			}, { corner(6) })
			create("Frame", {
				BackgroundColor3 = if done then GREEN else GOLD,
				Size = UDim2.fromScale(math.clamp(questState.progress / questState.goal, 0, 1), 1),
				Parent = bar,
			}, { corner(6) })
			label({
				Text = `{Format.number(questState.progress)}/{Format.number(questState.goal)}`,
				Size = UDim2.new(0.14, 0, 0, 18),
				Position = UDim2.new(0.42, 80, 1, -19),
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = card,
			})
			local claim = button({
				Text = if done then "Claim!" else "In progress",
				BackgroundColor3 = if done then GREEN else GREY,
				Size = UDim2.new(0.24, 0, 0.5, 0),
				Position = UDim2.new(0.74, 0, 0.25, 0),
				Parent = card,
			})
			claim.Activated:Connect(function()
				if done then
					Remotes.ClaimQuest:FireServer(index)
				end
			end)
		end
	end
	label({
		Text = `Quests done: {state.questsDone}. Goals get bigger as you go!`,
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -8, 0, 26),
		LayoutOrder = 10,
		Parent = list,
	})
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

	-- En-tête : palier atteint, barre d'XP vers le prochain palier, bouton Premium.
	local header = create("Frame", {
		Size = UDim2.new(1, -8, 0, 74),
		BackgroundColor3 = Color3.fromRGB(80, 60, 170),
		LayoutOrder = 0,
		Parent = list,
	}, { corner(10) })
	local tiers = #BattlePass.Tiers
	label({
		Text = `{BattlePass.NAME}: tier {reached}/{tiers}`,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(0.6, -12, 0, 30),
		Position = UDim2.fromOffset(12, 6),
		Parent = header,
	})
	local into = if reached >= tiers
		then BattlePass.XP_PER_TIER
		else state.passXp - reached * BattlePass.XP_PER_TIER
	local bar = create("Frame", {
		BackgroundColor3 = Color3.fromRGB(40, 30, 90),
		Size = UDim2.new(0.6, -12, 0, 16),
		Position = UDim2.fromOffset(12, 44),
		Parent = header,
	}, { corner(8) })
	create("Frame", {
		BackgroundColor3 = GOLD,
		Size = UDim2.fromScale(math.clamp(into / BattlePass.XP_PER_TIER, 0, 1), 1),
		Parent = bar,
	}, { corner(8) })
	label({
		Text = if reached >= tiers
			then "MAX"
			else `{Format.number(into)}/{Format.number(BattlePass.XP_PER_TIER)} XP`,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
		Parent = bar,
	})
	local buy = button({
		Text = if premium then "Premium" elseif pass then `Premium R$ {pass.price}` else "Premium",
		BackgroundColor3 = if premium then GREY else GOLD,
		Size = UDim2.new(0.36, 0, 0, 50),
		Position = UDim2.new(0.62, 0, 0, 12),
		Parent = header,
	})
	buy.Activated:Connect(function()
		if not premium then
			Remotes.RequestPurchase:FireServer("pass", BattlePass.PASS_KEY)
		end
	end)

	for tier, info in BattlePass.Tiers do
		local row = create("Frame", {
			Size = UDim2.new(1, -8, 0, 66),
			BackgroundColor3 = if tier <= reached then CARD else Color3.fromRGB(95, 120, 170),
			LayoutOrder = tier,
			Parent = list,
		}, { corner(10) })
		label({
			Text = tostring(tier),
			Size = UDim2.new(0.1, 0, 1, 0),
			Parent = row,
		})
		for index, isPremium in { false, true } do
			local reward = if isPremium then info.premium else info.free
			local cell = create("Frame", {
				BackgroundColor3 = if isPremium
					then Color3.fromRGB(255, 190, 70)
					else Color3.fromRGB(90, 200, 120),
				BackgroundTransparency = 0.25,
				Size = UDim2.new(0.44, -4, 1, -10),
				Position = UDim2.new(0.1 + 0.45 * (index - 1), 0, 0, 5),
				Parent = row,
			}, { corner(8) })
			local iconName, text = Rewards.describe(reward)
			local petInfo = if reward.pet then GameData.Pets[reward.pet] else nil
			if petInfo then
				text = petInfo.name
			end
			-- Un pet en récompense : le vrai pet en 3D (test du 20/12 : une patte noire).
			if reward.pet and petInfo then
				petPreview(reward.pet, nil, {
					Size = UDim2.fromOffset(46, 46),
					Position = UDim2.new(0, 2, 0.5, -23),
					Parent = cell,
				})
			else
				icon(iconName, "", {
					Size = UDim2.fromOffset(38, 38),
					Position = UDim2.new(0, 6, 0.5, -19),
					Parent = cell,
				})
			end
			label({
				Text = text,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(0.6, -48, 1, -6),
				Position = UDim2.new(0, 48, 0, 3),
				Parent = cell,
			})
			local taken = table.find(state.passClaimed, BattlePass.key(tier, isPremium)) ~= nil
			local locked = tier > reached or (isPremium and not premium)
			local claim = button({
				Text = if taken then "Done" elseif locked then "Locked" else "Claim!",
				BackgroundColor3 = if taken or locked then GREY else GREEN,
				Size = UDim2.new(0.38, -6, 0.7, 0),
				Position = UDim2.new(0.62, 0, 0.15, 0),
				Parent = cell,
			})
			claim.Activated:Connect(function()
				if not taken and not locked then
					Remotes.ClaimPassTier:FireServer(tier, isPremium)
				end
			end)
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
-- rareté (les pets pas encore trouvés sont des ronds gris avec « ? »).
local function renderIndex()
	local list = panelLists.index
	if not list then
		return
	end
	clearList(list)
	local found = PetIndex.count(state.index)
	-- Le pet admin n'est montré qu'aux admins (demande de Nephos du 16/12).
	local isAdmin = player:GetAttribute("IsAdmin") == true
	local total = 0
	for _, petId in PetIndex.Order do
		if isAdmin or not PetIndex.isAdminPet(petId) then
			total += 1
		end
	end

	local header = create("Frame", {
		Size = UDim2.new(1, -8, 0, 74),
		BackgroundColor3 = Color3.fromRGB(80, 60, 170),
		LayoutOrder = 0,
		Parent = list,
	}, { corner(10) })
	label({
		Text = `Discovered {found}/{total}   ·   +{PetIndex.luck(state.index)}% luck`,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -24, 0, 30),
		Position = UDim2.fromOffset(12, 6),
		Parent = header,
	})
	local bar = create("Frame", {
		BackgroundColor3 = Color3.fromRGB(40, 30, 90),
		Size = UDim2.new(1, -24, 0, 16),
		Position = UDim2.fromOffset(12, 44),
		Parent = header,
	}, { corner(8) })
	create("Frame", {
		BackgroundColor3 = GOLD,
		Size = UDim2.fromScale(math.clamp(found / math.max(1, PetIndex.FREE_TOTAL), 0, 1), 1),
		Parent = bar,
	}, { corner(8) })

	-- Paliers : ceux qu'on peut prendre, puis le prochain (verrouillé).
	local order = 1
	local nextShown = false
	for number, milestone in PetIndex.Milestones do
		local taken = table.find(state.indexClaimed, number) ~= nil
		local ready = found >= milestone.count
		if taken or (not ready and nextShown) then
			continue
		end
		if not ready then
			nextShown = true
		end
		local card = row(list, order)
		order += 1
		local iconName, text = Rewards.describe(milestone.reward)
		icon(iconName, "", {
			Size = UDim2.fromOffset(44, 44),
			Position = UDim2.new(0, 10, 0.5, -22),
			Parent = card,
		})
		label({
			Text = `Discover {milestone.count} pets: {text}`,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.68, -64, 1, -8),
			Position = UDim2.new(0, 62, 0, 4),
			Parent = card,
		})
		local claim = button({
			Text = if ready then "Claim!" else `{found}/{milestone.count}`,
			BackgroundColor3 = if ready then GREEN else GREY,
			Size = UDim2.fromScale(0.28, 0.66),
			Position = UDim2.fromScale(0.7, 0.17),
			Parent = card,
		})
		claim.Activated:Connect(function()
			if ready then
				Remotes.ClaimIndexReward:FireServer(number)
			end
		end)
	end

	-- Tous les pets, partie par partie.
	local sections: { [string]: Frame } = {}
	for rank, name in PetIndex.SECTIONS do
		local color = if name == "Bonus"
			then GOLD
			else (GameData.Rarities[name] and GameData.Rarities[name].color or Color3.new(
				1,
				1,
				1
			))
		label({
			Text = if name == "Bonus" then "Bonus (Robux, not needed for rewards)" else name,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -8, 0, 28),
			LayoutOrder = 100 + rank * 2,
			Parent = list,
		})
		sections[name] = create("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -8, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 101 + rank * 2,
			Parent = list,
		}, {
			create("UIGridLayout", {
				CellSize = UDim2.fromOffset(84, 100),
				CellPadding = UDim2.fromOffset(6, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
	end
	for position, petId in PetIndex.Order do
		if not isAdmin and PetIndex.isAdminPet(petId) then
			continue
		end
		local pet = GameData.Pets[petId]
		local known = state.index[petId] == true
		local cell = create("Frame", {
			BackgroundColor3 = if known then CARD else Color3.fromRGB(95, 120, 170),
			LayoutOrder = position,
			Parent = sections[PetIndex.sectionOf(petId)],
		}, { corner(10), create("UIStroke", { Color = DARK, Thickness = 2 }) })
		local disc = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 8),
			Size = UDim2.fromOffset(54, 54),
			BackgroundColor3 = if known
				then pet.color:Lerp(Color3.new(1, 1, 1), 0.6)
				else Color3.fromRGB(150, 160, 195),
			Parent = cell,
		}, {
			create("UICorner", { CornerRadius = UDim.new(1, 0) }),
			create("UIStroke", {
				Color = if known
					then GameData.Rarities[pet.rarity].color
					else Color3.fromRGB(40, 40, 60),
				Thickness = 3,
			}),
		})
		-- Le pet en 3D ; pas encore trouvé : sa silhouette noire (19/12, plus de « ? »).
		-- Sur téléphone, seuls les pets trouvés sont en 3D (test du 19/12 : 128 images 3D
		-- d'un coup, c'est lourd) ; les autres ont un cadenas.
		if known or not UserInputService.TouchEnabled then
			petPreview(petId, nil, {
				Size = UDim2.fromScale(1.15, 1.15),
				Position = UDim2.fromScale(-0.075, -0.075),
				Parent = disc,
			}, known)
		else
			icon("lock", "", {
				Size = UDim2.fromScale(0.6, 0.6),
				Position = UDim2.fromScale(0.2, 0.2),
				Parent = disc,
			})
		end
		local name = label({
			Text = if known then pet.name else "???",
			TextWrapped = true,
			Size = UDim2.new(1, -6, 0, 30),
			Position = UDim2.new(0, 3, 0, 66),
			Parent = cell,
		})
		create("UITextSizeConstraint", { MaxTextSize = 14, Parent = name })
	end
end

-- Fenêtre des titres (16/12) : un titre par ligne, avec comment l'avoir et le bouton.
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
		local card = row(list, index)
		local owned = Titles.has(title, state.level, state.titles)
		local worn = state.title == title.id
		label({
			Text = `[ {title.text} ]`,
			TextColor3 = title.color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.62, -12, 0.5, 0),
			Position = UDim2.new(0, 14, 0.08, 0),
			Parent = card,
		})
		local pass = if title.pass then Monetization.getPass(title.pass) else nil
		label({
			Text = if owned then "Unlocked" else Titles.describe(title, state, pass and pass.name),
			TextColor3 = Color3.fromRGB(230, 240, 255),
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.62, -12, 0.36, 0),
			Position = UDim2.new(0, 14, 0.56, 0),
			Parent = card,
		})
		local canBuyPass = not owned and pass ~= nil
		local action = button({
			Text = if worn
				then "Worn"
				elseif owned then "Wear"
				elseif pass then "Get pass"
				else "Locked",
			-- « Worn » en bleu : on ne le confond plus avec « Locked » (contrôle du 20/12).
			BackgroundColor3 = if worn
				then Color3.fromRGB(70, 150, 230)
				elseif owned or canBuyPass then GREEN
				else GREY,
			Size = UDim2.fromScale(0.28, 0.64),
			Position = UDim2.fromScale(0.69, 0.18),
			Parent = card,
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

local function renderCurrent()
	if currentPanel == "pets" then
		renderPets()
	elseif currentPanel == "upgrades" then
		renderUpgrades()
	elseif currentPanel == "shop" then
		renderShop()
	elseif currentPanel == "skins" then
		renderSkins()
	elseif currentPanel == "trails" then
		renderTrails()
	elseif currentPanel == "casino" then
		renderCasino()
	elseif currentPanel == "fuse" then
		renderFuse()
	elseif currentPanel == "temple" then
		renderTemple()
	elseif currentPanel == "wheel" then
		renderWheel()
	elseif currentPanel == "donate" then
		renderDonate()
	elseif currentPanel == "admin" then
		renderAdminPets()
	elseif currentPanel == "daily" then
		renderDaily()
	elseif currentPanel == "gifts" then
		renderGifts()
	elseif currentPanel == "codes" then
		renderCodes()
	elseif currentPanel == "settings" then
		renderSettings()
	elseif currentPanel == "quests" then
		renderQuests()
	elseif currentPanel == "battlepass" then
		renderBattlePass()
	elseif currentPanel == "index" then
		renderIndex()
	elseif currentPanel == "titles" then
		renderTitles()
	end
end

-- Appelés quand une fenêtre s'ouvre ou se ferme (nil = plus de fenêtre).
local panelChanged: { (string?) -> () } = {}

local function openPanel(name: string?)
	if currentPanel == name then
		name = nil -- recliquer sur le bouton referme la fenêtre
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

local function makePanel(name: string, title: string): Frame
	local panel = create("Frame", {
		Name = name,
		-- Le haut du panneau reste sous la fenêtre du chat (en haut à gauche),
		-- et le bas au-dessus de la barre de la route.
		-- Sur téléphone le chat est replié : on peut monter le panneau.
		AnchorPoint = Vector2.new(0.5, 0),
		-- Test sur téléphone du 15/12 : la roue était coupée. Sur téléphone, les fenêtres
		-- prennent presque toute la hauteur.
		-- Test PC du 15/12 au soir : la liste de l'Index ne montrait que 180 px. Sur PC, la
		-- fenêtre commence sous la barre de Boost et descend presque en bas (la barre
		-- d'objets est cachée quand une fenêtre est ouverte).
		Position = UDim2.new(0.5, 0, 0, if UserInputService.TouchEnabled then 70 else 164),
		Size = UDim2.new(0.55, 0, 1, if UserInputService.TouchEnabled then -140 else -185),
		BackgroundColor3 = PANEL,
		Visible = false,
		Parent = screen,
	}, {
		corner(20),
		create("UIStroke", { Color = DARK, Thickness = 4 }),
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 215)),
			Rotation = 90,
		}),
		create(
			"UISizeConstraint",
			{ MinSize = Vector2.new(320, 260), MaxSize = Vector2.new(720, 560) }
		),
	})
	-- Bandeau de titre qui dépasse en haut.
	local banner = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0.6, 0, 0, 48),
		BackgroundColor3 = BANNER,
		Parent = panel,
	}, {
		corner(14),
		create("UIStroke", { Color = DARK, Thickness = 4 }),
	})
	label({
		Text = title,
		Size = UDim2.new(1, -20, 1, -10),
		Position = UDim2.new(0, 10, 0, 5),
		Parent = banner,
	})
	-- Bouton rond pour fermer, sur le coin.
	local close = button({
		Text = "X",
		BackgroundColor3 = RED,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(46, 46),
		Position = UDim2.new(1, -6, 0, 6),
		Parent = panel,
	})
	local round = close:FindFirstChildOfClass("UICorner")
	if round then
		round.CornerRadius = UDim.new(1, 0)
	end
	close.Activated:Connect(function()
		openPanel(nil)
	end)
	local list = create("ScrollingFrame", {
		Size = UDim2.new(1, -24, 1, -96),
		Position = UDim2.new(0, 12, 0, 84),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, {
		create(
			"UIListLayout",
			{ Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }
		),
	})
	panels[name] = panel
	panelLists[name] = list
	return panel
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
local function panelHint(panel: Frame, text: string)
	-- Sur 2 lignes s'il le faut (sur téléphone, la phrase était coupée).
	label({
		TextWrapped = true,
		Text = text,
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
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
	local hub = piece({
		Name = "Moyeu",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 1.5, 1.5),
		CFrame = CFrame.new(0, 0, 0.32) * flat,
		Color = GOLD,
	})
	piece({
		Name = "Bord",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, WHEEL_RADIUS * 2 + 1, WHEEL_RADIUS * 2 + 1),
		CFrame = CFrame.new(0, 0, -0.3) * flat,
		Color = DARK,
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
			Color = if k % 2 == 0 then GOLD else Color3.new(1, 1, 1),
			Material = Enum.Material.Neon,
		})
	end
	model.PrimaryPart = hub
	model.Parent = view
	wheelModel = model
	wheelBase = model:GetPivot()
end

-- Place la roue et ses icônes selon wheelAngle.
local function placeWheel()
	local model = wheelModel
	if model then
		model:PivotTo(CFrame.Angles(0, 0, -math.rad(wheelAngle)) * wheelBase)
	end
	local step = 360 / #LuckyWheel.Segments
	for index, icon in wheelIcons do
		local angle = (index - 1) * step + wheelAngle
		local a = math.rad(angle)
		icon.Position =
			UDim2.new(0.5, math.sin(a) * WHEEL_ICON_RADIUS, 0.5, -math.cos(a) * WHEEL_ICON_RADIUS)
		icon.Rotation = angle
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
	local panel = makePanel("wheel", "Lucky Wheel")
	panelHint(panel, "Spin for rare rewards! Every reward and its odds are below.")
	-- Test Studio du 15/12 : sur un écran de 1350 x 662, la roue était coupée et SPIN! caché.
	-- La fenêtre de la roue monte plus haut que les autres, et les boutons sont à côté de la
	-- roue (plus en dessous) : tout tient sans faire défiler, même sur téléphone.
	if not UserInputService.TouchEnabled then
		panel.Position = UDim2.new(0.5, 0, 0, 200)
		panel.Size = UDim2.new(0.55, 0, 1, -300)
	end
	local list = panelLists.wheel
	wheelLockedLabel = label({
		Text = "The Lucky Wheel is not available in your country.",
		TextWrapped = true,
		Size = UDim2.new(1, -8, 0, 60),
		LayoutOrder = 0,
		Visible = false,
		Parent = list,
	})
	local holder = create("Frame", {
		Size = UDim2.new(1, -8, 0, WHEEL_PIXELS + 16),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = list,
	})
	local view = create("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.3, 0, 0, 14),
		Size = UDim2.fromOffset(WHEEL_PIXELS, WHEEL_PIXELS),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(215, 215, 215),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(0, -0.3, -1),
		Parent = holder,
	})
	local camera = Instance.new("Camera")
	camera.FieldOfView = WHEEL_FOV
	camera.CFrame = CFrame.lookAt(
		Vector3.new(0, 0, WHEEL_HALF_VIEW / math.tan(math.rad(WHEEL_FOV / 2))),
		Vector3.zero
	)
	camera.Parent = view
	view.CurrentCamera = camera
	buildWheelScene(view)
	for index, segment in LuckyWheel.Segments do
		wheelIcons[index] = icon(segment.icon, "", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(38, 38),
			ZIndex = 3,
			Parent = view,
		})
	end
	-- Flèche fixe en haut.
	-- (Un carré rouge tourné, la pointe en bas : plus de symbole « ▼ ».)
	create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(26, 26),
		Rotation = 45,
		BackgroundColor3 = RED,
		ZIndex = 4,
		Parent = view,
	}, {
		create("UICorner", { CornerRadius = UDim.new(0, 4) }),
		create("UIStroke", { Color = DARK, Thickness = 3 }),
	})
	placeWheel()

	-- Boutons à droite de la roue : SPIN!, tours restants, achats.
	local controls = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.new(0.38, 0, 0, 230),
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
		Size = UDim2.new(1, 0, 0, 100),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = controls,
	})
	local spinButton = button({
		Text = "SPIN!",
		Size = UDim2.new(1, 0, 0, 64),
		Parent = spinRow,
	})
	wheelSpinButton = spinButton
	wheelSpinsLabel = label({
		Text = "",
		Size = UDim2.new(1, 0, 0, 28),
		Position = UDim2.fromOffset(0, 70),
		Parent = spinRow,
	})
	spinButton.Activated:Connect(function()
		if wheelBusy then
			return
		end
		if state.spins <= 0 then
			showToast("No spins left: get more with the buttons below!")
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
		Size = UDim2.new(1, 0, 0, 104),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = controls,
	})
	for index, key in { "spin1", "spin5" } do
		local product = Monetization.getProduct(key)
		if product then
			local buy = button({
				Text = `{if key == "spin5" then "5 Spins" else "1 Spin"}  ·  R$ {product.price}`,
				BackgroundColor3 = Color3.fromRGB(40, 180, 90),
				Size = UDim2.new(1, 0, 0, 46),
				Position = UDim2.fromOffset(0, (index - 1) * 54),
				Parent = buyRow,
			})
			buy.Activated:Connect(function()
				Remotes.RequestPurchase:FireServer("product", key)
			end)
		end
	end

	local oddsTitle = label({
		Text = "Rewards and odds",
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -8, 0, 30),
		LayoutOrder = 4,
		Parent = list,
	})
	wheelParts = { holder, oddsTitle }
	-- Les cases de la plus fréquente à la plus rare.
	local sorted = table.clone(LuckyWheel.Segments)
	table.sort(sorted, function(a: LuckyWheel.Segment, b: LuckyWheel.Segment): boolean
		return a.weight > b.weight
	end)
	for index, segment in sorted do
		local line = create("Frame", {
			Size = UDim2.new(1, -8, 0, 40),
			BackgroundColor3 = CARD,
			LayoutOrder = 4 + index,
			Parent = list,
		}, { corner(10) })
		create("Frame", {
			Size = UDim2.fromOffset(14, 28),
			Position = UDim2.fromOffset(8, 6),
			BackgroundColor3 = segment.color,
			Parent = line,
		}, { corner(6), create("UIStroke", { Color = DARK, Thickness = 2 }) })
		local detail = segment.detail
		if segment.id == "luckyCat" or segment.id == "jackpot" then
			local petId = if segment.id == "jackpot"
				then LuckyWheel.JACKPOT_PET
				else LuckyWheel.LUCKY_PET
			detail ..= `, +{GameData.Pets[petId].luck}% luck`
		end
		label({
			Text = `{segment.name}: {detail}`,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.78, -30, 0.7, 0),
			Position = UDim2.new(0, 30, 0.15, 0),
			Parent = line,
		})
		label({
			Text = LuckyWheel.percent(segment),
			TextColor3 = GOLD,
			TextXAlignment = Enum.TextXAlignment.Right,
			Size = UDim2.new(0.2, -8, 0.7, 0),
			Position = UDim2.new(0.8, 0, 0.15, 0),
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
				segment.color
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
	local panel = makePanel("donate", "Donations")
	panelHint(panel, "Support Steal a Chest and climb the Top Donators board!")
end

local function buildAdminPanel()
	local panel = makePanel("admin", "Admin")
	panelHint(panel, "Same as the ! chat commands. Player: me, all, or a name.")
	local list = panelLists.admin
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local function rowFrame(height: number): Frame
		return create("Frame", {
			Size = UDim2.new(1, -8, 0, height),
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(),
			Parent = list,
		})
	end
	local function textBox(props: { [string]: any }): TextBox
		local base: { [string]: any } = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			TextColor3 = DARK,
			PlaceholderColor3 = GREY,
			Font = FONT,
			TextScaled = true,
			ClearTextOnFocus = false,
			Text = "",
		}
		for key, value in props do
			base[key] = value
		end
		return create("TextBox", base, {
			corner(10),
			create("UIStroke", {
				Color = DARK,
				Thickness = 2,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			create("UIPadding", {
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 8),
				PaddingTop = UDim.new(0, 4),
				PaddingBottom = UDim.new(0, 4),
			}),
		})
	end
	local function title(text: string)
		label({
			Text = text,
			TextColor3 = GOLD,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -8, 0, 28),
			LayoutOrder = nextOrder(),
			Parent = list,
		})
	end
	local function grid(cellWidth: number): Frame
		local frame = create("Frame", {
			Size = UDim2.new(1, -8, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(),
			Parent = list,
		}, {
			create("UIGridLayout", {
				CellSize = UDim2.fromOffset(cellWidth, 40),
				CellPadding = UDim2.fromOffset(6, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		return frame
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
			Parent = parent,
		})
		-- Même taille de texte pour tous (capture du 15/12 : « Town » petit, « VIP » énorme).
		create("UITextSizeConstraint", { MaxTextSize = 18, Parent = b })
		-- Texte foncé sur les boutons clairs (jaune, bleu clair) : blanc illisible avant.
		if color.R * 0.3 + color.G * 0.59 + color.B * 0.11 > 0.65 then
			b.TextColor3 = Color3.fromRGB(35, 30, 45)
			local stroke = b:FindFirstChildOfClass("UIStroke")
			if stroke and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
				stroke.Enabled = false
			end
		end
		b.Activated:Connect(function()
			adminSend(command())
		end)
		return b
	end

	-- Joueur visé.
	local targetRow = rowFrame(44)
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
	local coinsRow = rowFrame(44)
	local amountBox = textBox({
		Text = "1000000",
		PlaceholderText = "amount",
		Size = UDim2.new(0.48, 0, 1, 0),
		Parent = coinsRow,
	})
	local giveCoins = commandButton(coinsRow, "Give coins", GOLD, function()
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
	local levelRow = rowFrame(44)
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
	local petRow = rowFrame(44)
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
		BackgroundColor3 = Color3.fromRGB(255, 200, 50),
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
		Size = UDim2.new(1, -8, 0, 0),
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
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})

	-- Tout le HUD est dessiné pour un écran de 1280 x 720 ; on le réduit sur les petits
	-- écrans (téléphones) pour que rien ne se chevauche.
	local uiScale = create("UIScale", { Parent = screen })
	local function updateScale()
		local camera = Workspace.CurrentCamera
		if camera then
			local size = camera.ViewportSize
			-- Sur écran tactile, on garde des boutons assez gros pour le doigt.
			local floor = if UserInputService.TouchEnabled then 0.62 else 0.5
			uiScale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), floor, 1)
		end
	end
	updateScale()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end

	-- Pastille (fond coloré arrondi, contour sombre) pour les infos du HUD.
	local function pill(props: { [string]: any }, color: Color3): TextLabel
		local l = label(props)
		l.BackgroundTransparency = 0
		l.BackgroundColor3 = color
		create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = l })
		create("UIPadding", {
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 3),
			PaddingBottom = UDim.new(0, 3),
			Parent = l,
		})
		-- Contour de la pastille (le texte a déjà le sien).
		-- (le cadre compense le UIPadding pour couvrir toute la pastille)
		local holder = create("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-14, -3),
			Size = UDim2.new(1, 28, 1, 6),
			Parent = l,
		}, {
			create("UICorner", { CornerRadius = UDim.new(1, 0) }),
			create(
				"UIStroke",
				{ Color = DARK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
			),
		})
		holder.ZIndex = 0
		return l
	end

	-- Barre de stat façon "simulateur" : grosse barre arrondie avec un motif de pois,
	-- un gros badge rond qui dépasse à gauche et un nombre bien épais.
	local function statBar(
		emoji: string,
		iconName: string,
		barColor: Color3,
		badgeColor: Color3,
		position: UDim2,
		parent: Instance
	): TextLabel
		local holder = create("Frame", {
			Position = position,
			Size = UDim2.fromOffset(270, 64),
			BackgroundTransparency = 1,
			Parent = parent,
		})
		local bar = create("Frame", {
			Position = UDim2.fromOffset(30, 10),
			Size = UDim2.new(1, -30, 0, 44),
			BackgroundColor3 = barColor,
			Parent = holder,
		}, {
			create("UICorner", { CornerRadius = UDim.new(1, 0) }),
			create("UIStroke", { Color = DARK, Thickness = 3 }),
			create("UIGradient", {
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 210)),
				Rotation = 90,
			}),
		})
		-- Motif de pois clairs dans la barre.
		for i = 0, 7 do
			create("Frame", {
				Size = UDim2.fromOffset(9, 9),
				Position = UDim2.new(0, 70 + i * 22, 0, if i % 2 == 0 then 8 else 25),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.75,
				Parent = bar,
			}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		local value = label({
			Text = "0",
			Position = UDim2.fromOffset(42, 4),
			Size = UDim2.new(1, -52, 1, -8),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = bar,
		})
		local stroke = value:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = 3
		end
		-- Badge rond qui dépasse.
		local badge = create("Frame", {
			Size = UDim2.fromOffset(64, 64),
			BackgroundColor3 = badgeColor,
			ZIndex = 2,
			Parent = holder,
		}, {
			create("UICorner", { CornerRadius = UDim.new(1, 0) }),
			create("UIStroke", { Color = DARK, Thickness = 3 }),
			create("UIGradient", {
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(210, 190, 160)),
				Rotation = 90,
			}),
		})
		icon(iconName, emoji, {
			Size = UDim2.new(1, -14, 1, -14),
			Position = UDim2.fromOffset(7, 7),
			ZIndex = 3,
			Parent = badge,
		})
		return value
	end

	-- Colonne de gauche, collée en bas de l'écran (le chat Roblox occupe le haut à gauche).
	local leftColumn = create("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -20),
		Size = UDim2.fromOffset(320, 372),
		BackgroundTransparency = 1,
		Parent = screen,
	})

	-- Boutons du menu, façon « Free Main HUD Kit » (liste de Nephos du 15/12) : deux rangées
	-- de gros boutons carrés, avec leur nom en dessous et une pastille rouge quand quelque
	-- chose attend le joueur (cadeau prêt, tours de roue).
	-- Sur PC, 3 colonnes de boutons (capture annotée de Nephos du 15/12 : les boutons de
	-- droite « au-dessus »). Sur téléphone, 2 rangées et le bouton « More ».
	local menuWide = UserInputService.TouchEnabled
	local menu = create("Frame", {
		Position = if menuWide then UDim2.fromOffset(4, 0) else UDim2.fromOffset(4, -176),
		Size = if menuWide then UDim2.fromOffset(312, 172) else UDim2.fromOffset(200, 348),
		BackgroundTransparency = 1,
		Parent = leftColumn,
	}, {
		create("UIGridLayout", {
			CellSize = UDim2.fromOffset(57, 84),
			CellPadding = if menuWide then UDim2.fromOffset(6, 4) else UDim2.fromOffset(12, 4),
			SortOrder = Enum.SortOrder.LayoutOrder,
			-- Les rangées partent du bas : la 1re rangée est juste au-dessus des pièces.
			StartCorner = Enum.StartCorner.BottomLeft,
		}),
	})
	-- Test sur téléphone du 15/12 : les 10 boutons prenaient un quart de l'écran. Sur
	-- téléphone, seuls les 4 principaux restent, les autres sont derrière « More ».
	local compact = UserInputService.TouchEnabled
	local SECONDARY = {
		index = true,
		titles = true,
		skins = true,
		wheel = true,
		daily = true,
		codes = true,
		gifts = true,
		settings = true,
	}
	local menuExpanded = false
	local menuCells: { [string]: Frame } = {}
	local menuBadges: { [string]: TextLabel } = {}
	for order, entry in
		{
			{
				name = "pets",
				iconName = "pets",
				emoji = "",
				text = "Pets",
				color = Color3.fromRGB(255, 150, 200),
			},
			{
				name = "upgrades",
				iconName = "upgrades",
				emoji = "",
				text = "Upgrades",
				color = Color3.fromRGB(255, 200, 90),
			},
			{
				name = "shop",
				iconName = "shop",
				emoji = "",
				text = "Shop",
				color = Color3.fromRGB(120, 220, 140),
			},
			{
				name = "casino",
				iconName = "base",
				emoji = "",
				text = "Base",
				color = Color3.fromRGB(255, 120, 120),
			},
			{
				name = "index",
				iconName = "star",
				emoji = "",
				text = "Index",
				color = Color3.fromRGB(255, 215, 80),
			},
			{
				name = "titles",
				iconName = "crown",
				emoji = "",
				text = "Titles",
				color = Color3.fromRGB(255, 140, 90),
			},
			{
				name = "skins",
				iconName = "gem",
				emoji = "",
				text = "Skins",
				color = Color3.fromRGB(170, 130, 255),
			},
			{
				name = "wheel",
				iconName = "wheel",
				emoji = "",
				text = "Spin",
				color = Color3.fromRGB(255, 120, 200),
			},
			{
				name = "daily",
				iconName = "calendar",
				emoji = "",
				text = "Daily",
				color = Color3.fromRGB(90, 190, 255),
			},
			{
				name = "codes",
				iconName = "codes",
				emoji = "",
				text = "Codes",
				color = Color3.fromRGB(80, 210, 200),
			},
			{
				name = "gifts",
				iconName = "gift",
				emoji = "",
				text = "Rewards",
				color = Color3.fromRGB(255, 170, 70),
			},
			{
				name = "settings",
				iconName = "gear",
				emoji = "",
				text = "Settings",
				color = Color3.fromRGB(160, 170, 190),
			},
		}
	do
		local cell = create("Frame", {
			BackgroundTransparency = 1,
			LayoutOrder = order,
			Parent = menu,
		})
		local b = button({
			Text = "",
			BackgroundColor3 = entry.color,
			Size = UDim2.fromOffset(57, 57),
			Parent = cell,
		})
		-- Reflet clair en haut du bouton (style du kit).
		create("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.7,
			Size = UDim2.new(1, -10, 0.32, 0),
			Position = UDim2.fromOffset(5, 3),
			Parent = b,
		}, { corner(8) })
		local picture = icon(entry.iconName, entry.emoji, {
			Size = UDim2.fromOffset(42, 42),
			Position = UDim2.new(0.5, -21, 0.5, -21),
			Parent = b,
		})
		-- Nom à peine plus large que le bouton, même taille de texte pour tous (capture du
		-- 15/12 : « Upgrades » plus petit, « Rewards » et « Settings » qui se touchaient).
		local name = label({
			Text = entry.text,
			Size = UDim2.new(1, 4, 0, 20),
			Position = UDim2.new(0, -2, 0, 59),
			Parent = cell,
		})
		create("UITextSizeConstraint", { MaxTextSize = 14, Parent = name })
		local badge = label({
			Text = "!",
			BackgroundTransparency = 0,
			BackgroundColor3 = RED,
			Size = UDim2.fromOffset(24, 24),
			Position = UDim2.fromOffset(40, -6),
			ZIndex = 5,
			Visible = false,
			Parent = cell,
		})
		create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = badge })
		-- L'icône penche un peu quand la souris passe dessus.
		b.MouseEnter:Connect(function()
			TweenService:Create(picture, TweenInfo.new(0.15), { Rotation = -10 }):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(picture, TweenInfo.new(0.15), { Rotation = 0 }):Play()
		end)
		b.Activated:Connect(function()
			openPanel(entry.name)
		end)
		menuCells[entry.name] = cell
		menuBadges[entry.name] = badge
		if compact and SECONDARY[entry.name] then
			cell.LayoutOrder = order + 10
		end
	end
	local spinsBadge = menuBadges.wheel

	-- Bouton « More » (téléphone seulement) : montre ou cache les boutons secondaires.
	local moreBadge: TextLabel? = nil
	local function applyMenu()
		-- Téléphone : « More » ouvert = 7 colonnes au lieu de 3, sur 2 rangées, pour que les
		-- boutons en plus ne descendent pas sur le joystick.
		if compact then
			menu.Size = if menuExpanded
				then UDim2.fromOffset(460, 260)
				else UDim2.fromOffset(200, 260)
		end
		for name, cell in menuCells do
			local shown = not compact or not SECONDARY[name] or menuExpanded
			if name == "wheel" then
				shown = shown and wheelAllowed()
			end
			cell.Visible = shown
		end
	end
	if compact then
		local cell = create("Frame", { BackgroundTransparency = 1, LayoutOrder = 5, Parent = menu })
		local b = button({
			Text = "",
			BackgroundColor3 = Color3.fromRGB(120, 130, 160),
			Size = UDim2.fromOffset(57, 57),
			Parent = cell,
		})
		local sign = icon("more", "", {
			Size = UDim2.fromOffset(42, 42),
			Position = UDim2.new(0.5, -21, 0.5, -21),
			Parent = b,
		})
		label({
			Text = "More",
			Size = UDim2.new(1, 4, 0, 20),
			Position = UDim2.new(0, -2, 0, 59),
			Parent = cell,
		})
		local badge = label({
			Text = "!",
			BackgroundTransparency = 0,
			BackgroundColor3 = RED,
			Size = UDim2.fromOffset(24, 24),
			Position = UDim2.fromOffset(40, -6),
			ZIndex = 5,
			Visible = false,
			Parent = cell,
		})
		create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = badge })
		moreBadge = badge
		b.Activated:Connect(function()
			menuExpanded = not menuExpanded
			sign.Rotation = if menuExpanded then 90 else 0
			applyMenu()
		end)
	end
	applyMenu()

	-- Pastilles « ! » du Daily et des Rewards, et comptes à rebours des fenêtres ouvertes.
	task.spawn(function()
		while true do
			if synced then
				local dailyReady = dailyStatus()
				menuBadges.daily.Visible = dailyReady
				local gifts = readyGifts()
				menuBadges.gifts.Visible = gifts > 0
				menuBadges.gifts.Text = tostring(gifts)
				local indexCount = indexReady()
				menuBadges.index.Visible = indexCount > 0
				menuBadges.index.Text = tostring(indexCount)
				-- Sur téléphone, « More » montre une pastille si un bouton caché en a une.
				local more = moreBadge
				if more then
					more.Visible = not menuExpanded
						and (
							dailyReady
							or gifts > 0
							or indexCount > 0
							or (state.spins > 0 and wheelAllowed())
						)
				end
			end
			refreshTimers()
			task.wait(1)
		end
	end)
	player:GetAttributeChangedSignal("GiftsClaimed"):Connect(function()
		if currentPanel == "gifts" then
			refreshTimers()
		end
	end)

	-- Pièces et revenu à gauche, sous les boutons.
	local coinsLabel = statBar(
		"",
		"coins",
		Color3.fromRGB(60, 150, 245),
		GOLD,
		UDim2.fromOffset(0, 180),
		leftColumn
	)
	local incomeLabel = statBar(
		"",
		"income",
		Color3.fromRGB(70, 200, 110),
		Color3.fromRGB(255, 255, 255),
		UDim2.fromOffset(0, 248),
		leftColumn
	)

	-- Lucky Hour (16/12) : compte à rebours, à la place du nom de la zone (la barre des
	-- mondes en haut le montre déjà). Doré pendant l'événement.
	local zoneLabel = pill({
		Text = "",
		Position = UDim2.fromOffset(8, 324),
		Size = UDim2.fromOffset(166, 30),
		Parent = leftColumn,
	}, Color3.fromRGB(120, 100, 200))
	-- Chance totale des pets équipés (meilleurs loots dans les coffres).
	local luckLabel = pill({
		Text = "Luck x1",
		Position = UDim2.fromOffset(218, 324),
		Size = UDim2.fromOffset(100, 30),
		Parent = leftColumn,
	}, Color3.fromRGB(60, 170, 90))
	-- Trèfle devant le texte (test du 15/12 : « x1.2 » tout seul n'était pas clair).
	-- Trèfle à gauche de la pastille, en dehors (dedans, il cachait le « L » de « Luck »).
	local luckClover = icon("luck", "", {
		Position = UDim2.fromOffset(184, 325),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = 3,
		Parent = leftColumn,
	})
	-- Téléphone (capture de Nephos du 15/12 : « le menu est horrible sur tel ») : tout en haut
	-- à gauche, loin du joystick. Pièces et revenu en haut, la chance dessous, puis les
	-- boutons du menu sur 3 colonnes. La zone est cachée (la barre des mondes la montre déjà).
	if UserInputService.TouchEnabled then
		leftColumn.AnchorPoint = Vector2.new(0, 0)
		leftColumn.Position = UDim2.fromOffset(8, 4)
		-- Le cadre de chaque barre est l'enfant direct de la colonne.
		local function holderOf(item: Instance): GuiObject?
			local current: Instance? = item
			while current and current.Parent ~= leftColumn do
				current = current.Parent
			end
			return if current and current:IsA("GuiObject") then current else nil
		end
		local coinsHolder = holderOf(coinsLabel)
		local incomeHolder = holderOf(incomeLabel)
		if coinsHolder then
			coinsHolder.Position = UDim2.fromOffset(0, 0)
		end
		if incomeHolder then
			incomeHolder.Position = UDim2.fromOffset(0, 66)
		end
		zoneLabel.Position = UDim2.fromOffset(154, 134)
		zoneLabel.Size = UDim2.fromOffset(150, 30)
		luckClover.Position = UDim2.fromOffset(10, 135)
		luckLabel.Position = UDim2.fromOffset(46, 134)
		menu.Position = UDim2.fromOffset(4, 176)
		menu.Size = UDim2.fromOffset(200, 260)
		local grid = menu:FindFirstChildOfClass("UIGridLayout")
		if grid then
			grid.StartCorner = Enum.StartCorner.TopLeft
			grid.CellPadding = UDim2.fromOffset(8, 4)
		end
		-- Près d'un œuf, le menu se cache : il couvrait le début du premier bouton Hatch.
		local nearEggs: { [ProximityPrompt]: boolean } = {}
		ProximityPromptService.PromptShown:Connect(function(prompt)
			if prompt:GetAttribute("EggId") ~= nil then
				nearEggs[prompt] = true
				menu.Visible = false
			end
		end)
		ProximityPromptService.PromptHidden:Connect(function(prompt)
			nearEggs[prompt] = nil
			menu.Visible = next(nearEggs) == nil
		end)
	end

	-- Boost x2 en cours et coffre porté, en haut au centre, sous la barre de la route et la
	-- barre de niveau (demande de Nephos du 15/12 : « ces 2 barres en haut »).
	local boostLabel = pill({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 98),
		Size = UDim2.fromOffset(200, 32),
		Visible = false,
		Parent = screen,
	}, Color3.fromRGB(255, 150, 40))
	local carryLabel = pill({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 138),
		Size = UDim2.fromOffset(380, 36),
		Visible = false,
		Parent = screen,
	}, Color3.fromRGB(190, 120, 60))
	if UserInputService.TouchEnabled then
		-- Sur téléphone, à droite (au milieu, il cachait le bouton « More »).
		carryLabel.AnchorPoint = Vector2.new(1, 0)
		carryLabel.Position = UDim2.new(1, -100, 0, 98)
		carryLabel.Size = UDim2.fromOffset(300, 36)
	end

	-- Barre de niveau, en haut sous la barre de la route (demande de Nephos du 15/12 :
	-- « un système de level up »). Le badge montre le niveau, la barre l'XP.
	local levelBar = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 14, 0, 62),
		Size = UDim2.fromOffset(280, 24),
		BackgroundColor3 = Color3.fromRGB(60, 40, 110),
		Parent = screen,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = DARK, Thickness = 3 }),
	})
	local levelFill = create("Frame", {
		BackgroundColor3 = Color3.fromRGB(120, 230, 255),
		Size = UDim2.fromScale(0, 1),
		Parent = levelBar,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local levelText = label({
		Text = "0/0 XP",
		Size = UDim2.new(1, -40, 1, -4),
		Position = UDim2.fromOffset(34, 2),
		ZIndex = 3,
		Parent = levelBar,
	})
	local levelBadge = label({
		Text = "1",
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(170, 120, 255),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(40, 40),
		ZIndex = 4,
		Parent = levelBar,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = levelBadge })
	create("UIStroke", {
		Color = DARK,
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = levelBadge,
	})
	local function refreshLevel()
		levelBadge.Text = tostring(state.level)
		if state.level >= Levels.MAX_LEVEL then
			levelFill.Size = UDim2.fromScale(1, 1)
			levelText.Text = "MAX LEVEL"
			return
		end
		local need = Levels.xpToNext(state.level)
		TweenService:Create(levelFill, TweenInfo.new(0.3), {
			Size = UDim2.fromScale(math.clamp(state.xp / need, 0.04, 1), 1),
		}):Play()
		levelText.Text = `Level {state.level}  {Format.number(state.xp)}/{Format.number(need)} XP`
	end
	refreshLevel()
	Remotes.StateUpdated.OnClientEvent:Connect(function()
		task.defer(refreshLevel)
	end)
	-- Grand « LEVEL UP! » au milieu de l'écran.
	Remotes.LevelUp.OnClientEvent:Connect(function(level: number)
		local popup = label({
			-- Juste sous la barre de niveau (au milieu, il cachait les récompenses).
			Text = `LEVEL UP! Level {level}`,
			TextColor3 = GOLD,
			-- Par-dessus la barre de niveau (en dessous, il cachait le Boost).
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(120, 60, 200),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 14, 0, 58),
			Size = UDim2.fromOffset(300, 32),
			ZIndex = 20,
			Parent = screen,
		})
		local scale = create("UIScale", { Scale = 0.3, Parent = popup })
		TweenService:Create(
			scale,
			TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
		bounce(levelBadge)
		task.delay(2, function()
			TweenService
				:Create(
					popup,
					TweenInfo.new(0.4),
					{ TextTransparency = 1, BackgroundTransparency = 1 }
				)
				:Play()
			task.wait(0.45)
			popup:Destroy()
		end)
	end)

	-- Barre de progression de la route (en haut) : un rond par monde, et un repère qui avance
	-- avec le joueur (distance depuis la ville en mètres).
	local routeLength = GameData.WORLD_SIZE * GameData.WORLD_COUNT
	local function meters(n: number): string
		if n >= 1000 then
			return string.format("%.1fkm", math.floor(n / 100) / 10)
		end
		return `{math.floor(n)}m`
	end
	-- En haut au centre (demande de Nephos du 15/12).
	local progress = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(600, 22),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = screen,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = DARK, Thickness = 3 }),
		create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 210, 90)),
				ColorSequenceKeypoint.new(0.45, Color3.fromRGB(250, 225, 60)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 150, 50)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 70, 70)),
			}),
		}),
	})
	-- Sur téléphone, le HUD est grossi : on raccourcit la barre pour qu'elle ne touche pas
	-- les pièces (en haut à gauche sur téléphone) ni les boutons de droite.
	local function fitRoadBar()
		if not UserInputService.TouchEnabled then
			return
		end
		-- Taille réelle du HUD (sans les encoches des téléphones), pas celle de la caméra.
		local canvasWidth = screen.AbsoluteSize.X / uiScale.Scale
		progress.Size = UDim2.fromOffset(math.clamp(canvasWidth - 700, 220, 600), 22)
	end
	fitRoadBar()
	uiScale:GetPropertyChangedSignal("Scale"):Connect(fitRoadBar)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRoadBar)
	local bubbles: { { frame: Frame, text: TextLabel, lock: GuiObject, world: GameData.WorldInfo } } =
		{}
	for _, world in GameData.Worlds do
		if world.index > 0 then
			local fraction = (world.index - 0.5) / GameData.WORLD_COUNT
			local bubble = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(fraction, 0, 0.5, 0),
				Size = UDim2.fromOffset(26, 26),
				BackgroundColor3 = world.portalColor,
				ZIndex = 2,
				Parent = progress,
			}, {
				create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				create("UIStroke", { Color = DARK, Thickness = 2.5 }),
			})
			local text = label({
				Text = tostring(world.index),
				Size = UDim2.fromScale(1, 1),
				ZIndex = 3,
				Parent = bubble,
			})
			-- Prochain monde : un cadenas (image du pack) au lieu d'un « ? » écrit (19/12).
			local lock = icon("lock", "", {
				Size = UDim2.fromScale(0.8, 0.8),
				Position = UDim2.fromScale(0.1, 0.1),
				ZIndex = 3,
				Visible = false,
				Parent = bubble,
			})
			if world.index % 4 == 1 or world.index == GameData.WORLD_COUNT then
				-- Le repère et les distances comptent depuis le début du monde 1 (bord de la ville).
				local startDistance = GameData.WORLD_SIZE * (world.index - 1)
				label({
					Text = meters(startDistance),
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new((world.index - 1) / GameData.WORLD_COUNT, 0, 1, 6),
					Size = UDim2.fromOffset(60, 16),
					Parent = progress,
				})
			end
			table.insert(bubbles, { frame = bubble, text = text, lock = lock, world = world })
		end
	end
	-- Repère du joueur : un rond blanc qui avance sur la barre (plus de flèche « ▼ »
	-- au-dessus : la barre est tout en haut), et la distance à gauche de la barre.
	local marker = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		-- Fin et SOUS les ronds des mondes (test du 19/12 : il cachait le « 1 »).
		Size = UDim2.fromOffset(8, 34),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 1,
		Parent = progress,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = DARK, Thickness = 3 }),
	})
	local distanceLabel = label({
		Text = "0m",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0, -16, 0.5, 0),
		Size = UDim2.fromOffset(64, 22),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = progress,
	})
	-- HUD plus propre (16/12) : les mondes ouverts ont leur numéro, le prochain un « ? », et
	-- les autres ne sont que des petits points (avant : 20 ronds « ? » en ligne).
	local function refreshBubbles()
		local nextShown = false
		for _, entry in bubbles do
			local world = entry.world
			local open = world.unlockPrice <= 0 or state.worlds[world.id] == true
			local isNext = not open and not nextShown
			if isNext then
				nextShown = true
			end
			local big = open or isNext
			entry.frame.Size = if big then UDim2.fromOffset(26, 26) else UDim2.fromOffset(10, 10)
			entry.text.Text = if open then tostring(world.index) else ""
			entry.lock.Visible = isNext
			entry.frame.BackgroundColor3 = if open
				then world.portalColor
				elseif isNext then Color3.fromRGB(90, 90, 120)
				else Color3.fromRGB(120, 120, 150)
		end
	end
	refreshBubbles()
	Remotes.StateUpdated.OnClientEvent:Connect(function()
		task.defer(refreshBubbles)
	end)
	task.spawn(function()
		while true do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local distance = math.clamp(root.Position.Z - GameData.CITY_HALF, 0, routeLength)
				marker.Position = UDim2.new(distance / routeLength, 0, 0.5, 0)
				distanceLabel.Text = meters(distance)
			end
			task.wait(0.2)
		end
	end)

	-- Bannière de tutoriel (étapes) en bas de l'écran. Elle est dans un cadre qu'on cache sur
	-- téléphone quand les boutons d'un œuf sont affichés (test du 15/12 : elle cachait le
	-- bouton du tout premier œuf).
	local tutorialHolder = create("Frame", {
		Name = "Tutoriel", -- caché pendant l'éclosion (HatchController)
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	if UserInputService.TouchEnabled then
		local shownEggPrompts: { [ProximityPrompt]: boolean } = {}
		ProximityPromptService.PromptShown:Connect(function(prompt)
			if prompt:GetAttribute("EggId") ~= nil then
				shownEggPrompts[prompt] = true
				tutorialHolder.Visible = false
			end
		end)
		ProximityPromptService.PromptHidden:Connect(function(prompt)
			shownEggPrompts[prompt] = nil
			tutorialHolder.Visible = next(shownEggPrompts) == nil
		end)
	end
	local tutorial = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -174),
		Size = UDim2.fromOffset(560, 84),
		BackgroundColor3 = Color3.fromRGB(255, 150, 200),
		Visible = false,
		Parent = tutorialHolder,
	}, {
		create("UICorner", { CornerRadius = UDim.new(0, 16) }),
		create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4 }),
	})
	-- Sur téléphone, la colonne de gauche est plus large (HUD grossi) : la bannière se met
	-- à droite, contre la colonne des boutons, pour ne pas cacher les pièces.
	if UserInputService.TouchEnabled then
		tutorial.AnchorPoint = Vector2.new(1, 1)
		tutorial.Position = UDim2.new(1, -100, 1, -174)
		tutorial.Size = UDim2.fromOffset(450, 84)
	end
	local tutorialIconName = "egg"
	local tutorialIcon = icon("egg", "", {
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(60, 60),
		Parent = tutorial,
	})
	local tutorialStep = label({
		Text = "STEP 1/4",
		TextColor3 = Color3.fromRGB(255, 230, 80),
		Position = UDim2.fromOffset(84, 8),
		Size = UDim2.fromOffset(200, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = tutorial,
	})
	local tutorialText = label({
		Text = "",
		Position = UDim2.fromOffset(84, 32),
		Size = UDim2.new(1, -96, 0, 42),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = tutorial,
	})
	local chestOpened = false
	local hadChest = false
	Remotes.RewardGiven.OnClientEvent:Connect(function(reward: Types.Reward)
		if reward.chest then
			chestOpened = true
		end
	end)
	task.spawn(function()
		while true do
			local carrying = player:GetAttribute("Carrying") ~= nil
			if carrying then
				hadChest = true
			end
			local unlockedAny = next(state.worlds) ~= nil
			local done = chestOpened or unlockedAny or #state.pets >= 4
			local step, text, emoji
			if #state.pets == 0 then
				step, text, emoji = 1, "Hatch an egg at the start of the Meadow!", "egg"
			elseif carrying then
				step, text, emoji = 3, "Bring the chest back to your base!", "base"
			elseif hadChest then
				step, text, emoji = 4, "Put it on your workbench and crack its code!", "unlock"
			else
				step, text, emoji = 2, "Follow the road and grab a chest!", "chest"
			end
			tutorial.Visible = not done
			tutorialStep.Text = `STEP {step}/4`
			tutorialText.Text = text
			if tutorialIconName ~= emoji then
				tutorialIconName = emoji
				tutorialIcon:Destroy()
				tutorialIcon = icon(emoji, "", {
					Position = UDim2.fromOffset(12, 12),
					Size = UDim2.fromOffset(60, 60),
					Parent = tutorial,
				})
			end
			task.wait(0.5)
		end
	end)

	local petsPanel = makePanel("pets", "My Pets")
	petsHeader = label({
		Text = "",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = petsPanel,
	})
	local upgradesPanel = makePanel("upgrades", "Upgrades")
	label({
		Text = "Get faster and earn more from every chest.",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = upgradesPanel,
	})

	local shopPanel = makePanel("shop", "Shop")
	label({
		Text = "Robux purchases: packs, passes, Dominus eggs and more!",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = shopPanel,
	})

	local fusePanel = makePanel("fuse", "Fusion Machine")
	label({
		Text = "10 identical pets = 1 better pet: Golden > Shiny > God-like > Best Friend > Soulbound! Midas Cursed: temple in the Red Canyon pyramid.",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = fusePanel,
	})

	local templePanel = makePanel("temple", "Midas Temple")
	panelHint(
		templePanel,
		"Sacrifice Soulbound pets: 1 = 1 in 1000, 20 = 100%. Win: your best one becomes Midas Cursed."
	)

	local dailyPanel = makePanel("daily", "Daily Gifts")
	panelHint(dailyPanel, "A free gift every day. Day 7 is the best!")
	local giftsPanel = makePanel("gifts", "Playtime Rewards")
	panelHint(giftsPanel, "Free gifts while you play. They come back every time you join!")
	local codesPanel = makePanel("codes", "Codes")
	panelHint(codesPanel, "Type a code to get a free reward.")
	local questsPanel = makePanel("quests", "Quests")
	panelHint(questsPanel, "Finish quests for free rewards. A new quest comes after each one!")
	local passPanel = makePanel("battlepass", "Battle Pass")
	panelHint(passPanel, "Earn XP by playing to reach new tiers. Premium gets the Royal Lion!")
	local settingsPanel = makePanel("settings", "Settings")
	local indexPanel = makePanel("index", "Pet Index")
	local titlesPanel = makePanel("titles", "Titles")
	panelHint(titlesPanel, "Pick the title shown above your head. Play to unlock more!")
	panelHint(indexPanel, "Every new pet you find gives +1% luck forever. Collect them all!")
	panelHint(settingsPanel, "Turn effects on or off. Your choices are saved.")

	local casinoPanel = makePanel("casino", "My Base")
	panelHint(casinoPanel, "Place decorations at your base: each one gives more coins!")

	local trailsPanel = makePanel("trails", "Trail Shop")
	panelHint(trailsPanel, "A trail follows you everywhere. Half for coins, half for Robux!")

	local skinsPanel = makePanel("skins", "Skins & Trails")
	label({
		Text = "Change the look of your base and get a cool trail!",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = skinsPanel,
	})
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
		local width = canvas.X * (if touch then 0.62 else 0.55)
		local height = canvas.Y - (if touch then 120 else 185)
		-- Fenêtres avec peu de contenu : moins hautes (contrôle du 20/12, Codes presque vide).
		local compact: { [string]: number } = { codes = 300, daily = 420 }
		for name, panel in panels do
			panel.Size = UDim2.fromOffset(width, math.min(height, compact[name] or height))
			if touch then
				panel.Position = UDim2.new(0.5, 0, 0, 56)
			end
		end
	end
	fitPanels()
	uiScale:GetPropertyChangedSignal("Scale"):Connect(fitPanels)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanels)

	-- Colonne de droite : roue Robux, admin, et raccourcis des Game Pass qu'on n'a pas encore
	-- (liste de Nephos du 15/12 : « Game pass sur le HUD »).
	local rightColumn = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		-- Sur téléphone, un peu plus haut : la pub de pass touchait le bouton de saut.
		Position = UDim2.new(1, -10, if UserInputService.TouchEnabled then 0.36 else 0.48, 0),
		Size = UDim2.fromOffset(84, 460),
		BackgroundTransparency = 1,
		Parent = screen,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 4),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
	})
	-- Sur téléphone, la colonne de droite passait sous la fenêtre ouverte et sur le bouton
	-- de saut : on la cache tant qu'une fenêtre est ouverte (contrôle du 20/12).
	if UserInputService.TouchEnabled then
		table.insert(panelChanged, function(name: string?)
			rightColumn.Visible = name == nil
		end)
	end
	local function sideButton(
		order: number,
		iconName: string,
		emoji: string,
		text: string,
		color: Color3
	): (Frame, TextButton)
		local cell = create("Frame", {
			Size = UDim2.fromOffset(84, 74),
			BackgroundTransparency = 1,
			LayoutOrder = order,
			Parent = rightColumn,
		})
		local b = button({
			Text = "",
			BackgroundColor3 = color,
			Size = UDim2.fromOffset(54, 54),
			Position = UDim2.new(0.5, -27, 0, 0),
			Parent = cell,
		})
		-- Même style que les boutons du menu de gauche : reflet clair en haut.
		create("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.7,
			Size = UDim2.new(1, -10, 0.32, 0),
			Position = UDim2.fromOffset(5, 3),
			Parent = b,
		}, { corner(8) })
		icon(iconName, emoji, {
			Size = UDim2.fromOffset(40, 40),
			Position = UDim2.new(0.5, -20, 0.5, -20),
			Parent = b,
		})
		local name = label({
			Text = text,
			Size = UDim2.new(1, 0, 0, 18),
			Position = UDim2.new(0, 0, 1, -18),
			Parent = cell,
		})
		create("UITextSizeConstraint", { MaxTextSize = 14, Parent = name })
		return cell, b
	end
	-- (La roue est maintenant dans le menu de gauche, comme dans le kit.)
	-- Quêtes en haut de la colonne de droite (visible aussi sur téléphone).
	local questCell, questButton =
		sideButton(1, "quests", "", "Quests", Color3.fromRGB(120, 200, 255))
	questButton.Activated:Connect(function()
		openPanel("quests")
	end)
	local questBadge = label({
		Text = "!",
		BackgroundTransparency = 0,
		BackgroundColor3 = RED,
		Size = UDim2.fromOffset(24, 24),
		Position = UDim2.new(0.5, 14, 0, -6),
		ZIndex = 5,
		Visible = false,
		Parent = questCell,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = questBadge })
	Remotes.StateUpdated.OnClientEvent:Connect(function()
		task.defer(function()
			local ready = questsReady()
			questBadge.Visible = ready > 0
			questBadge.Text = tostring(ready)
		end)
	end)
	-- Battle pass, sous les quêtes (demande de Nephos du 15/12).
	local passCell, passButton = sideButton(2, "trophy", "", "Pass", Color3.fromRGB(170, 120, 255))
	passButton.Activated:Connect(function()
		openPanel("battlepass")
	end)
	local passBadge = label({
		Text = "!",
		BackgroundTransparency = 0,
		BackgroundColor3 = RED,
		Size = UDim2.fromOffset(24, 24),
		Position = UDim2.new(0.5, 14, 0, -6),
		ZIndex = 5,
		Visible = false,
		Parent = passCell,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = passBadge })
	local function refreshPassBadge()
		local ready = passReady()
		passBadge.Visible = ready > 0
		passBadge.Text = tostring(ready)
	end
	Remotes.StateUpdated.OnClientEvent:Connect(function()
		task.defer(refreshPassBadge)
	end)
	player:GetAttributeChangedSignal(`Pass_{BattlePass.PASS_KEY}`):Connect(function()
		refreshPassBadge()
		if currentPanel == "battlepass" then
			renderBattlePass()
		end
	end)
	local adminCell, adminButton = sideButton(3, "admin", "", "Admin", Color3.fromRGB(240, 80, 80))
	adminButton.Activated:Connect(function()
		openPanel("admin")
	end)
	-- Ticket (20/12) : la couronne servait déjà au bouton Titles.
	local moreCell, moreButton =
		sideButton(50, "ticket", "", "Passes", Color3.fromRGB(255, 200, 60))
	moreButton.Activated:Connect(function()
		openPanel("shop")
	end)
	-- Pub de Game Pass (demande de Nephos du 15/12 : « des pubs de pass sur le HUD ») : une
	-- carte dorée dans la colonne de droite, qui montre tour à tour les pass que le joueur
	-- n'a pas encore (toutes les 6 s), avec son prix. Un clic ouvre l'achat Roblox.
	-- Elle remplace les anciens raccourcis (2 boutons verts) : moins de boutons, plus propre.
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
	-- Le haut de la case est vide (12 px) : l'étiquette « PASS » ne cache plus le nom du
	-- bouton au-dessus (test PC du 15/12 au soir).
	local adCell = create("Frame", {
		Size = UDim2.fromOffset(84, 124),
		BackgroundTransparency = 1,
		LayoutOrder = 10,
		Parent = rightColumn,
	})
	local adCard = create("TextButton", {
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = Color3.fromRGB(255, 200, 60),
		Size = UDim2.new(1, 0, 1, -12),
		Position = UDim2.fromOffset(0, 12),
		Parent = adCell,
	}, {
		corner(14),
		create("UIStroke", {
			Color = DARK,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 170, 60)),
			Rotation = 90,
		}),
	})
	local adTag = label({
		Text = "PASS",
		BackgroundTransparency = 0,
		BackgroundColor3 = RED,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(50, 18),
		Position = UDim2.new(0.5, 0, 0, 12),
		ZIndex = 5,
		Parent = adCell,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = adTag })
	create("UITextSizeConstraint", { MaxTextSize = 13, Parent = adTag })
	local adIconHolder = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.new(0.5, -22, 0, 12),
		Parent = adCard,
	})
	local adName = label({
		Text = "",
		TextWrapped = true,
		Size = UDim2.new(1, -6, 0, 28),
		Position = UDim2.new(0, 3, 0, 56),
		Parent = adCard,
	})
	create("UITextSizeConstraint", { MaxTextSize = 13, Parent = adName })
	local adPrice = label({
		Text = "",
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(40, 170, 80),
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.new(1, -12, 0, 20),
		Position = UDim2.new(0.5, 0, 1, -5),
		Parent = adCard,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = adPrice })
	create("UITextSizeConstraint", { MaxTextSize = 14, Parent = adPrice })
	local adScale = create("UIScale", { Parent = adCell })
	local adKey: string? = nil
	local adStep = 0
	-- Montre le pass suivant que le joueur n'a pas (ou cache la carte s'il les a tous).
	local function showNextAd(animate: boolean)
		local missing: { string } = {}
		for _, key in PASS_ADS do
			local pass = Monetization.getPass(key)
			if pass and player:GetAttribute(`Pass_{key}`) ~= true then
				table.insert(missing, key)
			end
		end
		adCell.Visible = #missing > 0
		if #missing == 0 then
			adKey = nil
			return
		end
		adStep = adStep % #missing + 1
		local key = missing[adStep]
		local pass = Monetization.getPass(key)
		if not pass then
			return
		end
		adKey = key
		for _, child in adIconHolder:GetChildren() do
			child:Destroy()
		end
		if pass.pet and GameData.Pets[pass.pet] then
			petPreview(pass.pet, nil, {
				Size = UDim2.fromScale(1.2, 1.2),
				Position = UDim2.fromScale(-0.1, -0.1),
				Parent = adIconHolder,
			})
		else
			icon(pass.icon, "", { Size = UDim2.fromScale(1, 1), Parent = adIconHolder })
		end
		adName.Text = pass.name
		adPrice.Text = `R$ {pass.price}`
		if animate then
			adScale.Scale = 0.8
			TweenService:Create(
				adScale,
				TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
		end
	end
	adCard.Activated:Connect(function()
		if adKey then
			Remotes.RequestPurchase:FireServer("pass", adKey)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(6)
			showNextAd(true)
		end
	end)
	refreshSideBar = function()
		applyMenu()
		spinsBadge.Visible = state.spins > 0
		spinsBadge.Text = tostring(math.min(state.spins, 99))
		adminCell.Visible = player:GetAttribute("IsAdmin") == true
		-- Pass acheté : la pub passe tout de suite au suivant.
		if adKey == nil or player:GetAttribute(`Pass_{adKey}`) == true then
			adStep = math.max(0, adStep - 1)
			showNextAd(false)
		end
		-- Sur téléphone, pas de bouton « Passes » (test du 15/12 au soir : avec la pub de pass,
		-- il descendait sous le bouton de saut). La carte de pub et le Shop font la même chose.
		moreCell.Visible = not UserInputService.TouchEnabled
	end
	refreshSideBar()
	player.AttributeChanged:Connect(function(name)
		if
			string.sub(name, 1, 5) == "Pass_"
			or name == "IsAdmin"
			or name == "RandomItemsRestricted"
		then
			refreshSideBar()
			if currentPanel == "wheel" then
				renderWheel()
			end
		end
	end)

	-- Petits messages, en bas au centre au-dessus du tutoriel (le chat occupe le haut à gauche).
	-- Text vide et caché au départ : sinon le contour du texte par défaut (« Label ») restait
	-- visible au milieu de l'écran (capture de Nephos du 15/12).
	toastLabel = label({
		Text = "",
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 1),
		-- Au-dessus de la bannière du tutoriel (test PC du 15/12 au soir : le message
		-- « You need level 7... » cachait le texte de l'étape 2/4).
		Position = UDim2.new(0.5, 0, 1, -272),
		Size = UDim2.fromOffset(520, 40),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		TextTransparency = 1,
		Parent = screen,
	})
	toastLabel.BackgroundColor3 = Color3.fromRGB(70, 60, 120)
	if UserInputService.TouchEnabled then
		-- Comme le tutoriel : à droite, pour ne pas cacher les pièces sur téléphone.
		-- En haut à droite : en bas, il cachait les boutons des œufs.
		toastLabel.AnchorPoint = Vector2.new(1, 0)
		toastLabel.Position = UDim2.new(1, -100, 0, 150)
		toastLabel.Size = UDim2.fromOffset(440, 40)
	end
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = toastLabel })
	create("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		Parent = toastLabel,
	})

	-- Mises à jour automatiques.
	local function updateCoins()
		coinsLabel.Text = Format.number(coins())
		-- Les boutons d'achat changent de couleur selon l'argent.
		local current = coins()
		for _, entry in priceButtons do
			entry.button.BackgroundColor3 = if current >= entry.price then GREEN else GREY
		end
	end
	local function updateIncome()
		local income = player:GetAttribute("Income")
		incomeLabel.Text = `+{Format.number(if typeof(income) == "number" then income else 0)} / s`
	end
	local function updateLuck()
		local luck = player:GetAttribute("Luck")
		local value = if typeof(luck) == "number" then luck else 1
		luckLabel.Text = `Luck x{Format.multiplier(value)}`
	end
	local function updateCarry()
		local carried = player:GetAttribute("Carrying")
		carryLabel.Visible = carried ~= nil
		if typeof(carried) == "string" then
			carryLabel.Text = `{carried}: bring it back to your base!`
		end
	end
	-- Le boost x2 : compte à rebours.
	task.spawn(function()
		while true do
			local untilTime = player:GetAttribute("BoostUntil")
			local remaining = if typeof(untilTime) == "number" then untilTime - os.time() else 0
			boostLabel.Visible = remaining > 0
			if remaining > 0 then
				boostLabel.Text =
					string.format("Boost x2: %d:%02d", remaining // 60, remaining % 60)
			end
			task.wait(1)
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

	player:GetAttributeChangedSignal("Coins"):Connect(updateCoins)
	player:GetAttributeChangedSignal("Income"):Connect(updateIncome)
	player:GetAttributeChangedSignal("Luck"):Connect(updateLuck)
	updateLuck()
	player:GetAttributeChangedSignal("Carrying"):Connect(updateCarry)
	updateCoins()
	updateIncome()
	updateCarry()

	-- Événements (19/12) : « Coin Rush 12:34 » avant le prochain, « COINS x2 4:12 » pendant
	-- (aux couleurs de l'événement).
	local normalColor = zoneLabel.BackgroundColor3
	task.spawn(function()
		while true do
			local left = LuckyHour.secondsLeft()
			local clock = string.format("%d:%02d", left // 60, left % 60)
			local event = LuckyHour.current()
			if event then
				zoneLabel.Text = `{string.upper(event.effect)}  {clock}`
				zoneLabel.BackgroundColor3 = event.color
			else
				zoneLabel.Text = `{LuckyHour.nextEvent().name}  {clock}`
				zoneLabel.BackgroundColor3 = normalColor
			end
			zoneLabel.Visible = true
			task.wait(1)
		end
	end)

	-- Ville = zone sûre (16/12) : un petit message quand on entre dans la ville ou qu'on en sort.
	task.spawn(function()
		local wasTown: boolean? = nil
		while true do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local world = root and GameData.getZoneAt(root.Position)
			if world then
				local town = world.index == 0
				if wasTown ~= nil and town ~= wasTown then
					showToast(
						if town
							then "Safe zone: no bonking in town."
							else "PvP zone: players can bonk you and make you drop your chest!"
					)
				end
				wasTown = town
			end
			task.wait(0.5)
		end
	end)
end

-- Met à jour les barrières pour CE joueur : une barrière ouverte devient traversable
-- (seulement chez ce joueur ; le serveur vérifie aussi, voir GateSystem).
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

-- Pour les autres contrôleurs (ex. la case « Pets » de la barre d'objets).
function UIController.openPanel(name: string)
	if currentPanel ~= name then
		openPanel(name)
	end
end

function UIController.init()
	Remotes.StateUpdated.OnClientEvent:Connect(function(newState: Types.ClientState)
		-- Des tours de roue en plus (achat ou cadeau) : on ouvre la roue.
		local gainedSpins = synced and newState.spins > state.spins
		state = newState
		synced = true
		renderCurrent()
		refreshGates()
		refreshSideBar()
		if gainedSpins and screen then
			openWheel()
		end
	end)
	Remotes.Notify.OnClientEvent:Connect(function(message: string)
		if toastLabel and typeof(message) == "string" then
			showToast(message)
		end
	end)
	Remotes.RewardGiven.OnClientEvent:Connect(function(reward: Types.Reward)
		if screen then
			-- Les œufs ont leur propre animation (HatchController).
			if not reward.egg then
				showReward(reward)
			end
			local color = if reward.pet
				then GameData.Rarities[GameData.Pets[reward.pet].rarity].color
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
			refreshGates()
		end
	end)
end

return UIController
