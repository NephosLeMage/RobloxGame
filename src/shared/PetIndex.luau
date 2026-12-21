--!strict
-- Index des pets (demande de Nephos du 15/12, 18 h 46 : « faire un index »).
-- Un carnet de collection : chaque pet obtenu au moins une fois est « découvert » pour
-- toujours (même vendu ou fusionné). Chaque pet découvert donne +1 % de chance, et des
-- paliers (5 %, 10 %... 100 % des pets) donnent une récompense à prendre dans la fenêtre.

local GameData = require(script.Parent:WaitForChild("GameData"))
local Rewards = require(script.Parent:WaitForChild("Rewards"))

local PetIndex = {}

-- Chance en plus (en %) pour chaque pet découvert.
PetIndex.LUCK_PER_PET = 1

-- Pets qu'on n'obtient qu'avec des Robux (starter pack, Premium Pass, monde VIP). Ils sont
-- dans l'Index, dans la partie « Bonus », mais aucun palier ne les demande : on peut tout
-- finir sans payer.
PetIndex.BONUS = table.freeze({
	etoilou = true,
	lionroyal = true,
	nuageon = true,
	angelo = true,
	astralis = true,
	agneauhalo = true,
	-- Pets Dominus des œufs Robux (21/12)
	dominuspierre = true,
	dominusgivre = true,
	dominusemeraude = true,
	dominusombre = true,
	dominusdore = true,
	dominuscramoisi = true,
	dominuscristal = true,
	dominusvide = true,
	dominusarcenciel = true,
	dominusrobux = true,
} :: { [string]: boolean })

-- Parties de l'Index, dans l'ordre. Le pet troll (rareté « Levy ») va avec les Secrets.
PetIndex.SECTIONS = table.freeze({
	"Common",
	"Rare",
	"Epic",
	"Legendary",
	"Exclusive",
	"Secret",
	"Celestial",
	"Bonus",
})

function PetIndex.sectionOf(petId: string): string
	if PetIndex.BONUS[petId] then
		return "Bonus"
	end
	local rarity = GameData.Pets[petId].rarity
	if rarity == "Levy" then
		return "Secret"
	end
	return rarity
end

-- Pet réservé aux admins (le pet troll Levy, donné seulement par la fenêtre Admin) : jamais
-- demandé par un palier. Depuis le 20/12 (demande de Nephos), il n'est plus du tout dans
-- l'Index : on ne le trouve nulle part dans le jeu.
function PetIndex.isAdminPet(petId: string): boolean
	local pet = GameData.Pets[petId]
	return pet ~= nil and pet.rarity == "Levy"
end

-- Tous les pets, partie par partie, du plus faible au plus fort (= dans l'ordre de la route).
local order: { string } = {}
for petId in GameData.Pets do
	if not PetIndex.isAdminPet(petId) then
		table.insert(order, petId)
	end
end
local sectionRank: { [string]: number } = {}
for rank, name in PetIndex.SECTIONS do
	sectionRank[name] = rank
end
table.sort(order, function(a, b)
	local sa, sb = sectionRank[PetIndex.sectionOf(a)], sectionRank[PetIndex.sectionOf(b)]
	if sa ~= sb then
		return sa < sb
	end
	local la, lb = GameData.Pets[a].luck, GameData.Pets[b].luck
	if la ~= lb then
		return la < lb
	end
	return GameData.Pets[a].name < GameData.Pets[b].name
end)
PetIndex.Order = table.freeze(order)

-- Nombre de pets qu'on peut avoir sans payer (le dernier palier).
local freeTotal = 0
for _, petId in order do
	if not PetIndex.BONUS[petId] and not PetIndex.isAdminPet(petId) then
		freeTotal += 1
	end
end
PetIndex.FREE_TOTAL = freeTotal

export type Milestone = {
	count: number, -- pets découverts pour prendre la récompense
	reward: Rewards.RewardInfo,
}

local function r(kind: string, amount: number): Rewards.RewardInfo
	return { kind = kind, amount = amount, pet = nil }
end

-- Paliers en part des pets gratuits, avec leur récompense.
local STEPS: { { share: number, reward: Rewards.RewardInfo } } = {
	{ share = 0.05, reward = r("coins", 10) },
	{ share = 0.1, reward = r("boost", 15) },
	{ share = 0.2, reward = r("spin", 1) },
	{ share = 0.3, reward = r("coins", 30) },
	{ share = 0.4, reward = r("deco", 1) },
	{ share = 0.5, reward = r("spin", 2) },
	{ share = 0.6, reward = r("boost", 60) },
	{ share = 0.7, reward = r("coins", 60) },
	{ share = 0.85, reward = r("spin", 3) },
	{ share = 1, reward = r("spin", 5) },
}
local milestones: { Milestone } = {}
local last = 0
for _, step in STEPS do
	local count = math.max(3, math.floor(freeTotal * step.share + 0.5))
	if step.share >= 1 then
		count = freeTotal
	end
	if count > last then
		table.insert(milestones, { count = count, reward = step.reward })
		last = count
	end
end
PetIndex.Milestones = milestones

-- Nombre de pets découverts.
function PetIndex.count(index: { [string]: boolean }): number
	local n = 0
	for petId, found in index do
		if found and GameData.Pets[petId] then
			n += 1
		end
	end
	return n
end

function PetIndex.luck(index: { [string]: boolean }): number
	return PetIndex.count(index) * PetIndex.LUCK_PER_PET
end

return PetIndex
