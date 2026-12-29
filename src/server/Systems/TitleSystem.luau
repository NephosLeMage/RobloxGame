--!strict
-- Étiquette au-dessus de la tête de chaque joueur (demande de Nephos du 16/12) : son titre
-- (shared/Titles.luau), son pseudo et son argent. Choix du titre (Remotes.TitleAction).
-- Les titres se gagnent en jouant (compteurs de data.stats, remplis par QuestEvents) ou
-- viennent avec un Game Pass (PassSystem).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Titles = require(Shared:WaitForChild("Titles"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))
local QuestEvents =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("QuestEvents"))

local TitleSystem = {}

type Tag = { gui: BillboardGui, title: TextLabel, name: TextLabel, coins: TextLabel }

local tags: { [Player]: Tag } = {}
local joinedAt: { [Player]: number } = {}
local lastAction: { [Player]: number } = {}

local function line(parent: Instance, order: number, height: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, height, 0)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.LayoutOrder = order
	label.Parent = parent
	return label
end

local function buildTag(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") then
		return
	end
	-- Le nom Roblox par défaut est remplacé par notre étiquette.
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Etiquette"
	gui.Size = UDim2.fromScale(7, 2.4) -- en studs : rapetisse avec la distance
	gui.StudsOffset = Vector3.new(0, 3.1, 0)
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	gui.Parent = head
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	local tag: Tag = {
		gui = gui,
		title = line(gui, 1, 0.32, Color3.new(1, 1, 1)),
		name = line(gui, 2, 0.38, Color3.new(1, 1, 1)),
		coins = line(gui, 3, 0.3, Color3.fromRGB(255, 220, 80)),
	}
	tag.name.Text = player.DisplayName
	tags[player] = tag
end

local function refresh(player: Player)
	local tag = tags[player]
	local data = DataSystem.get(player)
	if not tag or not data or not tag.gui.Parent then
		return
	end
	local title = Titles.get(data.title) or Titles.get(Titles.DEFAULT)
	if title then
		tag.title.Text = `[ {title.text} ]`
		if not title.rainbow then
			tag.title.TextColor3 = title.color
		end
	end
	local coins = `{Format.number(data.coins)} coins`
	tag.coins.Text = if data.rebirths > 0 then `Rebirth {data.rebirths} · {coins}` else coins
end

-- Ajoute à data.titles les titres que le joueur vient de gagner (et le prévient).
local function unlock(player: Player)
	local data = DataSystem.get(player)
	if not data then
		return
	end
	local progress = (data :: any) :: Titles.Progress
	local isAdmin = player:GetAttribute("IsAdmin") == true
	-- Le rang HD Admin n'est sûr qu'après la 2e vérification d'AdminSystem (25 s après
	-- l'arrivée) : avant, on ne retire pas le titre Admin (sinon un admin le perdrait).
	local joined = joinedAt[player]
	local adminChecked = player:GetAttribute("IsAdmin") == false
		and joined ~= nil
		and os.clock() - joined > 30
	local changed = false
	for _, title in Titles.List do
		-- Titre admin : enlevé à qui n'est plus admin (et il ne le porte plus).
		local index = table.find(data.titles, title.id)
		if title.admin and index and adminChecked then
			table.remove(data.titles, index)
			if data.title == title.id then
				data.title = Titles.DEFAULT
				player:SetAttribute("Title", data.title)
				refresh(player)
			end
			changed = true
			continue
		end
		if not title.level and not index then
			local earned = Titles.earned(title, progress)
				or (title.pass ~= nil and PassSystem.owns(player, title.pass))
				or (title.admin == true and isAdmin)
			if earned then
				table.insert(data.titles, title.id)
				changed = true
				Remotes.Notify:FireClient(
					player,
					`New title unlocked: {title.text}! Wear it in Titles.`
				)
			end
		end
	end
	if changed then
		DataSystem.replicate(player)
	end
end

local function onEvent(player: Player, kind: string, amount: number)
	if not Titles.COUNTED[kind] then
		return
	end
	local data = DataSystem.get(player)
	if not data then
		return
	end
	data.stats[kind] = (data.stats[kind] or 0) + amount
	unlock(player)
end

local function onTitleAction(player: Player, action: any, id: any)
	if typeof(action) ~= "string" or typeof(id) ~= "string" then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.4 then
		return
	end
	lastAction[player] = now
	local data = DataSystem.get(player)
	local title = Titles.get(id)
	if not data or not title then
		return
	end
	local owned = Titles.has(title, data.level, data.titles)
	if owned and action == "equip" then
		data.title = title.id
		player:SetAttribute("Title", title.id)
		DataSystem.replicate(player)
		refresh(player)
	end
end

local function onPlayerAdded(player: Player)
	-- Avec un coffre sur la tête, l'étiquette monte au-dessus du coffre.
	player:GetAttributeChangedSignal("Carrying"):Connect(function()
		local tag = tags[player]
		if tag then
			local carrying = player:GetAttribute("Carrying") ~= nil
			-- Un coffre porté fait 5,5 studs au plus (ChestSystem).
			tag.gui.StudsOffset = Vector3.new(0, if carrying then 8.6 else 3.1, 0)
		end
	end)
	player.CharacterAdded:Connect(function(character)
		buildTag(player, character)
		refresh(player)
	end)
	if player.Character then
		task.spawn(buildTag, player, player.Character)
	end
end

function TitleSystem.init()
	DataSystem.onLoaded(function(player, data)
		joinedAt[player] = os.clock()
		player:SetAttribute("Title", data.title)
		refresh(player)
		-- Les titres des Game Pass : une fois les pass du joueur vérifiés.
		task.spawn(function()
			PassSystem.waitReady(player)
			unlock(player)
		end)
	end)
	PassSystem.onGranted(function(player)
		unlock(player)
	end)
	-- AdminSystem pose IsAdmin (vérifié avec HD Admin) : titre Admin donné ou enlevé.
	Players.PlayerAdded:Connect(function(player)
		player:GetAttributeChangedSignal("IsAdmin"):Connect(function()
			unlock(player)
		end)
	end)
	QuestEvents.connect(onEvent)
end

function TitleSystem.start()
	Remotes.TitleAction.OnServerEvent:Connect(onTitleAction)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		tags[player] = nil
		lastAction[player] = nil
		joinedAt[player] = nil
	end)
	-- L'argent change souvent : on met les étiquettes à jour chaque seconde.
	task.spawn(function()
		local hue = 0
		local ticks = 0
		while true do
			task.wait(1)
			hue = (hue + 0.08) % 1
			-- Titres de pièces gagnées et de l'Index : vérifiés toutes les 5 s.
			ticks += 1
			if ticks % 5 == 0 then
				for _, player in Players:GetPlayers() do
					unlock(player)
				end
			end
			for player, tag in tags do
				refresh(player)
				local data = DataSystem.get(player)
				local title = data and Titles.get(data.title)
				if title and title.rainbow then
					tag.title.TextColor3 = Color3.fromHSV(hue, 0.7, 1)
				end
			end
		end
	end)
end

return TitleSystem
