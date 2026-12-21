--!strict
-- Ennemis des mondes (demandes de Nephos du 20/12). Dans chaque monde de la route (pas en
-- ville ni au VIP), un joueur qui porte un coffre a SON ennemi : il apparaît derrière lui
-- (45-70 studs), ne poursuit que lui, et seul ce joueur le voit (EnemyController cache les
-- ennemis des autres). Le dessin va avec le biome (GameData.Enemies, EnemyModels).
-- - Il ne poursuit que si on porte un coffre : sans coffre, il disparaît.
-- - Plus rapide à chaque monde (GameData.getEnemyStats : au monde 20, la vitesse des Running
--   Boots niveau 27 sur 30).
-- - S'il attrape son joueur, il lui prend le coffre en un coup (un coffre volé retourne chez
--   son propriétaire).
-- - Un coup de marteau l'assomme 3 s (CombatSystem appelle EnemySystem.tryBonk).
-- Personne ne meurt. Tout est décidé par le serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local EnemyModels =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("EnemyModels"))

local WorldSystem = require(script.Parent:WaitForChild("WorldSystem"))
local ChestSystem = require(script.Parent:WaitForChild("ChestSystem"))

local SPAWN_DELAY = 1.5 -- secondes après avoir pris un coffre
local SPAWN_MIN, SPAWN_MAX = 45, 70 -- distance d'apparition
local LEASH = 200 -- trop loin derrière (téléporté...) : il revient à 45-70 studs
local MARGIN = 6 -- reste à 6 studs du bord de son monde
local STUN_TIME = 3 -- assommé par un coup de marteau
local KNOCKBACK = 42

type Enemy = {
	built: EnemyModels.Built,
	world: GameData.WorldInfo,
	info: GameData.EnemyInfo,
	stats: GameData.EnemyStats,
	position: Vector3, -- au sol (seuls X et Z comptent)
	facing: Vector3,
	align: AlignPosition,
	turn: AlignOrientation,
	stunnedUntil: number,
	nextCatch: number,
	phase: number,
	statusText: string,
}

type State = {
	enemy: Enemy?,
	spawnAt: number?,
	worldId: string?,
	warned: { [string]: boolean }, -- mondes où le message « X is chasing you » a été montré
}

local EnemySystem = {}

local states: { [Player]: State } = {}
local folder: Folder
local random = Random.new()

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Garde une position sur la route des mondes (du monde 1 au monde 20). L'ennemi suit son
-- joueur loin, d'un monde à l'autre (demande de Nephos du 20/12 au soir), mais pas en ville.
local firstWorld = GameData.getRoadWorld(1) :: GameData.WorldInfo
local lastWorld = GameData.getRoadWorld(GameData.WORLD_COUNT) :: GameData.WorldInfo
local function clampToRoad(position: Vector3): Vector3
	local o = firstWorld.origin
	local x = math.clamp(
		position.X,
		o.X - firstWorld.halfWidth + MARGIN,
		o.X + firstWorld.halfWidth - MARGIN
	)
	local z = math.clamp(
		position.Z,
		o.Z - firstWorld.half + MARGIN,
		lastWorld.origin.Z + lastWorld.half - MARGIN
	)
	return Vector3.new(x, 0, z)
end

-- Le monde d'où vient un coffre (son ennemi le poursuit), ou nil (coffre du VIP, de l'admin).
local function chestWorld(chestId: string): GameData.WorldInfo?
	local chest = GameData.Chests[chestId]
	if chest and chest.world then
		return GameData.getRoadWorld(chest.world)
	end
	local world = GameData.getWorld(chestId)
	if world and world.index >= 1 and not world.vip then
		return world
	end
	return nil
end

local function setStatus(enemy: Enemy, text: string)
	if enemy.statusText ~= text then
		enemy.statusText = text
		enemy.built.status.Text = text
	end
end

local function despawn(state: State)
	local enemy = state.enemy
	if not enemy then
		return
	end
	state.enemy = nil
	local model = enemy.built.model
	-- Petit nuage d'étincelles avant de disparaître.
	enemy.built.stars:Emit(12)
	enemy.built.smoke:Emit(20)
	task.delay(0.3, function()
		model:Destroy()
	end)
