--!strict
-- Les achats en Robux (liste décidée avec Nephos, prix conseillés).
--
-- Les IDs viennent du Creator Dashboard (create.roblox.com > ton jeu > Monetization) :
-- crée chaque Game Pass / Developer Product, copie son numéro, et remplace le 0 ici.
-- Tant qu'un ID vaut 0, l'article affiche « Bientôt » dans le vrai jeu.
-- Tous les IDs sont remplis (jeu publié le 14/12/2026). Dans Studio, Roblox fait des
-- « achats de test » : rien n'est payé. STUDIO_TEST ne sert plus que pour un ID à 0.

export type PassInfo = {
	key: string,
	id: number,
	name: string,
	description: string,
	price: number, -- prix conseillé (le vrai prix se règle sur le Creator Dashboard)
	icon: string, -- nom de l'icône (voir Icons.luau)
	pet: string?, -- pet donné par le pass : montré en 3D à la place de l'icône
}

export type ProductInfo = {
	key: string,
	id: number,
	name: string,
	description: string,
	price: number,
	icon: string,
	randomItem: boolean, -- true = objet au hasard (règles spéciales de Roblox)
	-- Anciens numéros du même article (plus en vente) : un achat en attente sur l'un d'eux
	-- donne quand même l'objet.
	oldIds: { number }?,
}

local Monetization = {}

Monetization.STUDIO_TEST = true

-- Game Pass : achetés une fois, gardés pour toujours. Dans l'ordre d'affichage.
Monetization.GamePasses = table.freeze({
	{
		key = "starter",
		id = 2122339054,
		name = "Starter pack",
		description = "The exclusive pet Starry, 5,000 coins and a 30 min x2 boost",
		price = 299,
		icon = "gift",
		pet = "etoilou",
	},
	{
		key = "coins2x",
		id = 2120407290,
		name = "Coins x2",
		description = "All coins you earn are doubled",
		price = 799,
		icon = "coins",
	},
	{
		key = "slots",
		id = 2121151071,
		name = "Pet Slots +3",
		description = "Equip 3 more pets at once",
		price = 599,
		icon = "slots",
	},
	{
		key = "fastCrack",
		id = 2121115255,
		name = "Fast Crack",
		description = "Chest codes crack 2x faster",
		price = 479,
		icon = "chest",
	},
	{
		key = "carrier",
		id = 2121535024,
		name = "VIP Carrier",
		description = "No slowdown while carrying a chest",
		price = 419,
		icon = "base",
	},
	{
		key = "offline",
		id = 2120353211,
		name = "Offline Earnings",
		description = "Your chests keep earning for 24h while you're away (6h without)",
		price = 539,
		icon = "offline",
	},
	{
		key = "superOffline",
		id = 2123840339, -- créé le 15/12 (899 R$, choisi par Nephos)
		name = "Super Offline",
		description = "Your chests keep earning for 72h while you're away",
		price = 899,
		icon = "offline",
	},
	{
		key = "vipWorld",
		id = 2121144935,
		name = "VIP World",
		description = "Access to the Sky Garden, its chests and its egg",
		price = 599,
		icon = "vip",
	},
	{
		key = "tripleHatch",
		id = 2120431973,
		name = "Triple Hatch",
		description = "Open 3 eggs at once",
		price = 350, -- choisi par Nephos le 15/12 (au lieu de 479)
		icon = "egg",
	},
	{
		key = "tenHatch",
		id = 2121902005,
		name = "Ten Hatch",
		description = "Open 10 eggs at once",
		price = 999,
		icon = "egg",
	},
	{
		key = "autoHatch",
		id = 2121631726,
		name = "Auto Hatch",
		description = "Eggs keep hatching by themselves while you stand next to them",
		price = 359,
		icon = "egg",
	},
	{
		-- Récompenses Premium du battle pass (15/12, 499 R$ choisi par Nephos). Créé sur le
		-- Dashboard le 16/12. Vendu dans la fenêtre du battle pass (pas de plaque en ville).
		key = "battlePass",
		id = 2123637278,
		name = "Premium Pass",
		description = "Unlock the Premium rewards of the Battle Pass (Royal Lion at tier 30)",
		price = 499,
		icon = "crown",
	},
} :: { PassInfo })

