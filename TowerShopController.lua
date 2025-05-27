--TowerShopController(localscript)

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuyTowerRequest = ReplicatedStorage:WaitForChild('Events'):WaitForChild("BuyTowerRequest")
local BuyTowerResponse = ReplicatedStorage:WaitForChild('Events'):WaitForChild("BuyTowerResponse")

local TowersFolder = ReplicatedStorage:WaitForChild("Towers")
local TowerDefinitions = require(ReplicatedStorage:WaitForChild("TowerDefinitions"))

local player = game.Players.LocalPlayer
local playerGUI = player.PlayerGui

local leaderstats = player:WaitForChild("leaderstats")
local cashValue = leaderstats:WaitForChild("Cash")
local crystalsValue = leaderstats:WaitForChild("Crystals")

local MainGUI = script.Parent:WaitForChild('MainGUI')
local TowerShopGUI = script.Parent:WaitForChild('TowerShopGUI')

local MainShopButton = MainGUI.ShopButton

local MainFrame = TowerShopGUI.MainFrame

local CrystalFrame = MainFrame.CrystalFrame
local CrystalValueLabel = CrystalFrame.ValueLabel

local cashFrame = MainFrame.CashFrame
local CashValueLabel = cashFrame.ValueLabel

local SecondFrame = MainFrame.SecondFrame
local CategoryTitleLabel = SecondFrame.Frame.TitleLabel

local ScrollingFrame = SecondFrame.ScrollingFrame
local TowerTemplate = ScrollingFrame.Template
local TemplateViewportFrame = TowerTemplate.ViewportFrame
local TemplateBuyButton = TowerTemplate.BuyButton
local TowerNameLabel = TowerTemplate.TowerNameLabel

local ThirthFrame = MainFrame.ThirthFrame
local TowersSectionButton = ThirthFrame.TowersButton
local ShopSectionButton = ThirthFrame.ShopButton


-- Hover effect variables
local originalSize = MainShopButton.Size
local originalPosition = MainShopButton.Position
local increaseAmount = UDim2.new(0, 25, 0, 25) -- mãrire agresivã

local hoverSize = originalSize + increaseAmount
local hoverPosition = originalPosition - UDim2.new(0, increaseAmount.X.Offset / 2, 0, increaseAmount.Y.Offset / 2)

local hoverTweenInfo = TweenInfo.new(
     0.25,
     Enum.EasingStyle.Back,
     Enum.EasingDirection.Out
)

local hoverTween = TweenService:Create(MainShopButton, hoverTweenInfo, {Size = hoverSize, Position = hoverPosition})
local unhoverTween = TweenService:Create(MainShopButton, hoverTweenInfo, {Size = originalSize, Position = originalPosition})

MainShopButton.MouseEnter:Connect(function()
     hoverTween:Play()
end)

MainShopButton.MouseLeave:Connect(function()
     unhoverTween:Play()
end)

-- MainFrame open/close animation variables

-- Salveazã pozi?ia ?i dimensiunea ini?ialã reale (din Studio)
local openSize = MainFrame.Size
local openPosition = MainFrame.Position

-- Starea închisã (dimensiune zero ?i pozi?ie centratã)
local closedSize = UDim2.new(0, 0, 0, 0)
local closedPosition = UDim2.new(0.5, 0, 0.5, 0)

-- Ini?ial MainFrame închis (dimensiune zero, pozi?ionat în centru)
MainFrame.Size = closedSize
MainFrame.Position = closedPosition
MainFrame.Visible = false

local frameTweenInfo = TweenInfo.new(
     0.5,
     Enum.EasingStyle.Quad,
     Enum.EasingDirection.Out
)

local openTween = TweenService:Create(MainFrame, frameTweenInfo, {
     Size = openSize,
     Position = openPosition
})

local closeTween = TweenService:Create(MainFrame, frameTweenInfo, {
     Size = closedSize,
     Position = closedPosition
})

local debounce = false
local isOpen = false

MainShopButton.MouseButton1Click:Connect(function()
     if debounce then return end
     debounce = true

     if isOpen then
          closeTween:Play()
          closeTween.Completed:Wait()
          MainFrame.Visible = false
          isOpen = false
     else
          MainFrame.Visible = true
          openTween:Play()
          openTween.Completed:Wait()
          isOpen = true
     end

     debounce = false
end)

TowerTemplate.Visible = false

