-- TeleporterServerScript.lua (ServerScript în ServerScriptService)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Creeazã folderul pentru evenimente dacã nu existã
local teleporterEvents = ReplicatedStorage:FindFirstChild("TeleporterEvents")
if not teleporterEvents then
     teleporterEvents = Instance.new("Folder")
     teleporterEvents.Name = "TeleporterEvents"
     teleporterEvents.Parent = ReplicatedStorage
end

-- Creeazã evenimentele
local events = {
     "PlayerJoinedLift",
     "PlayerLeftLift", 
     "UpdateGUI",
     "LeaveButtonPressed",
     "ShowTeleportFrame",
     "HideTeleportFrame"
}

for _, eventName in pairs(events) do
     if not teleporterEvents:FindFirstChild(eventName) then
          local remoteEvent = Instance.new("RemoteEvent")
          remoteEvent.Name = eventName
          remoteEvent.Parent = teleporterEvents
     end
end

-- Importã TeleporterManager
local TeleporterManager = require(script.Parent.TeleporterManager)

-- Ini?ializeazã toate teleporter-ele la pornirea serverului
TeleporterManager.initializeAllTeleporters()

-- Gestioneazã evenimentul de pãrãsire a lift-ului
local leaveButtonPressed = teleporterEvents:WaitForChild("LeaveButtonPressed")
leaveButtonPressed.OnServerEvent:Connect(function(player, teleporterName)
     local workspace = game.Workspace
     local teleportersFolder = workspace:FindFirstChild("Teleporters")

     if teleportersFolder then
          local teleporter = teleportersFolder:FindFirstChild(teleporterName)
          if teleporter then
               TeleporterManager.removePlayerFromLift(teleporter, player)
          end
     end
end)

-- Gestioneazã deconectarea playerilor
Players.PlayerRemoving:Connect(function(player)
     -- Eliminã playerul din toate lift-urile în care ar putea fi
     local workspace = game.Workspace
     local teleportersFolder = workspace:FindFirstChild("Teleporters")

     if teleportersFolder then
          for _, teleporter in pairs(teleportersFolder:GetChildren()) do
               if teleporter:IsA("Model") then
                    local state = TeleporterManager.getTeleporterState(teleporter.Name)
                    if state then
                         for i, p in ipairs(state.playersInLift) do
                              if p == player then
                                   TeleporterManager.removePlayerFromLift(teleporter, player)
                                   break
                              end
                         end
                    end
               end
          end
     end
end)

print("Teleporter System initialized successfully!")