-- Developer Products : achetables plusieurs fois. Dans l'ordre d'affichage.
Monetization.Products = table.freeze({
	{
		key = "eggSmall",
		id = 3745601437,
		name = "Small Robux Egg",
		description = "A Dominus pet! Rarest: Golden Dominus",
		price = 119,
		icon = "egg",
		randomItem = true,
	},
	{
		key = "eggBig",
		id = 3745601636,
		name = "Big Robux Egg",
		description = "The best pets in the game! Rarest: Robux Dominus",
		price = 359,
		icon = "egg",
		randomItem = true,
	},
	{
		key = "coinsSmall",
		id = 3745601795,
		name = "Small Coin Bag",
		description = "15 minutes of chest income (5,000 minimum)",
		price = 59,
		icon = "coins",
		randomItem = false,
	},
	{
		key = "coinsMedium",
		id = 3745601946,
		name = "Coin Chest",
		description = "1 hour of chest income (50,000 minimum)",
		price = 239,
		icon = "coins",
		randomItem = false,
	},
	{
		key = "coinsLarge",
		id = 3745602112,
		name = "Coin Treasure",
		description = "4 hours of chest income (300,000 minimum)",
		price = 599,
		icon = "coins",
		randomItem = false,
	},
	{
		key = "legendaryChest",
		id = 3745602212,
		name = "Legendary Chest",
		description = "Delivered to your base, ready to crack",
		price = 239,
		icon = "chest",
		randomItem = false,
	},
	{
		key = "boost",
		id = 3745602292,
		name = "Boost x2 (30 min)",
		description = "Double coins for 30 minutes",
		price = 119,
		icon = "boost",
		randomItem = false,
	},
	{
		key = "skinGold",
		id = 3745975167,
		name = "Golden Palace skin",
		description = "A shiny marble and gold house skin (forever)",
		price = 179,
		icon = "base",
		randomItem = false,
	},
	{
		key = "skinNeon",
		id = 3745975267,
		name = "Neon Vegas skin",
		description = "A dark house with glowing neon roof (forever)",
		price = 299,
		icon = "base",
		randomItem = false,
	},
	{
		key = "skinInferno",
		id = 3746023961,
		name = "Devil Jackpot skin",
		description = "A blazing purple and red casino with flames on the roof (forever)",
		price = 500,
		icon = "base",
		randomItem = false,
		oldIds = { 3746004122 }, -- ancien article « Inferno Casino skin », plus en vente
	},
	-- Traînées cosmétiques en Robux (20/12, voir shared/Trails.luau). Tant que l'ID vaut 0,
	-- le bouton affiche « Coming soon! ».
	{
		key = "trailRainbow",
		id = 0, -- à créer sur le Creator Dashboard (Developer Product, 49 Robux)
		name = "Rainbow trail",
		description = "A rainbow trail behind you (forever)",
		price = 49,
		icon = "star",
		randomItem = false,
	},
	{
		key = "trailFlame",
		id = 0, -- à créer sur le Creator Dashboard (Developer Product, 99 Robux)
		name = "Blazing Flame trail",
		description = "A glowing fire trail behind you (forever)",
		price = 99,
		icon = "star",
		randomItem = false,
	},
	{
		key = "trailGalaxy",
		id = 0, -- à créer sur le Creator Dashboard (Developer Product, 149 Robux)
		name = "Galaxy Dust trail",
		description = "A sparkly purple space trail (forever)",
		price = 149,
		icon = "star",
		randomItem = false,
	},
	{
		key = "trailNeon",
		id = 0, -- à créer sur le Creator Dashboard (Developer Product, 199 Robux)
		name = "Neon Pulse trail",
		description = "A bright neon cyan and pink trail (forever)",
		price = 199,
		icon = "star",
		randomItem = false,
	},
	{
		key = "trailCandy",
		id = 0, -- à créer sur le Creator Dashboard (Developer Product, 249 Robux)
		name = "Candy Swirl trail",
		description = "A pink and white candy trail (forever)",
		price = 249,
		icon = "star",
		randomItem = false,
	},
	-- Roue Robux (prix choisis par Nephos le 15/12). Objet au hasard : chances affichées,
	-- cachée dans les pays qui l'interdisent.
	-- Packs (demande de Nephos du 21/12 : « des packs avec des avantages ») : plusieurs
	-- choses d'un coup, moins cher qu'à l'unité. Contenu : Monetization.Packs plus bas.
	{
		key = "packAdventurer",
		id = 0, -- à créer sur le Creator Dashboard (Developer Product, 149 Robux)
		name = "Adventurer Pack",
		description = "1h of chest income + 1 Legendary Chest + Boost x2 (30 min)",
		price = 149,
		icon = "gift",
		randomItem = false,
	},
	{
		key = "packTreasure",
		id = 0, -- à créer sur le Creator Dashboard (Developer Product, 399 Robux)
		name = "Treasure Pack",
		description = "4h of chest income + 3 Legendary Chests + Boost x2 (1h)",
		price = 399,
		icon = "chest",
		randomItem = false,
	},
	{
		key = "packMega",
		id = 0, -- à créer sur le Creator Dashboard (Developer Product, 999 Robux)
		name = "Mega Pack",
		description = "12h of chest income + 6 Legendary Chests + Boost x2 (3h) + Rainbow trail",
		price = 999,
		icon = "crown",
		randomItem = false,
	},
	{
		key = "spin1",
		id = 3746176137,
		name = "Lucky Spin",
		description = "Spin the Lucky Wheel once",
		price = 99,
		icon = "wheel",
		randomItem = true,
	},
	{
		key = "spin5",
		id = 3746176198,
		name = "Lucky Spin x5",
		description = "Spin the Lucky Wheel 5 times (1 free)",
		price = 399,
		icon = "wheel",
		randomItem = true,
	},
	-- Dons (classement des donateurs) : ils ne donnent rien, à part un grand merci.
	{
		key = "donate10",
		id = 3746176239,
		name = "Donation 10",
		description = "Support the game. Thank you!",
		price = 10,
		icon = "gift",
		randomItem = false,
	},
	{
		key = "donate50",
		id = 3746176288,
		name = "Donation 50",
		description = "Support the game. Thank you!",
		price = 50,
		icon = "gift",
		randomItem = false,
	},
	{
		key = "donate100",
		id = 3746176347,
		name = "Donation 100",
		description = "Support the game. Thank you!",
		price = 100,
		icon = "gift",
		randomItem = false,
	},
	{
		key = "donate500",
		id = 3746176398,
		name = "Donation 500",
		description = "Support the game. Thank you!",
		price = 500,
		icon = "gift",
		randomItem = false,
	},
	{
		key = "donate1000",
		id = 3746176479,
		name = "Donation 1000",
		description = "Support the game. Thank you!",
		price = 1000,
		icon = "gift",
		randomItem = false,
	},
} :: { ProductInfo })

