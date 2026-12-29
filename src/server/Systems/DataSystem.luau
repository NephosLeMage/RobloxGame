--!strict
-- Chargement et sauvegarde des données des joueurs (pièces, pets, améliorations).
-- Les autres systèmes passent par DataSystem.get(player) pour lire/modifier les données,
-- puis appellent DataSystem.replicate(player) pour mettre à jour l'écran du joueur.
--
-- Sauvegarde : au départ du joueur, toutes les 60 secondes, et à la fermeture du serveur.
--
-- Une sauvegarde n'est ouverte que par UN serveur à la fois (champ « session »). Quand on
-- change de serveur très vite, le nouveau attend que l'ancien ait fini d'écrire : sinon il
-- chargerait une vieille version et la dernière minute de jeu serait perdue.
--
-- Dans Studio, il faut activer "Enable Studio Access to API Services" (Game Settings > Security),
-- sinon le jeu marche quand même mais rien n'est sauvegardé.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Trails = require(Shared:WaitForChild("Trails"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local Format = require(Shared:WaitForChild("Format"))
local Settings = require(Shared:WaitForChild("Settings"))
local Quests = require(Shared:WaitForChild("Quests"))
local Levels = require(Shared:WaitForChild("Levels"))
local BattlePass = require(Shared:WaitForChild("BattlePass"))
local PetIndex = require(Shared:WaitForChild("PetIndex"))
local LuckyHour = require(Shared:WaitForChild("LuckyHour"))
local Titles = require(Shared:WaitForChild("Titles"))
local Rebirths = require(Shared:WaitForChild("Rebirths"))

local PassSystem = require(script.Parent:WaitForChild("PassSystem"))

type PlayerData = Types.PlayerData

local STORE_NAME = "PlayerData_v1"
local DATA_VERSION = 1
local AUTOSAVE_INTERVAL = 60
-- Dans Studio on n'insiste pas (sinon on attend 15 s si l'accès API est coupé).
local MAX_ATTEMPTS = if RunService:IsStudio() then 1 else 4
-- Une session sans nouvelles depuis ce temps est oubliée (serveur planté).
local SESSION_TIMEOUT = 90
-- Sauvegarde encore ouverte ailleurs : 6 essais, un toutes les 3 s, puis on la prend.
local SESSION_ATTEMPTS = 6
local SESSION_WAIT = 3
-- Pets gardés au chargement : plus que la place dans le sac, car un pet acheté en Robux est
-- toujours livré, même quand il est plein.
local MAX_SAVED_PETS = GameData.getMaxInventory(9) + 200

local DataSystem = {}

-- Une ouverture de la sauvegarde. closed = la dernière écriture (départ du joueur) est partie :
-- plus aucune autre ne doit passer après elle.
type Session = { id: string, closed: boolean }

local profiles: { [Player]: PlayerData } = {}
local sessions: { [Player]: Session } = {} -- absent = on ne sauvegarde pas ce joueur
local stateQueued: { [Player]: boolean } = {} -- mise à jour de l'écran déjà prévue
local loadedCallbacks: { (Player, PlayerData) -> () } = {}
local store: DataStore? = nil

local function key(player: Player): string
	return "player_" .. player.UserId
end

local function defaultData(): PlayerData
	return {
		version = DATA_VERSION,
		coins = GameData.STARTING_COINS,
		totalEarned = 0,
		nextUid = 1,
		pets = {},
		upgrades = {},
		benches = {},
		worlds = {},
		boostUntil = 0,
		lastOnline = 0,
		starterClaimed = false,
		pendingChests = 0,
		receipts = {},
		grantedPasses = {},
		skins = { "cottage" },
		houseSkin = "cottage",
		trails = {},
		trail = "",
		spins = 0,
		robuxSpent = 0,
		timePlayed = 0,
		decos = {},
		placedDecos = {},
		dailyStreak = 0,
		lastDailyDay = 0,
		codes = {},
		settings = {},
		quests = {},
		questsDone = 0,
		level = 1,
		xp = 0,
		passSeason = BattlePass.SEASON,
		passXp = 0,
		passClaimed = {},
		index = {},
		indexClaimed = {},
		titles = {},
		title = Titles.DEFAULT,
		stats = {},
		freeChests = {},
		templeOpen = false,
		rebirths = 0,
	}
