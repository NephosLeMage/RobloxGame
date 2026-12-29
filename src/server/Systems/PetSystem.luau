--!strict
-- Pets : équiper, retirer et vendre. Le serveur vérifie tout.
-- (On obtient les pets dans les œufs, voir EggSystem, et dans les coffres, voir BaseSystem.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local GameData = require(Shared:WaitForChild("GameData"))
local Rebirths = require(Shared:WaitForChild("Rebirths"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local QuestEvents =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("QuestEvents"))
local Types = require(Shared:WaitForChild("Types"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local COOLDOWN = 0.15 -- anti-spam entre deux actions

local PetSystem = {}

local lastAction: { [Player]: number } = {}

local function allowed(player: Player): boolean
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < COOLDOWN then
		return false
	end
	lastAction[player] = now
	return true
end

local function findPet(data: Types.PlayerData, uid: number): (Types.OwnedPet?, number?)
	for index, owned in data.pets do
		if owned.uid == uid then
			return owned, index
		end
	end
	return nil, nil
end

local function onSetEquipped(player: Player, uid: any, equipped: any)
	if typeof(uid) ~= "number" or typeof(equipped) ~= "boolean" or not allowed(player) then
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	local owned = findPet(data, uid)
	if not owned or owned.equipped == equipped then
		return
	end
	if equipped and DataSystem.countEquipped(data) >= DataSystem.getMaxEquipped(player, data) then
		Remotes.Notify:FireClient(player, 'No room! Unequip a pet or buy the "Pet Slot" upgrade.')
		return
	end
	owned.equipped = equipped
	DataSystem.replicate(player)
end

local function onSellPet(player: Player, uid: any)
	if typeof(uid) ~= "number" or not allowed(player) then
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	local owned, index = findPet(data, uid)
	if not owned or not index then
		return
	end
	table.remove(data.pets, index)
	data.coins += Rebirths.sellPrice(
		owned.id,
		owned.tier,
		data.rebirths,
		DataSystem.getBestWorld(data)
	)
	QuestEvents.fire(player, "sell")
	DataSystem.replicate(player)
end

-- « Equip Best » : les pets qui donnent le plus de chance prennent toutes les places.
local function onEquipBest(player: Player)
	if not allowed(player) then
		return
	end
	local data = DataSystem.get(player)
	if not data or #data.pets == 0 then
		return
	end
	local sorted = table.clone(data.pets)
	table.sort(sorted, function(a: Types.OwnedPet, b: Types.OwnedPet): boolean
		local luckA = GameData.getPetLuck(a.id, a.tier)
		local luckB = GameData.getPetLuck(b.id, b.tier)
		if luckA ~= luckB then
			return luckA > luckB
		end
		if a.equipped ~= b.equipped then
			return a.equipped -- à égalité, celui qu'il porte déjà
		end
		return a.uid < b.uid
	end)
	local room = DataSystem.getMaxEquipped(player, data)
	local changed = false
	for index, owned in sorted do
		local equipped = index <= room
		if owned.equipped ~= equipped then
			owned.equipped = equipped
			changed = true
		end
	end
	if changed then
		DataSystem.replicate(player)
	else
		Remotes.Notify:FireClient(player, "Your best pets are already equipped!")
	end
end

-- « Quick Sell » : vend d'un coup tous les pets rangés d'une rareté (GameData.canQuickSell :
-- jamais un pet équipé, fusionné, Légendaire ou mieux).
local function onSellRarity(player: Player, rarity: any)
	if typeof(rarity) ~= "string" or not allowed(player) then
		return
	end
	if not table.find(GameData.QUICK_SELL, rarity) then
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	local best = DataSystem.getBestWorld(data)
	local kept: { Types.OwnedPet } = {}
	local count, total = 0, 0
	for _, owned in data.pets do
		if
			GameData.Pets[owned.id].rarity == rarity
			and GameData.canQuickSell(owned.id, owned.tier, owned.equipped)
		then
			count += 1
			total += Rebirths.sellPrice(owned.id, owned.tier, data.rebirths, best)
		else
			table.insert(kept, owned)
		end
	end
	if count == 0 then
		return
	end
	data.pets = kept
	data.coins += total
	Remotes.Notify:FireClient(
		player,
		`Sold {count} {rarity} {if count == 1 then "pet" else "pets"} for {Format.number(total)} coins!`
	)
	QuestEvents.fire(player, "sell", count)
	DataSystem.replicate(player)
end

-- Fusion : 10 pets identiques (même pet, même niveau) deviennent 1 pet du niveau au-dessus.
local function onFusePet(player: Player, petId: any, tier: any)
	if typeof(petId) ~= "string" or typeof(tier) ~= "number" or not allowed(player) then
		return
	end
	tier = math.floor(tier)
	if GameData.Pets[petId] == nil or tier < 0 or tier >= GameData.FUSE_MAX_TIER then
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	-- Il faut être devant la machine de fusion (sur la place de la ville).
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local offset = if root then root.Position - GameData.FUSION_MACHINE else nil
	if not offset or Vector3.new(offset.X, 0, offset.Z).Magnitude > GameData.FUSION_RANGE then
		Remotes.Notify:FireClient(
			player,
			"Go to the Fusion Machine in Base Town to fuse your pets!"
		)
		return
	end
	-- On prend d'abord les pets rangés, puis les équipés.
	local chosen: { Types.OwnedPet } = {}
	for _, wantEquipped in { false, true } do
		for _, owned in data.pets do
			if
				#chosen < GameData.FUSE_COUNT
				and owned.id == petId
				and (owned.tier or 0) == tier
				and owned.equipped == wantEquipped
			then
				table.insert(chosen, owned)
			end
		end
	end
	if #chosen < GameData.FUSE_COUNT then
		Remotes.Notify:FireClient(
			player,
			`You need {GameData.FUSE_COUNT} of this pet to fuse them.`
		)
		return
	end
	local wasEquipped = false
	for _, owned in chosen do
		wasEquipped = wasEquipped or owned.equipped
		local _, index = findPet(data, owned.uid)
		if index then
			table.remove(data.pets, index)
		end
	end
	local newTier = tier + 1
	table.insert(
		data.pets,
		{ uid = data.nextUid, id = petId, equipped = wasEquipped, tier = newTier }
	)
	data.nextUid += 1
	local tierName = GameData.PetTiers[newTier].name
	Remotes.Notify:FireClient(player, `Fused into a {tierName} {GameData.Pets[petId].name}!`)
	QuestEvents.fire(player, "fuse")
	Remotes.RewardGiven:FireClient(
		player,
		{ pet = petId, tier = newTier, source = "Fusion Machine" }
	)
	DataSystem.replicate(player)
end

function PetSystem.start()
	Remotes.SetEquipped.OnServerEvent:Connect(onSetEquipped)
	Remotes.SellPet.OnServerEvent:Connect(onSellPet)
	Remotes.EquipBest.OnServerEvent:Connect(onEquipBest)
	Remotes.SellRarity.OnServerEvent:Connect(onSellRarity)
	Remotes.FusePet.OnServerEvent:Connect(onFusePet)
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return PetSystem
