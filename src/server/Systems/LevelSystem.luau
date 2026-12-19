--!strict
-- Niveaux du joueur et battle pass (demande de Nephos du 15/12).
-- L'XP vient des actions du joueur (QuestEvents, voir shared/Levels.luau pour les chiffres).
-- Elle fait monter le niveau (récompense à chaque niveau) et avancer le battle pass, dont le
-- joueur prend les récompenses lui-même dans la fenêtre « Battle Pass ».

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BattlePass = require(Shared:WaitForChild("BattlePass"))
local Levels = require(Shared:WaitForChild("Levels"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local Modules = script.Parent.Parent:WaitForChild("Modules")
local QuestEvents = require(Modules:WaitForChild("QuestEvents"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local PassSystem = require(Systems:WaitForChild("PassSystem"))
local RewardSystem = require(Systems:WaitForChild("RewardSystem"))

local COOLDOWN = 0.4

local LevelSystem = {}

local lastClaim: { [Player]: number } = {}

-- Montre le niveau dans le classement Roblox (Tab) et au-dessus de la tête (attribut).
function LevelSystem.showLevel(player: Player, data: Types.PlayerData)
	player:SetAttribute("Level", data.level)
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local value = leaderstats:FindFirstChild("Level")
		if not value then
			value = Instance.new("IntValue")
			value.Name = "Level"
			value.Parent = leaderstats
		end
		(value :: IntValue).Value = data.level
	end
end

function LevelSystem.addXp(player: Player, amount: number)
	local data = DataSystem.get(player)
	if not data or amount <= 0 then
		return
	end
	data.passXp += amount
	if data.level < Levels.MAX_LEVEL then
		data.xp += amount
	end
	local leveled = false
	while data.level < Levels.MAX_LEVEL and data.xp >= Levels.xpToNext(data.level) do
		data.xp -= Levels.xpToNext(data.level)
		data.level += 1
		leveled = true
		Remotes.LevelUp:FireClient(player, data.level)
		RewardSystem.give(player, data, Levels.reward(data.level), `Level {data.level}`)
	end
	if data.level >= Levels.MAX_LEVEL then
		data.xp = 0
	end
	if leveled then
		LevelSystem.showLevel(player, data)
	end
	DataSystem.replicate(player)
end

local function onClaimTier(player: Player, tier: any, premium: any)
	if typeof(tier) ~= "number" or typeof(premium) ~= "boolean" then
		return
	end
	local now = os.clock()
	if lastClaim[player] and now - lastClaim[player] < COOLDOWN then
		return
	end
	lastClaim[player] = now
	local data = DataSystem.get(player)
	local info = BattlePass.Tiers[tier]
	if not data or not info or tier ~= math.floor(tier) then
		return
	end
	if tier > BattlePass.tierFor(data.passXp) then
		Remotes.Notify:FireClient(player, "Earn more XP to reach this tier!")
		return
	end
	if premium and not PassSystem.owns(player, BattlePass.PASS_KEY) then
		Remotes.Notify:FireClient(player, "Get the Premium Pass to claim Premium rewards!")
		return
	end
	local key = BattlePass.key(tier, premium)
	if table.find(data.passClaimed, key) then
		return
	end
	local reward = if premium then info.premium else info.free
	local source = `Battle Pass tier {tier}`
	if RewardSystem.give(player, data, reward, source) then
		table.insert(data.passClaimed, key)
		DataSystem.replicate(player)
	end
end

function LevelSystem.init()
	DataSystem.onLoaded(function(player, data)
		LevelSystem.showLevel(player, data)
	end)
end

function LevelSystem.start()
	QuestEvents.connect(function(player, kind, amount)
		local per = Levels.XP[kind]
		if per then
			LevelSystem.addXp(player, per * amount)
		end
	end)
	Remotes.ClaimPassTier.OnServerEvent:Connect(onClaimTier)
	Players.PlayerRemoving:Connect(function(player)
		lastClaim[player] = nil
	end)
end

return LevelSystem