end

local function isValidNumber(value: any): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value < math.huge
end

-- Vérifie et nettoie ce qui vient du DataStore (au cas où le format change un jour).
local function sanitize(raw: any): PlayerData
	local data = defaultData()
	if typeof(raw) ~= "table" then
		return data
	end
	if isValidNumber(raw.coins) then
		data.coins = raw.coins
	end
	if isValidNumber(raw.totalEarned) then
		data.totalEarned = raw.totalEarned
	end
	if isValidNumber(raw.nextUid) then
		data.nextUid = math.floor(raw.nextUid)
	end
	if typeof(raw.upgrades) == "table" then
		for _, upgrade in GameData.Upgrades do
			local level = raw.upgrades[upgrade.id]
			if isValidNumber(level) then
				data.upgrades[upgrade.id] = math.clamp(math.floor(level), 0, upgrade.maxLevel)
			end
		end
	end
	if typeof(raw.pets) == "table" then
		local maxEquipped = GameData.getMaxEquipped(data.upgrades.slots or 0, true)
		local equippedCount = 0
		for _, entry in raw.pets do
			if
				typeof(entry) == "table"
				and typeof(entry.id) == "string"
				and GameData.Pets[entry.id] ~= nil
				and isValidNumber(entry.uid)
				and #data.pets < MAX_SAVED_PETS
			then
				local equipped = entry.equipped == true and equippedCount < maxEquipped
				if equipped then
					equippedCount += 1
				end
				local tier = if typeof(entry.tier) == "number"
					then math.clamp(math.floor(entry.tier), 0, GameData.MAX_TIER)
					else 0
				table.insert(data.pets, {
					uid = entry.uid,
					id = entry.id,
					equipped = equipped,
					tier = if tier > 0 then tier else nil,
				})
				data.nextUid = math.max(data.nextUid, entry.uid + 1)
			end
		end
	end
	if typeof(raw.worlds) == "table" then
		for _, world in GameData.Worlds do
			if raw.worlds[world.id] == true then
				data.worlds[world.id] = true
			end
		end
	end
	if isValidNumber(raw.boostUntil) then
		data.boostUntil = raw.boostUntil
	end
	if isValidNumber(raw.lastOnline) then
		data.lastOnline = raw.lastOnline
	end
	data.starterClaimed = raw.starterClaimed == true
	if isValidNumber(raw.pendingChests) then
		data.pendingChests = math.min(math.floor(raw.pendingChests), 100)
	end
	if typeof(raw.receipts) == "table" then
		for _, receipt in raw.receipts do
			if typeof(receipt) == "string" and #data.receipts < 50 then
				table.insert(data.receipts, receipt)
			end
		end
	end
	if typeof(raw.skins) == "table" then
		for _, skinId in raw.skins do
			if
				typeof(skinId) == "string"
				and GameData.getHouseSkin(skinId)
				and not table.find(data.skins, skinId)
			then
				table.insert(data.skins, skinId)
			end
		end
	end
	if typeof(raw.houseSkin) == "string" and table.find(data.skins, raw.houseSkin) then
		data.houseSkin = raw.houseSkin
	end
	if typeof(raw.trails) == "table" then
		for _, trailId in raw.trails do
			if
				typeof(trailId) == "string"
				and Trails.get(trailId)
				and not table.find(data.trails, trailId)
			then
				table.insert(data.trails, trailId)
			end
		end
	end
	if typeof(raw.trail) == "string" and table.find(data.trails, raw.trail) then
		data.trail = raw.trail
	end
	if isValidNumber(raw.spins) then
		data.spins = math.min(math.floor(raw.spins), 10000)
	end
	if isValidNumber(raw.robuxSpent) then
		data.robuxSpent = math.floor(raw.robuxSpent)
	end
	if isValidNumber(raw.timePlayed) then
		data.timePlayed = math.floor(raw.timePlayed)
	end
	if typeof(raw.grantedPasses) == "table" then
		for _, key in raw.grantedPasses do
			if typeof(key) == "string" and #data.grantedPasses < 20 then
				table.insert(data.grantedPasses, key)
			end
		end
	end
	-- Décorations : seulement des décos connues, et jamais plus de décos posées que de places
	-- ou d'exemplaires possédés.
	if typeof(raw.decos) == "table" then
		for decoId, count in raw.decos do
			if typeof(decoId) == "string" and GameData.Decos[decoId] and isValidNumber(count) then
				local amount = math.min(math.floor(count), GameData.MAX_DECO_COUNT)
				if amount > 0 then
					data.decos[decoId] = amount
				end
			end
		end
	end
	if typeof(raw.placedDecos) == "table" then
		local spots = GameData.getDecoSpots(data.upgrades.casino or 0)
		local used: { [string]: number } = {}
		for _, decoId in raw.placedDecos do
			if
				typeof(decoId) == "string"
				and #data.placedDecos < spots
				and (data.decos[decoId] or 0) > (used[decoId] or 0)
			then
				used[decoId] = (used[decoId] or 0) + 1
				table.insert(data.placedDecos, decoId)
			end
		end
	end
	local function validCracking(cracking: any): boolean
		return typeof(cracking) == "table"
			and typeof(cracking.chest) == "string"
			and GameData.Chests[cracking.chest] ~= nil
			and isValidNumber(cracking.finishAt)
	end
	if typeof(raw.benches) == "table" then
		for slot = 1, 8 do
			local cracking = raw.benches[tostring(slot)]
			if validCracking(cracking) then
				local size = if typeof(cracking.size) == "number"
						and GameData.ChestSizes[cracking.size] ~= nil
					then cracking.size
					else nil
				data.benches[tostring(slot)] =
					{ chest = cracking.chest, finishAt = cracking.finishAt, size = size }
			end
		end
	end
	-- Ancien format (un seul établi) : le coffre va sur l'établi 1.
	local old = raw.cracking
	if validCracking(old) and not data.benches["1"] then
		local first: Types.Cracking = { chest = old.chest, finishAt = old.finishAt }
		data.benches["1"] = first
	end
	if isValidNumber(raw.dailyStreak) then
		data.dailyStreak = math.floor(raw.dailyStreak)
	end
	if isValidNumber(raw.lastDailyDay) then
		data.lastDailyDay = math.floor(raw.lastDailyDay)
	end
	if typeof(raw.codes) == "table" then
		for _, code in raw.codes do
			if typeof(code) == "string" and #code <= 40 and #data.codes < 200 then
				table.insert(data.codes, code)
			end
		end
	end
	if typeof(raw.quests) == "table" then
		for _, quest in raw.quests do
			if
				typeof(quest) == "table"
				and typeof(quest.id) == "string"
				and Quests.get(quest.id) ~= nil
				and isValidNumber(quest.progress)
				and isValidNumber(quest.goal)
				and quest.goal >= 1
				and #data.quests < Quests.SLOTS
			then
				table.insert(data.quests, {
					id = quest.id,
					progress = math.min(math.floor(quest.progress), quest.goal),
					goal = math.floor(quest.goal),
				})
			end
		end
	end
	if isValidNumber(raw.questsDone) then
		data.questsDone = math.floor(raw.questsDone)
	end
	if isValidNumber(raw.level) and raw.level >= 1 then
		data.level = math.min(math.floor(raw.level), Levels.MAX_LEVEL)
	end
	if isValidNumber(raw.xp) then
		data.xp = math.floor(raw.xp)
	end
	-- Battle pass : une nouvelle saison repart de zéro.
	if raw.passSeason == BattlePass.SEASON then
		if isValidNumber(raw.passXp) then
			data.passXp = math.floor(raw.passXp)
		end
		if typeof(raw.passClaimed) == "table" then
			for _, key in raw.passClaimed do
				if typeof(key) == "string" and #key <= 4 and #data.passClaimed < 100 then
					table.insert(data.passClaimed, key)
				end
			end
		end
	end
	-- Index : pets déjà découverts. Les pets qu'on a déjà comptent aussi (anciennes sauvegardes).
	if typeof(raw.index) == "table" then
		for petId, found in raw.index do
			if typeof(petId) == "string" and found == true and GameData.Pets[petId] then
				data.index[petId] = true
			end
		end
	end
	for _, owned in data.pets do
		data.index[owned.id] = true
	end
	if typeof(raw.indexClaimed) == "table" then
		for _, number in raw.indexClaimed do
			if
				isValidNumber(number)
				and PetIndex.Milestones[number] ~= nil
				and not table.find(data.indexClaimed, number)
			then
				table.insert(data.indexClaimed, math.floor(number))
			end
		end
	end
	if typeof(raw.titles) == "table" then
		for _, id in raw.titles do
			if typeof(id) == "string" and Titles.get(id) and not table.find(data.titles, id) then
				table.insert(data.titles, id)
			end
		end
	end
	if typeof(raw.stats) == "table" then
		for stat, value in raw.stats do
			if typeof(stat) == "string" and Titles.COUNTED[stat] and isValidNumber(value) then
				data.stats[stat] = math.floor(value)
			end
		end
	end
	if typeof(raw.freeChests) == "table" then
		for id, time in raw.freeChests do
			if typeof(id) == "string" and #id <= 20 and isValidNumber(time) then
				data.freeChests[id] = math.floor(time)
			end
		end
	end
	data.templeOpen = raw.templeOpen == true
	if isValidNumber(raw.rebirths) then
		data.rebirths = math.min(math.floor(raw.rebirths), Rebirths.MAX)
	end
	if typeof(raw.title) == "string" then
		local title = Titles.get(raw.title)
		if title and Titles.has(title, data.level, data.titles) then
			data.title = title.id
		end
	end
	if typeof(raw.settings) == "table" then
		for id, value in raw.settings do
			if typeof(id) == "string" and typeof(value) == "boolean" and Settings.exists(id) then
				data.settings[id] = value
			end
		end
	end
	return data
