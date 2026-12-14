--!strict
-- Commandes admin dans le chat (pour tester ou faire des cadeaux).
-- Qui est admin : rang "Admin" ou plus dans HD Admin, le propriétaire du jeu (ou rang 254+
-- dans le groupe), et tout le monde dans Roblox Studio.
--
-- Commandes (commencent par "!" pour ne pas gêner celles de HD Admin qui utilisent ";") :
--   !coins <joueur> <montant>   donne des pièces       ex. !coins me 1000000
--   !pass <joueur> <pass|all>   donne un Game Pass     ex. !pass me coins2x
--   !passes                     liste des noms de pass
--   !tp <monde> [joueur]        téléporte dans un monde (numéro, town ou vip) et le débloque
-- <joueur> : me, all, ou le début du pseudo.
-- Les pass donnés par un admin sont sauvegardés (le joueur les garde).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared:WaitForChild("Monetization"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))
local GameData = require(Shared:WaitForChild("GameData"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))

local HD_ADMIN_MIN_RANK = 3 -- 3 = Admin, 4 = HeadAdmin, 5 = Owner dans HD Admin
local MAX_COINS = 1e24

local AdminSystem = {}

-- L'API de HD Admin, si HD Admin est installé dans la place.
local hdApi: any = nil
local function loadHdAdmin()
	local setup = ReplicatedStorage:WaitForChild("HDAdminSetup", 20)
	if not setup or not setup:IsA("ModuleScript") then
		return
	end
	local ok, api = pcall(function()
		return (require(setup) :: any):GetMain():GetModule("API")
	end)
	if ok then
		hdApi = api
	else
		warn("[AdminSystem] API HD Admin introuvable :", api)
	end
end

