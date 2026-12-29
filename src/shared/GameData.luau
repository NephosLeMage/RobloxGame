--!strict
-- Toutes les données d'équilibrage du jeu : mondes, zones, coffres, œufs, pets, améliorations.
-- C'est LE fichier à modifier pour changer les chiffres du jeu.
-- Visible par les joueurs : c'est normal, ils voient déjà ces infos (chances des œufs, prix...).

export type RarityInfo = {
	order: number,
	color: Color3,
}

export type PetInfo = {
	name: string,
	rarity: string,
	-- Chance (en %) donnée quand le pet est équipé : de meilleurs loots dans les coffres
	-- (pets exclusifs plus souvent). Les pets ne rapportent plus de pièces (liste du 15/12).
	luck: number,
	value: number, -- prix de revente (pièces)
	color: Color3,
	exclusive: boolean?, -- pet qu'on ne trouve que dans les coffres (jamais dans un œuf)
}

export type Drop = {
	pet: string,
	weight: number, -- plus le poids est grand, plus le pet tombe souvent
}

-- Un coffre posé sur un établi rapporte des pièces chaque seconde PENDANT qu'il craque
-- (de quelques minutes au monde 1 à plusieurs heures au bout de la route). À l'ouverture :
-- un bonus de pièces, et peut-être un pet exclusif (plus souvent avec la chance des pets).
export type ChestInfo = {
	id: string,
	name: string,
	color: Color3,
	crackTime: number, -- secondes pour craquer le code à la base
	income: number, -- pièces par seconde pendant le craquage
	-- Bonus de pièces à l'ouverture : environ bonusShare x ce que le coffre a rapporté pendant
	-- tout son craquage (0,3 = 30 % de plus).
	bonusShare: number,
	petChance: number, -- chance de base (0 à 1) d'un pet à l'ouverture (voir getPetChance)
	drops: { Drop }, -- pets du coffre (surtout des pets exclusifs)
	-- Suit le meilleur monde ouvert du joueur : revenu et chance d'un pet = dynamic x ceux du
	-- coffre de ce monde (coffre légendaire Robux : x2 ; coffre du Jardin VIP : x1,5). Ses
	-- pets = ceux du coffre de ce monde, plus les siens (drops).
	dynamic: number?,
	-- Taille du coffre (1 = normale) : plus il est rare, plus il est gros.
	scale: number?,
	deco: string?, -- décoration qu'on peut trouver dedans (clé dans GameData.Decos)
	-- Coffre Mythique (rare, apparaît sur un monde au hasard) : niveau du joueur pour le
	-- ramasser et le craquer, et forme du modèle 3D (sinon : celle de son id).
	minLevel: number?,
	world: number?, -- numéro du monde où il apparaît (coffres Mythiques)
	shape: string?,
	-- Coffre réservé aux admins (coffre Blunder, demande du 20/12) : seul un admin peut le
	-- ramasser, le porter ou le poser sur un établi.
	adminOnly: boolean?,
}

