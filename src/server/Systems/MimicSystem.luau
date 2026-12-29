--!strict
-- Le Giant Mimic (chiffres et règles : shared/Mimic). Ce fichier décide de tout : quand il
-- arrive, où il saute, qui le touche (CombatSystem appelle tryBonk), et qui est récompensé.
-- Les joueurs lisent son état dans les attributs du dossier Workspace.GiantMimic :
--   Phase  "" (absent), "soon" (il arrive), "fight", "dead" (battu) ou "gone" (il s'enfuit)
--   Land   heure de son arrivée ; EndsAt : heure de sa fuite
--   Hop    son saut en cours ou le dernier (Mimic.encodeHop)
--   Hp, MaxHp
-- Commande admin : !mimic (il arrive tout de suite).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Mimic = require(Shared:WaitForChild("Mimic"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local Modules = script.Parent.Parent:WaitForChild("Modules")
local QuestEvents = require(Modules:WaitForChild("QuestEvents"))

local Systems = script.Parent
local ChestSystem = require(Systems:WaitForChild("ChestSystem"))
local DataSystem = require(Systems:WaitForChild("DataSystem"))
local RewardSystem = require(Systems:WaitForChild("RewardSystem"))
local ShopSystem = require(Systems:WaitForChild("ShopSystem"))

local ADMIN_DELAY = 8 -- secondes avant son arrivée avec la commande admin
local CROUCH = 0.5 -- il se baisse avant de sauter : on a le temps de le voir venir
local PUSH = 58 -- force du recul quand il retombe
local SHOW = 1.6 -- on le laisse cracher ses pièces avant d'ouvrir les fenêtres de gain
local LOW = 5 -- plus haut que ça (en studs), on a sauté : il ne nous repousse pas

type Fight = {
	hop: Mimic.Hop,
	open: boolean, -- on peut le taper
	hp: number,
	maxHp: number,
	fighters: number, -- joueurs qui ont donné assez de coups pour une récompense
	hits: { [Player]: number },
}

local MimicSystem = {}

local random = Random.new()
local folder: Folder
local fight: Fight? = nil
local asked = false -- un admin l'a appelé
local busy = false

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function waitUntil(at: number)
	while serverNow() < at do
		task.wait(math.min(0.25, math.max(0, at - serverNow())))
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function showHp(current: Fight)
	folder:SetAttribute("MaxHp", current.maxHp)
	folder:SetAttribute("Hp", math.max(0, current.hp))
end

-- Il retombe : ceux qui sont près et au sol sont repoussés. Pas ceux qui portent un coffre :
-- ils ne font que traverser la ville.
local function shock(center: Vector3)
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if not root or ChestSystem.isCarrying(player) then
			continue
		end
		local offset = root.Position - center
		local flat = Vector3.new(offset.X, 0, offset.Z)
		if flat.Magnitude < Mimic.WAVE and offset.Y < LOW then
			local away = if flat.Magnitude > 0.5 then flat.Unit else root.CFrame.LookVector
			Remotes.Knockback:FireClient(player, away * PUSH + Vector3.new(0, 42, 0))
		end
	end
end

-- Un coup de marteau dans la ville : touche-t-il le Mimic ? (appelé par CombatSystem, qui a déjà
-- vérifié le temps entre deux coups)
function MimicSystem.tryBonk(player: Player, root: BasePart): boolean
	local current = fight
	if not current or not current.open then
		return false
	end
	local place = Mimic.position(current.hop, serverNow())
	local offset = place - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if
		place.Y > Mimic.GROUND + 4 -- il est en l'air
		or flat.Magnitude > Mimic.REACH
		or math.abs(offset.Y) > 14
	then
		return false
	end
	if flat.Magnitude > Mimic.RADIUS and root.CFrame.LookVector:Dot(flat.Unit) < 0.2 then
		return false
	end
	local count = (current.hits[player] or 0) + 1
	current.hits[player] = count
	if count == Mimic.MIN_HITS then
		current.fighters += 1
		if current.fighters > 1 then
			current.maxHp += Mimic.HP_MORE
			current.hp += Mimic.HP_MORE
		end
		Remotes.Notify:FireClient(player, "You earned a share of its treasure. Now beat it!")
	end
	current.hp -= 1
	if current.hp <= 0 then
		current.open = false
	end
	showHp(current)
	return true
end

-- Est-il là ? (les coups dans le vide sont permis en ville pendant ce temps)
function MimicSystem.isHere(): boolean
	return fight ~= nil
end

------------------------------------------------------------------------
-- Récompenses
------------------------------------------------------------------------

local function rollPet(): string?
	local roll = random:NextNumber(0, 100)
	for _, drop in Mimic.PETS do
		if roll < drop.chance then
			return drop.pet
		end
		roll -= drop.chance
	end
	return nil
end

local function givePet(player: Player, data: Types.PlayerData, petId: string)
	local info = GameData.Pets[petId]
	-- Même avec un sac plein : on ne perd pas un pet aussi rare.
	ShopSystem.forceAddPet(player, data, petId, true)
	DataSystem.replicate(player)
	local reward: Types.Reward = { pet = petId, source = Mimic.NAME }
	Remotes.RewardGiven:FireClient(player, reward)
	Remotes.Announce:FireAllClients(
		`{player.DisplayName} adopted {info.name}, a baby Mimic!`,
		GameData.Rarities[info.rarity].color
	)
end

local function reward(current: Fight, won: boolean)
	local best: Player? = nil
	local bestHits = 0
	for player, count in current.hits do
		if player.Parent and count > bestHits then
			best = player
			bestHits = count
		end
	end
	if not won then
		Remotes.Announce:FireAllClients("The Giant Mimic ran away with its treasure!", Mimic.COLOR)
	elseif best and current.fighters > 1 then
		Remotes.Announce:FireAllClients(
			`The Giant Mimic is beaten! Best bonker: {best.DisplayName} ({bestHits} bonks)`,
			Mimic.COLOR
		)
	elseif best then
		Remotes.Announce:FireAllClients(
			`{best.DisplayName} beat the Giant Mimic alone!`,
			Mimic.COLOR
		)
	end
	for player, count in current.hits do
		local data = DataSystem.get(player)
		if not data or not player.Parent or count < Mimic.MIN_HITS then
			continue
		end
		local minutes = if won then Mimic.WIN_MINUTES else Mimic.ESCAPE_MINUTES
		RewardSystem.give(player, data, { kind = "coins", amount = minutes }, Mimic.NAME)
		if won then
			local petId = rollPet()
			if petId then
				givePet(player, data, petId)
			end
			if player == best and current.fighters > 1 then
				RewardSystem.give(
					player,
					data,
					{ kind = "boost", amount = Mimic.BEST_BOOST },
					"Best bonker"
				)
			end
			QuestEvents.fire(player, "mimic", 1)
		end
	end
end

------------------------------------------------------------------------
-- Une attaque, du début à la fin
------------------------------------------------------------------------

local function setHop(current: Fight, hop: Mimic.Hop)
	current.hop = hop
	folder:SetAttribute("Hop", Mimic.encodeHop(hop))
end

local function nextSpot(spot: number): number
	if spot == 1 then
		return 2
	elseif spot == #Mimic.SPOTS then
		return spot - 1
	end
	return if random:NextNumber() < 0.5 then spot - 1 else spot + 1
end

local function attack(landing: number)
	local spot = Mimic.FIRST_SPOT
	local ends = landing + Mimic.DURATION
	local fall: Mimic.Hop = {
		from = Mimic.SPOTS[spot],
		to = Mimic.SPOTS[spot],
		at = landing - Mimic.FALL_TIME,
		time = Mimic.FALL_TIME,
		height = Mimic.FALL_HEIGHT,
	}
	local current: Fight = {
		hop = fall,
		open = false,
		hp = Mimic.HP_FIRST,
		maxHp = Mimic.HP_FIRST,
		fighters = 0,
		hits = {},
	}
	folder:SetAttribute("Land", landing)
	folder:SetAttribute("EndsAt", ends)
	showHp(current)
	setHop(current, fall)
	folder:SetAttribute("Phase", "soon")
	local left = math.floor(landing - serverNow() + 0.5)
	Remotes.Announce:FireAllClients(
		`A GIANT MIMIC crashes into town in {left} seconds! Bring your hammer!`,
		Mimic.COLOR
	)

	waitUntil(landing - Mimic.FALL_TIME)
	fight = current
	folder:SetAttribute("Phase", "fight")
	waitUntil(landing)
	current.open = true
	shock(fall.to)

	while current.open and serverNow() < ends do
		local angry = current.hp < current.maxHp * Mimic.ANGRY
		local leave = serverNow() + (if angry then Mimic.ANGRY_REST else Mimic.REST)
		while current.open and serverNow() < math.min(leave, ends) do
			task.wait(0.1)
		end
		-- Plus le temps de sauter encore : il reste là jusqu'à la fin.
		if not current.open or serverNow() + CROUCH + Mimic.HOP_TIME > ends then
			continue
		end
		local before = Mimic.SPOTS[spot]
		spot = nextSpot(spot)
		setHop(current, {
			from = before,
			to = Mimic.SPOTS[spot],
			at = serverNow() + CROUCH,
			time = Mimic.HOP_TIME,
			height = Mimic.HOP_HEIGHT,
		})
		local down = current.hop.at + current.hop.time
		while current.open and serverNow() < down do
			task.wait(0.05)
		end
		if current.open then
			shock(current.hop.to)
		end
	end

	local won = not current.open
	current.open = false
	fight = nil
	folder:SetAttribute("Phase", if won then "dead" else "gone")
	task.wait(SHOW)
	reward(current, won)
	task.wait(Mimic.ENDING - SHOW)
	folder:SetAttribute("Phase", "")
end

-- Commande admin : il arrive dans quelques secondes. Faux s'il est déjà là.
function MimicSystem.summon(): boolean
	if busy or asked then
		return false
	end
	asked = true
	return true
end

function MimicSystem.init()
	local made = Instance.new("Folder")
	made.Name = Mimic.FOLDER
	made:SetAttribute("Phase", "")
	made.Parent = Workspace
	folder = made
end

function MimicSystem.start()
	Players.PlayerRemoving:Connect(function(player)
		if fight then
			fight.hits[player] = nil
		end
	end)
	while true do
		task.wait(1)
		local left = Mimic.nextLanding() - serverNow()
		if asked then
			busy = true
			asked = false
			attack(serverNow() + ADMIN_DELAY)
			busy = false
		elseif left <= Mimic.WARNING and left > ADMIN_DELAY and #Players:GetPlayers() > 0 then
			busy = true
			attack(Mimic.nextLanding())
			busy = false
		end
	end
end

return MimicSystem
