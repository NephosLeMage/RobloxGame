--!strict
-- Les achats en Robux. Les IDs viennent du Creator Dashboard (create.roblox.com) :
-- crée le Game Pass, copie son numéro, et remplace le 0 ici.
-- Tant que l'ID vaut 0, le monde VIP est ouvert à tout le monde DANS STUDIO (pour tester),
-- et fermé dans le vrai jeu.

return table.freeze({
	GamePasses = table.freeze({
		vipWorld = table.freeze({
			id = 0, -- À REMPLACER par l'ID du Game Pass "Monde VIP"
			name = "Monde VIP",
			price = 299, -- prix conseillé en Robux (se règle sur le Creator Dashboard)
		}),
	}),
})
