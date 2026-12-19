--!strict
-- Revenu passif : chaque seconde, chaque joueur gagne le revenu des coffres qui craquent
-- sur ses établis (avec "Shiny Treasure", le pass "Pièces x2" et le boost x2).

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local TICK = 1 -- secondes entre deux gains

local EconomySystem = {}

function EconomySystem.start()
	while true do
		task.wait(TICK)
		for player, data in DataSystem.all() do
			local perSecond = DataSystem.getEffectiveIncome(player, data)
			local income = perSecond * TICK
			if income > 0 then
				data.coins += income
				data.totalEarned += income
				DataSystem.replicateCoins(player)
			end
			-- Un coffre qui finit de craquer arrête de rapporter : on met l'affichage à jour.
			if player:GetAttribute("Income") ~= perSecond then
				player:SetAttribute("Income", perSecond)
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
