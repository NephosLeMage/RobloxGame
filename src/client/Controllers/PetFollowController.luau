--!strict
-- Affiche les pets équipés de chaque joueur qui le suivent en flottant.
-- C'est purement visuel, donc fait côté client (le serveur indique seulement la liste
-- des pets équipés dans l'attribut "EquippedPets" du joueur).
-- Les pets sont faits avec des Parts (aucune image) : leurs dessins sont dans
-- client/Modules (PetModels, PetKit, PetSpecies, PetsWorlds..., PetsSpecial).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local Settings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Settings"))
local Modules = script.Parent.Parent:WaitForChild("Modules")
local PetKit = require(Modules:WaitForChild("PetKit"))
local PetModels = require(Modules:WaitForChild("PetModels"))

local PetFollowController = {}

type PetVisual = {
	built: PetModels.PetModel,
	yaw: number, -- direction où regarde le pet (lissée)
	last: Vector3, -- position à l'image précédente (pour savoir s'il avance)
	details: { [BasePart]: true }, -- petites pièces (reflets des yeux, griffes...)
	plain: boolean, -- vrai quand ses petites pièces sont cachées (pet loin de la caméra)
}

local visuals: { [Player]: { PetVisual } } = {}
local folder: Folder
local ownPets: Model -- les pets du joueur, sous un seul contour noir

local DARK = Color3.fromRGB(35, 25, 45)
local WHITE = Color3.new(1, 1, 1)

-- Une pièce plus petite que ça ne se voit plus à 60 studs : on la cache et on ne la bouge plus
-- (24/12, « optimiser le jeu tout en le gardant beau » : environ un tiers des pièces d'un pet).
local DETAIL_SIZE = 0.42

local function makePet(petId: string, own: boolean, tier: number?): PetVisual
	local built = PetModels.build(petId, tier)
	built.model.Parent = if own then ownPets else folder
	local details: { [BasePart]: true } = {}
	if not own then
		for _, entry in built.parts do
			local size = entry.part.Size
			if entry.part ~= built.root and math.max(size.X, size.Y, size.Z) < DETAIL_SIZE then
				details[entry.part] = true
			end
		end
	end
	return {
		built = built,
		yaw = 0,
		last = Vector3.new(0, 1e6, 0),
		details = details,
		plain = false,
	}
end

-- Cache ou remontre les petites pièces d'un pet.
local function setPlain(visual: PetVisual, plain: boolean)
	if visual.plain == plain then
		return
	end
	visual.plain = plain
	for part in visual.details do
		part.LocalTransparencyModifier = if plain then 1 else 0
	end
end

-- Joueurs dont les pets sont rangés : leur personnage n'est plus là (il réapparaît, ou il est
-- trop loin pour être chargé). Avant, les pets restaient plantés à leur dernière place.
local away: { [Player]: boolean } = {}

local function clearPets(player: Player)
	local list = visuals[player]
	if list then
		for _, visual in list do
			visual.built.model:Destroy()
		end
	end
	visuals[player] = nil
	away[player] = nil
end

-- Étiquette au-dessus du pet (demande de Nephos du 16/12) : son rang de fusion (Golden,
-- God-like...), son nom et sa rareté, en couleurs. Visible de près seulement (35 studs).
-- own = pets du joueur local : étiquette plus petite (test du 20/12 : les noms passaient sur
-- les boutons du HUD, la caméra étant tout près de ses propres pets).
local function addTag(visual: PetVisual, petId: string, tier: number?, own: boolean?)
	local info = GameData.Pets[petId]
	local tierInfo = if tier and tier > 0 then GameData.PetTiers[tier] else nil
	local gui = Instance.new("BillboardGui")
	gui.Name = "EtiquettePet"
	local k = if own then 0.85 else 1.1 -- noms un peu plus grands (contrôle du 20/12)
	gui.Size = UDim2.fromScale(4.2 * k, (if tierInfo then 1.5 else 1.05) * k) -- en studs
	-- Juste au-dessus du pet, chapeau, cornes ou couronne compris.
	gui.StudsOffset = Vector3.new(0, visual.built.top + (if tierInfo then 0.9 else 0.65), 0)
	gui.MaxDistance = if own then 25 else 35
	gui.LightInfluence = 0
	gui.Parent = visual.built.root
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	local function line(text: string, color: Color3, height: number, order: number)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, 0, height, 0)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.2
		label.Text = text
		label.LayoutOrder = order
		label.Parent = gui
	end
	if tierInfo and info.rarity == info.name then
		-- « Levy / Levy » : la rareté redisait le nom (capture du 21/12).
		line(tierInfo.name, tierInfo.color, 0.4, 1)
		line(info.name, GameData.Rarities[info.rarity].color, 0.5, 2)
	elseif tierInfo then
		line(tierInfo.name, tierInfo.color, 0.3, 1)
		line(info.name, WHITE, 0.38, 2)
		line(info.rarity, GameData.Rarities[info.rarity].color, 0.3, 3)
	elseif info.rarity == info.name then
		line(info.name, GameData.Rarities[info.rarity].color, 0.7, 2)
	else
		line(info.name, WHITE, 0.55, 2)
		line(info.rarity, GameData.Rarities[info.rarity].color, 0.43, 3)
	end
