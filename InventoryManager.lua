local InventoryManager = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TowersFolder = ReplicatedStorage:WaitForChild("Towers")

local playerInventories = {}

function InventoryManager.InitPlayerInventory(userId)
     if not playerInventories[userId] then
          playerInventories[userId] = {}
     end
end

local function IsValidTower(towerName)
     return TowersFolder:FindFirstChild(towerName) ~= nil
end

function InventoryManager.AddTower(userId, towerName)
     if not IsValidTower(towerName) then
          warn("Invalid tower name: "..tostring(towerName))
          return false, "Invalid tower"
     end

     InventoryManager.InitPlayerInventory(userId)

     local inventory = playerInventories[userId]

     for _, tName in ipairs(inventory) do
          if tName == towerName then
               return false, "Tower already owned"
          end
     end

     table.insert(inventory, towerName)
     return true
end

function InventoryManager.HasTower(userId, towerName)
     InventoryManager.InitPlayerInventory(userId)
     local inventory = playerInventories[userId]

     for _, tName in ipairs(inventory) do
          if tName == towerName then
               return true
          end
     end
     return false
end

function InventoryManager.GetInventory(userId)
     InventoryManager.InitPlayerInventory(userId)
     local copy = {}
     for _, tName in ipairs(playerInventories[userId]) do
          table.insert(copy, tName)
     end
     return copy
end

function InventoryManager.SetInventory(userId, towerList)
     if type(towerList) ~= "table" then
          warn("SetInventory expects a table")
          return
     end
     playerInventories[userId] = {}

     for _, towerName in ipairs(towerList) do
          if IsValidTower(towerName) then
               table.insert(playerInventories[userId], towerName)
          else
               warn("Invalid tower in SetInventory: "..tostring(towerName))
          end
     end
end

return InventoryManager
