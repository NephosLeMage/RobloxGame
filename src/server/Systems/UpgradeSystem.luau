--!strict
-- Améliorations achetées avec les pièces (vitesse, craquage, places de pets, trésor).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local COOLDOWN = 0.2

local UpgradeSystem = {}

local lastAction: { [Player]: number } = {}

-- Applique la vitesse de marche selon le niveau des "Bottes de course".
local function applyWalkSpeed(player: Player)
	local data = DataSystem.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if data and humanoid then
		humanoid.WalkSpeed = GameData.getWalkSpeed(DataSystem.getUpgradeLevel(data, "speed"))
	end
end

local function onBuyUpgrade(player: Player, upgradeId: any)
	if typeof(upgradeId) ~= "string" then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < COOLDOWN then
		return
	end
	lastAction[player] = now

	local upgrade = GameData.getUpgrade(upgradeId)
	local data = DataSystem.get(player)
	if not upgrade or not data then
		return
	end
	local level = DataSystem.getUpgradeLevel(data, upgrade.id)
	if level >= upgrade.maxLevel then
		Remotes.Notify:FireClient(player, "Niveau maximum atteint !")
		return
	end
	local price = GameData.getUpgradePrice(upgrade, level)
	if data.coins < price then
		Remotes.Notify:FireClient(player, "Pas assez de pièces !")
		return
	end
	data.coins -= price
	data.upgrades[upgrade.id] = level + 1
	applyWalkSpeed(player)
	DataSystem.replicate(player)
	Remotes.Notify:FireClient(player, `{upgrade.name} niveau {level + 1} !`)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		applyWalkSpeed(player)
	end)
end

function UpgradeSystem.start()
	Remotes.BuyUpgrade.OnServerEvent:Connect(onBuyUpgrade)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	DataSystem.onLoaded(function(player)
		applyWalkSpeed(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return UpgradeSystem
