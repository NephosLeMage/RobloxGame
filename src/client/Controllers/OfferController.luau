--!strict
-- Offres au bon moment (carte blanche de Nephos du 16/12 : « des popups pour que les gens
-- achètent », en s'inspirant des simulateurs populaires). On suit les conseils de Roblox
-- (« Contextual purchases ») : la bonne offre au bon moment, jamais au premier chargement,
-- jamais deux fenêtres l'une sur l'autre, et on dit clairement ce que ça apporte.
--
-- Les offres :
--   - Starter Pack : après 3 minutes de jeu (une fois par partie) ;
--   - Triple Hatch après 15 œufs ouverts, Auto Hatch après 40 ;
--   - Fast Crack après le 2e coffre ouvert ;
--   - VIP Carrier quand on porte son 3e coffre ;
--   - Boost x2 quand le boost se termine ;
--   - les packs après 8, 20 et 45 minutes de jeu ;
--   - un paquet de pièces quand il manque des pièces (le serveur envoie Remotes.Offer).
-- Règles : au plus une offre toutes les 3 minutes, chaque offre une seule fois par partie
-- (sauf les pièces : toutes les 10 minutes), jamais pendant qu'une fenêtre est ouverte ou
-- qu'un œuf éclot, et le réglage « Shop offers » les coupe toutes.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local GameData = require(Shared:WaitForChild("GameData"))
local Icons = require(Shared:WaitForChild("Icons"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Settings = require(Shared:WaitForChild("Settings"))
local Types = require(Shared:WaitForChild("Types"))

local HudKit = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("HudKit"))
local Toast = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Toast"))
local UIController = require(script.Parent:WaitForChild("UIController"))

local player = Players.LocalPlayer

local FONT = Enum.Font.FredokaOne
local DARK = Color3.fromRGB(45, 30, 70)
local GREEN = Color3.fromRGB(90, 210, 90)
local GREY = Color3.fromRGB(150, 150, 175)
local GAP = 3 * 60 -- secondes minimum entre deux offres (21/12 : « plus de pop up »)
local COINS_GAP = 10 * 60 -- entre deux offres de pièces
local FIRST_DELAY = 2 * 60 -- aucune offre pendant les 2 premières minutes

local OfferController = {}

type Pending = {
	kind: string,
	key: string,
	reason: string,
	target: number?, -- offre de pièces : le prix que le joueur veut atteindre
}

local screen: ScreenGui
local card: Frame
local cardScale: UIScale
local iconHolder: Frame
local titleLabel: TextLabel
local reasonLabel: TextLabel
local descriptionLabel: TextLabel
local buyButton: TextButton
local current: Pending? = nil
local queue: { Pending } = {}
local shownKeys: { [string]: boolean } = {}
local lastShown = -math.huge
local lastCoins = -math.huge
local lastHatch = -math.huge
local joinedAt = os.clock()

local function create(className: string, props: { [string]: any }, children: { Instance }?): any
	local object = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(object :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = object
	end
	if props.Parent then
		object.Parent = props.Parent
	end
	return object
end

local function corner(radius: number): UICorner
	return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function text(props: { [string]: any }): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
	}
	for key, value in props do
		base[key] = value
	end
	local label = create("TextLabel", base, {
		create("UIStroke", { Color = DARK, Thickness = 2 }),
	})
	return label
end

local function owns(key: string): boolean
	return player:GetAttribute(`Pass_{key}`) == true
end

-- Pièces qui manquent encore pour une offre de pièces (0 = le joueur a assez maintenant).
local function missingFor(offer: Pending): number
	local coins = player:GetAttribute("Coins")
	return math.max(0, (offer.target or 0) - (if typeof(coins) == "number" then coins else 0))
end

local function coinReason(missing: number): string
	return `You need {Format.number(missing)} more coins!`
end

-- Hauteur de la carte à l'écran. Sur PC, sous les messages et les annonces du haut (ils
-- s'arrêtent à 226, à l'échelle du HUD) : elle les cachait (vu dans Studio le 21/12). Sur
-- téléphone il n'y a pas la place : un peu plus bas que le milieu, sous la barre des mondes.
local function restPosition(): UDim2
	local camera = Workspace.CurrentCamera
	if UserInputService.TouchEnabled or not camera then
		return UDim2.new(0.5, 0, 0.58, 0)
	end
	local height = camera.ViewportSize.Y
	local half = card.Size.Y.Offset / 2 * cardScale.Scale
	local inset = GuiService:GetGuiInset().Y
	local lowest = height - half - 12
	local wanted = inset + 226 * HudKit.scaleFor(1.2) + 8 + 24 * cardScale.Scale + half
	return UDim2.new(0.5, 0, 0, math.min(math.max(height / 2, wanted), lowest))
end

local function hide()
	current = nil
	Toast.setOfferOpen(false)
	TweenService:Create(card, TweenInfo.new(0.2), { Position = UDim2.new(0.5, 0, 1.6, 0) }):Play()
	task.delay(0.2, function()
		if not current then
			screen.Enabled = false
		end
	end)
end

local function show(offer: Pending)
	local info: { name: string, description: string, price: number, icon: string }? = if offer.kind
			== "pass"
		then Monetization.getPass(offer.key)
		else Monetization.getProduct(offer.key)
	if not info then
		return
	end
	current = offer
	lastShown = os.clock()
	if offer.kind == "product" and string.sub(offer.key, 1, 5) == "coins" then
		lastCoins = os.clock()
	else
		shownKeys[offer.key] = true
	end
	for _, child in iconHolder:GetChildren() do
		child:Destroy()
	end
	local id = Icons[info.icon]
	if id and id ~= 0 then
		create("ImageLabel", {
			Image = `rbxassetid://{id}`,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(1, 1),
			Parent = iconHolder,
		})
	end
	titleLabel.Text = info.name
	reasonLabel.Text = offer.reason
	descriptionLabel.Text = info.description
	buyButton.Text = `R$ {info.price}`
	screen.Enabled = true
	Toast.setOfferOpen(true)
	card.Position = UDim2.new(0.5, 0, 1.6, 0)
	TweenService:Create(
		card,
		TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = restPosition() }
	):Play()
