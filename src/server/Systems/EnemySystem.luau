--!strict
-- Ennemis des mondes (demande de Nephos du 20/12) : « un ennemi qui sera plus fort à chaque
-- monde et qui est unique à chaque joueur ; les autres joueurs ont quand même un ennemi qui
-- ira les poursuivre ; l'ennemi est en rapport avec le biome et fait tomber le coffre de
-- l'hôte ».
--
-- Dans chaque monde de la route (pas en ville ni au VIP), chaque joueur a SON ennemi : il
-- apparaît à 45-70 studs, ne poursuit que lui, et seul ce joueur le voit (EnemyController
-- cache les ennemis des autres). Le dessin va avec le biome (GameData.Enemies, EnemyModels).
-- - Avec un coffre dans les bras, il court vite (GameData.getEnemyStats) et chaque fois qu'il
--   l'attrape, il le repousse. Au bout de 3 coups (mondes 1-6), 2 (7-13) ou 1 (14-20), le
--   joueur lâche son coffre. L'ennemi se repose alors quelques secondes.
-- - Sans coffre, il traîne derrière, plus lentement, et ne fait que bousculer.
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

local SPAWN_DELAY = 4 -- secondes après l'arrivée dans un monde
local SPAWN_MIN, SPAWN_MAX = 45, 70 -- distance d'apparition
local LEASH = 150 -- trop loin derrière : il revient à 70 studs
local MARGIN = 6 -- reste à 6 studs du bord de son monde
local CATCH_COOLDOWN = 1.6 -- secondes entre deux coups (avec un coffre)
local BUMP_COOLDOWN = 3.5 -- secondes entre deux bousculades (sans coffre)
local HIT_MEMORY = 10 -- les coups s'oublient après 10 s
local REST_AFTER_DROP = 6 -- il se repose après avoir fait tomber le coffre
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
	restUntil: number,
	nextCatch: number,
	hits: number,
	hitAt: number,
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

-- Garde une position dans son monde (rectangle : halfWidth en X, half en Z).
local function clampToWorld(world: GameData.WorldInfo, position: Vector3): Vector3
	local o = world.origin
	local x = math.clamp(position.X, o.X - world.halfWidth + MARGIN, o.X + world.halfWidth - MARGIN)
	local z = math.clamp(position.Z, o.Z - world.half + MARGIN, o.Z + world.half - MARGIN)
	return Vector3.new(x, 0, z)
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
	return clampToWorld(world, point)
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
		restUntil = 0,
		nextCatch = os.clock() + 1.5,
		hits = 0,
		hitAt = 0,
		phase = random:NextNumber(0, math.pi * 2),
		statusText = "is chasing you!",
	}
	if not state.warned[world.id] then
		state.warned[world.id] = true
		Remotes.Notify:FireClient(
			player,
			`A {info.name} is after you! Don't let it catch you with a chest.`
		)
	end
end

-- L'ennemi attrape son joueur.
local function catch(
	player: Player,
	enemy: Enemy,
	toPlayer: Vector3,
	carrying: boolean,
	now: number
)
	local direction = if toPlayer.Magnitude > 0.1 then toPlayer.Unit else enemy.facing
	local force = KNOCKBACK + enemy.world.index
	if not carrying then
		-- Sans coffre : il bouscule, rien de plus.
		enemy.nextCatch = now + BUMP_COOLDOWN
		Remotes.Knockback:FireClient(player, direction * force * 0.6 + Vector3.new(0, 18, 0))
		return
	end
	enemy.nextCatch = now + CATCH_COOLDOWN
	Remotes.Knockback:FireClient(player, direction * force + Vector3.new(0, 28, 0))
	if now - enemy.hitAt > HIT_MEMORY then
		enemy.hits = 0
	end
	enemy.hits += 1
	enemy.hitAt = now
	if enemy.hits >= enemy.stats.hits then
		enemy.hits = 0
		enemy.restUntil = now + REST_AFTER_DROP
		ChestSystem.dropCarried(player) -- prévient le joueur (« You dropped your chest! »)
	else
		local left = enemy.stats.hits - enemy.hits
		Remotes.Notify:FireClient(
			player,
			`The {enemy.info.name} got you! {left} more and you drop your chest!`
		)
	end
end

local function step(player: Player, state: State, now: number, dt: number)
	local root = rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local world = if root then GameData.getZoneAt(root.Position) else nil
	local info = world and GameData.Enemies[world.id]
	if not root or not humanoid or humanoid.Health <= 0 or not world or not info then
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
	local carrying = ChestSystem.isCarrying(player)
	local stunned = now < enemy.stunnedUntil
	local resting = now < enemy.restUntil
	local moving = false
	if not stunned and not resting and distance > 1 then
		local speed = if carrying then enemy.stats.speed else enemy.stats.calmSpeed
		local stride = math.min(distance - 1, speed * dt)
		enemy.facing = toPlayer.Unit
		enemy.position = clampToWorld(world, enemy.position + enemy.facing * stride)
		moving = true
	end
	if stunned then
		setStatus(enemy, "Stunned!")
	elseif resting then
		setStatus(enemy, "Ha ha ha!")
	elseif carrying then
		setStatus(enemy, "wants your chest!")
	else
		setStatus(enemy, "is chasing you!")
	end

	-- Attrape le joueur (pas s'il est perché bien plus haut).
	local built = enemy.built
	local ground = WorldSystem.groundHeight(enemy.position.X, enemy.position.Z)
	local reach = enemy.stats.reach + built.radius * 0.5
	if
		not stunned
		and not resting
		and distance <= reach
		and now >= enemy.nextCatch
		and target.Y - ground < built.height + 8
	then
		catch(player, enemy, toPlayer, carrying, now)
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
	enemy.position = clampToWorld(enemy.world, enemy.position + push * 10)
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
