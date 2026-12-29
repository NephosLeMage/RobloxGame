--!strict
-- Les codes du bouton « Codes » (liste de Nephos du 15/12). Côté serveur seulement : les
-- joueurs ne peuvent pas les lire en fouillant le jeu.
--
-- Pour ajouter un code : une ligne de plus, en MAJUSCULES (le joueur peut taper en minuscules).
-- Chaque joueur ne peut utiliser un code qu'une fois. expires = date de fin (os.time), ou nil.
-- Les récompenses marchent comme dans shared/Rewards.luau (coins = minutes de revenu).

export type CodeInfo = {
	kind: string,
	amount: number,
	pet: string?,
	expires: number?,
}

return table.freeze({
	RELEASE = { kind = "coins", amount = 30 },
	CASINO = { kind = "deco", amount = 1 },
	LUCKY = { kind = "boost", amount = 20 },
	JOURFERIE = { kind = "coins", amount = 60 },
	-- Nouvel An (29/12) : jusqu'au 15 janvier 2027, minuit (UTC). Le jeu le montre aux joueurs
	-- pendant la fête (client/Controllers/PartyController).
	NEWYEAR2027 = { kind = "boost", amount = 60, expires = 1799971200 },
} :: { [string]: CodeInfo })
