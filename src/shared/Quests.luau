--!strict
-- Les quêtes (demande de Nephos du 15/12 : « ajoute un système de quêtes »).
-- Le joueur a toujours 3 quêtes. Quand il en finit une, il prend sa récompense et une
-- nouvelle quête la remplace. Plus on en a fini, plus les objectifs sont grands.
--
-- kind = ce qui fait avancer la quête (envoyé par les systèmes du serveur, voir QuestEvents).
-- reward = comme dans shared/Rewards.luau (coins = minutes de revenu).

local Rewards = require(script.Parent:WaitForChild("Rewards"))

export type QuestInfo = {
	id: string,
	kind: string,
	goal: number, -- objectif de départ (grandit avec le nombre de quêtes finies)
	text: string, -- "{goal}" est remplacé par l'objectif
	icon: string, -- nom de l'icône (Icons.luau)
	reward: Rewards.RewardInfo,
}

local Quests = {}

Quests.SLOTS = 3
-- L'objectif grandit de 15 % par tranche de 5 quêtes finies (jusqu'à x10).
Quests.GROWTH_EVERY = 5
Quests.GROWTH = 0.15
Quests.MAX_SCALE = 10

Quests.List = table.freeze({
	{
		id = "hatch",
		kind = "hatch",
		goal = 15,
		text = "Hatch {goal} eggs",
		icon = "egg",
		reward = { kind = "coins", amount = 15 },
	},
	{
		id = "chests",
		kind = "chest",
		goal = 3,
		text = "Open {goal} chests at your workbench",
		icon = "chest",
		reward = { kind = "coins", amount = 30 },
	},
	{
		id = "fuse",
		kind = "fuse",
		goal = 1,
		text = "Fuse pets {goal} times at the Fusion Machine",
		icon = "star", -- l'icône upgradeGold ne se chargeait pas (21/12)
		reward = { kind = "boost", amount = 15 },
	},
	{
		id = "bonk",
		-- Joueurs, ennemis ou Giant Mimic : faisable aussi quand on joue seul (29/12).
		kind = "hit",
		goal = 5,
		text = "Bonk enemies or players {goal} times",
		icon = "hammer",
		reward = { kind = "coins", amount = 10 },
	},
	{
		id = "upgrades",
		kind = "upgrade",
		goal = 3,
		text = "Buy {goal} upgrades",
		icon = "upgrades",
		reward = { kind = "coins", amount = 20 },
	},
	{
		id = "sell",
		kind = "sell",
		goal = 5,
		text = "Sell {goal} pets",
		icon = "coinStack",
		reward = { kind = "coins", amount = 10 },
	},
	{
		id = "deco",
		kind = "deco",
		goal = 1,
		text = "Place decorations at your base ({goal})",
		icon = "deco",
		reward = { kind = "deco", amount = 1 },
	},
	{
		id = "world",
		kind = "world",
		goal = 1,
		text = "Unlock a new world",
		icon = "zone",
		reward = { kind = "boost", amount = 20 },
	},
	{
		id = "playtime",
		kind = "minute",
		goal = 10,
		text = "Play for {goal} minutes",
		icon = "offline",
		reward = { kind = "coins", amount = 20 },
	},
} :: { QuestInfo })

function Quests.get(id: string): QuestInfo?
	for _, quest in Quests.List do
		if quest.id == id then
			return quest
		end
	end
	return nil
end

-- Objectif d'une quête selon le nombre de quêtes déjà finies. Les quêtes « une fois »
-- (débloquer un monde) ne grandissent pas.
function Quests.goalFor(quest: QuestInfo, completed: number): number
	if quest.kind == "world" then
		return quest.goal
	end
	local scale =
		math.min(Quests.MAX_SCALE, 1 + Quests.GROWTH * math.floor(completed / Quests.GROWTH_EVERY))
	return math.max(1, math.floor(quest.goal * scale + 0.5))
end

function Quests.describe(quest: QuestInfo, goal: number): string
	local text = (string.gsub(quest.text, "{goal}", tostring(goal)))
	-- Singulier pour 1 (« 1 times » vu dans Studio le 21/12).
	if goal == 1 then
		text = string.gsub(text, "1 times", "once")
		for _, word in { "eggs", "chests", "upgrades", "pets", "minutes" } do
			text = string.gsub(text, `1 {word}`, "1 " .. string.sub(word, 1, -2))
		end
	end
	return text
end

return table.freeze(Quests)
