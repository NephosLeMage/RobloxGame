--!strict
-- Réglages du jeu partagés entre le serveur et les joueurs.
-- Attention : ce fichier est visible par les joueurs, n'y mets rien de secret.
-- Les chiffres d'équilibrage (coffres, créatures) sont dans GameData.luau.

return table.freeze({
	GAME_NAME = "Steal a Chest",
	WELCOME_MESSAGE = "Find chests, crack their codes, collect pets!",
})
