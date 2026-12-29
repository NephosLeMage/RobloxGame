--!strict
-- Rebirth : le joueur recommence la route depuis le monde 1, en plus fort pour toujours.
-- Les chiffres sont dans shared/Rebirths.luau. Le serveur vérifie tout.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Rebirths = require(Shared:WaitForChild("Rebirths"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local QuestEvents =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("QuestEvents"))

local Systems = script.Parent
local BaseSystem = require(Systems:WaitForChild("BaseSystem"))
local ChestSystem = require(Systems:WaitForChild("ChestSystem"))
local DataSystem = require(Systems:WaitForChild("DataSystem"))

local COOLDOWN = 3
local ANNOUNCE_COLOR = Color3.fromRGB(255, 150, 60)

local RebirthSystem = {}

local lastRebirth: { [Player]: number } = {}

-- Remet la route à zéro (voir la liste de ce qui est gardé dans shared/Rebirths.luau).
local function reset(data: Types.PlayerData)
	data.coins = GameData.STARTING_COINS
	data.worlds = {}
	for id in data.upgrades do
		if not Rebirths.KEPT_UPGRADES[id] then
			data.upgrades[id] = nil
		end
	end
	-- Coffres posés sur les établis : perdus, sinon un seul coffre du monde 20 rachèterait
	-- toute la route. Ceux qui suivent le meilleur monde (Légendaire acheté en Robux, VIP,
	-- Blunder) restent : ils redeviennent petits tout seuls.
	for slot, cracking in data.benches do
		local chest = GameData.Chests[cracking.chest]
		if not chest or not chest.dynamic then
			data.benches[slot] = nil
		end
	end
end

local function onRebirth(player: Player)
	local now = os.clock()
	if lastRebirth[player] and now - lastRebirth[player] < COOLDOWN then
		return
	end
	lastRebirth[player] = now
	local data = DataSystem.get(player)
	if not data then
		return
	end
	if data.rebirths >= Rebirths.MAX then
		Remotes.Notify:FireClient(player, "You already did every Rebirth. Wow!")
		return
	end
	if not Rebirths.isReady(data.rebirths, DataSystem.getBestWorld(data), data.coins) then
		Remotes.Notify:FireClient(player, "You can't Rebirth yet. Look at the Rebirth menu!")
		return
	end
	-- Un coffre rapporté juste après donnerait un énorme départ.
	if ChestSystem.isCarrying(player) then
		Remotes.Notify:FireClient(player, "Put your chest down in your base first!")
		return
	end

	reset(data)
	data.rebirths += 1
	BaseSystem.sendHome(player)
	DataSystem.applyWalkSpeed(player)
	QuestEvents.fire(player, "rebirth")
	DataSystem.replicate(player)
	Remotes.Reborn:FireAllClients(player, data.rebirths)
	local times = if data.rebirths == 1
		then "for the first time"
		else `for the {data.rebirths}{Rebirths.ordinal(data.rebirths)} time`
	-- Pour les autres : le joueur a déjà sa fenêtre « You are reborn! » au même endroit.
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Remotes.Announce:FireClient(
				other,
				`{player.DisplayName} was reborn {times}!`,
				ANNOUNCE_COLOR
			)
		end
	end
	print(`[RebirthSystem] {player.Name} : Rebirth {data.rebirths}`)
	-- Un Rebirth ne doit jamais se perdre si le serveur s'arrête.
	task.spawn(DataSystem.saveNow, player)
end

function RebirthSystem.start()
	Remotes.Rebirth.OnServerEvent:Connect(onRebirth)
	Players.PlayerRemoving:Connect(function(player)
		lastRebirth[player] = nil
	end)
end

return RebirthSystem
