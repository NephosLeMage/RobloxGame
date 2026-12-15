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
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local Format = require(Shared:WaitForChild("Format"))
local Icons = require(Shared:WaitForChild("Icons"))
local Monetization = require(Shared:WaitForChild("Monetization"))

local AmbientController = require(script.Parent:WaitForChild("AmbientController"))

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
}
local screen: ScreenGui
local panels: { [string]: Frame } = {}
local panelLists: { [string]: ScrollingFrame } = {}
local currentPanel: string? = nil
local petsHeader: TextLabel
local toastLabel: TextLabel
local toastToken = 0
-- Boutons d'achat affichés, pour les recolorer quand l'argent change.
local priceButtons: { { button: TextButton, price: number } } = {}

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
	base = { Text = emoji }
	for key, value in props do
		base[key] = value
	end
	return label(base)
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
	end)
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
	if reward.pet then
		local pet = GameData.Pets[reward.pet]
		if reward.chest then
			title = "A rare item!"
		elseif reward.egg or string.find(string.lower(source), "egg") then
			title = "The egg hatched!"
		else
			title = "Gift!"
		end
		detail = `{pet.name} ({pet.rarity}) 🍀 +{pet.luck}% luck`
		if reward.coins and reward.coins > 0 then
			detail ..= `\n+{Format.number(reward.coins)} coins`
		end
		color = GameData.Rarities[pet.rarity].color
	else
		title = if reward.chest then "Code cracked!" else "Thank you!"
		detail = `+{Format.number(reward.coins or 0)} coins`
		color = GOLD
	end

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

local function petIcon(petId: string, parent: Instance, tier: number?)
	local pet = GameData.Pets[petId]
	-- Pets fusionnés : rond de la couleur du niveau (Golden, Shiny, God-like, Best Friend),
	-- avec un contour de la même teinte.
	local tierInfo = if tier and tier > 0 then GameData.PetTiers[tier] else nil
	local tint = if tierInfo then tierInfo.color else nil
	create("Frame", {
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
		`Equipped: {equipped}/{state.maxEquipped}   ·   🍀 Luck x{luckText}   ·   Inventory: {#state.pets}/{GameData.MAX_INVENTORY}`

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
		local canFuse = tier < GameData.MAX_TIER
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
				Text = "🧪 Fuse at the machine!",
				TextColor3 = GameData.PetTiers[tier + 1].color,
				Size = UDim2.fromScale(0.2, 0.42),
				Position = UDim2.fromScale(0.35, 0.06),
				Parent = card,
			})
		end
		label({
			Text = `{pet.rarity}  ·  🍀 +{GameData.getPetLuck(owned.id, owned.tier)}% luck`,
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
		if tier < GameData.MAX_TIER then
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
			Text = `{group.count}/{GameData.FUSE_COUNT}  ·  {nextTier.name}: 🍀 +{luck}% luck`,
			TextColor3 = nextTier.color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.55, 0, 0.35, 0),
			Position = UDim2.new(0, 70, 0.55, 0),
			Parent = card,
		})
		local fuseButton = button({
			Text = if ready then `Fuse → {nextTier.name}` else `Need {GameData.FUSE_COUNT}`,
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
			Text = if isMax then "MAX" else `💰 {Format.number(price)}`,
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
	}, { corner(10) })
	icon(
		iconName,
		emoji,
		{ Size = UDim2.fromOffset(54, 54), Position = UDim2.new(0, 10, 0.5, -27), Parent = card }
	)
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

