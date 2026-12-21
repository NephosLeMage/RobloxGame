--!strict
-- Les achats en Robux : Game Pass, Developer Products, starter pack et gains hors ligne.
-- La liste et les prix sont dans shared/Monetization.luau.
--
-- Règles importantes :
--   - Tout est donné par le serveur, dans ProcessReceipt (jamais par le client).
--   - Chaque achat est noté (PurchaseId) pour ne jamais être donné deux fois.
--   - Les œufs Robux (objets au hasard) affichent leurs chances, et sont cachés
--     dans les pays où ce genre d'achat est interdit (PolicyService).

local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Trails = require(Shared:WaitForChild("Trails"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local PassSystem = require(Systems:WaitForChild("PassSystem"))

local BOOST_DURATION = 30 * 60
-- Revenu hors ligne (les coffres continuent de craquer) : 6 h au plus, 24 h avec le pass
-- "Offline Earnings", 72 h avec le pass "Super Offline" (liste de Nephos du 15/12).
local OFFLINE_HOURS = 6
local OFFLINE_PASS_HOURS = 24
local SUPER_OFFLINE_HOURS = 72
local STARTER_COINS = 5000
local MAX_RECEIPTS = 50

local ShopSystem = {}

local random = Random.new()
local lastRequest: { [Player]: number } = {}
local restricted: { [Player]: boolean } = {}

local function studioTest(): boolean
	return Monetization.STUDIO_TEST and RunService:IsStudio()
end

------------------------------------------------------------------------
-- Ce que donne chaque achat
------------------------------------------------------------------------

-- Ajoute un pet même si l'inventaire est plein (un achat Robux doit toujours être livré).
-- silent = pas d'annonce automatique pour tout le serveur.
function ShopSystem.forceAddPet(
	player: Player,
	data: Types.PlayerData,
	petId: string,
	silent: boolean?
)
	if not DataSystem.addPet(player, data, petId, silent) then
		table.insert(data.pets, { uid = data.nextUid, id = petId, equipped = false })
		data.nextUid += 1
		data.index[petId] = true
	end
end
local forceAddPet = ShopSystem.forceAddPet

-- Boost x2 de 30 minutes (ajouté au boost en cours).
function ShopSystem.addBoost(data: Types.PlayerData)
	data.boostUntil = math.max(os.time(), data.boostUntil) + BOOST_DURATION
end
local addBoost = ShopSystem.addBoost

-- Un pet tiré dans le meilleur œuf ouvert, avec les chances d'un œuf Robux.
function ShopSystem.rollRobuxEggPet(_player: Player, size: string): string
	-- Pets Dominus de l'œuf (21/12) : les mêmes pour tout le monde.
	local egg = GameData.getEgg(if size == "big" then "robuxBig" else "robuxSmall")
	assert(egg, "œuf Robux introuvable")
	return GameData.roll(egg.drops, random)
end

-- L'œuf Robux posé dans la ville qui correspond à un produit (pour l'animation d'éclosion).
local function shopEggFor(key: string): GameData.EggInfo?
	for _, egg in GameData.ShopEggs do
		if egg.product == key then
			return egg
		end
	end
	return nil
end

-- Revenu de référence pour les gains en pièces achetés : au moins le revenu d'un coffre du
-- meilleur monde ouvert (même sans coffre posé).
function ShopSystem.coinReference(player: Player, data: Types.PlayerData): number
	local best = DataSystem.getBestWorld(data)
	return math.max(
		DataSystem.getEffectiveIncome(player, data),
		GameData.getWorldChest(best).income
	)
end

local function grantProduct(
	player: Player,
	data: Types.PlayerData,
	product: Monetization.ProductInfo
)
	local key = product.key
	if key == "eggSmall" or key == "eggBig" then
		local petId = ShopSystem.rollRobuxEggPet(player, if key == "eggBig" then "big" else "small")
		forceAddPet(player, data, petId)
		-- Même animation d'éclosion que les œufs du monde (19/12 : les œufs Robux sont de
		-- vrais œufs dans la ville).
		local egg = shopEggFor(key)
		local reward: Types.Reward = {
			pet = petId,
			pets = { petId },
			egg = if egg then egg.id else nil,
			source = product.name,
		}
		Remotes.RewardGiven:FireClient(player, reward)
	elseif key == "spin1" or key == "spin5" then
		local count = if key == "spin5" then 5 else 1
		data.spins += count
		Remotes.Notify:FireClient(
			player,
			`+{count} Lucky Spin{if count > 1 then "s" else ""}! Spin the wheel!`
		)
	elseif Monetization.kindOf(key) == "donate" then
		Remotes.Notify:FireClient(player, "Thank you so much for your donation!")
		if product.price >= 100 then
			Remotes.Announce:FireAllClients(
				`{player.DisplayName} donated {product.price} Robux! Thank you!`,
				Color3.fromRGB(255, 120, 200)
			)
		end
	elseif key == "coinsSmall" or key == "coinsMedium" or key == "coinsLarge" then
		local reference = ShopSystem.coinReference(player, data)
		local amount = Monetization.getCoinPackAmount(key, reference)
		data.coins += amount
		data.totalEarned += amount
		local reward: Types.Reward = { coins = amount, source = product.name }
		Remotes.RewardGiven:FireClient(player, reward)
	elseif key == "legendaryChest" then
		data.pendingChests += 1
		Remotes.Notify:FireClient(player, "Legendary chest delivered to your workbench!")
	elseif key == "boost" then
		addBoost(data)
		Remotes.Notify:FireClient(player, "Boost x2 active for 30 minutes")
	elseif Monetization.Packs[key] then
		-- Pack (21/12) : pièces, coffres Légendaires, boosts et parfois une traînée.
		local pack = Monetization.Packs[key]
		local reference = ShopSystem.coinReference(player, data)
		local amount = math.floor(math.max(pack.minimum, reference * pack.hours * 3600))
		data.coins += amount
		data.totalEarned += amount
		data.pendingChests += pack.chests
		for _ = 1, pack.boosts do
			addBoost(data)
		end
		local packTrail = pack.trail and Trails.get(pack.trail)
		if packTrail and not table.find(data.trails, packTrail.id) then
			table.insert(data.trails, packTrail.id)
			data.trail = packTrail.id
			player:SetAttribute("Trail", packTrail.id)
		end
		local reward: Types.Reward = { coins = amount, source = product.name }
		Remotes.RewardGiven:FireClient(player, reward)
		Remotes.Notify:FireClient(
			player,
			`{product.name}: {pack.chests} Legendary Chest{if pack.chests > 1 then "s" else ""} on your workbench and Boost x2!`
		)
	elseif Trails.byProduct(key) then
		-- Traînée achetée en Robux : gardée pour toujours et mise tout de suite.
		local trail = Trails.byProduct(key) :: Trails.TrailInfo
		if not table.find(data.trails, trail.id) then
			table.insert(data.trails, trail.id)
		end
		data.trail = trail.id
		player:SetAttribute("Trail", trail.id)
		Remotes.Notify:FireClient(player, `New trail: {trail.name}!`)
	else
		-- Skin de maison acheté en Robux : gardé pour toujours et mis tout de suite.
		for _, skin in GameData.HouseSkins do
			if skin.product == key then
				if not table.find(data.skins, skin.id) then
					table.insert(data.skins, skin.id)
				end
				data.houseSkin = skin.id
				Remotes.Notify:FireClient(player, `New house skin: {skin.name}!`)
			end
		end
	end
end

local function claimStarter(player: Player)
	local data = DataSystem.get(player)
	if not data or data.starterClaimed or not PassSystem.owns(player, "starter") then
		return
	end
	data.starterClaimed = true
	forceAddPet(player, data, "etoilou")
	data.coins += STARTER_COINS
	addBoost(data)
	DataSystem.replicate(player)
	local reward: Types.Reward = { pet = "etoilou", source = "Starter pack" }
	Remotes.RewardGiven:FireClient(player, reward)
	Remotes.Notify:FireClient(
		player,
		`Starter pack: +{Format.number(STARTER_COINS)} coins and boost x2!`
	)
end

local function offlineHours(player: Player): number
	if PassSystem.owns(player, "superOffline") then
		return SUPER_OFFLINE_HOURS
	elseif PassSystem.owns(player, "offline") then
		return OFFLINE_PASS_HOURS
	end
	return OFFLINE_HOURS
end

-- Pendant l'absence, chaque coffre posé a continué de rapporter des pièces : son revenu de
-- base jusqu'à la fin du craquage, puis 2 fois plus une fois craqué, pendant offlineHours()
-- au plus.
-- since et now : départ de la dernière partie et arrivée dans celle-ci.
local function giveOfflineEarnings(
	player: Player,
	data: Types.PlayerData,
	since: number,
	now: number
)
	if since <= 0 then
		return
	end
	local hours = offlineHours(player)
	local limit = math.min(now, since + hours * 3600)
	local best = DataSystem.getBestWorld(data)
	local earned = 0
	for _, cracking in data.benches do
		local seconds = math.min(cracking.finishAt, limit) - since
		if seconds > 0 then
			earned += GameData.getCrackingIncome(cracking.chest, best, cracking.size) * seconds
		end
		local crackedSeconds = limit - math.max(cracking.finishAt, since)
		if crackedSeconds > 0 then
			earned += GameData.getCrackedIncome(cracking.chest, best, cracking.size) * crackedSeconds
		end
	end
	local multiplier = GameData.getCoinMultiplier(DataSystem.getUpgradeLevel(data, "treasure"))
		* DataSystem.getDecoMultiplier(data)
		* (if PassSystem.owns(player, "coins2x") then 2 else 1)
	local amount = math.floor(earned * multiplier)
	if amount > 0 then
		data.coins += amount
		data.totalEarned += amount
		DataSystem.replicate(player)
		local tip = if hours < OFFLINE_PASS_HOURS
			then " (6h max: get Offline Earnings for 24h!)"
			else ""
		Remotes.Notify:FireClient(
			player,
			`While you were away, your chests made {Format.number(amount)} coins!{tip}`
		)
	end
end

------------------------------------------------------------------------
-- Achats
------------------------------------------------------------------------

local function processReceipt(receipt): Enum.ProductPurchaseDecision
	local product = Monetization.getProductById(receipt.ProductId)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and DataSystem.get(player)
	if not product or not player or not data then
		-- Roblox réessaiera plus tard (par exemple quand le joueur revient).
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	-- Déjà donné, mais la sauvegarde avait échoué : on ne donne rien de plus, on resauvegarde.
	if not table.find(data.receipts, purchaseId) then
		grantProduct(player, data, product)
		-- Robux vraiment dépensés (classement des donateurs). Les achats de test de Studio ne
		-- comptent pas.
		if
			not RunService:IsStudio()
			and receipt.CurrencyType == Enum.CurrencyType.Robux
			and typeof(receipt.CurrencySpent) == "number"
		then
			data.robuxSpent += math.max(0, receipt.CurrencySpent)
		end
		table.insert(data.receipts, purchaseId)
		while #data.receipts > MAX_RECEIPTS do
			table.remove(data.receipts, 1)
		end
		DataSystem.replicate(player)
	end
	-- On dit « livré » à Roblox seulement si l'achat est bien sauvegardé. Sinon Roblox
	-- redemandera plus tard, et le joueur ne perd pas ce qu'il a payé.
	if DataSystem.saveNow(player) or RunService:IsStudio() then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Propose un Game Pass (boutique, raccourcis du HUD, plaques de la ville).
function ShopSystem.promptPass(player: Player, key: string)
	local pass = Monetization.getPass(key)
	if not pass then
		return
	end
	if PassSystem.owns(player, key) then
		Remotes.Notify:FireClient(player, "You already own this pass!")
	elseif pass.id ~= 0 then
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	elseif studioTest() then
		PassSystem.grant(player, key)
		Remotes.Notify:FireClient(player, `(Studio test) Pass "{pass.name}" given for free.`)
	else
		Remotes.Notify:FireClient(player, "Coming soon!")
	end
end

-- Propose un Developer Product (boutique, œufs Robux de la ville...).
function ShopSystem.requestProduct(player: Player, key: string)
	local product = Monetization.getProduct(key)
	local data = DataSystem.get(player)
	if not product or not data then
		return
	end
	-- Traînée déjà achetée : on ne la fait pas payer une 2e fois.
	local trail = Trails.byProduct(product.key)
	if trail and table.find(data.trails, trail.id) then
		Remotes.Notify:FireClient(player, "You already own this trail!")
		return
	end
	-- Skin de maison déjà acheté : on ne le fait pas payer une 2e fois.
	for _, skin in GameData.HouseSkins do
		if skin.product == product.key and table.find(data.skins, skin.id) then
			Remotes.Notify:FireClient(player, "You already own this skin!")
			return
		end
	end
	if product.randomItem and restricted[player] ~= false then
		Remotes.Notify:FireClient(player, "This purchase is not available in your country.")
		return
	end
	if product.id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, product.id)
	elseif studioTest() then
		grantProduct(player, data, product)
		DataSystem.replicate(player)
		Remotes.Notify:FireClient(player, `(Studio test) "{product.name}" given for free.`)
	else
		Remotes.Notify:FireClient(player, "Coming soon!")
	end
