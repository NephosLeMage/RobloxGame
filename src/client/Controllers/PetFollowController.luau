--!strict
-- Affiche les pets équipés de chaque joueur qui le suivent en flottant.
-- C'est purement visuel, donc fait côté client (le serveur indique seulement la liste
-- des pets équipés dans l'attribut "EquippedPets" du joueur).
-- Les pets sont des têtes carrées cartoon faites avec des Parts (aucune image).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))

local PetFollowController = {}

type PetPart = { part: BasePart, offset: CFrame }
type PetVisual = { model: Model, root: BasePart, parts: { PetPart } }

local visuals: { [Player]: { PetVisual } } = {}
local folder: Folder

-- Taille de la tête selon la rareté.
local SIZES = { 1.6, 1.75, 1.95, 2.15, 2.4 }
local DARK = Color3.fromRGB(35, 25, 45)
local WHITE = Color3.new(1, 1, 1)

-- Petit nombre stable tiré du nom du pet : choisit la forme des oreilles.
local function variantOf(petId: string): number
	local sum = 0
	for i = 1, #petId do
		sum += string.byte(petId, i)
	end
	return sum % 4
end

-- Les pets sont des têtes carrées cartoon (aucune image) : gros yeux brillants, joues roses,
-- oreilles, et des décorations selon la rareté (cornes, couronne, aura...).
local function makePet(petId: string, outline: boolean): PetVisual
	local info = GameData.Pets[petId]
	local order = GameData.Rarities[info.rarity].order
	local s = SIZES[order] or 1.6
	local model = Instance.new("Model")
	model.Name = info.name
	local parts: { PetPart } = {}

	local function add(props: { [string]: any }, offset: CFrame): BasePart
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Reflectance = 0.08
		for key, value in props do
			(p :: any)[key] = value
		end
		p.Parent = model
		table.insert(parts, { part = p, offset = offset })
		return p
	end
	-- Rond plat collé sur la face avant (yeux, joues...). La face avant est -Z.
	local function disc(
		diameter: number,
		color: Color3,
		x: number,
		y: number,
		depth: number,
		neon: boolean?
	): BasePart
		return add({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.08, diameter, diameter),
			Color = color,
			Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		}, CFrame.new(x, y, -s / 2 - depth) * CFrame.Angles(0, math.rad(90), 0))
	end

	local isSecret = info.rarity == "Secret"
	local head = add({ Size = Vector3.one * s, Color = info.color }, CFrame.new())
	-- Bords arrondis : une plaque un peu plus claire sur le dessus.
	add(
		{ Size = Vector3.new(s * 0.9, s * 0.08, s * 0.9), Color = info.color:Lerp(WHITE, 0.2) },
		CFrame.new(0, s / 2, 0)
	)

	-- Les yeux.
	for _, side in { -1, 1 } do
		local x = side * s * 0.22
		if isSecret then
			-- Yeux lumineux en colère.
			add({
				Size = Vector3.new(s * 0.3, s * 0.12, 0.1),
				Color = Color3.fromRGB(255, 60, 60),
				Material = Enum.Material.Neon,
			}, CFrame.new(x, s * 0.08, -s / 2 - 0.03) * CFrame.Angles(0, 0, math.rad(side * -18)))
		else
			disc(s * 0.36, WHITE, x, s * 0.08, 0.02)
			disc(s * 0.24, DARK, x, s * 0.05, 0.05)
			disc(s * 0.08, WHITE, x - s * 0.04, s * 0.11, 0.08)
			-- Joues roses.
			local cheek =
				disc(s * 0.16, Color3.fromRGB(255, 130, 160), side * s * 0.33, -s * 0.12, 0.02)
			cheek.Transparency = 0.15
		end
	end
	-- La bouche.
	add(
		{ Size = Vector3.new(s * 0.16, s * 0.05, 0.08), Color = DARK },
		CFrame.new(0, -s * 0.16, -s / 2 - 0.02)
	)

	-- Les oreilles (forme selon le pet).
	local variant = variantOf(petId)
	local earColor = info.color:Lerp(DARK, 0.15)
	for _, side in { -1, 1 } do
		if isSecret then
			-- Piques sombres.
			add(
				{ Size = Vector3.one * s * 0.32, Color = DARK },
				CFrame.new(side * s * 0.3, s * 0.5, 0) * CFrame.Angles(0, 0, math.rad(45))
			)
			add(
				{ Size = Vector3.one * s * 0.22, Color = DARK },
				CFrame.new(side * s * 0.05, s * 0.55, 0) * CFrame.Angles(0, 0, math.rad(45))
			)
		elseif variant == 0 then
			-- Oreilles de chat (cubes tournés, à moitié dans la tête).
			add(
				{ Size = Vector3.new(s * 0.3, s * 0.3, s * 0.15), Color = earColor },
				CFrame.new(side * s * 0.3, s * 0.5, 0) * CFrame.Angles(0, 0, math.rad(45))
			)
		elseif variant == 1 then
			add(
				{ Shape = Enum.PartType.Ball, Size = Vector3.one * s * 0.38, Color = earColor },
				CFrame.new(side * s * 0.42, s * 0.45, 0)
			)
		elseif variant == 2 then
			-- Grandes oreilles de lapin.
			add(
				{ Size = Vector3.new(s * 0.18, s * 0.6, s * 0.12), Color = earColor },
				CFrame.new(side * s * 0.22, s * 0.75, 0) * CFrame.Angles(0, 0, math.rad(side * -10))
			)
		else
			-- Antenne avec une boule.
			if side == 1 then
				add(
					{ Size = Vector3.new(0.08, s * 0.4, 0.08), Color = DARK },
					CFrame.new(0, s * 0.7, 0)
				)
				add({
					Shape = Enum.PartType.Ball,
					Size = Vector3.one * s * 0.2,
					Color = Color3.fromRGB(255, 220, 80),
					Material = Enum.Material.Neon,
				}, CFrame.new(0, s * 0.92, 0))
			end
		end
	end

	-- Décorations selon la rareté.
	if order == 3 then
		-- Épique : petites cornes claires.
		for _, side in { -1, 1 } do
			add(
				{
					Size = Vector3.new(s * 0.1, s * 0.25, s * 0.1),
					Color = Color3.fromRGB(255, 245, 220),
				},
				CFrame.new(side * s * 0.12, s * 0.6, -s * 0.2)
					* CFrame.Angles(0, 0, math.rad(side * -20))
			)
		end
	elseif order == 4 then
		-- Légendaire : couronne dorée.
		local gold = Color3.fromRGB(255, 205, 50)
		add(
			{ Size = Vector3.new(s * 0.6, s * 0.12, s * 0.6), Color = gold, Reflectance = 0.3 },
			CFrame.new(0, s * 0.58, 0)
		)
		for i = 0, 3 do
			local angle = i * math.pi / 2
			add(
				{ Size = Vector3.one * s * 0.14, Color = gold, Reflectance = 0.3 },
				CFrame.new(math.cos(angle) * s * 0.25, s * 0.7, math.sin(angle) * s * 0.25)
					* CFrame.Angles(0, angle, math.rad(45))
			)
		end
		add({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * s * 0.12,
			Color = Color3.fromRGB(255, 60, 90),
			Material = Enum.Material.Neon,
		}, CFrame.new(0, s * 0.6, -s * 0.31))
	end

	-- Aura qui brille pour les pets rares.
	if order >= 3 then
		local color = if isSecret
			then info.color:Lerp(Color3.fromRGB(255, 60, 200), 0.5)
			else GameData.Rarities[info.rarity].color
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(color)
		sparkle.LightEmission = 1
		sparkle.Rate = if order >= 4 then 12 else 5
		sparkle.Lifetime = NumberRange.new(0.6, 1.2)
		sparkle.Speed = NumberRange.new(0.5, 1.5)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, if isSecret then 0.6 else 0.3),
			NumberSequenceKeypoint.new(1, 0),
		})
		sparkle.Parent = head
		if order >= 4 then
			local glow = Instance.new("PointLight")
			glow.Color = color
			glow.Range = 8
			glow.Brightness = 1.5
			glow.Parent = head
		end
	end

	-- Contour noir cartoon pour ses propres pets (les "Highlight" sont limités en nombre).
	if outline then
		local highlight = Instance.new("Highlight")
		highlight.FillTransparency = 1
		highlight.OutlineColor = DARK
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
	end

	model.PrimaryPart = head
	model.Parent = folder
	return { model = model, root = head, parts = parts }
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
			table.insert(list, makePet(petId, player == Players.LocalPlayer))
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
					-- Le visage regarde vers l'arrière (vers la caméra) pour qu'on le voie.
					CFrame.lookAt(nextPosition, nextPosition - Vector3.new(look.X, 0, look.Z))
				for _, entry in visual.parts do
					entry.part.CFrame = cframe * entry.offset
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
