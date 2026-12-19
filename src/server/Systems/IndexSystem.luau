--!strict
-- Index des pets (voir shared/PetIndex.luau) : le joueur prend lui-même les récompenses des
-- paliers dans la fenêtre « Index ». Les pets découverts sont notés par DataSystem.addPet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetIndex = require(Shared:WaitForChild("PetIndex"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local RewardSystem = require(Systems:WaitForChild("RewardSystem"))

local COOLDOWN = 0.4

local IndexSystem = {}

local lastClaim: { [Player]: number } = {}

local function onClaim(player: Player, number: any)
	if typeof(number) ~= "number" or number ~= math.floor(number) then
		return
	end
	local now = os.clock()
	if lastClaim[player] and now - lastClaim[player] < COOLDOWN then
		return
	end
	lastClaim[player] = now
	local data = DataSystem.get(player)
	local milestone = PetIndex.Milestones[number]
	if not data or not milestone or table.find(data.indexClaimed, number) then
		return
	end
	if PetIndex.count(data.index) < milestone.count then
		Remotes.Notify:FireClient(player, "Discover more pets to get this reward!")
		return
	end
	if RewardSystem.give(player, data, milestone.reward, `Index ({milestone.count} pets)`) then
		table.insert(data.indexClaimed, number)
		DataSystem.replicate(player)
	end
end

function IndexSystem.init() end

function IndexSystem.start()
	Remotes.ClaimIndexReward.OnServerEvent:Connect(onClaim)
	Players.PlayerRemoving:Connect(function(player)
		lastClaim[player] = nil
	end)
end

return IndexSystem
