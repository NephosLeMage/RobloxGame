--!strict
-- Qui possède quel Game Pass. Les autres systèmes demandent PassSystem.owns(player, "coins2x").
-- La liste des pass est dans shared/Monetization.luau.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared:WaitForChild("Monetization"))

local PassSystem = {}

local owned: { [Player]: { [string]: boolean } } = {}
local ready: { [Player]: boolean } = {}
local grantedCallbacks: { (Player, string) -> () } = {}
local purchasedCallbacks: { (Player, string) -> () } = {}

-- Roblox ne répond pas toujours du premier coup : on redemande, sinon un joueur perdrait un
-- pass payé pendant toute sa partie.
local CHECK_ATTEMPTS = 4
-- Après un achat : secondes entre deux vérifications (Roblox met du temps à le savoir).
local CONFIRM_DELAYS = { 3, 10, 20, 40, 60, 120 }

-- Vrai si le joueur a ce pass.
function PassSystem.owns(player: Player, key: string): boolean
	local list = owned[player]
	return list ~= nil and list[key] == true
end

-- Appelle callback(player, key) quand un joueur reçoit un pass (achat pendant la partie).
function PassSystem.onGranted(callback: (Player, string) -> ())
	table.insert(grantedCallbacks, callback)
end

-- Appelle callback(player, key) après un VRAI achat de pass en Robux (pas un cadeau) :
-- sert au classement des donateurs.
function PassSystem.onPurchased(callback: (Player, string) -> ())
	table.insert(purchasedCallbacks, callback)
end

-- Attend que les pass du joueur soient vérifiés (quelques secondes max).
function PassSystem.waitReady(player: Player)
	local deadline = os.clock() + 15
	while not ready[player] and player.Parent and os.clock() < deadline do
		task.wait(0.1)
	end
end

-- Donne un pass (après un achat, ou en test dans Studio).
function PassSystem.grant(player: Player, key: string)
	local list = owned[player]
	if not list or list[key] then
		return
	end
	list[key] = true
	player:SetAttribute(`Pass_{key}`, true)
	for _, callback in grantedCallbacks do
		task.spawn(callback, player, key)
	end
end

-- Demande à Roblox si le joueur a ce pass. attempts = nombre d'essais si pas de réponse.
local function askRoblox(player: Player, passId: number, attempts: number): boolean
	for attempt = 1, attempts do
		local ok, result = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok then
			return result == true
		end
		if attempt < attempts then
			task.wait(attempt)
		end
		if not player.Parent then
			return false
		end
	end
	return false
end

local function checkPasses(player: Player)
	local list: { [string]: boolean } = {}
	owned[player] = list
	-- Toutes les questions partent en même temps : les pass sont prêts bien plus vite.
	local waiting = #Monetization.GamePasses
	local function check(pass: Monetization.PassInfo)
		local has = false
		if pass.id ~= 0 then
			has = askRoblox(player, pass.id, CHECK_ATTEMPTS)
		elseif pass.key == "vipWorld" and Monetization.STUDIO_TEST and RunService:IsStudio() then
			-- Pas encore de vrai pass VIP : monde ouvert DANS STUDIO SEULEMENT pour tester.
			-- RunService:IsStudio() vaut toujours false sur les vrais serveurs Roblox.
			has = true
		end
		if has then
			list[pass.key] = true
			player:SetAttribute(`Pass_{pass.key}`, true)
		end
		waiting -= 1
		-- Le joueur est peut-être parti pendant la vérification.
		if waiting == 0 and owned[player] == list then
			ready[player] = true
		end
	end
	for _, pass in Monetization.GamePasses do
		task.spawn(check, pass)
	end
end

-- Le pass est donné tout de suite, mais l'achat ne compte pour le classement des donateurs
-- qu'une fois confirmé par Roblox : le message de fin d'achat passe par l'écran du joueur, un
-- tricheur pourrait l'envoyer sans payer.
local function confirmPurchase(player: Player, key: string, passId: number)
	for _, delay in CONFIRM_DELAYS do
		task.wait(delay)
		if not player.Parent then
			return
		end
		if askRoblox(player, passId, 1) then
			for _, callback in purchasedCallbacks do
				task.spawn(callback, player, key)
			end
			return
		end
	end
end

function PassSystem.start()
	Players.PlayerAdded:Connect(checkPasses)
	for _, player in Players:GetPlayers() do
		task.spawn(checkPasses, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
		ready[player] = nil
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for _, pass in Monetization.GamePasses do
			if pass.id ~= 0 and pass.id == passId and not PassSystem.owns(player, pass.key) then
				PassSystem.grant(player, pass.key)
				task.spawn(confirmPurchase, player, pass.key, pass.id)
			end
		end
	end)
end

return PassSystem
