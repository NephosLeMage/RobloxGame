--!strict
-- Applique le recul quand on se fait frapper (le serveur décide, mais c'est le client
-- qui contrôle son personnage, donc c'est lui qui le pousse).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local CombatController = {}

function CombatController.start()
	Remotes.Knockback.OnClientEvent:Connect(function(velocity: any)
		if typeof(velocity) ~= "Vector3" or velocity.Magnitude > 200 then
			return
		end
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			root.AssemblyLinearVelocity = velocity
		end
	end)
end

return CombatController
