--!strict
-- Classements (liste de Nephos du 15/12) : les plus gros donateurs et le plus de temps de jeu.
--
-- Chaque joueur garde ses chiffres dans sa sauvegarde : robuxSpent (tous les Robux dépensés
-- dans le jeu, dons compris) et timePlayed (secondes). Ils sont recopiés dans deux
-- OrderedDataStore (toutes les 2 minutes et au départ du joueur). Toutes les minutes, le
-- serveur lit les 10 premiers et remplit les deux grands panneaux de la ville, à l'entrée de
-- la route des mondes. Devant le panneau des donateurs, un rond rose ouvre la fenêtre des dons.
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
local Monetization = require(Shared:WaitForChild("Monetization"))
local Types = require(Shared:WaitForChild("Types"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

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

-- Cœur rose qui tourne (donateurs) ou horloge (temps de jeu), posé sur le panneau.
local function topper(info: BoardInfo, at: CFrame, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Decor"
	if info.id == "donors" then
		local pink = rgb(255, 80, 170)
		for _, side in { -1, 1 } do
			local ball =
				Build.ball((at * CFrame.new(side * 1.05, 0.6, 0)).Position, 2.6, pink, model, false)
			ball.Material = Enum.Material.Neon
		end
		local point = Build.part({
			Size = Vector3.new(2.3, 2.3, 2.3),
			CFrame = at * CFrame.new(0, -0.45, 0) * CFrame.Angles(0, 0, math.rad(45)),
			Color = pink,
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, model)
		model.PrimaryPart = point
		model.WorldPivot = at
	else
		local face = Build.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.6, 4.4, 4.4),
			CFrame = at * CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.new(1, 1, 1),
			CanCollide = false,
		}, model)
		Build.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.5, 5.2, 5.2),
			CFrame = at * CFrame.new(0, 0, 0.12) * CFrame.Angles(0, math.rad(90), 0),
			Color = info.color,
			CanCollide = false,
		}, model)
		-- Les aiguilles (vers 10 h 10, comme sur les publicités de montres).
		for _, hand in { { length = 1.5, angle = -60 }, { length = 1.9, angle = 60 } } do
			Build.part({
				Size = Vector3.new(0.25, hand.length, 0.1),
				CFrame = at
					* CFrame.new(0, 0, -0.35)
					* CFrame.Angles(0, 0, math.rad(-hand.angle))
					* CFrame.new(0, hand.length / 2, 0),
				Color = DARK,
				CanCollide = false,
			}, model)
		end
		model.PrimaryPart = face
		model.WorldPivot = at
	end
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
	for _, side in { -1, 1 } do
		Build.gloss(Build.part({
			Name = "Pied",
			Size = Vector3.new(1.6, 6, 1.6),
			CFrame = facing * CFrame.new(side * 9, 3, 0.4),
			Color = white,
		}, model))
	end
	local height = 26
	local bottom = 5.5
	Build.gloss(Build.part({
		Name = "Cadre",
		Size = Vector3.new(23.6, height + 1.6, 1),
		CFrame = facing * CFrame.new(0, bottom + height / 2, 0.3),
		Color = info.color,
	}, model))
	local panel = Build.part({
		Name = "Panneau",
		Size = Vector3.new(22, height, 1),
		CFrame = facing * CFrame.new(0, bottom + height / 2, 0),
		Color = rgb(40, 28, 70),
	}, model)
	-- Ampoules sur le haut du cadre.
	for i = 0, 10 do
		local bulb = Build.ball(
			(facing * CFrame.new(-11 + i * 2.2, bottom + height + 0.5, -0.35)).Position,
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
		local padPosition = ground + facing.LookVector * 7 + Vector3.new(0, 0.2, 0)
		local pad = Build.part({
			Name = "RondDons",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.4, 7, 7),
			CFrame = CFrame.new(padPosition) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rgb(255, 120, 200),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Transparency = 0.15,
		}, model)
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
