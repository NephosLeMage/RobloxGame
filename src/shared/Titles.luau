--!strict
-- Titres au-dessus de la tête (demande de Nephos du 16/12). Le joueur en porte un seul.
-- Nephos (16/12, 8 h) : « les titres sont obtenus en jouant, pas avec des Robux », et un titre
-- vient avec certains Game Pass (« VIP inclus avec le pass VIP »). Donc :
-- - level : titre gagné à ce niveau ;
-- - stat + goal : titre gagné en faisant quelque chose `goal` fois (coffres ouverts...) ;
-- - pass : titre offert avec ce Game Pass (clé dans Monetization.GamePasses).
-- Les titres gagnés sont ajoutés à data.titles par TitleSystem (serveur) et gardés pour toujours.

local Format = require(script.Parent:WaitForChild("Format"))
local PetIndex = require(script.Parent:WaitForChild("PetIndex"))

local Titles = {}

export type TitleInfo = {
	id: string,
	text: string,
	color: Color3,
	level: number?, -- titre gagné à ce niveau
	stat: string?, -- compteur (voir Titles.statValue)
	goal: number?, -- valeur du compteur à atteindre
	pass: string?, -- titre offert avec ce Game Pass
	admin: boolean?, -- réservé aux admins (HD Admin), invisible pour les autres
	rainbow: boolean?, -- couleurs qui défilent
}

-- Ce qu'il faut pour lire les compteurs (le serveur passe PlayerData, le client ClientState).
export type Progress = {
	level: number,
	stats: { [string]: number },
	index: { [string]: boolean },
	totalEarned: number,
	titles: { string },
	rebirths: number,
}

local rgb = Color3.fromRGB

Titles.List = table.freeze({
	{ id = "newbie", text = "Newbie", color = rgb(235, 235, 245), level = 1 },
	{ id = "explorer", text = "Explorer", color = rgb(120, 220, 120), level = 10 },
	{ id = "hunter", text = "Chest Hunter", color = rgb(255, 190, 90), level = 25 },
	{ id = "tamer", text = "Pet Tamer", color = rgb(255, 140, 200), level = 50 },
	{ id = "legend", text = "Legend", color = rgb(255, 215, 60), level = 100 },
	{
		id = "opener",
		text = "Chest Opener",
		color = rgb(210, 170, 110),
		stat = "chest",
		goal = 100,
	},
	{
		id = "king",
		text = "Chest King",
		color = rgb(255, 120, 255),
		stat = "chest",
		goal = 1000,
		rainbow = true,
	},
	{
		id = "hatcher",
		text = "Egg Hatcher",
		color = rgb(255, 240, 170),
		stat = "hatch",
		goal = 500,
	},
	{ id = "fuser", text = "Fusion Master", color = rgb(190, 130, 255), stat = "fuse", goal = 50 },
	{ id = "brawler", text = "Brawler", color = rgb(255, 120, 80), stat = "bonk", goal = 100 },
	{
		id = "quester",
		text = "Quest Master",
		color = rgb(130, 210, 255),
		stat = "quest",
		goal = 100,
	},
	{
		id = "collector",
		text = "Collector",
		color = rgb(120, 240, 200),
		stat = "index",
		goal = math.max(1, math.floor(PetIndex.FREE_TOTAL / 2)),
	},
	{
		id = "mythic",
		text = "Mythic Hunter",
		color = rgb(170, 110, 255),
		stat = "mythic",
		goal = 1,
	},
	{ id = "rich", text = "Millionaire", color = rgb(120, 230, 160), stat = "earned", goal = 1e6 },
	{
		id = "billionaire",
		text = "Billionaire",
		color = rgb(255, 230, 120),
		stat = "earned",
		goal = 1e9,
	},
	{ id = "tycoon", text = "Tycoon", color = rgb(90, 200, 255), stat = "earned", goal = 1e11 },
	{ id = "reborn", text = "Reborn", color = rgb(255, 170, 90), stat = "rebirths", goal = 1 },
	{ id = "phoenix", text = "Phoenix", color = rgb(255, 110, 60), stat = "rebirths", goal = 5 },
	{
		id = "eternal",
		text = "Eternal",
		color = rgb(255, 150, 220),
		stat = "rebirths",
		goal = 16, -- le premier Rebirth qui demande le monde 20 est le 16e
		rainbow = true,
	},
	{
		id = "mimic10",
		text = "Mimic Slayer",
		color = rgb(190, 100, 245),
		stat = "mimic",
		goal = 10,
	},
	{
		id = "mimic50",
		text = "Mimic King",
		color = rgb(255, 200, 70),
		stat = "mimic",
		goal = 50,
		rainbow = true,
	},
	{ id = "supporter", text = "Supporter", color = rgb(120, 255, 140), pass = "starter" },
	{ id = "vip", text = "VIP", color = rgb(255, 205, 50), pass = "vipWorld" },
	{ id = "champion", text = "Champion", color = rgb(255, 90, 90), pass = "battlePass" },
	{ id = "admin", text = "Admin", color = rgb(255, 70, 70), admin = true },
} :: { TitleInfo })

