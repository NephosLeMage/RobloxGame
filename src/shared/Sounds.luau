--!strict
-- Tous les sons du jeu (carte blanche du 29/12 : avant, le jeu était muet).
--
-- Seulement des sons gratuits du Creator Store, mis en ligne par le compte officiel de Roblox ou
-- par ses bibliothèques officielles (ProSoundEffects pour les bruits, APM pour les musiques) :
-- ils marchent dans toutes les expériences. Pour changer un son, change son numéro ; 0 = pas
-- de son. Le volume va de 0 à 1.
--
-- Bruits joués par client/Modules/Sfx, musiques par client/Controllers/SoundController.

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

export type SoundInfo = {
	id: number,
	volume: number,
	speed: number?, -- plus vite = plus aigu (1 par défaut)
	vary: number?, -- un peu différent à chaque fois (0,1 = 10 % plus grave ou plus aigu)
	max: number?, -- coupé en douceur après ce nombre de secondes
	gap: number?, -- secondes minimum entre deux fois (0,06 par défaut)
}

local Sounds = {}

Sounds.Effects = table.freeze({
	-- Interface
	click = { id = 15675032796, volume = 0.35, vary = 0.06 }, -- Roblox UI Small Click
	buy = { id = 10066947742, volume = 0.5 }, -- Roblox UI Purchase
	error = { id = 15675075163, volume = 0.35, gap = 0.4 }, -- Roblox UI Delete
	coins = { id = 127645268874265, volume = 0.5, vary = 0.05, gap = 0.25 }, -- CoinTransfer 01
	reward = { id = 9126073318, volume = 0.4, gap = 0.4 }, -- Synth Sparkle (cadeau)
	announce = { id = 9126073318, volume = 0.18, speed = 0.8, gap = 2 },
	level = { id = 9126073318, volume = 0.5, speed = 1.2, gap = 0.5 },
	whoosh = { id = 15675028888, volume = 0.4, vary = 0.08 }, -- Roblox UI Whoosh 02
	-- Coffres
	pickup = { id = 9120873380, volume = 0.6, speed = 1.15, max = 1.2 }, -- Wooden Chest 1
	place = { id = 9120871244, volume = 0.55, max = 1 }, -- Wood Drop
	chestOpen = { id = 9120873624, volume = 0.7 }, -- Wooden Chest 5
	lost = { id = 15675075163, volume = 0.5, speed = 0.75, gap = 1 },
	-- Œufs et pets
	eggCrack = { id = 9113959343, volume = 0.45, vary = 0.1, max = 0.5, gap = 0.1 },
	eggPop = { id = 9117848644, volume = 0.6, vary = 0.08, gap = 0.2 }, -- Mouth Popping
	rare = { id = 9119447936, volume = 0.6, max = 3, gap = 1 }, -- Bell Tree Wind Chimes
	-- Mondes, ennemis, marteau
	gate = { id = 9120878120, volume = 0.7, gap = 1 }, -- Wood Gate Hinge
	alarm = { id = 9113083860, volume = 0.22, max = 1.2, gap = 6 }, -- Alarm Beeps
	bonk = { id = 9120888980, volume = 0.7, speed = 1.3, vary = 0.1 }, -- Wood Hits Board
	stomp = { id = 9120871244, volume = 0.9, speed = 0.5, max = 1.4, gap = 0.3 }, -- Giant Mimic
	-- Grandes fêtes
	win = { id = 1844584698, volume = 0.4, max = 4, gap = 4 }, -- Winner
	rebirth = { id = 1845411858, volume = 0.5, gap = 4 }, -- Top Prize
	firework = { id = 9114447104, volume = 0.35, vary = 0.12, max = 2.4, gap = 0.5 },
} :: { [string]: SoundInfo })

-- Volume des musiques (discret : on les entend longtemps).
Sounds.MUSIC_VOLUME = 0.2

-- Les musiques par ambiance, jouées l'une après l'autre.
Sounds.Music = table.freeze({
	town = { 1845737125, 9038303769 }, -- Happy Town, A Happy Town
	nature = { 1839737612, 1838926651 }, -- Peaceful Forest, Natural Planet
	adventure = { 9040296745, 1836376446 }, -- Desert Trails, Temple Dance
	ice = { 1836870001, 1838091800 }, -- Ice Crystals, Winter Sunshine
	fire = { 1836031777 }, -- Volcano
	space = { 9045934037, 9048510043 }, -- The Night Sky, Neon Sky
	danger = { 1839470918 }, -- Dark Danger (un ennemi veut ton coffre)
} :: { [string]: { number } })

-- L'ambiance de chaque monde (les autres : nature).
local WORLD_MOODS: { [string]: string } = {
	ville = "town",
	vip = "town",
	desert = "adventure",
	canyon = "adventure",
	ruines = "adventure",
	neige = "ice",
	glacier = "ice",
	cristaux = "ice",
	bonbons = "town",
	cendres = "fire",
	volcan = "fire",
	etoiles = "space",
	neon = "space",
	galaxie = "space",
}
function Sounds.mood(worldId: string): string
	return WORLD_MOODS[worldId] or "nature"
end

-- Les deux groupes de son (« Effets » et « Musique ») : les réglages du joueur les coupent.
-- Le serveur les crée, pour les bruits qu'il joue lui-même (marteau).
function Sounds.group(name: "Effets" | "Musique"): SoundGroup
	local found = SoundService:FindFirstChild(name)
	if not found and not RunService:IsServer() then
		found = SoundService:WaitForChild(name, 5)
	end
	if found and found:IsA("SoundGroup") then
		return found
	end
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Volume = 1
	group.Parent = SoundService
	return group
end

-- Prépare un son (pas encore joué).
function Sounds.make(info: SoundInfo): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{info.id}`
	sound.Volume = info.volume
	sound.PlaybackSpeed = info.speed or 1
	return sound
end

return table.freeze(Sounds)
