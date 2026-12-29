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
--   !pet <joueur> <pet> [nombre] [niveau]   donne des pets   ex. !pet me clover pup 10 golden
--   !spins <joueur> <nombre>    donne des tours de la roue Robux   ex. !spins me 5
--   !skins <joueur>             donne tous les skins de base Robux
--   !deco <joueur> <deco|all> [nombre]   donne des décos de base     ex. !deco me pine tree 3
--   !mythic [monde]             fait apparaître le coffre Mythique (monde au hasard sinon)
--   !level <joueur> <niveau>    change le niveau   ex. !level me 30
--   !rebirth <joueur> <nombre>  change le nombre de Rebirths   ex. !rebirth me 3
--   !newyear                    allume ou éteint les feux d'artifice du Nouvel An
--   !mimic                      fait venir le Giant Mimic tout de suite
--   !temple <joueur>            ouvre le Temple de Midas   ex. !temple me
--   !blunder <joueur> [taille]  donne un coffre Blunder (admins seulement)   ex. !blunder me huge
-- <joueur> : me, all, ou le début du pseudo. <pet> : son nom (avec ou sans espaces) ou son id.
-- [niveau] : 0 à 5, ou golden, shiny, godlike, bestfriend, soulbound.
-- Les mêmes commandes partent de la fenêtre admin (bouton Admin du HUD, admins seulement).
-- Les pass donnés par un admin sont sauvegardés (le joueur les garde).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared:WaitForChild("Monetization"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))
local GameData = require(Shared:WaitForChild("GameData"))
local Rebirths = require(Shared:WaitForChild("Rebirths"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))
local ChestSystem = require(script.Parent:WaitForChild("ChestSystem"))
local LevelSystem = require(script.Parent:WaitForChild("LevelSystem"))
local MimicSystem = require(script.Parent:WaitForChild("MimicSystem"))
local TempleSystem = require(script.Parent:WaitForChild("TempleSystem"))