end

local function rebuildPets(player: Player)
	clearPets(player)
	local value = player:GetAttribute("EquippedPets")
	if typeof(value) ~= "string" or value == "" then
		return
	end
	-- Réglage « Other players' pets » : on peut cacher les pets des autres (moins de lag).
	if player ~= Players.LocalPlayer and not Settings.get(Players.LocalPlayer, "otherPets") then
		return
	end
	local list = {}
	local entries = string.split(value, ",")
	-- Beaucoup de pets (capture de Nephos du 21/12, 20 pets) : les étiquettes se couvraient.
	-- Au-delà de 8, seuls les 8 premiers gardent leur étiquette.
	local tagged = 0
	for _, entry in entries do
		-- "id" ou "id:niveau" (pets fusionnés : Golden, Shiny, God-like, Best Friend).
		local pieces = string.split(entry, ":")
		local petId = pieces[1]
		local tier = tonumber(pieces[2])
		if GameData.Pets[petId] then
			local visual = makePet(petId, player == Players.LocalPlayer, tier)
			if tagged < 8 then
				tagged += 1
				addTag(visual, petId, tier, player == Players.LocalPlayer)
			end
			table.insert(list, visual)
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

-- Toutes les pièces des pets sont bougées en une seule fois par image (BulkMoveTo) : avec
-- 10 joueurs et beaucoup de pets, c'est bien plus léger que pièce par pièce.
local movedParts: { BasePart } = {}
local movedFrames: { CFrame } = {}

-- Pets des autres joueurs, loin de la caméra : mis à jour 25 fois par seconde au-delà de
-- 60 studs, et leurs ailes et queues ne bougent plus (depuis la refonte du 23/12, les pets ont
-- plus de pièces : ça garde le jeu fluide). Au-delà de 180 studs : 5 fois par seconde.
local MIDDLE_DISTANCE = 60
local MIDDLE_STEP = 0.04
local FAR_DISTANCE = 180
local FAR_STEP = 0.2
local lastFar: { [Player]: number } = {}

local function setAway(player: Player, list: { PetVisual }, isAway: boolean)
	if (away[player] == true) == isAway then
		return
	end
	away[player] = if isAway then true else nil
	local home = if player == Players.LocalPlayer then ownPets else folder
	for _, visual in list do
		visual.built.model.Parent = if isAway then nil else home
		visual.last = Vector3.new(0, 1e6, 0) -- ils reviennent d'un coup à côté du joueur
	end
end