end

local function onRequestPurchase(player: Player, kind: any, key: any)
	if typeof(kind) ~= "string" or typeof(key) ~= "string" then
		return
	end
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 1 then
		return
	end
	lastRequest[player] = now

	if kind == "pass" then
		ShopSystem.promptPass(player, key)
	elseif kind == "product" then
		ShopSystem.requestProduct(player, key)
	end
end

-- Vérifie si les objets payants au hasard sont autorisés pour ce joueur.
local function checkPolicy(player: Player)
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	-- En cas d'erreur, on cache les œufs Robux par prudence.
	local isRestricted = if ok then policy.ArePaidRandomItemsRestricted == true else true
	if RunService:IsStudio() and not ok then
		isRestricted = false
	end
	if not player.Parent then
		return -- parti pendant la vérification
	end
	restricted[player] = isRestricted
	player:SetAttribute("RandomItemsRestricted", isRestricted)
end

function ShopSystem.start()
	MarketplaceService.ProcessReceipt = processReceipt
	Remotes.RequestPurchase.OnServerEvent:Connect(onRequestPurchase)

	Players.PlayerAdded:Connect(checkPolicy)
	for _, player in Players:GetPlayers() do
		task.spawn(checkPolicy, player)
	end

	-- À l'arrivée : starter pack et gains hors ligne (une fois les pass vérifiés).
	DataSystem.onLoaded(function(player, data)
		-- Notés avant d'attendre : une sauvegarde automatique remplace lastOnline.
		local since, now = data.lastOnline, os.time()
		PassSystem.waitReady(player)
		if DataSystem.get(player) ~= data then
			return -- parti pendant l'attente
		end
		giveOfflineEarnings(player, data, since, now)
		claimStarter(player)
		DataSystem.replicate(player)
		DataSystem.applyWalkSpeed(player)
	end)

	-- Un pass acheté pendant la partie : on applique son effet tout de suite.
	PassSystem.onGranted(function(player, key)
		if key == "starter" then
			claimStarter(player)
		end
		DataSystem.replicate(player)
		DataSystem.applyWalkSpeed(player)
		local pass = Monetization.getPass(key)
		if pass and key ~= "vipWorld" then
			Remotes.Notify:FireClient(player, `Thank you! "{pass.name}" is now active.`)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		restricted[player] = nil
	end)
end

return ShopSystem
