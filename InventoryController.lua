--INVENTORYCONTROLLER(localscript)

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyTowerResponse = ReplicatedStorage:WaitForChild('Events'):WaitForChild("BuyTowerResponse")
local SyncInventory = ReplicatedStorage.Events:WaitForChild("SyncInventory")
local GamepassInfoEvent = ReplicatedStorage.Events:WaitForChild("GamepassInfoEvent")

local TowerDefinitions = require(ReplicatedStorage:WaitForChild("TowerDefinitions"))
local LoadoutManager = require(ReplicatedStorage:WaitForChild("LoadoutManager"))

local TowersFolder = ReplicatedStorage:WaitForChild("Towers")

local player = game.Players.LocalPlayer
local playerUserId = player.UserId
local playerGUI = player.PlayerGui

local MainGUI = script.Parent:WaitForChild('MainGUI')

local InventoryButton = MainGUI.InventoryButton


local InventoryGUI = script.Parent:WaitForChild('InventoryGUI')
local InventoryMainFrame = InventoryGUI.MainFrame
local InventoryMainShowFrame =InventoryMainFrame.MainShowFrame
local MainShowFrameViewportFrame = InventoryMainShowFrame.ViewportFrame
local ShowInventoryScrollingFrame = InventoryMainShowFrame.ScrollingFrame

local CooldownLabel = ShowInventoryScrollingFrame.CooldownLabel
local RangeLabel = ShowInventoryScrollingFrame.RangeLabel
local AbilityLabel = ShowInventoryScrollingFrame.AbilityLabel
local maxTierlabel = ShowInventoryScrollingFrame.MaxTierLabel
local DamageLabel = ShowInventoryScrollingFrame.DamageLabel
local TowerDesc = ShowInventoryScrollingFrame.TowerDescLabel

local MainScrollingFrame = InventoryMainFrame.MainScrollingFrame
local InventoryTowerTemplate = MainScrollingFrame.TowerTemplate
local SelectTowerButton = InventoryTowerTemplate.SelectTower

local LoadoutFrame = InventoryGUI.LoadoutSlotFrame
local SlotsScrollingFrame = LoadoutFrame.ScrollingFrame

--===========--
local LoadoutSlotFrame = InventoryGUI:WaitForChild("LoadoutSlotFrame")
local LoadoutSlotScrollingFrame = LoadoutSlotFrame:WaitForChild("ScrollingFrame")
local SlotButtonTemplate = LoadoutSlotScrollingFrame:WaitForChild("SlotButton")

local TowerShopGUI = playerGUI:WaitForChild("TowerShopGUI")
local ShopMainFrame = TowerShopGUI:WaitForChild("MainFrame")

local LoadoutFrame = MainGUI:WaitForChild("LoadoutFrame")
local SelectedTowersFolder = LoadoutFrame:WaitForChild("SelectedTowers")
local Template = SelectedTowersFolder:WaitForChild("Template")

local hasGamepass = false
local selectedTowerName = nil

LoadoutSlotFrame.Visible = false

GamepassInfoEvent.OnClientEvent:Connect(function(hasPass)
     hasGamepass = hasPass
end)

local function InitializePlayerLoadout()
     local slotCount = LoadoutManager:GetSlotCount(hasGamepass)
     local loadout = LoadoutManager.PlayerLoadouts[playerUserId]

     -- ?terge template-urile vechi (excluzând originalul)
     for _, child in pairs(SelectedTowersFolder:GetChildren()) do
          if child.Name ~= "Template" then
               child:Destroy()
          end
     end

     local startX = 0.033
     local startY = 0.07
     local stepX = 0.205

     for i = 1, slotCount do
          local clone = Template:Clone()
          clone.Name = "Slot"..i
          clone.Visible = true
          clone.Parent = SelectedTowersFolder
          clone.Position = UDim2.new(startX + (i - 1) * stepX, 0, startY, 0)
          clone.Size = UDim2.new(0, 85, 0, 85)

          local towerNameOnSlot = loadout and loadout[i]
          local towerNameLabel = clone:FindFirstChild("TowerName")
          if towerNameLabel then
               towerNameLabel.Text = towerNameOnSlot or "Empty"
          end

          local viewportFrame = clone:FindFirstChild("ViewportFrame")
          if viewportFrame then
               viewportFrame:ClearAllChildren()
               if towerNameOnSlot then
                    local towerModel = TowersFolder:FindFirstChild(towerNameOnSlot)
                    if towerModel then
                         local cloneModel = towerModel:Clone()
                         cloneModel.Parent = viewportFrame
                         local camera = Instance.new("Camera")
                         camera.Parent = viewportFrame
                         viewportFrame.CurrentCamera = camera
                         local modelCFrame, modelSize = cloneModel:GetBoundingBox()
                         local distance = math.max(modelSize.X, modelSize.Y, modelSize.Z) * 1.2
                         local cameraPosition = modelCFrame.Position + Vector3.new(0, distance * 0.5, distance * 0.8)
                         camera.CFrame = CFrame.new(cameraPosition, modelCFrame.Position)
                    end
               end
          end
     end
end

