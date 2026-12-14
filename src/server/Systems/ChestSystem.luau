--!strict
-- Les coffres dans le monde : ils apparaissent dans les zones, le joueur les ramasse
-- (touche E), les porte au-dessus de sa tête, et les ramène à sa base (voir BaseSystem).
-- S'il meurt en route, le coffre est perdu (un autre réapparaît ailleurs).
-- En portant un coffre, on marche un peu moins vite (sauf avec le pass "Porteur VIP").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local WorldSystem = require(script.Parent:WaitForChild("WorldSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))
local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local RESPAWN_DELAY = 8 -- secondes avant qu'un nouveau coffre réapparaisse
local PICKUP_RANGE = 15 -- distance max (vérifiée par le serveur)
local SAFE_RADIUS = 190 -- pas de coffre trop près des bases

local ChestSystem = {}

type Carried = { chest: string, model: Model }

local random = Random.new()
local carrying: { [Player]: Carried } = {}
local chestFolder: Folder

-- Fabrique le modèle 3D d'un coffre (utilisé aussi par BaseSystem sur l'établi).
function ChestSystem.buildChestModel(chestId: string): Model
	local info = GameData.Chests[chestId]
	local model = Instance.new("Model")
	model.Name = info.name

	local body = Instance.new("Part")
	body.Name = "Corps"
	body.Size = Vector3.new(4, 2.6, 3)
	body.Color = info.color
	body.Material = Enum.Material.Plastic
	body.Anchored = true
	body.Parent = model

	local lid = Instance.new("Part")
	lid.Name = "Couvercle"
	lid.Size = Vector3.new(4.2, 1, 3.2)
	lid.Color = info.color:Lerp(Color3.new(0, 0, 0), 0.25)
	lid.Material = body.Material
	lid.CFrame = body.CFrame * CFrame.new(0, 1.8, 0)
	lid.Anchored = true
	lid.TopSurface = Enum.SurfaceType.Studs
	lid.Parent = model

	local lock = Instance.new("Part")
	lock.Name = "Cadenas"
	lock.Size = Vector3.new(0.9, 1.1, 0.4)
	lock.Color = Color3.fromRGB(255, 215, 80)
	lock.Material = Enum.Material.Neon

	-- Bandes claires pour un look cartoon.
	for _, x in { -1.4, 1.4 } do
		local band = Instance.new("Part")
		band.Name = "Bande"
		band.Size = Vector3.new(0.5, 2.7, 3.1)
		band.Color = info.color:Lerp(Color3.new(1, 1, 1), 0.45)
		band.Material = Enum.Material.Plastic
		band.CFrame = body.CFrame * CFrame.new(x, 0, 0)
		band.Anchored = true
		band.Parent = model
	end
	lock.CFrame = body.CFrame * CFrame.new(0, 0.9, -1.6)
	lock.Anchored = true
	lock.Parent = model

	model.PrimaryPart = body
	return model
end

local function spawnChest(world: GameData.WorldInfo, zone: GameData.ZoneInfo)
	local safe = if world.id == "principal" then SAFE_RADIUS else 45
	local minDistance = math.max(zone.minDistance + 10, safe)
	local position = WorldSystem.randomPoint(world, minDistance, zone.maxDistance - 25, random)
	local model = ChestSystem.buildChestModel(zone.chest)
	model:PivotTo(
		CFrame.new(position + Vector3.new(0, 1.3, 0))
			* CFrame.Angles(0, random:NextNumber(0, 6.28), 0)
	)
	model:SetAttribute("Chest", zone.chest)

	local body = model.PrimaryPart :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Ramasser"
	prompt.ObjectText = GameData.Chests[zone.chest].name
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	-- Une lumière pour les repérer de loin.
	-- Étincelles de la couleur du coffre.
	Build.particles(
		body,
		GameData.Chests[zone.chest].color,
		{ Rate = 3, Speed = NumberRange.new(0.5, 2) }
	)

	local light = Instance.new("PointLight")
	light.Color = GameData.Chests[zone.chest].color
	light.Range = 14
	light.Brightness = 2
	light.Parent = body

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(160, 36)
	billboard.StudsOffset = Vector3.new(0, 4, 0)
	billboard.MaxDistance = 120
	billboard.Parent = body
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = GameData.Chests[zone.chest].name
	label.Parent = billboard

	local taken = false
	prompt.Triggered:Connect(function(player: Player)
		if taken or carrying[player] then
			if carrying[player] then
				Remotes.Notify:FireClient(
					player,
					"Tu portes déjà un coffre ! Ramène-le à ta base."
				)
			end
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			return
		end
		if (root.Position - body.Position).Magnitude > PICKUP_RANGE then
			return
		end
		taken = true
		model:Destroy()
		ChestSystem.giveCarried(player, zone.chest)
		task.delay(RESPAWN_DELAY, spawnChest, world, zone)
	end)

	model.Parent = chestFolder
end

local function clearCarried(player: Player)
	local carried = carrying[player]
	if carried then
		carried.model:Destroy()
		carrying[player] = nil
	end
	player:SetAttribute("Carrying", nil)
	DataSystem.applyWalkSpeed(player)
end

-- Place un coffre au-dessus de la tête du joueur.
function ChestSystem.giveCarried(player: Player, chestId: string)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	local model = ChestSystem.buildChestModel(chestId)
	model.Name = "CoffrePorté"
	model:PivotTo(root.CFrame * CFrame.new(0, 5, 0))
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = descendant
			weld.Parent = descendant
		end
	end
	model.Parent = character
	carrying[player] = { chest = chestId, model = model }
	player:SetAttribute("Carrying", GameData.Chests[chestId].name)
	DataSystem.applyWalkSpeed(player) -- un peu ralenti en portant (sauf pass Porteur VIP)
	Remotes.Notify:FireClient(
		player,
		"Coffre ramassé ! Ramène-le à ta base pour craquer son code."
	)
end

-- Renvoie le coffre porté (et l'enlève de la tête du joueur), ou nil.
function ChestSystem.takeCarried(player: Player): string?
	local carried = carrying[player]
	if not carried then
		return nil
	end
	clearCarried(player)
	return carried.chest
end

function ChestSystem.isCarrying(player: Player): boolean
	return carrying[player] ~= nil
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				if carrying[player] then
					clearCarried(player)
					Remotes.Notify:FireClient(player, "Oh non, tu as perdu ton coffre !")
				end
			end)
		end
	end)
	player.CharacterRemoving:Connect(function()
		clearCarried(player)
	end)
end

function ChestSystem.start()
	chestFolder = Instance.new("Folder")
	chestFolder.Name = "Coffres"
	chestFolder.Parent = Workspace

	for _, world in GameData.Worlds do
		for _, zone in world.zones do
			for _ = 1, zone.chestCount do
				spawnChest(world, zone)
			end
		end
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		clearCarried(player)
	end)
end

return ChestSystem
