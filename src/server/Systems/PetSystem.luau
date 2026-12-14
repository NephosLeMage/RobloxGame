--!strict
-- Pets : équiper, retirer et vendre. Le serveur vérifie tout.
-- (On obtient les pets dans les œufs, voir EggSystem, et dans les coffres, voir BaseSystem.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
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
		Remotes.Notify:FireClient(
			player,
			"Plus de place ! Retire un pet ou achète l'amélioration « Place de pet »."
		)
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
	data.coins += GameData.getSellPrice(owned.id)
	DataSystem.replicate(player)
end

function PetSystem.start()
	Remotes.SetEquipped.OnServerEvent:Connect(onSetEquipped)
	Remotes.SellPet.OnServerEvent:Connect(onSellPet)
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return PetSystem
