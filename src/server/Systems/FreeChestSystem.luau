--!strict
-- Coffres gratuits à revenir ouvrir toutes les 12 heures (shared/FreeChests.luau) :
-- Group Chest sur la place (membres du groupe) et VIP Chest dans le Jardin VIP (pass VIP).
-- Et le bonus du Jardin VIP : un peu de pièces chaque minute passée dans le Jardin.
-- Demandes de Nephos du 19/12 : « refaire le coin VIP pour qu'il soit utilisé » et « faire
-- plus de trucs pour que les gens restent ».

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local FreeChests = require(Shared:WaitForChild("FreeChests"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))

local Systems = script.Parent
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local PassSystem = require(Systems:WaitForChild("PassSystem"))
local ShopSystem = require(Systems:WaitForChild("ShopSystem"))
local RewardSystem = require(Systems:WaitForChild("RewardSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local OPEN_RANGE = 14 -- distance max au coffre (vérifiée par le serveur)
local AFK_NOTIFY_EVERY = 3 -- un message toutes les 3 minutes de bonus VIP

local FreeChestSystem = {}

local lastClaim: { [Player]: number } = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Prochaine heure (os.time) où le joueur pourra ouvrir ce coffre, pour le client.
local function publish(player: Player, info: FreeChests.FreeChestInfo)
	local data = DataSystem.get(player)
	if not data then
		return
	end
	local last = data.freeChests[info.id] or 0
	player:SetAttribute(`FreeChest_{info.id}`, last + info.cooldown)
end

local function allowed(player: Player, info: FreeChests.FreeChestInfo): boolean
	if info.need == "group" then
		return player:GetAttribute("InGroup") == true
	elseif info.need == "vip" then
		return PassSystem.owns(player, "vipWorld")
	end
	return true
end

local function claim(player: Player, info: FreeChests.FreeChestInfo, anchor: BasePart)
	local now = os.clock()
	if lastClaim[player] and now - lastClaim[player] < 1 then
		return
	end
	lastClaim[player] = now
	local data = DataSystem.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not data or not root or (root.Position - anchor.Position).Magnitude > OPEN_RANGE then
		return
	end
	if not allowed(player, info) then
		Remotes.Notify:FireClient(
			player,
			if info.need == "group"
				then "Join the game's group to open this chest every 12 hours!"
				else "Get the VIP pass to open this chest every 12 hours!"
		)
		return
	end
	local last = data.freeChests[info.id] or 0
	local ready = last + info.cooldown
	if os.time() < ready then
		Remotes.Notify:FireClient(
			player,
			`{info.name}: come back in {Format.duration(ready - os.time())}!`
		)
		return
	end
	data.freeChests[info.id] = os.time()
	for _, reward in info.rewards do
		RewardSystem.give(player, data, reward, info.name)
	end
	publish(player, info)
	DataSystem.replicate(player)
end

-- Le coffre : un gros coffre doré sur un socle, qui brille, avec une invite E.
local function buildChest(info: FreeChests.FreeChestInfo, parent: Instance)
	local model = Instance.new("Model")
	model.Name = info.name
	local ground = info.position
	-- Il regarde la route (x = 0) pour qu'on voie sa face avant en arrivant.
	local facing = CFrame.lookAt(ground, Vector3.new(0, ground.Y, ground.Z + 0.001))
	if math.abs(ground.X) < 1 then
		facing = CFrame.lookAt(ground, Vector3.zero)
	end
	local white = rgb(255, 255, 255)
	local gold = rgb(255, 205, 60)
	local wood = info.color
	Build.gloss(Build.cylinder(ground + Vector3.new(0, 0.6, 0), 1.2, 11, white, model))
	local ring = Build.cylinder(ground + Vector3.new(0, 1.25, 0), 0.2, 11.6, info.color, model)
	ring.Material = Enum.Material.Neon
	local base = Build.gloss(Build.part({
		Name = "Corps",
		Size = Vector3.new(5.6, 3, 4),
		CFrame = facing * CFrame.new(0, 2.7, 0),
		Color = wood,
	}, model))
	local lid = Build.gloss(Build.part({
		Name = "Couvercle",
		Shape = Enum.PartType.Cylinder,
		-- Un poil plus grand que le corps, pour que leurs faces ne clignotent pas.
		Size = Vector3.new(5.7, 4.06, 4.06),
		-- Le cylindre est couché le long de X : c'est le couvercle arrondi du coffre.
		CFrame = facing * CFrame.new(0, 4.2, 0),
		Color = wood:Lerp(white, 0.15),
	}, model))
	lid.CastShadow = false
	for _, x in { -2.2, 0, 2.2 } do
		Build.gloss(
			Build.part({
				Size = Vector3.new(0.5, 3.1, 4.1),
				CFrame = facing * CFrame.new(x, 2.7, 0),
				Color = gold,
			}, model),
			0.3
		)
	end
	local lock = Build.gloss(
		Build.part({
			Name = "Serrure",
			Size = Vector3.new(1, 1.2, 0.4),
			CFrame = facing * CFrame.new(0, 3.6, -2.1),
			Color = gold,
		}, model),
		0.3
	)
	local glow = Build.ball(ground + Vector3.new(0, 4.5, 0), 1, info.color, model, false)
	glow.Transparency = 1
	Build.light(glow, info.color, 18, 1.2)
	Build.particles(glow, info.color:Lerp(white, 0.4), { Rate = 6 })
	for _, piece in model:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.CastShadow = false
		end
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OuvrirCoffreGratuit"
	prompt.ActionText = "Open"
	prompt.ObjectText = info.name
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	prompt.Triggered:Connect(function(player)
		claim(player, info, base)
	end)

	-- Panneau rempli par le client (compte à rebours de CE joueur, FreeChestController).
	local board = Instance.new("BillboardGui")
	board.Name = "Panneau"
	board.Size = UDim2.fromScale(9, 3.2)
	board.StudsOffset = Vector3.new(0, 4.5, 0)
	board.MaxDistance = 80
	board:SetAttribute("ChestId", info.id)
	board.Parent = lock
	CollectionService:AddTag(board, "FreeChestBoard")
	model.PrimaryPart = base
	model.Parent = parent
end

-- Bonus du Jardin VIP : chaque minute passée dedans donne un peu de pièces.
local function vipGardenLoop()
	local earned: { [Player]: number } = {}
	local minutes: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(player)
		earned[player] = nil
		minutes[player] = nil
	end)
	while true do
		task.wait(FreeChests.VIP_AFK_INTERVAL)
		for _, player in Players:GetPlayers() do
			local data = DataSystem.get(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local world = root and GameData.getZoneAt(root.Position)
			if data and world and world.vip and PassSystem.owns(player, "vipWorld") then
				local amount = math.floor(
					math.max(100, ShopSystem.coinReference(player, data))
						* FreeChests.VIP_AFK_SECONDS
				)
				data.coins += amount
				data.totalEarned += amount
				earned[player] = (earned[player] or 0) + amount
				minutes[player] = (minutes[player] or 0) + 1
				if minutes[player] >= AFK_NOTIFY_EVERY then
					Remotes.Notify:FireClient(
						player,
						`VIP Garden bonus: +{Format.number(earned[player] or 0)} coins!`
					)
					earned[player] = 0
					minutes[player] = 0
				end
			else
				earned[player] = nil
				minutes[player] = nil
			end
		end
	end
end

function FreeChestSystem.start()
	local folder = Instance.new("Folder")
	folder.Name = "CoffresGratuits"
	for _, info in FreeChests.List do
		buildChest(info, folder)
	end
	folder.Parent = Workspace

	DataSystem.onLoaded(function(player)
		for _, info in FreeChests.List do
			publish(player, info)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastClaim[player] = nil
	end)
	task.spawn(vipGardenLoop)
end

return FreeChestSystem
