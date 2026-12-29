--!strict
-- Classements (liste de Nephos du 15/12) : les plus gros donateurs et le plus de temps de jeu.
-- Depuis le 29/12, deux de plus, qu'on ne monte qu'en jouant : les Rebirths et les Giant Mimics.
--
-- Chaque joueur garde ses chiffres dans sa sauvegarde : robuxSpent (tous les Robux dépensés
-- dans le jeu, dons compris), timePlayed (secondes), rebirths et stats.mimic. Ils sont recopiés
-- chacun dans un OrderedDataStore (toutes les 2 minutes et au départ du joueur). Toutes les
-- minutes, le serveur lit les 10 premiers et remplit les grands panneaux de la ville, à l'entrée
-- de la route des mondes. Devant le panneau des donateurs, un rond rose ouvre la fenêtre des dons.
--
-- Dans Studio : les achats de test ne comptent pas et rien n'est écrit dans les classements
-- (pour ne pas les fausser). Sans accès aux API, les panneaux montrent les joueurs du serveur.

local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local MimicModel = require(Shared:WaitForChild("MimicModel"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local Types = require(Shared:WaitForChild("Types"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))
local TownModels = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("TownModels"))

local TOP_COUNT = 10
local READ_INTERVAL = 60 -- secondes entre deux lectures des classements
local WRITE_INTERVAL = 120 -- secondes entre deux écritures pour un joueur
local TIME_STEP = 10 -- le temps de jeu est compté toutes les 10 secondes
local BOARD_DISTANCE = 95 -- sur le cercle des boutiques, des deux côtés de la route des mondes

local LeaderboardSystem = {}

type BoardInfo = {
	id: string,
	storeName: string,
	angle: number,
	title: string,
	subtitle: string,
	color: Color3,
	valueOf: (Types.PlayerData) -> number,
	format: (number) -> string,
}

type Row = { frame: Frame, name: TextLabel, value: TextLabel }

type Board = {
	info: BoardInfo,
	store: OrderedDataStore?,
	subtitle: TextLabel,
	rows: { Row },
}

type Entry = { name: string, value: number }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local DARK = rgb(45, 30, 70)
local RANK_COLORS = { rgb(255, 215, 60), rgb(215, 220, 235), rgb(230, 150, 90) }

local BOARDS: { BoardInfo } = {
	{
		id = "donors",
		storeName = "TopDonors_v1",
		angle = 22.5,
		title = "TOP DONATORS",
		subtitle = "Robux spent in the game, donations included",
		color = rgb(255, 110, 200),
		valueOf = function(data: Types.PlayerData): number
			return math.floor(data.robuxSpent)
		end,
		format = function(value: number): string
			return `R$ {Format.number(value)}`
		end,
	},
	{
		id = "time",
		storeName = "TopPlaytime_v1",
		angle = -22.5,
		title = "TOP PLAYTIME",
		subtitle = "Time played in Steal a Chest",
		color = rgb(90, 180, 255),
		valueOf = function(data: Types.PlayerData): number
			return math.floor(data.timePlayed / 60) -- en minutes
		end,
		format = function(value: number): string
			return Format.duration(value * 60)
		end,
	},
	{
		id = "rebirths",
		storeName = "TopRebirths_v1",
		angle = 45,
		title = "TOP REBIRTHS",
		subtitle = "Reborn at the Phoenix Nest, again and again",
		color = rgb(255, 130, 60),
		valueOf = function(data: Types.PlayerData): number
			return data.rebirths
		end,
		format = function(value: number): string
			return `x{Format.number(value)}`
		end,
	},
	{
		id = "mimics",
		storeName = "TopMimics_v1",
		angle = -45,
		title = "TOP MIMIC SLAYERS",
		subtitle = "Giant Mimics beaten in town, at :15 and :45",
		color = rgb(176, 84, 232),
		valueOf = function(data: Types.PlayerData): number
			return data.stats.mimic or 0
		end,
		format = function(value: number): string
			return `x{Format.number(value)}`
		end,
	},
}

local boards: { Board } = {}
local names: { [number]: string } = {}
local lastStamp: { [Player]: number } = {}
local written: { [Player]: { [string]: number } } = {}
local latest: { [Player]: { [string]: number } } = {} -- derniers chiffres (pour le départ)
local canWrite = not RunService:IsStudio()

------------------------------------------------------------------------
-- Les panneaux
------------------------------------------------------------------------

local function text(props: { [string]: any }, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	for key, value in props do
		(l :: any)[key] = value
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = DARK
	stroke.Thickness = 2
	stroke.Parent = l
	l.Parent = parent
	return l
end

-- Le décor posé sur le panneau : cœur rose qui tourne (donateurs), horloge (temps de jeu), flammes
-- du phénix (Rebirths) ou tête de Mimic.
local function topper(info: BoardInfo, at: CFrame, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Decor"
	local at0 = Sculpt.at
	local k = Sculpt.new(model, at, 1, { shadows = false })
	if info.id == "donors" then
		-- Cœur : deux boules et une pointe, avec un reflet.
		local pink = rgb(255, 80, 170)
		for _, side in { -1, 1 } do
			k:oval(pink, 2.9, 3.7, 1.9, at0(side * 0.92, 0.35, 0, 0, 0, side * -38), Sculpt.NEON)
		end
		k:oval(rgb(255, 190, 225), 0.8, 1.2, 0.5, at0(1.2, 1, -0.86, 0, 0, 30), Sculpt.NEON)
		k:ring({ Sculpt.GOLD }, 3.3, 0.4, 0.4, 14, at0(0, 0, 0, 78, 0, 12), Sculpt.METAL)
	elseif info.id == "rebirths" then
		-- Trois flammes dans un anneau d'or, sur un petit nid.
		k:ring({ Sculpt.GOLD }, 3.5, 0.5, 0.5, 16, at0(0, 1.1, 0.5, 90, 0, 0), Sculpt.METAL)
		k:oval(rgb(150, 96, 54), 5.6, 1.7, 3, at0(0, -2.1, 0))
		k:oval(rgb(186, 124, 72), 4.6, 1, 2.4, at0(0, -1.5, 0))
		for _, side in { -1, 1 } do
			k:flame(3.2, at0(side * 1.5, -1.5, 0.1, 0, 0, side * -24), rgb(255, 120, 40))
		end
		k:flame(5.6, at0(0, -1.6, -0.2), rgb(255, 80, 50), rgb(255, 222, 90))
	elseif info.id == "mimics" then
		MimicModel.head(k, at0(0, -1.9, 0.2))
	else
		-- Réveil : cadran blanc, douze points, deux cloches et deux pieds.
		k:disc(info.color, 5.4, 1, at0(0, 0, 0.15))
		k:disc(Color3.new(1, 1, 1), 4.5, 1.2, at0(0, 0, 0.1))
		for hour = 0, 11 do
			k:disc(
				if hour % 3 == 0 then info.color else rgb(190, 190, 210),
				if hour % 3 == 0 then 0.5 else 0.3,
				0.2,
				at0(0, 0, 0, 0, 0, hour * 30) * at0(0, 1.8, -0.5)
			)
		end
		for _, side in { -1, 1 } do
			k:oval(
				Sculpt.GOLD,
				2,
				1.5,
				1.6,
				at0(side * 1.7, 2.6, 0.15, 0, 0, side * -34),
				Sculpt.METAL
			)
			k:cyl(Sculpt.GOLD, 0.5, 1.4, at0(side * 1.6, -2.8, 0.15, 0, 0, side * 24), Sculpt.METAL)
		end
		-- Les aiguilles (vers 10 h 10, comme sur les publicités de montres).
		for _, hand in { { length = 1.5, angle = -60 }, { length = 1.9, angle = 60 } } do
			k:box(
				DARK,
				0.3,
				hand.length,
				0.1,
				at0(0, 0, -0.65, 0, 0, -hand.angle) * at0(0, hand.length / 2, 0)
			)
		end
		k:disc(rgb(240, 70, 90), 0.6, 0.2, at0(0, 0, -0.7))
	end
	model.PrimaryPart = k.root
	model.WorldPivot = at
	model.Parent = parent
	if info.id == "donors" then
		Build.spin(model, 0.8)
	end
end

local function buildBoard(info: BoardInfo, folder: Instance): Board
	local angle = math.rad(info.angle)
	local ground = Vector3.new(math.sin(angle), 0, math.cos(angle)) * BOARD_DISTANCE
	-- Le devant (-Z) regarde la place.
	local facing = CFrame.lookAt(ground, Vector3.new(0, 0, 0))
	local model = Instance.new("Model")
	model.Name = `Classement_{info.id}`
	local white = Color3.new(1, 1, 1)
	local height = 26
	local bottom = 5.5
	-- Socle, deux colonnes et cadre doré bordé de couleur.
	local at = Sculpt.at
	local k = Sculpt.new(model, facing, 1, { shine = 0.05 })
	local solid: Sculpt.Look = { solid = true }
	local middle = bottom + height / 2
	k:box(info.color:Lerp(DARK, 0.45), 28, 0.9, 5, at(0, 0.45, 0.6), solid)
	k:box(white, 26, 0.9, 3.8, at(0, 1.1, 0.6), solid)
	for _, side in { -1, 1 } do
		k:cyl(info.color, 1.9, height + 3.4, at(side * 12.4, middle - 0.9, 0.5), solid)
		for i = 0, 4 do
			k:cyl(white, 2.05, 0.7, at(side * 12.4, 5 + i * 6, 0.5))
		end
		k:cyl(Sculpt.GOLD, 2.8, 1, at(side * 12.4, bottom + height + 1.4, 0.5), Sculpt.METAL)
		k:ball(rgb(255, 232, 140), 2.2, at(side * 12.4, bottom + height + 2.8, 0.5), Sculpt.NEON)
		k:cyl(white, 1.4, 4.4, at(side * 6, 3.4, 0.6), solid)
	end
	k:box(info.color, 23.6, height + 1.6, 1, at(0, middle, 0.3), solid)
	k:box(Sculpt.GOLD, 24.6, 1.2, 1.7, at(0, bottom + height + 0.9, 0.3), Sculpt.METAL)
	k:box(Sculpt.GOLD, 24.6, 1, 1.7, at(0, bottom - 0.9, 0.3), Sculpt.METAL)
	local panel = Build.part({
		Name = "Panneau",
		Size = Vector3.new(22, height, 1),
		CFrame = facing * CFrame.new(0, bottom + height / 2, 0),
		Color = rgb(40, 28, 70),
	}, model)
	-- Ampoules sur le haut du cadre.
	for i = 0, 10 do
		local bulb = Build.ball(
			(facing * CFrame.new(-11 + i * 2.2, bottom + height + 0.9, -0.6)).Position,
			0.6,
			if i % 2 == 0 then rgb(255, 230, 120) else white,
			model,
			false
		)
		bulb.Material = Enum.Material.Neon
	end
	topper(info, facing * CFrame.new(0, bottom + height + 3.6, 0), model)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.MaxDistance = 220
	gui.Parent = panel
	text({
		Text = info.title,
		TextColor3 = info.color:Lerp(white, 0.35),
		Position = UDim2.fromScale(0.04, 0.015),
		Size = UDim2.fromScale(0.92, 0.1),
	}, gui)
	local subtitle = text({
		Text = "Loading...",
		TextColor3 = rgb(220, 215, 240),
		Position = UDim2.fromScale(0.06, 0.115),
		Size = UDim2.fromScale(0.88, 0.045),
	}, gui)
	local rows: { Row } = {}
	for rank = 1, TOP_COUNT do
		local frame = Instance.new("Frame")
		frame.Position = UDim2.fromScale(0.04, 0.175 + (rank - 1) * 0.081)
		frame.Size = UDim2.fromScale(0.92, 0.07)
		frame.BackgroundColor3 = if rank % 2 == 0 then rgb(70, 52, 110) else rgb(88, 66, 135)
		frame.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.3, 0)
		corner.Parent = frame
		text({
			Text = `#{rank}`,
			TextColor3 = RANK_COLORS[rank] or white,
			Position = UDim2.fromScale(0.02, 0.1),
			Size = UDim2.fromScale(0.13, 0.8),
		}, frame)
		local name = text({
			Text = "---",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = RANK_COLORS[rank] or white,
			Position = UDim2.fromScale(0.17, 0.12),
			Size = UDim2.fromScale(0.5, 0.76),
		}, frame)
		local value = text({
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = rgb(255, 235, 150),
			Position = UDim2.fromScale(0.66, 0.12),
			Size = UDim2.fromScale(0.31, 0.76),
		}, frame)
		table.insert(rows, { frame = frame, name = name, value = value })
	end

	if info.id == "donors" then
		-- Rond rose devant le panneau : touche E pour ouvrir la fenêtre des dons.
		local pad = TownModels.pad(k, at(0, 0.2, -7), 7, rgb(255, 120, 200))
		pad.Name = "RondDons"
		Build.particles(pad, rgb(255, 190, 230), {
			Rate = 5,
			EmissionDirection = Enum.NormalId.Right,
			Speed = NumberRange.new(1, 2),
		})
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Donate"
		prompt.ObjectText = "Top Donators"
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("OpenPanel", "donate")
		prompt.Parent = pad
	end
	model.Parent = folder

	local store: OrderedDataStore? = nil
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(info.storeName)
	end)
	if ok then
		store = result
	else
		warn(`[LeaderboardSystem] {info.storeName} indisponible : {result}`)
	end
	return { info = info, store = store, subtitle = subtitle, rows = rows }
end

------------------------------------------------------------------------
-- Lecture et affichage
------------------------------------------------------------------------

local function nameOf(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	if player then
		return player.Name
	end
	local cached = names[userId]
	if cached then
		return cached
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and typeof(name) == "string" then
		names[userId] = name
		return name
	end
	return "Player"
end

local function show(board: Board, entries: { Entry })
	for rank, row in board.rows do
		local entry = entries[rank]
		row.name.Text = if entry then entry.name else "---"
		row.value.Text = if entry then board.info.format(entry.value) else ""
	end
end

local function refresh(board: Board)
	local entries: { Entry } = {}
	local fromStore = false
	local store = board.store
	if store then
		local ok, pages = pcall(function()
			return store:GetSortedAsync(false, TOP_COUNT, 1)
		end)
		if ok and pages then
			fromStore = true
			for _, item in (pages :: DataStorePages):GetCurrentPage() do
				local userId = tonumber(item.key)
				if userId and typeof(item.value) == "number" then
					table.insert(entries, { name = nameOf(userId), value = item.value })
				end
			end
		end
	end
	if not fromStore then
		-- Pas de classement (Studio sans accès aux API) : les joueurs de ce serveur.
		for player, data in DataSystem.all() do
			local value = board.info.valueOf(data)
			if value > 0 then
				table.insert(entries, { name = player.Name, value = value })
			end
		end
		table.sort(entries, function(a: Entry, b: Entry): boolean
			return a.value > b.value
		end)
	end
	board.subtitle.Text = if fromStore then board.info.subtitle else "Players on this server"
	show(board, entries)
end

------------------------------------------------------------------------
-- Écriture
------------------------------------------------------------------------

-- Compte le temps de jeu depuis la dernière fois.
local function addTime(player: Player, data: Types.PlayerData)
	local now = os.clock()
	local last = lastStamp[player]
	lastStamp[player] = now
	if last then
		data.timePlayed += math.clamp(now - last, 0, TIME_STEP * 6)
	end
	local values = latest[player] or {}
	for _, board in boards do
		values[board.info.id] = board.info.valueOf(data)
	end
	latest[player] = values
end

-- Recopie les chiffres d'un joueur dans les classements (seulement s'ils ont changé).
local function write(player: Player)
	if not canWrite then
		return
	end
	local values = latest[player]
	if not values then
		return
	end
	local done = written[player] or {}
	written[player] = done
	for _, board in boards do
		local id = board.info.id
		local value = values[id]
		local store = board.store
		if store and value and value > 0 and value ~= done[id] then
			local ok, err = pcall(function()
				store:SetAsync(tostring(player.UserId), value)
			end)
			if ok then
				done[id] = value
			else
				warn(`[LeaderboardSystem] écriture de {player.Name} : {err}`)
			end
		end
	end
end

-- Robux dépensés pour un Game Pass (le prix réel du Creator Dashboard si on peut le lire).
local function onPassPurchased(player: Player, key: string)
	if RunService:IsStudio() then
		return -- achats de test : gratuits, ils ne comptent pas
	end
	local pass = Monetization.getPass(key)
	local data = DataSystem.get(player)
	if not pass or not data then
		return
	end
	local price = pass.price
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(pass.id, Enum.InfoType.GamePass)
	end)
	if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
		price = info.PriceInRobux
	end
	data.robuxSpent += math.max(0, price)
	DataSystem.replicate(player)
end

function LeaderboardSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "Classements"
	for _, info in BOARDS do
		table.insert(boards, buildBoard(info, folder))
	end
	folder.Parent = Workspace

	PassSystem.onPurchased(onPassPurchased)

	-- Temps de jeu, toutes les 10 secondes.
	task.spawn(function()
		while true do
			for player, data in DataSystem.all() do
				addTime(player, data)
			end
			task.wait(TIME_STEP)
		end
	end)

	-- Écriture dans les classements, joueur par joueur.
	task.spawn(function()
		while true do
			task.wait(WRITE_INTERVAL)
			for player in DataSystem.all() do
				task.spawn(write, player)
			end
		end
	end)

	-- Lecture des 10 premiers, pour les panneaux.
	task.spawn(function()
		task.wait(5)
		while true do
			for _, board in boards do
				refresh(board)
			end
			task.wait(READ_INTERVAL)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		local data = DataSystem.get(player)
		if data then
			addTime(player, data)
		end
		write(player)
		lastStamp[player] = nil
		written[player] = nil
		latest[player] = nil
	end)
end

return LeaderboardSystem
