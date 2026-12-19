--!strict
-- Les œufs : posés sur la place de chaque monde. On s'approche, on appuie sur E,
-- et si on a assez de pièces, un pet sort au hasard (chances affichées au-dessus de l'œuf).
-- Le tirage est fait par le serveur.
--
-- 19/12 : l'œuf du Jardin VIP suit la progression du joueur (GameData.resolveEgg), et les
-- œufs Robux sont de vrais œufs posés dans la ville (on les paie en Robux, avec la même
-- animation d'éclosion). Le panneau de ces œufs est rempli par le client (EggBoardController),
-- car leurs chances et leur prix changent d'un joueur à l'autre.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local QuestEvents =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("QuestEvents"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local LuckyHour = require(Shared:WaitForChild("LuckyHour"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))
local ShopSystem = require(script.Parent:WaitForChild("ShopSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local COOLDOWN = 2.2 -- secondes entre deux œufs (le temps de voir l'animation)
local AUTO_RANGE = 16 -- distance max de l'œuf pour l'éclosion automatique
local PROMPT_GAP = 74 -- pixels entre les boutons x1, x3 et x10 (un bouton fait 72 px de haut)

local EggSystem = {}

local random = Random.new()
local lastHatch: { [Player]: number } = {}
local standPositions: { [string]: Vector3 } = {}
local autoHatch: { [Player]: string } = {} -- œuf choisi pour l'éclosion automatique

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

-- Combien d'œufs le joueur peut ouvrir d'un coup (selon ses pass).
local function maxHatch(player: Player): number
	if PassSystem.owns(player, "tenHatch") then
		return 10
	elseif PassSystem.owns(player, "tripleHatch") then
		return 3
	end
	return 1
end

-- Ouvre `wanted` œufs (1, 3 ou 10). Renvoie false si on ne peut pas (pas assez de pièces...).
local function hatch(player: Player, egg: GameData.EggInfo, wanted: number): boolean
	local now = os.clock()
	if lastHatch[player] and now - lastHatch[player] < COOLDOWN then
		return true
	end

	local data = DataSystem.get(player)
	-- Les œufs Robux se paient en Robux (ShopSystem), jamais en pièces.
	if not data or egg.product then
		return false
	end
	-- L'œuf caché de la pyramide (Levy) est réservé aux admins.
	if egg.hidden and player:GetAttribute("IsAdmin") ~= true then
		Remotes.Notify:FireClient(player, "This egg is for admins only!")
		return false
	end
	if egg.dynamic == "vip" and not PassSystem.owns(player, "vipWorld") then
		Remotes.Notify:FireClient(player, "This egg is for VIP players!")
		return false
	end
	-- Prix et pets pour CE joueur (l'œuf VIP suit son meilleur monde), et Egg Sale.
	local basePrice, drops = GameData.resolveEgg(egg, DataSystem.getBestWorld(data))
	local price = math.max(1, math.floor(basePrice * LuckyHour.eggPriceFactor()))
	if data.coins < price then
		Remotes.Notify:FireClient(player, `You need {Format.number(price)} coins for this egg.`)
		Remotes.Offer:FireClient(player, "coins", price - data.coins)
		return false
	end
	local room = GameData.MAX_INVENTORY - #data.pets
	if room <= 0 then
		Remotes.Notify:FireClient(player, "Inventory full! Sell some pets.")
		return false
	end
	lastHatch[player] = now
	local count = math.min(wanted, room, math.floor(data.coins / price))
	local pets = {}
	for _ = 1, count do
		data.coins -= price
		local petId = GameData.roll(drops, random)
		DataSystem.addPet(player, data, petId)
		table.insert(pets, petId)
	end
	QuestEvents.fire(player, "hatch", count)
	DataSystem.replicate(player)
	local reward: Types.Reward = { egg = egg.id, pet = pets[1], pets = pets }
	Remotes.RewardGiven:FireClient(player, reward)
	return true
end

-- Éclosion automatique (pass Auto Hatch) : tant que le joueur reste près de l'œuf choisi.
local function autoHatchLoop()
	while true do
		task.wait(0.5)
		for player, eggId in autoHatch do
			local egg = GameData.getEgg(eggId)
			local position = standPositions[eggId]
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not egg or not position or not PassSystem.owns(player, "autoHatch") then
				autoHatch[player] = nil
			elseif root and (root.Position - position).Magnitude <= AUTO_RANGE then
				if not hatch(player, egg, maxHatch(player)) then
					autoHatch[player] = nil
					player:SetAttribute("AutoHatch", nil)
				end
			end
		end
	end
end

-- Socle et œuf cartoon (le même pour tous les œufs). Renvoie le socle, la coquille et la
-- demi-hauteur de l'œuf.
local function buildEggVisual(
	egg: GameData.EggInfo,
	cframe: CFrame,
	model: Model
): (Part, BasePart, number)
	local pedestal = part({
		Name = "Socle",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 9, 9),
		CFrame = cframe * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 255, 255),
	}, model)
	part({
		Name = "Anneau",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 9.6, 9.6),
		CFrame = cframe * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = egg.color,
		Material = Enum.Material.Neon,
	}, model)

	-- L'œuf cartoon : coquille brillante, bande en zigzag, gros pois posés sur la coquille,
	-- reflet blanc et étincelles. Il flotte et tourne (animé par le client).
	local eggVisual = Instance.new("Model")
	eggVisual.Name = "OeufVisuel"
	eggVisual.Parent = model
	local center = cframe * CFrame.new(0, 5.6, 0)
	local a, b = 2.6, 3.4 -- demi-largeur et demi-hauteur de l'œuf
	local shell = Build.gloss(
		Build.oval(center.Position, Vector3.new(a * 2, b * 2, a * 2), egg.color, eggVisual),
		0.18
	)
	shell.Name = "Oeuf"
	local light = egg.color:Lerp(Color3.new(1, 1, 1), 0.55)
	local dark = egg.color:Lerp(Color3.new(0, 0, 0), 0.25)
	-- Bande en zigzag autour du milieu et gros pois : des petites boules à moitié
	-- enfoncées dans la coquille (rien ne dépasse de la silhouette).
	local function bead(normal: Vector3, diameter: number, color: Color3)
		local surface = center.Position + Vector3.new(normal.X * a, normal.Y * b, normal.Z * a)
		local p =
			Build.ball(surface - normal.Unit * diameter * 0.3, diameter, color, eggVisual, false)
		p.CastShadow = false
		Build.gloss(p, 0.1)
	end
	for i = 0, 17 do
		local angle = i / 18 * math.pi * 2
		local y = if i % 2 == 0 then 0.12 else -0.12 -- en cosinus de l'angle vertical
		local horizontal = math.sqrt(1 - y * y)
		bead(Vector3.new(math.cos(angle) * horizontal, y, math.sin(angle) * horizontal), 0.8, light)
	end
	for i = 1, 8 do
		local theta = i / 8 * math.pi * 2 + (if i % 2 == 0 then 0.4 else 0)
		local phi = if i % 2 == 0 then math.rad(42) else math.rad(128)
		local normal = Vector3.new(
			math.cos(theta) * math.sin(phi),
			math.cos(phi),
			math.sin(theta) * math.sin(phi)
		)
		bead(normal, 1.2, if i % 3 == 0 then dark else Color3.new(1, 1, 1))
	end
	-- Reflet blanc en haut à gauche (donne l'effet "brillant" cartoon).
	local shine = Build.oval(
		(center * CFrame.new(-1.2, 1.6, -1.6)).Position,
		Vector3.new(0.7, 1.3, 0.4),
		Color3.new(1, 1, 1),
		eggVisual
	)
	shine.CanCollide = false
	shine.Transparency = 0.15
	shine.Material = Enum.Material.Neon
	-- Contour noir cartoon autour de l'œuf.
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(35, 25, 45)
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = eggVisual
	eggVisual.PrimaryPart = shell
	-- Test sur téléphone du 15/12 : « bug de collision sur les œufs ». L'œuf flotte et tourne
	-- (bougé par le client) : s'il est solide, il pousse et coince les joueurs. Il ne touche
	-- plus rien, et un bloc invisible qui ne bouge pas fait le mur à sa place.
	for _, piece in eggVisual:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.CanCollide = false
			piece.CanTouch = false
		end
	end
	part({
		Name = "Collision",
		Size = Vector3.new(a * 2, b * 2 + 1.2, a * 2),
		CFrame = center,
		Transparency = 1,
		CastShadow = false,
	}, model)
	Build.float(eggVisual, 0.6)
	Build.spin(eggVisual, 0.5)
	Build.particles(shell, egg.color:Lerp(Color3.new(1, 1, 1), 0.3), { Rate = 4 })
	return pedestal, shell, b
end

-- Panneau vide au-dessus d'un œuf qui suit la progression : le client le remplit avec le
-- prix et les chances de SON joueur (EggBoardController).
local function dynamicBoard(egg: GameData.EggInfo, shell: BasePart, eggHalfHeight: number)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Panneau"
	billboard.Size = UDim2.fromScale(8, 6)
	billboard.StudsOffset = Vector3.new(0, eggHalfHeight + 4.4, 0)
	billboard.MaxDistance = 70
	billboard:SetAttribute("EggId", egg.id)
	billboard:SetAttribute("EggHalfHeight", eggHalfHeight)
	billboard.Parent = shell
	CollectionService:AddTag(billboard, "DynamicEggBoard")
end

local function buildStand(egg: GameData.EggInfo, cframe: CFrame, parent: Instance)
	local model = Instance.new("Model")
	model.Name = egg.name
	-- L'œuf caché (admins seulement) est invisible chez les autres joueurs (AdminController).
	if egg.hidden then
		CollectionService:AddTag(model, "AdminOnly")
	end
	local pedestal, shell, b = buildEggVisual(egg, cframe, model)

	local prompt = Instance.new("ProximityPrompt")
	-- L'œuf VIP : le client écrit le prix de son joueur (EggBoardController).
	prompt.ActionText = if egg.dynamic then "Hatch" else `Hatch ({Format.number(egg.price)} coins)`
	prompt.ObjectText = if egg.hidden then `{egg.name} (admins only)` else egg.name
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("EggId", egg.id)
	-- Sur téléphone, un seul bouton était montré (tous les choix utilisent le même « tap ») :
	-- on ne pouvait pas choisir x3 ou x10. AlwaysShow montre les 3 boutons.
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	-- Les 3 boutons sont sur la même pièce : sans décalage, ils se cachaient l'un l'autre
	-- sur téléphone. Chacun a sa ligne (x1 en haut, puis x3, puis x10). Test du 15/12 :
	-- un décalage Y positif fait MONTER le bouton.
	prompt.UIOffset = Vector2.new(0, PROMPT_GAP)
	prompt.Parent = pedestal
	prompt.Triggered:Connect(function(player)
		hatch(player, egg, 1)
	end)
	-- Boutons x3 et x10 (pass Triple Hatch et Ten Hatch). Sans le pass, on propose de l'acheter.
	if not egg.hidden then
		for _, option in
			{
				{ count = 3, pass = "tripleHatch", key = Enum.KeyCode.T },
				{ count = 10, pass = "tenHatch", key = Enum.KeyCode.Y },
			}
		do
			local multi = Instance.new("ProximityPrompt")
			multi.Name = `Hatch{option.count}`
			multi.ActionText = `Hatch x{option.count}`
			multi.ObjectText = egg.name
			multi.KeyboardKeyCode = option.key
			multi.MaxActivationDistance = 10
			multi.RequiresLineOfSight = false
			multi:SetAttribute("EggId", egg.id)
			multi.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
			multi.UIOffset = Vector2.new(0, if option.count == 3 then 0 else -PROMPT_GAP)
			multi.Parent = pedestal
			multi.Triggered:Connect(function(player)
				if
					PassSystem.owns(player, option.pass)
					or (option.count == 3 and PassSystem.owns(player, "tenHatch"))
				then
					hatch(player, egg, option.count)
					return
				end
				local pass = Monetization.getPass(option.pass)
				if pass and pass.id ~= 0 then
					MarketplaceService:PromptGamePassPurchase(player, pass.id)
				else
					Remotes.Notify:FireClient(
						player,
						`Get the {if pass then pass.name else "hatch"} pass to open {option.count} eggs at once!`
					)
				end
			end)
		end
	end
	standPositions[egg.id] = pedestal.Position

	if egg.dynamic then
		dynamicBoard(egg, shell, b)
		model.PrimaryPart = pedestal
		model.Parent = parent
		return
	end

	-- Panneau avec le prix et les chances.
	local billboard = Instance.new("BillboardGui")
	-- Taille en studs (et plus en pixels) : on sait exactement où tombe le bas du panneau.
	-- Test du 16/12 : avec 5 pets (mondes 5, 10, 15, 20), la dernière ligne était cachée par
	-- l'œuf. Le bas du panneau est maintenant 1,4 stud au-dessus du haut de l'œuf.
	local panelHeight = (60 + 24 * #egg.drops) * 0.04
	billboard.Size = UDim2.fromScale(8, panelHeight)
	billboard.StudsOffset = Vector3.new(0, b + 1.4 + panelHeight / 2, 0)
	billboard.MaxDistance = 70
	billboard.Parent = shell
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(40, 42, 60)
	frame.BackgroundTransparency = 0.15
	frame.Parent = billboard
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 12)
	round.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = frame

	local function line(text: string, color: Color3, height: number)
		local label = Instance.new("TextLabel")
		-- Hauteur en part du panneau (le panneau a une taille en studs).
		label.Size = UDim2.new(0.95, 0, height / (60 + 24 * #egg.drops), 0)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		label.Parent = frame
	end
	line(egg.name, Color3.new(1, 1, 1), 26)
	line(`{Format.number(egg.price)}`, Color3.fromRGB(255, 215, 70), 24)
	for _, odd in GameData.getOdds(egg.drops) do
		local info = GameData.Pets[odd.pet]
		-- Chance en « 1 sur n » (demande de Nephos du 15/12).
		line(`{info.name} : {Format.odds(odd.percent)}`, GameData.Rarities[info.rarity].color, 22)
	end

	model.PrimaryPart = pedestal
	model.Parent = parent
end

-- Les œufs Robux de la ville (demande de Nephos du 19/12 : « ajoute les œufs Robux comme
-- de vrais œufs ») : deux œufs sous une arche « ROBUX EGGS », sur le cercle des boutiques.
-- Touche E = acheter (fenêtre d'achat Roblox). Le pet sort avec l'animation d'éclosion.
-- Cachés (invite éteinte, panneau « not available ») là où les achats au hasard sont
-- interdits : le serveur refuse aussi (ShopSystem.requestProduct).
local function buildRobuxEggs(parent: Instance)
	local angle = math.rad(GameData.ROBUX_EGGS_ANGLE)
	local ground = Vector3.new(math.sin(angle), 0, math.cos(angle)) * GameData.ROBUX_EGGS_DISTANCE
	-- L'arche et les œufs regardent la place (le centre de la ville).
	local facing = CFrame.lookAt(ground, Vector3.new(0, 0, 0))
	local stall = Instance.new("Model")
	stall.Name = "OeufsRobux"
	-- Tapis doré sous les deux œufs.
	Build.gloss(
		Build.part({
			Name = "Tapis",
			Size = Vector3.new(28, 0.4, 14),
			CFrame = facing * CFrame.new(0, 0.2, 0),
			Color = Color3.fromRGB(255, 200, 60),
		}, stall),
		0.2
	)
	Build.arch(
		facing * CFrame.new(0, 0, 2),
		14,
		Color3.fromRGB(90, 200, 255),
		Color3.fromRGB(255, 200, 60),
		stall,
		"ROBUX EGGS"
	)
	for index, egg in GameData.ShopEggs do
		local product = egg.product and Monetization.getProduct(egg.product)
		local model = Instance.new("Model")
		model.Name = egg.name
		local cframe = facing * CFrame.new(if index == 1 then -6.5 else 6.5, 0, 0)
		local pedestal, shell, b = buildEggVisual(egg, cframe, model)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "AcheterOeuf"
		prompt.ActionText = if product then `Buy (R$ {product.price})` else "Buy"
		prompt.ObjectText = egg.name
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("RobuxEgg", egg.id)
		prompt.Parent = pedestal
		-- Éteinte au départ : le client l'allume si les achats au hasard sont permis.
		prompt.Enabled = false
		CollectionService:AddTag(prompt, "RobuxEggPrompt")
		prompt.Triggered:Connect(function(player)
			if egg.product then
				ShopSystem.requestProduct(player, egg.product)
			end
		end)
		dynamicBoard(egg, shell, b)
		model.PrimaryPart = pedestal
		model.Parent = stall
	end
	stall.Parent = parent
end

function EggSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "Oeufs"
	-- Chaque œuf est posé à l'entrée de son monde, à côté de la route.
	-- (L'œuf Mystery a une place fixe : au milieu de la salle de la pyramide du désert.)
	for _, egg in GameData.Eggs do
		local stand = GameData.getEggStand(egg)
		if stand then
			buildStand(egg, stand, folder)
		end
	end
	buildRobuxEggs(folder)
	folder.Parent = Workspace

	Players.PlayerRemoving:Connect(function(player)
		lastHatch[player] = nil
		autoHatch[player] = nil
	end)

	Remotes.SetAutoHatch.OnServerEvent:Connect(function(player, eggId: any)
		if
			typeof(eggId) == "string"
			and GameData.getEgg(eggId)
			and not (GameData.getEgg(eggId) :: GameData.EggInfo).product
			and PassSystem.owns(player, "autoHatch")
		then
			autoHatch[player] = eggId
			player:SetAttribute("AutoHatch", eggId)
		else
			autoHatch[player] = nil
			player:SetAttribute("AutoHatch", nil)
		end
	end)
	task.spawn(autoHatchLoop)
end

return EggSystem