local function PopulateLoadoutSlots()
     for _, child in pairs(LoadoutSlotScrollingFrame:GetChildren()) do
          if child:IsA("TextButton") then
               child:Destroy()
          end
     end

     local slotCount = LoadoutManager:GetSlotCount(hasGamepass)
     -- Ini?ializeazã dacã nu existã deja (de siguran?ã)
     if not LoadoutManager.PlayerLoadouts[playerUserId] then
          LoadoutManager:InitializeLoadout(playerUserId, slotCount)
     end

     for i = 1, slotCount do
          local clone = SlotButtonTemplate:Clone()
          clone.Name = "Slot"..i
          clone.Text = "Slot "..i
          clone.Visible = true
          clone.Parent = LoadoutSlotScrollingFrame

          clone.MouseButton1Click:Connect(function()
               if not selectedTowerName then
                    warn("No tower selected")
                    return
               end

               local loadout = LoadoutManager.PlayerLoadouts[playerUserId]
               if LoadoutManager:IsTowerAlreadyPlaced(loadout, selectedTowerName) then
                    warn("Tower already placed in another slot!")
                    return
               end

               local success = LoadoutManager:SetTowerOnSlot(playerUserId, i, selectedTowerName)
               if success then
                    InitializePlayerLoadout() -- actualizeazã UI-ul loadout-ului
                    LoadoutSlotFrame.Visible = false
                    ShopMainFrame.Visible = true
                    selectedTowerName = nil
               else
                    warn("Failed to place tower on slot")
               end
          end)
     end
end




local openSize = InventoryMainFrame.Size
local openPosition = InventoryMainFrame.Position

local closedSize = UDim2.new(0, 0, 0, 0)
local closedPosition = UDim2.new(0.5, 0, 0.5, 0)

InventoryMainFrame.Size = closedSize
InventoryMainFrame.Position = closedPosition
InventoryMainFrame.Visible = false

local frameTweenInfo = TweenInfo.new(
     0.5,
     Enum.EasingStyle.Quad,
     Enum.EasingDirection.Out
)

local openTween = TweenService:Create(InventoryMainFrame, frameTweenInfo, {
     Size = openSize,
     Position = openPosition
})

local closeTween = TweenService:Create(InventoryMainFrame, frameTweenInfo, {
     Size = closedSize,
     Position = closedPosition
})

local debounce = false
local isOpen = false

InventoryButton.MouseButton1Click:Connect(function()
     if debounce then return end
     debounce = true

     if isOpen then
          closeTween:Play()
          closeTween.Completed:Wait()
          InventoryMainFrame.Visible = false
          isOpen = false
     else
          InventoryMainFrame.Visible = true
          openTween:Play()
          openTween.Completed:Wait()
          isOpen = true
     end

     debounce = false
end)


local originalSize = InventoryButton.Size
local originalPosition = InventoryButton.Position
local increaseAmount = UDim2.new(0, 25, 0, 25)

local hoverSize = originalSize + increaseAmount
local hoverPosition = originalPosition - UDim2.new(0, increaseAmount.X.Offset / 2, 0, increaseAmount.Y.Offset / 2)

local hoverTweenInfo = TweenInfo.new(
     0.25,
     Enum.EasingStyle.Back,
     Enum.EasingDirection.Out
)

local hoverTween = TweenService:Create(InventoryButton, hoverTweenInfo, {Size = hoverSize, Position = hoverPosition})
local unhoverTween = TweenService:Create(InventoryButton, hoverTweenInfo, {Size = originalSize, Position = originalPosition})

InventoryButton.MouseEnter:Connect(function()
     hoverTween:Play()
end)

InventoryButton.MouseLeave:Connect(function()
     unhoverTween:Play()
end)

local playerInventory = {}

-- Modificare importantã: inventarul începe gol
-- playerInventory = {"Alex", "James", "Kassie"} -- ?terge sau comenteazã aceastã linie

local function HideAllMainShowChildren()

     for _, child in ipairs(InventoryMainShowFrame:GetChildren()) do
          if child:IsA("UIStroke") or child:IsA("UICorner") then
               -- pãstrãm vizibile
          else
               child.Visible = false
          end
     end
end


local function AddUIEffectsToViewport(viewportFrame)
     if not viewportFrame:FindFirstChildOfClass("UIStroke") then
          local stroke = Instance.new("UIStroke")
          stroke.Thickness = 4.5
          stroke.Color = Color3.new(0, 0, 0) -- alb
          stroke.Parent = viewportFrame
     end

     if not viewportFrame:FindFirstChildOfClass("UICorner") then
          local corner = Instance.new("UICorner")
          corner.CornerRadius = UDim.new(0, 8) -- 8 pixeli col? rotunjit
          corner.Parent = viewportFrame
     end
end


-- Emojis pentru label-uri
local emojis = {
     Range = "??",
     Damage = "??",
     Cooldown = "?",
     MaxTier = "??",
     Ability = "?",
     Desc = "??"
}

