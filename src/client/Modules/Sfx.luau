--!strict
-- Joue les petits bruits du jeu : Sfx.play("coins"). La liste est dans shared/Sounds.luau.
-- Le réglage « Sound effects » les coupe.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Settings = require(Shared:WaitForChild("Settings"))
local Sounds = require(Shared:WaitForChild("Sounds"))

local FADE = 0.35 -- secondes pour couper un son trop long
local GAP = 0.06

local player = Players.LocalPlayer
local random = Random.new()

local Sfx = {}

local templates: { [string]: Sound } = {}
local lastPlayed: { [string]: number } = {}

local function template(name: string): Sound?
	local info = Sounds.Effects[name]
	if not info or info.id == 0 then
		return nil
	end
	local found = templates[name]
	if not found then
		found = Sounds.make(info)
		found.Name = name
		templates[name] = found
	end
	return found
end

-- speed : plus aigu ou plus grave que d'habitude (1 = normal).
function Sfx.play(name: string, speed: number?)
	if not Settings.get(player, "sfx") then
		return
	end
	local info = Sounds.Effects[name]
	local model = template(name)
	if not info or not model then
		return
	end
	-- Le même bruit deux fois d'un coup serait juste plus fort.
	local now = os.clock()
	if lastPlayed[name] and now - lastPlayed[name] < (info.gap or GAP) then
		return
	end
	lastPlayed[name] = now
	local sound = model:Clone()
	local vary = info.vary or 0
	sound.PlaybackSpeed = (info.speed or 1) * (speed or 1) * (1 + random:NextNumber(-vary, vary))
	local group = Sounds.group("Effets")
	sound.SoundGroup = group
	sound.Parent = group
	sound:Play()
	-- Il se range tout seul : à la fin, ou après 8 s s'il n'a pas pu se charger.
	local max = info.max or 8
	task.delay(max, function()
		if sound.Parent then
			TweenService:Create(sound, TweenInfo.new(FADE), { Volume = 0 }):Play()
			task.wait(FADE)
			sound:Destroy()
		end
	end)
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
end

-- Charge tous les bruits d'avance, pour que le premier clic s'entende tout de suite.
function Sfx.preload()
	local list: { Instance } = {}
	for name in Sounds.Effects do
		local model = template(name)
		if model then
			table.insert(list, model)
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end

return Sfx
