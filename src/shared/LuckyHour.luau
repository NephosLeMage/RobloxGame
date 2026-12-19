--!strict
-- Événements de serveur (carte blanche de Nephos du 16/12, élargie le 19/12 : « faire plus de
-- trucs pour que les gens restent »). Toutes les 30 minutes, un événement de 5 minutes pour
-- tout le serveur, à tour de rôle :
--   - Lucky Hour : chance x2 (à l'heure pile, toutes les heures) ;
--   - Coin Rush : pièces des coffres x2 ;
--   - Egg Sale : œufs -30 % (œufs en pièces seulement).
-- Le même horaire dans tous les serveurs (heure du serveur Roblox). Le HUD montre le
-- prochain événement et son compte à rebours, et une annonce lance chaque événement.

local Workspace = game:GetService("Workspace")

local LuckyHour = {}

export type EventInfo = {
	id: string,
	name: string, -- nom affiché (HUD, annonces)
	effect: string, -- texte court de l'effet ("Luck x2")
	color: Color3,
}

LuckyHour.PERIOD = 30 * 60 -- un événement toutes les 30 minutes
LuckyHour.DURATION = 5 * 60 -- qui dure 5 minutes
LuckyHour.MULTIPLIER = 2 -- chance x2 (Lucky Hour)
LuckyHour.COIN_MULTIPLIER = 2 -- pièces x2 (Coin Rush)
LuckyHour.EGG_DISCOUNT = 0.3 -- œufs -30 % (Egg Sale)

local LUCK: EventInfo =
	{ id = "luck", name = "Lucky Hour", effect = "Luck x2", color = Color3.fromRGB(90, 200, 110) }
local COINS: EventInfo =
	{ id = "coins", name = "Coin Rush", effect = "Coins x2", color = Color3.fromRGB(235, 170, 30) }
local EGGS: EventInfo =
	{ id = "eggs", name = "Egg Sale", effect = "Eggs -30%", color = Color3.fromRGB(240, 110, 190) }
-- Ordre des créneaux : Lucky Hour à chaque heure pile, puis Coin Rush ou Egg Sale à la demie.
local ROTATION: { EventInfo } = { LUCK, COINS, LUCK, EGGS }
LuckyHour.Events = table.freeze({ LUCK, COINS, EGGS })

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- L'événement du créneau qui contient `at` (en cours ou à venir dans ce créneau).
local function slotEvent(at: number): EventInfo
	local slot = math.floor(at / LuckyHour.PERIOD)
	return ROTATION[slot % #ROTATION + 1]
end

-- L'événement en cours, ou nil.
function LuckyHour.current(at: number?): EventInfo?
	local t = at or now()
	if t % LuckyHour.PERIOD < LuckyHour.DURATION then
		return slotEvent(t)
	end
	return nil
end

-- Le prochain événement (celui du créneau suivant).
function LuckyHour.nextEvent(at: number?): EventInfo
	local t = at or now()
	return slotEvent(t + LuckyHour.PERIOD)
end

-- Un événement (n'importe lequel) est-il en cours ?
function LuckyHour.isActive(at: number?): boolean
	return LuckyHour.current(at) ~= nil
end

-- Secondes avant la fin (si un événement est en cours) ou avant le prochain (sinon).
function LuckyHour.secondsLeft(at: number?): number
	local phase = (at or now()) % LuckyHour.PERIOD
	if phase < LuckyHour.DURATION then
		return math.ceil(LuckyHour.DURATION - phase)
	end
	return math.ceil(LuckyHour.PERIOD - phase)
end

local function isEvent(id: string, at: number?): boolean
	local event = LuckyHour.current(at)
	return event ~= nil and event.id == id
end

-- Multiplicateur de chance en ce moment (1 hors Lucky Hour).
function LuckyHour.multiplier(at: number?): number
	return if isEvent("luck", at) then LuckyHour.MULTIPLIER else 1
end

-- Multiplicateur des pièces des coffres en ce moment (1 hors Coin Rush).
function LuckyHour.coinMultiplier(at: number?): number
	return if isEvent("coins", at) then LuckyHour.COIN_MULTIPLIER else 1
end

-- Facteur du prix des œufs en pièces (0,7 pendant Egg Sale, sinon 1).
function LuckyHour.eggPriceFactor(at: number?): number
	return if isEvent("eggs", at) then 1 - LuckyHour.EGG_DISCOUNT else 1
end

return LuckyHour
