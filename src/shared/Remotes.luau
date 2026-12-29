--!strict
-- Les "remotes" sont les canaux de communication entre le client et le serveur.
-- Le serveur les crée, le client les attend. Tous les fichiers utilisent ce module
-- pour être sûrs d'avoir les mêmes noms.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"
local isServer = RunService:IsServer()

local folder: Instance
if isServer then
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
else
	folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
end

local function event(name: string): RemoteEvent
	if isServer then
		local remote = folder:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		return remote :: RemoteEvent
	end
	return folder:WaitForChild(name) :: RemoteEvent
end

return {
	-- Client -> serveur
	SetEquipped = event("SetEquipped"), -- (uid, équiper ?)
	SellPet = event("SellPet"), -- (uid)
	EquipBest = event("EquipBest"), -- () équiper ses meilleurs pets
	SellRarity = event("SellRarity"), -- (rareté) vendre d'un coup ses pets rangés de cette rareté
	FusePet = event("FusePet"), -- (petId, niveau) fusionner 10 pets identiques
	Rebirth = event("Rebirth"), -- () faire un Rebirth (shared/Rebirths)
	BuyUpgrade = event("BuyUpgrade"), -- (upgradeId)
	RequestSync = event("RequestSync"), -- () "renvoie-moi mon état"
	RequestPurchase = event("RequestPurchase"), -- ("pass" | "product", clé) acheter en Robux
	SkinAction = event("SkinAction"), -- ("buy" | "equip", skinId) skins de maison
	TrailAction = event("TrailAction"), -- ("buy" | "equip" | "remove", trailId) traînées
	SetAutoHatch = event("SetAutoHatch"), -- (eggId ou nil) éclosion automatique
	Spin = event("Spin"), -- () utiliser un tour de la roue Robux
	AdminCommand = event("AdminCommand"), -- (commande) depuis la fenêtre admin, ex. "!coins me 1000"
	DecoAction = event("DecoAction"), -- ("place", decoId) ou ("remove", numéro de place)
	ClaimDaily = event("ClaimDaily"), -- () prendre le cadeau du jour
	ClaimGift = event("ClaimGift"), -- (numéro) ouvrir un cadeau de temps de jeu
	RedeemCode = event("RedeemCode"), -- (code) utiliser un code
	SetSetting = event("SetSetting"), -- (id, valeur) changer un réglage
	ClaimQuest = event("ClaimQuest"), -- (numéro) prendre la récompense d'une quête finie
	ClaimPassTier = event("ClaimPassTier"), -- (palier, premium) récompense du battle pass
	ClaimIndexReward = event("ClaimIndexReward"), -- (numéro) récompense d'un palier de l'Index
	TitleAction = event("TitleAction"), -- ("buy" ou "equip", id du titre)
	TempleRitual = event("TempleRitual"), -- ({ uid des pets Soulbound }) Temple de Midas
	-- Serveur -> client
	StateUpdated = event("StateUpdated"), -- (ClientState)
	LevelUp = event("LevelUp"), -- (niveau) le joueur vient de monter de niveau
	Notify = event("Notify"), -- (message)
	Reborn = event("Reborn"), -- (joueur, nombre) un joueur du serveur vient de faire un Rebirth
	Offer = event("Offer"), -- ("coins", pièces qui manquent) proposer une offre (OfferController)
	RewardGiven = event("RewardGiven"), -- (Reward)
	Knockback = event("Knockback"), -- (vitesse Vector3) le joueur a été frappé
	Announce = event("Announce"), -- (message, couleur) annonce pour tout le serveur
	SpinResult = event("SpinResult"), -- (case de la roue, texte du gain, pet ou nil)
}
