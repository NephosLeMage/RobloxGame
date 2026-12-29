--!strict
-- La flèche des nouveaux joueurs (carte blanche du 29/12) : des chevrons dorés au sol et une
-- grosse flèche qui rebondit montrent où aller, à chaque étape du début (voir l'objectif du
-- HUD) : le premier œuf, un coffre, sa base, puis l'établi. Elle disparaît dès le premier coffre
-- ouvert. Tout est chez le joueur : les autres ne voient rien.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))

local HudController = require(script.Parent:WaitForChild("HudController"))

local COUNT = 7 -- chevrons au sol
local STEP = 4.5 -- studs entre deux chevrons
local FIRST = 5 -- le premier est à cette distance du joueur
local FLOW = 5 -- studs par seconde : ils avancent vers le but
local CLOSE = 9 -- plus près, il ne reste que la grosse flèche
local LIFT = 0.18 -- hauteur au-dessus du sol
local ARROW_HEIGHT = 8 -- hauteur de la grosse flèche au-dessus du but
local LOOK = 0.4 -- secondes entre deux recherches du but
local GOLD = Color3.fromRGB(255, 206, 60)

local player = Players.LocalPlayer
local at = Sculpt.at

local GuideController = {}

local folder: Folder
local chevrons: { Model } = {}
local arrow: Model

-- Une pièce de la flèche ne gêne personne : ni collision, ni rayon, ni ombre.
local LOOKS: Sculpt.Look = { neon = true, solid = false, shadow = false }

local function makeChevron(): Model
	local model = Sculpt.model("Chevron", nil)
	local k = Sculpt.new(model, CFrame.new(), 1, {})
	for _, side in { -1, 1 } do
		k:box(GOLD, 0.75, 0.14, 2.3, at(side * 0.72, side * 0.02, 0, 0, side * 45, 0), LOOKS)
	end
	model.PrimaryPart = nil
	model.WorldPivot = CFrame.new()
	return model
end

local function makeArrow(): Model
	local model = Sculpt.model("Fleche", nil)
	local k = Sculpt.new(model, CFrame.new(), 1, {})
	-- Pointe vers le bas, à l'origine.
	k:cone(GOLD, 3.4, 2.6, at(0, 2.6, 0, 180, 0, 0), 6, LOOKS)
	k:cyl(GOLD, 1.5, 2.8, at(0, 3.9, 0), LOOKS)
	k:cyl(Sculpt.light(GOLD, 0.5), 1.8, 0.4, at(0, 5.2, 0), LOOKS)
	model.PrimaryPart = nil
	model.WorldPivot = CFrame.new()
	return model
end

------------------------------------------------------------------------
-- Où aller
------------------------------------------------------------------------

local function eggSpot(): Vector3?
	local stand = GameData.getEggStand(GameData.getWorldEgg(1))
	return if stand then stand.Position else nil
end

-- Le coffre du monde 1 le plus proche. Trop loin, il n'est pas encore chargé : on montre alors
-- l'entrée du monde.
local function chestSpot(from: Vector3): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	local chests = Workspace:FindFirstChild("Coffres")
	local world = GameData.getRoadWorld(1)
	if chests and world then
		for _, model in chests:GetChildren() do
			if model:IsA("Model") and model:GetAttribute("Chest") then
				local position = model:GetPivot().Position
				local distance = (position - from).Magnitude
				if distance < bestDistance and GameData.isInWorld(world, position) then
					best = position
					bestDistance = distance
				end
			end
		end
	end
	if best then
		return best
	end
	return if world then world.origin - Vector3.new(0, 0, world.half - 45) else nil
end

