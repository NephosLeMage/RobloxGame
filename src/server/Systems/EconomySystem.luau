--!strict
-- Revenu passif : chaque seconde, chaque joueur gagne le revenu de ses pets équipés
-- (doublé par le pass "Pièces x2" et par le boost x2).

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local TICK = 1 -- secondes entre deux gains

local EconomySystem = {}

function EconomySystem.start()
	while true do
		task.wait(TICK)
		for player, data in DataSystem.all() do
			local income = DataSystem.getEffectiveIncome(player, data) * TICK
			if income > 0 then
				data.coins += income
				data.totalEarned += income
				DataSystem.replicateCoins(player)
			end
			-- Quand le boost se termine, on met à jour l'affichage du revenu.
			if data.boostUntil ~= 0 and data.boostUntil <= os.time() then
				data.boostUntil = 0
				DataSystem.replicate(player)
			end
		end
	end
end

return EconomySystem