export type EggInfo = {
	id: string,
	name: string,
	world: string,
	price: number,
	color: Color3,
	drops: { Drop },
	position: Vector3?, -- endroit précis (sinon : à l'entrée du monde)
	hidden: boolean?, -- œuf secret (jamais choisi comme "meilleur œuf")
	-- Œuf qui suit la progression du joueur (voir GameData.resolveEgg) : "vip" = œuf du
	-- Jardin VIP, "small" / "big" = œufs Robux (product = clé dans Monetization).
	dynamic: string?,
	product: string?,
	scale: number?, -- taille de l'œuf et de son socle (1 = normale ; gros œuf admin : 1,7)
}

export type ZoneInfo = {
	id: string,
	name: string,
	minDistance: number, -- distance au centre du monde (en studs) où commence la zone
	maxDistance: number,
	chest: string, -- type de coffre qui apparaît dans cette zone
	chestCount: number, -- nombre de coffres présents en même temps
	groundColor: Color3,
}

export type WorldInfo = {
	id: string,
	name: string,
	index: number, -- 0 = ville des bases, 1 à 20 = mondes de la route, -1 = zone VIP
	origin: Vector3, -- centre du monde
	half: number, -- le monde va de -half à +half autour du centre, le long de la route (Z)
	-- Demi-largeur (X, de chaque côté de la route). Demande de Nephos du 20/12 : « les mondes
	-- doivent être moins larges ». Les mondes de la route font 250 de large et 300 de long.
	halfWidth: number,
	unlockPrice: number, -- pièces pour ouvrir la barrière (0 = ouverte d'office)
	vip: boolean, -- true = réservé au Game Pass VIP
	portalColor: Color3,
	zones: { ZoneInfo },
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

-- Pièces au tout premier lancement : exactement le prix du premier œuf (eggPrice(1)), parce que
-- le premier objectif est de l'ouvrir. (C'était resté à 100 quand l'œuf est passé à 150.)
GameData.STARTING_COINS = 150
-- Nombre de pets équipés au départ (l'amélioration "Pet Slot" en ajoute).
GameData.BASE_EQUIPPED = 3
-- Taille de l'inventaire de pets au départ (l'amélioration "Bigger Bag" l'agrandit, voir
-- getMaxInventory).
GameData.BASE_INVENTORY = 60
GameData.BAG_PER_LEVEL = 10
-- Valeur de revente d'un pet Commun : (prix de son œuf / 120) multiplié par ce nombre.
GameData.SELL_MULTIPLIER = 20
-- Vitesse de marche normale d'un personnage Roblox.
GameData.BASE_WALK_SPEED = 16

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

GameData.Rarities = table.freeze({
	["Levy"] = { order = 0, color = rgb(170, 120, 80) }, -- en dessous de Commun (pet troll)
	["Common"] = { order = 1, color = rgb(200, 200, 200) },
	["Rare"] = { order = 2, color = rgb(80, 160, 255) },
	["Epic"] = { order = 3, color = rgb(180, 90, 255) },
	["Legendary"] = { order = 4, color = rgb(255, 190, 40) },
	["Exclusive"] = { order = 4, color = rgb(40, 230, 190) }, -- seulement dans les coffres
	["Secret"] = { order = 5, color = rgb(255, 60, 200) }, -- très très rare
	-- Les meilleurs pets du jeu (16/12) : seulement dans les coffres Mythiques.
	["Celestial"] = { order = 6, color = rgb(70, 215, 255) },
	-- Pets des œufs Robux (21/12) : les plus forts du jeu, tous des Dominus.
	["Dominus"] = { order = 7, color = rgb(255, 70, 70) },
} :: { [string]: RarityInfo })

------------------------------------------------------------------------
-- Les 20 mondes de la route
------------------------------------------------------------------------
-- Toutes les bases sont au milieu (la Ville des bases). Une longue route part de la ville :
-- les 20 mondes sont à la suite, chacun derrière une barrière à débloquer avec des pièces.
-- Plus le monde est loin, plus ses coffres rapportent... mais plus le retour à pied est long !
-- Chaque monde a 3 pets (dans son œuf) et son type de coffre.
-- Les prix et les revenus sont calculés à partir du numéro du monde (voir plus bas).

type PetTheme = { id: string, name: string, color: Color3 }
type WorldTheme = {
	id: string,
	name: string,
	ground: Color3,
	accent: Color3, -- couleur de la barrière, de l'œuf...
	chestName: string,
	chestColor: Color3,
	legendary: boolean?, -- le 3e pet est Légendaire au lieu d'Épique
	secret: PetTheme?, -- un 4e pet Secret, très rare (mondes 5, 10, 15 et 20)
	pets: { PetTheme },
	specials: { SpecialPet }?, -- pets spéciaux en plus (Légendaire ou Secret)
}
type SpecialPet = { pet: PetTheme, rarity: string }

-- Raccourci pour un pet spécial : Légendaire (poids 1) ou Secret (poids 0.2).
local function special(id: string, name: string, color: Color3, rarity: string): SpecialPet
	return { pet = { id = id, name = name, color = color }, rarity = rarity }
end

local function p(id: string, name: string, color: Color3): PetTheme
	return { id = id, name = name, color = color }
end

local THEMES: { WorldTheme } = {
	{
		id = "prairie",
		name = "Meadow",
		ground = rgb(125, 215, 95),
		accent = rgb(120, 220, 120),
		chestName = "Wooden Chest",
		chestColor = rgb(170, 115, 65),
		pets = {
			p("gloupi", "Gloopy", rgb(90, 200, 255)),
			p("brindille", "Twiggy", rgb(140, 200, 90)),
			p("pompon", "Pompom", rgb(255, 170, 200)),
		},
	},
	{
		id = "foret",
		name = "Forest",
		ground = rgb(80, 175, 80),
		accent = rgb(60, 160, 70),
		chestName = "Mossy Chest",
		chestColor = rgb(90, 150, 70),
		specials = { special("toutou", "Top Dog", rgb(200, 120, 50), "Legendary") },
		pets = {
			p("feuillu", "Leafy", rgb(70, 150, 70)),
			p("noisette", "Hazel", rgb(190, 130, 70)),
			p("hibou", "Hootsy", rgb(160, 120, 90)),
		},
	},
	{
		id = "plage",
		name = "Beach",
		ground = rgb(236, 212, 148),
		accent = rgb(80, 200, 230),
		chestName = "Coral Chest",
		chestColor = rgb(255, 130, 110),
		pets = {
			p("crabou", "Crabby", rgb(240, 90, 70)),
			p("coquillou", "Shelly", rgb(255, 200, 210)),
			p("dauphy", "Dolphy", rgb(90, 170, 240)),
		},
	},
	{
		id = "desert",
		name = "Desert",
		ground = rgb(232, 196, 122),
		accent = rgb(240, 180, 70),
		chestName = "Golden Chest",
		chestColor = rgb(255, 200, 50),
		specials = { special("retrotele", "Retro TV", rgb(120, 110, 150), "Legendary") },
		pets = {
			p("scarabee", "Scarab", rgb(60, 180, 170)),
			p("cactou", "Cactoo", rgb(110, 190, 80)),
			p("mirage", "Mirage", rgb(255, 210, 140)),
		},
	},
	{
		id = "canyon",
		name = "Red Canyon",
		ground = rgb(215, 120, 80),
		accent = rgb(230, 110, 60),
		chestName = "Stone Chest",
		chestColor = rgb(170, 110, 90),
		legendary = true,
		secret = p("roicanyon", "Canyon King", rgb(200, 60, 30)),
		pets = {
			p("rocaille", "Rocky", rgb(150, 120, 110)),
			p("lezardo", "Lizardo", rgb(120, 200, 90)),
			p("pharaon", "Pharaoh", rgb(250, 200, 60)),
		},
	},
	{
		id = "neige",
		name = "Snowy Peaks",
		ground = rgb(235, 245, 255),
		accent = rgb(150, 210, 255),
		chestName = "Frost Chest",
		chestColor = rgb(170, 220, 255),
		specials = { special("masquegivre", "Frost Mask", rgb(40, 130, 255), "Secret") },
		pets = {
			p("flocon", "Flake", rgb(210, 240, 255)),
			p("pingou", "Penguo", rgb(70, 90, 140)),
			p("yetou", "Yetoo", rgb(235, 245, 255)),
		},
	},
	{
		id = "glacier",
		name = "Glacier",
		ground = rgb(190, 230, 250),
		accent = rgb(100, 200, 255),
		chestName = "Crystal Chest",
		chestColor = rgb(150, 225, 255),
		specials = {
			special("seigneurfantome", "Phantom Lord", rgb(180, 255, 230), "Secret"),
		},
		pets = {
			p("glacon", "Icy", rgb(170, 230, 255)),
			p("morsou", "Walrusy", rgb(150, 110, 90)),
			p("aurore", "Aurora", rgb(120, 255, 200)),
		},
	},
	{
		id = "marais",
		name = "Swamp",
		ground = rgb(100, 140, 80),
		accent = rgb(110, 170, 60),
		chestName = "Swamp Chest",
		chestColor = rgb(90, 120, 60),
		specials = {
			special("panierlapin", "Basket Bun", rgb(215, 150, 70), "Legendary"),
		},
		pets = {
			p("grenouz", "Froggo", rgb(100, 200, 80)),
			p("libellou", "Flitter", rgb(110, 220, 220)),
			p("crocodou", "Crocco", rgb(70, 130, 60)),
		},
	},
	{
		id = "champignons",
		name = "Mushroom Valley",
		ground = rgb(240, 160, 210),
		accent = rgb(240, 110, 200),
		chestName = "Mushroom Chest",
		chestColor = rgb(235, 80, 110),
		pets = {
			p("spora", "Spora", rgb(240, 120, 160)),
			p("morille", "Morel", rgb(190, 140, 90)),
			p("lumicelle", "Glowcap", rgb(150, 255, 230)),
		},
	},
	{
		id = "cristaux",
		name = "Amethyst Cave",
		ground = rgb(150, 110, 220),
		accent = rgb(190, 120, 255),
		chestName = "Amethyst Chest",
		chestColor = rgb(170, 100, 240),
		legendary = true,
		secret = p("fantome", "Crystal Phantom", rgb(120, 230, 255)),
		pets = {
			p("gemmy", "Gemmy", rgb(200, 120, 255)),
			p("prisma", "Prisma", rgb(255, 140, 250)),
			p("cristallo", "Cristallo", rgb(140, 250, 255)),
		},
	},
	{
		id = "bonbons",
		name = "Sugar Fields",
		ground = rgb(255, 190, 220),
		accent = rgb(255, 120, 180),
		chestName = "Sugar Chest",
		chestColor = rgb(255, 150, 200),
		specials = {
			special("chococot", "Choco Cluck", rgb(75, 40, 22), "Secret"),
			special("coeurcristal", "Crystal Heart", rgb(255, 120, 200), "Legendary"),
		},
		pets = {
			p("sucrette", "Sugarpop", rgb(255, 170, 220)),
			p("guimauvo", "Mallowby", rgb(255, 240, 250)),
			p("chocoloup", "Chocowolf", rgb(120, 70, 40)),
		},
	},
	{
		id = "ruines",
		name = "Lost Ruins",
		ground = rgb(170, 180, 130),
		accent = rgb(200, 170, 100),
		chestName = "Ancient Chest",
		chestColor = rgb(150, 130, 90),
		specials = { special("cyclobot", "Cyclobot", rgb(170, 180, 195), "Secret") },
		pets = {
			p("totemi", "Totemi", rgb(200, 140, 70)),
			p("golemou", "Golemy", rgb(140, 140, 150)),
			p("sphinxou", "Sphinxy", rgb(230, 190, 100)),
		},
	},
	{
		id = "cendres",
		name = "Ash Plains",
		ground = rgb(95, 80, 80),
		accent = rgb(255, 140, 60),
		chestName = "Magma Chest",
		chestColor = rgb(255, 100, 40),
		specials = { special("masqueenfer", "Inferno Mask", rgb(255, 90, 30), "Secret") },
		pets = {
			p("braisou", "Embery", rgb(255, 120, 50)),
			p("fumeron", "Puffsmoke", rgb(110, 100, 100)),
			p("magmo", "Magmo", rgb(200, 50, 30)),
		},
	},
	{
		id = "volcan",
		name = "Volcano Core",
		ground = rgb(60, 45, 45),
		accent = rgb(255, 80, 40),
		chestName = "Dragon Chest",
		chestColor = rgb(110, 30, 40),
		specials = { special("masquevide", "Void Mask", rgb(90, 30, 140), "Secret") },
		pets = {
			p("dracou", "Draco", rgb(120, 40, 40)),
			p("pyros", "Pyros", rgb(255, 170, 30)),
			p("volcanou", "Volcanix", rgb(255, 80, 40)),
		},
	},
	{
		id = "etoiles",
		name = "Star Kingdom",
		ground = rgb(70, 60, 130),
		accent = rgb(170, 140, 255),
		chestName = "Star Chest",
		chestColor = rgb(120, 100, 255),
		legendary = true,
		secret = p("empereur", "Void Emperor", rgb(40, 20, 60)),
		pets = {
			p("cometou", "Comety", rgb(180, 200, 255)),
			p("nebula", "Nebula", rgb(200, 120, 255)),
			p("solaria", "Solaria", rgb(255, 230, 90)),
		},
	},
	{
		id = "jungle",
		name = "Wild Jungle",
		ground = rgb(60, 170, 70),
		accent = rgb(255, 200, 40),
		chestName = "Vine Chest",
		chestColor = rgb(150, 100, 50),
		pets = {
			p("bananou", "Bananu", rgb(170, 110, 60)),
			p("toucana", "Toucana", rgb(40, 40, 50)),
			p("jagzy", "Jagzy", rgb(250, 180, 60)),
		},
	},
	{
		id = "recif",
		name = "Coral Reef",
		ground = rgb(80, 200, 210),
		accent = rgb(255, 120, 160),
		chestName = "Pearl Chest",
		chestColor = rgb(250, 240, 255),
		pets = {
			p("bulle", "Bubbles", rgb(255, 160, 60)),
			p("octo", "Octo", rgb(200, 90, 200)),
			p("neptuno", "Neptuno", rgb(60, 180, 255)),
		},
	},
	{
		id = "arcenciel",
		name = "Rainbow Land",
		ground = rgb(255, 225, 245),
		accent = rgb(180, 120, 255),
		chestName = "Rainbow Chest",
		chestColor = rgb(255, 120, 200),
		pets = {
			p("nuagette", "Puffle", rgb(255, 255, 255)),
			p("prismo", "Prismo", rgb(150, 230, 255)),
			p("licorna", "Unicorny", rgb(255, 210, 240)),
		},
	},
	{
		id = "neon",
		name = "Neon City",
		ground = rgb(45, 35, 80),
		accent = rgb(0, 255, 220),
		chestName = "Neon Chest",
		chestColor = rgb(40, 40, 60),
		legendary = true,
		pets = {
			p("glitchy", "Glitchy", rgb(0, 255, 200)),
			p("bytebot", "Bytebot", rgb(120, 130, 160)),
			p("laserfox", "Laserfox", rgb(255, 60, 200)),
		},
	},
	{
		id = "galaxie",
		name = "Black Hole",
		ground = rgb(70, 45, 120), -- (25, 15, 45) était presque noir (test du 16/12)
		accent = rgb(150, 80, 255),
		chestName = "Cosmic Chest",
		chestColor = rgb(60, 30, 120),
		legendary = true,
		secret = p("titan", "Galaxy Titan", rgb(30, 20, 80)),
		pets = {
			p("orbit", "Orbit", rgb(130, 160, 255)),
			p("quasar", "Quasar", rgb(255, 120, 255)),
			p("singularis", "Singularis", rgb(20, 10, 30)),
		},
	},
}
GameData.WORLD_COUNT = #THEMES

-- Arrondit à 2 chiffres significatifs (1234567 -> 1200000) pour des prix lisibles.
local function nice(n: number): number
	if n < 100 then
		return math.max(1, math.floor(n + 0.5))
	end
	local magnitude = 10 ^ (math.floor(math.log10(n)) - 1)
	return math.floor(n / magnitude + 0.5) * magnitude
end

-- Les chiffres de chaque monde (k = numéro du monde, de 1 à 20).
-- Longueur de chaque monde le long de la route (Z). Demande de Nephos du 20/12 au soir : « les
-- mondes un peu plus courts sans enlever les gros bouts de décor » : 300 au lieu de 350, et
-- les grands décors sont rapprochés du milieu d'autant (ROAD_Z_SCALE). Le Jardin VIP garde
-- sa taille (VIP_HALF).
GameData.WORLD_SIZE = 300
GameData.ROAD_Z_SCALE = 300 / 350
GameData.VIP_HALF = 175
-- Largeur des mondes de la route (X) : 250 au lieu de 350 depuis le 20/12. Les monuments
-- sont rapprochés de la route d'autant (ROAD_X_SCALE : x = 90 devient x = 67,5).
GameData.WORLD_WIDTH = 250
GameData.ROAD_X_SCALE = 0.75
-- Depuis le centre du monde : la pyramide du désert (monde 4, œufs des admins), la seule du jeu
-- depuis le 24/12, et le Temple de Midas taillé dans une falaise du Red Canyon (monde 5).
GameData.DESERT_PYRAMID = Vector3.new(-90 * GameData.ROAD_X_SCALE, 0, -40 * GameData.ROAD_Z_SCALE)
GameData.CANYON_TEMPLE = Vector3.new(-90 * GameData.ROAD_X_SCALE, 0, -45 * GameData.ROAD_Z_SCALE)
GameData.CITY_HALF = 260 -- la Ville des bases fait 520 x 520
local function eggPrice(k: number): number
	return nice(150 * 7 ^ (k - 1)) -- chaque monde : œuf 7 fois plus cher
end
local function unlockPrice(k: number): number
	return if k == 1 then 0 else nice(eggPrice(k) * 8)
end

------------------------------------------------------------------------
-- Pets
------------------------------------------------------------------------

-- Chance (en %) d'un pet au monde 1 selon sa rareté : elle grandit de 15 % à chaque monde.
local LUCK_BASE: { [string]: number } = {
	Levy = 1,
	Common = 4,
	Rare = 8,
	Epic = 16,
	Legendary = 30,
	Exclusive = 45,
	Secret = 80,
	Celestial = 140,
}
-- Valeur de revente selon la rareté (en "parts" de la valeur d'un pet Commun du monde).
local VALUE_PARTS: { [string]: number } = {
	Levy = 1,
	Common = 1,
	Rare = 3,
	Epic = 8,
	Legendary = 15,
	Exclusive = 25,
	Secret = 50,
	Celestial = 120,
}
-- Croissance par monde : +15 % de chance pour les pets du monde k, et des coffres du monde k
-- d'autant plus durs (leur chance de base de donner un pet est divisée d'autant).
local function growth(k: number): number
	return 1 + 0.15 * (k - 1)
end
local function luckFor(rarity: string, k: number): number
	return math.floor((LUCK_BASE[rarity] or 1) * growth(k) + 0.5)
end

local function pet(
	name: string,
	rarity: string,
	luck: number,
	value: number,
	color: Color3
): PetInfo
	return {
		name = name,
		rarity = rarity,
		luck = luck,
		value = value,
		color = color,
	}
end

-- Un pet Légendaire de plus dans l'œuf de chaque monde (demande de Nephos du 15/12 :
-- « plus de pets »). Chance : 1.5 % dans l'œuf.
local LEGENDS: { [string]: PetTheme } = {
	prairie = p("bourdonor", "Buzzbee", rgb(255, 210, 60)),
	foret = p("cerfaurore", "Dawn Stag", rgb(200, 140, 90)),
	plage = p("dauphinou", "Splashy Dolphin", rgb(90, 170, 240)),
	desert = p("scarabor", "Gold Scarab", rgb(240, 190, 60)),
	canyon = p("bisonroc", "Rock Bison", rgb(150, 90, 60)),
	neige = p("yetiou", "Fluffy Yeti", rgb(235, 245, 255)),
	glacier = p("pinglace", "Ice Penguin", rgb(120, 190, 240)),
	marais = p("salamousse", "Moss Newt", rgb(110, 170, 80)),
	champignons = p("fongelin", "Funghost", rgb(240, 120, 200)),
	cristaux = p("geodragon", "Geode Drake", rgb(170, 100, 240)),
	bonbons = p("licorbon", "Candycorn", rgb(255, 170, 220)),
	ruines = p("pharaochat", "Pharaoh Cat", rgb(220, 190, 120)),
	cendres = p("phenixcendre", "Ash Phoenix", rgb(255, 140, 60)),
	volcan = p("golemagma", "Magma Golem", rgb(200, 70, 40)),
	etoiles = p("cometeon", "Cometeon", rgb(255, 240, 140)),
	jungle = p("jaguarou", "Jade Jaguar", rgb(80, 190, 110)),
	recif = p("hippocampo", "Sea Pony", rgb(255, 150, 180)),
	arcenciel = p("prismouton", "Prism Sheep", rgb(200, 180, 255)),
	neon = p("cyberchat", "Cyber Cat", rgb(0, 240, 220)),
	galaxie = p("nebulion", "Nebula Lion", rgb(130, 80, 220)),
}
GameData.LEGEND_WEIGHT = 1.5

-- Un pet exclusif par coffre de monde (on ne le trouve que dans ce coffre).
local EXCLUSIVES: { [string]: PetTheme } = {
	prairie = p("trefloup", "Clover Pup", rgb(90, 200, 90)),
	foret = p("moussou", "Mossling", rgb(95, 150, 70)),
	plage = p("coquelapin", "Shellbun", rgb(255, 190, 160)),
	desert = p("renarddune", "Dune Fox", rgb(235, 185, 95)),
	canyon = p("fauconmesa", "Mesa Hawk", rgb(195, 95, 55)),
	neige = p("givrelapin", "Frostbun", rgb(215, 240, 255)),
	glacier = p("phoqueglace", "Glacier Seal", rgb(150, 195, 225)),
	marais = p("tritonmarais", "Bog Newt", rgb(120, 140, 60)),
	champignons = p("sporechap", "Sporecap", rgb(175, 95, 205)),
	cristaux = p("chauvegeode", "Geode Bat", rgb(150, 85, 225)),
	bonbons = p("oursgomme", "Gumdrop Cub", rgb(255, 115, 175)),
	ruines = p("hiboureliq", "Relic Owl", rgb(205, 175, 105)),
	cendres = p("chatbraise", "Cinder Cat", rgb(110, 70, 60)),
	volcan = p("wyrmmagma", "Magma Wyrm", rgb(255, 85, 35)),
	etoiles = p("renardcomete", "Comet Fox", rgb(255, 230, 125)),
	jungle = p("singeliane", "Vine Monkey", rgb(70, 175, 75)),
	recif = p("raiecorail", "Coral Ray", rgb(255, 125, 125)),
	arcenciel = p("poneyprisme", "Prism Pony", rgb(255, 200, 240)),
	neon = p("lynxneon", "Neon Lynx", rgb(0, 245, 220)),
	galaxie = p("baleinebuleuse", "Nebula Whale", rgb(95, 55, 175)),
}
GameData.EXCLUSIVE_PETS = EXCLUSIVES

-- Valeur de revente d'un pet Commun du monde k (son œuf / 6 : un pet revendu rapporte un peu).
local function commonValue(k: number): number
	return nice(eggPrice(k) / 120) * GameData.SELL_MULTIPLIER
end

local pets: { [string]: PetInfo } = {
	-- Roue Robux (Lucky Wheel) : aussi forts qu'un exclusif du monde 10 et qu'un secret du
	-- monde 20, pour qu'ils servent longtemps.
	chatchance = pet(
		"Lucky Cat",
		"Exclusive",
		luckFor("Exclusive", 10),
		nice(commonValue(10) * VALUE_PARTS.Exclusive),
		rgb(255, 215, 90)
	),
	dragonjackpot = pet(
		"Jackpot Dragon",
		"Secret",
		luckFor("Secret", 20),
		nice(commonValue(20) * VALUE_PARTS.Secret),
		rgb(255, 80, 190)
	),
	-- Jardin céleste (zone VIP) : comme au monde 8.
	nuageon = pet("Cloudy", "Rare", luckFor("Rare", 8), 40000, rgb(250, 250, 255)),
	angelo = pet("Angelo", "Epic", luckFor("Epic", 8), 120000, rgb(255, 240, 180)),
	astralis = pet("Astralis", "Legendary", luckFor("Legendary", 8), 400000, rgb(110, 90, 230)),
	agneauhalo = pet(
		"Halo Lamb",
		"Exclusive",
		luckFor("Exclusive", 8),
		1000000,
		rgb(255, 250, 220)
	),
	-- Starter pack
	etoilou = pet("Starry", "Epic", 20, 1000, rgb(255, 225, 90)),
	-- Battle pass, saison 1 (shared/BattlePass.luau) : palier 15 gratuit et palier 30 Premium.
	chiotpass = pet(
		"Pass Pup",
		"Exclusive",
		luckFor("Exclusive", 6),
		nice(commonValue(6) * VALUE_PARTS.Exclusive),
		rgb(120, 200, 255)
	),
	lionroyal = pet(
		"Royal Lion",
		"Secret",
		luckFor("Secret", 12),
		nice(commonValue(12) * VALUE_PARTS.Secret),
		rgb(255, 190, 60)
	),
	-- Bébés du Giant Mimic (shared/Mimic) : ils ne viennent que de lui. Beaucoup de chance, mais
	-- vendus peu cher : un débutant ne doit pas sauter des mondes en en vendant un.
	croquecoffre = pet(
		"Chompy",
		"Exclusive",
		luckFor("Exclusive", 5),
		nice(commonValue(2) * VALUE_PARTS.Exclusive),
		rgb(150, 78, 190)
	),
	croqueroyal = pet(
		"Royal Chompy",
		"Secret",
		luckFor("Secret", 12),
		nice(commonValue(3) * VALUE_PARTS.Secret),
		rgb(255, 196, 50)
	),
	-- Pet troll de la salle secrète de la pyramide (désert)
	levy = pet("Levy", "Levy", 1, 20, rgb(250, 210, 185)),
}
pets.agneauhalo.exclusive = true
pets.chatchance.exclusive = true
pets.chiotpass.exclusive = true
pets.lionroyal.exclusive = true
pets.croquecoffre.exclusive = true
pets.croqueroyal.exclusive = true
for k, theme in THEMES do
	local common = commonValue(k)
	local function make(petTheme: PetTheme, rarity: string): PetInfo
		return pet(
			petTheme.name,
			rarity,
			luckFor(rarity, k),
			nice(common * VALUE_PARTS[rarity]),
			petTheme.color
		)
	end
	local third = theme.pets[3]
	pets[theme.pets[1].id] = make(theme.pets[1], "Common")
	pets[theme.pets[2].id] = make(theme.pets[2], "Rare")
	pets[third.id] = make(third, if theme.legendary then "Legendary" else "Epic")
	local secret = theme.secret
	if secret then
		pets[secret.id] = make(secret, "Secret")
	end
	local legend = LEGENDS[theme.id]
	if legend then
		pets[legend.id] = make(legend, "Legendary")
	end
	for _, extra in theme.specials or {} do
		pets[extra.pet.id] = make(extra.pet, extra.rarity)
	end
	local exclusive = EXCLUSIVES[theme.id]
	if exclusive then
		local info = make(exclusive, "Exclusive")
		info.exclusive = true
		pets[exclusive.id] = info
	end
end
-- Pets Célestes (demande de Nephos du 16/12 : « fais des meilleurs pets ») : un pour chaque
-- groupe de 5 mondes, à trouver dans les coffres Mythiques de ces mondes (4 % de chance quand
-- le coffre donne un pet). Ce sont les pets les plus forts du jeu.
local CELESTIALS: { { id: string, name: string, color: Color3, k: number } } = {
	{ id = "aubeceleste", name = "Dawn Seraph", color = rgb(255, 225, 150), k = 5 },
	{ id = "lunaire", name = "Moon Warden", color = rgb(190, 205, 255), k = 10 },
	{ id = "solaire", name = "Sun Phoenix", color = rgb(255, 150, 60), k = 15 },
	{ id = "cosmos", name = "Cosmo Drake", color = rgb(140, 110, 255), k = 20 },
}
for _, celestial in CELESTIALS do
	local info = pet(
		celestial.name,
		"Celestial",
		luckFor("Celestial", celestial.k),
		nice(commonValue(celestial.k) * VALUE_PARTS.Celestial),
		celestial.color
	)
	info.exclusive = true
	pets[celestial.id] = info
end
GameData.CELESTIALS = CELESTIALS

-- Pets Dominus des œufs Robux (demande de Nephos du 21/12) : les pets les plus forts du jeu.
-- Small Robux Egg : 5 Dominus, le plus rare est le Golden Dominus. Big Robux Egg : 5 Dominus
-- plus forts, le plus rare est le Robux Dominus (le meilleur pet du jeu). Pour comparer : le
-- meilleur Celestial (monde 20) donne 539 de luck.
-- weight = chance dans son œuf (sur 100) ; parts = valeur de revente en pets Communs du monde 20.
export type DominusInfo = {
	id: string,
	name: string,
	color: Color3,
	luck: number,
	parts: number,
	weight: number,
	egg: string,
}
local DOMINUS: { DominusInfo } = {
	-- Small Robux Egg
	{
		id = "dominuspierre",
		name = "Stone Dominus",
		color = rgb(130, 130, 140),
		luck = 220,
		parts = 60,
		weight = 45,
		egg = "robuxSmall",
	},
	{
		id = "dominusgivre",
		name = "Frost Dominus",
		color = rgb(140, 210, 255),
		luck = 280,
		parts = 80,
		weight = 30,
		egg = "robuxSmall",
	},
	{
		id = "dominusemeraude",
		name = "Emerald Dominus",
		color = rgb(40, 200, 110),
		luck = 350,
		parts = 100,
		weight = 15,
		egg = "robuxSmall",
	},
	{
		id = "dominusombre",
		name = "Shadow Dominus",
		color = rgb(70, 50, 100),
		luck = 430,
		parts = 130,
		weight = 8,
		egg = "robuxSmall",
	},
	{
		id = "dominusdore",
		name = "Golden Dominus",
		color = rgb(255, 200, 40),
		luck = 600,
		parts = 250,
		weight = 2,
		egg = "robuxSmall",
	},
	-- Big Robux Egg
	{
		id = "dominuscramoisi",
		name = "Crimson Dominus",
		color = rgb(200, 30, 50),
		luck = 650,
		parts = 150,
		weight = 45,
		egg = "robuxBig",
	},
	{
		id = "dominuscristal",
		name = "Crystal Dominus",
		color = rgb(170, 240, 255),
		luck = 780,
		parts = 200,
		weight = 30,
		egg = "robuxBig",
	},
	{
		id = "dominusvide",
		name = "Void Dominus",
		color = rgb(110, 40, 200),
		luck = 920,
		parts = 260,
		weight = 15,
		egg = "robuxBig",
	},
	{
		id = "dominusarcenciel",
		name = "Rainbow Dominus",
		color = rgb(255, 120, 200),
		luck = 1100,
		parts = 340,
		weight = 8,
		egg = "robuxBig",
	},
	{
		id = "dominusrobux",
		name = "Robux Dominus",
		color = rgb(40, 210, 90),
		luck = 1500,
		parts = 600,
		weight = 2,
		egg = "robuxBig",
	},
}
for _, dominus in DOMINUS do
	local info = pet(
		dominus.name,
		"Dominus",
		dominus.luck,
		nice(commonValue(20) * dominus.parts),
		dominus.color
	)
	info.exclusive = true
	pets[dominus.id] = info
end
GameData.DOMINUS = DOMINUS
GameData.Pets = table.freeze(pets)

local function dominusDrops(eggId: string): { Drop }
	local drops: { Drop } = {}
	for _, dominus in DOMINUS do
		if dominus.egg == eggId then
			table.insert(drops, { pet = dominus.id, weight = dominus.weight })
		end
	end
	return drops
end

------------------------------------------------------------------------
-- Œufs (un par monde, posé à l'entrée du monde)
------------------------------------------------------------------------

local eggs: { EggInfo } = {}
for k, theme in THEMES do
	local drops = {
		{ pet = theme.pets[1].id, weight = 70 },
		{ pet = theme.pets[2].id, weight = 26 },
		{ pet = theme.pets[3].id, weight = if theme.legendary then 2 else 4 },
	}
	local legend = LEGENDS[theme.id]
	if legend then
		table.insert(drops, { pet = legend.id, weight = GameData.LEGEND_WEIGHT })
	end
	if theme.secret then
		table.insert(drops, { pet = theme.secret.id, weight = 0.2 }) -- 1 chance sur 500
	end
	for _, extra in theme.specials or {} do
		table.insert(
			drops,
			{ pet = extra.pet.id, weight = if extra.rarity == "Secret" then 0.2 else 1 }
		)
	end
	-- Le pet Commun prend ce qui reste pour que le total fasse 100 : les chances affichées
	-- sur l'œuf sont alors exactes (pas de 100.2 % à cause des arrondis).
	local rest = 0
	for i = 2, #drops do
		rest += drops[i].weight
	end
	drops[1].weight = 100 - rest
	table.insert(eggs, {
		id = theme.id,
		name = `{theme.name} Egg`,
		world = theme.id,
		price = eggPrice(k),
		color = theme.accent,
		drops = drops,
	})
end
table.insert(eggs, {
	id = "celeste",
	name = "VIP Sky Egg",
	world = "vip",
	-- Refait le 19/12 : il suit le meilleur monde du joueur (voir GameData.resolveEgg).
	-- Prix = 2 fois le meilleur œuf ; ses pets, avec plus de chances pour les rares, et
	-- les 3 pets du Jardin en bonus.
	price = 0,
	color = rgb(255, 215, 90),
	drops = {
		{ pet = "nuageon", weight = 4 },
		{ pet = "angelo", weight = 2 },
		{ pet = "astralis", weight = 0.4 },
	},
	dynamic = "vip",
})
GameData.Eggs = table.freeze(eggs)

-- Les œufs Robux, posés en vrai dans la ville (demande de Nephos du 19/12). On les paie en
-- Robux (Developer Products eggSmall et eggBig). Depuis le 21/12 (demande de Nephos), ils
-- ne donnent que des pets Dominus, les plus forts du jeu (voir DOMINUS plus haut).
GameData.ShopEggs = table.freeze({
	{
		id = "robuxSmall",
		name = "Small Robux Egg",
		world = "ville",
		price = 0,
		color = rgb(90, 200, 255),
		drops = dominusDrops("robuxSmall"),
		dynamic = "robux",
		product = "eggSmall",
	},
	{
		id = "robuxBig",
		name = "Big Robux Egg",
		world = "ville",
		price = 0,
		color = rgb(255, 190, 40),
		drops = dominusDrops("robuxBig"),
		dynamic = "robux",
		product = "eggBig",
	},
} :: { EggInfo })
-- Place des œufs Robux dans la ville : sur le cercle des boutiques (rayon 95), à 157,5°,
-- la seule place libre (entre la machine de fusion et la route du VIP).
GameData.ROBUX_EGGS_ANGLE = 157.5
GameData.ROBUX_EGGS_DISTANCE = 95

function GameData.getEgg(eggId: string): EggInfo?
	for _, egg in GameData.Eggs do
		if egg.id == eggId then
			return egg
		end
	end
	for _, egg in GameData.ShopEggs do
		if egg.id == eggId then
			return egg
		end
	end
	return nil
end

-- L'œuf normal du monde k (1 à 20), à l'entrée de ce monde.
function GameData.getWorldEgg(k: number): EggInfo
	return eggs[math.clamp(k, 1, #THEMES)]
end

-- Prix et pets d'un œuf pour un joueur dont le meilleur monde ouvert est bestWorld.
-- Les œufs normaux ne changent pas ; les œufs « dynamic » suivent la progression.
function GameData.resolveEgg(egg: EggInfo, bestWorld: number): (number, { Drop })
	if not egg.dynamic or egg.dynamic == "robux" then
		return egg.price, egg.drops
	end
	local best = GameData.getWorldEgg(bestWorld)
	if egg.dynamic == "vip" then
		-- Œuf VIP : moins de Communs (poids / 2), plus de rares (x1,5), et les pets du Jardin.
		local drops: { Drop } = {}
		for _, drop in best.drops do
			local order = GameData.Rarities[GameData.Pets[drop.pet].rarity].order
			table.insert(drops, {
				pet = drop.pet,
				weight = if order <= 1 then drop.weight * 0.5 else drop.weight * 1.5,
			})
		end
		for _, drop in egg.drops do
			table.insert(drops, drop)
		end
		return nice(best.price * 2), drops
	end
	return 0, GameData.getBoostedDrops(best.drops, egg.dynamic)
end

-- Chances de chaque pet d'un œuf, en pourcentage, dans l'ordre.
function GameData.getOdds(drops: { Drop }): { { pet: string, percent: number } }
	local total = 0
	for _, drop in drops do
		total += drop.weight
	end
	local odds = {}
	for _, drop in drops do
		table.insert(odds, { pet = drop.pet, percent = drop.weight / total * 100 })
	end
	return odds
end

-- Tirage pondéré (rng vient du serveur).
function GameData.roll(drops: { Drop }, rng: Random): string
	local total = 0
	for _, drop in drops do
		total += drop.weight
	end
	local roll = rng:NextNumber() * total
	for _, drop in drops do
		roll -= drop.weight
		if roll <= 0 then
			return drop.pet
		end
	end
	return drops[#drops].pet
end

------------------------------------------------------------------------
-- Décorations (liste de Nephos du 15/12)
------------------------------------------------------------------------
-- On les gagne parfois en ouvrant un coffre (plus souvent avec la chance des pets) et on les
-- pose devant sa maison (fenêtre My Base). Chaque déco posée donne un bonus de pièces sur les
-- coffres. Une déco par monde, et une pour le Jardin VIP. Les modèles 3D sont faits en Parts
-- (aucune image) par le module serveur DecoModels.

export type DecoInfo = {
	id: string,
	name: string,
	emoji: string, -- icône dans les fenêtres
	rarity: string, -- mêmes raretés que les pets (couleur du nom)
	bonus: number, -- % de pièces en plus sur les coffres, quand elle est posée
	color: Color3, -- couleur principale (rappel dans les fenêtres)
	chest: string, -- coffre qui la donne
	adminOnly: boolean?, -- ne se gagne pas : seulement donnée par la fenêtre Admin
}

type DecoTheme = { id: string, name: string, emoji: string, color: Color3 }

-- Dans l'ordre des mondes (1 à 20). Style « blocs » (voxel) comme les props gratuits de la
-- Toolbox montrés par Nephos : bloc d'herbe, sapin, stand de marché rayé, caisses, tableau...
local DECO_THEMES: { DecoTheme } = {
	{ id = "herbe", name = "Grass Block", emoji = "", color = rgb(110, 200, 70) },
	{ id = "sapin", name = "Pine Tree", emoji = "", color = rgb(60, 150, 70) },
	{ id = "stand", name = "Beach Stand", emoji = "", color = rgb(255, 80, 80) },
	{ id = "cactus", name = "Cactus Pot", emoji = "", color = rgb(90, 180, 90) },
	{ id = "caisses", name = "Wooden Crates", emoji = "", color = rgb(200, 140, 80) },
	{ id = "bonhomme", name = "Snowman", emoji = "", color = rgb(245, 250, 255) },
	{ id = "glacon", name = "Ice Crystal", emoji = "", color = rgb(150, 220, 255) },
	{ id = "mare", name = "Frog Pond", emoji = "", color = rgb(80, 170, 90) },
	{ id = "champignon", name = "Glow Mushroom", emoji = "", color = rgb(255, 80, 120) },
	{ id = "amethyste", name = "Amethyst Cluster", emoji = "", color = rgb(170, 90, 230) },
	{ id = "sucres", name = "Candy Canes", emoji = "", color = rgb(255, 80, 110) },
	{ id = "colonne", name = "Ancient Column", emoji = "", color = rgb(225, 215, 190) },
	{ id = "magma", name = "Magma Rock", emoji = "", color = rgb(255, 110, 30) },
	{ id = "lampelave", name = "Lava Lamp", emoji = "", color = rgb(255, 70, 40) },
	{ id = "etoile", name = "Star Statue", emoji = "", color = rgb(255, 220, 60) },
	{ id = "palmier", name = "Jungle Tree", emoji = "", color = rgb(70, 170, 60) },
	{ id = "perle", name = "Pearl Clam", emoji = "", color = rgb(255, 190, 200) },
	{ id = "arcenciel", name = "Rainbow Arch", emoji = "", color = rgb(255, 120, 200) },
	{ id = "tableau", name = "Neon Painting", emoji = "", color = rgb(0, 230, 230) },
	{ id = "planete", name = "Mini Planet", emoji = "", color = rgb(130, 90, 240) },
}

-- Rareté d'une déco selon son monde : Commune au début, Secrète au bout de la route.
local function decoRarity(k: number): string
	if k <= 5 then
		return "Common"
	elseif k <= 10 then
		return "Rare"
	elseif k <= 15 then
		return "Epic"
	elseif k <= 19 then
		return "Legendary"
	end
	return "Secret"
end

local decos: { [string]: DecoInfo } = {
	fontaine = {
		id = "fontaine",
		name = "Sky Fountain",
		emoji = "",
		rarity = "Epic",
		bonus = 6,
		color = rgb(255, 235, 150),
		chest = "celeste",
	},
}
-- Ordre d'affichage dans la fenêtre My Base.
local decoOrder: { string } = {}
for k, theme in DECO_THEMES do
	decos[theme.id] = {
		id = theme.id,
		name = theme.name,
		emoji = theme.emoji,
		rarity = decoRarity(k),
		bonus = 2 + math.floor((k - 1) / 2), -- +2 % au monde 1, +11 % au monde 20
		color = theme.color,
		chest = THEMES[k].id,
	}
	table.insert(decoOrder, theme.id)
end
table.insert(decoOrder, "fontaine")
-- Déco des admins (demande du 19/12) : le « coup brillant » des échecs (rond turquoise avec
-- « !! »), rareté Levy, dans aucun coffre (aucun coffre n'a « deco = "coupe" »). On la donne
-- seulement avec la fenêtre Admin (!deco). L'id reste « coupe » (déjà sauvegardé).
decos.coupe = {
	id = "coupe",
	name = "Brilliant Move",
	emoji = "",
	rarity = "Levy",
	bonus = 10,
	color = rgb(30, 185, 170),
	chest = "",
	adminOnly = true,
}
table.insert(decoOrder, "coupe")
GameData.Decos = table.freeze(decos)
GameData.DecoOrder = table.freeze(decoOrder)

-- Nombre maximum d'exemplaires d'une même déco.
GameData.MAX_DECO_COUNT = 999
-- Chance de base d'une déco à l'ouverture = 0,75 x celle d'un pet (15 % au monde 1, 4 % au
-- monde 20). La chance des pets compte comme pour les pets, avec un plafond.
GameData.DECO_CHANCE_RATIO = 0.75
GameData.MAX_DECO_CHANCE = 0.6

------------------------------------------------------------------------
-- Coffres (un type par monde, à ramener à la base)
------------------------------------------------------------------------

-- Temps de craquage d'un coffre du monde k : 3 minutes au monde 1, puis 30 % de plus à
-- chaque monde (environ 30 min au monde 10, 2 h au monde 15, plus de 7 h au monde 20).
local function crackTime(k: number): number
	return math.floor(3 * 1.3 ^ (k - 1) + 0.5) * 60
end

local chests: { [string]: ChestInfo } = {
	celeste = {
		id = "celeste",
		name = "Sky Chest",
		color = rgb(255, 235, 150),
		-- Refait le 19/12 (« le coin VIP n'est pas utilisé ») : avant, il rapportait comme un
		-- coffre du monde 5 et ne servait plus à rien ensuite. Il suit maintenant le meilleur
		-- monde du joueur : 1,5 fois le revenu et la chance d'un pet de son coffre, en 30 min.
		crackTime = 30 * 60,
		income = 0, -- dynamique
		bonusShare = 0.3,
		petChance = 0, -- dynamique
		-- En plus des pets du coffre du meilleur monde : les pets du Jardin.
		drops = { { pet = "agneauhalo", weight = 12 }, { pet = "astralis", weight = 3 } },
		dynamic = 1.5,
		scale = 1.85,
		deco = "fontaine",
	},
	legendaire = {
		id = "legendaire",
		name = "Legendary Chest",
		color = rgb(255, 170, 40),
		crackTime = 30 * 60,
		income = 0, -- dynamique : 2 fois le coffre du meilleur monde ouvert
		bonusShare = 0.3,
		petChance = 0.4, -- dynamique : 2 fois la chance du coffre du meilleur monde ouvert
		drops = {}, -- dynamique : les pets du coffre du meilleur monde ouvert
		dynamic = 2,
		scale = 2,
	},
	-- Coffre Blunder (demande de Nephos du 20/12 : « les admins peuvent se give des coffres
	-- blunder (??) que seuls eux peuvent avoir ») : le « ?? » des échecs, l'erreur grave. Les
	-- admins se le donnent avec la fenêtre Admin (!blunder). Il suit le meilleur monde de
	-- l'admin (4 fois son coffre : revenu, chance de pet) et peut donner la déco Brilliant
	-- Move. Les coffres Mythiques restent les meilleurs (voir plus bas).
	blunder = {
		id = "blunder",
		name = "Blunder Chest",
		color = rgb(230, 55, 50),
		crackTime = 10 * 60,
		income = 0, -- dynamique
		bonusShare = 0.5,
		petChance = 0, -- dynamique
		drops = {}, -- les pets du coffre du meilleur monde de l'admin
		dynamic = 4,
		scale = 1.9,
		deco = "coupe",
		shape = "blunder",
		adminOnly = true,
	},
}
for k, theme in THEMES do
	local exclusive = EXCLUSIVES[theme.id]
	chests[theme.id] = {
		id = theme.id,
		name = theme.chestName,
		color = theme.chestColor,
		crackTime = crackTime(k),
		-- Pendant tout son craquage, un coffre rapporte environ la moitié du prix de la
		-- barrière du monde suivant (28 œufs de son monde) : 2 coffres pour avancer.
		income = nice(28 * eggPrice(k) / crackTime(k)),
		bonusShare = 0.3,
		-- 20 % au monde 1, puis de moins en moins (5 % au monde 20) : la chance des pets des
		-- mondes suivants reste utile jusqu'au bout.
		petChance = 0.2 / growth(k),
		-- Surtout le pet exclusif du monde, parfois le meilleur pet de son œuf.
		drops = {
			{ pet = if exclusive then exclusive.id else theme.pets[2].id, weight = 85 },
			{ pet = theme.pets[3].id, weight = 15 },
		},
		scale = 1 + 0.04 * (k - 1), -- de 1 (monde 1) à 1,76 (monde 20)
		deco = DECO_THEMES[k].id,
	}
end
-- Coffres Mythiques (demande de Nephos du 15/12, 18 h 46) : un seul à la fois, sur un monde
-- au hasard, d'autant plus rare qu'il y a de joueurs dans le serveur (voir ChestSystem). Il
-- faut un certain niveau pour le ramasser et le craquer.
-- 20/12 : « les coffres qui spawn random sont les coffres les meilleurs et rapportent plus
-- que tout ». Il rapporte 25 fois le coffre de son monde, ou du meilleur monde de celui qui
-- le pose s'il est plus loin (getChestIncome) : plus que n'importe quel coffre, même Huge,
-- Robux, VIP ou Blunder. Gros bonus à l'ouverture, et presque toujours un pet.
GameData.MYTHIC_PREFIX = "mythique_"
GameData.MYTHIC_INCOME = 25
for k, theme in THEMES do
	local base = chests[theme.id]
	local exclusive = EXCLUSIVES[theme.id]
	local legend = LEGENDS[theme.id]
	local secret = theme.secret
	local celestial = CELESTIALS[math.clamp(math.ceil(k / 5), 1, #CELESTIALS)]
	local drops: { Drop } = {
		{ pet = if exclusive then exclusive.id else theme.pets[2].id, weight = 48 },
		{ pet = if legend then legend.id else theme.pets[3].id, weight = 34 },
		{ pet = if secret then secret.id else theme.pets[3].id, weight = 14 },
		{ pet = celestial.id, weight = 10 },
	}
	local id = GameData.MYTHIC_PREFIX .. theme.id
	chests[id] = {
		id = id,
		name = "Mythic Chest",
		color = rgb(150, 80, 255),
		crackTime = base.crackTime,
		income = base.income * GameData.MYTHIC_INCOME,
		bonusShare = 1,
		petChance = math.min(0.85, base.petChance * 6),
		drops = drops,
		scale = 2.2,
		deco = base.deco,
		minLevel = 5 + 2 * k, -- niveau 7 au monde 1, 25 au monde 10, 45 au monde 20
		world = k,
		shape = "mythique",
	}
end
GameData.Chests = table.freeze(chests)

-- Le coffre Mythique du monde k (1 à 20).
function GameData.getMythicChest(k: number): ChestInfo
	local theme = THEMES[math.clamp(k, 1, #THEMES)]
	return GameData.Chests[GameData.MYTHIC_PREFIX .. theme.id]
end

-- Chance max d'avoir un pet en ouvrant un coffre, même avec énormément de chance.
GameData.MAX_PET_CHANCE = 0.9

-- Numéro du meilleur monde de la route que le joueur a ouvert (1 à 20).
function GameData.getBestWorldIndex(unlocked: { [string]: boolean }): number
	local best = 1
	for k, theme in THEMES do
		if unlocked[theme.id] == true then
			best = math.max(best, k)
		end
	end
	return best
end

-- Le coffre normal du monde k (1 à 20).
function GameData.getWorldChest(k: number): ChestInfo
	local theme = THEMES[math.clamp(k, 1, #THEMES)]
	return GameData.Chests[theme.id]
end

-- Pièces par seconde d'un coffre qui craque (bestWorld : meilleur monde ouvert du joueur,
-- utilisé par le coffre légendaire Robux qui suit la progression).
-- size : taille du coffre (GameData.ChestSizes), un gros coffre rapporte plus.
function GameData.getChestIncome(chestId: string, bestWorld: number, size: number?): number
	local chest = GameData.Chests[chestId]
	if not chest then
		return 0
	end
	local reward = GameData.getChestSize(size).reward
	if chest.dynamic then
		return chest.dynamic * GameData.getWorldChest(bestWorld).income * reward
	end
	-- Coffre Mythique : 25 fois le coffre de son monde, ou de celui du joueur s'il est plus loin.
	if chest.minLevel and chest.world then
		local k = math.max(chest.world, bestWorld)
		return GameData.MYTHIC_INCOME * GameData.getWorldChest(k).income * reward
	end
	return chest.income * reward
end

-- Revenu d'un coffre sur l'établi (précisé par Nephos le 19/12 à 19 h 22) : pendant qu'il
-- craque, son revenu de base ; une fois CRACKÉ (« Cracked! Press E »), tant qu'on ne l'a pas
-- ouvert, il rapporte 2 fois son revenu de base. Avant, un coffre cracké ne rapportait rien.
GameData.CRACKED_INCOME_MULTIPLIER = 2

function GameData.getCrackingIncome(chestId: string, bestWorld: number, size: number?): number
	return GameData.getChestIncome(chestId, bestWorld, size)
end

function GameData.getCrackedIncome(chestId: string, bestWorld: number, size: number?): number
	return GameData.getChestIncome(chestId, bestWorld, size) * GameData.CRACKED_INCOME_MULTIPLIER
end

-- Tailles des coffres (demande de Nephos du 16/12) : les coffres apparaissent avec des
-- tailles différentes. Les plus gros sont plus lourds à porter mais rapportent plus
-- (pièces quand il s'ouvre et revenu pendant le craquage). chance = sur 100.
export type ChestSizeInfo = {
	name: string, -- mot ajouté devant le nom du coffre ("" = taille normale)
	scale: number, -- taille du modèle
	reward: number, -- pièces et revenu multipliés
	weight: number, -- poids multiplié (ralentit plus)
	chance: number,
	color: Color3,
}
GameData.ChestSizes = table.freeze({
	{
		name = "Small",
		scale = 0.8,
		reward = 0.6,
		weight = 0.7,
		chance = 35,
		color = rgb(200, 220, 255),
	},
	{ name = "", scale = 1, reward = 1, weight = 1, chance = 40, color = rgb(255, 255, 255) },
	{
		name = "Big",
		scale = 1.3,
		reward = 2,
		weight = 1.45,
		chance = 18,
		color = rgb(255, 210, 90),
	},
	{ name = "Huge", scale = 1.65, reward = 4, weight = 2, chance = 7, color = rgb(255, 120, 90) },
} :: { ChestSizeInfo })
GameData.NORMAL_SIZE = 2

function GameData.getChestSize(size: number?): ChestSizeInfo
	return GameData.ChestSizes[size or GameData.NORMAL_SIZE]
		or GameData.ChestSizes[GameData.NORMAL_SIZE]
end

function GameData.rollChestSize(random: Random): number
	local roll = random:NextNumber(0, 100)
	for index, info in GameData.ChestSizes do
		roll -= info.chance
		if roll < 0 then
			return index
		end
	end
	return GameData.NORMAL_SIZE
end

-- Nom affiché ("Huge Forest Chest").
function GameData.chestDisplayName(chestId: string, size: number?): string
	local chest = GameData.Chests[chestId]
	local name = if chest then chest.name else chestId
	local prefix = GameData.getChestSize(size).name
	return if prefix ~= "" then `{prefix} {name}` else name
end

-- Numéro du monde d'un coffre (1 à 20), pour son poids.
local chestWorldCache: { [string]: number } = {}
function GameData.getChestWorld(chestId: string): number
	local cached = chestWorldCache[chestId]
	if cached then
		return cached
	end
	local chest = GameData.Chests[chestId]
	local found = if chest and chest.world then chest.world else nil
	if not found then
		for k = 1, #THEMES do
			if THEMES[k].id == chestId then
				found = k
				break
			end
		end
	end
	local result = found or 1
	chestWorldCache[chestId] = result
	return result
end

-- Vitesse en portant un coffre (demande de Nephos du 16/12 : « plus tu vas loin, plus les
-- coffres sont lourds »). Poids = monde du coffre x taille, moins 3 % par niveau de
-- l'amélioration Strong Arms. Renvoie le facteur de vitesse (0.4 à 0.95).
function GameData.getCarrySpeedFactor(chestId: string, size: number?, strengthLevel: number): number
	-- (20/12 au soir : « plus t'avances, plus les coffres sont lourds » : 0,02 par monde.)
	local weight = (0.12 + 0.02 * GameData.getChestWorld(chestId))
		* GameData.getChestSize(size).weight
		* (1 - 0.03 * math.min(strengthLevel, 25))
	return math.clamp(1 - weight, 0.4, 0.95)
end

-- Chance d'avoir un pet en ouvrant un coffre. La chance des pets équipés (luck x2, x3...)
-- compte comme autant d'essais : 1 - (1 - base)^luck. Elle aide toujours un peu plus,
-- sans jamais tout rendre sûr d'un coup (20 % de base : 36 % avec x2, 56 % avec x3,7).
function GameData.getPetChance(chestId: string, bestWorld: number, luckMultiplier: number): number
	local chest = GameData.Chests[chestId]
	if not chest then
		return 0
	end
	local base = if chest.dynamic
		then chest.dynamic * GameData.getWorldChest(bestWorld).petChance
		else chest.petChance
	base = math.clamp(base, 0, 1)
	local chance = 1 - (1 - base) ^ math.max(1, luckMultiplier)
	return math.min(GameData.MAX_PET_CHANCE, chance)
end

-- Pets qu'on peut trouver dans un coffre.
function GameData.getChestDrops(chestId: string, bestWorld: number): { Drop }
	local chest = GameData.Chests[chestId]
	if chest.dynamic then
		local drops = table.clone(GameData.getWorldChest(bestWorld).drops)
		for _, drop in chest.drops do
			table.insert(drops, drop)
		end
		return drops
	end
	return chest.drops
end

-- Chance d'avoir une décoration en ouvrant un coffre (0 si le coffre n'en donne pas, comme le
-- coffre légendaire acheté en Robux). La chance des pets compte comme pour les pets.
function GameData.getDecoChance(chestId: string, luckMultiplier: number): number
	local chest = GameData.Chests[chestId]
	if not chest or not chest.deco then
		return 0
	end
	-- Coffre VIP (dynamique) : une chance fixe, comme un coffre du monde 8.
	local petChance = if chest.dynamic then 0.2 / growth(8) else chest.petChance
	local base = math.clamp(petChance * GameData.DECO_CHANCE_RATIO, 0, 1)
	local chance = 1 - (1 - base) ^ math.max(1, luckMultiplier)
	return math.min(GameData.MAX_DECO_CHANCE, chance)
end

------------------------------------------------------------------------
-- Mondes
------------------------------------------------------------------------
-- La Ville des bases est au centre (0, 0, 0). La route part vers +Z : le monde 1 commence
-- au bord de la ville, le monde 2 juste après, etc. La zone VIP est de l'autre côté (-Z).

local worlds: { WorldInfo } = {
	{
		id = "ville",
		name = "Base Town",
		index = 0,
		origin = Vector3.zero,
		half = GameData.CITY_HALF,
		halfWidth = GameData.CITY_HALF,
		unlockPrice = 0,
		vip = false,
		portalColor = rgb(120, 200, 255),
		zones = {
			{
				id = "ville",
				name = "Base Town",
				minDistance = 0,
				maxDistance = GameData.CITY_HALF,
				chest = "",
				chestCount = 0,
				groundColor = rgb(122, 200, 96), -- pelouse (sable doré avant le 24/12)
			},
		},
	},
}
local half = GameData.WORLD_SIZE / 2
for k, theme in THEMES do
	table.insert(worlds, {
		id = theme.id,
		name = theme.name,
		index = k,
		origin = Vector3.new(0, 0, GameData.CITY_HALF + half + GameData.WORLD_SIZE * (k - 1)),
		half = half,
		halfWidth = GameData.WORLD_WIDTH / 2,
		unlockPrice = unlockPrice(k),
		vip = false,
		portalColor = theme.accent,
		zones = {
			{
				id = theme.id,
				name = theme.name,
				minDistance = 0,
				maxDistance = half,
				chest = theme.id,
				chestCount = 10, -- moins de coffres (demande du 20/12 au soir ; avant 16)
				groundColor = theme.ground,
			},
		},
	})
end
table.insert(worlds, {
	id = "vip",
	name = "VIP Sky Garden",
	index = -1,
	origin = Vector3.new(0, 0, -(GameData.CITY_HALF + GameData.VIP_HALF)),
	half = GameData.VIP_HALF,
	-- Le Jardin VIP garde sa taille (ses coffres gratuits et ses décors sont placés).
	halfWidth = GameData.VIP_HALF,
	unlockPrice = 0,
	vip = true,
	portalColor = rgb(255, 215, 70),
	zones = {
		{
			id = "vip",
			name = "VIP Sky Garden",
			minDistance = 0,
			maxDistance = GameData.VIP_HALF,
			chest = "celeste",
			chestCount = 12,
			groundColor = rgb(238, 226, 190),
		},
	},
})
GameData.Worlds = table.freeze(worlds)

function GameData.getWorld(worldId: string): WorldInfo?
	for _, world in GameData.Worlds do
		if world.id == worldId then
			return world
		end
	end
	return nil
end

-- Distance "carrée" au centre d'un monde (chaque monde est un carré).
function GameData.distanceFromCenter(world: WorldInfo, position: Vector3): number
	local offset = position - world.origin
	return math.max(math.abs(offset.X), math.abs(offset.Z))
end

-- Vrai si la position est dans ce monde (un rectangle : halfWidth en X, half en Z).
function GameData.isInWorld(world: WorldInfo, position: Vector3): boolean
	local offset = position - world.origin
	return math.abs(offset.X) < world.halfWidth and math.abs(offset.Z) < world.half
end

-- Le monde et la zone où se trouve une position (ou nil).
function GameData.getZoneAt(position: Vector3): (WorldInfo?, ZoneInfo?)
	for _, world in GameData.Worlds do
		if GameData.isInWorld(world, position) then
			return world, world.zones[1]
		end
	end
	return nil, nil
end

-- Le monde de la route numéro k (1 à 20), ou nil.
function GameData.getRoadWorld(k: number): WorldInfo?
	local world = GameData.Worlds[k + 1] -- Worlds[1] est la ville
	return if world and world.index == k then world else nil
end

-- Le monde d'où l'on vient pour entrer dans ce monde (la ville pour le monde 1 et le VIP).
function GameData.getPrevious(world: WorldInfo): WorldInfo?
	if world.index == 0 then
		return nil
	end
	if world.index <= 1 then
		return GameData.Worlds[1]
	end
	return GameData.Worlds[world.index] -- Worlds[1] est la ville, donc Worlds[k] = monde k-1
end

-- Où se trouve le présentoir d'un œuf (au sol) et vers où il regarde. Les œufs normaux sont
-- à l'entrée de leur monde, à côté de la route ; l'œuf Mystery a une place fixe.
function GameData.getEggStand(egg: EggInfo): CFrame?
	local fixed = egg.position
	if fixed then
		return CFrame.lookAt(fixed, fixed - Vector3.zAxis)
	end
	local world = GameData.getWorld(egg.world)
	local previous = world and GameData.getPrevious(world)
	if world and previous then
		local toPrevious = (previous.origin - world.origin).Unit
		local position = world.origin + toPrevious * (world.half - 30) + Vector3.new(20, 1, 0)
		return CFrame.lookAt(position, position - Vector3.new(20, 0, 0))
	end
	return nil
end

-- Les voisins d'un monde, avec le côté où ils se trouvent (+Z ou -Z).
export type Neighbor = { world: WorldInfo, direction: Vector3 }

function GameData.getNeighbors(world: WorldInfo): { Neighbor }
	local result: { Neighbor } = {}
	for _, other in GameData.Worlds do
		local delta = other.origin - world.origin
		if
			other ~= world
			and delta.X == 0
			and math.abs(math.abs(delta.Z) - (world.half + other.half)) < 0.5
		then
			table.insert(
				result,
				{ world = other, direction = Vector3.new(0, 0, math.sign(delta.Z)) }
			)
		end
	end
	return result
end

-- Le meilleur œuf auquel le joueur a accès (canEnter dit si un monde est accessible).
-- Sert aux œufs Robux et au coffre légendaire : ils restent utiles à tous les niveaux.
function GameData.getBestEgg(canEnter: (WorldInfo) -> boolean): EggInfo
	local best = GameData.Eggs[1]
	for _, egg in GameData.Eggs do
		local world = GameData.getWorld(egg.world)
		if
			world
			and canEnter(world)
			and not egg.hidden
			and not egg.dynamic
			and egg.price > best.price
		then
			best = egg
		end
	end
	return best
end

-- Chances améliorées : "small" enlève les Communs, "big" ne garde que Épique et Légendaire
-- (Légendaire 3 fois plus souvent).
function GameData.getBoostedDrops(drops: { Drop }, mode: string): { Drop }
	local result: { Drop } = {}
	for _, drop in drops do
		local rarity = GameData.Rarities[GameData.Pets[drop.pet].rarity].order
		if mode == "small" and rarity >= 2 then
			table.insert(result, drop)
		elseif mode == "big" and rarity >= 3 then
			table.insert(
				result,
				{ pet = drop.pet, weight = if rarity == 4 then drop.weight * 3 else drop.weight }
			)
		end
	end
	if #result == 0 then
		-- Œuf sans pet assez rare : on garde les plus rares qu'il a.
		local maxOrder = 0
		for _, drop in drops do
			maxOrder = math.max(maxOrder, GameData.Rarities[GameData.Pets[drop.pet].rarity].order)
		end
		for _, drop in drops do
			if GameData.Rarities[GameData.Pets[drop.pet].rarity].order == maxOrder then
				table.insert(result, drop)
			end
		end
	end
	return result
end

------------------------------------------------------------------------
-- Améliorations
------------------------------------------------------------------------

GameData.Upgrades = table.freeze({
	{
		-- Demande de Nephos du 15/12 : des niveaux beaucoup plus hauts et plus chers.
		id = "crack",
		name = "Fast Cracking",
		description = "Your chests crack faster",
		maxLevel = 40,
		basePrice = 1500,
		priceGrowth = 3.2,
	},
	{
		id = "speed",
		name = "Running Boots",
		description = "+3 walk speed (+1.5 after level 10, +0.75 after 20)",
		maxLevel = 30,
		basePrice = 900,
		priceGrowth = 3,
	},
	{
		id = "slots",
		name = "Pet Slot",
		description = "+1 equipped pet at once",
		maxLevel = 10,
		basePrice = 15000,
		priceGrowth = 25,
	},
	{
		-- 29/12 : un Shiny demande 100 pets identiques, et le sac s'arrêtait à 60.
		id = "bag",
		name = "Bigger Bag",
		description = "+10 pets in your bag",
		maxLevel = 9,
		basePrice = 8000,
		priceGrowth = 9,
	},
	{
		id = "treasure",
		name = "Shiny Treasure",
		description = "+25% coins from chests",
		maxLevel = 60,
		basePrice = 3000,
		priceGrowth = 2.9,
	},
	{
		id = "luck",
		name = "Lucky Charm",
		description = "+5% luck (better pets and decorations in chests)",
		maxLevel = 50,
		basePrice = 20000,
		priceGrowth = 3.5,
	},
	{
		id = "doubleLoot",
		name = "Double Loot",
		description = "+2% chance to get x2 coins when a chest opens",
		maxLevel = 40,
		basePrice = 50000,
		priceGrowth = 3.5,
	},
	{
		-- Demande de Nephos du 16/12 : les coffres sont plus lourds plus on va loin.
		id = "strength",
		name = "Strong Arms",
		description = "Chests feel 3% lighter: run faster while carrying",
		maxLevel = 25,
		basePrice = 2000,
		priceGrowth = 2.8,
	},
	{
		id = "benches",
		name = "Workbench",
		description = "+1 workbench in your house (crack more chests at once)",
		maxLevel = 3,
		-- Le 2e établi dès le monde 1 (29/12) : avant, un débutant attendait la moitié du temps
		-- devant son seul coffre. Le dernier coûte autant qu'avant (22,5M).
		basePrice = 4000,
		priceGrowth = 75,
	},
	{
		id = "expand",
		name = "Bigger Base",
		description = "Bigger plot with 2 more workbenches in the garden",
		maxLevel = 2,
		basePrice = 1000000,
		priceGrowth = 200,
	},
	{
		-- Liste de Nephos du 15/12 : « Upgrade casino, plus grand, plus d'options ». Chaque
		-- niveau fait monter une tour derrière la maison et ajoute 2 places de déco.
		id = "casino",
		name = "Base Upgrade",
		description = "Taller tower behind your base and +2 decoration spots",
		maxLevel = 3,
		basePrice = 100000,
		priceGrowth = 50,
	},
} :: { UpgradeInfo })

------------------------------------------------------------------------
-- Skins de maison (boutique) : avec des pièces, ou avec des Robux (product = clé du produit)
------------------------------------------------------------------------

export type HouseSkin = {
	id: string,
	name: string,
	price: number, -- en pièces (0 = gratuit ou Robux)
	product: string?, -- clé du Developer Product si le skin s'achète en Robux
	wall: Color3?, -- nil = couleurs d'origine de la base
	roof: Color3?,
	wallMaterial: Enum.Material?,
	roofMaterial: Enum.Material?,
	adminOnly: boolean?, -- réservé aux admins (gratuit pour eux, invisible pour les autres)
	sign: string?, -- texte de la grande enseigne (sinon "BASE")
	signBoard: Color3?, -- couleur du panneau du porche
	signText: Color3?, -- couleur des lettres du panneau
	signStroke: Color3?, -- couleur du contour des lettres
}

GameData.HouseSkins = table.freeze({
	{ id = "cottage", name = "Classic Base", price = 0 },
	{
		id = "candy",
		name = "Candy Base",
		price = 100000,
		wall = rgb(255, 205, 230),
		roof = rgb(255, 90, 160),
		wallMaterial = Enum.Material.SmoothPlastic,
		roofMaterial = Enum.Material.SmoothPlastic,
	},
	{
		id = "cabin",
		name = "Western Saloon",
		price = 5000000,
		wall = rgb(160, 105, 60),
		roof = rgb(70, 140, 70),
		wallMaterial = Enum.Material.WoodPlanks,
		roofMaterial = Enum.Material.RoofShingles,
		sign = "SALOON",
	},
	{
		id = "ice",
		name = "Ice Base",
		price = 500000000,
		wall = rgb(190, 230, 255),
		roof = rgb(255, 255, 255),
		wallMaterial = Enum.Material.Glacier,
		roofMaterial = Enum.Material.Snow,
	},
	{
		id = "gold",
		name = "Golden Palace",
		price = 0,
		product = "skinGold",
		wall = rgb(255, 250, 240),
		roof = rgb(255, 200, 50),
		wallMaterial = Enum.Material.Marble,
		roofMaterial = Enum.Material.Foil,
	},
	{
		id = "neon",
		name = "Neon Vegas",
		price = 0,
		product = "skinNeon",
		wall = rgb(40, 30, 70),
		roof = rgb(0, 255, 220),
		wallMaterial = Enum.Material.Concrete,
		roofMaterial = Enum.Material.Neon,
	},
	{
		-- Le seul skin casino (skin premium à 500 Robux). Son bâtiment, une tête de diable, est
		-- dessiné dans shared/DevilCasino : inspiré d'ANTONBLAST (Summitsphere) par les couleurs
		-- et l'ambiance, avec un dessin à nous et une plaque de crédit sur le côté. L'id reste
		-- "inferno" : c'est lui qui est sauvegardé.
		id = "inferno",
		name = "Devil Jackpot",
		price = 0,
		product = "skinInferno",
		wall = rgb(92, 42, 134),
		roof = rgb(218, 28, 58),
		sign = "DEVIL JACKPOT",
		signText = rgb(255, 50, 60),
		signStroke = rgb(255, 215, 50),
	},
	{
		-- Maison admin sur le thème des échecs (clin d'œil à un streamer d'échecs, sans son visage,
		-- son nom ni son logo) : murs blancs, toit noir, un roi et une tour sur le toit.
		id = "levy",
		name = "Levy's Base",
		price = 0,
		adminOnly = true,
		wall = rgb(245, 245, 240),
		roof = rgb(35, 35, 40),
		wallMaterial = Enum.Material.SmoothPlastic,
		roofMaterial = Enum.Material.SmoothPlastic,
		sign = "CHECKMATE!",
	},
} :: { HouseSkin })

function GameData.getHouseSkin(skinId: string): HouseSkin?
	for _, skin in GameData.HouseSkins do
		if skin.id == skinId then
			return skin
		end
	end
	return nil
end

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
function GameData.getCrackTime(chestInfo: ChestInfo, crackLevel: number): number
	-- -10 % par niveau jusqu'au niveau 5, puis -6 % (multiplié) à chaque niveau suivant.
	-- Après le niveau 25 (16/12, plus de niveaux) : -3 % par niveau.
	local factor = (1 - 0.1 * math.min(crackLevel, 5))
		* 0.94 ^ math.clamp(crackLevel - 5, 0, 20)
		* 0.97 ^ math.max(0, crackLevel - 25)
	return math.ceil(chestInfo.crackTime * factor)
end

-- Amélioration Lucky Charm : +5 % de chance par niveau.
GameData.LUCK_PER_LEVEL = 5
-- Amélioration Double Loot : +2 % de chance par niveau d'avoir les pièces du coffre x2.
GameData.DOUBLE_LOOT_PER_LEVEL = 0.02

function GameData.getWalkSpeed(speedLevel: number): number
	return GameData.BASE_WALK_SPEED
		+ 3 * math.min(speedLevel, 10)
		+ 1.5 * math.clamp(speedLevel - 10, 0, 10)
		+ 0.75 * math.max(0, speedLevel - 20)
end

-- Places de déco devant la maison : 4 au départ, +2 par niveau de "Base Upgrade" (10 max).
GameData.BASE_DECO_SPOTS = 4
GameData.DECO_SPOTS_PER_LEVEL = 2
GameData.MAX_DECO_SPOTS = 10

function GameData.getDecoSpots(casinoLevel: number): number
	return math.min(
		GameData.MAX_DECO_SPOTS,
		GameData.BASE_DECO_SPOTS + GameData.DECO_SPOTS_PER_LEVEL * casinoLevel
	)
end

-- Bonus total (en %) des décos posées.
function GameData.getDecoBonus(placed: { string }): number
	local total = 0
	for _, decoId in placed do
		local deco = GameData.Decos[decoId]
		if deco then
			total += deco.bonus
		end
	end
	return total
end

-- slotsPass : le joueur a le Game Pass "Places de pets +3".
function GameData.getMaxEquipped(slotsLevel: number, slotsPass: boolean?): number
	return GameData.BASE_EQUIPPED + slotsLevel + (if slotsPass then 3 else 0)
end

-- Pets qu'on peut garder dans son sac (niveau de "Bigger Bag").
function GameData.getMaxInventory(bagLevel: number): number
	return GameData.BASE_INVENTORY + GameData.BAG_PER_LEVEL * bagLevel
end

function GameData.getCoinMultiplier(treasureLevel: number): number
	return 1 + 0.25 * treasureLevel
end

-- Fusion (à la machine de fusion de la ville) : 10 pets identiques (même pet, même niveau)
-- donnent 1 pet du niveau au-dessus : Golden, puis Shiny, puis God-like, puis Best Friend,
-- puis Soulbound (ajouté le 16/12, demande de Nephos : « une rareté au-dessus de Best Friend »).
-- luck : chance du pet multipliée ; value : prix de revente multiplié (10 pets = un peu plus).
GameData.FUSE_COUNT = 10
GameData.PetTiers = table.freeze({
	[0] = { name = "", luck = 1, value = 1, color = rgb(255, 255, 255) },
	[1] = { name = "Golden", luck = 1.5, value = 12, color = rgb(255, 200, 50) },
	[2] = { name = "Shiny", luck = 2.25, value = 150, color = rgb(150, 240, 255) },
	[3] = { name = "God-like", luck = 3.5, value = 2000, color = rgb(255, 240, 190) },
	[4] = { name = "Best Friend", luck = 5, value = 25000, color = rgb(255, 120, 190) },
	[5] = { name = "Soulbound", luck = 7.5, value = 300000, color = rgb(125, 85, 235) },
	-- Au-dessus de tout (demande de Nephos du 19/12) : ne se fusionne pas, on l'obtient au
	-- Temple de Midas (falaise du Red Canyon) en sacrifiant des pets Soulbound.
	[6] = { name = "Midas Cursed", luck = 12, value = 5000000, color = rgb(255, 180, 30) },
})
GameData.MAX_TIER = 6 -- plus haut niveau qu'un pet peut avoir
GameData.FUSE_MAX_TIER = 5 -- plus haut niveau qu'on obtient par fusion (Soulbound)
GameData.MIDAS_TIER = 6

-- Temple de Midas. Depuis le 20/12 (demande de Nephos : « dans une pyramide qui existe déjà,
-- pas une pyramide au monde 20, genre la pyramide mesa »), il est dans le Red Canyon (monde
-- 5), à gauche de la route. Depuis le 24/12 (« les pyramides doivent être en raccord avec
-- chaque biome »), c'est un temple taillé dans une falaise rouge. On l'ouvre toujours
-- avec un coffre du monde 20 (normal ou Mythique), sacrifié devant l'entrée : on passe devant
-- en rentrant du monde 20. Dedans, on sacrifie 1 à 20 pets Soulbound pour tenter d'avoir un
-- pet Midas Cursed : 1 pet = 1 chance sur 1000, 20 pets = 100 %.
GameData.TEMPLE_WORLD = 5 -- monde du temple
GameData.TEMPLE_KEY_WORLD = 20 -- monde des coffres qui ouvrent le temple
GameData.TEMPLE_MAX_SACRIFICE = 20
GameData.TEMPLE_OFFSET = GameData.CANYON_TEMPLE -- depuis le centre du monde 5
-- L'autel des coffres, devant l'entrée du temple (côté -Z), depuis son centre.
GameData.TEMPLE_ALTAR = Vector3.new(0, 0, -52)

-- Chance de réussir le rituel avec `count` pets sacrifiés : 1/1000 pour 1, 1/1 pour 20, et
-- entre les deux, la chance est multipliée par le même nombre à chaque pet en plus (x1,44).
function GameData.getMidasChance(count: number): number
	local n = math.clamp(math.floor(count), 1, GameData.TEMPLE_MAX_SACRIFICE)
	if n >= GameData.TEMPLE_MAX_SACRIFICE then
		return 1
	end
	return 1000 ^ ((n - 1) / (GameData.TEMPLE_MAX_SACRIFICE - 1)) / 1000
end

-- Machine de fusion : sur la place de la ville, sur le même cercle que la boutique.
GameData.FUSION_MACHINE =
	Vector3.new(math.sin(math.rad(112.5)) * 95, 0, math.cos(math.rad(112.5)) * 95)
GameData.FUSION_RANGE = 35 -- distance max pour fusionner (vérifiée par le serveur)

-- Chance (en %) d'un pet en tenant compte de son niveau de fusion.
function GameData.getPetLuck(petId: string, tier: number?): number
	local info = GameData.Pets[petId]
	local tierInfo = GameData.PetTiers[tier or 0] or GameData.PetTiers[0]
	return if info then math.floor(info.luck * tierInfo.luck + 0.5) else 0
end

-- Prix de revente d'un pet. maxWorld : après un Rebirth, un pet ne se revend pas plus cher
-- qu'un pet de la même rareté de ce monde (le meilleur ouvert). Sinon, il suffirait de garder
-- des pets du monde 20 et de les vendre pour rouvrir toute la route d'un coup.
function GameData.getSellPrice(petId: string, tier: number?, maxWorld: number?): number
	local info = GameData.Pets[petId]
	if not info then
		return 0
	end
	local value = info.value
	if maxWorld then
		local part = VALUE_PARTS[info.rarity] or VALUE_PARTS.Celestial
		value = math.min(value, nice(commonValue(math.max(1, maxWorld)) * part))
	end
	local tierInfo = GameData.PetTiers[tier or 0] or GameData.PetTiers[0]
	return value * tierInfo.value
end

-- Vente rapide (« Quick Sell ») : seulement ces raretés, jamais un pet équipé ou fusionné.
GameData.QUICK_SELL = table.freeze({ "Common", "Rare", "Epic" })
function GameData.canQuickSell(petId: string, tier: number?, equipped: boolean): boolean
	local info = GameData.Pets[petId]
	return info ~= nil
		and not equipped
		and (tier or 0) == 0
		and table.find(GameData.QUICK_SELL, info.rarity) ~= nil
end

-- Multiplicateur de chance total : 1 + la somme des chances (en %) des pets équipés / 100.
function GameData.getLuckMultiplier(totalLuck: number): number
	return 1 + totalLuck / 100
end

-- Centre du Temple de Midas (sol) : le centre de sa falaise, dans le Red Canyon.
function GameData.getTemplePosition(): Vector3
	for _, world in GameData.Worlds do
		if world.index == GameData.TEMPLE_WORLD then
			return world.origin + GameData.TEMPLE_OFFSET
		end
	end
	return GameData.TEMPLE_OFFSET
end

-- Vrai pour un coffre qu'on peut sacrifier au temple : les coffres du monde 20.
function GameData.isTempleChest(chestId: string): boolean
	return chestId == GameData.getWorldChest(GameData.TEMPLE_KEY_WORLD).id
		or chestId == GameData.getMythicChest(GameData.TEMPLE_KEY_WORLD).id
end

------------------------------------------------------------------------
-- Ennemis (demande de Nephos du 20/12)
------------------------------------------------------------------------
-- Dans chaque monde de la route, chaque joueur qui porte un coffre a SON ennemi : il ne
-- poursuit que lui. Il va avec le biome (abeille dans la prairie, momie dans le désert, golem
-- de glace au glacier...). S'il attrape son joueur, il lui prend son coffre en un coup. Plus
-- rapide et plus gros à chaque monde. Personne ne meurt. Voir EnemySystem.
export type EnemyInfo = { name: string, kind: string, color: Color3, accent: Color3 }
local function enemy(name: string, kind: string, color: Color3, accent: Color3): EnemyInfo
	return { name = name, kind = kind, color = color, accent = accent }
end
GameData.Enemies = table.freeze({
	prairie = enemy("Angry Bee", "bee", rgb(255, 205, 40), rgb(40, 35, 45)),
	foret = enemy("Grumpy Stump", "stump", rgb(140, 95, 60), rgb(80, 170, 70)),
	plage = enemy("Sand Shark", "shark", rgb(120, 140, 165), rgb(250, 250, 255)),
	desert = enemy("Mummy", "mummy", rgb(235, 225, 195), rgb(120, 255, 200)),
	canyon = enemy("Canyon Scorpion", "scorpion", rgb(190, 80, 45), rgb(255, 200, 60)),
	neige = enemy("Evil Snowman", "snowman", rgb(245, 250, 255), rgb(255, 120, 40)),
	glacier = enemy("Ice Golem", "iceGolem", rgb(150, 215, 250), rgb(60, 140, 255)),
	marais = enemy("Bog Blob", "bogBlob", rgb(90, 150, 70), rgb(200, 255, 120)),
	champignons = enemy("Toxic Shroom", "shroom", rgb(220, 50, 90), rgb(255, 245, 235)),
	cristaux = enemy("Crystal Golem", "crystalGolem", rgb(160, 100, 235), rgb(220, 160, 255)),
	bonbons = enemy("Gummy Brute", "gummy", rgb(255, 80, 120), rgb(255, 230, 120)),
	ruines = enemy("Stone Guardian", "stoneGolem", rgb(170, 165, 140), rgb(80, 230, 230)),
	cendres = enemy("Ash Wraith", "ghost", rgb(70, 60, 65), rgb(255, 130, 40)),
	volcan = enemy("Magma Slime", "magmaBlob", rgb(50, 35, 35), rgb(255, 110, 30)),
	etoiles = enemy("Shadow Star", "star", rgb(60, 45, 120), rgb(255, 230, 90)),
	jungle = enemy("Angry Tiki", "tiki", rgb(160, 105, 55), rgb(80, 200, 90)),
	recif = enemy("Spiky Puffer", "puffer", rgb(255, 190, 70), rgb(255, 255, 255)),
	arcenciel = enemy("Storm Cloud", "cloud", rgb(90, 85, 120), rgb(255, 240, 80)),
	neon = enemy("Glitch Bot", "robot", rgb(60, 60, 80), rgb(0, 255, 220)),
	galaxie = enemy("Void Eye", "eye", rgb(30, 15, 50), rgb(190, 90, 255)),
} :: { [string]: EnemyInfo })

-- Force de l'ennemi du monde k (1 à 20). Demande de Nephos du 20/12 au soir : « l'ennemi
-- final doit être level 27 vitesse sur 30, tous les ennemis sont de plus en plus rapides et
-- surtout il t'enlève le coffre en un coup ». Sa vitesse = celle d'un joueur avec Running
-- Boots au niveau `level` (0 au monde 1, 27 au monde 20, sur 30 niveaux).
export type EnemyStats = {
	level: number, -- niveau de vitesse (comme l'amélioration Running Boots)
	speed: number, -- vitesse de course
	hits: number, -- coups pour prendre le coffre
	scale: number, -- taille du modèle
	reach: number, -- distance pour attraper son joueur
}
GameData.FINAL_ENEMY_LEVEL = 27
function GameData.getEnemyStats(k: number): EnemyStats
	local n = math.clamp(k, 1, GameData.WORLD_COUNT)
	local level =
		math.floor((n - 1) * GameData.FINAL_ENEMY_LEVEL / (GameData.WORLD_COUNT - 1) + 0.5)
	-- « Rien d'impossible, mais bien dur » : l'ennemi court comme un joueur Running Boots
	-- `level` qui porterait le coffre de ce monde avec Strong Arms au niveau prévu à ce
	-- stade (0 au monde 1, 25 au monde 20). Un joueur plus amélioré le distance un peu ; un
	-- joueur moins amélioré doit l'assommer au marteau ou garder son avance.
	local strength = math.floor((n - 1) * 25 / (GameData.WORLD_COUNT - 1) + 0.5)
	local chest = GameData.getWorldChest(n)
	return {
		level = level,
		speed = GameData.getWalkSpeed(level)
			* GameData.getCarrySpeedFactor(chest.id, GameData.NORMAL_SIZE, strength),
		hits = 1,
		scale = 1 + 0.035 * (n - 1),
		reach = 4.5 + 0.05 * (n - 1),
	}
end

return GameData
