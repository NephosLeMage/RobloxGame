--!strict
-- Affiche les pets équipés de chaque joueur qui le suivent en flottant.
-- C'est purement visuel, donc fait côté client (le serveur indique seulement la liste
-- des pets équipés dans l'attribut "EquippedPets" du joueur).
-- Les pets sont des boules colorées avec des yeux, faites avec des Parts (aucune image).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))

local PetFollowController = {}

type PetVisual = { model: Model, root: BasePart }

local visuals: { [Player]: { PetVisual } } = {}
local folder: Folder

local function makePet(petId: string): PetVisual
	local info = GameData.Pets[petId]
	local model = Instance.new("Model")
	model.Name = info.name

	local size = if GameData.Rarities[info.rarity].order >= 3 then 1.9 else 1.5
	local body = Instance.new("Part")
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.one * size
	body.Color = info.color
	body.Material = if info.rarity == "Légendaire"
		then Enum.Material.Neon
		else Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CastShadow = false
	body.CanTouch = false
	body.Parent = model

	-- Les pets Épiques et Légendaires brillent.
	local order = GameData.Rarities[info.rarity].order
	if order >= 3 then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(GameData.Rarities[info.rarity].color)
		sparkle.LightEmission = 1
		sparkle.Rate = if order == 4 then 10 else 4
		sparkle.Lifetime = NumberRange.new(0.6, 1.2)
		sparkle.Speed = NumberRange.new(0.5, 1.5)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(1, 0),
		})
		sparkle.Parent = body
	end

	for _, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.one * size * 0.28
		eye.Color = Color3.new(0.05, 0.05, 0.05)
		eye.Anchored = true
		eye.CanCollide = false
		eye.CanQuery = false
		eye.Name = "Oeil"
		eye:SetAttribute("Offset", Vector3.new(side * size * 0.2, size * 0.12, -size * 0.42))
		eye.Parent = model
	end

	model.PrimaryPart = body
	model.Parent = folder
	return { model = model, root = body }
end

local function clearPets(player: Player)
	local list = visuals[player]
	if list then
		for _, visual in list do
			visual.model:Destroy()
		end
	end
	visuals[player] = nil
end

local function rebuildPets(player: Player)
	clearPets(player)
	local value = player:GetAttribute("EquippedPets")
	if typeof(value) ~= "string" or value == "" then
		return
	end
	local list = {}
	for _, petId in string.split(value, ",") do
		if GameData.Pets[petId] then
			table.insert(list, makePet(petId))
		end
	end
	visuals[player] = list
end

local function watchPlayer(player: Player)
	player:GetAttributeChangedSignal("EquippedPets"):Connect(function()
		rebuildPets(player)
	end)
	rebuildPets(player)
end

local function update()
	local t = os.clock()
	for player, list in visuals do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			for index, visual in list do
				-- Les pets se placent sur les côtés du joueur (gauche, droite, gauche...),
				-- jamais entre la caméra et le personnage.
				local side = if index % 2 == 1 then 1 else -1
				local rank = math.ceil(index / 2)
				local bob = math.sin(t * 3 + index) * 0.3
				local target = root.CFrame
					* CFrame.new(side * (2.5 + rank * 2), 0.5 + bob, 0.5 + rank * 0.8)
				local current = visual.root.CFrame
				-- Après un portail, le pet se téléporte aussi au lieu de traverser la carte.
				local alpha = if (current.Position - target.Position).Magnitude > 100
					then 1
					else 0.15
				local nextPosition = current.Position:Lerp(target.Position, alpha)
				local look = root.CFrame.LookVector
				local cframe =
					CFrame.lookAt(nextPosition, nextPosition + Vector3.new(look.X, 0, look.Z))
				visual.root.CFrame = cframe
				for _, part in visual.model:GetChildren() do
					local offset = part:GetAttribute("Offset")
					if part:IsA("BasePart") and typeof(offset) == "Vector3" then
						part.CFrame = cframe * CFrame.new(offset)
					end
				end
			end
		end
	end
end

function PetFollowController.start()
	folder = Instance.new("Folder")
	folder.Name = "PetsVisuels"
	folder.Parent = Workspace

	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(clearPets)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	RunService.RenderStepped:Connect(update)
end

return PetFollowController
