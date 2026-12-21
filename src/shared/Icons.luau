--!strict
-- Les icônes de l'interface (demande de Nephos du 15/12 : plus aucun emoji, que des images).
-- Tant qu'une icône vaut 0, l'interface affiche une pastille ronde colorée avec l'initiale.
--
-- Images du pack gratuit « Simulator Icon Pack » de DevJoob (Creator Store, asset
-- 99176447965360, aucun script), relevées dans Studio le 15/12. La liste complète est dans
-- le Library du projet (icons/devjoob-pack.txt). Ces images ont été mises en ligne par
-- plusieurs comptes Roblox : si l'une d'elles ne s'affiche pas ou pose problème, remets son
-- numéro à 0.

return table.freeze({
	-- Menus
	pets = 16697439085,
	upgrades = 17368045028,
	shop = 17368217589,
	casino = 15403047368, -- trois étoiles
	base = 15403180857, -- maison
	wheel = 17368197534,
	calendar = 15402969720, -- cadeaux (Daily)
	codes = 17368032566,
	gift = 15402967660,
	rewards = 17368068524,
	gear = 17368089841, -- réglages
	admin = 17368138746, -- badge vérifié
	quests = 17368118782,
	inventory = 15402958715,
	more = 75590499344429,
	zone = 17368164592, -- portail
	-- Monnaies et objets
	coins = 17368060122,
	coinBag = 15402852027,
	coinStack = 15402844695,
	income = 15402858705, -- billet
	cart = 15403066964,
	chest = 15402855334,
	gem = 17368064384,
	ticket = 17368125421, -- Game Pass
	key = 17368155868,
	fire = 15403144723,
	egg = 17368104272,
	boost = 15403263527, -- potion violette
	luck = 17368084270, -- trèfle vert
	superLuck = 17368085981,
	ultraLuck = 17368085294,
	deco = 17368490346, -- pinceau (décorations)
	-- Bras musclé (force). Le pack n'a pas de marteau ; l'icône « Kills » essayée le 20/12 est
	-- une tête de mort, pire.
	hammer = 15403007921,
	speed = 17368052918,
	offline = 15937828418, -- sablier
	slots = 17368183719, -- « Expand » (20/12 : la patte servait déjà au bouton Pets)
	-- Signes
	crown = 16912465495,
	vip = 16912465495,
	star = 17368097932,
	trophy = 12129301834,
	lock = 17368080973,
	unlock = 17368081924,
	accept = 17368190066,
	deny = 17368208554,
	warning = 83899021818887,
	exclaim = 15402956142,
	upgradeGold = 89938583631693,
	-- Pas d'image
	levyFace = 0, -- image du pet Levy (mise sur la face avant du cube)
} :: { [string]: number })
