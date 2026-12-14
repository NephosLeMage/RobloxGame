--!strict
-- Toutes les données d'équilibrage du jeu : pets, coffres, zones, améliorations, prix.
-- C'est LE fichier à modifier pour changer les chiffres du jeu.
-- Visible par les joueurs : c'est normal, ils voient déjà ces infos dans l'interface.

export type RarityInfo = {
	order: number,
	color: Color3,
}

export type PetInfo = {
	name: string,
	rarity: string,
	income: number, -- pièces par seconde quand le pet est équipé
	color: Color3,
	price: number?, -- prix en boutique (nil = introuvable en boutique, seulement dans les coffres)
}

export type ChestDrop = {
	pet: string,
	weight: number, -- plus le poids est grand, plus le pet tombe souvent
}

export type ChestInfo = {
	id: string,
	name: string,
	color: Color3,
	crackTime: number, -- secondes pour craquer le code à la base
	coinsMin: number,
	coinsMax: number,
	itemChance: number, -- chance (0 à 1) d'obtenir un pet au lieu des pièces
	drops: { ChestDrop },
}

export type ZoneInfo = {
	id: string,
	name: string,
	minDistance: number, -- distance au centre (en studs) où commence la zone
	maxDistance: number,
	chest: string, -- type de coffre qui apparaît dans cette zone
	chestCount: number, -- nombre de coffres présents en même temps
}

export type UpgradeInfo = {
	id: string,
	name: string,
	description: string,
	maxLevel: number,
	basePrice: number,
	priceGrowth: number, -- le prix est multiplié par ce nombre à chaque niveau
}

local GameData = {}

