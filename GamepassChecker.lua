-- ServerScriptService/GamepassChecker.lua
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GamepassId = 1234184105 -- pune id-ul real aici
local EventsFolder = ReplicatedStorage:WaitForChild("Events")
local GamepassInfoEvent = Instance.new("RemoteEvent")
GamepassInfoEvent.Name = "GamepassInfoEvent"
GamepassInfoEvent.Parent = EventsFolder

Players.PlayerAdded:Connect(function(player)
     local hasGamepass = false
     local success, err = pcall(function()
          hasGamepass = MarketplaceService:UserOwnsGamePassAsync(player.UserId, GamepassId)
     end)
     if not success then
          warn("Failed to check gamepass for player "..player.Name..": "..tostring(err))
     end

     GamepassInfoEvent:FireClient(player, hasGamepass)
end)
