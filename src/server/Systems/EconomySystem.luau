--!strict
-- Revenu passif : chaque seconde, chaque joueur gagne le revenu de ses pets équipés.

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local TICK = 1 -- secondes entre deux gains

local EconomySystem = {}

function EconomySystem.start()
	while true do
		task.wait(TICK)
		for player, data in DataSystem.all() do
			local income = DataSystem.getIncome(data) * TICK
			if income > 0 then
				data.coins += income
				data.totalEarned += income
				DataSystem.replicateCoins(player)
			end
		end
	end
end

return EconomySystem