end

-- Un point à 45-70 studs du joueur, plutôt derrière lui, dans le même monde.
local function spawnPoint(world: GameData.WorldInfo, root: BasePart): Vector3
	local back = -root.CFrame.LookVector
	local base = math.atan2(back.Z, back.X)
	local angle = base + random:NextNumber(-1.2, 1.2)
	local distance = random:NextNumber(SPAWN_MIN, SPAWN_MAX)
	local point = root.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
	return clampToRoad(point)
end

local function spawn(
	player: Player,
	state: State,
	world: GameData.WorldInfo,
	info: GameData.EnemyInfo,
	root: BasePart
)
	local stats = GameData.getEnemyStats(world.index)
	local position = spawnPoint(world, root)
	local ground = WorldSystem.groundHeight(position.X, position.Z)
	local look = Vector3.new(root.Position.X - position.X, 0, root.Position.Z - position.Z)
	local facing = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
	local base = CFrame.lookAt(
		Vector3.new(position.X, ground, position.Z),
		Vector3.new(position.X + facing.X, ground, position.Z + facing.Z)
	)
	local built =
		EnemyModels.build(info.name, info.kind, info.color, info.accent, stats.scale, base)
	built.model:SetAttribute("OwnerId", player.UserId)
	built.model:SetAttribute("World", world.index)

	-- Déplacé par la physique (et pas en changeant sa position à la main) : les joueurs le
	-- voient bouger en douceur, sans saccades.
	local attachment = Instance.new("Attachment")
	attachment.Parent = built.root
	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.RigidityEnabled = true
	align.Position = built.root.Position
	align.Parent = built.root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = attachment
	turn.RigidityEnabled = true
	turn.CFrame = built.root.CFrame.Rotation
	turn.Parent = built.root

	CollectionService:AddTag(built.model, "Enemy")
	built.model.Parent = folder
	if built.root:CanSetNetworkOwnership() then
		built.root:SetNetworkOwner(nil) -- le serveur décide où il est
	end
	built.smoke:Emit(25)

	state.enemy = {
		built = built,
		world = world,
		info = info,
		stats = stats,
		position = position,
		facing = facing,
		align = align,
		turn = turn,
		stunnedUntil = 0,
		nextCatch = os.clock() + 1.5,
		phase = random:NextNumber(0, math.pi * 2),
		statusText = "wants your chest!",
	}
	if not state.warned[world.id] then
		state.warned[world.id] = true
		Remotes.Notify:FireClient(
			player,
			`{if string.find(info.name, "^[AEIOU]") then "An" else "A"} {info.name} wants your chest! Run to your base, don't let it catch you!`
		)
	end
end

-- L'ennemi attrape son joueur : il lui prend son coffre en un coup.
local function catch(player: Player, enemy: Enemy, toPlayer: Vector3)
	local direction = if toPlayer.Magnitude > 0.1 then toPlayer.Unit else enemy.facing
	Remotes.Knockback:FireClient(
		player,
		direction * (KNOCKBACK + enemy.world.index) + Vector3.new(0, 28, 0)
	)
	if ChestSystem.loseCarried(player) then
		Remotes.Notify:FireClient(player, `The {enemy.info.name} stole your chest!`)
		Remotes.Offer:FireClient(player, "stolen", 0)
	end
end

