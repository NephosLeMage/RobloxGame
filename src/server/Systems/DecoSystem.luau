--!strict
-- Décorations de la base (liste de Nephos du 15/12) : le joueur pose ou enlève ses décos
-- depuis la fenêtre My Base. On les gagne dans les coffres (voir BaseSystem.giveReward).
-- BaseSystem dessine les décos posées devant la maison, sur les places débloquées par
-- l'amélioration « Base Upgrade » (id "casino", gardé pour les sauvegardes). Chaque déco posée donne un bonus de pièces.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local QuestEvents =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("QuestEvents"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local COOLDOWN = 0.25

local DecoSystem = {}

local lastAction: { [Player]: number } = {}

-- Nombre d'exemplaires d'une déco déjà posés.
local function countPlaced(placed: { string }, decoId: string): number
	local count = 0
	for _, id in placed do
		if id == decoId then
			count += 1
		end
	end
	return count
end

local function onDecoAction(player: Player, action: any, value: any)
	if typeof(action) ~= "string" then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < COOLDOWN then
		return
	end
	lastAction[player] = now
	local data = DataSystem.get(player)
	if not data then
		return
	end

	if action == "place" then
		if typeof(value) ~= "string" then
			return
		end
		local deco = GameData.Decos[value]
		if not deco then
			return
		end
		local spots = GameData.getDecoSpots(DataSystem.getUpgradeLevel(data, "casino"))
		if #data.placedDecos >= spots then
			Remotes.Notify:FireClient(
				player,
				"No free spot! Remove a decoration or buy a Base Upgrade."
			)
			return
		end
		if countPlaced(data.placedDecos, deco.id) >= (data.decos[deco.id] or 0) then
			return -- tous ses exemplaires sont déjà posés
		end
		table.insert(data.placedDecos, deco.id)
		QuestEvents.fire(player, "deco")
		Remotes.Notify:FireClient(player, `{deco.name} placed at your base! +{deco.bonus}% coins`)
	elseif action == "remove" then
		if typeof(value) ~= "number" or value ~= value then
			return
		end
		local index = math.floor(value)
		if index < 1 or index > #data.placedDecos then
			return
		end
		table.remove(data.placedDecos, index)
	else
		return
	end
	DataSystem.replicate(player)
end

function DecoSystem.start()
	Remotes.DecoAction.OnServerEvent:Connect(onDecoAction)
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return DecoSystem