Titles.DEFAULT = "newbie"

-- Compteurs gardés dans data.stats (les autres viennent d'ailleurs, voir statValue).
Titles.COUNTED = table.freeze({
	chest = true,
	hatch = true,
	fuse = true,
	bonk = true,
	quest = true,
	mythic = true,
	mimic = true,
} :: { [string]: boolean })

function Titles.get(id: string): TitleInfo?
	for _, title in Titles.List do
		if title.id == id then
			return title
		end
	end
	return nil
end

function Titles.statValue(progress: Progress, stat: string): number
	if stat == "index" then
		return PetIndex.count(progress.index)
	elseif stat == "earned" then
		return progress.totalEarned
	elseif stat == "rebirths" then
		return progress.rebirths
	end
	return progress.stats[stat] or 0
end

-- Le titre est-il gagné ? (le serveur l'ajoute alors à data.titles)
function Titles.earned(title: TitleInfo, progress: Progress): boolean
	if title.level then
		return progress.level >= title.level
	elseif title.stat and title.goal then
		return Titles.statValue(progress, title.stat) >= title.goal
	end
	return false -- titre de Game Pass ou d'admin : donné par TitleSystem
end

-- Le joueur a-t-il ce titre ? (niveau atteint, ou titre dans `owned`)
function Titles.has(title: TitleInfo, level: number, owned: { string }): boolean
	if title.level and level >= title.level then
		return true
	end
	return table.find(owned, title.id) ~= nil
end

local STAT_TEXT = {
	chest = "Open %s chests",
	hatch = "Hatch %s eggs",
	fuse = "Fuse pets %s times",
	bonk = "Bonk %s players in the worlds",
	quest = "Finish %s quests",
	index = "Discover %s pets",
	mythic = "Open a Mythic Chest",
	earned = "Earn %s coins",
	rebirths = "Do %s Rebirths",
	mimic = "Beat the Giant Mimic %s times",
}

-- Comment l'avoir, pour la fenêtre des titres. `passName` = nom du Game Pass (client).
function Titles.describe(title: TitleInfo, progress: Progress?, passName: string?): string
	if title.level then
		return `Reach level {title.level}`
	elseif title.stat and title.goal then
		local text = string.format(STAT_TEXT[title.stat] or "%s", Format.number(title.goal))
		if progress and title.goal > 1 then
			local value = math.min(Titles.statValue(progress, title.stat), title.goal)
			text ..= `  ({Format.number(value)}/{Format.number(title.goal)})`
		end
		return text
	elseif title.pass then
		return `Comes with the {passName or "game"} pass`
	elseif title.admin then
		return "Admins only"
	end
	return ""
end

return Titles
