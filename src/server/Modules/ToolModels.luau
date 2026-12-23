--!strict
-- Les objets que le joueur tient dans sa main (redessinés le 23/12), en Parts seulement.
-- CombatSystem s'occupe des coups ; ici, seulement le dessin.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local at = Sculpt.at

local ToolModels = {}

-- Le « Bonk Hammer » : un gros maillet de fête foraine. Manche en sucre d'orge avec sa poignée,
-- tête ronde à deux tampons, et une étoile dorée sur chaque face qui frappe.
-- Le manche s'appelle « Handle » (obligatoire pour Roblox) et la tête « Tete ».
function ToolModels.hammer(tool: Tool): BasePart
	local pink = Color3.fromRGB(255, 104, 178)
	local red = Color3.fromRGB(240, 60, 80)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.34, 3, 0.34)
	handle.Color = Sculpt.WHITE
	handle.Material = Enum.Material.SmoothPlastic
	handle.TopSurface = Enum.SurfaceType.Smooth
	handle.BottomSurface = Enum.SurfaceType.Smooth
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local k = Sculpt.new(tool, handle.CFrame, 1, { weld = handle, smooth = true, shine = 0.08 })
	-- Manche.
	k:cyl(Sculpt.WHITE, 0.5, 2.7, at(0, 0.1, 0))
	for i = 0, 2 do
		k:cyl(red, 0.55, 0.26, at(0, -0.25 + i * 0.5, 0, 0, 0, 20))
	end
	k:cyl(Sculpt.dark(red, 0.45), 0.62, 0.85, at(0, -1.02, 0))
	k:ball(Sculpt.GOLD, 0.78, at(0, -1.6, 0), Sculpt.METAL)
	k:cyl(Sculpt.GOLD, 0.82, 0.24, at(0, 0.98, 0), Sculpt.METAL)
	-- Tête : le tonneau, sa bande dorée, les deux tampons et leurs étoiles.
	local head = k:disc(pink, 1.72, 1.9, at(0, 1.85, 0), { shine = 0.12, name = "Tete" })
	k:disc(Sculpt.GOLD, 1.84, 0.34, at(0, 1.85, 0), Sculpt.METAL)
	for _, side in { -1, 1 } do
		local face = at(0, 1.85, 0, 0, if side < 0 then 0 else 180, 0)
		k:disc(Sculpt.light(pink, 0.35), 2.06, 0.5, face * at(0, 0, -0.98))
		k:disc(Sculpt.WHITE, 1.6, 0.16, face * at(0, 0, -1.27))
		k:star(Sculpt.GOLD, 1.3, 0.16, face * at(0, 0, -1.36), Sculpt.METAL)
	end
	return head
end

return ToolModels
