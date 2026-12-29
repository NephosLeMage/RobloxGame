--!strict
-- La fête du Nouvel An (29/12) : des feux d'artifice au-dessus de la ville, du 31 décembre à
-- midi au 2 janvier à midi (heure UTC), et un code cadeau (server/Modules/Codes).
-- Pour la voir à un autre moment : la commande admin !newyear (attribut NewYear de Workspace).

local Workspace = game:GetService("Workspace")

local NewYear = {}

NewYear.CODE = "NEWYEAR2027"
NewYear.START = 1798718400 -- 31/12/2026 12:00 UTC
NewYear.FINISH = 1798891200 -- 02/01/2027 12:00 UTC

function NewYear.isOn(): boolean
	if Workspace:GetAttribute("NewYear") == true then
		return true
	end
	local now = Workspace:GetServerTimeNow()
	return now >= NewYear.START and now < NewYear.FINISH
end

return table.freeze(NewYear)
