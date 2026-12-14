--!strict
-- Types partagés entre le serveur et le client.

-- Un pet possédé par un joueur.
-- uid : numéro unique dans l'inventaire du joueur (deux Gloupi ont des uid différents).
-- id : quel pet c'est (clé dans GameData.Pets).
export type OwnedPet = {
	uid: number,
	id: string,
	equipped: boolean,
}

-- Le coffre en train d'être craqué à la base. finishAt est une heure os.time(),
-- donc le craquage continue même quand le joueur est déconnecté.
export type Cracking = {
	chest: string,
	finishAt: number,
}

-- Tout ce qu'on sauvegarde pour un joueur.
export type PlayerData = {
	version: number,
	coins: number,
	totalEarned: number,
	nextUid: number,
	pets: { OwnedPet },
	upgrades: { [string]: number }, -- id de l'amélioration -> niveau
	cracking: Cracking?,
	worlds: { [string]: boolean }, -- mondes débloqués (id -> true)
}

-- Ce que le client reçoit pour afficher son inventaire et ses améliorations.
export type ClientState = {
	pets: { OwnedPet },
	upgrades: { [string]: number },
	maxEquipped: number,
	worlds: { [string]: boolean },
}

-- Récompense d'un coffre ou d'un œuf, pour l'animation côté client.
export type Reward = {
	chest: string?,
	egg: string?,
	coins: number?,
	pet: string?,
}

return nil
