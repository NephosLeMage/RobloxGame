--!strict
-- Point d'entrée du serveur.
-- Charge chaque module du dossier Systems, appelle init() sur tous,
-- puis start() sur tous. Pour ajouter un système, il suffit de créer
-- un nouveau fichier .luau dans src/server/Systems.

local Systems = script:WaitForChild("Systems")

local loaded: { [string]: any } = {}
for _, child in Systems:GetChildren() do
	if child:IsA("ModuleScript") then
		loaded[child.Name] = require(child) :: any
	end
end

for _, system in loaded do
	if typeof(system.init) == "function" then
		system.init()
	end
end

for _, system in loaded do
	if typeof(system.start) == "function" then
		task.spawn(system.start)
	end
end

print("[Serveur] démarré")
