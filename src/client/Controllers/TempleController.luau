--!strict
-- Temple de Midas (monde 20, voir TempleSystem côté serveur) :
-- - la porte devient traversable pour SON joueur quand il l'a ouverte (attribut TempleOpen) ;
-- - un pet Midas Cursed tourne sur le présentoir (on voit la rareté dans le temple) ;
-- - l'autel des coffres montre ses offrandes (attribut TempleOffering).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))

local PetFollowController = require(script.Parent:WaitForChild("PetFollowController"))

local SHOWCASE_PET = "cosmos" -- le pet exposé (Cosmo Drake, le Celestial du monde 20)

local TempleController = {}

local player = Players.LocalPlayer
local doors: { BasePart } = {}
local prompts: { ProximityPrompt } = {}

local function isOpen(): boolean
	return player:GetAttribute("TempleOpen") == true
end

local function refresh()
	local open = isOpen()
	for _, door in doors do
		-- Changé seulement chez ce joueur : les autres voient et touchent toujours le mur.
		door.CanCollide = not open
		door.Transparency = if open then 0.7 else 0.45
	end
	local offering = player:GetAttribute("TempleOffering")
	for _, prompt in prompts do
		prompt.ObjectText =
			`Offerings: {if typeof(offering) == "number" then offering else 0}/{GameData.TEMPLE_MAX_OFFERING}`
	end
end

local function addShowcase(anchor: Instance)
	if not anchor:IsA("BasePart") then
		return
	end
	local model = PetFollowController.buildPreview(SHOWCASE_PET, GameData.MIDAS_TIER)
	if not model then
		return
	end
	model:ScaleTo(1.3) -- 2.2 dépassait du toit et du mur (test du 19/12)
	model.Parent = anchor
	local base = anchor.CFrame
	local _, size = model:GetBoundingBox()
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		if not model.Parent or not anchor.Parent then
			connection:Disconnect()
			model:Destroy()
			return
		end
		local t = os.clock() - start
		model:PivotTo(
			base
				* CFrame.new(0, size.Y / 2 + 0.6 + math.sin(t * 2) * 0.3, 0)
				* CFrame.Angles(0, t * 0.8, 0)
		)
	end)
end

function TempleController.start()
	local function watch(tag: string, onAdded: (Instance) -> ())
		CollectionService:GetInstanceAddedSignal(tag):Connect(onAdded)
		for _, instance in CollectionService:GetTagged(tag) do
			task.spawn(onAdded, instance)
		end
	end
	watch("TempleDoor", function(instance)
		if instance:IsA("BasePart") then
			table.insert(doors, instance)
			refresh()
		end
	end)
	CollectionService:GetInstanceRemovedSignal("TempleDoor"):Connect(function(instance)
		local index = table.find(doors, instance :: any)
		if index then
			table.remove(doors, index)
		end
	end)
	watch("TempleChestPrompt", function(instance)
		if instance:IsA("ProximityPrompt") then
			table.insert(prompts, instance)
			refresh()
		end
	end)
	CollectionService:GetInstanceRemovedSignal("TempleChestPrompt"):Connect(function(instance)
		local index = table.find(prompts, instance :: any)
		if index then
			table.remove(prompts, index)
		end
	end)
	watch("MidasShowcase", addShowcase)
	player:GetAttributeChangedSignal("TempleOpen"):Connect(refresh)
	player:GetAttributeChangedSignal("TempleOffering"):Connect(refresh)
end

return TempleController
