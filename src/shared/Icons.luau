--!strict
-- Les icônes de l'interface. Tant qu'une icône vaut 0, l'interface affiche un emoji à la place.
--
-- Depuis le 15/12 : images du pack gratuit « Simulator Icon Pack » de DevJoob (Creator Store,
-- asset 99176447965360, aucun script), relevées dans Studio. Ces images ont été mises en ligne
-- par plusieurs comptes Roblox : si l'une d'elles pose problème, remets son numéro à 0 et
-- l'emoji revient tout seul.
--
-- Autre possibilité : nos icônes de game-icons.net (licence CC BY 3.0, auteurs Lorc et
-- Delapouite) dans assets/icons/. Studio > View > Asset Manager > Bulk Import, puis clic droit
-- sur chaque image > Copy Asset ID, et colle le numéro ici.

return table.freeze({
	base = 0,
	boost = 15403263527, -- potion violette
	calendar = 17368188494,
	cart = 15403066964,
	chest = 15402855334,
	coins = 17368060122,
	crown = 16912465495,
	egg = 17368104272,
	gear = 17368089841,
	gem = 17368064384,
	gift = 15402967660,
	levyFace = 0, -- image du pet Levy (mise sur la face avant du cube)
	lock = 17368080973,
	luck = 17368084270, -- trèfle vert
	offline = 15937828418, -- sablier
	pets = 16697439085, -- patte
	shop = 17368217589,
	slots = 16697439085,
	star = 17368097932,
	trophy = 12129301834,
	upgrades = 17368045028, -- double flèche verte
	vip = 16912465495, -- couronne
	wheel = 17368197534,
	zone = 0,
} :: { [string]: number })
