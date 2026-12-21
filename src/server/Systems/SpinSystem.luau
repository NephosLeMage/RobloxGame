--!strict
-- La roue Robux (Lucky Wheel). Les tours s'achètent en Robux (ShopSystem : spin1, spin5)
-- et restent dans la sauvegarde (data.spins) jusqu'à ce qu'on les utilise.
-- Quand le joueur tourne la roue, le serveur tire la case (chances dans
-- shared/LuckyWheel.luau), retire le tour et donne le gain tout de suite (rien n'est perdu
-- si le joueur part pendant l'animation), puis dit au client sur quelle case s'arrêter.
-- La roue est un achat au hasard : refusée dans les pays qui l'interdisent (PolicyService,
-- attribut "RandomItemsRestricted" posé par ShopSystem).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local LuckyWheel = require(Shared:WaitForChild("LuckyWheel"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))
local ShopSystem = require(script.Parent:WaitForChild("ShopSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

-- Grande roue décorative dans la ville, sur le cercle des boutiques, à gauche de la route
-- du Jardin VIP (angle 202,5°). Son rond rose ouvre la fenêtre de la roue.
local TOWN_WHEEL_ANGLE = 202.5
local TOWN_WHEEL_DISTANCE = 95
local TOWN_WHEEL_RADIUS = 8
local TOWN_WHEEL_HEIGHT = 10.5

local SpinSystem = {}

local random = Random.new()
local busyUntil: { [Player]: number } = {}

-- Annonce pour tout le serveur, quand la roue du joueur s'est arrêtée (pas avant : ça
-- gâcherait la surprise).
local function announceLater(message: string, color: Color3)
	task.delay(LuckyWheel.SPIN_TIME + 0.3, function()
		Remotes.Announce:FireAllClients(message, color)
	end)
end

-- Pièces : une durée du revenu des coffres, avec un minimum.
local function giveCoins(player: Player, data: Types.PlayerData, big: boolean): number
	local reference = ShopSystem.coinReference(player, data)
	local amount = if big
		then math.max(LuckyWheel.BIG_COINS_MIN, reference * LuckyWheel.BIG_COINS_HOURS * 3600)
		else math.max(LuckyWheel.COINS_MIN, reference * LuckyWheel.COINS_MINUTES * 60)
	amount = math.floor(amount)
	data.coins += amount
	data.totalEarned += amount
	return amount
end

-- Donne le gain d'une case. Renvoie le texte à afficher et le pet gagné (ou nil).
local function giveSegment(
	player: Player,
	data: Types.PlayerData,
	segment: LuckyWheel.Segment
): (string, string?)
	local id = segment.id
	if id == "pass" then
		local choices: { Monetization.PassInfo } = {}
		for _, pass in Monetization.GamePasses do
			if pass.key ~= "starter" and not PassSystem.owns(player, pass.key) then
				table.insert(choices, pass)
			end
		end
		if #choices == 0 then
			-- Le joueur a déjà tous les pass : un gros tas de pièces à la place.
			local amount = giveCoins(player, data, true)
			return `You own every pass! +{Format.number(amount)} coins`, nil
		end
		local pass = choices[random:NextInteger(1, #choices)]
		DataSystem.grantSavedPass(player, data, pass.key)
		announceLater(
			`{player.DisplayName} won the {pass.name} Game Pass on the Lucky Wheel!`,
			segment.color
		)
		return `Game Pass: {pass.name}!`, nil
	elseif id == "coins" or id == "bigCoins" then
		local amount = giveCoins(player, data, id == "bigCoins")
		return `+{Format.number(amount)} coins`, nil
	elseif id == "boost" then
		ShopSystem.addBoost(data)
		return "Boost x2 for 30 minutes!", nil
	elseif id == "chest" then
		data.pendingChests += 1
		return "A Legendary Chest is waiting at your workbench!", nil
	elseif id == "egg" or id == "luckyCat" or id == "jackpot" then
		local petId = if id == "egg"
			then ShopSystem.rollRobuxEggPet(player, "big")
			elseif id == "jackpot" then LuckyWheel.JACKPOT_PET
			else LuckyWheel.LUCKY_PET
		ShopSystem.forceAddPet(player, data, petId, true)
		local info = GameData.Pets[petId]
		local rarity = GameData.Rarities[info.rarity]
		if rarity.order >= GameData.Rarities.Legendary.order then
			announceLater(
				`{player.DisplayName} won a {string.upper(info.rarity)} {info.name} on the Lucky Wheel!`,
				rarity.color
			)
		end
		return `{info.name} ({info.rarity}) +{info.luck}% luck`, petId
	end
	return "", nil
end

local function onSpin(player: Player)
	local now = os.clock()
	if (busyUntil[player] or 0) > now then
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	if player:GetAttribute("RandomItemsRestricted") ~= false then
		Remotes.Notify:FireClient(player, "The Lucky Wheel is not available in your country.")
		return
	end
	if data.spins <= 0 then
		Remotes.Notify:FireClient(player, "No spins left: get more with the buttons below!")
		return
	end
	busyUntil[player] = now + LuckyWheel.SPIN_TIME
	data.spins -= 1
	local index = LuckyWheel.roll(random)
	local text, petId = giveSegment(player, data, LuckyWheel.Segments[index])
	DataSystem.replicate(player)
	Remotes.SpinResult:FireClient(player, index, text, petId)
end

------------------------------------------------------------------------
-- La grande roue de la ville (décor qui tourne doucement)
------------------------------------------------------------------------

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function buildTownWheel()
	local folder = Instance.new("Model")
	folder.Name = "LuckyWheel"
	local angle = math.rad(TOWN_WHEEL_ANGLE)
	local ground = Vector3.new(math.sin(angle), 0, math.cos(angle)) * TOWN_WHEEL_DISTANCE
	local toPlaza = (-ground).Unit -- la roue regarde la place
	local up = Vector3.yAxis
	local side = toPlaza:Cross(up)
	local hub = ground + up * TOWN_WHEEL_HEIGHT
	local white = rgb(255, 255, 255)
	local gold = rgb(255, 205, 60)
	local dark = rgb(60, 40, 90)

	-- Socle rond et pied derrière la roue.
	Build.gloss(Build.cylinder(ground + up * 0.5, 1, 13, rgb(255, 120, 200), folder))
	Build.gloss(Build.cylinder(ground + up * 1.2, 0.4, 11, white, folder))
	Build.gloss(
		Build.cylinder(
			ground - toPlaza * 1.4 + up * (TOWN_WHEEL_HEIGHT / 2 + 1),
			TOWN_WHEEL_HEIGHT,
			1.8,
			white,
			folder
		)
	)

	-- La roue : un modèle dont l'axe (Y local du moyeu) pointe vers la place, pour que le
	-- client la fasse tourner sur elle-même (étiquette "Spin").
	local wheel = Instance.new("Model")
	wheel.Name = "Roue"
	local frame = CFrame.fromMatrix(hub, side, toPlaza, up)
	local hubPart = Build.part({
		Name = "Moyeu",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, 2.6, 2.6),
		-- Cylindre couché le long de l'axe de la roue.
		CFrame = frame * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = gold,
		CanCollide = false,
	}, wheel)
	Build.gloss(hubPart)
	-- Le pivot du modèle garde l'orientation "frame" (axe Y = axe de la roue).
	local function point(degrees: number, radius: number, depth: number): Vector3
		local a = math.rad(degrees)
		return (frame * CFrame.new(math.sin(a) * radius, depth, math.cos(a) * radius)).Position
	end
	-- Fond sombre un peu plus grand (bord de la roue).
	Build.part({
		Name = "Bord",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, TOWN_WHEEL_RADIUS * 2 + 1.6, TOWN_WHEEL_RADIUS * 2 + 1.6),
		CFrame = frame * CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = dark,
		CanCollide = false,
	}, wheel)
	local count = #LuckyWheel.Segments
	local step = 360 / count
	local cuts = 3
	for index, segment in LuckyWheel.Segments do
		local center = (index - 1) * step
		-- Trois épaisseurs qui se suivent : deux cases voisines ne clignotent pas au bord.
		local thickness = 0.6 + (index % 3) * 0.03
		for cut = 0, cuts - 1 do
			local a1 = center - step / 2 + cut * step / cuts
			local a2 = a1 + step / cuts
			local p1 = point(a1, TOWN_WHEEL_RADIUS, 0)
			local p2 = point(a2, TOWN_WHEEL_RADIUS, 0)
			local m = (p1 + p2) / 2
			local center3 = point(0, 0, 0)
			Build.rightTriangle(center3, m, p1, thickness, segment.color, wheel)
			Build.rightTriangle(center3, m, p2, thickness, segment.color, wheel)
		end
		-- Séparation blanche entre deux cases.
		local edge = math.rad(center - step / 2)
		Build.part({
			Name = "Separation",
			Size = Vector3.new(0.3, 0.2, TOWN_WHEEL_RADIUS),
			CFrame = frame * CFrame.Angles(0, edge, 0) * CFrame.new(0, 0.35, TOWN_WHEEL_RADIUS / 2),
			Color = white,
			CanCollide = false,
		}, wheel)
	end
	-- Ampoules tout autour.
	for k = 0, 23 do
		local bulb = Build.ball(
			point(k * 15, TOWN_WHEEL_RADIUS + 0.35, 0.2),
			0.7,
			if k % 2 == 0 then gold else white,
			wheel,
			false
		)
		bulb.Material = Enum.Material.Neon
	end
	Build.light(hubPart, rgb(255, 140, 220), 22, 1.4)
	-- Pas de PrimaryPart : il remplacerait le pivot « frame » (axe Y = axe de la roue), et la
	-- roue basculait comme une pièce au lieu de tourner sur elle-même (test Studio du 15/12).
	wheel.WorldPivot = frame
	wheel.Parent = folder
	Build.spin(wheel, 0.35)

	-- Flèche fixe en haut (losange rouge) et enseigne.
	Build.part({
		Name = "Fleche",
		Size = Vector3.new(1.6, 1.6, 0.8),
		CFrame = CFrame.lookAt(
			hub + up * (TOWN_WHEEL_RADIUS + 0.9) + toPlaza * 0.9,
			hub + up * (TOWN_WHEEL_RADIUS + 0.9) + toPlaza * 2
		) * CFrame.Angles(0, 0, math.rad(45)),
		Color = rgb(240, 50, 60),
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, folder)
	local signPosition = hub + up * (TOWN_WHEEL_RADIUS + 3.6)
	local sign = Build.gloss(Build.part({
		Name = "Enseigne",
		Size = Vector3.new(15, 3.4, 0.8),
		CFrame = CFrame.lookAt(signPosition, signPosition + toPlaza),
		Color = rgb(255, 90, 180),
	}, folder))
	Build.label(sign, "LUCKY WHEEL", { Enum.NormalId.Front }, gold)

	-- Rond rose devant la roue : touche E pour ouvrir la fenêtre de la roue.
	local padPosition = ground + toPlaza * 9 + up * 0.2
	local pad = Build.part({
		Name = "RondRoue",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 8, 8),
		CFrame = CFrame.new(padPosition) * CFrame.Angles(0, 0, math.rad(90)),
		Color = rgb(255, 120, 200),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Transparency = 0.15,
	}, folder)
	Build.particles(pad, rgb(255, 190, 230), {
		Rate = 6,
		EmissionDirection = Enum.NormalId.Right,
		Speed = NumberRange.new(1, 2),
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LuckyWheelPrompt"
	prompt.ActionText = "Spin"
	prompt.ObjectText = "Lucky Wheel"
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OpenPanel", "wheel")
	prompt.Parent = pad
	-- Le client l'éteint si la roue est interdite dans le pays du joueur (TownController).
	CollectionService:AddTag(prompt, "LuckyWheelPrompt")

	folder.Parent = Workspace
end

function SpinSystem.start()
	task.spawn(buildTownWheel)
	Remotes.Spin.OnServerEvent:Connect(onSpin)
	Players.PlayerRemoving:Connect(function(player)
		busyUntil[player] = nil
	end)
end

return SpinSystem