end

-- Met une offre en attente (montrée dès que le moment est bon).
local function propose(kind: string, key: string, reason: string)
	if kind == "pass" and owns(key) then
		return
	end
	-- Produit pas encore créé sur le Creator Dashboard (ID 0) : on ne le propose pas.
	if kind == "product" then
		local product = Monetization.getProduct(key)
		if not product or product.id == 0 then
			return
		end
	end
	if shownKeys[key] then
		return
	end
	for _, waiting in queue do
		if waiting.key == key then
			return
		end
	end
	table.insert(queue, { kind = kind, key = key, reason = reason })
end

local function canShowNow(): boolean
	local now = os.clock()
	return current == nil
		and Settings.get(player, "offers")
		and now - joinedAt >= FIRST_DELAY
		and now - lastShown >= GAP
		and now - lastHatch >= 5
		and not UIController.isPanelOpen()
end

local function build()
	screen = create("ScreenGui", {
		Name = "Offres",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 18, -- sous les annonces (20)
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	card = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1.6, 0),
		Size = UDim2.fromOffset(440, 270),
		BackgroundColor3 = Color3.fromRGB(80, 150, 240),
		Parent = screen,
	}, {
		corner(20),
		create("UIStroke", { Color = DARK, Thickness = 4 }),
		create("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 215, 235)),
			Rotation = 90,
		}),
	})
	-- Sur petit écran, la carte rapetisse.
	cardScale = create("UIScale", { Parent = card })
	local function fit()
		local camera = workspace.CurrentCamera
		if camera then
			local size = camera.ViewportSize
			-- Téléphone (750 x 381) : environ 0,7, pour ne pas cacher les compteurs.
			cardScale.Scale = math.clamp(math.min(size.X / 700, size.Y / 520), 0.5, 1)
			if current then
				card.Position = restPosition()
			end
		end
	end
	fit()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(fit)
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	-- Bandeau en haut avec la raison de l'offre.
	local banner = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0.8, 0, 0, 44),
		BackgroundColor3 = Color3.fromRGB(255, 165, 50),
		Parent = card,
	}, { corner(14), create("UIStroke", { Color = DARK, Thickness = 4 }) })
	reasonLabel = text({
		Size = UDim2.new(1, -20, 1, -10),
		Position = UDim2.fromOffset(10, 5),
		Parent = banner,
	})
	iconHolder = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(96, 96),
		Position = UDim2.fromOffset(24, 46),
		Parent = card,
	})
	-- Petits éclats qui tournent derrière l'icône (attire l'œil).
	local shine = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.3, 1.3),
		BackgroundColor3 = Color3.fromRGB(255, 230, 120),
		BackgroundTransparency = 0.5,
		ZIndex = 0,
		Parent = iconHolder,
	}, { corner(18) })
	shine.Name = "Eclat"
	TweenService
		:Create(shine, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {
			Rotation = 360,
		})
		:Play()
	titleLabel = text({
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -150, 0, 36),
		Position = UDim2.fromOffset(136, 46),
		Parent = card,
	})
	descriptionLabel = text({
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Size = UDim2.new(1, -150, 0, 92),
		Position = UDim2.fromOffset(136, 86),
		Parent = card,
	})
	create("UITextSizeConstraint", { MaxTextSize = 20, Parent = descriptionLabel })
	buyButton = create("TextButton", {
		Text = "",
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = GREEN,
		Size = UDim2.fromOffset(200, 56),
		Position = UDim2.new(0, 24, 1, -76),
		Parent = card,
	}, {
		corner(14),
		create("UIStroke", {
			Color = DARK,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("UIPadding", {
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 8),
		}),
	})
	local later = create("TextButton", {
		Text = "No thanks",
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = GREY,
		Size = UDim2.fromOffset(170, 56),
		Position = UDim2.new(1, -194, 1, -76),
		Parent = card,
	}, {
		corner(14),
		create("UIStroke", {
			Color = DARK,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
		}),
	})
	buyButton.Activated:Connect(function()
		local offer = current
		if offer then
			Remotes.RequestPurchase:FireServer(offer.kind, offer.key)
		end
		hide()
	end)
	later.Activated:Connect(hide)
end

-- Le plus petit paquet de pièces qui couvre ce qui manque (nil si aucun ne suffit : on ne
-- propose pas un paquet trop petit).
local function coinPackFor(missing: number): string?
	-- Même calcul que le serveur (ShopSystem.coinReference) : au moins le revenu d'un coffre
	-- du meilleur monde ouvert.
	local income = player:GetAttribute("Income")
	local best = player:GetAttribute("BestWorld")
	local perSecond = math.max(
		if typeof(income) == "number" then income else 0,
		if typeof(best) == "number" then GameData.getWorldChest(best).income else 0
	)
	for _, key in { "coinsSmall", "coinsMedium", "coinsLarge" } do
		if Monetization.getCoinPackAmount(key, perSecond) >= missing then
			return key
		end
	end
	return nil
end

function OfferController.start()
	build()

	-- Starter Pack après 3 minutes de jeu.
	task.delay(3 * 60, function()
		propose("pass", "starter", "Special offer for new players!")
	end)

	-- Packs (21/12) : le petit après 8 minutes, le moyen après 20 minutes de jeu.
	task.delay(8 * 60, function()
		propose("product", "packAdventurer", "Thanks for playing! Our best deal:")
	end)
	task.delay(20 * 60, function()
		propose("product", "packTreasure", "You're on fire! Get way more for less:")
	end)
	task.delay(45 * 60, function()
		propose("product", "packMega", "The biggest deal in the game:")
	end)

	-- Œufs, coffres.
	local hatched = 0
	local chests = 0
	Remotes.RewardGiven.OnClientEvent:Connect(function(reward: Types.Reward)
		if reward.egg then
			lastHatch = os.clock()
			hatched += if reward.pets then #reward.pets else 1
			if hatched >= 15 and not owns("tripleHatch") and not owns("tenHatch") then
				propose("pass", "tripleHatch", "You love hatching eggs!")
			end
			if hatched >= 40 then
				propose("pass", "autoHatch", "Tired of clicking?")
			end
			-- Œuf Robux (achat au hasard) : seulement là où c'est permis.
			if hatched >= 25 and player:GetAttribute("RandomItemsRestricted") == false then
				propose("product", "eggBig", "Want the best pets in the game? Dominus pets!")
			end
		elseif reward.chest then
			chests += 1
			if chests >= 2 then
				propose("pass", "fastCrack", "Waiting for your chests?")
			end
		end
	end)

	-- Porter son 3e coffre.
	local carried = 0
	player:GetAttributeChangedSignal("Carrying"):Connect(function()
		if player:GetAttribute("Carrying") ~= nil then
			carried += 1
			if carried >= 3 then
				propose("pass", "carrier", "Too slow with a chest?")
			end
		end
	end)

	-- Fin du boost x2.
	task.spawn(function()
		local wasBoosted = false
		while true do
			task.wait(5)
			local untilTime = player:GetAttribute("BoostUntil")
			local boosted = typeof(untilTime) == "number"
				and untilTime > Workspace:GetServerTimeNow()
			if wasBoosted and not boosted then
				shownKeys.boost = nil -- le boost peut être proposé à chaque fin de boost
				propose("product", "boost", "Your Boost x2 ended. Keep it going?")
			end
			wasBoosted = boosted
		end
	end)

	-- Il manque des pièces (le serveur le dit).
	Remotes.Offer.OnClientEvent:Connect(function(kind: any, amount: any)
		-- L'ennemi vient de prendre le coffre (EnemySystem, 20/12) : VIP Carrier = plus aucun
		-- ralentissement avec un coffre, le meilleur moyen de lui échapper.
		if kind == "stolen" then
			propose("pass", "carrier", "Your chest got stolen! Never slow down with a chest:")
			return
		end
		if kind ~= "coins" or typeof(amount) ~= "number" or amount <= 0 then
			return
		end
		if os.clock() - lastCoins < COINS_GAP then
			return
		end
		local key = coinPackFor(amount)
		if not key then
			return
		end
		local coins = player:GetAttribute("Coins")
		local target = amount + (if typeof(coins) == "number" then coins else 0)
		-- Une offre de pièces attend déjà : elle prend le dernier prix demandé.
		for _, waiting in queue do
			if waiting.target then
				waiting.key = key
				waiting.target = target
				return
			end
		end
		table.insert(queue, {
			kind = "product",
			key = key,
			reason = coinReason(amount),
			target = target,
		})
	end)

	-- Montre la première offre en attente quand le moment est bon.
	task.spawn(function()
		while true do
			task.wait(1)
			-- Une fenêtre s'ouvre par-dessus l'offre : on range l'offre (vu dans Studio le 21/12).
			if current and UIController.isPanelOpen() then
				hide()
			end
			-- Offre de pièces affichée : le montant suit les gains, et la carte se ferme dès
			-- que le joueur a assez.
			local shown = current
			if shown and shown.target then
				local missing = missingFor(shown)
				if missing <= 0 then
					hide()
				else
					reasonLabel.Text = coinReason(missing)
				end
			end
			if #queue > 0 and canShowNow() then
				local offer = table.remove(queue, 1) :: Pending
				local wanted = not (offer.kind == "pass" and owns(offer.key))
				if offer.target then
					-- Le joueur a pu gagner des pièces pendant l'attente : on recompte.
					local missing = missingFor(offer)
					local key = if missing > 0 then coinPackFor(missing) else nil
					if key then
						offer.key = key
						offer.reason = coinReason(missing)
					else
						wanted = false
					end
				end
				if wanted then
					show(offer)
				end
			end
			-- Une offre de pièces trop vieille ne veut plus rien dire.
			if #queue > 3 then
				table.remove(queue, 1)
			end
		end
	end)
end

return OfferController
