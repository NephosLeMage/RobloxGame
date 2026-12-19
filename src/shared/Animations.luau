--!strict
-- Animations du personnage (liste de Nephos du 15/12 : animation de course « Best Run »).
--
-- Tant qu'un numéro vaut 0, Roblox garde son animation normale.
--
-- IMPORTANT : Roblox ne joue une animation que si elle appartient au propriétaire du jeu
-- (ici le groupe « La Team du Jour Férié »). Pour utiliser l'animation du modèle gratuit :
--   1. Dans Studio, insère le modèle « Best Run » depuis la Toolbox (sans lancer ses scripts).
--   2. Ouvre l'Animation Editor (onglet Avatar), choisis un personnage R15, puis
--      « ... » > Import > From Roblox (ou depuis le KeyframeSequence du modèle).
--   3. « ... » > Publish to Roblox, en choisissant le groupe comme propriétaire.
--   4. Copie le numéro de l'animation ici, dans RUN (et WALK si le modèle en a une).
-- Le réglage « Best Run animation » permet à chaque joueur de la couper.

return table.freeze({
	RUN = 0, -- animation de course
	WALK = 0, -- animation de marche (facultative)
} :: { [string]: number })
