--!strict
-- Point d'entrée côté joueur (client).
-- Même principe que le serveur, avec le dossier Controllers.

local Controllers = script:WaitForChild("Controllers")

local loaded: { [string]: any } = {}
for _, child in Controllers:GetChildren() do
	if child:IsA("ModuleScript") then
		loaded[child.Name] = require(child) :: any
	end
end

for _, controller in loaded do
	if typeof(controller.init) == "function" then
		controller.init()
	end
end

for _, controller in loaded do
	if typeof(controller.start) == "function" then
		task.spawn(controller.start)
	end
end

print("[Client] démarré")
