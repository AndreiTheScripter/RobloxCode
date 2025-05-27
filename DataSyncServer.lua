local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local DataStoreHandler = require(script.Parent:WaitForChild("DataStoreHandler"))
local InventoryManager = require(ReplicatedStorage:WaitForChild("InventoryManager"))
local LoadoutManager = require(ReplicatedStorage:WaitForChild("LoadoutManager"))

local SyncInventory = ReplicatedStorage.Events:WaitForChild("SyncInventory")
local SyncLoadout = ReplicatedStorage.Events:WaitForChild("SyncLoadout")

Players.PlayerAdded:Connect(function(player)
     local data = DataStoreHandler.LoadPlayerData(player.UserId)
     -- Init inventory
     local ownedTowers = {}
     for towerName, owned in pairs(data.OwnedTowers or {}) do
          if owned then
               table.insert(ownedTowers, towerName)
          end
     end
     InventoryManager.SetInventory(player.UserId, ownedTowers)
     LoadoutManager.PlayerLoadouts[player.UserId] = data.Loadout or {}

     SyncInventory:FireClient(player, InventoryManager.GetInventory(player.UserId))
     SyncLoadout:FireClient(player, LoadoutManager.PlayerLoadouts[player.UserId])
end)

Players.PlayerRemoving:Connect(function(player)
     local inv = InventoryManager.GetInventory(player.UserId)
     local loadout = LoadoutManager.PlayerLoadouts[player.UserId]
     DataStoreHandler.UpdatePlayerData(player.UserId, function(data)
          data.OwnedTowers = {}
          for _, towerName in ipairs(inv) do
               data.OwnedTowers[towerName] = true
          end
          data.Loadout = loadout
     end)
end)
