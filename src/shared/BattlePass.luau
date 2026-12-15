--!strict
-- Battle pass (demande de Nephos du 15/12). Une saison = 30 paliers.
-- L'XP des niveaux (shared/Levels.luau) fait aussi avancer le pass : un palier tous les
-- XP_PER_TIER points. Chaque palier a une récompense gratuite, et une récompense Premium
-- pour ceux qui ont le Game Pass « Premium Pass » (clé battlePass dans Monetization).
-- Nouvelle saison : changer SEASON (et les récompenses). Les paliers repartent de zéro.

local Rewards = require(script.Parent:WaitForChild("Rewards"))

export type Tier = {
	free: Rewards.RewardInfo,
	premium: Rewards.RewardInfo,
}

local BattlePass = {}

BattlePass.SEASON = 1
BattlePass.NAME = "Season 1"
BattlePass.XP_PER_TIER = 2000
BattlePass.PASS_KEY = "battlePass"
-- Pets exclusifs de la saison (définis dans GameData).
BattlePass.FREE_PET = "chiotpass"
BattlePass.PREMIUM_PET = "lionroyal"

local function r(kind: string, amount: number, pet: string?): Rewards.RewardInfo
	return { kind = kind, amount = amount, pet = pet }
end

local tiers: { Tier } = {}
for t = 1, 30 do
	local free: Rewards.RewardInfo
	local premium: Rewards.RewardInfo
	if t == 15 then
		free = r("pet", 1, BattlePass.FREE_PET)
	elseif t % 10 == 0 then
		free = r("spin", 1)
	elseif t % 5 == 0 then
		free = r("deco", 1)
	elseif t % 3 == 0 then
		free = r("boost", 10)
	else
		free = r("coins", 10 + t)
	end
	if t == 30 then
		premium = r("pet", 1, BattlePass.PREMIUM_PET)
	elseif t % 5 == 0 then
		premium = r("spin", 2)
	elseif t % 4 == 0 then
		premium = r("deco", 2)
	elseif t % 3 == 0 then
		premium = r("boost", 30)
	else
		premium = r("coins", 30 + 2 * t)
	end
	table.insert(tiers, { free = free, premium = premium })
end
BattlePass.Tiers = table.freeze(tiers)

-- Palier atteint (0 à 30) avec `xp` points de pass.
function BattlePass.tierFor(xp: number): number
	return math.min(#BattlePass.Tiers, math.floor(xp / BattlePass.XP_PER_TIER))
end

-- Clé d'une récompense prise : "f12" (gratuite) ou "p12" (Premium).
function BattlePass.key(tier: number, premium: boolean): string
	return `{if premium then "p" else "f"}{tier}`
end

return table.freeze(BattlePass)