-- Quelle famille d'article : "skin", "spin", "donate", "trail" ou "" (affichés dans des parties
-- différentes de la boutique).
function Monetization.kindOf(key: string): string
	for _, prefix in { "skin", "spin", "donate", "trail", "pack" } do
		if string.sub(key, 1, #prefix) == prefix then
			return prefix
		end
	end
	return ""
end

function Monetization.getPass(key: string): PassInfo?
	for _, pass in Monetization.GamePasses do
		if pass.key == key then
			return pass
		end
	end
	return nil
end

function Monetization.getProduct(key: string): ProductInfo?
	for _, product in Monetization.Products do
		if product.key == key then
			return product
		end
	end
	return nil
end

function Monetization.getProductById(id: number): ProductInfo?
	for _, product in Monetization.Products do
		if product.id ~= 0 and product.id == id then
			return product
		end
		if product.oldIds and table.find(product.oldIds, id) then
			return product
		end
	end
	return nil
end

-- Montants des paquets de pièces : ils grandissent avec le revenu du joueur (ses coffres qui
-- craquent, ou au moins un coffre de son meilleur monde).
-- Contenu des packs : heures de revenu des coffres, coffres Légendaires, boosts x2 de
-- 30 min, traînée offerte. save = économie affichée (« SAVE 70% »).
export type PackInfo = {
	hours: number,
	minimum: number,
	chests: number,
	boosts: number,
	trail: string?,
	save: number,
}
Monetization.Packs = table.freeze({
	packAdventurer = { hours = 1, minimum = 50000, chests = 1, boosts = 1, save = 70 },
	packTreasure = { hours = 4, minimum = 300000, chests = 3, boosts = 2, save = 75 },
	packMega = {
		hours = 12,
		minimum = 1000000,
		chests = 6,
		boosts = 6,
		trail = "rainbow",
		save = 80,
	},
} :: { [string]: PackInfo })

function Monetization.getCoinPackAmount(key: string, incomePerSecond: number): number
	if key == "coinsSmall" then
		return math.floor(math.max(5000, incomePerSecond * 15 * 60))
	elseif key == "coinsMedium" then
		return math.floor(math.max(50000, incomePerSecond * 3600))
	elseif key == "coinsLarge" then
		return math.floor(math.max(300000, incomePerSecond * 4 * 3600))
	end
	return 0
end

return table.freeze(Monetization)