-- Chances affichées pour les œufs Robux (calculées comme sur le serveur).
local function robuxEggOdds(key: string): string
	local vip = player:GetAttribute("Pass_vipWorld") == true
	local bestEgg = GameData.getBestEgg(function(world)
		if world.vip then
			return vip
		end
		return world.unlockPrice <= 0 or state.worlds[world.id] == true
	end)
	local drops =
		GameData.getBoostedDrops(bestEgg.drops, if key == "eggBig" then "big" else "small")
	local parts = {}
	for _, odd in GameData.getOdds(drops) do
		table.insert(parts, `{GameData.Pets[odd.pet].name} {string.format("%.1f", odd.percent)} %`)
	end
	return `{bestEgg.name} : ` .. table.concat(parts, ", ")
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
			elseif skin.price > 0 then `💰 {Format.number(skin.price)}`
			else "Free"
		local card = shopRow(
			list,
			nextOrder(),
			"base",
			"🎰",
			skin.name,
			if skin.adminOnly
				then "Admin-only casino skin"
				elseif product then "Robux skin for your casino"
				else "Coin skin for your casino"
		)
		local buy = button({
			Text = if wearing then "✓ Wearing" elseif owned then "Wear" else priceText,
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

	sectionTitle(list, nextOrder(), "Game Pass (forever)")
	for _, pass in Monetization.GamePasses do
		local card = shopRow(list, nextOrder(), pass.icon, "⭐", pass.name, pass.description)
		local owned = player:GetAttribute(`Pass_{pass.key}`) == true
		local buy = button({
			Text = if owned then "✓ Owned" else `R$ {pass.price}`,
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
		if string.sub(product.key, 1, 4) == "skin" then
			continue -- les skins sont dans la section "Casino Skins"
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
		local card = shopRow(list, nextOrder(), product.icon, "🛒", product.name, description)
		local buy = button({
			Text = `R$ {product.price}`,
			BackgroundColor3 = Color3.fromRGB(40, 180, 90),
			Size = UDim2.new(0.26, 0, 0.56, 0),
			Position = UDim2.new(0.72, 0, 0.22, 0),
			Parent = card,
		})
		buy.Activated:Connect(function()
			Remotes.RequestPurchase:FireServer("product", product.key)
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
	elseif currentPanel == "fuse" then
		renderFuse()
	end
end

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
	renderCurrent()
end

local function makePanel(name: string, title: string): Frame
	local panel = create("Frame", {
		Name = name,
		-- Le haut du panneau reste sous la fenêtre du chat (en haut à gauche),
		-- et le bas au-dessus de la barre de la route.
		-- Sur téléphone le chat est replié : on peut monter le panneau.
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, if UserInputService.TouchEnabled then 150 else 285),
		Size = UDim2.new(0.55, 0, 1, if UserInputService.TouchEnabled then -250 else -365),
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
		Size = UDim2.fromOffset(320, 290),
		BackgroundTransparency = 1,
		Parent = screen,
	})

	-- Boutons carrés avec leur nom en dessous.
	local menu = create("Frame", {
		Position = UDim2.fromOffset(4, 0),
		Size = UDim2.fromOffset(290, 92),
		BackgroundTransparency = 1,
		Parent = leftColumn,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
		}),
	})
	for _, entry in
		{
			{
				name = "pets",
				iconName = "pets",
				emoji = "🐾",
				text = "Pets",
				color = Color3.fromRGB(255, 150, 200),
			},
			{
				name = "upgrades",
				iconName = "upgrades",
				emoji = "⬆️",
				text = "Upgrades",
				color = Color3.fromRGB(255, 200, 90),
			},
			{
				name = "shop",
				iconName = "shop",
				emoji = "🛒",
				text = "Shop",
				color = Color3.fromRGB(120, 220, 140),
			},
			{
				name = "skins",
				iconName = "base",
				emoji = "🎰",
				text = "Skins",
				color = Color3.fromRGB(170, 130, 255),
			},
		}
	do
		local cell = create(
			"Frame",
			{ Size = UDim2.fromOffset(64, 92), BackgroundTransparency = 1, Parent = menu }
		)
		local b = button({
			Text = "",
			BackgroundColor3 = entry.color,
			Size = UDim2.fromOffset(64, 64),
			Parent = cell,
		})
		icon(entry.iconName, entry.emoji, {
			Size = UDim2.fromOffset(48, 48),
			Position = UDim2.new(0.5, -24, 0.5, -24),
			Parent = b,
		})
		label({
			Text = entry.text,
			Size = UDim2.new(1, 16, 0, 22),
			Position = UDim2.new(0, -8, 1, -20),
			Parent = cell,
		})
		b.Activated:Connect(function()
			openPanel(entry.name)
		end)
	end

	-- Pièces et revenu à gauche, sous les boutons.
	local coinsLabel = statBar(
		"💰",
		"coins",
		Color3.fromRGB(60, 150, 245),
		GOLD,
		UDim2.fromOffset(0, 100),
		leftColumn
	)
	local incomeLabel = statBar(
		"⏱️",
		"income",
		Color3.fromRGB(70, 200, 110),
		Color3.fromRGB(255, 255, 255),
		UDim2.fromOffset(0, 168),
		leftColumn
	)

	-- Zone actuelle, sous les barres.
	local zoneLabel = pill({
		Text = "",
		Position = UDim2.fromOffset(8, 244),
		Size = UDim2.fromOffset(186, 30),
		Parent = leftColumn,
	}, Color3.fromRGB(120, 100, 200))
	-- Chance totale des pets équipés (meilleurs loots dans les coffres).
	local luckLabel = pill({
		Text = "🍀 x1",
		Position = UDim2.fromOffset(206, 244),
		Size = UDim2.fromOffset(102, 30),
		Parent = leftColumn,
	}, Color3.fromRGB(60, 170, 90))

	-- Boost x2 en cours et coffre porté, en haut au centre.
	local boostLabel = pill({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -284),
		Size = UDim2.fromOffset(200, 36),
		Visible = false,
		Parent = screen,
	}, Color3.fromRGB(255, 150, 40))
	local carryLabel = pill({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -238),
		Size = UDim2.fromOffset(380, 38),
		Visible = false,
		Parent = screen,
	}, Color3.fromRGB(190, 120, 60))

	-- Barre de progression de la route en bas : un rond par monde, et un repère qui avance
	-- avec le joueur (distance depuis la ville en mètres).
	local routeLength = GameData.WORLD_SIZE * GameData.WORLD_COUNT
	local function meters(n: number): string
		if n >= 1000 then
			return string.format("%.1fkm", math.floor(n / 100) / 10)
		end
		return `{math.floor(n)}m`
	end
	local progress = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -34),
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
	-- la colonne de gauche (qui prend environ 340 unités de chaque côté).
	local function fitRoadBar()
		if not UserInputService.TouchEnabled then
			return
		end
		-- Taille réelle du HUD (sans les encoches des téléphones), pas celle de la caméra.
		local canvasWidth = screen.AbsoluteSize.X / uiScale.Scale
		progress.Size = UDim2.fromOffset(math.clamp(canvasWidth - 680, 220, 600), 22)
	end
	fitRoadBar()
	uiScale:GetPropertyChangedSignal("Scale"):Connect(fitRoadBar)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRoadBar)
	local bubbles: { { frame: Frame, text: TextLabel, world: GameData.WorldInfo } } = {}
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
			table.insert(bubbles, { frame = bubble, text = text, world = world })
		end
	end
	local marker = label({
		Text = "0m\n▼",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0, 0, 0, -2),
		Size = UDim2.fromOffset(70, 38),
		ZIndex = 4,
		Parent = progress,
	})
	local function refreshBubbles()
		for _, entry in bubbles do
			local world = entry.world
			local open = world.unlockPrice <= 0 or state.worlds[world.id] == true
			entry.text.Text = if open then tostring(world.index) else "?"
			entry.frame.BackgroundColor3 = if open
				then world.portalColor
				else Color3.fromRGB(90, 90, 120)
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
				marker.Position = UDim2.new(distance / routeLength, 0, 0, -2)
				marker.Text = `{meters(distance)}\n▼`
			end
			task.wait(0.2)
		end
	end)

	-- Bannière de tutoriel (étapes) au-dessus de la barre de progression.
	local tutorial = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -96),
		Size = UDim2.fromOffset(560, 84),
		BackgroundColor3 = Color3.fromRGB(255, 150, 200),
		Visible = false,
		Parent = screen,
	}, {
		create("UICorner", { CornerRadius = UDim.new(0, 16) }),
		create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4 }),
	})
	local tutorialIcon = label({
		Text = "🥚",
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
				step, text, emoji = 1, "Hatch an egg at the start of the Meadow!", "🥚"
			elseif carrying then
				step, text, emoji = 3, "Bring the chest back to your base!", "🏠"
			elseif hadChest then
				step, text, emoji = 4, "Put it on your workbench and crack its code!", "🔓"
			else
				step, text, emoji = 2, "Follow the road and grab a chest!", "📦"
			end
			tutorial.Visible = not done
			tutorialStep.Text = `STEP {step}/4`
			tutorialText.Text = text
			tutorialIcon.Text = emoji
			task.wait(0.5)
		end
	end)

	local petsPanel = makePanel("pets", "🐾 My Pets")
	petsHeader = label({
		Text = "",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = petsPanel,
	})
	local upgradesPanel = makePanel("upgrades", "⬆️ Upgrades")
	label({
		Text = "Get faster and earn more from every chest.",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = upgradesPanel,
	})

	local shopPanel = makePanel("shop", "🛒 Shop")
	label({
		Text = "Robux purchases. Everything can be earned for free: these just save time.",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = shopPanel,
	})

	local fusePanel = makePanel("fuse", "🧪 Fusion Machine")
	label({
		Text = "10 identical pets = 1 better pet: Golden → Shiny → God-like → Best Friend!",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = fusePanel,
	})

	local skinsPanel = makePanel("skins", "🎰 Casino Skins")
	label({
		Text = "Change the look of your casino. Admins get every skin for free.",
		TextColor3 = Color3.fromRGB(235, 245, 255),
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = skinsPanel,
	})

	-- Petits messages, en bas au centre au-dessus du tutoriel (le chat occupe le haut à gauche).
	toastLabel = label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -190),
		Size = UDim2.fromOffset(520, 40),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		TextTransparency = 1,
		Parent = screen,
	})
	toastLabel.BackgroundColor3 = Color3.fromRGB(70, 60, 120)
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
		luckLabel.Text = `🍀 x{Format.multiplier(value)}`
	end
	local function updateCarry()
		local carried = player:GetAttribute("Carrying")
		carryLabel.Visible = carried ~= nil
		if typeof(carried) == "string" then
			carryLabel.Text = `📦 {carried}: bring it back to your base!`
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
					string.format("⚡ Boost x2: %d:%02d", remaining // 60, remaining % 60)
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

	-- Zone actuelle, vérifiée 2 fois par seconde.
	task.spawn(function()
		while true do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local world = GameData.getZoneAt(root.Position)
				if world and world.index > 0 then
					zoneLabel.Text = `📍 World {world.index} · {world.name}`
				elseif world then
					zoneLabel.Text = `📍 {world.name}`
				else
					zoneLabel.Text = ""
				end
				zoneLabel.Visible = zoneLabel.Text ~= ""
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
					then "✅ Open"
					elseif world.vip then "⭐ VIP"
					else `🔒 {Format.number(world.unlockPrice)} coins`
			end
			local prompt = gate:FindFirstChild("Debloquer", true)
			if prompt and prompt:IsA("ProximityPrompt") then
				prompt.Enabled = not unlocked
			end
		end
	end
end

function UIController.init()
	Remotes.StateUpdated.OnClientEvent:Connect(function(newState: Types.ClientState)
		state = newState
		renderCurrent()
		refreshGates()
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