function AdminSystem.isAdmin(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(function()
			return player:GetRankInGroupAsync(game.CreatorId)
		end)
		if ok and rank >= 254 then
			return true
		end
	elseif player.UserId == game.CreatorId then
		return true
	end
	if hdApi then
		local ok, rank = pcall(function()
			return hdApi:GetRank(player)
		end)
		if ok and typeof(rank) == "number" and rank >= HD_ADMIN_MIN_RANK then
			return true
		end
	end
	return false
end

local function findTargets(caller: Player, name: string?): { Player }
	if not name or name == "" or name:lower() == "me" then
		return { caller }
	end
	if name:lower() == "all" then
		return Players:GetPlayers()
	end
	local lower = name:lower()
	for _, player in Players:GetPlayers() do
		if
			player.Name:lower():sub(1, #lower) == lower
			or player.DisplayName:lower():sub(1, #lower) == lower
		then
			return { player }
		end
	end
	return {}
end

local function givePass(player: Player, key: string)
	local data = DataSystem.get(player)
	if data and not table.find(data.grantedPasses, key) then
		table.insert(data.grantedPasses, key)
	end
	PassSystem.grant(player, key)
end

local function onChatted(player: Player, message: string)
	if message:sub(1, 1) ~= "!" then
		return
	end
	local words = string.split(message:sub(2), " ")
	local command = (words[1] or ""):lower()
	if
		command ~= "coins"
		and command ~= "pass"
		and command ~= "passes"
		and command ~= "tp"
		and command ~= "skins"
	then
		return
	end
	if not AdminSystem.isAdmin(player) then
		Remotes.Notify:FireClient(player, "Admins only!")
		return
	end

	if command == "passes" then
		local keys = {}
		for _, pass in Monetization.GamePasses do
			table.insert(keys, pass.key)
		end
		Remotes.Notify:FireClient(player, "Passes: " .. table.concat(keys, ", "))
		return
	end

	if command == "tp" then
		local which = (words[2] or ""):lower()
		local index = if which == "town" or which == "ville"
			then 0
			elseif which == "vip" then -1
			else tonumber(which)
		local world: GameData.WorldInfo? = nil
		for _, candidate in GameData.Worlds do
			if candidate.index == index then
				world = candidate
			end
		end
		if not world then
			Remotes.Notify:FireClient(
				player,
				`Usage: !tp 1..{#GameData.Worlds - 2}, !tp town, !tp vip`
			)
			return
		end
		for _, target in findTargets(player, words[3]) do
			local data = DataSystem.get(target)
			if world.vip then
				givePass(target, "vipWorld")
			elseif data then
				-- Débloque ce monde et ceux d'avant (sinon la barrière le renverrait en arrière).
				for _, other in GameData.Worlds do
					if other.index > 0 and other.index <= world.index then
						data.worlds[other.id] = true
					end
				end
				DataSystem.replicate(target)
			end
			local character = target.Character
			if character then
				-- Entrée du monde, sur la route.
				local entrance = if world.index == 0
					then Vector3.new(0, 5, 30)
					else world.origin + Vector3.new(
						0,
						5,
						if world.vip then world.half - 20 else -(world.half - 20)
					)
				character:PivotTo(CFrame.new(entrance))
			end
		end
		return
	end

	local targets = findTargets(player, words[2])
	if #targets == 0 then
		Remotes.Notify:FireClient(player, `Player "{words[2]}" not found`)
		return
	end

	if command == "skins" then
		-- Tous les skins de casino payants (Robux) pour ce joueur, pour toujours.
		for _, target in targets do
			local data = DataSystem.get(target)
			if data then
				for _, skin in GameData.HouseSkins do
					if skin.product and not table.find(data.skins, skin.id) then
						table.insert(data.skins, skin.id)
					end
				end
				DataSystem.replicate(target)
				Remotes.Notify:FireClient(
					target,
					"🎰 An admin gave you all the Robux casino skins!"
				)
			end
		end
		return
	end

	if command == "coins" then
		local amount = tonumber(words[3])
		if not amount or amount ~= amount or amount <= 0 then
			Remotes.Notify:FireClient(player, "Usage: !coins me 1000000")
			return
		end
		amount = math.min(math.floor(amount), MAX_COINS)
		for _, target in targets do
			local data = DataSystem.get(target)
			if data then
				data.coins = math.min(data.coins + amount, MAX_COINS)
				DataSystem.replicate(target)
				Remotes.Notify:FireClient(
					target,
					`🎁 An admin gave you {Format.number(amount)} coins!`
				)
			end
		end
	elseif command == "pass" then
		local key = words[3] or ""
		local keys: { string } = {}
		for _, pass in Monetization.GamePasses do
			if key:lower() == "all" or pass.key:lower() == key:lower() then
				table.insert(keys, pass.key)
			end
		end
		if #keys == 0 then
			Remotes.Notify:FireClient(player, "Unknown pass. Type !passes to see the list")
			return
		end
		for _, target in targets do
			for _, passKey in keys do
				givePass(target, passKey)
			end
			DataSystem.replicate(target)
			Remotes.Notify:FireClient(target, `🎁 An admin gave you: {table.concat(keys, ", ")}`)
		end
	end
	print(`[AdminSystem] {player.Name} : {message}`)
end

-- Attribut "IsAdmin" sur le joueur : les autres systèmes (œuf Levy, maison admin) le lisent
-- sans refaire les appels réseau. Revérifié une fois HD Admin chargé.
local function refreshAdminFlag(player: Player)
	if player.Parent then
		player:SetAttribute("IsAdmin", AdminSystem.isAdmin(player))
	end
end

local function onPlayerAdded(player: Player)
	player.Chatted:Connect(function(message)
		onChatted(player, message)
	end)
	task.spawn(refreshAdminFlag, player)
	task.delay(25, refreshAdminFlag, player)
end

function AdminSystem.start()
	task.spawn(loadHdAdmin)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	-- Les pass donnés par un admin sont rendus à chaque connexion.
	DataSystem.onLoaded(function(player, data)
		task.spawn(function()
			PassSystem.waitReady(player)
			for _, key in data.grantedPasses do
				PassSystem.grant(player, key)
			end
		end)
	end)
end

return AdminSystem
