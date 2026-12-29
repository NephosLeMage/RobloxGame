--!strict
-- Les réglages du bouton « Settings » (liste de Nephos du 15/12). Ils sont sauvegardés avec
-- le joueur. Le serveur les copie en attributs « Setting_<id> » sur le joueur, et chaque
-- partie de l'interface (pets, météo, annonces, animation de course) les lit.

export type SettingInfo = {
	id: string,
	name: string,
	description: string,
	default: boolean,
}

local Settings = {}

Settings.List = table.freeze({
	{
		id = "music",
		name = "Music",
		description = "A different music for each kind of world",
		default = true,
	},
	{
		id = "sfx",
		name = "Sound effects",
		description = "Clicks, coins, eggs, chests...",
		default = true,
	},
	{
		id = "otherPets",
		name = "Other players' pets",
		description = "Show the pets that follow other players",
		default = true,
	},
	{
		id = "weather",
		name = "Weather effects",
		description = "Snow, embers, spores and bubbles in the worlds",
		default = true,
	},
	{
		id = "announcements",
		name = "Server announcements",
		description = "Big messages when someone finds a rare pet",
		default = true,
	},
	{
		id = "offers",
		name = "Shop offers",
		description = "Show offers for passes and coin packs from time to time",
		default = true,
	},
	{
		id = "bestRun",
		name = "Best Run animation",
		description = "A cooler running animation for your character",
		default = true,
	},
} :: { SettingInfo })

-- Valeur d'un réglage pour un joueur (attribut posé par le serveur, sinon la valeur par défaut).
function Settings.get(player: Player, id: string): boolean
	local value = player:GetAttribute(`Setting_{id}`)
	if typeof(value) == "boolean" then
		return value
	end
	for _, info in Settings.List do
		if info.id == id then
			return info.default
		end
	end
	return true
end

function Settings.exists(id: string): boolean
	for _, info in Settings.List do
		if info.id == id then
			return true
		end
	end
	return false
end

return table.freeze(Settings)