end

-- Essaie plusieurs fois, en attendant de plus en plus longtemps entre deux essais.
local function withRetries(label: string, fn: () -> any): (boolean, any)
	for attempt = 1, MAX_ATTEMPTS do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(`[DataSystem] {label} échec (essai {attempt}/{MAX_ATTEMPTS}) : {result}`)
		if attempt < MAX_ATTEMPTS then
			task.wait(2 ^ attempt)
		end
	end
	return false, nil
end

-- La session d'un autre serveur notée dans une sauvegarde, ou nil si c'est la nôtre (ou si
-- la sauvegarde date d'avant les sessions).
local function otherSession(raw: any, session: Session): any
	local noted = typeof(raw) == "table" and raw.session
	return if typeof(noted) == "table" and noted.id ~= session.id then noted else nil
end

-- Vrai si un autre serveur utilise cette sauvegarde en ce moment (time = 0 : il l'a rendue).
local function isBusy(raw: any, session: Session): boolean
	local other = otherSession(raw, session)
	return other ~= nil and isValidNumber(other.time) and os.time() - other.time < SESSION_TIMEOUT
end

-- Lit la sauvegarde et note que c'est nous qui l'avons ouverte.
local function load(dataStore: DataStore, player: Player, session: Session): (boolean, any)
	for attempt = 1, SESSION_ATTEMPTS do
		local raw: any = nil
		local busy = false
		local ok = withRetries(`chargement de {player.Name}`, function()
			return dataStore:UpdateAsync(key(player), function(old: any): any
				raw = old
				busy = attempt < SESSION_ATTEMPTS and isBusy(old, session)
				if busy then
					return nil -- nil = ne rien écrire
				end
				local new = if typeof(old) == "table" then table.clone(old) else {}
				new.session = { id = session.id, time = os.time() }
				return new
			end)
		end)
		if not ok then
			return false, nil
		end
		if not busy then
			return true, raw
		end
		task.wait(SESSION_WAIT)
		if player.Parent ~= Players then
			return false, nil
		end
	end
	return false, nil
end

-- Écrit la sauvegarde. closing = le joueur part : on la rend aux autres serveurs.
local function save(player: Player, closing: boolean?): boolean
	local data = profiles[player]
	local session = sessions[player]
	if not data or not session or not store then
		return false
	end
	local dataStore = store :: DataStore
	data.lastOnline = os.time()
	if closing then
		session.closed = true
	end
	local written = false
	local taken = false
	local ok = withRetries(`sauvegarde de {player.Name}`, function()
		return dataStore:UpdateAsync(key(player), function(old: any): any
			taken = otherSession(old, session) ~= nil
			written = not taken and (closing == true or not session.closed)
			if not written then
				return nil
			end
			local new: any = table.clone(data)
			new.session = { id = session.id, time = if closing then 0 else os.time() }
			return new
		end)
	end)
	if ok and taken and not closing then
		-- Un autre serveur a pris la sauvegarde (le joueur y est déjà) : on n'écrase rien.
		sessions[player] = nil
		player:Kick("Your save is open in another server. Please rejoin!")
	end
	return ok and written
end

local function createLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	-- Texte (« 1.5Sp ») et plus un IntValue : un IntValue s'arrête vers 9 Qi (2^63) et
	-- bloquait l'affichage (bug du 19/12 : argent bloqué à 1Sp).
	local coins = Instance.new("StringValue")
	coins.Name = "Coins"
	coins.Parent = leaderstats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = leaderstats
	leaderstats.Parent = player
end

local function onPlayerAdded(player: Player)
	local data: PlayerData
	local session: Session? = { id = HttpService:GenerateGUID(false), closed = false }
	local ok, raw = false, nil
	if store and session then
		ok, raw = load(store :: DataStore, player, session)
	end

	if ok then
		data = sanitize(raw)
	elseif player.Parent ~= Players then
		return -- parti pendant le chargement
	elseif RunService:IsStudio() then
		warn(
			"[DataSystem] Pas de sauvegarde dans Studio. Active 'Enable Studio Access to API Services' "
				.. "dans Game Settings > Security pour tester la sauvegarde."
		)
		data = defaultData()
		session = nil
	else
		-- En vrai jeu : on préfère expulser plutôt que d'écraser la vraie sauvegarde par du vide.
		player:Kick("Could not load your save. Please try again in a moment!")
		return
	end

	profiles[player] = data
	sessions[player] = session
	if player.Parent ~= Players then
		-- Le joueur est parti pendant le chargement : on rend tout de suite la sauvegarde.
		save(player, true)
		profiles[player] = nil
		sessions[player] = nil
		return
	end

	createLeaderstats(player)
	DataSystem.replicate(player)
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, data)
	end
end

local function onPlayerRemoving(player: Player)
	save(player, true)
	profiles[player] = nil
	sessions[player] = nil
	stateQueued[player] = nil
end

-- Données d'un joueur, ou nil si elles ne sont pas encore chargées.
function DataSystem.get(player: Player): PlayerData?
	return profiles[player]
end

-- Tous les joueurs chargés (pour la boucle de revenu).
function DataSystem.all(): { [Player]: PlayerData }
	return profiles
end

-- Appelle callback quand les données d'un joueur sont prêtes.
function DataSystem.onLoaded(callback: (Player, PlayerData) -> ())
	table.insert(loadedCallbacks, callback)
end

-- Meilleur monde de la route ouvert par le joueur (1 à 20).
function DataSystem.getBestWorld(data: PlayerData): number
	return GameData.getBestWorldIndex(data.worlds)
end

-- Revenu par seconde = les coffres en train de craquer sur les établis (les pets ne
-- rapportent plus de pièces : ils donnent de la chance).
function DataSystem.getIncome(data: PlayerData): number
	local now = os.time()
	local best = DataSystem.getBestWorld(data)
	local income = 0
	for _, cracking in data.benches do
		if cracking.finishAt > now then
			income += GameData.getCrackingIncome(cracking.chest, best, cracking.size)
		else
			-- Craqué mais pas encore ouvert : 2 fois le revenu de base.
			income += GameData.getCrackedIncome(cracking.chest, best, cracking.size)
		end
	end
	return income
end

local extraLuck: { [PlayerData]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Chance totale des pets équipés (en %), et le multiplicateur qui va avec (1 + total / 100).
function DataSystem.getLuck(data: PlayerData): number
	local luck = 0
	for _, owned in data.pets do
		if owned.equipped then
			luck += GameData.getPetLuck(owned.id, owned.tier)
		end
	end
	-- Amélioration Lucky Charm.
	luck += GameData.LUCK_PER_LEVEL * DataSystem.getUpgradeLevel(data, "luck")
	-- Niveau du joueur (+1 % par niveau).
	luck += Levels.LUCK_PER_LEVEL * (data.level - 1)
	-- Index : +1 % par pet découvert.
	luck += PetIndex.luck(data.index)
	luck += Rebirths.luck(data.rebirths)
	-- Bonus du groupe et des amis dans le serveur (SocialSystem).
	luck += extraLuck[data] or 0
	return luck
end

-- Chance en plus qui ne se sauvegarde pas (groupe, amis), posée par SocialSystem.
function DataSystem.setExtraLuck(data: PlayerData, luck: number)
	extraLuck[data] = luck
end

-- Multiplicateur total, Lucky Hour comprise (x2 pendant l'événement).
function DataSystem.getLuckMultiplier(data: PlayerData): number
	return GameData.getLuckMultiplier(DataSystem.getLuck(data)) * LuckyHour.multiplier()
end

function DataSystem.getUpgradeLevel(data: PlayerData, upgradeId: string): number
	return data.upgrades[upgradeId] or 0
end

function DataSystem.getMaxEquipped(player: Player, data: PlayerData): number
	return GameData.getMaxEquipped(
		DataSystem.getUpgradeLevel(data, "slots"),
		PassSystem.owns(player, "slots")
	)
end

-- Multiplicateur de pièces : pass "Pièces x2" et boost x2 se cumulent (jusqu'à x4).
function DataSystem.getCoinMultiplier(player: Player, data: PlayerData): number
	local multiplier = 1
	if PassSystem.owns(player, "coins2x") then
		multiplier *= 2
	end
	if data.boostUntil > os.time() then
		multiplier *= 2
	end
	return multiplier
end

-- Bonus des décorations posées devant la maison (+2 % à +11 % chacune).
function DataSystem.getDecoMultiplier(data: PlayerData): number
	return 1 + GameData.getDecoBonus(data.placedDecos) / 100
end

-- Tout ce qui multiplie les pièces des coffres : l'amélioration "Shiny Treasure", les décos
-- de la base, les Rebirths, le pass x2 et le boost.
function DataSystem.getIncomeMultiplier(player: Player, data: PlayerData): number
	return GameData.getCoinMultiplier(DataSystem.getUpgradeLevel(data, "treasure"))
		* DataSystem.getDecoMultiplier(data)
		* Rebirths.coinMultiplier(data.rebirths)
		* DataSystem.getCoinMultiplier(player, data)
		* LuckyHour.coinMultiplier() -- événement Coin Rush
end

-- Revenu par seconde réel (celui du HUD).
function DataSystem.getEffectiveIncome(player: Player, data: PlayerData): number
	return DataSystem.getIncome(data) * DataSystem.getIncomeMultiplier(player, data)
end

-- Sauvegarde tout de suite (après un achat Robux). Renvoie true si c'est réussi.
function DataSystem.saveNow(player: Player): boolean
	return save(player)
end

-- Vitesse de marche : amélioration "Running Boots", ralenti en portant un coffre
-- (sauf avec le pass "Porteur VIP").
function DataSystem.applyWalkSpeed(player: Player)
	local data = profiles[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not humanoid then
		return
	end
	local speed = GameData.getWalkSpeed(DataSystem.getUpgradeLevel(data, "speed"))
		+ Rebirths.speed(data.rebirths)
	-- En portant un coffre : ralenti selon son poids (monde et taille, voir
	-- GameData.getCarrySpeedFactor ; attribut CarrySpeed posé par ChestSystem), sauf avec
	-- le pass Porteur VIP.
	if player:GetAttribute("Carrying") ~= nil and not PassSystem.owns(player, "carrier") then
		local factor = player:GetAttribute("CarrySpeed")
		speed *= if typeof(factor) == "number" then factor else 0.75
	end
	humanoid.WalkSpeed = speed
end

function DataSystem.countEquipped(data: PlayerData): number
	local count = 0
	for _, owned in data.pets do
		if owned.equipped then
			count += 1
		end
	end
	return count
end

-- Pets qu'il peut garder dans son sac.
function DataSystem.getMaxInventory(data: PlayerData): number
	return GameData.getMaxInventory(DataSystem.getUpgradeLevel(data, "bag"))
end

-- Ajoute un pet à l'inventaire (équipé tout de suite s'il reste une place).
-- Renvoie false si l'inventaire est plein. silent = pas d'annonce pour tout le serveur
-- (cadeaux d'un admin).
function DataSystem.addPet(
	player: Player,
	data: PlayerData,
	petId: string,
	silent: boolean?
): boolean
	if #data.pets >= DataSystem.getMaxInventory(data) or GameData.Pets[petId] == nil then
		return false
	end
	-- Le nouveau pet est équipé s'il reste une place, ou s'il donne plus de chance que le
	-- moins bon pet équipé (qui est alors rangé). Un pet plus faible ne remplace jamais un meilleur.
	local equip = DataSystem.countEquipped(data) < DataSystem.getMaxEquipped(player, data)
	if not equip then
		local weakest: Types.OwnedPet? = nil
		for _, owned in data.pets do
			if
				owned.equipped
				and (
					not weakest
					or GameData.getPetLuck(owned.id, owned.tier)
						< GameData.getPetLuck(weakest.id, weakest.tier)
				)
			then
				weakest = owned
			end
		end
		if
			weakest
			and GameData.getPetLuck(petId) > GameData.getPetLuck(weakest.id, weakest.tier)
		then
			weakest.equipped = false
			equip = true
		end
	end
	table.insert(data.pets, { uid = data.nextUid, id = petId, equipped = equip })
	data.nextUid += 1
	data.index[petId] = true
	-- Annonce pour tout le serveur quand quelqu'un obtient un pet Légendaire ou Secret
	-- (un peu après, pour ne pas gâcher l'animation de l'œuf).
	local info = GameData.Pets[petId]
	local rarity = GameData.Rarities[info.rarity]
	if rarity.order >= GameData.Rarities.Legendary.order and not silent then
		task.delay(2, function()
			Remotes.Announce:FireAllClients(
				`{player.DisplayName} just got a {string.upper(info.rarity)} {info.name}!`,
				rarity.color
			)
		end)
	end
	return true
end

-- Ajoute des exemplaires d'une décoration (coffre ou cadeau d'un admin). Renvoie false si
-- la déco n'existe pas.
function DataSystem.addDeco(data: PlayerData, decoId: string, count: number?): boolean
	if not GameData.Decos[decoId] then
		return false
	end
	data.decos[decoId] = math.min((data.decos[decoId] or 0) + (count or 1), GameData.MAX_DECO_COUNT)
	return true
end

-- Donne un Game Pass pour toujours sans achat (cadeau d'un admin, roue Robux) : il est noté
-- dans la sauvegarde et rendu à chaque connexion (voir AdminSystem).
function DataSystem.grantSavedPass(player: Player, data: PlayerData, key: string)
	if not table.find(data.grantedPasses, key) then
		table.insert(data.grantedPasses, key)
	end
	PassSystem.grant(player, key)
end

-- Met à jour seulement l'affichage des pièces (appelé chaque seconde).
function DataSystem.replicateCoins(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	player:SetAttribute("Coins", data.coins)
	local leaderstats = player:FindFirstChild("leaderstats")
	local coinsValue = leaderstats and leaderstats:FindFirstChild("Coins")
	if coinsValue and coinsValue:IsA("StringValue") then
		coinsValue.Value = Format.number(data.coins)
	end
end

local function sendState(player: Player)
	stateQueued[player] = nil
	local data = profiles[player]
	if not data then
		return
	end
	local state: Types.ClientState = {
		pets = data.pets,
		upgrades = data.upgrades,
		maxEquipped = DataSystem.getMaxEquipped(player, data),
		worlds = data.worlds,
		pendingChests = data.pendingChests,
		skins = data.skins,
		houseSkin = data.houseSkin,
		trails = data.trails,
		trail = data.trail,
		spins = data.spins,
		robuxSpent = data.robuxSpent,
		decos = data.decos,
		placedDecos = data.placedDecos,
		dailyStreak = data.dailyStreak,
		lastDailyDay = data.lastDailyDay,
		quests = data.quests,
		questsDone = data.questsDone,
		level = data.level,
		xp = data.xp,
		passXp = data.passXp,
		passClaimed = data.passClaimed,
		index = data.index,
		indexClaimed = data.indexClaimed,
		titles = data.titles,
		title = data.title,
		stats = data.stats,
		totalEarned = data.totalEarned,
		templeOpen = data.templeOpen,
		rebirths = data.rebirths,
	}
	Remotes.StateUpdated:FireClient(player, state)
end

-- Met à jour tout l'affichage du joueur : pièces, revenu et inventaire. Une seule action
-- (ouvrir un œuf...) l'appelle 2 ou 3 fois (système, quêtes, niveaux) : l'état complet ne
-- part qu'une fois, à la fin.
function DataSystem.replicate(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	player:SetAttribute("Income", DataSystem.getEffectiveIncome(player, data))
	player:SetAttribute("Luck", DataSystem.getLuckMultiplier(data))
	player:SetAttribute("BoostUntil", data.boostUntil)
	-- Meilleur monde ouvert : le client s'en sert pour les œufs qui suivent la progression
	-- (œufs Robux de la ville, œuf du Jardin VIP).
	player:SetAttribute("BestWorld", DataSystem.getBestWorld(data))
	player:SetAttribute("Rebirths", data.rebirths)
	local leaderstats = player:FindFirstChild("leaderstats")
	local rebirths = leaderstats and leaderstats:FindFirstChild("Rebirths")
	if rebirths and rebirths:IsA("IntValue") then
		rebirths.Value = data.rebirths
	end
	-- Liste des pets équipés, pour les afficher derrière le joueur (visible par tous).
	local equippedIds = {}
	for _, owned in data.pets do
		if owned.equipped then
			-- "id:niveau" pour les pets fusionnés (le client les dessine avec la couleur du niveau).
			table.insert(equippedIds, if owned.tier then `{owned.id}:{owned.tier}` else owned.id)
		end
	end
	player:SetAttribute("EquippedPets", table.concat(equippedIds, ","))
	DataSystem.replicateCoins(player)
	if not stateQueued[player] then
		stateQueued[player] = true
		task.defer(sendState, player)
	end
end

function DataSystem.init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn(`[DataSystem] DataStore indisponible : {result}`)
	end
end

function DataSystem.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Le client demande son inventaire quand il est prêt.
	local lastSync: { [Player]: number } = {}
	Remotes.RequestSync.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		if lastSync[player] and now - lastSync[player] < 1 then
			return
		end
		lastSync[player] = now
		DataSystem.replicate(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastSync[player] = nil
	end)

	-- Sauvegarde automatique.
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for player in profiles do
				task.spawn(save, player, false)
			end
		end
	end)

	-- Quand le serveur s'éteint, on sauvegarde tout le monde avant de fermer.
	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait()
		end
	end)
end

return DataSystem
