--!strict
-- Giant Mimic (carte blanche du 29/12, suite) : un coffre géant vivant tombe sur la place de la
-- ville, à :15 et à :45 de chaque heure (les événements de LuckyHour sont à :00 et :30). Tout le
-- serveur le tape au marteau, ensemble. Il saute d'un endroit à l'autre autour de la fontaine et
-- repousse ceux qui sont près quand il retombe (on l'évite en sautant).
-- S'il est battu avant la fin : des pièces pour tous ceux qui ont aidé, et parfois son bébé
-- (deux pets qu'on ne trouve nulle part ailleurs). Personne ne meurt.
--
-- Le serveur décide de tout (MimicSystem). Chaque joueur dessine le Mimic chez lui
-- (MimicController) à partir de l'horloge et des sauts écrits ici : rien à envoyer à chaque image.

local Workspace = game:GetService("Workspace")

local Mimic = {}

Mimic.NAME = "Giant Mimic"
Mimic.FOLDER = "GiantMimic" -- dossier dans Workspace, avec les attributs ci-dessous
Mimic.COLOR = Color3.fromRGB(176, 84, 232)

Mimic.PERIOD = 30 * 60
Mimic.OFFSET = 15 * 60 -- à :15 et :45
Mimic.WARNING = 60 -- annoncé une minute avant
Mimic.DURATION = 180 -- secondes pour le battre
Mimic.ENDING = 5 -- secondes entre sa défaite (ou sa fuite) et sa disparition

-- Points de vie : 45 coups tout seul, 30 de plus pour chaque autre joueur qui se bat vraiment
-- (au moment où il a donné ses 5 coups). On ne compte pas ceux qui ne viennent pas : même seul
-- dans un serveur plein, on peut le battre. Un marteau donne un coup toutes les 0,7 s.
Mimic.HP_FIRST = 45
Mimic.HP_MORE = 30
Mimic.MIN_HITS = 5 -- coups à donner pour avoir une récompense
Mimic.REACH = 14 -- distance (à plat) entre le joueur et son centre pour le toucher
Mimic.ANGRY = 0.35 -- sous cette part de vie, il saute plus souvent

-- Récompenses, en minutes de revenu (comme shared/Rewards).
Mimic.WIN_MINUTES = 8
Mimic.ESCAPE_MINUTES = 2
Mimic.BEST_BOOST = 15 -- minutes de Boost x2 pour celui qui a donné le plus de coups
-- Chance (sur 100) que son bébé suive le joueur.
Mimic.PETS = table.freeze({
	{ pet = "croqueroyal", chance = 2 },
	{ pet = "croquecoffre", chance = 12 },
})

-- Taille et mouvements.
Mimic.SCALE = 3.4 -- du dessin de shared/MimicModel
Mimic.RADIUS = 7
Mimic.HOP_TIME = 0.95
Mimic.HOP_HEIGHT = 15
Mimic.FALL_HEIGHT = 170 -- il tombe du ciel
Mimic.FALL_TIME = 1.3
Mimic.REST = 3.4 -- secondes entre deux sauts
Mimic.ANGRY_REST = 2.2 -- les mêmes, quand il est fâché
Mimic.WAVE = 17 -- on est repoussé jusqu'à cette distance quand il retombe
Mimic.GROUND = 0.83 -- hauteur du sol de la place (dalle "Place" de la ville)

-- Ses places autour de la fontaine, dans l'ordre : il saute toujours à la suivante ou à la
-- précédente (jamais par-dessus la fontaine, ni sur la boutique des traînées).
local FLOOR = Mimic.GROUND
Mimic.SPOTS = table.freeze({
	Vector3.new(-42, FLOOR, 4),
	Vector3.new(-29, FLOOR, 31),
	Vector3.new(0, FLOOR, 43),
	Vector3.new(29, FLOOR, 31),
	Vector3.new(42, FLOOR, 0),
	Vector3.new(29, FLOOR, -31),
	Vector3.new(0, FLOOR, -42),
})
Mimic.FIRST_SPOT = 3 -- entre la fontaine et la route des mondes

export type Hop = { from: Vector3, to: Vector3, at: number, time: number, height: number }

-- Heure d'arrivée du prochain Mimic (la même dans tous les serveurs).
function Mimic.nextLanding(at: number?): number
	local now = at or Workspace:GetServerTimeNow()
	return (math.floor((now - Mimic.OFFSET) / Mimic.PERIOD) + 1) * Mimic.PERIOD + Mimic.OFFSET
end

-- Un saut tient dans un seul attribut (texte) : il arrive entier chez les joueurs.
function Mimic.encodeHop(hop: Hop): string
	return string.format(
		"%.2f,%.2f,%.2f,%.2f,%.3f,%.3f,%.2f",
		hop.from.X,
		hop.from.Z,
		hop.to.X,
		hop.to.Z,
		hop.at,
		hop.time,
		hop.height
	)
end

function Mimic.decodeHop(text: any): Hop?
	if typeof(text) ~= "string" then
		return nil
	end
	local n: { number } = {}
	for _, word in string.split(text, ",") do
		table.insert(n, tonumber(word) or 0)
	end
	if #n ~= 7 then
		return nil
	end
	return {
		from = Vector3.new(n[1], Mimic.GROUND, n[2]),
		to = Vector3.new(n[3], Mimic.GROUND, n[4]),
		at = n[5],
		time = n[6],
		height = n[7],
	}
end

-- Avancée d'un saut : 0 au départ, 1 à l'arrivée.
function Mimic.progress(hop: Hop, now: number): number
	return math.clamp((now - hop.at) / hop.time, 0, 1)
end

-- Où est le bas du Mimic à cet instant.
function Mimic.position(hop: Hop, now: number): Vector3
	local u = Mimic.progress(hop, now)
	if hop.height >= Mimic.FALL_HEIGHT then
		-- L'arrivée : il tombe tout droit, de plus en plus vite.
		return hop.to + Vector3.new(0, hop.height * (1 - u * u), 0)
	end
	return hop.from:Lerp(hop.to, u) + Vector3.new(0, hop.height * 4 * u * (1 - u), 0)
end

return table.freeze(Mimic)
