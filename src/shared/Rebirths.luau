--!strict
-- Rebirth (carte blanche de Nephos du 29/12) : recommencer la route depuis le monde 1, en plus
-- fort. Avant, il n'y avait plus rien à faire une fois le monde 20 ouvert.
--
-- À chaque Rebirth, le joueur gagne POUR TOUJOURS +50 % de pièces, +10 % de chance et un peu de
-- vitesse. En échange, il perd ses pièces, ses mondes ouverts, les améliorations qui montent
-- vite, et les coffres posés sur ses établis (sinon un coffre du monde 20 rachèterait tout
-- d'un coup). Il garde tout le reste : pets, Index, niveau, décos, skins, achats Robux, et
-- les améliorations de sa base.
--
-- Le serveur décide et vérifie tout (RebirthSystem). La fenêtre est dans UIController.

local GameData = require(script.Parent:WaitForChild("GameData"))

local Rebirths = {}

Rebirths.COINS = 0.5 -- pièces en plus par Rebirth (0,5 = +50 %)
Rebirths.LUCK = 10 -- chance en plus (en %) par Rebirth
Rebirths.SPEED = 1 -- vitesse de marche en plus par Rebirth...
Rebirths.MAX_SPEED = 10 -- ... jusqu'à ce total
Rebirths.MAX = 50

-- Monde à ouvrir pour le premier Rebirth, puis un monde de plus à chaque fois.
Rebirths.FIRST_WORLD = 5
-- Quand il faut déjà le dernier monde, le prix en pièces fait la suite (x3 à chaque fois).
Rebirths.PRICE_GROWTH = 3

-- Améliorations gardées : celles qui changent la base ou les places. Les autres repartent à 0.
Rebirths.KEPT_UPGRADES = table.freeze({
	slots = true,
	benches = true,
	expand = true,
	casino = true,
	bag = true,
} :: { [string]: boolean })

-- Le monde qu'il faut avoir ouvert pour faire son prochain Rebirth (count = déjà faits).
function Rebirths.worldNeeded(count: number): number
	return math.min(GameData.WORLD_COUNT, Rebirths.FIRST_WORLD + count)
end

-- Pièces à payer pour le prochain Rebirth : rien tant qu'il reste un monde de plus à atteindre.
function Rebirths.price(count: number): number
	local extra = Rebirths.FIRST_WORLD + count - GameData.WORLD_COUNT
	if extra <= 0 then
		return 0
	end
	local last = GameData.getRoadWorld(GameData.WORLD_COUNT)
	return if last then last.unlockPrice * Rebirths.PRICE_GROWTH ^ (extra - 1) else 0
end

-- Peut-il le faire maintenant ?
function Rebirths.isReady(count: number, bestWorld: number, coins: number): boolean
	return count < Rebirths.MAX
		and bestWorld >= Rebirths.worldNeeded(count)
		and coins >= Rebirths.price(count)
end

-- Ce que donnent `count` Rebirths.
function Rebirths.coinMultiplier(count: number): number
	return 1 + Rebirths.COINS * count
end
function Rebirths.luck(count: number): number
	return Rebirths.LUCK * count
end
function Rebirths.speed(count: number): number
	return math.min(Rebirths.MAX_SPEED, Rebirths.SPEED * count)
end

-- Prix de revente d'un pet pour ce joueur (limité par son meilleur monde après un Rebirth).
function Rebirths.sellPrice(petId: string, tier: number?, count: number, bestWorld: number): number
	return GameData.getSellPrice(petId, tier, if count > 0 then bestWorld else nil)
end

-- « 1st, 2nd, 3rd, 4th... »
function Rebirths.ordinal(count: number): string
	local last = count % 10
	if count % 100 >= 11 and count % 100 <= 13 then
		return "th"
	end
	return if last == 1 then "st" elseif last == 2 then "nd" elseif last == 3 then "rd" else "th"
end

return table.freeze(Rebirths)
