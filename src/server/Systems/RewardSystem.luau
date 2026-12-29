--!strict
-- Les récompenses gratuites du HUD (liste de Nephos du 15/12, façon « Free Main HUD Kit ») :
-- cadeau quotidien (Daily), cadeaux de temps de jeu (Rewards), codes (Codes), et les réglages
-- (Settings). Le client demande, le serveur vérifie et donne.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local Settings = require(Shared:WaitForChild("Settings"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))

local Modules = script.Parent.Parent:WaitForChild("Modules")
local Codes = require(Modules:WaitForChild("Codes"))
local QuestEvents = require(Modules:WaitForChild("QuestEvents"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local ShopSystem = require(Systems:WaitForChild("ShopSystem"))

local COOLDOWN = 0.5
local MAX_CODE_LENGTH = 40
local MAX_SAVED_CODES = 200

local RewardSystem = {}

local lastAction: { [Player]: number } = {}
local sessionStart: { [Player]: number } = {}
local giftsClaimed: { [Player]: { [number]: boolean } } = {}

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < COOLDOWN then
		return true
	end
	lastAction[player] = now
	return false
end

-- Pièces pour « n minutes de revenu ».
local function coinsFor(player: Player, data: Types.PlayerData, minutes: number): number
	local perSecond = ShopSystem.coinReference(player, data)
	return math.floor(math.max(Rewards.MIN_COINS_PER_MINUTE * minutes, perSecond * minutes * 60))
end

-- Faux (et message) si la récompense est un pet et que l'inventaire est plein : le joueur
-- garde sa récompense et la reprend après avoir vendu un pet.
local function hasRoom(player: Player, data: Types.PlayerData, info: Rewards.RewardInfo): boolean
	if info.kind == "pet" and #data.pets >= DataSystem.getMaxInventory(data) then
		Remotes.Notify:FireClient(player, "Your pet inventory is full! Sell a pet first.")
		return false
	end
	return true
end

-- Donne une récompense et prévient le joueur. source = texte du popup ("Daily gift"...).
function RewardSystem.give(
	player: Player,
	data: Types.PlayerData,
	info: Rewards.RewardInfo,
	source: string
): boolean
	local kind = info.kind
	if kind == "spin" and player:GetAttribute("RandomItemsRestricted") ~= false then
		-- La roue est cachée dans ce pays : des pièces à la place.
		kind = "coins"
		info = { kind = "coins", amount = Rewards.SPIN_COINS_MINUTES, pet = nil }
	end
	if kind == "coins" then
		local amount = coinsFor(player, data, info.amount)
		data.coins += amount
		data.totalEarned += amount
		local reward: Types.Reward = { coins = amount, source = source }
		Remotes.RewardGiven:FireClient(player, reward)
	elseif kind == "boost" then
		data.boostUntil = math.max(os.time(), data.boostUntil) + info.amount * 60
		Remotes.Notify:FireClient(player, `{source}: Boost x2 for {info.amount} minutes!`)
	elseif kind == "deco" then
		local chest = GameData.getWorldChest(DataSystem.getBestWorld(data))
		local decoId = chest.deco
		if decoId and DataSystem.addDeco(data, decoId, info.amount) then
			local reward: Types.Reward = { deco = decoId, source = source }
			Remotes.RewardGiven:FireClient(player, reward)
		else
			-- Plus de place pour cette déco : des pièces à la place.
			local amount = coinsFor(player, data, 30)
			data.coins += amount
			data.totalEarned += amount
			Remotes.Notify:FireClient(player, `{source}: +{Format.number(amount)} coins!`)
		end
	elseif kind == "pet" then
		local petId = info.pet
		if petId and DataSystem.addPet(player, data, petId, true) then
			local reward: Types.Reward = { pet = petId, source = source }
			Remotes.RewardGiven:FireClient(player, reward)
		else
			-- Inventaire plein : on ne perd pas le pet, le joueur peut réessayer.
			Remotes.Notify:FireClient(player, "Your pet inventory is full! Sell a pet first.")
			return false
		end
	elseif kind == "chest" then
		-- Coffres Légendaires livrés sur l'établi (comme l'achat Robux « Legendary Chest »).
		data.pendingChests += info.amount
		Remotes.Notify:FireClient(
			player,
			`{source}: {if info.amount > 1
				then `{info.amount} Legendary chests`
				else "a Legendary chest"} delivered to your workbench!`
		)
	elseif kind == "spin" then
		data.spins += info.amount
		Remotes.Notify:FireClient(
			player,
			`{source}: +{info.amount} Lucky Spin{if info.amount > 1 then "s" else ""}! Open More, then Spin.`
		)
	end
	DataSystem.replicate(player)
	return true
end

local function onClaimDaily(player: Player)
	if tooFast(player) then
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	local today = Rewards.dayNumber(os.time())
	if data.lastDailyDay == today then
		Remotes.Notify:FireClient(player, "Come back tomorrow for your next daily gift!")
		return
	end
	local index = Rewards.nextDailyIndex(data.dailyStreak, data.lastDailyDay, today)
	if not hasRoom(player, data, Rewards.DAILY[index]) then
		return
	end
	data.dailyStreak = if data.lastDailyDay == today - 1 then data.dailyStreak + 1 else 1
	data.lastDailyDay = today
	-- Bonus de série (19/12) : les pièces grossissent à chaque semaine complète.
	local info: Rewards.RewardInfo = Rewards.DAILY[index]
	local multiplier = Rewards.streakMultiplier(data.dailyStreak)
	if info.kind == "coins" and multiplier > 1 then
		local boosted: Rewards.RewardInfo =
			{ kind = "coins", amount = math.floor(info.amount * multiplier) }
		info = boosted
	end
	RewardSystem.give(player, data, info, `Daily gift (day {index})`)
	QuestEvents.fire(player, "daily", 1)
end

local function onClaimGift(player: Player, index: any)
	if typeof(index) ~= "number" or tooFast(player) then
		return
	end
	local gift = Rewards.GIFTS[index]
	local data = DataSystem.get(player)
	local claimed = giftsClaimed[player]
	local started = sessionStart[player]
	if not gift or not data or not claimed or not started or claimed[index] then
		return
	end
	if os.time() - started < gift.minutes * 60 then
		Remotes.Notify:FireClient(player, "This gift is not ready yet!")
		return
	end
	if not hasRoom(player, data, gift) then
		return
	end
	claimed[index] = true
	local list = {}
	for i in claimed do
		table.insert(list, tostring(i))
	end
	player:SetAttribute("GiftsClaimed", table.concat(list, ","))
	RewardSystem.give(player, data, gift, `Playtime gift ({gift.minutes} min)`)
end

local function onRedeemCode(player: Player, text: any)
	if typeof(text) ~= "string" or #text > MAX_CODE_LENGTH or tooFast(player) then
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	local code = string.upper((string.gsub(text, "%s", "")))
	local info = Codes[code]
	if not info then
		Remotes.Notify:FireClient(player, "This code does not exist.")
		return
	end
	if info.expires and os.time() > info.expires then
		Remotes.Notify:FireClient(player, "This code has expired.")
		return
	end
	if table.find(data.codes, code) then
		Remotes.Notify:FireClient(player, "You already used this code!")
		return
	end
	if not hasRoom(player, data, info) then
		return
	end
	if #data.codes >= MAX_SAVED_CODES then
		table.remove(data.codes, 1)
	end
	table.insert(data.codes, code)
	RewardSystem.give(player, data, info, `Code {code}`)
end

local function applySettings(player: Player, data: Types.PlayerData)
	for _, info in Settings.List do
		local value = data.settings[info.id]
		player:SetAttribute(`Setting_{info.id}`, if value == nil then info.default else value)
	end
end

local function onSetSetting(player: Player, id: any, value: any)
	if typeof(id) ~= "string" or typeof(value) ~= "boolean" or not Settings.exists(id) then
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	data.settings[id] = value
	player:SetAttribute(`Setting_{id}`, value)
end

local function onPlayerAdded(player: Player)
	sessionStart[player] = os.time()
	giftsClaimed[player] = {}
	player:SetAttribute("SessionStart", os.time())
	player:SetAttribute("GiftsClaimed", "")
end

function RewardSystem.init()
	-- Dans init() : avant que DataSystem.start() commence à charger les joueurs.
	DataSystem.onLoaded(applySettings)
end

function RewardSystem.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
		sessionStart[player] = nil
		giftsClaimed[player] = nil
	end)
	Remotes.ClaimDaily.OnServerEvent:Connect(onClaimDaily)
	Remotes.ClaimGift.OnServerEvent:Connect(onClaimGift)
	Remotes.RedeemCode.OnServerEvent:Connect(onRedeemCode)
	Remotes.SetSetting.OnServerEvent:Connect(onSetSetting)
end

return RewardSystem
