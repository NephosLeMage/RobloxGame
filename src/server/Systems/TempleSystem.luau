--!strict
-- Temple de Midas (demande de Nephos du 19/12), dans le monde 20 (Galaxy), à gauche de la
-- route. Ce n'est pas la salle de Levy (pyramide du désert) : c'est un temple noir et or.
--
-- 1. Devant la porte, un autel : on y porte un coffre du monde 20 (normal ou Mythique) et on
--    le sacrifie. Le premier coffre ouvre la porte pour toujours. Chaque coffre compte comme
--    une offrande (20 au plus).
-- 2. Dedans, on voit la rareté Midas Cursed (un pet exposé, fait par le client) et l'autel du
--    rituel : on choisit un de ses pets Soulbound et le nombre d'offrandes à sacrifier
--    (1 = 1 chance sur 1000, 20 = 100 %). Réussi : le pet devient Midas Cursed. Raté : les
--    offrandes sont perdues, le pet reste Soulbound.
-- Le serveur vérifie tout (distance, coffre porté, pet Soulbound, nombre d'offrandes).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local ChestSystem = require(Systems:WaitForChild("ChestSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local RITUAL_RANGE = 16 -- distance max à l'autel du rituel (vérifiée par le serveur)
local COOLDOWN = 1

local TempleSystem = {}

local lastAction: { [Player]: number } = {}
local ritualAltar: BasePart? = nil

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local BLACK = rgb(30, 25, 38)
local STONE = rgb(48, 40, 58)
local GOLD = rgb(255, 195, 50)
local GLOW = rgb(255, 180, 40)

-- Montre au client si la porte est ouverte (TempleController la rend traversable).
local function publish(player: Player, data: any)
	player:SetAttribute("TempleOpen", data.templeOpen == true)
	player:SetAttribute("TempleOffering", data.templeOffering)
end

local function allowed(player: Player): boolean
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < COOLDOWN then
		return false
	end
	lastAction[player] = now
	return true
end

-- Construction (en Parts, aucune image). cf : centre du sol du temple, l'entrée vers la route.
local function build(): BasePart
	local center = GameData.getTemplePosition()
	-- L'entrée regarde la route (x = 0 du monde) : -Z local = vers +X du monde.
	local cf = CFrame.lookAt(center, center + Vector3.xAxis)
	local folder = Instance.new("Model")
	folder.Name = "TempleMidas"

	local function block(x: number, y: number, z: number, size: Vector3, color: Color3): Part
		return Build.part({
			Size = size,
			CFrame = cf * CFrame.new(x, y + size.Y / 2, z),
			Color = color,
		}, folder)
	end
	local function gold(p: Part): Part
		p.Material = Enum.Material.Metal
		p.Reflectance = 0.35
		return p
	end
	local function neon(p: Part): Part
		p.Material = Enum.Material.Neon
		p.CastShadow = false
		return p
	end

	-- Socle à 3 marches.
	block(0, 0, 0, Vector3.new(40, 1, 38), BLACK)
	block(0, 1, 0, Vector3.new(37, 1, 35), STONE)
	block(0, 2, 0, Vector3.new(34, 1, 32), BLACK)
	gold(block(0, 2.95, 0, Vector3.new(30, 0.1, 28), GOLD)).Name = "Sol"
	local floorY = 3

	-- Murs : fond, côtés, et façade avec une porte de 8 studs au milieu.
	local wallHeight = 16
	block(0, floorY, 14.5, Vector3.new(34, wallHeight, 1), STONE)
	for _, side in { -1, 1 } do
		block(side * 16.5, floorY, 0, Vector3.new(1, wallHeight, 30), STONE)
		block(side * 10.5, floorY, -14.5, Vector3.new(13, wallHeight, 1), STONE)
	end
	block(0, floorY + 10, -14.5, Vector3.new(8, wallHeight - 10, 1), STONE)
	-- Bandes dorées en haut et en bas des murs.
	for _, y in { floorY, floorY + wallHeight - 1 } do
		gold(block(0, y, -15.1, Vector3.new(34, 1, 0.3), GOLD))
		gold(block(0, y, 15.1, Vector3.new(34, 1, 0.3), GOLD))
		for _, side in { -1, 1 } do
			gold(block(side * 17.1, y, 0, Vector3.new(0.3, 1, 30.4), GOLD))
		end
	end

	-- Toit en 3 étages, une gemme qui brille tout en haut.
	local roofY = floorY + wallHeight
	gold(block(0, roofY, 0, Vector3.new(38, 1.2, 34), GOLD))
	block(0, roofY + 1.2, 0, Vector3.new(30, 2, 26), BLACK)
	gold(block(0, roofY + 3.2, 0, Vector3.new(20, 2, 16), GOLD))
	block(0, roofY + 5.2, 0, Vector3.new(10, 2, 8), BLACK)
	local gem = neon(block(0, roofY + 7.2, 0, Vector3.new(3, 3, 3), GLOW))
	gem.CFrame = gem.CFrame * CFrame.Angles(math.rad(45), 0, math.rad(45))
	Build.light(gem, GLOW, 40, 2)

	-- Colonnes devant la façade.
	for _, x in { -13, -7, 7, 13 } do
		local base = cf * CFrame.new(x, floorY, -16.6)
		Build.gloss(Build.cylinder(base.Position + Vector3.new(0, 7, 0), 14, 2.2, BLACK, folder))
		gold(Build.cylinder(base.Position + Vector3.new(0, 0.5, 0), 1, 3, GOLD, folder))
		gold(Build.cylinder(base.Position + Vector3.new(0, 14.5, 0), 1, 3, GOLD, folder))
	end
	gold(block(0, floorY + 15, -16.6, Vector3.new(30, 1, 3), GOLD))

	-- Enseigne au-dessus de la porte.
	local sign = block(0, floorY + 10.5, -15.4, Vector3.new(14, 2.6, 0.4), BLACK)
	Build.label(sign, "MIDAS TEMPLE", { Enum.NormalId.Front }, GOLD, rgb(60, 30, 0))

	-- La porte : un voile doré. Le client la rend traversable quand le joueur l'a ouverte
	-- (attribut TempleOpen) ; pour les autres, elle reste un mur.
	local door = neon(block(0, floorY, -14.5, Vector3.new(8, 10, 0.6), GLOW))
	door.Name = "PorteTemple"
	door.Transparency = 0.45
	CollectionService:AddTag(door, "TempleDoor")

	-- Torches dorées sur les murs intérieurs.
	for _, z in { -8, 0, 8 } do
		for _, side in { -1, 1 } do
			local torch = gold(block(side * 15.4, floorY + 6, z, Vector3.new(1, 2, 1), GOLD))
			local flame = neon(block(side * 15.4, floorY + 8, z, Vector3.new(0.8, 1, 0.8), GLOW))
			Build.light(flame, GLOW, 16, 1.2)
			Build.particles(flame, GLOW, {
				Rate = 6,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(1, 2),
				Lifetime = NumberRange.new(0.4, 0.8),
			})
			torch.Name = "Torche"
		end
	end

	-- Présentoir du pet Midas Cursed, au fond (le client pose le pet sur « MidasShowcase »).
	block(0, floorY, 10, Vector3.new(7, 1, 7), BLACK)
	gold(Build.cylinder((cf * CFrame.new(0, floorY + 2.5, 10)).Position, 3, 4.5, GOLD, folder))
	neon(Build.cylinder((cf * CFrame.new(0, floorY + 4.05, 10)).Position, 0.1, 4.6, GLOW, folder))
	local showcase = Build.part({
		Name = "PresentoirMidas",
		Size = Vector3.one,
		CFrame = cf * CFrame.new(0, floorY + 4.1, 10) * CFrame.Angles(0, math.pi, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	}, folder)
	CollectionService:AddTag(showcase, "MidasShowcase")
	Build.particles(showcase, GOLD, { Rate = 8, Speed = NumberRange.new(0.5, 1.5) })
	local showcaseBoard = Instance.new("BillboardGui")
	showcaseBoard.Size = UDim2.fromOffset(260, 60)
	showcaseBoard.StudsOffset = Vector3.new(0, 7, 0)
	showcaseBoard.MaxDistance = 60
	showcaseBoard.LightInfluence = 0
	showcaseBoard.Parent = showcase
	local showcaseText = Instance.new("TextLabel")
	showcaseText.Size = UDim2.fromScale(1, 1)
	showcaseText.BackgroundTransparency = 1
	showcaseText.Font = Enum.Font.FredokaOne
	showcaseText.TextScaled = true
	showcaseText.TextColor3 = GOLD
	showcaseText.Text = "MIDAS CURSED\nAbove Soulbound"
	showcaseText.Parent = showcaseBoard
	local showcaseStroke = Instance.new("UIStroke")
	showcaseStroke.Color = rgb(60, 30, 0)
	showcaseStroke.Thickness = 3
	showcaseStroke.Parent = showcaseText

	-- Autel du rituel, au milieu : ouvre la fenêtre « temple » (TempleRitual côté serveur).
	local altar = block(0, floorY, 2, Vector3.new(7, 3, 4), BLACK)
	altar.Name = "AutelRituel"
	gold(block(0, floorY + 3, 2, Vector3.new(7.4, 0.4, 4.4), GOLD))
	local bowl = neon(block(0, floorY + 3.4, 2, Vector3.new(2, 0.6, 2), GLOW))
	Build.particles(bowl, GLOW, {
		Rate = 14,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(2, 4),
		Lifetime = NumberRange.new(0.6, 1),
		SpreadAngle = Vector2.new(20, 20),
	})
	local ritualPrompt = Instance.new("ProximityPrompt")
	ritualPrompt.ActionText = "Ritual"
	ritualPrompt.ObjectText = "Midas Altar"
	ritualPrompt.MaxActivationDistance = 10
	ritualPrompt.RequiresLineOfSight = false
	ritualPrompt:SetAttribute("OpenPanel", "temple")
	ritualPrompt.Parent = altar

	-- Autel des coffres, devant les marches : on y sacrifie les coffres Galaxy portés.
	local offering = block(0, 0, -25, Vector3.new(6, 3, 6), BLACK)
	offering.Name = "AutelCoffres"
	gold(block(0, 3, -25, Vector3.new(6.4, 0.4, 6.4), GOLD))
	local fire = neon(block(0, 3.4, -25, Vector3.new(3, 0.6, 3), GLOW))
	Build.light(fire, GLOW, 18, 1.5)
	Build.particles(fire, GLOW, {
		Rate = 18,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(3, 5),
		Lifetime = NumberRange.new(0.6, 1),
		SpreadAngle = Vector2.new(15, 15),
	})
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(300, 80)
	board.StudsOffset = Vector3.new(0, 7, 0)
	board.MaxDistance = 90
	board.LightInfluence = 0
	board.Parent = offering
	local boardText = Instance.new("TextLabel")
	boardText.Size = UDim2.fromScale(1, 1)
	boardText.BackgroundTransparency = 1
	boardText.Font = Enum.Font.FredokaOne
	boardText.TextScaled = true
	boardText.TextColor3 = Color3.new(1, 1, 1)
	boardText.Text = "CHEST ALTAR\nSacrifice a Galaxy chest to open the temple"
	boardText.Parent = board
	local boardStroke = Instance.new("UIStroke")
	boardStroke.Color = rgb(60, 30, 0)
	boardStroke.Thickness = 3
	boardStroke.Parent = boardText
	local chestPrompt = Instance.new("ProximityPrompt")
	chestPrompt.Name = "SacrificeCoffre"
	chestPrompt.ActionText = "Sacrifice chest"
	chestPrompt.ObjectText = "Chest Altar"
	chestPrompt.HoldDuration = 0.5
	chestPrompt.MaxActivationDistance = 12
	chestPrompt.RequiresLineOfSight = false
	chestPrompt.Parent = offering
	CollectionService:AddTag(chestPrompt, "TempleChestPrompt")
	chestPrompt.Triggered:Connect(function(player)
		TempleSystem.sacrificeChest(player)
	end)

	folder.Parent = Workspace
	return altar
end

-- Sacrifier le coffre porté sur l'autel devant la porte.
function TempleSystem.sacrificeChest(player: Player)
	local data = DataSystem.get(player)
	if not data or not allowed(player) then
		return
	end
	local chestId, _, stolen = ChestSystem.getCarried(player)
	if not chestId then
		Remotes.Notify:FireClient(player, "Carry a Galaxy chest here to sacrifice it!")
		return
	end
	if stolen then
		Remotes.Notify:FireClient(player, "You can't sacrifice a stolen chest!")
		return
	end
	if not GameData.isTempleChest(chestId) then
		Remotes.Notify:FireClient(player, "Only chests from the Galaxy world (world 20) work here!")
		return
	end
	if data.templeOffering >= GameData.TEMPLE_MAX_OFFERING then
		Remotes.Notify:FireClient(
			player,
			`The altar is full ({GameData.TEMPLE_MAX_OFFERING}/{GameData.TEMPLE_MAX_OFFERING}). Use your offerings inside!`
		)
		return
	end
	ChestSystem.takeCarried(player)
	local first = not data.templeOpen
	data.templeOpen = true
	data.templeOffering += 1
	publish(player, data)
	Remotes.Notify:FireClient(
		player,
		if first
			then "The Midas Temple is open for you! Offerings: 1/20"
			else `Offering accepted! Offerings: {data.templeOffering}/{GameData.TEMPLE_MAX_OFFERING}`
	)
	DataSystem.replicate(player)
end

-- Le rituel : (uid du pet Soulbound, nombre d'offrandes).
local function onRitual(player: Player, uid: any, count: any)
	if typeof(uid) ~= "number" or typeof(count) ~= "number" or count ~= count then
		return
	end
	local data = DataSystem.get(player)
	if not data or not allowed(player) then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local altar = ritualAltar
	if not root or not altar or (root.Position - altar.Position).Magnitude > RITUAL_RANGE then
		Remotes.Notify:FireClient(player, "Go to the altar inside the Midas Temple!")
		return
	end
	if not data.templeOpen then
		return
	end
	count = math.floor(count)
	if count < 1 or count > data.templeOffering then
		Remotes.Notify:FireClient(player, "Not enough offerings! Sacrifice Galaxy chests outside.")
		return
	end
	local pet: any = nil
	for _, owned in data.pets do
		if owned.uid == uid then
			pet = owned
			break
		end
	end
	if not pet or (pet.tier or 0) ~= GameData.FUSE_MAX_TIER then
		Remotes.Notify:FireClient(player, "Only Soulbound pets can be cursed by Midas.")
		return
	end
	data.templeOffering -= count
	local chance = GameData.getMidasChance(count)
	local info = GameData.Pets[pet.id]
	if math.random() < chance then
		pet.tier = GameData.MIDAS_TIER
		local tierInfo = GameData.PetTiers[GameData.MIDAS_TIER]
		Remotes.RewardGiven:FireClient(player, { pet = pet.id, source = tierInfo.name })
		Remotes.Announce:FireAllClients(
			`{player.DisplayName} got a Midas Cursed {info.name}!`,
			tierInfo.color
		)
	else
		Remotes.Notify:FireClient(
			player,
			`Midas refused... {count} offering{if count > 1 then "s" else ""} lost. Your pet stays Soulbound.`
		)
	end
	publish(player, data)
	DataSystem.replicate(player)
end

-- Commande admin (!offer) : donner des offrandes pour tester.
function TempleSystem.giveOfferings(player: Player, amount: number)
	local data = DataSystem.get(player)
	if not data then
		return
	end
	data.templeOpen = true
	data.templeOffering =
		math.clamp(data.templeOffering + math.floor(amount), 0, GameData.TEMPLE_MAX_OFFERING)
	publish(player, data)
	DataSystem.replicate(player)
end

function TempleSystem.start()
	ritualAltar = build()
	Remotes.TempleRitual.OnServerEvent:Connect(onRitual)
	local function onPlayer(player: Player)
		task.spawn(function()
			for _ = 1, 60 do
				local data = DataSystem.get(player)
				if data then
					publish(player, data)
					return
				end
				if not player.Parent then
					return
				end
				task.wait(1)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return TempleSystem
