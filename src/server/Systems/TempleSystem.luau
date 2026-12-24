--!strict
-- Temple de Midas (demandes de Nephos du 19/12). Depuis le 20/12 (« dans une pyramide qui
-- existe déjà, pas une pyramide au monde 20, genre la pyramide mesa »), il est dans le
-- Red Canyon (monde 5), à gauche de la route. Depuis le 24/12, sa façade est taillée dans une
-- falaise rouge (Modules/Temples) : la seule pyramide du jeu est celle du désert (monde 4).
--
-- 1. Devant l'entrée, un autel : on y porte un coffre du monde 20 (normal ou Mythique) et on
--    le sacrifie. Ça ouvre la porte pour toujours (le coffre sert seulement à l'activer). On
--    passe devant le temple en rentrant du monde 20 vers la ville.
-- 2. Dedans, on voit la rareté Midas Cursed (un pet exposé, fait par le client) et l'autel du
--    rituel : on sacrifie 1 à 20 pets Soulbound (1 = 1 chance sur 1000, 20 = 100 %).
--    Réussi : le meilleur des pets sacrifiés revient en Midas Cursed. Raté : ils sont perdus.
-- Le serveur vérifie tout (distance, coffre porté, pets Soulbound).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))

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
local GOLD = rgb(255, 195, 50)
local GLOW = rgb(255, 180, 40)

-- Montre au client si la porte est ouverte (TempleController la rend traversable).
local function publish(player: Player, data: any)
	player:SetAttribute("TempleOpen", data.templeOpen == true)
end

local function allowed(player: Player): boolean
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < COOLDOWN then
		return false
	end
	lastAction[player] = now
	return true
end

