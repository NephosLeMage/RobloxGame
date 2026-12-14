--!strict
-- Les icônes de l'interface (images libres de droits de game-icons.net, licence CC BY 3.0,
-- auteurs Lorc et Delapouite ; les fichiers sont dans assets/icons/).
--
-- Pour les afficher dans le jeu, il faut d'abord les envoyer sur Roblox :
-- Studio > View > Asset Manager > Bulk Import > choisis les PNG de assets/icons/.
-- Puis clic droit sur chaque image > Copy Asset ID, et colle le numéro ici à la place du 0.
-- Tant qu'une icône vaut 0, l'interface affiche un emoji à la place.

return table.freeze({
	base = 0,
	boost = 0,
	chest = 0,
	coins = 0,
	crown = 0,
	egg = 0,
	gift = 0,
	levyFace = 0, -- image du pet Levy (mise sur la face avant du cube)
	offline = 0,
	pets = 0,
	shop = 0,
	slots = 0,
	upgrades = 0,
	vip = 0,
	zone = 0,
} :: { [string]: number })
