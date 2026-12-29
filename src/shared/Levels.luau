--!strict
-- Niveaux du joueur (demande de Nephos du 15/12 : « un système de level up »).
-- Presque tout ce qu'on fait donne de l'XP (œufs, coffres, quêtes...). À chaque niveau :
--   - une récompense (pièces, et tous les 5 niveaux un boost, tous les 10 un tour de roue) ;
--   - +1 % de chance pour les loots des coffres (comme les pets).
-- La même XP fait aussi avancer le battle pass (shared/BattlePass.luau).

local Rewards = require(script.Parent:WaitForChild("Rewards"))

local Levels = {}

Levels.MAX_LEVEL = 500
Levels.LUCK_PER_LEVEL = 1 -- chance en plus (en %) par niveau au-dessus du niveau 1

-- XP gagnée par action (envoyée par les systèmes du serveur avec QuestEvents).
-- Un Rebirth n'en donne pas : les pièces d'un niveau gagné à ce moment rouvriraient le monde 2
-- tout de suite (vu dans Studio le 29/12).
Levels.XP = table.freeze({
	hatch = 2, -- par œuf
	chest = 30, -- coffre ouvert à l'établi
	fuse = 20,
	bonk = 3,
	upgrade = 15,
	sell = 1,
	deco = 10,
	world = 150, -- monde débloqué
	minute = 6, -- chaque minute de jeu
	quest = 80, -- quête finie
	daily = 50, -- cadeau quotidien
	mimic = 100, -- Giant Mimic battu (toutes les 30 minutes au mieux)
} :: { [string]: number })

-- XP qu'il faut pour passer du niveau `level` au suivant.
function Levels.xpToNext(level: number): number
	return math.floor(80 + 35 * level ^ 1.4)
end

-- Récompense reçue en arrivant au niveau `level`.
function Levels.reward(level: number): Rewards.RewardInfo
	if level % 10 == 0 then
		return { kind = "spin", amount = 1 }
	elseif level % 5 == 0 then
		return { kind = "boost", amount = 15 }
	end
	-- Minutes de revenu : un peu plus à chaque niveau (30 au maximum).
	return { kind = "coins", amount = math.min(30, 5 + math.floor(level / 4)) }
end

return table.freeze(Levels)
