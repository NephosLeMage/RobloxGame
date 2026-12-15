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
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local PassSystem = require(Systems:WaitForChild("PassSystem"))
local GateSystem = require(Systems:WaitForChild("GateSystem"))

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
local function forceAddPet(player: Player, data: Types.PlayerData, petId: string)
	if not DataSystem.addPet(player, data, petId) then
		table.insert(data.pets, { uid = data.nextUid, id = petId, equipped = false })
		data.nextUid += 1
	end
end

local function addBoost(data: Types.PlayerData)
	data.boostUntil = math.max(os.time(), data.boostUntil) + BOOST_DURATION
end

local function grantProduct(
	player: Player,
	data: Types.PlayerData,
	product: Monetization.ProductInfo
)
	local key = product.key
	if key == "eggSmall" or key == "eggBig" then
		local bestEgg = GameData.getBestEgg(function(world)
			return GateSystem.canEnter(player, world)
		end)
		local drops =
			GameData.getBoostedDrops(bestEgg.drops, if key == "eggBig" then "big" else "small")
		local petId = GameData.roll(drops, random)
		forceAddPet(player, data, petId)
		local reward: Types.Reward = { pet = petId, source = product.name }
		Remotes.RewardGiven:FireClient(player, reward)
	elseif key == "coinsSmall" or key == "coinsMedium" or key == "coinsLarge" then
		-- Au moins le revenu d'un coffre du meilleur monde ouvert (même sans coffre posé).
		local best = DataSystem.getBestWorld(data)
		local reference = math.max(
			DataSystem.getEffectiveIncome(player, data),
			GameData.getWorldChest(best).income
		)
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
		Remotes.Notify:FireClient(player, "Boost x2 active for 30 minutes ⚡")
	else
		-- Skin de maison acheté en Robux : gardé pour toujours et mis tout de suite.
		for _, skin in GameData.HouseSkins do
			if skin.product == key then
				if not table.find(data.skins, skin.id) then
					table.insert(data.skins, skin.id)
				end
				data.houseSkin = skin.id
				Remotes.Notify:FireClient(player, `🏠 New house skin: {skin.name}!`)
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

-- Pendant l'absence, chaque coffre posé a continué de craquer et de rapporter des pièces,
-- jusqu'à la fin de son craquage, et pendant offlineHours() au plus.
local function giveOfflineEarnings(player: Player, data: Types.PlayerData)
	if data.lastOnline <= 0 then
		return
	end
	local now = os.time()
	local hours = offlineHours(player)
	local limit = math.min(now, data.lastOnline + hours * 3600)
	local best = DataSystem.getBestWorld(data)
	local earned = 0
	for _, cracking in data.benches do
		local seconds = math.min(cracking.finishAt, limit) - data.lastOnline
		if seconds > 0 then
			earned += GameData.getChestIncome(cracking.chest, best) * seconds
		end
	end
	local multiplier = GameData.getCoinMultiplier(DataSystem.getUpgradeLevel(data, "treasure"))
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
	if table.find(data.receipts, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	grantProduct(player, data, product)
	table.insert(data.receipts, purchaseId)
	while #data.receipts > MAX_RECEIPTS do
		table.remove(data.receipts, 1)
	end
	DataSystem.replicate(player)
	DataSystem.saveNow(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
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
	elseif kind == "product" then
		local product = Monetization.getProduct(key)
		local data = DataSystem.get(player)
		if not product or not data then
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
		PassSystem.waitReady(player)
		giveOfflineEarnings(player, data)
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
