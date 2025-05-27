local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local TowerDefinitions = require(ReplicatedStorage:WaitForChild("TowerDefinitions"))
local BuyTowerRequest = ReplicatedStorage:WaitForChild('Events'):WaitForChild("BuyTowerRequest")
local BuyTowerResponse = ReplicatedStorage:WaitForChild('Events'):WaitForChild("BuyTowerResponse")
local SyncInventory = ReplicatedStorage.Events:WaitForChild("SyncInventory")

local LoadoutManager = require(ReplicatedStorage:WaitForChild('LoadoutManager'))

local DataStoreHandler = require(script.Parent:WaitForChild("DataStoreHandler"))
local InventoryManager = require(ReplicatedStorage:WaitForChild('InventoryManager'))

-- Simplu inventar local per player (userId -> {towerName})
local playerInventories = {}

local function InitInventory(player)
     if not playerInventories[player.UserId] then
          playerInventories[player.UserId] = {"Alex", "James", "Kassie"} -- tower-urile de start
     end
end

local function HasTower(player, towerName)
     local inv = playerInventories[player.UserId]
     if not inv then return false end
     for _, t in ipairs(inv) do
          if t == towerName then
               return true
          end
     end
     return false
end

local function AddTower(player, towerName)
     if not playerInventories[player.UserId] then
          InitInventory(player)
     end
     table.insert(playerInventories[player.UserId], towerName)
end

Players.PlayerAdded:Connect(function(player)
     -- Încarcã datele din DataStore
     local data = DataStoreHandler.LoadPlayerData(player.UserId)
     -- Seteazã inventarul local cu ce e în DataStore
     playerInventories[player.UserId] = {}
     for towerName, owned in pairs(data.OwnedTowers or {}) do
          if owned then
               table.insert(playerInventories[player.UserId], towerName)
          end
     end
     InitInventory(player)
     playerInventories[player.UserId] = {}
     SyncInventory:FireClient(player, playerInventories[player.UserId])
end)

Players.PlayerRemoving:Connect(function(player)
     -- Salvãm inventarul ?i loadout-ul la plecare
     local inventory = playerInventories[player.UserId] or {}
     DataStoreHandler.UpdatePlayerData(player.UserId, function(data)
          -- Salveazã inventarul ca tabel de tower-uri (pentru compatibilitate cu vechiul cod)
          data.OwnedTowers = data.OwnedTowers or {}
          for _, towerName in ipairs(inventory) do
               data.OwnedTowers[towerName] = true
          end
          -- Dacã ai ?i loadout local, salveazã-l aici!
     end)
end)


-- Exemplu simplu pentru cash (în realitate trebuie sã folose?ti leaderstats sau alt sistem)
local function GetPlayerCash(player)
     local leaderstats = player:FindFirstChild("leaderstats")
     if leaderstats then
          local cash = leaderstats:FindFirstChild("Cash")
          if cash then
               return cash.Value
          end
     end
     return 0
end

local function SetPlayerCash(player, amount)
     local leaderstats = player:FindFirstChild("leaderstats")
     if leaderstats then
          local cash = leaderstats:FindFirstChild("Cash")
          if cash then
               cash.Value = amount
          end
     end
end


BuyTowerRequest.OnServerEvent:Connect(function(player, towerName)
     
     -- Validãm tower-ul
     local towerData = TowerDefinitions[towerName]
     if not towerData then
          BuyTowerResponse:FireClient(player, false, "Invalid tower", towerName)
          return
     end

     InitInventory(player)

     -- Verificãm dacã jucãtorul are deja tower-ul
     if HasTower(player, towerName) then
          BuyTowerResponse:FireClient(player, false, "Already owned", towerName)
          return
     end

     -- Verificãm dacã are destui bani
     local cash = GetPlayerCash(player)
     if cash < towerData.Price then
          BuyTowerResponse:FireClient(player, false, "Not enough cash", towerName)
          return
     end

     -- Scãdem banii
     SetPlayerCash(player, cash - towerData.Price)

     -- Adãugãm tower-ul în inventar
     AddTower(player, towerName)
     InventoryManager.AddTower(player.UserId, towerName)
     DataStoreHandler.UpdatePlayerData(player.UserId, function(data)
          data.OwnedTowers[towerName] = true
          data.Loadout = LoadoutManager.PlayerLoadouts[player.UserId]
          data.BuyButtonStates[towerName] = "OWNED"
     end)
     SyncInventory:FireClient(player, InventoryManager.GetInventory(player.UserId))

     -- Trimitem confirmarea
     BuyTowerResponse:FireClient(player, true, "Purchase successful", towerName)
end)
