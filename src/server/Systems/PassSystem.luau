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

local function checkPasses(player: Player)
	owned[player] = {}
	for _, pass in Monetization.GamePasses do
		local has = false
		if pass.id ~= 0 then
			local ok, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			has = ok and result == true
		elseif pass.key == "vipWorld" and Monetization.STUDIO_TEST and RunService:IsStudio() then
			-- Pas encore de vrai pass VIP : monde ouvert DANS STUDIO SEULEMENT pour tester.
			-- RunService:IsStudio() vaut toujours false sur les vrais serveurs Roblox.
			has = true
		end
		if has then
			owned[player][pass.key] = true
			player:SetAttribute(`Pass_{pass.key}`, true)
		end
	end
	ready[player] = true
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
			if pass.id ~= 0 and pass.id == passId then
				PassSystem.grant(player, pass.key)
				for _, callback in purchasedCallbacks do
					task.spawn(callback, player, pass.key)
				end
			end
		end
	end)
end

return PassSystem
