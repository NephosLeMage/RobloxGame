--!strict
-- Bonus pour rester et jouer ensemble (carte blanche de Nephos du 16/12) :
--   - membre du groupe du jeu (« La Team du Jour Férié ») : +10 % de chance ;
--   - chaque ami dans le même serveur : +5 % de chance (4 amis au plus, donc +20 %) ;
--   - Lucky Hour (shared/LuckyHour.luau) : chance x2 pour tout le monde, 5 minutes toutes
--     les 30 minutes, avec une annonce au début et à la fin.
-- Rien n'est sauvegardé : le bonus est recalculé quand quelqu'un arrive ou part.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LuckyHour = require(Shared:WaitForChild("LuckyHour"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local GROUP_ID = 1048814268
local GROUP_LUCK = 10
local FRIEND_LUCK = 5
local MAX_FRIENDS = 4

local SocialSystem = {}

local inGroup: { [Player]: boolean } = {}
-- Paires d'amis déjà vérifiées (IsFriendsWith attend une réponse de Roblox).
local friendCache: { [Player]: { [Player]: boolean } } = {}

local function areFriends(a: Player, b: Player): boolean
	local known = friendCache[a] and friendCache[a][b]
	if known ~= nil then
		return known
	end
	local ok, result = pcall(function()
		return a:IsFriendsWith(b.UserId)
	end)
	local friends = ok and result == true
	friendCache[a] = friendCache[a] or {}
	friendCache[b] = friendCache[b] or {}
	friendCache[a][b] = friends
	friendCache[b][a] = friends
	return friends
end

-- Recalcule le bonus d'un joueur et le montre (attributs pour le HUD).
local function refresh(player: Player)
	local data = DataSystem.get(player)
	if not data or not player.Parent then
		return
	end
	local friends = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and friends < MAX_FRIENDS and areFriends(player, other) then
			friends += 1
		end
	end
	local group = inGroup[player] == true
	DataSystem.setExtraLuck(data, (if group then GROUP_LUCK else 0) + friends * FRIEND_LUCK)
	player:SetAttribute("InGroup", group)
	player:SetAttribute("FriendsHere", friends)
	DataSystem.replicate(player)
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		task.spawn(refresh, player)
	end
end

local function onPlayerAdded(player: Player)
	local ok, result = pcall(function()
		return player:IsInGroup(GROUP_ID)
	end)
	inGroup[player] = ok and result == true
	refreshAll()
	-- Petit rappel des bonus, un peu après l'arrivée.
	task.delay(20, function()
		if not player.Parent then
			return
		end
		if inGroup[player] then
			Remotes.Notify:FireClient(player, "Group member bonus: +10% luck!")
		else
			Remotes.Notify:FireClient(player, "Join the game's group for +10% luck!")
		end
		task.wait(6)
		if player.Parent then
			Remotes.Notify:FireClient(player, "Play with friends: +5% luck for each friend here!")
		end
	end)
end

function SocialSystem.init()
	DataSystem.onLoaded(function(player)
		task.spawn(onPlayerAdded, player)
	end)
end

function SocialSystem.start()
	Players.PlayerRemoving:Connect(function(player)
		inGroup[player] = nil
		friendCache[player] = nil
		for _, cache in friendCache do
			cache[player] = nil
		end
		task.defer(refreshAll)
	end)

	-- Lucky Hour : annonce et mise à jour de la chance affichée au début et à la fin.
	task.spawn(function()
		local wasActive = LuckyHour.isActive()
		while true do
			task.wait(1)
			local active = LuckyHour.isActive()
			if active ~= wasActive then
				wasActive = active
				Remotes.Announce:FireAllClients(
					if active
						then "LUCKY HOUR! Luck x2 for 5 minutes!"
						else "Lucky Hour is over. Next one in 25 minutes!",
					Color3.fromRGB(90, 220, 120)
				)
				for _, player in Players:GetPlayers() do
					DataSystem.replicate(player)
				end
			end
		end
	end)
end

return SocialSystem