-- Func?ie pentru actualizarea textelor din ScrollingFrame conform towerului selectat
local function UpdateMainShowFrameTexts(towerName)
     local data = TowerDefinitions[towerName]
     if not data then
          warn("Tower data not found for: "..towerName)
          return
     end

     -- Facem vizibile ScrollingFrame ?i ViewportFrame
     ShowInventoryScrollingFrame.Visible = true
     MainShowFrameViewportFrame.Visible = true

     RangeLabel.Text = string.format("%s Range: %d", emojis.Range, data.Range or 0)
     DamageLabel.Text = string.format("%s Damage: %d", emojis.Damage, data.Damage or 0)
     CooldownLabel.Text = string.format("%s Cooldown: %.1f", emojis.Cooldown, data.Cooldown or 0)
     maxTierlabel.Text = string.format("%s Max Tier: %d", emojis.MaxTier, data.MaxUpgrade or 3)
     AbilityLabel.Text = string.format("%s Has Ability: true", emojis.Ability)
     TowerDesc.Text = string.format("%s %s", emojis.Desc, data.Desc or "No description available.")
end



local function SetupViewportFrame(viewportFrame, towerModel)
     viewportFrame:ClearAllChildren()
     if not towerModel then
          warn("Tower model is nil for viewport frame")
          return
     end

     local cloneModel = towerModel:Clone()
     cloneModel.Parent = viewportFrame

     local camera = Instance.new("Camera")
     camera.Parent = viewportFrame
     viewportFrame.CurrentCamera = camera

     local modelCFrame, modelSize = cloneModel:GetBoundingBox()
     local distance = math.max(modelSize.X, modelSize.Y, modelSize.Z) * 1.2
     local cameraPosition = modelCFrame.Position + Vector3.new(0, distance * 0.5, distance * 0.8)
     camera.CFrame = CFrame.new(cameraPosition, modelCFrame.Position)

     AddUIEffectsToViewport(viewportFrame)
end

local function OnSelectTowerClicked(towerName)
     HideAllMainShowChildren()
     selectedTowerName = towerName
     ShopMainFrame.Visible = false
     LoadoutSlotFrame.Visible = true
     PopulateLoadoutSlots()
     PopulateLoadoutSlots()

    -- Fã vizibile manual fiecare label în parte
    RangeLabel.Visible = true
    DamageLabel.Visible = true
    CooldownLabel.Visible = true
    maxTierlabel.Visible = true
    AbilityLabel.Visible = true
    TowerDesc.Visible = true

    -- De asemenea, fã vizibil ViewportFrame-ul
    MainShowFrameViewportFrame.Visible = true

    -- Actualizeazã textele label-urilor
    UpdateMainShowFrameTexts(towerName)

    -- Afi?eazã modelul în ViewportFrame
    local towerModel = TowersFolder:FindFirstChild(towerName)
    if towerModel then
        SetupViewportFrame(MainShowFrameViewportFrame, towerModel)
    else
        warn("Tower model not found for "..towerName)
    end
end





local function RefreshInventoryUI()
     for _, child in pairs(MainScrollingFrame:GetChildren()) do
          if child:IsA("Frame") and child.Name ~= "TowerTemplate" then
               child:Destroy()
          end
     end

     for _, towerName in ipairs(playerInventory) do
          local towerModel = TowersFolder:FindFirstChild(towerName)
          if towerModel then
               local clone = InventoryTowerTemplate:Clone()
               clone.Name = towerName
               clone.Visible = true
               clone.Parent = MainScrollingFrame
               local selectButton = clone:FindFirstChild("SelectTower")

               local viewportFrame = clone:FindFirstChild("ViewportFrame")
               if viewportFrame then
                    SetupViewportFrame(viewportFrame, towerModel)
               end

               local selectButton = clone:FindFirstChild("SelectTower")
               if selectButton then
                    selectButton.Visible = true
                    selectButton.Text = "Select"
                    selectButton.MouseButton1Click:Connect(function()
                         OnSelectTowerClicked(towerName)
                    end)
               end
          else
               warn("Tower model "..towerName.." nu a fost gãsit în TowersFolder")
          end
     end
end

-- Ini?ial inventar gol
playerInventory = {}
RefreshInventoryUI()

BuyTowerResponse.OnClientEvent:Connect(function(success, message, towerName)
     if success then
          if not table.find(playerInventory, towerName) then
               table.insert(playerInventory, towerName)
               RefreshInventoryUI()
          end
     end
end)
SyncInventory.OnClientEvent:Connect(function(inventoryList)
     playerInventory = inventoryList or {}
     RefreshInventoryUI()
end)

local function OnGamepassInfoReceived(hasPass)
     hasGamepass = hasPass
     print("Received hasGamepass:", hasGamepass)
     local slotCount = LoadoutManager:GetSlotCount(hasGamepass)
     print("Slot count calculated:", slotCount)
     LoadoutManager:InitializeLoadout(playerUserId, slotCount)
     print("Initializing loadout for player:", playerUserId)
     print("Slot count:", slotCount)
     print("Loadout table:", LoadoutManager.PlayerLoadouts[playerUserId])
     InitializePlayerLoadout()
end

GamepassInfoEvent.OnClientEvent:Connect(OnGamepassInfoReceived)