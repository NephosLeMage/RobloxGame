--!strict
-- Traînées cosmétiques (demande de Nephos du 20/12, liste dans shared/Trails) : achat avec
-- des pièces, choix de la traînée portée, et la traînée elle-même derrière le personnage.
-- Celles en Robux sont données par ShopSystem (Developer Products « trail... »). Le damier
-- est réservé aux admins (les admins ont toutes les traînées gratuitement, comme les skins).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))
local Trails = require(Shared:WaitForChild("Trails"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local TrailSystem = {}

local lastAction: { [Player]: number } = {}

-- Pose (ou enlève) la traînée portée sur le personnage.
local function apply(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local old = root:FindFirstChild("Trainee")
	if old then
		old:Destroy()
	end
	for _, name in { "TraineeHaut", "TraineeBas" } do
		local attachment = root:FindFirstChild(name)
		if attachment then
			attachment:Destroy()
		end
	end
	local data = DataSystem.get(player)
	local trail = data and data.trail ~= "" and Trails.get(data.trail) or nil
	player:SetAttribute("Trail", if trail then trail.id else nil)
	if not trail then
		return
	end
	local width = trail.width or 2
	local top = Instance.new("Attachment")
	top.Name = "TraineeHaut"
	top.Position = Vector3.new(0, width / 2 - 0.6, 0.4)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Name = "TraineeBas"
	bottom.Position = Vector3.new(0, -width / 2 - 0.6, 0.4)
	bottom.Parent = root
	local effect = Instance.new("Trail")
	effect.Name = "Trainee"
	effect:SetAttribute("TrailId", trail.id)
	effect.Attachment0 = top
	effect.Attachment1 = bottom
	effect.Color = Trails.colorSequence(trail)
	effect.Lifetime = 0.7
	effect.MinLength = 0.1
	effect.FaceCamera = true
	effect.LightEmission = trail.glow or 0.2
	effect.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	effect.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.3),
	})
	effect.Parent = root
end

local function onTrailAction(player: Player, action: any, trailId: any)
	if typeof(action) ~= "string" or typeof(trailId) ~= "string" then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.4 then
		return
	end
	lastAction[player] = now
	local data = DataSystem.get(player)
	if not data then
		return
	end
	if action == "remove" then
		data.trail = ""
		DataSystem.replicate(player)
		apply(player)
		return
	end
	local trail = Trails.get(trailId)
	if not trail then
		return
	end
	local owned = table.find(data.trails, trail.id) ~= nil
	if player:GetAttribute("IsAdmin") == true then
		-- Les admins ont toutes les traînées gratuitement (Robux et damier compris).
		if not owned then
			table.insert(data.trails, trail.id)
		end
		data.trail = trail.id
	elseif trail.adminOnly then
		return -- le damier est réservé aux admins
	elseif action == "buy" then
		if owned or trail.product then
			return -- déjà à lui, ou traînée Robux (achetée par RequestPurchase)
		end
		if data.coins < trail.price then
			Remotes.Notify:FireClient(player, `You need {Format.number(trail.price)} coins.`)
			Remotes.Offer:FireClient(player, "coins", trail.price - data.coins)
			return
		end
		data.coins -= trail.price
		table.insert(data.trails, trail.id)
		data.trail = trail.id
		Remotes.Notify:FireClient(player, `New trail: {trail.name}!`)
	elseif action == "equip" then
		if not owned then
			return
		end
		data.trail = trail.id
	else
		return
	end
	DataSystem.replicate(player)
	apply(player)
end

-- Remet la traînée quand elle change (achat en Robux, chargement) ou au réapparition.
function TrailSystem.refresh(player: Player)
	apply(player)
end

function TrailSystem.start()
	Remotes.TrailAction.OnServerEvent:Connect(onTrailAction)
	-- La sauvegarde arrive souvent après le personnage : on pose la traînée à ce moment-là.
	DataSystem.onLoaded(function(player)
		apply(player)
	end)
	local function onPlayerAdded(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("HumanoidRootPart", 10)
			apply(player)
		end)
		-- Achat en Robux (ShopSystem pose l'attribut) : on remet la traînée.
		player:GetAttributeChangedSignal("Trail"):Connect(function()
			local data = DataSystem.get(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local current = root and root:FindFirstChild("Trainee")
			local shown = if current then current:GetAttribute("TrailId") else nil
			if data and data.trail ~= "" and data.trail ~= shown then
				apply(player)
			end
		end)
		if player.Character then
			task.spawn(apply, player)
		end
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return TrailSystem