-- Construction (en Parts, aucune image). La falaise, la façade et la salle sont un monument
-- (Modules/Temples, posé par Landmarks) : ici on ajoute seulement le voile doré de l'entrée,
-- l'enseigne, l'autel du rituel au milieu de la salle, le présentoir du pet Midas Cursed sur
-- l'estrade du fond, et l'autel des coffres devant l'entrée.
-- Repère : centre du temple au sol, l'entrée regarde -Z (vers la ville).
-- La salle : sol à y = 0,4, plafond à y = 20 ; le couloir d'entrée va de z = -41,5 à -33,
-- il fait 10 de large et 11,4 de haut ; l'estrade du fond est à z = 20 (dessus à y = 1,6).
local function build(): BasePart
	local center = GameData.getTemplePosition()
	local cf = CFrame.new(center)
	local folder = Instance.new("Model")
	folder.Name = "TempleMidas"

	local function block(x: number, y: number, z: number, size: Vector3, color: Color3): Part
		return Build.part({
			Size = size,
			CFrame = cf * CFrame.new(x, y + size.Y / 2, z),
			Color = color,
		}, folder)
	end
	local function neon(p: Part): Part
		p.Material = Enum.Material.Neon
		p.CastShadow = false
		return p
	end
	local floorY = 0.4
	local at = Sculpt.at
	local k = Sculpt.new(folder, cf, 1, { shine = 0.05 })
	local solid: Sculpt.Look = { solid = true }
	local shiny: Sculpt.Look = { shine = 0.3, solid = true }
	local gem = rgb(255, 70, 110)

	-- Enseigne sur le devant du couloir d'entrée, posée juste au-dessus de la poutre dorée de la
	-- porte (elle finit à 12,1 et cachait le bas des lettres, vu le 21/12).
	local sign = block(0, 12.15, -41.95, Vector3.new(13.6, 2.2, 0.3), BLACK)
	Build.label(sign, "MIDAS TEMPLE", { Enum.NormalId.Front }, GOLD, rgb(60, 30, 0))

	-- La porte : un voile doré au fond du couloir. Le client la rend traversable quand le
	-- joueur l'a ouverte (attribut TempleOpen) ; pour les autres, elle reste un mur.
	local door = neon(block(0, 0, -36, Vector3.new(10, 11.4, 0.6), GLOW))
	door.Name = "PorteTemple"
	door.Transparency = 0.45
	CollectionService:AddTag(door, "TempleDoor")

	-- Présentoir du pet Midas Cursed, sur l'estrade du fond (le client pose le pet sur
	-- « MidasShowcase ») : marches noires et or, quatre obélisques et un soleil derrière.
	local dais = 1.6
	k:box(BLACK, 7, 0.6, 7, at(0, dais + 0.3, 20), solid)
	k:cyl(GOLD, 5.2, 1.4, at(0, dais + 1.3, 20), shiny)
	k:cyl(BLACK, 5.4, 0.5, at(0, dais + 1.2, 20), solid)
	k:cyl(GLOW, 4.6, 0.1, at(0, dais + 2.05, 20), Sculpt.NEON)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			k:group(at(x * 4.6, dais, 20 + z * 3.4), function()
				k:box(BLACK, 1.2, 3.4, 1.2, at(0, 1.7, 0), solid)
				k:tri(GOLD, 1.24, 1.1, 1.24, at(0, 3.4, 0), Sculpt.METAL)
				k:box(GLOW, 0.4, 2.2, 1.3, at(0, 1.6, 0), Sculpt.NEON)
			end)
		end
	end
	k:disc(GOLD, 8, 0.6, at(0, dais + 6, 25.2), Sculpt.METAL)
	k:disc(GLOW, 6.6, 0.8, at(0, dais + 6, 25.2), Sculpt.NEON)
	for i = 0, 11 do
		k:tri(
			GOLD,
			1.3,
			2.4,
			0.4,
			at(0, dais + 6, 25.2, 0, 0, i * 30) * at(0, 4.2, 0),
			Sculpt.METAL
		)
	end
	local showcase = Build.part({
		Name = "PresentoirMidas",
		Size = Vector3.one,
		CFrame = cf * CFrame.new(0, dais + 2.1, 20) * CFrame.Angles(0, math.pi, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	}, folder)
	CollectionService:AddTag(showcase, "MidasShowcase")
	Build.particles(showcase, GOLD, { Rate = 8, Speed = NumberRange.new(0.5, 1.5) })
	Build.light(showcase, GLOW, 24, 1.6)
	local showcaseBoard = Instance.new("BillboardGui")
	showcaseBoard.Size = UDim2.fromOffset(260, 60)
	showcaseBoard.StudsOffset = Vector3.new(0, 10.5, 0)
	showcaseBoard.AlwaysOnTop = true -- les cornes du pet le cachaient (test du 19/12)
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
	local altar = block(0, floorY, -2, Vector3.new(7, 3, 4), BLACK)
	altar.Name = "AutelRituel"
	k:box(GOLD, 7.8, 0.6, 4.8, at(0, floorY + 0.3, -2), shiny)
	k:box(GOLD, 7.6, 0.5, 4.6, at(0, floorY + 3.1, -2), shiny)
	for _, z in { -1, 1 } do
		-- Œil doré gravé sur les deux longs côtés, et pierres rouges.
		k:oval(GOLD, 2.8, 1.5, 0.3, at(0, floorY + 1.7, -2 + z * 2), Sculpt.METAL)
		k:ball(GLOW, 0.8, at(0, floorY + 1.7, -2 + z * 2), Sculpt.NEON)
		for _, x in { -1, 1 } do
			k:gem(gem, 0.8, at(x * 2.5, floorY + 1.7, -2 + z * 2))
		end
	end
	for _, x in { -1, 1 } do
		-- Deux mains dorées en coupe, de chaque côté du feu (Midas change tout en or).
		for i = -1, 1 do
			k:oval(
				GOLD,
				0.44,
				1.7,
				0.5,
				at(x * 1.7, floorY + 4, -2 + i * 0.55, 0, 0, x * 26),
				Sculpt.METAL
			)
		end
	end
	k:cyl(GOLD, 2.6, 0.5, at(0, floorY + 3.5, -2), Sculpt.METAL)
	local bowl = k:cyl(GLOW, 2, 0.6, at(0, floorY + 3.6, -2), Sculpt.NEON)
	Build.particles(bowl, GLOW, {
		Rate = 14,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(2, 4),
		Lifetime = NumberRange.new(0.6, 1),
		SpreadAngle = Vector2.new(20, 20),
	})
	Build.light(bowl, GLOW, 20, 1.2)
	local ritualPrompt = Instance.new("ProximityPrompt")
	ritualPrompt.ActionText = "Ritual"
	ritualPrompt.ObjectText = "Midas Altar"
	ritualPrompt.MaxActivationDistance = 10
	ritualPrompt.RequiresLineOfSight = false
	ritualPrompt:SetAttribute("OpenPanel", "temple")
	ritualPrompt.Parent = altar

	-- Deux grandes torches noires et or de chaque côté de l'entrée, dehors.
	for _, side in { -1, 1 } do
		k:group(at(side * 9, 0, -45), function()
			k:cyl(GOLD, 3, 0.8, at(0, 0.4, 0), shiny)
			k:cyl(BLACK, 1.9, 7.6, at(0, 4.2, 0), solid)
			for _, y in { 2.4, 4.6, 6.8 } do
				k:cyl(GOLD, 2.1, 0.5, at(0, y, 0), Sculpt.METAL)
			end
			k:cyl(GOLD, 3.2, 1, at(0, 8.4, 0), shiny)
			k:flame(3, at(0, 8.6, 0), rgb(255, 170, 30), rgb(255, 240, 150))
			local flame = k:ball(GLOW, 0.8, at(0, 9.4, 0), Sculpt.NEON)
			Build.light(flame, GLOW, 18, 1.4)
		end)
	end

	-- Autel des coffres, devant l'entrée : on y sacrifie les coffres Galaxy portés.
	local spot = GameData.TEMPLE_ALTAR
	local offering = block(spot.X, 0, spot.Z, Vector3.new(6, 3, 6), BLACK)
	offering.Name = "AutelCoffres"
	k:box(GOLD, 7, 0.7, 7, at(spot.X, 0.35, spot.Z), shiny)
	k:box(GOLD, 6.6, 0.5, 6.6, at(spot.X, 3.1, spot.Z), shiny)
	Sculpt.around(4, 3, 1.8, function(piece)
		-- Un petit coffre doré gravé sur chaque côté.
		local side = at(spot.X, 0, spot.Z) * piece
		k:box(GOLD, 2.4, 1, 0.3, side * at(0, -0.3, 0), Sculpt.METAL)
		k:box(GOLD, 2.4, 0.7, 0.4, side * at(0, 0.65, 0), Sculpt.METAL)
		k:ball(gem, 0.6, side * at(0, 0.2, -0.2), Sculpt.NEON)
	end)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			k:tri(GOLD, 1, 1.6, 1, at(spot.X + x * 2.7, 3.3, spot.Z + z * 2.7), Sculpt.METAL)
		end
	end
	local fire = k:cyl(GLOW, 3.6, 0.6, at(spot.X, 3.5, spot.Z), Sculpt.NEON)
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
	boardText.Text = "CHEST ALTAR\nSacrifice a Galaxy chest (world 20) to open the temple"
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

-- Sacrifier le coffre porté sur l'autel devant la porte : il ouvre le temple pour toujours.
function TempleSystem.sacrificeChest(player: Player)
	local data = DataSystem.get(player)
	if not data or not allowed(player) then
		return
	end
	if data.templeOpen then
		Remotes.Notify:FireClient(player, "The Midas Temple is already open for you. Go inside!")
		return
	end
	local chestId = ChestSystem.getCarried(player)
	if not chestId then
		Remotes.Notify:FireClient(player, "Carry a Galaxy chest here to open the temple!")
		return
	end
	if not GameData.isTempleChest(chestId) then
		Remotes.Notify:FireClient(player, "Only chests from the Galaxy world (world 20) work here!")
		return
	end
	ChestSystem.takeCarried(player)
	data.templeOpen = true
	publish(player, data)
	Remotes.Notify:FireClient(
		player,
		"The Midas Temple is open for you! Sacrifice Soulbound pets inside."
	)
	DataSystem.replicate(player)
end

-- Le rituel : la liste des uid des pets Soulbound à sacrifier (1 à 20, tous différents).
-- Réussi : le meilleur d'entre eux revient en Midas Cursed. Raté : ils sont tous perdus.
local function onRitual(player: Player, uids: any)
	if typeof(uids) ~= "table" then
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
	-- Vérifie la liste : des nombres, sans doublon, 20 au plus, tous des pets Soulbound.
	local chosen: { any } = {}
	local seen: { [number]: boolean } = {}
	for key, uid in uids do
		if
			typeof(key) ~= "number"
			or typeof(uid) ~= "number"
			or uid ~= uid -- NaN
			or seen[uid]
		then
			return
		end
		seen[uid] = true
		if #chosen >= GameData.TEMPLE_MAX_SACRIFICE then
			return
		end
		local found: any = nil
		for _, owned in data.pets do
			if owned.uid == uid then
				found = owned
				break
			end
		end
		if not found or (found.tier or 0) ~= GameData.FUSE_MAX_TIER then
			Remotes.Notify:FireClient(player, "Only Soulbound pets can be sacrificed to Midas.")
			return
		end
		table.insert(chosen, found)
	end
	if #chosen == 0 then
		return
	end
	-- Le meilleur pet choisi (le plus de chance) : c'est lui qui devient Midas Cursed.
	local best = chosen[1]
	local wasEquipped = false
	for _, owned in chosen do
		wasEquipped = wasEquipped or owned.equipped
		if GameData.getPetLuck(owned.id, owned.tier) > GameData.getPetLuck(best.id, best.tier) then
			best = owned
		end
	end
	for _, owned in chosen do
		for index, other in data.pets do
			if other.uid == owned.uid then
				table.remove(data.pets, index)
				break
			end
		end
	end
	local count = #chosen
	local chance = GameData.getMidasChance(count)
	local info = GameData.Pets[best.id]
	if math.random() < chance then
		table.insert(data.pets, {
			uid = data.nextUid,
			id = best.id,
			equipped = wasEquipped,
			tier = GameData.MIDAS_TIER,
		})
		data.nextUid += 1
		local tierInfo = GameData.PetTiers[GameData.MIDAS_TIER]
		Remotes.RewardGiven:FireClient(
			player,
			{ pet = best.id, tier = GameData.MIDAS_TIER, source = "Midas Temple" }
		)
		Remotes.Announce:FireAllClients(
			`{player.DisplayName} got a Midas Cursed {info.name}!`,
			tierInfo.color
		)
	else
		Remotes.Notify:FireClient(
			player,
			`Midas refused... {count} Soulbound pet{if count > 1 then "s" else ""} lost.`
		)
	end
	DataSystem.replicate(player)
end

-- Commande admin (!temple) : ouvrir le temple sans coffre, pour tester.
function TempleSystem.open(player: Player)
	local data = DataSystem.get(player)
	if not data then
		return
	end
	data.templeOpen = true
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