local function update(frameTime: number)
	local t = os.clock()
	local camera = Workspace.CurrentCamera
	table.clear(movedParts)
	table.clear(movedFrames)
	for player, list in visuals do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		setAway(player, list, root == nil)
		local dt = frameTime
		local distance = if root and camera
			then (root.Position - camera.CFrame.Position).Magnitude
			else 0
		local lively = distance <= MIDDLE_DISTANCE or player == Players.LocalPlayer
		if not lively or distance > FAR_DISTANCE then
			local since = t - (lastFar[player] or 0)
			if since < (if distance > FAR_DISTANCE then FAR_STEP else MIDDLE_STEP) then
				continue
			end
			lastFar[player] = t
			dt = math.min(since, 1)
		end
		if root then
			-- Mêmes vitesses à 30, 60 ou 144 images par seconde.
			local turn = 1 - math.exp(-dt * 10) -- vitesse à laquelle le pet se tourne
			local follow = 1 - math.exp(-dt * 10) -- et à laquelle il suit le joueur
			local look = root.CFrame.LookVector
			-- Hauteur du sol sous le joueur (par rapport au centre de son HumanoidRootPart).
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local ground = -(root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2))
			-- Place prise sur chaque côté et chaque rangée (test du 16/12 : avec beaucoup de
			-- pets, les gros se chevauchaient). 4 pets par côté et par rangée au plus.
			local used: { [string]: number } = {}
			for index, visual in list do
				local built = visual.built
				-- Les pets se placent sur les côtés du joueur (gauche, droite, gauche...),
				-- jamais entre la caméra et le personnage.
				local side = if index % 2 == 1 then 1 else -1
				local rank = math.ceil(index / 2)
				local row = (rank - 1) // 4
				local key = `{side}:{row}`
				local start = used[key] or 2
				used[key] = start + built.width + 0.5
				local x = start + built.width / 2
				local target = root.CFrame
					* CFrame.new(side * x, ground + built.feet + 0.05, 0.8 + x * 0.25 + row * 4)
				local current = visual.last
				-- Après un portail, le pet se téléporte aussi au lieu de traverser la carte.
				local alpha = if (current - target.Position).Magnitude > 100 then 1 else follow
				local nextPosition = current:Lerp(target.Position, alpha)
				local move = nextPosition - current
				local flat = Vector3.new(move.X, 0, move.Z)
				local speed = if dt > 0 then flat.Magnitude / dt else 0
				local moving = speed > 2 and alpha < 1
				visual.last = nextPosition

				-- Il regarde là où il marche ; à l'arrêt, dans la même direction que le joueur.
				local dir = if moving then flat.Unit else Vector3.new(look.X, 0, look.Z)
				if dir.Magnitude > 0.01 then
					-- Face avant du pet = -Z, donc angle de -dir.
					local wanted = math.atan2(-dir.X, -dir.Z)
					local diff = (wanted - visual.yaw + math.pi) % (2 * math.pi) - math.pi
					visual.yaw += diff * turn
				end
				-- En marchant : petits bonds et pattes qui trottent. À l'arrêt : il flotte doucement.
				local hop = if moving
					then math.abs(math.sin(t * 12 + index)) * 0.5
					else math.sin(t * 3 + index) * 0.15
				local tilt = if moving then math.rad(-8) else 0
				local cframe = CFrame.new(nextPosition + Vector3.new(0, hop, 0))
					* CFrame.Angles(0, visual.yaw, 0)
					* CFrame.Angles(tilt, 0, 0)
				setPlain(visual, not lively)
				if lively then
					for _, swing in built.swings do
						swing.now = PetKit.swingNow(swing, t + index)
					end
				end
				for _, entry in built.parts do
					if not lively and visual.details[entry.part] then
						continue
					end
					local offset = entry.offset
					if entry.swing and lively then
						offset = entry.swing.now * offset
					end
					if entry.step and moving then
						offset = CFrame.new(0, math.max(0, math.sin(t * 14 + entry.step)) * 0.25, 0)
							* offset
					end
					if entry.orbit then
						offset = CFrame.Angles(0, t * entry.orbit, 0) * offset
					end
					table.insert(movedParts, entry.part)
					table.insert(movedFrames, cframe * offset)
				end
			end
		end
	end
	if #movedParts > 0 then
		Workspace:BulkMoveTo(movedParts, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Modèle d'un pet pour un aperçu (ex. animation d'éclosion dans un ViewportFrame).
-- Le pet est centré sur l'origine et regarde vers -Z.
function PetFollowController.buildPreview(petId: string, tier: number?): Model?
	if not GameData.Pets[petId] then
		return nil
	end
	local built = PetModels.build(petId, tier, true)
	for _, entry in built.parts do
		entry.part.CFrame = entry.offset
	end
	return built.model
end

function PetFollowController.start()
	folder = Instance.new("Folder")
	folder.Name = "PetsVisuels"
	-- Contour noir cartoon pour ses propres pets. Un seul pour tous (24/12) : chaque contour est
	-- un dessin de plus à chaque image, et leur nombre est limité.
	ownPets = Instance.new("Model")
	ownPets.Name = "MesPets"
	ownPets.Parent = folder
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	highlight.OutlineColor = DARK
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = ownPets
	folder.Parent = Workspace

	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function(player)
		clearPets(player)
		lastFar[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Setting_otherPets"):Connect(function()
		for _, other in Players:GetPlayers() do
			if other ~= Players.LocalPlayer then
				rebuildPets(other)
			end
		end
	end)
	RunService.RenderStepped:Connect(update)
end

return PetFollowController
