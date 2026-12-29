--!strict
-- Petit relais pour les quêtes : les systèmes du serveur disent « ce joueur a ouvert un
-- coffre », « a fait éclore 3 œufs »... et QuestSystem écoute. Comme ça, aucun système n'a
-- besoin de connaître QuestSystem (pas de require en boucle).

local QuestEvents = {}

local event = Instance.new("BindableEvent")

-- kind : "hatch", "chest", "fuse", "bonk", "upgrade", "sell", "deco", "world", "minute",
-- "rebirth", "hit" (joueur, ennemi ou Mimic tapé), "mimic" (Giant Mimic battu)...
function QuestEvents.fire(player: Player, kind: string, amount: number?)
	event:Fire(player, kind, amount or 1)
end

function QuestEvents.connect(callback: (Player, string, number) -> ())
	event.Event:Connect(callback)
end

return QuestEvents
