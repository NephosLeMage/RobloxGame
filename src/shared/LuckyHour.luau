--!strict
-- Lucky Hour (carte blanche de Nephos du 16/12 : « que les gens restent le plus longtemps
-- possible ») : toutes les 30 minutes, 5 minutes de chance x2 pour tout le serveur. Le
-- même horaire dans tous les serveurs (heure du serveur Roblox) : à l'heure pile et à la
-- demie. Le HUD montre le compte à rebours, et une annonce lance l'événement.

local Workspace = game:GetService("Workspace")

local LuckyHour = {}

LuckyHour.PERIOD = 30 * 60 -- un événement toutes les 30 minutes
LuckyHour.DURATION = 5 * 60 -- qui dure 5 minutes
LuckyHour.MULTIPLIER = 2 -- chance x2

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- L'événement est-il en cours ?
function LuckyHour.isActive(at: number?): boolean
	return (at or now()) % LuckyHour.PERIOD < LuckyHour.DURATION
end

-- Secondes avant la fin (si en cours) ou avant le prochain (sinon).
function LuckyHour.secondsLeft(at: number?): number
	local phase = (at or now()) % LuckyHour.PERIOD
	if phase < LuckyHour.DURATION then
		return math.ceil(LuckyHour.DURATION - phase)
	end
	return math.ceil(LuckyHour.PERIOD - phase)
end

-- Multiplicateur de chance en ce moment (1 hors événement).
function LuckyHour.multiplier(at: number?): number
	return if LuckyHour.isActive(at) then LuckyHour.MULTIPLIER else 1
end

return LuckyHour
