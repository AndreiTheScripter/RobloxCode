local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local DataStore = DataStoreService:GetDataStore("TowerDefensePlayerData")

local DataStoreHandler = {}
DataStoreHandler.__index = DataStoreHandler

-- Default player data
local DEFAULT_DATA = {
     Cash = 0,
     Crystals = 0,
     DailyLoginDay = 0,
     LastLoginDate = "1970-01-01",
     TotalPlaytime = 0,
     DailyPlaytime = 0,
     LastPlayDate = "1970-01-01",
     LastClaimTimestamp = 0,

     -- Date noi pentru inventory ?i loadout
     OwnedTowers = {},       -- ex: { ["Alex"] = true, ["Blaze"] = true }
     Loadout = {},           -- ex: { [1] = "Alex", [2] = "Blaze", [3] = nil }
     BuyButtonStates = {},   -- ex: { ["Alex"] = "OWNED", ["Blaze"] = "BUY" }
}

-- Cache pentru datele jucãtorilor în memorie
local playerDataCache = {}
local lastSaveTimes = {}
local SAVE_INTERVAL = 30 -- secunde
local MAX_SAVE_ATTEMPTS = 3
local SAVE_DELAY = 1 -- secunde

-- Helper function pentru data în format yyyy-mm-dd UTC
local function getDateString()
     local now = os.time()
     local utcDate = os.date("!*t", now)
     return string.format("%04d-%02d-%02d", utcDate.year, utcDate.month, utcDate.day)
end

function DataStoreHandler.LoadPlayerData(userId)
     if playerDataCache[userId] then
          return playerDataCache[userId]
     end

     local success, data = pcall(function()
          return DataStore:GetAsync("Player_"..userId)
     end)

     if success and data then
          -- Completeazã câmpurile lipsã cu valorile default
          for k,v in pairs(DEFAULT_DATA) do
               if data[k] == nil then
                    data[k] = v
               end
          end
          playerDataCache[userId] = data
          lastSaveTimes[userId] = os.time()
          return data
     else
          local defaultData = table.clone(DEFAULT_DATA)
          playerDataCache[userId] = defaultData
          lastSaveTimes[userId] = os.time()
          return defaultData
     end
end

function DataStoreHandler.SavePlayerData(userId, data, forceImmediate)
     if not data then return end

     playerDataCache[userId] = data

     local currentTime = os.time()
     local lastSave = lastSaveTimes[userId] or 0

     if not forceImmediate and (currentTime - lastSave) < SAVE_INTERVAL then
          return
     end

     local saveData = {
          Cash = math.max(0, math.floor(data.Cash or 0)),
          Crystals = math.max(0, math.floor(data.Crystals or 0)),
          DailyLoginDay = math.clamp(data.DailyLoginDay or 0, 0, 7),
          LastLoginDate = tostring(data.LastLoginDate or "1970-01-01"),
          TotalPlaytime = math.max(0, math.floor(data.TotalPlaytime or 0)),
          DailyPlaytime = math.max(0, math.floor(data.DailyPlaytime or 0)),
          LastPlayDate = tostring(data.LastPlayDate or "1970-01-01"),
          LastClaimTimestamp = math.max(0, math.floor(data.LastClaimTimestamp or 0)),

          -- Salvãm ?i datele noi
          OwnedTowers = data.OwnedTowers or {},
          Loadout = data.Loadout or {},
          BuyButtonStates = data.BuyButtonStates or {},
     }

     local attempts = 0
     local success = false

     while attempts < MAX_SAVE_ATTEMPTS and not success do
          attempts = attempts + 1

          if attempts > 1 then
               wait(SAVE_DELAY * attempts)
          end

          success = pcall(function()
               DataStore:SetAsync("Player_"..userId, saveData)
          end)

          if success then
               lastSaveTimes[userId] = currentTime
          elseif attempts == MAX_SAVE_ATTEMPTS then
               warn("Failed to save data for userId "..userId.." after "..MAX_SAVE_ATTEMPTS.." attempts")
          end
     end
end

function DataStoreHandler.GetPlayerData(userId)
     return playerDataCache[userId]
end

function DataStoreHandler.UpdatePlayerData(userId, updateFunction)
     local data = playerDataCache[userId]
     if data then
          updateFunction(data)
          DataStoreHandler.SavePlayerData(userId, data, false)
     end
end

function DataStoreHandler.SaveAllPlayers()
     for userId, data in pairs(playerDataCache) do
          spawn(function()
               DataStoreHandler.SavePlayerData(userId, data, true)
          end)
     end
end

function DataStoreHandler.PlayerLeaving(userId)
     local data = playerDataCache[userId]
     if data then
          DataStoreHandler.SavePlayerData(userId, data, true)
          spawn(function()
               wait(2)
               playerDataCache[userId] = nil
               lastSaveTimes[userId] = nil
          end)
     end
end

-- Auto-save periodic
spawn(function()
     while true do
          wait(SAVE_INTERVAL)
          for userId, data in pairs(playerDataCache) do
               local player = Players:GetPlayerByUserId(userId)
               if player then
                    DataStoreHandler.SavePlayerData(userId, data, false)
                    wait(0.1)
               end
          end
     end
end)

-- Salvare la închidere server
game:BindToClose(function()
     print("Server shutting down, saving all player data...")
     local saveCount = 0
     for userId, data in pairs(playerDataCache) do
          spawn(function()
               DataStoreHandler.SavePlayerData(userId, data, true)
               saveCount = saveCount + 1
          end)
          wait(0.1)
     end

     local startTime = tick()
     while saveCount < #playerDataCache and (tick() - startTime) < 25 do
          wait(0.1)
     end

     print("Saved data for "..saveCount.." players")
end)

return DataStoreHandler
