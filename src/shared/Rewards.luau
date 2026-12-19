--!strict
-- Récompenses gratuites du HUD (liste de Nephos du 15/12, façon « Free Main HUD Kit ») :
--   - Daily : un cadeau par jour, 7 jours de suite (on revient au jour 1 si on rate un jour).
--   - Rewards : des cadeaux pendant qu'on joue (5 min, 10 min...), à chaque partie.
-- Les codes sont côté serveur (server/Modules/Codes), pour que personne ne puisse les lire.
--
-- kind :
--   "coins" : amount = minutes de revenu (grandit avec la progression du joueur)
--   "boost" : amount = minutes de boost x2
--   "deco"  : amount = nombre de décorations du meilleur monde ouvert
--   "spin"  : amount = tours de la roue (des pièces à la place là où la roue est interdite)
--   "pet"   : pet = le pet donné (battle pass)
--   "chest" : amount = coffres Légendaires livrés sur l'établi (comme l'achat Robux)

export type RewardInfo = {
	kind: string,
	amount: number,
	pet: string?, -- kind "pet" : quel pet (clé dans GameData.Pets)
}

export type GiftInfo = RewardInfo & {
	minutes: number, -- minutes de jeu dans la partie avant de pouvoir l'ouvrir
}

local Rewards = {}

Rewards.DAILY = table.freeze({
	{ kind = "coins", amount = 10 },
	{ kind = "coins", amount = 20 },
	{ kind = "boost", amount = 15 },
	{ kind = "coins", amount = 45 },
	{ kind = "deco", amount = 1 },
	{ kind = "coins", amount = 90 },
	{ kind = "spin", amount = 1 },
} :: { RewardInfo })

Rewards.GIFTS = table.freeze({
	{ minutes = 5, kind = "coins", amount = 5 },
	{ minutes = 10, kind = "coins", amount = 10 },
	{ minutes = 15, kind = "boost", amount = 10 },
	{ minutes = 25, kind = "coins", amount = 25 },
	{ minutes = 40, kind = "deco", amount = 1 },
	{ minutes = 60, kind = "coins", amount = 60 },
	{ minutes = 90, kind = "spin", amount = 1 },
	-- 19/12 (« plus de trucs pour que les gens restent ») : des cadeaux jusqu'à 4 h de jeu.
	{ minutes = 120, kind = "chest", amount = 1 },
	{ minutes = 150, kind = "coins", amount = 150 },
	{ minutes = 180, kind = "boost", amount = 30 },
	{ minutes = 240, kind = "chest", amount = 2 },
} :: { GiftInfo })

-- Série de jours (Daily) : chaque semaine complète rend les pièces du cadeau plus grosses
-- (+25 % par semaine, x2 au plus à partir de la 5e semaine). streak = jours de suite.
Rewards.STREAK_BONUS_PER_WEEK = 0.25
Rewards.MAX_STREAK_WEEKS = 4

function Rewards.streakMultiplier(streak: number): number
	local weeks = math.clamp(math.floor((math.max(streak, 1) - 1) / 7), 0, Rewards.MAX_STREAK_WEEKS)
	return 1 + Rewards.STREAK_BONUS_PER_WEEK * weeks
end

-- Pièces minimum par minute de revenu (pour les tout nouveaux joueurs).
Rewards.MIN_COINS_PER_MINUTE = 100
-- Minutes de revenu données à la place d'un tour de roue, là où la roue est interdite.
Rewards.SPIN_COINS_MINUTES = 60

-- Numéro du jour (UTC) pour le cadeau quotidien.
function Rewards.dayNumber(time: number): number
	return math.floor(time / 86400)
end

-- Jour du cadeau (1 à 7) qu'on recevra en prenant le cadeau d'aujourd'hui.
function Rewards.nextDailyIndex(streak: number, lastDay: number, today: number): number
	if lastDay == today - 1 then
		return streak % #Rewards.DAILY + 1
	elseif lastDay == today then
		return (streak - 1) % #Rewards.DAILY + 1
	end
	return 1
end

-- Nom d'icône (Icons.luau) et texte court d'une récompense, pour l'interface.
function Rewards.describe(info: RewardInfo): (string, string)
	if info.kind == "coins" then
		return "coinBag", `{info.amount} min of coins`
	elseif info.kind == "boost" then
		return "boost", `Boost x2 {info.amount} min`
	elseif info.kind == "deco" then
		return "deco", if info.amount > 1 then `{info.amount} decorations` else "Decoration"
	elseif info.kind == "spin" then
		return "wheel", if info.amount > 1 then `{info.amount} Lucky Spins` else "Lucky Spin"
	elseif info.kind == "pet" then
		return "pets", "Exclusive pet"
	elseif info.kind == "chest" then
		return "chest",
			if info.amount > 1 then `{info.amount} Legendary Chests` else "Legendary Chest"
	end
	return "gift", "Gift"
end

return table.freeze(Rewards)