-- Func?ie pentru afi?area modelului în ViewportFrame
local function SetupViewportFrame(viewportFrame, towerModel)
     viewportFrame:ClearAllChildren()

     local cloneModel = towerModel:Clone()
     cloneModel.Parent = viewportFrame

     -- Setãm PrimaryPart dacã nu existã (pentru rota?ie ?i pozi?ionare)
     if not cloneModel.PrimaryPart then
          -- Încearcã sã setezi PrimaryPart automat
          local primary = cloneModel:FindFirstChildWhichIsA("BasePart")
          if primary then
               cloneModel.PrimaryPart = primary
          else
               warn("Model "..cloneModel.Name.." nu are PrimaryPart ?i nici BasePart pentru rota?ie")
               return
          end
     end

     -- Creeazã camera
     local camera = Instance.new("Camera")
     camera.Parent = viewportFrame
     viewportFrame.CurrentCamera = camera

     -- Calculãm centrul ?i dimensiunea modelului
     local modelCFrame, modelSize = cloneModel:GetBoundingBox()

     -- Pozi?ionãm camera pu?in mai aproape decât înainte
     local distance = math.max(modelSize.X, modelSize.Y, modelSize.Z) * 1.2 -- mai aproape (1.2 în loc de 2)
     local cameraPosition = modelCFrame.Position + Vector3.new(0, distance * 0.5, distance * 0.8)
     camera.CFrame = CFrame.new(cameraPosition, modelCFrame.Position)

     -- Rota?ie continuã a modelului în jurul axei Y
     local rotationSpeed = 360 / 5 -- grade pe secundã (360 grade în 5 secunde)

     -- Resetãm orice rota?ie anterioarã
     cloneModel:SetPrimaryPartCFrame(CFrame.new(modelCFrame.Position))

     -- Conectãm rotirea la RunService
     local startTime = tick()
     local connection
     connection = RunService.RenderStepped:Connect(function()
          local elapsed = tick() - startTime
          local angle = math.rad((elapsed * rotationSpeed) % 360)
          local newCFrame = CFrame.new(modelCFrame.Position) * CFrame.Angles(0, angle, 0)
          cloneModel:SetPrimaryPartCFrame(newCFrame)
     end)

     -- Op?ional: dacã vrei sã opre?ti rotirea când viewportFrame este distrus
     viewportFrame.AncestryChanged:Connect(function(_, parent)
          if not parent then
               if connection then
                    connection:Disconnect()
               end
          end
     end)
end

local towerTemplates = {}

local function PopulateShop()
     -- Curã?ãm clonele anterioare
     for _, child in pairs(ScrollingFrame:GetChildren()) do
          if child:IsA("Frame") and child.Name ~= "Template" then
               child:Destroy()
          end
     end

     for _, towerModel in pairs(TowersFolder:GetChildren()) do
          local towerName = towerModel.Name
          local towerData = TowerDefinitions[towerName]

          if towerData then
               local clone = TowerTemplate:Clone()
               clone.Name = towerName
               clone.Visible = true
               clone.Parent = ScrollingFrame

               local towerNameLabel = clone:FindFirstChild("TowerNameLabel")
               if towerNameLabel then
                    towerNameLabel.Text = towerName
               end

               local buyButton = clone:FindFirstChild("BuyButton")
               if buyButton then
                    buyButton.Text = "Buy: ".. tostring(towerData.Price)
                    buyButton.BackgroundColor3 = Color3.fromRGB(0, 170, 255) -- albastru default
                    buyButton.TextColor3 = Color3.new(1,1,1)
               end

               local viewportFrame = clone:FindFirstChild("ViewportFrame")
               if viewportFrame then
                    SetupViewportFrame(viewportFrame, towerModel)
               end

               if buyButton then
                    buyButton.MouseButton1Click:Connect(function()
                         BuyTowerRequest:FireServer(towerName)
                    end)
               end

               towerTemplates[towerName] = clone
          end
     end
end

local function UpdateCashText()
     CashValueLabel.Text = tostring(cashValue.Value)
end

local function UpdateCrystalsText()
     CrystalValueLabel.Text = tostring(crystalsValue.Value)
end

-- Actualizãm ini?ial
UpdateCashText()
UpdateCrystalsText()

-- Conectãm la schimbarea valorilor pentru actualizare automatã
cashValue.Changed:Connect(UpdateCashText)
crystalsValue.Changed:Connect(UpdateCrystalsText)
-- Apelãm la început
PopulateShop()

BuyTowerResponse.OnClientEvent:Connect(function(success, message, towerName)
     if towerTemplates[towerName] then
          local buyButton = towerTemplates[towerName]:FindFirstChild("BuyButton")
          if success then
               -- Actualizãm butonul: ro?u ?i text OWNED
               buyButton.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
               buyButton.Text = "OWNED"
               buyButton.TextColor3 = Color3.new(1,1,1)
               buyButton.AutoButtonColor = false
          else
               -- Po?i afi?a un mesaj de eroare (ex: print sau UI)
               print("Purchase failed:", message)
          end
     end
end)
