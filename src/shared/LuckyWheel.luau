--!strict
-- La roue Robux (Lucky Wheel), liste de Nephos du 15/12 : « Spin avec robux et récompense
-- bien rare ». 8 cases, chacune avec sa chance. Roblox demande d'afficher ces chances avant
-- l'achat (c'est un achat au hasard), et la roue est cachée dans les pays qui l'interdisent.
--
-- Le serveur tire la case et donne le gain (SpinSystem). Le client fait tourner la roue
-- jusqu'à cette case (UIController).

export type Segment = {
	id: string,
	name: string, -- nom affiché (en anglais)
	detail: string, -- explication affichée avec les chances
	icon: string, -- nom de l'icône (Icons.luau)
	color: Color3,
	weight: number, -- chance en % (le total fait 100)
}

local LuckyWheel = {}

LuckyWheel.SPIN_TIME = 4.5 -- durée de l'animation (secondes)
LuckyWheel.COINS_MINUTES = 30 -- "Coin Bag" : 30 min du revenu des coffres
LuckyWheel.COINS_MIN = 10000
LuckyWheel.BIG_COINS_HOURS = 3 -- "Coin Treasure" : 3 h du revenu des coffres
LuckyWheel.BIG_COINS_MIN = 100000
LuckyWheel.LUCKY_PET = "chatchance" -- Lucky Cat, pet exclusif de la roue
LuckyWheel.JACKPOT_PET = "dragonjackpot" -- Jackpot Dragon, pet secret de la roue

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Dans l'ordre autour de la roue (sens des aiguilles d'une montre, la 1re case en haut).
-- Les cases rares sont entre les cases faciles, pour le suspense.
LuckyWheel.Segments = table.freeze({
	{
		id = "coins",
		name = "Coin Bag",
		detail = "30 min of your chest income",
		icon = "coinBag",
		color = rgb(255, 205, 60),
		weight = 32,
	},
	{
		id = "luckyCat",
		name = "Lucky Cat",
		detail = "Exclusive pet, only on this wheel",
		icon = "superLuck",
		color = rgb(40, 220, 180),
		weight = 5.5,
	},
	{
		id = "boost",
		name = "Boost x2",
		detail = "Double coins for 30 minutes",
		icon = "boost",
		color = rgb(255, 140, 40),
		weight = 22,
	},
	{
		id = "jackpot",
		name = "Jackpot Dragon",
		detail = "Secret pet, only on this wheel",
		icon = "ultraLuck",
		color = rgb(255, 60, 200),
		weight = 0.5,
	},
	{
		id = "bigCoins",
		name = "Coin Treasure",
		detail = "3 hours of your chest income",
		icon = "gem",
		color = rgb(80, 190, 255),
		weight = 16,
	},
	{
		id = "pass",
		name = "Game Pass",
		detail = "A random Game Pass you don't have yet",
		icon = "ticket",
		color = rgb(90, 210, 100),
		weight = 2,
	},
	{
		id = "chest",
		name = "Legendary Chest",
		detail = "Delivered to your workbench",
		icon = "chest",
		color = rgb(240, 100, 70),
		weight = 12,
	},
	{
		id = "egg",
		name = "Robux Egg Pet",
		detail = "A pet from the Big Robux Egg",
		icon = "egg",
		color = rgb(170, 110, 255),
		weight = 10,
	},
} :: { Segment })

-- Tire une case au hasard selon les chances. Renvoie son numéro (1 à 8).
function LuckyWheel.roll(random: Random): number
	local total = 0
	for _, segment in LuckyWheel.Segments do
		total += segment.weight
	end
	local pick = random:NextNumber() * total
	for index, segment in LuckyWheel.Segments do
		pick -= segment.weight
		if pick <= 0 then
			return index
		end
	end
	return 1
end

-- Chance d'une case en texte, en « 1 sur n » ("1/3", "1/200"). Les poids font 100 au total.
function LuckyWheel.percent(segment: Segment): string
	local n = 100 / segment.weight
	if n < 10 then
		local text = string.format("%.1f", math.floor(n * 10 + 0.5) / 10)
		text = string.gsub(text, "%.0$", "")
		return `1/{text}`
	end
	return `1/{math.floor(n + 0.5)}`
end

return table.freeze(LuckyWheel)