-- Pièces au tout premier lancement (de quoi acheter un premier pet).
GameData.STARTING_COINS = 100
-- Nombre de pets équipés au départ (l'amélioration "Place de pet" en ajoute).
GameData.BASE_EQUIPPED = 3
-- Taille maximum de l'inventaire de pets.
GameData.MAX_INVENTORY = 50
-- Un pet vendu rapporte son revenu par seconde multiplié par ce nombre.
GameData.SELL_MULTIPLIER = 20
-- Vitesse de marche normale d'un personnage Roblox.
GameData.BASE_WALK_SPEED = 16

GameData.Rarities = table.freeze({
	["Commun"] = { order = 1, color = Color3.fromRGB(190, 190, 190) },
	["Rare"] = { order = 2, color = Color3.fromRGB(70, 150, 255) },
	["Épique"] = { order = 3, color = Color3.fromRGB(170, 80, 255) },
	["Légendaire"] = { order = 4, color = Color3.fromRGB(255, 185, 40) },
} :: { [string]: RarityInfo })

GameData.Pets = table.freeze({
	-- En boutique
	gloupi = {
		name = "Gloupi",
		rarity = "Commun",
		income = 1,
		price = 100,
		color = Color3.fromRGB(90, 200, 255),
	},
	brindille = {
		name = "Brindille",
		rarity = "Commun",
		income = 3,
		price = 400,
		color = Color3.fromRGB(120, 180, 80),
	},
	pompon = {
		name = "Pompon",
		rarity = "Rare",
		income = 12,
		price = 2000,
		color = Color3.fromRGB(255, 170, 200),
	},
	etincelle = {
		name = "Étincelle",
		rarity = "Rare",
		income = 40,
		price = 8000,
		color = Color3.fromRGB(255, 230, 90),
	},
	mousseline = {
		name = "Mousseline",
		rarity = "Épique",
		income = 160,
		price = 40000,
		color = Color3.fromRGB(200, 160, 255),
	},
	cristallo = {
		name = "Cristallo",
		rarity = "Épique",
		income = 700,
		price = 200000,
		color = Color3.fromRGB(120, 255, 230),
	},
	-- Seulement dans les coffres
	feuillu = {
		name = "Feuillu",
		rarity = "Rare",
		income = 20,
		color = Color3.fromRGB(60, 140, 60),
	},
	rouillon = {
		name = "Rouillon",
		rarity = "Rare",
		income = 60,
		color = Color3.fromRGB(170, 90, 50),
	},
	volcanou = {
		name = "Volcanou",
		rarity = "Épique",
		income = 300,
		color = Color3.fromRGB(255, 90, 50),
	},
	astralis = {
		name = "Astralis",
		rarity = "Légendaire",
		income = 2000,
		color = Color3.fromRGB(80, 60, 200),
	},
	solaria = {
		name = "Solaria",
		rarity = "Légendaire",
		income = 3000,
		color = Color3.fromRGB(255, 200, 60),
	},
} :: { [string]: PetInfo })

-- Ordre d'affichage dans la boutique.
GameData.SHOP_ORDER =
	table.freeze({ "gloupi", "brindille", "pompon", "etincelle", "mousseline", "cristallo" })

GameData.Chests = table.freeze({
	bois = {
		id = "bois",
		name = "Coffre en bois",
		color = Color3.fromRGB(150, 100, 60),
		crackTime = 10,
		coinsMin = 150,
		coinsMax = 400,
		itemChance = 0.15,
		drops = { { pet = "feuillu", weight = 1 } },
	},
	fer = {
		id = "fer",
		name = "Coffre en fer",
		color = Color3.fromRGB(150, 160, 175),
		crackTime = 30,
		coinsMin = 1500,
		coinsMax = 4000,
		itemChance = 0.15,
		drops = { { pet = "feuillu", weight = 60 }, { pet = "rouillon", weight = 40 } },
	},
	["or"] = {
		id = "or",
		name = "Coffre en or",
		color = Color3.fromRGB(240, 190, 50),
		crackTime = 60,
		coinsMin = 15000,
		coinsMax = 40000,
		itemChance = 0.15,
		drops = { { pet = "rouillon", weight = 50 }, { pet = "volcanou", weight = 50 } },
	},
	cristal = {
		id = "cristal",
		name = "Coffre de cristal",
		color = Color3.fromRGB(140, 220, 255),
		crackTime = 120,
		coinsMin = 150000,
		coinsMax = 400000,
		itemChance = 0.12,
		drops = {
			{ pet = "volcanou", weight = 60 },
			{ pet = "astralis", weight = 30 },
			{ pet = "solaria", weight = 10 },
		},
	},
} :: { [string]: ChestInfo })

-- Les zones du monde, du centre vers l'extérieur. Plus c'est loin, meilleur est le coffre.
GameData.Zones = table.freeze({
	{
		id = "prairie",
		name = "Prairie",
		minDistance = 0,
		maxDistance = 300,
		chest = "bois",
		chestCount = 12,
	},
	{
		id = "foret",
		name = "Forêt",
		minDistance = 300,
		maxDistance = 600,
		chest = "fer",
		chestCount = 14,
	},
	{
		id = "desert",
		name = "Désert",
		minDistance = 600,
		maxDistance = 900,
		chest = "or",
		chestCount = 14,
	},
	{
		id = "neige",
		name = "Montagnes enneigées",
		minDistance = 900,
		maxDistance = 1200,
		chest = "cristal",
		chestCount = 10,
	},
} :: { ZoneInfo })

-- Distance "carrée" au centre : le monde est fait de carrés emboîtés.
function GameData.distanceFromCenter(position: Vector3): number
	return math.max(math.abs(position.X), math.abs(position.Z))
end

function GameData.getZoneAt(position: Vector3): ZoneInfo?
	local distance = GameData.distanceFromCenter(position)
	for _, zone in GameData.Zones do
		if distance >= zone.minDistance and distance < zone.maxDistance then
			return zone
		end
	end
	return nil
end

GameData.Upgrades = table.freeze({
	{
		id = "crack",
		name = "Craquage rapide",
		description = "-10 % de temps pour craquer un coffre",
		maxLevel = 5,
		basePrice = 500,
		priceGrowth = 3,
	},
	{
		id = "speed",
		name = "Bottes de course",
		description = "+3 de vitesse de marche",
		maxLevel = 5,
		basePrice = 300,
		priceGrowth = 2.5,
	},
	{
		id = "slots",
		name = "Place de pet",
		description = "+1 pet équipé en même temps",
		maxLevel = 3,
		basePrice = 2000,
		priceGrowth = 8,
	},
	{
		id = "treasure",
		name = "Trésor brillant",
		description = "+25 % de pièces dans les coffres",
		maxLevel = 5,
		basePrice = 1000,
		priceGrowth = 3,
	},
} :: { UpgradeInfo })

function GameData.getUpgrade(upgradeId: string): UpgradeInfo?
	for _, upgrade in GameData.Upgrades do
		if upgrade.id == upgradeId then
			return upgrade
		end
	end
	return nil
end

-- Prix pour passer au niveau suivant (level = niveau actuel).
function GameData.getUpgradePrice(upgrade: UpgradeInfo, level: number): number
	return math.floor(upgrade.basePrice * upgrade.priceGrowth ^ level)
end

-- Effets des améliorations, à partir du niveau.
function GameData.getCrackTime(chest: ChestInfo, crackLevel: number): number
	return math.ceil(chest.crackTime * (1 - 0.1 * crackLevel))
end

function GameData.getWalkSpeed(speedLevel: number): number
	return GameData.BASE_WALK_SPEED + 3 * speedLevel
end

function GameData.getMaxEquipped(slotsLevel: number): number
	return GameData.BASE_EQUIPPED + slotsLevel
end

function GameData.getCoinMultiplier(treasureLevel: number): number
	return 1 + 0.25 * treasureLevel
end

-- Prix de revente d'un pet.
function GameData.getSellPrice(petId: string): number
	local info = GameData.Pets[petId]
	return if info then info.income * GameData.SELL_MULTIPLIER else 0
end

return GameData
