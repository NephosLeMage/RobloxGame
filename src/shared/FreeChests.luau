--!strict
-- Coffres gratuits à revenir ouvrir (19/12, « faire plus de trucs pour que les gens restent »
-- et « refaire le coin VIP pour qu'il soit utilisé ») :
--   - Group Chest, sur la place de la ville : pour les membres du groupe du jeu ;
--   - VIP Chest, à l'entrée du Jardin VIP : pour les joueurs qui ont le pass VIP.
-- Chacun s'ouvre une fois toutes les 12 heures (touche E). Le serveur vérifie tout
-- (server/Systems/FreeChestSystem.luau) ; le client affiche le compte à rebours.

local GameData = require(script.Parent:WaitForChild("GameData"))
local Rewards = require(script.Parent:WaitForChild("Rewards"))

export type FreeChestInfo = {
	id: string,
	name: string,
	need: string, -- "group" ou "vip"
	cooldown: number, -- secondes entre deux ouvertures
	rewards: { Rewards.RewardInfo },
	position: Vector3, -- au sol
	color: Color3,
	text: string, -- ce qu'il donne, pour le panneau
}

local FreeChests = {}

local HOURS = 3600
local vip = GameData.getWorld("vip")
local vipOrigin = if vip then vip.origin else Vector3.new(0, 0, -435)
local vipHalf = if vip then vip.half else 175

FreeChests.List = table.freeze({
	{
		id = "group",
		name = "Group Chest",
		need = "group",
		cooldown = 12 * HOURS,
		rewards = {
			{ kind = "coins", amount = 20 },
			{ kind = "boost", amount = 10 },
		},
		-- Sur la place, entre la boutique (67,5°) et la machine de fusion (112,5°).
		position = Vector3.new(80, 0, 0),
		color = Color3.fromRGB(90, 200, 255),
		text = "20 min of coins + Boost x2 10 min",
	},
	{
		id = "vip",
		name = "VIP Chest",
		need = "vip",
		cooldown = 12 * HOURS,
		rewards = {
			{ kind = "chest", amount = 1 },
			{ kind = "coins", amount = 30 },
		},
		-- À l'entrée du Jardin VIP, en face de l'œuf VIP (de l'autre côté de la route).
		position = vipOrigin + Vector3.new(-22, 0, vipHalf - 30),
		color = Color3.fromRGB(255, 200, 60),
		text = "Legendary Chest + 30 min of coins",
	},
} :: { FreeChestInfo })

function FreeChests.get(id: string): FreeChestInfo?
	for _, info in FreeChests.List do
		if info.id == id then
			return info
		end
	end
	return nil
end

-- Bonus de pièces dans le Jardin VIP (pour qu'on y reste) : toutes les minutes passées dans
-- le Jardin, VIP_AFK_SECONDS secondes de revenu en plus (comme un petit cadeau).
FreeChests.VIP_AFK_INTERVAL = 60
FreeChests.VIP_AFK_SECONDS = 20

return FreeChests
