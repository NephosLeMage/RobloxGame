--!strict
-- Ce qui est réservé aux admins (étiquette « AdminOnly », ex. l'œuf caché de la pyramide)
-- est invisible chez les joueurs qui ne sont pas admins (demande de Nephos du 16/12 :
-- « cacher les trucs admin aux gens qui ne sont pas admins de HD Admin »).
-- Le serveur pose l'attribut IsAdmin (AdminSystem, rang HD Admin) et refuse de toute façon
-- les actions admin aux autres : ici, on ne fait que cacher.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer

local AdminController = {}

local function isAdmin(): boolean
	return player:GetAttribute("IsAdmin") == true
end

local function apply(root: Instance)
	local hide = not isAdmin()
	local items = root:GetDescendants()
	table.insert(items, root)
	for _, item in items do
		if item:IsA("BasePart") then
			item.LocalTransparencyModifier = if hide then 1 else 0
		elseif item:IsA("ProximityPrompt") then
			item.Enabled = not hide
		elseif item:IsA("BillboardGui") or item:IsA("SurfaceGui") then
			item.Enabled = not hide
		elseif item:IsA("ParticleEmitter") or item:IsA("Light") then
			item.Enabled = not hide
		end
	end
end

local function applyAll()
	for _, root in CollectionService:GetTagged("AdminOnly") do
		apply(root)
	end
end

function AdminController.start()
	CollectionService:GetInstanceAddedSignal("AdminOnly"):Connect(function(root)
		apply(root)
		-- Les pièces qui arrivent après (StreamingEnabled) sont cachées aussi.
		root.DescendantAdded:Connect(function()
			apply(root)
		end)
	end)
	for _, root in CollectionService:GetTagged("AdminOnly") do
		root.DescendantAdded:Connect(function()
			apply(root)
		end)
	end
	applyAll()
	player:GetAttributeChangedSignal("IsAdmin"):Connect(applyAll)
end

return AdminController
