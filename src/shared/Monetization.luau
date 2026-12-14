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
}

export type ProductInfo = {
	key: string,
	id: number,
	name: string,
	description: string,
	price: number,
	icon: string,
	randomItem: boolean, -- true = objet au hasard (règles spéciales de Roblox)
}

local Monetization = {}

Monetization.STUDIO_TEST = true

-- Game Pass : achetés une fois, gardés pour toujours. Dans l'ordre d'affichage.
Monetization.GamePasses = table.freeze({
	{
		key = "starter",
		id = 2122339054,
		name = "Starter pack",
		description = "Le pet exclusif Étoilou, 5 000 pièces et un boost x2 de 30 min",
		price = 149,
		icon = "gift",
	},
	{
		key = "coins2x",
		id = 2120407290,
		name = "Pièces x2",
		description = "Toutes les pièces gagnées sont doublées",
		price = 399,
		icon = "coins",
	},
	{
		key = "slots",
		id = 2121151071,
		name = "Places de pets +3",
		description = "Équipe 3 pets de plus en même temps",
		price = 349,
		icon = "slots",
	},
	{
		key = "fastCrack",
		id = 2121115255,
		name = "Crack rapide",
		description = "Le code des coffres se craque 2 fois plus vite",
		price = 249,
		icon = "chest",
	},
	{
		key = "carrier",
		id = 2121535024,
		name = "Porteur VIP",
		description = "Pas ralenti quand tu portes un coffre",
		price = 199,
		icon = "base",
	},
	{
		key = "offline",
		id = 2120353211,
		name = "Gains hors ligne",
		description = "Gagne la moitié de ton revenu pendant que tu es déconnecté (12 h max)",
		price = 299,
		icon = "offline",
	},
	{
		key = "vipWorld",
		id = 2121144935,
		name = "Monde VIP",
		description = "Accès au Jardin céleste, ses coffres et son œuf",
		price = 299,
		icon = "vip",
	},
} :: { PassInfo })

-- Developer Products : achetables plusieurs fois. Dans l'ordre d'affichage.
Monetization.Products = table.freeze({
	{
		key = "eggSmall",
		id = 3745601437,
		name = "Petit œuf Robux",
		description = "Un pet Rare ou mieux de ton meilleur œuf",
		price = 99,
		icon = "egg",
		randomItem = true,
	},
	{
		key = "eggBig",
		id = 3745601636,
		name = "Gros œuf Robux",
		description = "Un pet Épique ou Légendaire de ton meilleur œuf",
		price = 299,
		icon = "egg",
		randomItem = true,
	},
	{
		key = "coinsSmall",
		id = 3745601795,
		name = "Petit sac de pièces",
		description = "15 minutes de ton revenu (5 000 minimum)",
		price = 49,
		icon = "coins",
		randomItem = false,
	},
	{
		key = "coinsMedium",
		id = 3745601946,
		name = "Coffre de pièces",
		description = "1 heure de ton revenu (50 000 minimum)",
		price = 199,
		icon = "coins",
		randomItem = false,
	},
	{
		key = "coinsLarge",
		id = 3745602112,
		name = "Trésor de pièces",
		description = "4 heures de ton revenu (300 000 minimum)",
		price = 499,
		icon = "coins",
		randomItem = false,
	},
	{
		key = "legendaryChest",
		id = 3745602212,
		name = "Coffre légendaire",
		description = "Livré à ta base, prêt à craquer",
		price = 199,
		icon = "chest",
		randomItem = false,
	},
	{
		key = "boost",
		id = 3745602292,
		name = "Boost x2 (30 min)",
		description = "Pièces doublées pendant 30 minutes",
		price = 99,
		icon = "boost",
		randomItem = false,
	},
} :: { ProductInfo })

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
	end
	return nil
end

-- Montants des paquets de pièces : ils grandissent avec le revenu du joueur.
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
