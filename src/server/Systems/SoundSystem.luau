--!strict
-- Crée les deux groupes de son (bruits et musiques) que chaque joueur règle chez lui, dans la
-- fenêtre Settings. Les sons eux-mêmes sont joués par le client (SoundController, Sfx), sauf
-- le coup de marteau, entendu par tout le monde autour (CombatSystem).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local SoundSystem = {}

function SoundSystem.init()
	Sounds.group("Effets")
	Sounds.group("Musique")
end

return SoundSystem