-- Son établi (celui qui répond à la touche E), sinon le milieu de sa base.
local lastBase: Vector3? = nil
local function baseSpot(from: Vector3): Vector3?
	local bases = Workspace:FindFirstChild("Bases")
	if not bases then
		return lastBase
	end
	for _, base in bases:GetChildren() do
		if base:IsA("Model") and base:GetAttribute("OwnerUserId") == player.UserId then
			local best: Vector3? = nil
			local bestDistance = math.huge
			for _, prompt in CollectionService:GetTagged("BenchPrompt") do
				local part = prompt.Parent
				if
					prompt:IsA("ProximityPrompt")
					and prompt:GetAttribute("Active") ~= false
					and prompt:IsDescendantOf(base)
					and part
					and part:IsA("BasePart")
				then
					local distance = (part.Position - from).Magnitude
					if distance < bestDistance then
						best = part.Position
						bestDistance = distance
					end
				end
			end
			local floor = base.PrimaryPart
			lastBase = best or (if floor then floor.Position else lastBase)
			break
		end
	end
	return lastBase
end

local function findTarget(from: Vector3): Vector3?
	local step = HudController.getGuideStep()
	if step == 1 then
		return eggSpot()
	elseif step == 2 then
		return chestSpot(from)
	elseif step == 3 or step == 4 then
		return baseSpot(from)
	end
	return nil
end

------------------------------------------------------------------------
-- Dessin
------------------------------------------------------------------------

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

-- Hauteur du sol à cet endroit (rayon vers le bas), ou celle du joueur s'il n'y a rien.
local function groundAt(position: Vector3, feet: number): number
	local from = Vector3.new(position.X, feet + 6, position.Z)
	local hit = Workspace:Raycast(from, Vector3.new(0, -30, 0), params)
	return if hit then hit.Position.Y else feet
end

local shown = false
local function show(visible: boolean)
	if shown == visible then
		return
	end
	shown = visible
	folder.Parent = if visible then Workspace else nil
end

local function draw(root: BasePart, target: Vector3)
	local feet = root.Position.Y - 3
	local from = Vector3.new(root.Position.X, 0, root.Position.Z)
	local flat = Vector3.new(target.X, 0, target.Z) - from
	local distance = flat.Magnitude
	local now = os.clock()
	arrow:PivotTo(
		CFrame.new(target + Vector3.new(0, ARROW_HEIGHT + math.abs(math.sin(now * 4)) * 1.4, 0))
			* CFrame.Angles(0, now * 1.5, 0)
	)
	local direction = if distance > 0.1 then flat.Unit else Vector3.zAxis
	local slide = (now * FLOW) % STEP
	local last = FIRST + (COUNT - 1) * STEP
	for index, chevron in chevrons do
		local along = FIRST + (index - 1) * STEP + slide
		local place = from + direction * along
		-- Il apparaît près du joueur et s'efface au bout.
		local alpha = math.min((along - FIRST) / 3, (last + STEP - along) / 8, 1)
		local hidden = distance < CLOSE or along > distance - 3
		for _, part in chevron:GetChildren() do
			if part:IsA("BasePart") then
				part.Transparency = if hidden then 1 else 1 - math.clamp(alpha, 0, 1) * 0.85
			end
		end
		if not hidden then
			local y = groundAt(place, feet) + LIFT
			chevron:PivotTo(CFrame.lookAlong(Vector3.new(place.X, y, place.Z), direction))
		end
	end
end

function GuideController.start()
	folder = Instance.new("Folder")
	folder.Name = "Guide"
	for index = 1, COUNT do
		local chevron = makeChevron()
		chevron.Parent = folder
		chevrons[index] = chevron
	end
	arrow = makeArrow()
	arrow.Parent = folder

	local target: Vector3? = nil
	local lookedAt = 0
	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or not character then
			show(false)
			return
		end
		local now = os.clock()
		if now - lookedAt >= LOOK then
			lookedAt = now
			target = findTarget(root.Position)
			params.FilterDescendantsInstances = { character, folder }
		end
		if target then
			show(true)
			draw(root, target)
		else
			show(false)
		end
	end)
end

return GuideController
