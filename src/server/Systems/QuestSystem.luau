--!strict
-- Les quêtes (demande de Nephos du 15/12). Chaque joueur a 3 quêtes (shared/Quests.luau).
-- Les autres systèmes disent ce que fait le joueur avec QuestEvents.fire ; ici on fait
-- avancer les quêtes, et on donne la récompense quand le joueur la demande (bouton Claim).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Quests = require(Shared:WaitForChild("Quests"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local Modules = script.Parent.Parent:WaitForChild("Modules")
local QuestEvents = require(Modules:WaitForChild("QuestEvents"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local RewardSystem = require(Systems:WaitForChild("RewardSystem"))

local COOLDOWN = 0.5

local QuestSystem = {}

local random = Random.new()
local lastClaim: { [Player]: number } = {}

-- Vrai si le joueur a déjà ouvert tous les mondes de la route (plus de quête « monde »).
local function allWorldsOpen(data: Types.PlayerData): boolean
	for _, world in GameData.Worlds do
		if
			world.index > 0
			and not world.vip
			and world.unlockPrice > 0
			and not data.worlds[world.id]
		then
			return false
		end
	end
	return true
end

-- Tire une nouvelle quête, différente de celles en cours.
local function newQuest(data: Types.PlayerData): Types.QuestState?
	local choices = {}
	for _, quest in Quests.List do
		local taken = false
		for _, current in data.quests do
			if current.id == quest.id then
				taken = true
			end
		end
		if not taken and not (quest.kind == "world" and allWorldsOpen(data)) then
			table.insert(choices, quest)
		end
	end
	if #choices == 0 then
		return nil
	end
	local quest = choices[random:NextInteger(1, #choices)]
	return { id = quest.id, progress = 0, goal = Quests.goalFor(quest, data.questsDone) }
end

-- Remplit les places vides (nouveau joueur, ou ancienne sauvegarde).
local function fill(data: Types.PlayerData)
	while #data.quests < Quests.SLOTS do
		local quest = newQuest(data)
		if not quest then
			break
		end
		table.insert(data.quests, quest)
	end
end

local function onEvent(player: Player, kind: string, amount: number)
	local data = DataSystem.get(player)
	if not data then
		return
	end
	local changed = false
	for _, state in data.quests do
		local quest = Quests.get(state.id)
		if quest and quest.kind == kind and state.progress < state.goal then
			local before = state.progress
			state.progress = math.min(state.goal, state.progress + amount)
			changed = true
			if before < state.goal and state.progress >= state.goal then
				Remotes.Notify:FireClient(
					player,
					`Quest complete: {Quests.describe(quest, state.goal)}! Claim your reward.`
				)
			end
		end
	end
	if changed then
		DataSystem.replicate(player)
	end
end

local function onClaim(player: Player, index: any)
	if typeof(index) ~= "number" then
		return
	end
	local now = os.clock()
	if lastClaim[player] and now - lastClaim[player] < COOLDOWN then
		return
	end
	lastClaim[player] = now
	local data = DataSystem.get(player)
	local state = data and data.quests[index]
	if not data or not state or state.progress < state.goal then
		return
	end
	local quest = Quests.get(state.id)
	if not quest then
		return
	end
	table.remove(data.quests, index)
	data.questsDone += 1
	local nextQuest = newQuest(data)
	if nextQuest then
		table.insert(data.quests, index, nextQuest)
	end
	RewardSystem.give(player, data, quest.reward, "Quest reward")
	QuestEvents.fire(player, "quest", 1)
end

function QuestSystem.init()
	-- Dans init() : avant que DataSystem.start() commence à charger les joueurs.
	DataSystem.onLoaded(function(player, data)
		fill(data)
		DataSystem.replicate(player)
	end)
end

function QuestSystem.start()
	QuestEvents.connect(onEvent)
	Remotes.ClaimQuest.OnServerEvent:Connect(onClaim)
	Players.PlayerRemoving:Connect(function(player)
		lastClaim[player] = nil
	end)
	-- Quête « jouer X minutes ».
	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in Players:GetPlayers() do
				-- Par QuestEvents : les niveaux (LevelSystem) comptent aussi les minutes.
				QuestEvents.fire(player, "minute", 1)
			end
		end
	end)
end

return QuestSystem
