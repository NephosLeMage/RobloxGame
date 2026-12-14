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
	income: number, -- pièces par seconde quand le pet est équipé
	color: Color3,
}

export type Drop = {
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
	-- Si présent : la récompense vaut au moins ce nombre de secondes de revenu du joueur.
	-- Utile pour un coffre qui reste intéressant à tous les niveaux (monde VIP).
	incomeSeconds: number?,
	itemChance: number, -- chance (0 à 1) d'obtenir un pet au lieu des pièces
	drops: { Drop },
	-- true = le pet vient du meilleur œuf du joueur (coffre légendaire acheté en Robux).
	dynamic: boolean?,
}

export type EggInfo = {
	id: string,
	name: string,
	world: string,
	price: number,
	color: Color3,
	drops: { Drop },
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
	origin: Vector3, -- centre du monde (les mondes sont très loin les uns des autres)
	half: number, -- le monde va de -half à +half autour du centre
	unlockPrice: number, -- pièces pour débloquer le portail (0 = débloqué d'office)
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

-- Pièces au tout premier lancement (de quoi ouvrir un premier œuf).
GameData.STARTING_COINS = 100
-- Nombre de pets équipés au départ (l'amélioration "Place de pet" en ajoute).
GameData.BASE_EQUIPPED = 3
-- Taille maximum de l'inventaire de pets.
GameData.MAX_INVENTORY = 60
-- Un pet vendu rapporte son revenu par seconde multiplié par ce nombre.
GameData.SELL_MULTIPLIER = 20
-- Vitesse de marche normale d'un personnage Roblox.
GameData.BASE_WALK_SPEED = 16

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

GameData.Rarities = table.freeze({
	["Commun"] = { order = 1, color = rgb(200, 200, 200) },
	["Rare"] = { order = 2, color = rgb(80, 160, 255) },
	["Épique"] = { order = 3, color = rgb(180, 90, 255) },
	["Légendaire"] = { order = 4, color = rgb(255, 190, 40) },
} :: { [string]: RarityInfo })

------------------------------------------------------------------------
-- Pets
------------------------------------------------------------------------

local function pet(name: string, rarity: string, income: number, color: Color3): PetInfo
	return { name = name, rarity = rarity, income = income, color = color }
end

GameData.Pets = table.freeze({
	-- Monde principal
	gloupi = pet("Gloupi", "Commun", 1, rgb(90, 200, 255)),
	brindille = pet("Brindille", "Commun", 2, rgb(140, 200, 90)),
	pompon = pet("Pompon", "Rare", 5, rgb(255, 170, 200)),
	trefle = pet("Trèfle", "Épique", 15, rgb(60, 210, 110)),
	feuillu = pet("Feuillu", "Commun", 8, rgb(70, 150, 70)),
	noisette = pet("Noisette", "Commun", 12, rgb(190, 130, 70)),
	hibou = pet("Hiboulou", "Rare", 30, rgb(160, 120, 90)),
	cerfou = pet("Cerfou", "Épique", 90, rgb(220, 160, 100)),
	scarabee = pet("Scarabée", "Commun", 60, rgb(60, 180, 170)),
	cactou = pet("Cactou", "Rare", 120, rgb(110, 190, 80)),
	mirage = pet("Mirage", "Épique", 350, rgb(255, 210, 140)),
	pharaon = pet("Pharaon", "Légendaire", 1200, rgb(250, 200, 60)),
	flocon = pet("Flocon", "Commun", 500, rgb(210, 240, 255)),
	pingou = pet("Pingou", "Rare", 1000, rgb(70, 90, 140)),
	yetou = pet("Yétou", "Épique", 3000, rgb(235, 245, 255)),
	aurore = pet("Aurore", "Légendaire", 10000, rgb(120, 255, 200)),
	-- Vallée des champignons
	spora = pet("Spora", "Commun", 4000, rgb(240, 120, 160)),
	morille = pet("Morille", "Rare", 8000, rgb(190, 140, 90)),
	lumicelle = pet("Lumicelle", "Épique", 20000, rgb(150, 255, 230)),
	fongus = pet("Fongus Roi", "Légendaire", 60000, rgb(230, 60, 80)),
	gemmy = pet("Gemmy", "Rare", 30000, rgb(200, 120, 255)),
	prisma = pet("Prisma", "Épique", 80000, rgb(255, 140, 250)),
	cristallo = pet("Cristallo", "Légendaire", 250000, rgb(140, 250, 255)),
	-- Terres de lave
	braisou = pet("Braisou", "Rare", 300000, rgb(255, 120, 50)),
	magmo = pet("Magmo", "Épique", 800000, rgb(200, 50, 30)),
	volcanou = pet("Volcanou", "Légendaire", 2500000, rgb(255, 80, 40)),
	dracou = pet("Dracou", "Épique", 3000000, rgb(120, 40, 40)),
	pyros = pet("Pyros", "Légendaire", 9000000, rgb(255, 170, 30)),
	solaria = pet("Solaria", "Légendaire", 25000000, rgb(255, 230, 90)),
	-- Jardin céleste (VIP), aussi trouvables dans les coffres de lave
	nuageon = pet("Nuageon", "Rare", 2000, rgb(250, 250, 255)),
	angelo = pet("Angelo", "Épique", 6000, rgb(255, 240, 180)),
	astralis = pet("Astralis", "Légendaire", 20000, rgb(110, 90, 230)),
	-- Starter pack
	etoilou = pet("Étoilou", "Épique", 50, rgb(255, 225, 90)),
} :: { [string]: PetInfo })

------------------------------------------------------------------------
-- Œufs (à acheter avec des pièces, posés sur la place de chaque monde)
------------------------------------------------------------------------

GameData.Eggs = table.freeze({
	{
		id = "prairie",
		name = "Œuf de prairie",
		world = "principal",
		price = 100,
		color = rgb(150, 230, 110),
		drops = {
			{ pet = "gloupi", weight = 50 },
			{ pet = "brindille", weight = 35 },
			{ pet = "pompon", weight = 13 },
			{ pet = "trefle", weight = 2 },
		},
	},
	{
		id = "foret",
		name = "Œuf de forêt",
		world = "principal",
		price = 1500,
		color = rgb(90, 170, 90),
		drops = {
			{ pet = "feuillu", weight = 50 },
			{ pet = "noisette", weight = 30 },
			{ pet = "hibou", weight = 17 },
			{ pet = "cerfou", weight = 3 },
		},
	},
	{
		id = "sable",
		name = "Œuf des sables",
		world = "principal",
		price = 20000,
		color = rgb(250, 215, 130),
		drops = {
			{ pet = "scarabee", weight = 50 },
			{ pet = "cactou", weight = 35 },
			{ pet = "mirage", weight = 14 },
			{ pet = "pharaon", weight = 1 },
		},
	},
	{
		id = "givre",
		name = "Œuf de givre",
		world = "principal",
		price = 300000,
		color = rgb(200, 235, 255),
		drops = {
			{ pet = "flocon", weight = 50 },
			{ pet = "pingou", weight = 35 },
			{ pet = "yetou", weight = 14 },
			{ pet = "aurore", weight = 1 },
		},
	},
	{
		id = "spore",
		name = "Œuf à spores",
		world = "champignons",
		price = 3000000,
		color = rgb(240, 130, 180),
		drops = {
			{ pet = "spora", weight = 50 },
			{ pet = "morille", weight = 35 },
			{ pet = "lumicelle", weight = 14 },
			{ pet = "fongus", weight = 1 },
		},
	},
	{
		id = "amethyste",
		name = "Œuf d'améthyste",
		world = "champignons",
		price = 25000000,
		color = rgb(190, 120, 255),
		drops = {
			{ pet = "gemmy", weight = 60 },
			{ pet = "prisma", weight = 35 },
			{ pet = "cristallo", weight = 5 },
		},
	},
	{
		id = "braise",
		name = "Œuf de braise",
		world = "lave",
		price = 200000000,
		color = rgb(255, 110, 50),
		drops = {
			{ pet = "braisou", weight = 60 },
			{ pet = "magmo", weight = 35 },
			{ pet = "volcanou", weight = 5 },
		},
	},
	{
		id = "dragon",
		name = "Œuf du dragon",
		world = "lave",
		price = 1500000000,
		color = rgb(140, 30, 40),
		drops = {
			{ pet = "dracou", weight = 70 },
			{ pet = "pyros", weight = 27 },
			{ pet = "solaria", weight = 3 },
		},
	},
	{
		id = "celeste",
		name = "Œuf céleste",
		world = "vip",
		price = 500000,
		color = rgb(255, 245, 200),
		drops = {
			{ pet = "nuageon", weight = 55 },
			{ pet = "angelo", weight = 40 },
			{ pet = "astralis", weight = 5 },
		},
	},
} :: { EggInfo })

function GameData.getEgg(eggId: string): EggInfo?
	for _, egg in GameData.Eggs do
		if egg.id == eggId then
			return egg
		end
	end
	return nil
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
-- Coffres (dans les zones des mondes, à ramener à la base)
------------------------------------------------------------------------

local function chest(info: ChestInfo): ChestInfo
	return info
end

GameData.Chests = table.freeze({
	bois = chest({
		id = "bois",
		name = "Coffre en bois",
		color = rgb(170, 115, 65),
		crackTime = 10,
		coinsMin = 150,
		coinsMax = 400,
		itemChance = 0.15,
		drops = { { pet = "pompon", weight = 80 }, { pet = "trefle", weight = 20 } },
	}),
	fer = chest({
		id = "fer",
		name = "Coffre en fer",
		color = rgb(165, 175, 190),
		crackTime = 30,
		coinsMin = 1500,
		coinsMax = 4000,
		itemChance = 0.15,
		drops = { { pet = "hibou", weight = 75 }, { pet = "cerfou", weight = 25 } },
	}),
	["or"] = chest({
		id = "or",
		name = "Coffre en or",
		color = rgb(255, 200, 50),
		crackTime = 60,
		coinsMin = 15000,
		coinsMax = 40000,
		itemChance = 0.15,
		drops = { { pet = "mirage", weight = 85 }, { pet = "pharaon", weight = 15 } },
	}),
	cristal = chest({
		id = "cristal",
		name = "Coffre de cristal",
		color = rgb(150, 225, 255),
		crackTime = 120,
		coinsMin = 150000,
		coinsMax = 400000,
		itemChance = 0.12,
		drops = { { pet = "yetou", weight = 85 }, { pet = "aurore", weight = 15 } },
	}),
	champignon = chest({
		id = "champignon",
		name = "Coffre champignon",
		color = rgb(235, 80, 110),
		crackTime = 90,
		coinsMin = 1500000,
		coinsMax = 4000000,
		itemChance = 0.12,
		drops = { { pet = "lumicelle", weight = 85 }, { pet = "fongus", weight = 15 } },
	}),
	amethyste = chest({
		id = "amethyste",
		name = "Coffre d'améthyste",
		color = rgb(170, 100, 240),
		crackTime = 150,
		coinsMin = 12000000,
		coinsMax = 30000000,
		itemChance = 0.12,
		drops = { { pet = "prisma", weight = 85 }, { pet = "cristallo", weight = 15 } },
	}),
	magma = chest({
		id = "magma",
		name = "Coffre de magma",
		color = rgb(255, 100, 40),
		crackTime = 180,
		coinsMin = 100000000,
		coinsMax = 250000000,
		itemChance = 0.12,
		drops = {
			{ pet = "magmo", weight = 60 },
			{ pet = "volcanou", weight = 10 },
			{ pet = "angelo", weight = 25 },
			{ pet = "astralis", weight = 5 },
		},
	}),
	dragon = chest({
		id = "dragon",
		name = "Coffre du dragon",
		color = rgb(110, 30, 40),
		crackTime = 240,
		coinsMin = 700000000,
		coinsMax = 1800000000,
		itemChance = 0.1,
		drops = { { pet = "pyros", weight = 85 }, { pet = "solaria", weight = 15 } },
	}),
	celeste = chest({
		id = "celeste",
		name = "Coffre céleste",
		color = rgb(255, 235, 150),
		crackTime = 60,
		coinsMin = 50000,
		coinsMax = 100000,
		incomeSeconds = 600, -- au moins 10 minutes de revenu
		itemChance = 0.15,
		drops = { { pet = "angelo", weight = 85 }, { pet = "astralis", weight = 15 } },
	}),
	legendaire = chest({
		id = "legendaire",
		name = "Coffre légendaire",
		color = rgb(255, 170, 40),
		crackTime = 30,
		coinsMin = 100000,
		coinsMax = 300000,
		incomeSeconds = 1800, -- au moins 30 minutes de revenu
		itemChance = 0.35,
		drops = {},
		dynamic = true,
	}),
} :: { [string]: ChestInfo })

------------------------------------------------------------------------
-- Mondes et zones
------------------------------------------------------------------------

GameData.Worlds = table.freeze({
	{
		id = "principal",
		name = "Monde des coffres",
		origin = Vector3.zero,
		half = 1200,
		unlockPrice = 0,
		vip = false,
		portalColor = rgb(120, 220, 120),
		zones = {
			{
				id = "prairie",
				name = "Prairie",
				minDistance = 0,
				maxDistance = 300,
				chest = "bois",
				chestCount = 12,
				groundColor = rgb(125, 215, 95),
			},
			{
				id = "foret",
				name = "Forêt",
				minDistance = 300,
				maxDistance = 600,
				chest = "fer",
				chestCount = 14,
				groundColor = rgb(80, 175, 80),
			},
			{
				id = "desert",
				name = "Désert",
				minDistance = 600,
				maxDistance = 900,
				chest = "or",
				chestCount = 14,
				groundColor = rgb(245, 215, 140),
			},
			{
				id = "neige",
				name = "Montagnes enneigées",
				minDistance = 900,
				maxDistance = 1200,
				chest = "cristal",
				chestCount = 10,
				groundColor = rgb(235, 245, 255),
			},
		},
	},
	{
		id = "champignons",
		name = "Vallée des champignons",
		origin = Vector3.new(6000, 0, 0),
		half = 600,
		unlockPrice = 2000000,
		vip = false,
		portalColor = rgb(240, 110, 200),
		zones = {
			{
				id = "clairiere",
				name = "Clairière rose",
				minDistance = 0,
				maxDistance = 300,
				chest = "champignon",
				chestCount = 12,
				groundColor = rgb(240, 160, 210),
			},
			{
				id = "grotte",
				name = "Grotte d'améthyste",
				minDistance = 300,
				maxDistance = 600,
				chest = "amethyste",
				chestCount = 12,
				groundColor = rgb(150, 110, 220),
			},
		},
	},
	{
		id = "lave",
		name = "Terres de lave",
		origin = Vector3.new(-6000, 0, 0),
		half = 600,
		unlockPrice = 150000000,
		vip = false,
		portalColor = rgb(255, 110, 40),
		zones = {
			{
				id = "cendres",
				name = "Plaines de cendre",
				minDistance = 0,
				maxDistance = 300,
				chest = "magma",
				chestCount = 12,
				groundColor = rgb(95, 80, 80),
			},
			{
				id = "volcan",
				name = "Cœur du volcan",
				minDistance = 300,
				maxDistance = 600,
				chest = "dragon",
				chestCount = 10,
				groundColor = rgb(60, 45, 45),
			},
		},
	},
	{
		id = "vip",
		name = "Jardin céleste VIP",
		origin = Vector3.new(0, 0, 6000),
		half = 400,
		unlockPrice = 0,
		vip = true,
		portalColor = rgb(255, 215, 70),
		zones = {
			{
				id = "nuages",
				name = "Jardin céleste",
				minDistance = 0,
				maxDistance = 400,
				chest = "celeste",
				chestCount = 14,
				groundColor = rgb(255, 245, 215),
			},
		},
	},
} :: { WorldInfo })

function GameData.getWorld(worldId: string): WorldInfo?
	for _, world in GameData.Worlds do
		if world.id == worldId then
			return world
		end
	end
	return nil
end

-- Distance "carrée" au centre d'un monde : chaque monde est fait de carrés emboîtés.
function GameData.distanceFromCenter(world: WorldInfo, position: Vector3): number
	local offset = position - world.origin
	return math.max(math.abs(offset.X), math.abs(offset.Z))
end

-- Le monde et la zone où se trouve une position (ou nil).
function GameData.getZoneAt(position: Vector3): (WorldInfo?, ZoneInfo?)
	for _, world in GameData.Worlds do
		local distance = GameData.distanceFromCenter(world, position)
		if distance < world.half + 100 then
			for _, zone in world.zones do
				if distance >= zone.minDistance and distance < zone.maxDistance then
					return world, zone
				end
			end
			return world, nil
		end
	end
	return nil, nil
end

-- Le meilleur œuf auquel le joueur a accès (canEnter dit si un monde est accessible).
-- Sert aux œufs Robux et au coffre légendaire : ils restent utiles à tous les niveaux.
-- Passages dans les falaises au bord des mondes : le monde principal en a un vers chaque
-- autre monde, et chaque autre monde en a un vers le monde principal. Le passage est
-- sur le côté qui regarde vers le monde visé (direction = +X, -X, +Z ou -Z).
export type GateInfo = { target: WorldInfo, direction: Vector3 }

function GameData.getGates(world: WorldInfo): { GateInfo }
	local main = GameData.Worlds[1]
	local gates: { GateInfo } = {}
	for _, other in GameData.Worlds do
		if other ~= world and (world == main or other == main) then
			local delta = other.origin - world.origin
			local direction = if math.abs(delta.X) >= math.abs(delta.Z)
				then Vector3.new(math.sign(delta.X), 0, 0)
				else Vector3.new(0, 0, math.sign(delta.Z))
			table.insert(gates, { target = other, direction = direction })
		end
	end
	return gates
end

function GameData.getBestEgg(canEnter: (WorldInfo) -> boolean): EggInfo
	local best = GameData.Eggs[1]
	for _, egg in GameData.Eggs do
		local world = GameData.getWorld(egg.world)
		if world and canEnter(world) and egg.price > best.price then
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
		id = "crack",
		name = "Craquage rapide",
		description = "-10 % de temps pour craquer un coffre",
		maxLevel = 5,
		basePrice = 500,
		priceGrowth = 4,
	},
	{
		id = "speed",
		name = "Bottes de course",
		description = "+3 de vitesse de marche",
		maxLevel = 5,
		basePrice = 300,
		priceGrowth = 3,
	},
	{
		id = "slots",
		name = "Place de pet",
		description = "+1 pet équipé en même temps",
		maxLevel = 3,
		basePrice = 5000,
		priceGrowth = 20,
	},
	{
		id = "treasure",
		name = "Trésor brillant",
		description = "+25 % de pièces dans les coffres",
		maxLevel = 5,
		basePrice = 1000,
		priceGrowth = 5,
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
function GameData.getCrackTime(chestInfo: ChestInfo, crackLevel: number): number
	return math.ceil(chestInfo.crackTime * (1 - 0.1 * crackLevel))
end

function GameData.getWalkSpeed(speedLevel: number): number
	return GameData.BASE_WALK_SPEED + 3 * speedLevel
end

-- slotsPass : le joueur a le Game Pass "Places de pets +3".
function GameData.getMaxEquipped(slotsLevel: number, slotsPass: boolean?): number
	return GameData.BASE_EQUIPPED + slotsLevel + (if slotsPass then 3 else 0)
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
