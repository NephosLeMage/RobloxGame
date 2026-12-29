--!strict
-- Types partagés entre le serveur et le client.

-- Un pet possédé par un joueur.
-- uid : numéro unique dans l'inventaire du joueur (deux Gloupi ont des uid différents).
-- id : quel pet c'est (clé dans GameData.Pets).
export type OwnedPet = {
	uid: number,
	id: string,
	equipped: boolean,
	tier: number?, -- 0/nil = normal, 1 Golden, 2 Shiny, 3 God-like, 4 Best Friend, 5 Soulbound (fusion de 10), 6 Midas Cursed (Temple)
}

-- Le coffre en train d'être craqué à la base. finishAt est une heure os.time(),
-- donc le craquage continue même quand le joueur est déconnecté.
export type Cracking = {
	chest: string,
	finishAt: number,
	size: number?, -- taille du coffre (GameData.ChestSizes), nil = normale
}

-- Tout ce qu'on sauvegarde pour un joueur.
-- Une quête en cours : son id (shared/Quests.luau), où on en est et l'objectif.
export type QuestState = {
	id: string,
	progress: number,
	goal: number,
}

export type PlayerData = {
	version: number,
	coins: number,
	totalEarned: number,
	nextUid: number,
	pets: { OwnedPet },
	upgrades: { [string]: number }, -- id de l'amélioration -> niveau
	benches: { [string]: Cracking }, -- coffres en train d'être craqués, par établi ("1" à "8")
	worlds: { [string]: boolean }, -- mondes débloqués (id -> true)
	boostUntil: number, -- heure os.time() de fin du boost x2 (0 = pas de boost)
	lastOnline: number, -- heure os.time() de la dernière sauvegarde (gains hors ligne)
	starterClaimed: boolean, -- starter pack déjà reçu
	pendingChests: number, -- coffres légendaires achetés, en attente sur l'établi
	receipts: { string }, -- derniers achats Robux traités (pour ne jamais donner 2 fois)
	grantedPasses: { string }, -- Game Pass donnés par un admin (commande !pass)
	skins: { string }, -- skins de maison achetés
	houseSkin: string, -- skin de maison porté
	trails: { string }, -- traînées achetées (shared/Trails)
	trail: string, -- traînée portée ("" = aucune)
	spins: number, -- tours de la roue Robux (Lucky Wheel) pas encore utilisés
	robuxSpent: number, -- Robux dépensés dans le jeu, dons compris (classement des donateurs)
	timePlayed: number, -- secondes de jeu en tout (classement du temps de jeu)
	decos: { [string]: number }, -- décorations possédées (id -> nombre d'exemplaires)
	placedDecos: { string }, -- décorations posées devant la maison, dans l'ordre des places
	dailyStreak: number, -- jours de suite où le cadeau quotidien a été pris
	lastDailyDay: number, -- jour (UTC, Rewards.dayNumber) du dernier cadeau quotidien
	codes: { string }, -- codes déjà utilisés
	settings: { [string]: boolean }, -- réglages (shared/Settings.luau)
	quests: { QuestState }, -- les 3 quêtes en cours (shared/Quests.luau)
	questsDone: number, -- quêtes finies en tout
	level: number, -- niveau du joueur (shared/Levels.luau), 1 au départ
	xp: number, -- XP dans le niveau en cours
	passSeason: number, -- saison du battle pass de passXp et passClaimed
	passXp: number, -- XP du battle pass dans cette saison
	passClaimed: { string }, -- récompenses du pass déjà prises ("f12", "p12")
	index: { [string]: boolean }, -- Index : pets déjà obtenus au moins une fois (shared/PetIndex)
	indexClaimed: { number }, -- paliers de l'Index déjà pris (numéros dans PetIndex.Milestones)
	titles: { string }, -- titres gagnés (en jouant ou avec un Game Pass, voir shared/Titles)
	title: string, -- titre porté au-dessus de la tête
	stats: { [string]: number }, -- compteurs pour les titres (coffres ouverts, œufs...)
	freeChests: { [string]: number }, -- coffres gratuits (shared/FreeChests) : dernière ouverture
	templeOpen: boolean, -- porte du Temple de Midas ouverte (un coffre Galaxy sacrifié)
	rebirths: number, -- Rebirths faits (shared/Rebirths)
}

-- Ce que le client reçoit pour afficher son inventaire et ses améliorations.
export type ClientState = {
	pets: { OwnedPet },
	upgrades: { [string]: number },
	maxEquipped: number,
	worlds: { [string]: boolean },
	pendingChests: number,
	skins: { string },
	houseSkin: string,
	trails: { string },
	trail: string,
	spins: number,
	robuxSpent: number,
	decos: { [string]: number },
	placedDecos: { string },
	dailyStreak: number,
	lastDailyDay: number,
	quests: { QuestState },
	questsDone: number,
	level: number,
	xp: number,
	passXp: number,
	passClaimed: { string },
	index: { [string]: boolean },
	indexClaimed: { number },
	titles: { string },
	title: string,
	stats: { [string]: number },
	totalEarned: number,
	templeOpen: boolean,
	rebirths: number,
}

-- Récompense d'un coffre ou d'un œuf, pour l'animation côté client.
export type Reward = {
	chest: string?,
	egg: string?,
	source: string?, -- nom à afficher (ex. "Petit œuf Robux")
	coins: number?,
	pet: string?,
	tier: number?, -- niveau de fusion du pet gagné (machine de fusion, Temple de Midas)
	pets: { string }?, -- plusieurs pets d'un coup (pass Triple Hatch)
	deco: string?, -- décoration trouvée dans le coffre
}

return nil