local function step(player: Player, state: State, now: number, dt: number)
	local root = rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	-- Seulement quand on porte un coffre, sur la route des mondes (pas en ville ni au VIP).
	-- Un seul ennemi : celui du monde d'où vient le coffre (demandes du 20/12 au soir).
	local zone = if root then GameData.getZoneAt(root.Position) else nil
	local chestId = ChestSystem.getCarried(player)
	local world = if chestId then chestWorld(chestId) else nil
	local info = world and GameData.Enemies[world.id]
	if
		not root
		or not humanoid
		or humanoid.Health <= 0
		or not zone
		or zone.index < 1
		or zone.vip
		or not world
		or not info
	then
		despawn(state)
		state.spawnAt = nil
		state.worldId = nil
		return
	end
	local current = state.enemy
	if current and current.world ~= world then
		despawn(state)
	end
	local enemy = state.enemy
	if not enemy then
		if not state.spawnAt or state.worldId ~= world.id then
			state.spawnAt = now + SPAWN_DELAY
			state.worldId = world.id
		end
		if now >= (state.spawnAt :: number) then
			state.spawnAt = nil
			spawn(player, state, world, info, root)
		end
		return
	end

	local target = root.Position
	local toPlayer = Vector3.new(target.X - enemy.position.X, 0, target.Z - enemy.position.Z)
	local distance = toPlayer.Magnitude
	if distance > LEASH then
		-- Le joueur est parti trop loin (ou a été téléporté) : l'ennemi revient derrière lui.
		enemy.position = spawnPoint(world, root)
		toPlayer = Vector3.new(target.X - enemy.position.X, 0, target.Z - enemy.position.Z)
		distance = toPlayer.Magnitude
	end
	local stunned = now < enemy.stunnedUntil
	local moving = false
	if not stunned and distance > 1 then
		local stride = math.min(distance - 1, enemy.stats.speed * dt)
		enemy.facing = toPlayer.Unit
		enemy.position = clampToRoad(enemy.position + enemy.facing * stride)
		moving = true
	end
	setStatus(enemy, if stunned then "Stunned!" else "wants your chest!")

	-- Attrape le joueur (pas s'il est perché bien plus haut).
	local built = enemy.built
	local ground = WorldSystem.groundHeight(enemy.position.X, enemy.position.Z)
	local reach = enemy.stats.reach + built.radius * 0.5
	if
		not stunned
		and distance <= reach
		and now >= enemy.nextCatch
		and target.Y - ground < built.height + 8
	then
		catch(player, enemy, toPlayer)
	end

	-- Position et petite animation : les volants flottent, les autres sautillent en marchant.
	local y = ground + built.height
	if built.flying then
		y += math.sin(now * 3 + enemy.phase) * 0.6
	elseif moving then
		y += math.abs(math.sin(now * 9 + enemy.phase)) * 0.5 * enemy.stats.scale
	end
	local look = CFrame.lookAt(Vector3.zero, Vector3.new(enemy.facing.X, 0, enemy.facing.Z))
	if stunned then
		-- Assommé : il tourne sur lui-même.
		look *= CFrame.Angles(0, (now * 10) % (math.pi * 2), math.rad(12))
	end
	enemy.align.Position = Vector3.new(enemy.position.X, y, enemy.position.Z)
	enemy.turn.CFrame = look
end

-- Coup de marteau de `player` : s'il touche SON ennemi (devant lui, plus près que
-- maxDistance), l'ennemi est assommé 3 s et reculé. Renvoie true si l'ennemi est touché.
function EnemySystem.tryBonk(player: Player, root: BasePart, maxDistance: number): boolean
	local state = states[player]
	local enemy = state and state.enemy
	if not enemy then
		return false
	end
	local offset = enemy.built.root.Position - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local distance = math.max(0, flat.Magnitude - enemy.built.radius)
	if distance > maxDistance or math.abs(offset.Y) > enemy.built.height + 6 then
		return false
	end
	local facing = if flat.Magnitude > 0.1 then root.CFrame.LookVector:Dot(flat.Unit) else 1
	if facing < 0.2 then
		return false
	end
	local now = os.clock()
	enemy.stunnedUntil = now + STUN_TIME
	local push = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
	enemy.position = clampToRoad(enemy.position + push * 10)
	enemy.built.stars:Emit(16)
	return true
end

function EnemySystem.start()
	folder = Instance.new("Folder")
	folder.Name = "Ennemis"
	folder.Parent = Workspace

	local function onPlayerAdded(player: Player)
		states[player] = { enemy = nil, spawnAt = nil, worldId = nil, warned = {} }
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local state = states[player]
		if state then
			despawn(state)
		end
		states[player] = nil
	end)

	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for player, state in states do
			step(player, state, now, math.min(dt, 0.1))
		end
	end)
end

return EnemySystem
