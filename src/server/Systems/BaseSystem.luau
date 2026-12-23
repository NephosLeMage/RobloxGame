--!strict
-- Les bases des joueurs. Chaque joueur reçoit une base en arrivant (10 places autour du centre).
-- Sur la base, l'établi sert à craquer le code des coffres :
--   1. le joueur arrive avec un coffre sur la tête et appuie sur E -> le craquage commence ;
--   2. il attend (le temps dépend du coffre et de l'amélioration "Fast Cracking") ;
--   3. il appuie sur E pour récupérer : des pièces, et parfois un pet et une décoration.
-- Le craquage continue même si le joueur se déconnecte (c'est sauvegardé).
--
-- Toutes les bases sont au milieu, dans la ville. C'est une zone sûre : depuis le 16/12, un
-- coffre posé sur un établi ne peut plus être volé.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local QuestEvents =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("QuestEvents"))
local Types = require(Shared:WaitForChild("Types"))
local Format = require(Shared:WaitForChild("Format"))
local TexturePack = require(Shared:WaitForChild("TexturePack"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local ChestSystem = require(Systems:WaitForChild("ChestSystem"))
local PassSystem = require(Systems:WaitForChild("PassSystem"))
local Modules = script.Parent.Parent:WaitForChild("Modules")
local Build = require(Modules:WaitForChild("Build"))
local DecoModels = require(Modules:WaitForChild("DecoModels"))
local BaseModels = require(Modules:WaitForChild("BaseModels"))
local CasinoTower = require(Modules:WaitForChild("CasinoTower"))

local BASE_COUNT = 10 -- 10 joueurs max par serveur : un mini casino chacun
local BASE_RADIUS = 165 -- distance des bases au centre
-- Hauteur du nom du propriétaire au-dessus de sa plaque : sans tour, puis tours 1 à 3.
local NAME_HEIGHTS = { 11.5, 22, 36, 50 }
local HOUSE_BENCHES = 4 -- établis dans la maison (1 au début + amélioration Workbench)
local MAX_BENCHES = 8 -- avec ceux du jardin (amélioration Bigger Base)
local BASE_SIZE = 40

-- Places des décorations dans le jardin du casino (repère de la base : -Z = vers la ville).
-- Les 4 premières sont libres dès le début, les autres arrivent avec "Casino Upgrade"
-- (2 par niveau, voir GameData.getDecoSpots).
local DECO_SPOTS: { Vector2 } = {
	Vector2.new(-9, -8),
	Vector2.new(9, -8),
	Vector2.new(-15, -8),
	Vector2.new(15, -8),
	Vector2.new(-9, -13.5),
	Vector2.new(9, -13.5),
	Vector2.new(-15, -13.5),
	Vector2.new(15, -13.5),
	Vector2.new(-17.6, 16),
	Vector2.new(17.6, 16),
}
local PEDESTAL_HEIGHT = 0.55

local BaseSystem = {}

-- Un établi : un emplacement où craquer un coffre. Les 4 premiers sont dans la maison,
-- les suivants (agrandissement de la base) sont dans le jardin, sous un petit kiosque.
type Bench = {
	slot: string, -- "1" à "8" (clé dans data.benches)
	part: BasePart,
	prompt: ProximityPrompt,
	status: TextLabel,
	bar: Frame, -- barre de progression du craquage
	display: Model?, -- coffre posé sur l'établi
	displayedChest: string?,
}

type Base = {
	model: Model,
	center: CFrame, -- centre du sol, tourné vers la place centrale
	owner: Player?,
	sign: TextLabel,
	plate: TextLabel, -- nom écrit sur le panneau jaune de la façade
	benches: { Bench },
	extension: Model?, -- agrandissement (sol + établis du jardin)
	extensionLevel: number,
	marquee: TextLabel, -- texte de la grande enseigne (change avec le skin)
	marqueeBoard: BasePart, -- panneau de l'enseigne (sa couleur change avec le skin)
	marqueeStroke: UIStroke, -- contour des lettres de l'enseigne
	protection: Model?, -- liseré de la zone protégée autour du terrain
	protectionHalf: number,
	appliedSkin: string, -- skin de maison affiché en ce moment
	decoModel: Model?, -- socles et décorations du jardin
	decoSignature: string, -- ce qui est affiché (pour ne reconstruire que si ça change)
	tower: Model?, -- tour d'hôtel de l'amélioration "Casino Upgrade"
	towerSignature: string,
}

local bases: { Base } = {}

-- Couleurs de départ de la grande enseigne (un skin peut les changer).
local SIGN_BOARD = Color3.fromRGB(150, 20, 40)
local SIGN_TEXT = Color3.fromRGB(255, 225, 90)
local SIGN_STROKE = Color3.fromRGB(90, 10, 20)

-- Couleur de chaque base.
local BASE_COLORS = {
	Color3.fromRGB(255, 100, 110),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(255, 180, 60),
	Color3.fromRGB(150, 110, 240),
	Color3.fromRGB(80, 200, 140),
	Color3.fromRGB(255, 130, 200),
	Color3.fromRGB(60, 200, 220),
	Color3.fromRGB(240, 220, 70),
}
local random = Random.new()

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

local function makeBillboard(
	parent: Instance,
	size: UDim2,
	offset: Vector3,
	maxDistance: number
): TextLabel
	local billboard = Instance.new("BillboardGui")
	billboard.Size = size
	billboard.StudsOffset = offset
	billboard.MaxDistance = maxDistance
	billboard.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = ""
	label.Parent = billboard
	return label
end

-- Fabrique un établi (avec ses invites et son minuteur) à l'endroit donné.
local function buildBench(slot: string, cframe: CFrame, parent: Instance): Bench
	local bench = BaseModels.bench(cframe, parent)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Etabli"
	prompt.ActionText = "Place chest"
	prompt.ObjectText = `Workbench {slot}`
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = bench
	CollectionService:AddTag(prompt, "BenchPrompt") -- lu par BaseMarkerController

	-- Gros minuteur au-dessus du coffre, toujours visible (même à travers la porte).
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(240, 86)
	billboard.StudsOffset = Vector3.new(0, 8, 0) -- au-dessus des plus gros coffres
	-- 35 studs (au lieu de 60) : sur téléphone, les textes des établis de toutes les bases
	-- se voyaient à travers les murs et s'empilaient en haut de l'écran (capture du 15/12).
	billboard.MaxDistance = 35
	billboard.AlwaysOnTop = true
	billboard.Parent = bench
	local status = Instance.new("TextLabel")
	status.Size = UDim2.new(1, 0, 0, 58)
	status.BackgroundTransparency = 1
	status.TextColor3 = Color3.new(1, 1, 1)
	status.Font = Enum.Font.FredokaOne
	status.TextScaled = true
	status.Text = ""
	status.Parent = billboard
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(35, 25, 45)
	stroke.Parent = status
	local barBack = Instance.new("Frame")
	barBack.Size = UDim2.new(0.8, 0, 0, 18)
	barBack.Position = UDim2.new(0.1, 0, 0, 62)
	barBack.BackgroundColor3 = Color3.fromRGB(35, 25, 45)
	barBack.Visible = false
	barBack.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = barBack
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(0, 1)
	bar.BackgroundColor3 = Color3.fromRGB(255, 210, 60)
	bar.Parent = barBack
	corner:Clone().Parent = bar

	return {
		slot = slot,
		part = bench,
		prompt = prompt,
		status = status,
		bar = bar,
		display = nil,
		displayedChest = nil,
	}
end

local function buildBase(index: number, folder: Folder): Base
	-- Décalé d'un demi-cran pour laisser la route (axe Z) libre.
	local angle = (index - 0.5) / BASE_COUNT * math.pi * 2
	local position = Vector3.new(math.sin(angle) * BASE_RADIUS, 0, math.cos(angle) * BASE_RADIUS)
	-- La base "regarde" vers le centre.
	local center = CFrame.lookAt(position, Vector3.zero)

	local model = Instance.new("Model")
	model.Name = `Base{index}`

	-- Chaque base a sa couleur (sol, murets, arche).
	local accent = BASE_COLORS[(index - 1) % #BASE_COLORS + 1]
	model:SetAttribute("Accent", accent)

	-- Terrain, jardin et casino (dessin dans BaseModels).
	local house = BaseModels.house(center, index, accent, BASE_COLORS, BASE_SIZE, model)

	-- Texte de la grande enseigne (il change avec le skin).
	local marqueeGui = Instance.new("SurfaceGui")
	marqueeGui.Face = Enum.NormalId.Front
	marqueeGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	marqueeGui.PixelsPerStud = 40
	marqueeGui.LightInfluence = 0
	marqueeGui.Parent = house.sign
	local marqueeText = Instance.new("TextLabel")
	marqueeText.Size = UDim2.fromScale(1, 1)
	marqueeText.BackgroundTransparency = 1
	marqueeText.Font = Enum.Font.FredokaOne
	marqueeText.TextScaled = true
	marqueeText.TextColor3 = SIGN_TEXT
	marqueeText.Text = "BASE"
	marqueeText.Parent = marqueeGui
	local marqueeStroke = Instance.new("UIStroke")
	marqueeStroke.Color = SIGN_STROKE
	marqueeStroke.Thickness = 3
	marqueeStroke.Parent = marqueeText

	-- Les 4 établis de la maison (2 rangées de 2, une allée au milieu).
	local benches: { Bench } = {}
	for slot, offset in { { -6.5, 6.5 }, { 6.5, 6.5 }, { -6.5, 14.5 }, { 6.5, 14.5 } } do
		table.insert(
			benches,
			buildBench(tostring(slot), center * CFrame.new(offset[1], 2.4, offset[2]), model)
		)
	end

	-- Panneau avec le nom du propriétaire.
	local post = house.plate
	-- Nom du propriétaire bien au-dessus du fronton (pour ne pas être caché par les flammes ou
	-- les pièces d'échecs des skins).
	local sign =
		makeBillboard(post, UDim2.fromOffset(220, 40), Vector3.new(0, NAME_HEIGHTS[1], 0), 140)
	sign.Text = "" -- base libre : pas de panneau
	-- Texte écrit directement sur le panneau jaune (face vers la place).
	local plateGui = Instance.new("SurfaceGui")
	plateGui.Face = Enum.NormalId.Front
	plateGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	plateGui.PixelsPerStud = 40
	plateGui.Parent = post
	local plate = Instance.new("TextLabel")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundTransparency = 1
	plate.Font = Enum.Font.FredokaOne
	plate.TextScaled = true
	plate.TextColor3 = Color3.new(1, 1, 1)
	plate.Text = "FREE"
	plate.Parent = plateGui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(120, 60, 20)
	stroke.Thickness = 3
	stroke.Parent = plate
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 16)
	padding.PaddingRight = UDim.new(0, 16)
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.Parent = plate

	model.PrimaryPart = house.floor
	-- Toujours chargée chez les joueurs, même de loin (pour le marqueur "TA BASE").
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = folder

	return {
		model = model,
		center = center,
		owner = nil,
		sign = sign,
		plate = plate,
		benches = benches,
		extension = nil,
		extensionLevel = 0,
		marquee = marqueeText,
		marqueeBoard = house.sign,
		marqueeStroke = marqueeStroke,
		protection = nil,
		protectionHalf = 0,
		appliedSkin = "cottage",
		decoModel = nil,
		decoSignature = "",
		tower = nil,
		towerSignature = "",
	}
end

function BaseSystem.getBase(player: Player): Base?
	for _, base in bases do
		if base.owner == player then
			return base
		end
	end
	return nil
end

-- Vrai si le joueur se tient sur le terrain de sa propre base (là, on ne peut pas le frapper :
-- il peut poser son coffre tranquille).
function BaseSystem.isInOwnBase(player: Player): boolean
	local base = BaseSystem.getBase(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not base or not root then
		return false
	end
	local localPos = base.center:PointToObjectSpace(root.Position)
	local half = BASE_SIZE / 2 + 6 * base.extensionLevel + 2
	return math.abs(localPos.X) < half and math.abs(localPos.Z) < half and localPos.Y < 30
end

local function teleportToBase(player: Player)
	local base = BaseSystem.getBase(player)
	local character = player.Character
	if base and character then
		character:PivotTo(base.center * CFrame.new(0, 5, 0) * CFrame.Angles(0, math.pi, 0))
	end
end

-- Temps de craquage avec l'amélioration et le pass "Crack rapide".
local function crackTimeFor(player: Player, data: Types.PlayerData, chestId: string): number
	local seconds =
		GameData.getCrackTime(GameData.Chests[chestId], DataSystem.getUpgradeLevel(data, "crack"))
	if PassSystem.owns(player, "fastCrack") then
		seconds = math.ceil(seconds / 2)
	end
	return seconds
end

-- Affiche (ou enlève) le coffre posé sur un établi.
local function setDisplay(base: Base, bench: Bench, chestId: string?, size: number?)
	local key = if chestId then `{chestId}:{size or GameData.NORMAL_SIZE}` else nil
	if bench.displayedChest == key then
		return
	end
	if bench.display then
		bench.display:Destroy()
		bench.display = nil
	end
	bench.displayedChest = key
	if chestId then
		-- Posé sur la lumière de l'établi (le pivot est en bas du coffre), 5,5 studs au plus
		-- (6,5 pour les gros coffres).
		local sizeScale = GameData.getChestSize(size).scale
		local model =
			ChestSystem.buildChestModel(chestId, 5.5 * math.max(1, sizeScale * 0.9), sizeScale)
		model:PivotTo(bench.part.CFrame * CFrame.new(0, 1.62, 0))
		-- Étincelles pendant le craquage.
		local body = model.PrimaryPart
		if body then
			Build.particles(
				body,
				GameData.Chests[chestId].color,
				{ Rate = 8, Speed = NumberRange.new(2, 4) }
			)
		end
		model.Parent = base.model
		bench.display = model
	end
end

-- Vrai si cet établi est débloqué. Places 1 à 4 : dans la maison (1 au début + 1 par niveau
-- de "Workbench"). Places 5 à 8 : dans le jardin (2 par niveau de "Bigger Base").
-- Les deux améliorations sont indépendantes : on peut acheter le jardin sans la maison.
local function isSlotOpen(data: Types.PlayerData, slot: number): boolean
	if slot <= HOUSE_BENCHES then
		return slot <= 1 + DataSystem.getUpgradeLevel(data, "benches")
	end
	return slot - HOUSE_BENCHES <= 2 * DataSystem.getUpgradeLevel(data, "expand")
end

-- Premier établi débloqué et libre (son numéro en texte), ou nil.
local function findFreeSlot(data: Types.PlayerData): string?
	for index = 1, MAX_BENCHES do
		local slot = tostring(index)
		if isSlotOpen(data, index) and not data.benches[slot] then
			return slot
		end
	end
	return nil
end

-- Un coffre posé sur un établi encore fermé (ancien bug : le coffre Légendaire acheté allait
-- parfois sur un établi pas débloqué) est déplacé sur un établi libre.
local function rescueChests(data: Types.PlayerData)
	for index = 1, MAX_BENCHES do
		local slot = tostring(index)
		local cracking = data.benches[slot]
		if cracking and not isSlotOpen(data, index) then
			local free = findFreeSlot(data)
			if not free then
				return
			end
			data.benches[free] = cracking
			data.benches[slot] = nil
		end
	end
end

local onPromptTriggered: (base: Base, bench: Bench, player: Player) -> ()

local function wireBench(base: Base, bench: Bench)
	bench.prompt.Triggered:Connect(function(player)
		onPromptTriggered(base, bench, player)
	end)
end

-- Agrandissement de la base : le terrain grandit et des établis apparaissent dans le jardin,
-- sous de petits kiosques (ils ne sont pas protégés par le verrou de la maison !).
local function buildExtension(base: Base, level: number)
	if base.extensionLevel == level then
		return
	end
	if base.extension then
		base.extension:Destroy()
		base.extension = nil
	end
	for i = #base.benches, HOUSE_BENCHES + 1, -1 do
		local bench = base.benches[i]
		if bench.display then
			bench.display:Destroy()
		end
		table.remove(base.benches, i)
	end
	base.extensionLevel = level
	if level <= 0 then
		return
	end
	local accent = base.model:GetAttribute("Accent")
	local color = if typeof(accent) == "Color3" then accent else Color3.fromRGB(255, 180, 60)
	local model = Instance.new("Model")
	model.Name = "Agrandissement"
	local center = base.center
	local inner = BASE_SIZE / 2
	BaseModels.terrace(center, inner, inner + 6 * level, color, model)
	-- Les établis du jardin, chacun sous un kiosque.
	local spots = { { 23, 6 }, { 29, -6 } }
	for k = 1, level do
		for _, side in { -1, 1 } do
			local spot = spots[k]
			local cframe = center
				* CFrame.new(side * spot[1], 2.4, spot[2])
				* CFrame.Angles(0, math.rad(90), 0)
			local slot = tostring(HOUSE_BENCHES + (k - 1) * 2 + (if side < 0 then 1 else 2))
			local bench = buildBench(slot, cframe, model)
			BaseModels.kiosk(cframe, color, model)
			table.insert(base.benches, bench)
			wireBench(base, bench)
		end
	end
	model.Parent = base.model
	base.extension = model
end

-- Zone protégée bien visible : un liseré lumineux autour du terrain (là, le propriétaire
-- ne peut pas être frappé). Affichée seulement quand la base a un propriétaire, et
-- reconstruite quand le terrain grandit.
local function updateProtection(base: Base, owned: boolean)
	local half = BASE_SIZE / 2 + 6 * base.extensionLevel
	local current = base.protection
	if current and (not owned or base.protectionHalf ~= half) then
		current:Destroy()
		base.protection = nil
	end
	if not owned or base.protection then
		return
	end
	local accent = base.model:GetAttribute("Accent")
	local color = if typeof(accent) == "Color3" then accent else Color3.fromRGB(120, 220, 255)
	local glow = color:Lerp(Color3.new(1, 1, 1), 0.35)
	local model = Instance.new("Model")
	model.Name = "Protection"
	for _, side in { -1, 1 } do
		for _, alongX in { true, false } do
			local size = if alongX
				then Vector3.new(half * 2, 2.4, 0.3)
				else Vector3.new(0.3, 2.4, half * 2)
			local offset = if alongX
				then Vector3.new(0, 0, side * (half - 0.3))
				else Vector3.new(side * (half - 0.3), 0, 0)
			part({
				Name = "MurProtection",
				Size = size,
				CFrame = base.center * CFrame.new(offset + Vector3.new(0, 2.3, 0)),
				Color = glow,
				Material = Enum.Material.ForceField,
				Transparency = 0.3,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
			}).Parent =
				model
			part({
				Name = "LisereProtection",
				Size = Vector3.new(size.X, 0.25, size.Z) + Vector3.new(0.2, 0, 0.2),
				CFrame = base.center * CFrame.new(offset + Vector3.new(0, 1.2, 0)),
				Color = glow,
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
			}).Parent =
				model
		end
	end
	model.Parent = base.model
	base.protection = model
	base.protectionHalf = half
end

-- Repeint la maison selon le skin choisi (murs et toit). Les couleurs d'origine sont
-- gardées dans des attributs pour pouvoir revenir au skin de départ.
local SKIN_WALLS = { Mur = true, Facade = true, Linteau = true, Pignon = true }
local SKIN_TRIM = { CadrePorte = true, Coin = true } -- blancs, sauf si le skin a "trim"
local function applySkin(base: Base, skinId: string)
	if base.appliedSkin == skinId then
		return
	end
	base.appliedSkin = skinId
	local skin = GameData.getHouseSkin(skinId) or GameData.HouseSkins[1]
	for _, child in base.model:GetChildren() do
		local isRoof = child.Name == "Toit"
		local isTrim = SKIN_TRIM[child.Name] == true
		if child:IsA("BasePart") and (SKIN_WALLS[child.Name] or isRoof or isTrim) then
			if child:GetAttribute("OrigColor") == nil then
				child:SetAttribute("OrigColor", child.Color)
				child:SetAttribute("OrigMaterial", child.Material.Name)
			end
			local color = if isRoof then skin.roof elseif isTrim then skin.trim else skin.wall
			local material = if isRoof
				then skin.roofMaterial
				elseif isTrim then nil
				else skin.wallMaterial
			local origColor = child:GetAttribute("OrigColor")
			local origMaterial = child:GetAttribute("OrigMaterial")
			child.Color = color
				or (if typeof(origColor) == "Color3" then origColor else child.Color)
			-- (Toujours passé par le pack de textures lisses.)
			if material then
				child.Material = TexturePack.material(material)
			elseif typeof(origMaterial) == "string" then
				child.Material = TexturePack.material((Enum.Material :: any)[origMaterial])
			end
			-- Pièce au style du pack (picots) : sa texture ne marche que sur du Plastic.
			if child.MaterialVariant ~= "" then
				child.Material = Enum.Material.Plastic
			end
		end
	end
	-- Le skin change aussi le sol du terrain (demande de Nephos du 15/12 : « que les skins
	-- affectent les plaques aussi ») : bord aux couleurs du toit, dessus aux couleurs des murs.
	for _, name in { "Sol", "Dessus" } do
		local plate = base.model:FindFirstChild(name)
		if plate and plate:IsA("BasePart") then
			if plate:GetAttribute("OrigColor") == nil then
				plate:SetAttribute("OrigColor", plate.Color)
				plate:SetAttribute("OrigMaterial", plate.Material.Name)
			end
			local skinColor = if name == "Sol"
				then (if skin.roof then skin.roof:Lerp(Color3.new(0, 0, 0), 0.25) else nil)
				else (if skin.wall then skin.wall:Lerp(Color3.new(1, 1, 1), 0.3) else nil)
			local origColor = plate:GetAttribute("OrigColor")
			local origMaterial = plate:GetAttribute("OrigMaterial")
			if skinColor then
				plate.Color = skinColor
				plate.Material = if plate.MaterialVariant ~= ""
					then Enum.Material.Plastic
					else Enum.Material.SmoothPlastic
			else
				plate.Color = if typeof(origColor) == "Color3" then origColor else plate.Color
				if plate.MaterialVariant ~= "" then
					-- Texture du pack (picots ou bois) : elle ne marche que sur du Plastic.
					plate.Material = Enum.Material.Plastic
				elseif typeof(origMaterial) == "string" then
					plate.Material = TexturePack.material((Enum.Material :: any)[origMaterial])
				end
			end
		end
	end
	-- Texte et couleurs de la grande enseigne, puis décor propre au skin. Depuis le 15/12
	-- (demande de Nephos), seuls Devil Jackpot et Levy (pièces d'échecs) gardent un décor en
	-- plus : les autres skins changent seulement les couleurs.
	base.marquee.Text = skin.sign or "BASE"
	base.marquee.TextColor3 = skin.signText or SIGN_TEXT
	base.marqueeStroke.Color = skin.signStroke or SIGN_STROKE
	base.marqueeBoard.Color = skin.signBoard or SIGN_BOARD
	local oldDeco = base.model:FindFirstChild("DecoSkin")
	if oldDeco then
		oldDeco:Destroy()
	end
	if skin.id == "levy" or skin.id == "inferno" then
		local deco = Instance.new("Model")
		deco.Name = "DecoSkin"
		if skin.id == "levy" then
			-- Nephos (15/12) : « tu peux garder les pièces d'échecs au-dessus ».
			BaseModels.chess(base.center, deco)
		else
			BaseModels.devil(base.center, deco)
		end
		deco.Parent = base.model
	end
end

-- Socles et décorations du jardin : une place par niveau débloqué, la déco posée dessus et
-- son nom (avec son bonus). Reconstruit seulement quand quelque chose change.
local function updateDecos(base: Base, data: Types.PlayerData?)
	local spots = if data
		then GameData.getDecoSpots(DataSystem.getUpgradeLevel(data, "casino"))
		else 0
	local placed: { string } = if data then data.placedDecos else {}
	local signature = `{spots}|{table.concat(placed, ",")}`
	if signature == base.decoSignature then
		return
	end
	base.decoSignature = signature
	if base.decoModel then
		base.decoModel:Destroy()
		base.decoModel = nil
	end
	if spots <= 0 then
		return
	end
	local accent = base.model:GetAttribute("Accent")
	local color = if typeof(accent) == "Color3" then accent else Color3.fromRGB(255, 180, 60)
	local model = Instance.new("Model")
	model.Name = "Decos"
	for index = 1, math.min(spots, #DECO_SPOTS) do
		local spot = DECO_SPOTS[index]
		local at = base.center * CFrame.new(spot.X, 1, spot.Y)
		local decoId = placed[index]
		local deco = decoId and GameData.Decos[decoId]
		-- Socle avec 4 coins à la couleur de la base (et un « + » lumineux si la place est libre).
		local pedestal = BaseModels.pedestal(at, PEDESTAL_HEIGHT, color, deco == nil, model)
		if decoId and deco then
			local _, height =
				DecoModels.build(decoId, at * CFrame.new(0, PEDESTAL_HEIGHT, 0), model)
			local billboard = Instance.new("BillboardGui")
			billboard.Size = UDim2.fromOffset(170, 44)
			billboard.StudsOffset = Vector3.new(0, PEDESTAL_HEIGHT / 2 + height + 1, 0)
			billboard.MaxDistance = 35
			billboard.LightInfluence = 0
			billboard.Parent = pedestal
			local name = Instance.new("TextLabel")
			name.Size = UDim2.fromScale(1, 0.58)
			name.BackgroundTransparency = 1
			name.Font = Enum.Font.FredokaOne
			name.TextScaled = true
			name.Text = deco.name
			name.TextColor3 = GameData.Rarities[deco.rarity].color
			name.TextStrokeTransparency = 0.2
			name.Parent = billboard
			local bonus = Instance.new("TextLabel")
			bonus.Position = UDim2.fromScale(0, 0.58)
			bonus.Size = UDim2.fromScale(1, 0.42)
			bonus.BackgroundTransparency = 1
			bonus.Font = Enum.Font.FredokaOne
			bonus.TextScaled = true
			bonus.Text = `+{deco.bonus}% coins`
			bonus.TextColor3 = Color3.fromRGB(255, 225, 90)
			bonus.TextStrokeTransparency = 0.2
			bonus.Parent = billboard
		end
	end
	model.Parent = base.model
	base.decoModel = model
end

-- Tour d'hôtel derrière le casino ("Casino Upgrade"), aux couleurs du skin porté.
local function updateTower(base: Base, level: number, skinId: string)
	local signature = if level > 0 then `{level}|{skinId}` else ""
	if signature == base.towerSignature then
		return
	end
	base.towerSignature = signature
	-- Le nom flottant passe au-dessus de la tour : de face, il cachait l'enseigne HOTEL (vu
	-- dans Studio le 23/12). De près, le nom se lit sur la plaque de la maison.
	local billboard = base.sign.Parent :: BillboardGui
	billboard.StudsOffset = Vector3.new(0, NAME_HEIGHTS[level + 1] or 50, 0)
	if base.tower then
		base.tower:Destroy()
		base.tower = nil
	end
	if level <= 0 then
		return
	end
	local accent = base.model:GetAttribute("Accent")
	local color = if typeof(accent) == "Color3" then accent else Color3.fromRGB(255, 180, 60)
	local h, sat = color:ToHSV()
	local skin = GameData.getHouseSkin(skinId)
	local index = tonumber(string.match(base.model.Name, "%d+")) or 1
	base.tower = CasinoTower.build(base.center, level, {
		wall = if skin and skin.wall then skin.wall else Color3.fromHSV(h, sat * 0.45, 1),
		wallMaterial = TexturePack.material(
			if skin and skin.wallMaterial then skin.wallMaterial else Enum.Material.Marble
		),
		roof = if skin and skin.roof then skin.roof else color,
		accent = color,
	}, base.model, index * 101 + level)
end

-- Met à jour les établis et l'agrandissement d'une base.
-- (Plus de verrou ni de vol sur les établis depuis le 16/12 : la ville est une zone sûre.)
local function refreshBase(base: Base)
	local owner = base.owner
	local data = owner and DataSystem.get(owner)
	if not owner or not data then
		buildExtension(base, 0)
		applySkin(base, "cottage")
		updateDecos(base, nil)
		updateTower(base, 0, "cottage")
		for _, bench in base.benches do
			bench.status.Text = ""
			local barBack = bench.bar.Parent :: Frame
			barBack.Visible = false
			bench.prompt.Enabled = false
			bench.prompt:SetAttribute("Active", false)
			setDisplay(base, bench, nil)
		end
		updateProtection(base, false)
		return
	end
	buildExtension(base, DataSystem.getUpgradeLevel(data, "expand"))
	updateProtection(base, true)
	applySkin(base, data.houseSkin)
	updateDecos(base, data)
	updateTower(base, DataSystem.getUpgradeLevel(data, "casino"), data.houseSkin)
	rescueChests(data)

	-- Des coffres légendaires achetés attendent : ils se posent tout seuls sur les établis
	-- libres.
	local delivered = false
	while data.pendingChests > 0 do
		local slot = findFreeSlot(data)
		if not slot then
			break
		end
		data.pendingChests -= 1
		data.benches[slot] = {
			chest = "legendaire",
			finishAt = os.time() + crackTimeFor(owner, data, "legendaire"),
		}
		delivered = true
	end
	if delivered then
		DataSystem.replicate(owner)
	end

	for index, bench in base.benches do
		local barBack = bench.bar.Parent :: Frame
		local usable = isSlotOpen(data, index)
		bench.prompt.Enabled = usable
		bench.prompt:SetAttribute("Active", usable)
		if not usable then
			setDisplay(base, bench, nil)
			bench.status.Text = "Buy a Workbench upgrade"
			bench.status.TextColor3 = Color3.fromRGB(200, 200, 210)
			barBack.Visible = false
			continue
		end
		local cracking = data.benches[bench.slot]
		if cracking then
			setDisplay(base, bench, cracking.chest, cracking.size)
			local remaining = cracking.finishAt - os.time()
			if remaining > 0 then
				local total = math.max(remaining, crackTimeFor(owner, data, cracking.chest))
				-- Revenu réel de ce coffre (avec le pass x2, le boost et "Shiny Treasure"),
				-- le même que celui du HUD.
				local income = GameData.getCrackingIncome(
					cracking.chest,
					DataSystem.getBestWorld(data),
					cracking.size
				) * DataSystem.getIncomeMultiplier(owner, data)
				bench.status.Text = `{Format.duration(remaining)}  ·  +{Format.number(income)}/s`
				bench.status.TextColor3 = Color3.fromRGB(255, 230, 120)
				bench.prompt.ActionText = "Please wait..."
				barBack.Visible = true
				bench.bar.Size = UDim2.fromScale(1 - remaining / total, 1)
			else
				local income = GameData.getCrackedIncome(
					cracking.chest,
					DataSystem.getBestWorld(data),
					cracking.size
				) * DataSystem.getIncomeMultiplier(owner, data)
				bench.status.Text = `Cracked! Press E  ·  +{Format.number(income)}/s (x2)`
				bench.status.TextColor3 = Color3.fromRGB(120, 255, 140)
				bench.prompt.ActionText = "Open chest"
				barBack.Visible = false
			end
		else
			setDisplay(base, bench, nil)
			bench.status.Text = "Place a chest here"
			bench.status.TextColor3 = Color3.new(1, 1, 1)
			bench.prompt.ActionText = "Place chest"
			barBack.Visible = false
		end
	end
end

-- Tire au sort la récompense d'un coffre et la donne au joueur : toujours un bonus de
-- pièces, peut-être un pet (surtout le pet exclusif du coffre) et peut-être une décoration
-- pour le casino. La chance des pets équipés augmente les deux (GameData.getPetChance et
-- GameData.getDecoChance).
local function giveReward(
	player: Player,
	data: Types.PlayerData,
	chestId: string,
	size: number?
): Types.Reward
	local chest = GameData.Chests[chestId]
	local best = DataSystem.getBestWorld(data)
	local multiplier = DataSystem.getIncomeMultiplier(player, data)
	local coins = math.floor(
		GameData.getChestIncome(chestId, best, size)
			* chest.crackTime
			* chest.bonusShare
			* random:NextNumber(0.5, 1.5)
			* multiplier
	)
	-- Amélioration Double Loot : parfois les pièces du coffre x2.
	local doubleChance = GameData.DOUBLE_LOOT_PER_LEVEL
		* DataSystem.getUpgradeLevel(data, "doubleLoot")
	if random:NextNumber() < doubleChance then
		coins *= 2
		Remotes.Notify:FireClient(player, "DOUBLE LOOT! x2 coins from this chest!")
	end
	data.coins += coins
	data.totalEarned += coins
	local reward: Types.Reward = { chest = chestId, coins = coins }
	QuestEvents.fire(player, "chest")
	if string.sub(chestId, 1, #GameData.MYTHIC_PREFIX) == GameData.MYTHIC_PREFIX then
		QuestEvents.fire(player, "mythic")
	end
	local luck = DataSystem.getLuckMultiplier(data)
	local chance = GameData.getPetChance(chestId, best, luck)
	if random:NextNumber() < chance then
		local petId = GameData.roll(GameData.getChestDrops(chestId, best), random)
		if DataSystem.addPet(player, data, petId) then
			reward.pet = petId
		else
			Remotes.Notify:FireClient(
				player,
				`You found a {GameData.Pets[petId].name}, but your pet inventory is full! Sell or fuse pets.`
			)
		end
	end
	local decoId = chest.deco
	if decoId and random:NextNumber() < GameData.getDecoChance(chestId, luck) then
		if DataSystem.addDeco(data, decoId) then
			reward.deco = decoId
			-- Annonce pour tout le serveur pour les décos Légendaires et Secrètes.
			local deco = GameData.Decos[decoId]
			local rarity = GameData.Rarities[deco.rarity]
			if rarity.order >= GameData.Rarities.Legendary.order then
				task.delay(2, function()
					Remotes.Announce:FireAllClients(
						`{player.DisplayName} found a {string.upper(deco.rarity)} {deco.name} decoration!`,
						rarity.color
					)
				end)
			end
		end
	end
	return reward
end

function onPromptTriggered(base: Base, bench: Bench, player: Player)
	if base.owner ~= player then
		Remotes.Notify:FireClient(player, "This is not your base!")
		return
	end
	local data = DataSystem.get(player)
	if not data or not bench.prompt.Enabled then
		return
	end

	local cracking = data.benches[bench.slot]
	if cracking then
		local remaining = cracking.finishAt - os.time()
		if remaining > 0 then
			Remotes.Notify:FireClient(player, `{Format.duration(remaining)} more of cracking...`)
			return
		end
		data.benches[bench.slot] = nil
		local reward = giveReward(player, data, cracking.chest, cracking.size)
		DataSystem.replicate(player)
		Remotes.RewardGiven:FireClient(player, reward)
		refreshBase(base)
		return
	end

	local chestId, size = ChestSystem.takeCarried(player)
	if not chestId then
		Remotes.Notify:FireClient(player, "Go find a chest out in the worlds! Farther = better.")
		return
	end
	data.benches[bench.slot] = {
		chest = chestId,
		finishAt = os.time() + crackTimeFor(player, data, chestId),
		size = size,
	}
	refreshBase(base)
end

local function assignBase(player: Player)
	if BaseSystem.getBase(player) then
		return
	end
	for _, base in bases do
		if base.owner == nil then
			base.owner = player
			base.sign.Text = `{player.DisplayName}'s Base`
			base.plate.Text = player.DisplayName
			base.model:SetAttribute("OwnerUserId", player.UserId)
			refreshBase(base)
			teleportToBase(player)
			return
		end
	end
	warn(`[BaseSystem] Plus de base libre pour {player.Name}`)
end

local function releaseBase(player: Player)
	local base = BaseSystem.getBase(player)
	if base then
		base.owner = nil
		base.sign.Text = "" -- base libre : pas de panneau
		base.plate.Text = "FREE"
		base.model:SetAttribute("OwnerUserId", nil)
		refreshBase(base)
	end
end

local function onPlayerAdded(player: Player)
	assignBase(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		task.wait() -- laisse Roblox finir de placer le personnage
		teleportToBase(player)
	end)
end

function BaseSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "Bases"
	for index = 1, BASE_COUNT do
		local base = buildBase(index, folder)
		for _, bench in base.benches do
			wireBench(base, bench)
		end
		table.insert(bases, base)
	end
	folder.Parent = Workspace
	-- Modèles copiés par la fenêtre « My Base » (images 3D des décos).
	DecoModels.previews().Parent = ReplicatedStorage

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(releaseBase)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Quand les données arrivent, on affiche l'état du craquage sauvegardé.
	DataSystem.onLoaded(function(player)
		local base = BaseSystem.getBase(player)
		if base then
			refreshBase(base)
		end
	end)

	-- Mise à jour des compteurs de toutes les bases.
	while true do
		task.wait(0.5)
		for _, base in bases do
			refreshBase(base)
		end
	end
end

return BaseSystem
