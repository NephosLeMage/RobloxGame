--!strict
-- PvP : chaque joueur a un marteau en bonbon. Un coup repousse le joueur touché.
-- Un joueur qui porte un coffre le lâche après 3 coups (personne ne meurt).
-- Tout est vérifié par le serveur : portée, direction, temps entre deux coups.
-- Depuis le 16/12 (demande de Nephos) : la ville est une zone sûre. On ne frappe et on n'est
-- frappé que dans les mondes (sauf le Giant Mimic, qui se bat en ville : MimicSystem).
-- Depuis le 20/12 : un coup de marteau assomme aussi l'ennemi qui nous poursuit (EnemySystem).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local GameData = require(Shared:WaitForChild("GameData"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local QuestEvents =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("QuestEvents"))

local ToolModels = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("ToolModels"))

local BaseSystem = require(script.Parent:WaitForChild("BaseSystem"))
local ChestSystem = require(script.Parent:WaitForChild("ChestSystem"))
local EnemySystem = require(script.Parent:WaitForChild("EnemySystem"))
local MimicSystem = require(script.Parent:WaitForChild("MimicSystem"))

local HIT_RANGE = 8 -- distance max pour toucher
local COOLDOWN = 0.7 -- secondes entre deux coups
local HITS_TO_DROP = 3 -- coups pour faire lâcher un coffre
local HIT_MEMORY = 5 -- les coups s'oublient après 5 s sans être touché
local KNOCKBACK = 55 -- force du recul

local CombatSystem = {}

local lastSwing: { [Player]: number } = {}
local hits: { [Player]: { count: number, at: number } } = {}

-- Fabrique le marteau (dessiné dans Modules/ToolModels).
local function makeHammer(): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Bonk Hammer"
	tool.ToolTip = "Click to bonk! 3 bonks = they drop their chest. Bonk your enemy to stun it"
	tool.CanBeDropped = false
	tool:SetAttribute("Icon", "hammer") -- icône de secours de sa case (Icons.luau)
	tool:SetAttribute("ShortName", "Hammer") -- nom dans sa case
	tool.Grip = CFrame.new(0, -1, 0)

	local head = ToolModels.hammer(tool)

	local stars = Instance.new("ParticleEmitter")
	stars.Name = "Etoiles"
	stars.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90))
	stars.LightEmission = 1
	stars.Enabled = false
	stars.Speed = NumberRange.new(6, 10)
	stars.Lifetime = NumberRange.new(0.3, 0.5)
	stars.SpreadAngle = Vector2.new(180, 180)
	stars.Size = NumberSequence.new(0.6, 0)
	stars.Parent = head
	-- Le bruit du coup, entendu par ceux qui sont autour.
	local bonk = Sounds.make(Sounds.Effects.bonk)
	bonk.Name = "Bonk"
	bonk.RollOffMaxDistance = 90
	bonk.SoundGroup = Sounds.group("Effets")
	bonk.Parent = head
	return tool
end

-- Un coup qui touche : des étoiles et un « toc ».
local function hitEffect(tool: Tool)
	local head = tool:FindFirstChild("Tete")
	local stars = head and head:FindFirstChild("Etoiles")
	if stars and stars:IsA("ParticleEmitter") then
		stars:Emit(14)
	end
	local bonk = head and head:FindFirstChild("Bonk")
	if bonk and bonk:IsA("Sound") then
		bonk:Play()
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Dans la ville (zone sûre) ?
local function inTown(root: BasePart): boolean
	local world = GameData.getZoneAt(root.Position)
	return world ~= nil and world.index == 0
end

-- Petit mouvement du marteau (vu par tout le monde).
-- (Grip est l'inverse de la position du marteau : un angle positif le fait basculer
-- vers l'avant, comme un vrai coup.)
local function swingHammer(tool: Tool)
	tool.Grip = CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(80), 0, 0)
	task.delay(0.2, function()
		tool.Grip = CFrame.new(0, -1, 0)
	end)
end

local function swing(tool: Tool, player: Player)
	local now = os.clock()
	if lastSwing[player] and now - lastSwing[player] < COOLDOWN then
		return
	end
	lastSwing[player] = now
	local root = rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or tool.Parent ~= character then
		return
	end
	if inTown(root) then
		if MimicSystem.isHere() then
			swingHammer(tool)
			if MimicSystem.tryBonk(player, root) then
				hitEffect(tool)
				QuestEvents.fire(player, "hit")
			end
			return
		end
		Remotes.Notify:FireClient(
			player,
			"The town is a safe zone! Bonk players out in the worlds."
		)
		return
	end

	swingHammer(tool)

	-- Le joueur le plus proche devant soi.
	local best: Player? = nil
	local bestDistance = HIT_RANGE
	for _, other in Players:GetPlayers() do
		local otherRoot = rootOf(other)
		-- Personne ne peut être frappé sur le terrain de sa propre base.
		if
			other ~= player
			and otherRoot
			and not inTown(otherRoot)
			and not BaseSystem.isInOwnBase(other)
		then
			local offset = otherRoot.Position - root.Position
			local distance = offset.Magnitude
			local facing = if distance > 0.1 then root.CFrame.LookVector:Dot(offset.Unit) else 1
			if distance < bestDistance and facing > 0.2 then
				best = other
				bestDistance = distance
			end
		end
	end
	-- Son ennemi (s'il est plus près que le joueur visé) : il est assommé 3 s.
	if EnemySystem.tryBonk(player, root, if best then bestDistance else HIT_RANGE) then
		hitEffect(tool)
		QuestEvents.fire(player, "hit")
		return
	end

	local target = best
	local targetRoot = target and rootOf(target)
	if not target or not targetRoot then
		return
	end

	hitEffect(tool)
	local flat = targetRoot.Position - root.Position
	flat = Vector3.new(flat.X, 0, flat.Z)
	local direction = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
	-- Le joueur touché contrôle son personnage : c'est son client qui applique le recul.
	Remotes.Knockback:FireClient(target, direction * KNOCKBACK + Vector3.new(0, 30, 0))
	QuestEvents.fire(player, "bonk") -- XP et titre « Brawler » : seulement les joueurs
	QuestEvents.fire(player, "hit") -- quête : tout ce qu'on tape

	if ChestSystem.isCarrying(target) then
		local record = hits[target]
		if not record or now - record.at > HIT_MEMORY then
			record = { count = 0, at = now }
		end
		record.count += 1
		record.at = now
		hits[target] = record
		if record.count >= HITS_TO_DROP then
			hits[target] = nil
			ChestSystem.dropCarried(target)
			Remotes.Notify:FireClient(player, `{target.DisplayName} dropped their chest!`)
		else
			Remotes.Notify:FireClient(
				target,
				`Bonked! {HITS_TO_DROP - record.count} more and you drop your chest!`
			)
		end
	end
end

local function giveHammer(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack or backpack:FindFirstChild("Bonk Hammer") then
		return
	end
	local tool = makeHammer()
	tool.Activated:Connect(function()
		swing(tool, player)
	end)
	tool.Parent = backpack
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function()
		player:WaitForChild("Backpack", 10)
		giveHammer(player)
	end)
	if player.Character then
		giveHammer(player)
	end
end

function CombatSystem.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastSwing[player] = nil
		hits[player] = nil
	end)
end

return CombatSystem