local HD_ADMIN_MIN_RANK = 3 -- 3 = Admin, 4 = HeadAdmin, 5 = Owner dans HD Admin
local MAX_COINS = 1e45 -- (avant 1e24 = 1Sp : l'argent donné restait bloqué à 1Sp, 19/12)
local MAX_PETS_AT_ONCE = 50
local MAX_SPINS_AT_ONCE = 100
local MAX_DECOS_AT_ONCE = 50
local COMMANDS = {
	"coins",
	"pass",
	"passes",
	"tp",
	"skins",
	"pet",
	"spins",
	"deco",
	"mythic",
	"level",
	"temple",
	"blunder",
	"rebirth",
	"newyear",
	"mimic",
}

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
	if data then
		DataSystem.grantSavedPass(player, data, key)
	else
		PassSystem.grant(player, key)
	end
end

-- "Clover Pup" -> "cloverpup" (pour comparer les noms tapés dans le chat).
local function normalize(text: string): string
	return (string.gsub(string.lower(text), "[%s%-_'%.]", ""))
end

-- Un pet d'après son id ou son nom (en entier, puis le début du nom).
local function findPet(query: string): string?
	local wanted = normalize(query)
	if wanted == "" then
		return nil
	end
	if GameData.Pets[wanted] then
		return wanted
	end
	for id, info in GameData.Pets do
		if normalize(info.name) == wanted then
			return id
		end
	end
	for id, info in GameData.Pets do
		if string.sub(normalize(info.name), 1, #wanted) == wanted then
			return id
		end
	end
	return nil
end

-- Une déco d'après son id ou son nom (en entier, puis le début du nom).
local function findDeco(query: string): string?
	local wanted = normalize(query)
	if wanted == "" then
		return nil
	end
	if GameData.Decos[wanted] then
		return wanted
	end
	for _, decoId in GameData.DecoOrder do
		if normalize(GameData.Decos[decoId].name) == wanted then
			return decoId
		end
	end
	for _, decoId in GameData.DecoOrder do
		if string.sub(normalize(GameData.Decos[decoId].name), 1, #wanted) == wanted then
			return decoId
		end
	end
	return nil
end

-- !deco <joueur> <deco...|all> [nombre]
local function giveDecos(player: Player, targets: { Player }, words: { string })
	local rest = table.move(words, 3, #words, 1, {})
	local count = 1
	if #rest >= 2 and tonumber(rest[#rest]) then
		count = tonumber(rest[#rest]) or 1
		table.remove(rest)
	end
	count = math.clamp(math.floor(count), 1, MAX_DECOS_AT_ONCE)
	local query = table.concat(rest, " ")
	local ids: { string } = {}
	if string.lower(query) == "all" then
		ids = table.clone(GameData.DecoOrder)
	else
		local decoId = findDeco(query)
		if decoId then
			table.insert(ids, decoId)
		end
	end
	if #ids == 0 then
		Remotes.Notify:FireClient(player, "Unknown decoration. Example: !deco me pine tree 3")
		return
	end
	for _, target in targets do
		local data = DataSystem.get(target)
		if data then
			for _, decoId in ids do
				DataSystem.addDeco(data, decoId, count)
			end
			DataSystem.replicate(target)
			local what = if #ids == 1 then GameData.Decos[ids[1]].name else "decorations"
			Remotes.Notify:FireClient(
				target,
				`An admin gave you {count} x {what}! Open My Base to place them.`
			)
		end
	end
end

-- Niveau de fusion : un nombre (0 à 6) ou un nom (golden, shiny, godlike, bestfriend,
-- soulbound, midascursed).
local function parseTier(word: string): number?
	local number = tonumber(word)
	if number then
		return math.clamp(math.floor(number), 0, GameData.MAX_TIER)
	end
	local wanted = normalize(word)
	for tier = 1, GameData.MAX_TIER do
		if normalize(GameData.PetTiers[tier].name) == wanted then
			return tier
		end
	end
	return nil
end

-- !pet <joueur> <pet...> [nombre] [niveau] : les derniers mots peuvent être le nombre et le
-- niveau, tout le reste est le nom du pet.
local function givePets(player: Player, targets: { Player }, words: { string })
	local rest = table.move(words, 3, #words, 1, {})
	local tier = 0
	local count = 1
	local last = rest[#rest]
	if #rest >= 2 and last and parseTier(last) ~= nil and tonumber(last) == nil then
		tier = parseTier(last) or 0
		table.remove(rest)
	end
	if #rest >= 2 and tonumber(rest[#rest]) then
		local second = rest[#rest - 1]
		if #rest >= 3 and tonumber(second) then
			-- "!pet me cloverpup 10 2" : nombre puis niveau.
			count = tonumber(second) or 1
			tier = parseTier(rest[#rest]) or 0
			table.remove(rest)
			table.remove(rest)
		else
			count = tonumber(rest[#rest]) or 1
			table.remove(rest)
		end
	end
	count = math.clamp(math.floor(count), 1, MAX_PETS_AT_ONCE)
	local petId = findPet(table.concat(rest, " "))
	if not petId then
		Remotes.Notify:FireClient(player, "Unknown pet. Example: !pet me clover pup 10 golden")
		return
	end
	local info = GameData.Pets[petId]
	local tierName = if tier > 0 then `{GameData.PetTiers[tier].name} ` else ""
	for _, target in targets do
		local data = DataSystem.get(target)
		if data then
			local given = 0
			for _ = 1, count do
				if not DataSystem.addPet(target, data, petId, true) then
					break
				end
				if tier > 0 then
					data.pets[#data.pets].tier = tier
				end
				given += 1
			end
			DataSystem.replicate(target)
			if given > 0 then
				Remotes.Notify:FireClient(
					target,
					`An admin gave you {given} {tierName}{info.name}!`
				)
			end
			if given < count then
				Remotes.Notify:FireClient(
					player,
					`{target.DisplayName}'s pet inventory is full ({given}/{count} given)`
				)
			end
		end
	end
end

local function runCommand(player: Player, message: string)
	if message:sub(1, 1) ~= "!" then
		return
	end
	local words = string.split(message:sub(2), " ")
	local command = (words[1] or ""):lower()
	if not table.find(COMMANDS, command) then
		return
	end
	-- Rien pour les autres joueurs : ils ne doivent pas savoir que ces commandes existent.
	if not AdminSystem.isAdmin(player) then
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

	if command == "newyear" then
		local on = Workspace:GetAttribute("NewYear") ~= true
		Workspace:SetAttribute("NewYear", on)
		Remotes.Notify:FireClient(player, `New Year fireworks: {if on then "ON" else "OFF"}`)
		return
	end

	if command == "mimic" then
		Remotes.Notify:FireClient(
			player,
			if MimicSystem.summon()
				then "The Giant Mimic is on its way!"
				else "The Giant Mimic is already here!"
		)
		return
	end

	if command == "mythic" then
		local world = ChestSystem.spawnMythic(tonumber(words[2]))
		if not world then
			Remotes.Notify:FireClient(
				player,
				"Usage: !mythic or !mythic 1..20 (a world someone opened)"
			)
		end
		return
	end

	local targetName = if command == "tp" then words[3] else words[2]
	local targets = findTargets(player, targetName)
	if #targets == 0 then
		Remotes.Notify:FireClient(player, `Player "{targetName}" not found`)
		return
	end

	if command == "temple" then
		for _, target in targets do
			TempleSystem.open(target)
			Remotes.Notify:FireClient(player, `Midas Temple opened for {target.DisplayName}.`)
		end
		print(`[AdminSystem] {player.Name} : {message}`)
		return
	end

	-- Coffre Blunder (demande du 20/12) : seuls les admins peuvent l'avoir. Il arrive au-dessus
	-- de la tête, comme un coffre ramassé : il reste à le poser sur un établi de sa base.
	if command == "blunder" then
		local sizeWord = (words[3] or ""):lower()
		local size = GameData.NORMAL_SIZE
		for index, info in GameData.ChestSizes do
			if info.name ~= "" and info.name:lower() == sizeWord then
				size = index
			end
		end
		for _, target in targets do
			if target:GetAttribute("IsAdmin") ~= true then
				Remotes.Notify:FireClient(
					player,
					`{target.DisplayName} is not an admin: Blunder chests are for admins only.`
				)
			elseif ChestSystem.isCarrying(target) then
				Remotes.Notify:FireClient(
					player,
					`{target.DisplayName} is already carrying a chest.`
				)
			else
				ChestSystem.giveCarried(target, "blunder", size)
				Remotes.Notify:FireClient(
					target,
					"Blunder Chest (??) received! Put it on a workbench in your base."
				)
			end
		end
		print(`[AdminSystem] {player.Name} : {message}`)
		return
	end

	if command == "level" then
		local level = tonumber(words[3])
		if not level or level ~= level or level < 1 then
			Remotes.Notify:FireClient(player, "Usage: !level me 30")
			return
		end
		for _, target in targets do
			local data = DataSystem.get(target)
			if data then
				data.level = math.clamp(math.floor(level), 1, 500)
				data.xp = 0
				-- Attribut ET classement Roblox (Tab) : avant, le Tab restait à l'ancien niveau.
				LevelSystem.showLevel(target, data)
				DataSystem.replicate(target)
			end
		end
		print(`[AdminSystem] {player.Name} : {message}`)
		return
	end

	-- Pour tester : change le nombre de Rebirths sans rien effacer.
	if command == "rebirth" then
		local count = tonumber(words[3])
		if not count or count ~= count or count < 0 then
			Remotes.Notify:FireClient(player, "Usage: !rebirth me 3")
			return
		end
		for _, target in targets do
			local data = DataSystem.get(target)
			if data then
				data.rebirths = math.min(math.floor(count), Rebirths.MAX)
				DataSystem.applyWalkSpeed(target)
				DataSystem.replicate(target)
				Remotes.Notify:FireClient(
					player,
					`{target.DisplayName} now has {data.rebirths} Rebirths.`
				)
			end
		end
		print(`[AdminSystem] {player.Name} : {message}`)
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
		for _, target in targets do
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
		print(`[AdminSystem] {player.Name} : {message}`)
		return
	end

	if command == "pet" then
		givePets(player, targets, words)
		print(`[AdminSystem] {player.Name} : {message}`)
		return
	end

	if command == "deco" then
		giveDecos(player, targets, words)
		print(`[AdminSystem] {player.Name} : {message}`)
		return
	end

	if command == "spins" then
		local amount = tonumber(words[3])
		if not amount or amount ~= amount or amount < 1 then
			Remotes.Notify:FireClient(player, "Usage: !spins me 5")
			return
		end
		amount = math.min(math.floor(amount), MAX_SPINS_AT_ONCE)
		for _, target in targets do
			local data = DataSystem.get(target)
			if data then
				data.spins += amount
				DataSystem.replicate(target)
				Remotes.Notify:FireClient(target, `An admin gave you {amount} Lucky Spins!`)
			end
		end
		print(`[AdminSystem] {player.Name} : {message}`)
		return
	end

	if command == "skins" then
		-- Tous les skins de base payants (Robux) pour ce joueur, pour toujours.
		for _, target in targets do
			local data = DataSystem.get(target)
			if data then
				for _, skin in GameData.HouseSkins do
					if skin.product and not table.find(data.skins, skin.id) then
						table.insert(data.skins, skin.id)
					end
				end
				DataSystem.replicate(target)
				Remotes.Notify:FireClient(target, "An admin gave you all the Robux base skins!")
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
					`An admin gave you {Format.number(amount)} coins!`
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
			Remotes.Notify:FireClient(target, `An admin gave you: {table.concat(keys, ", ")}`)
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
		runCommand(player, message)
	end)
	task.spawn(refreshAdminFlag, player)
	task.delay(25, refreshAdminFlag, player)
end

function AdminSystem.start()
	task.spawn(loadHdAdmin)
	-- La fenêtre admin envoie les mêmes commandes que le chat (vérifiées pareil).
	local lastCommand: { [Player]: number } = {}
	Remotes.AdminCommand.OnServerEvent:Connect(function(player: Player, message: any)
		if typeof(message) ~= "string" or #message > 200 then
			return
		end
		local now = os.clock()
		if lastCommand[player] and now - lastCommand[player] < 0.25 then
			return
		end
		lastCommand[player] = now
		runCommand(player, message)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastCommand[player] = nil
	end)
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
