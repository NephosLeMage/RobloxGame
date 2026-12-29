--!strict
-- Les sons du jeu (carte blanche du 29/12) :
--   - la musique change avec le monde, et devient inquiétante quand un ennemi veut ton coffre
--     ou quand le Giant Mimic est en ville ;
--   - les bruits qui suivent ce qui arrive au joueur (pièces, coffre, monde ouvert, niveau...).
-- Les clics des boutons sont dans HudKit.react et les œufs dans HatchController.
-- La liste des sons est dans shared/Sounds.luau, les boutons ON / OFF dans la fenêtre Settings.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Mimic = require(Shared:WaitForChild("Mimic"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Settings = require(Shared:WaitForChild("Settings"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Types = require(Shared:WaitForChild("Types"))

local UIController = require(script.Parent:WaitForChild("UIController"))
local Sfx = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Sfx"))

local FADE = 2 -- secondes pour passer d'une musique à l'autre
local DANGER_FADE = 0.8
local CHECK = 0.5 -- secondes entre deux regards sur ce qui se passe
local MIN_STAY = 2 -- on reste ce temps dans un monde avant de changer de musique

local player = Players.LocalPlayer

local SoundController = {}

------------------------------------------------------------------------
-- Musique
------------------------------------------------------------------------

-- Une ambiance = une petite liste de musiques, jouées l'une après l'autre. Quand on quitte une
-- ambiance, sa musique se met en pause : elle reprend au même endroit si on revient.
type Track = { sound: Sound, index: number }
local tracks: { [string]: Track } = {}
local current: string? = nil

local function load(track: Track, mood: string)
	local list = Sounds.Music[mood]
	track.index = track.index % #list + 1
	track.sound.SoundId = `rbxassetid://{list[track.index]}`
	track.sound.TimePosition = 0
end

local function getTrack(mood: string): Track
	local found = tracks[mood]
	if found then
		return found
	end
	local sound = Instance.new("Sound")
	sound.Name = mood
	sound.Volume = 0
	local group = Sounds.group("Musique")
	sound.SoundGroup = group
	sound.Parent = group
	local track: Track = { sound = sound, index = 0 }
	tracks[mood] = track
	-- On ne commence pas toujours par la même musique.
	track.index = math.random(0, #Sounds.Music[mood] - 1)
	load(track, mood)
	sound.Ended:Connect(function()
		load(track, mood)
		if current == mood then
			sound:Play()
		end
	end)
	return track
end

local function playMood(mood: string?)
	if mood == current then
		return
	end
	local fade = if mood == "danger" or current == "danger" then DANGER_FADE else FADE
	local before = if current then tracks[current] else nil
	current = mood
	if before then
		local leaving = before.sound
		TweenService:Create(leaving, TweenInfo.new(fade), { Volume = 0 }):Play()
		task.delay(fade, function()
			if leaving.Volume < 0.01 then
				leaving:Pause()
			end
		end)
	end
	if mood then
		local sound = getTrack(mood).sound
		if mood == "danger" then
			sound.TimePosition = 0
		end
		if sound.IsPaused then
			sound:Resume()
		else
			sound:Play()
		end
		TweenService:Create(sound, TweenInfo.new(fade), { Volume = Sounds.MUSIC_VOLUME }):Play()
	end
end

-- Son ennemi est-il là ? (chaque joueur a le sien, voir EnemySystem)
local function isChased(): boolean
	for _, model in CollectionService:GetTagged("Enemy") do
		if model:GetAttribute("OwnerId") == player.UserId then
			return true
		end
	end
	return false
end

-- Le Giant Mimic se bat-il en ce moment ? (MimicSystem)
local function mimicFights(): boolean
	local folder = Workspace:FindFirstChild(Mimic.FOLDER)
	return folder ~= nil and folder:GetAttribute("Phase") == "fight"
end

local function watchMusic()
	local place = "town"
	local waiting: string? = nil -- nouveau monde, où l'on n'est pas encore resté assez
	local since = 0
	local chased = false
	while true do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local world = if root then GameData.getZoneAt(root.Position) else nil
		if world then
			local mood = Sounds.mood(world.id)
			if mood == place then
				waiting = nil
			elseif waiting ~= mood then
				waiting = mood
				since = os.clock()
			elseif os.clock() - since >= MIN_STAY then
				place = mood
				waiting = nil
			end
		end
		local now = isChased()
		if now and not chased then
			Sfx.play("alarm")
		end
		chased = now
		if Settings.get(player, "music") then
			local danger = chased or (place == "town" and mimicFights())
			playMood(if danger then "danger" else place)
		else
			playMood(nil)
		end
		task.wait(CHECK)
	end
end

------------------------------------------------------------------------
-- Bruits
------------------------------------------------------------------------

-- Débuts des messages qui disent « non » (envoyés par le serveur avec Remotes.Notify).
local REFUSALS = {
	"You need ",
	"You can't",
	"No room",
	"No free spot",
	"No spins left",
	"Not enough",
	"Inventory full",
	"Your pet inventory is full",
	"This is not your base",
	"This code",
	"You already used",
	"Unlock ",
	"Go to the ",
	"Earn more XP",
}

local function onNotify(message: string)
	if typeof(message) ~= "string" then
		return
	end
	if string.find(message, "stole your chest", 1, true) then
		Sfx.play("lost")
		return
	end
	for _, start in REFUSALS do
		if string.sub(message, 1, #start) == start then
			Sfx.play("error")
			return
		end
	end
end

local lastReward = 0
local function onReward(reward: Types.Reward)
	lastReward = os.clock()
	if reward.egg then
		return -- HatchController
	end
	if reward.chest then
		Sfx.play("chestOpen")
		task.delay(0.35, function()
			Sfx.play("coins")
		end)
	else
		Sfx.play("reward")
	end
	local info = if reward.pet then GameData.Pets[reward.pet] else nil
	if (info and GameData.Rarities[info.rarity].order >= 4) or (reward.tier or 0) > 0 then
		task.delay(0.25, function()
			Sfx.play("rare")
		end)
	end
end

-- Ce qui a changé dans l'état du joueur : un achat, un monde ouvert, des pets vendus.
local function watchState()
	local function total(map: { [string]: any }): number
		local sum = 0
		for _, value in map do
			sum += if typeof(value) == "number" then value else 1
		end
		return sum
	end
	local before: { bought: number, worlds: number, pets: number, rebirths: number }? = nil
	UIController.onStateChanged(function()
		local state = UIController.getState()
		local now = {
			bought = total(state.upgrades) + #state.skins + #state.trails,
			worlds = total(state.worlds),
			pets = #state.pets,
			rebirths = state.rebirths,
		}
		local last = before
		before = now
		if not last or now.rebirths ~= last.rebirths then
			return
		end
		if now.worlds > last.worlds then
			Sfx.play("gate")
			Sfx.play("win")
		elseif now.bought > last.bought then
			Sfx.play("buy")
		elseif now.pets < last.pets and os.clock() - lastReward > 0.5 then
			Sfx.play("coins") -- vendus (pas fusionnés)
		end
	end)
end

local function watchCarrying()
	local carried = player:GetAttribute("Carrying") ~= nil
	player:GetAttributeChangedSignal("Carrying"):Connect(function()
		local now = player:GetAttribute("Carrying") ~= nil
		if now ~= carried then
			carried = now
			Sfx.play(if now then "pickup" else "place")
		end
	end)
end

-- Le marteau fait du vent quand on frappe (le « toc » vient du serveur, voir CombatSystem).
local function watchHammer(character: Model)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and not child:GetAttribute("Whoosh") then
			child:SetAttribute("Whoosh", true)
			child.Activated:Connect(function()
				Sfx.play("whoosh")
			end)
		end
	end)
end

function SoundController.start()
	task.spawn(Sfx.preload)

	local effects = Sounds.group("Effets")
	local function applySettings()
		effects.Volume = if Settings.get(player, "sfx") then 1 else 0
	end
	applySettings()
	player:GetAttributeChangedSignal("Setting_sfx"):Connect(applySettings)

	Remotes.Notify.OnClientEvent:Connect(onNotify)
	Remotes.RewardGiven.OnClientEvent:Connect(onReward)
	Remotes.LevelUp.OnClientEvent:Connect(function()
		Sfx.play("level")
	end)
	Remotes.Announce.OnClientEvent:Connect(function()
		if Settings.get(player, "announcements") then
			Sfx.play("announce")
		end
	end)
	Remotes.Reborn.OnClientEvent:Connect(function(who: Player)
		if who == player then
			Sfx.play("rebirth")
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function()
		Sfx.play("click")
	end)
	watchState()
	watchCarrying()
	player.CharacterAdded:Connect(watchHammer)
	if player.Character then
		watchHammer(player.Character)
	end
	watchMusic()
end

return SoundController
