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
} :: { GiftInfo })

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
	end
	return "gift", "Gift"
end

return table.freeze(Rewards)
