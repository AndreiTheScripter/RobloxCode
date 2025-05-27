local LoadoutManager = {}

-- Exemplu stocare localã (client) - pentru persistare folose?te DataStore pe server
LoadoutManager.PlayerLoadouts = {}

-- Returneazã numãrul de sloturi în func?ie de gamepass
function LoadoutManager:GetSlotCount(hasGamepass)
     if hasGamepass == nil then
          warn("hasGamepass is nil in GetSlotCount")
          return 3 -- valoare implicitã
     end

     if hasGamepass then
          return 5
     else
          return 3
     end
end

function LoadoutManager:IsTowerAlreadyPlaced(playerLoadout, towerName)
     if not playerLoadout then
          return false
     end
     for _, tower in pairs(playerLoadout) do
          if tower == towerName then
               return true
          end
     end
     return false
end

function LoadoutManager:InitializeLoadout(playerUserId, slotCount)
     local loadout = {}
     for i = 1, slotCount do
          loadout[i] = nil -- slot gol
     end
     LoadoutManager.PlayerLoadouts[playerUserId] = loadout
     return loadout
end

function LoadoutManager:SetTowerOnSlot(playerUserId, slotNumber, towerName)
     local loadout = LoadoutManager.PlayerLoadouts[playerUserId]
     if not loadout then
          warn("Loadout not initialized for player "..playerUserId)
          return false
     end

     if self:IsTowerAlreadyPlaced(loadout, towerName) then
          return false -- tower deja pus pe alt slot
     end

     loadout[slotNumber] = towerName
     

     return true
end


function LoadoutManager:GetTowerOnSlot(playerUserId, slotNumber)
     local loadout = LoadoutManager.PlayerLoadouts[playerUserId]
     if loadout then
          return loadout[slotNumber]
     end
     return nil
end

-- Func?ie pentru plasarea towerului pe slot (po?i extinde cu salvare server etc.)
function LoadoutManager:PlaceTowerOnSlot(selectedTowersFolder, slotNumber, towerName, TowersFolder)
     local template = selectedTowersFolder:FindFirstChild("Template")
     if not template then
          warn("Template not found in SelectedTowers folder")
          return
     end

     local slotName = "Slot"..slotNumber
     local existingSlot = selectedTowersFolder:FindFirstChild(slotName)
     if existingSlot then
          existingSlot:Destroy()
     end

     local clone = template:Clone()
     clone.Name = slotName
     clone.Visible = true -- FOARTE IMPORTANT
     clone.Parent = selectedTowersFolder

     -- Pozi?ionare corectã
     local startX = 0.033
     local startY = 0.07
     local stepX = 0.205
     clone.Position = UDim2.new(startX + (slotNumber - 1) * stepX, 0, startY, 0)
     clone.Size = UDim2.new(0, 85, 0, 85)

     -- Setare TowerName
     local towerNameLabel = clone:FindFirstChild("TowerName")
     if towerNameLabel then
          towerNameLabel.Text = towerName
     end

     -- Setup ViewportFrame
     local viewportFrame = clone:FindFirstChild("ViewportFrame")
     if viewportFrame then
          local towerModel = TowersFolder:FindFirstChild(towerName)
          if towerModel then
               viewportFrame:ClearAllChildren()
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


return LoadoutManager
