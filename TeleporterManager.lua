-- TeleporterManager.lua (ModuleScript în ServerScriptService)
local TeleporterManager = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")

-- Configurare
local PLACE_ID = 103136621800514
local MAX_PLAYERS = 1
local MIN_PLAYERS = 1
local COUNTDOWN_TIME = 15
local FLOOR_TARGET_Y = -13.9

-- Evenimente
local teleporterEvents = ReplicatedStorage:WaitForChild("TeleporterEvents")
local playerJoinedLift = teleporterEvents:WaitForChild("PlayerJoinedLift")
local playerLeftLift = teleporterEvents:WaitForChild("PlayerLeftLift")
local updateGUI = teleporterEvents:WaitForChild("UpdateGUI")

-- Starea fiecãrui teleporter
local teleporterStates = {}

-- Func?ie pentru anima?ia textului (puncte)
local function animateText(baseText, currentDots, maxDots)
     local dots = string.rep(".", currentDots)
     return baseText .. dots
end

-- Func?ie pentru anima?ia Floor-ului
local function animateFloor(floor, targetY, duration, callback)
     local startPosition = floor.Position
     local targetPosition = Vector3.new(startPosition.X, targetY, startPosition.Z)

     local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
     local tween = TweenService:Create(floor, tweenInfo, {Position = targetPosition})

     tween:Play()
     tween.Completed:Connect(function()
          if callback then callback() end
     end)

     return tween
end

-- Func?ie pentru returnarea Floor-ului la pozi?ia ini?ialã
local function returnFloorToStart(floor, originalY, duration, callback)
     local currentPosition = floor.Position
     local originalPosition = Vector3.new(currentPosition.X, originalY, currentPosition.Z)

     local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
     local tween = TweenService:Create(floor, tweenInfo, {Position = originalPosition})

     tween:Play()
     tween.Completed:Connect(function()
          if callback then callback() end
     end)

     return tween
end

-- Func?ie pentru actualizarea GUI-ului
local function updateTeleporterGUI(teleporter, state)
     local mainWall = teleporter:FindFirstChild("MainWall")
     if not mainWall then return end

     local surfaceGui = mainWall:FindFirstChild("SurfaceGui")
     if not surfaceGui then return end

     local frame = surfaceGui:FindFirstChild("Frame")
     if not frame then return end

     local playerLabel = frame:FindFirstChild("PlayerLabel")
     local statusLabel = frame:FindFirstChild("StatusLabel")
     local timeLabel = frame:FindFirstChild("TimeLabel")

     if playerLabel then
          playerLabel.Text = "Players: " .. state.currentPlayers .. "/" .. MAX_PLAYERS
     end

     if statusLabel then
          statusLabel.Text = state.statusText
     end

     if timeLabel then
          if state.countdown > 0 then
               timeLabel.Text = "Time: " .. state.countdown
          else
               timeLabel.Text = "Time: --"
          end
     end
end

-- Func?ie pentru teleportarea playerului
local function teleportPlayer(player)
     local success, errorMessage = pcall(function()
          -- Creeazã un server privat pentru player
          local reservedServerAccessCode = TeleportService:ReserveServer(PLACE_ID)
          TeleportService:TeleportToPrivateServer(PLACE_ID, reservedServerAccessCode, {player})
     end)

     if not success then
          warn("Eroare la teleportare: " .. tostring(errorMessage))
          return false
     end

     return true
end

-- Func?ie pentru gestionarea countdown-ului
local function startCountdown(teleporter, state)
     state.countdown = COUNTDOWN_TIME
     state.statusText = "Waiting for players."
     state.statusDots = 1

     -- Anima?ia pentru "Waiting for players..."
     local waitingAnimation = coroutine.create(function()
          while state.phase == "waiting" do
               state.statusText = animateText("Waiting for players", state.statusDots, 3)
               state.statusDots = (state.statusDots % 3) + 1
               updateTeleporterGUI(teleporter, state)
               wait(0.5)
          end
     end)

     coroutine.resume(waitingAnimation)

     -- Countdown principal
     local countdownCoroutine = coroutine.create(function()
          while state.countdown > 0 and state.phase == "waiting" do
               updateTeleporterGUI(teleporter, state)
               wait(1)
               if state.phase == "waiting" then
                    state.countdown = state.countdown - 1
               end
          end

          -- Dacã nu sunt playeri ?i countdown-ul s-a terminat
          if state.currentPlayers == 0 and state.phase == "waiting" then
               state.phase = "moving_floor"
               state.proximityEnabled = false -- BLOCHEAZÃ proximity prompt-ul
               state.statusText = "Resetting..."
               updateTeleporterGUI(teleporter, state)

               local floor = teleporter:FindFirstChild("Floor")
               if floor then
                    -- Animeazã floor-ul în jos apoi înapoi sus (mai lent)
                    animateFloor(floor, FLOOR_TARGET_Y, 4, function()
                         wait(2)
                         returnFloorToStart(floor, state.originalFloorY, 3, function()
                              -- Reseteazã starea ?I REACTIVEAZÃ proximity prompt-ul
                              state.phase = "waiting"
                              state.proximityEnabled = true
                              startCountdown(teleporter, state)
                         end)
                    end)
               end
          end
     end)

     coroutine.resume(countdownCoroutine)
end

-- Func?ie pentru procesul de teleportare
local function startTeleportation(teleporter, state)
     state.phase = "teleporting"
     state.countdown = 0
     state.statusText = "Teleporting players."
     state.statusDots = 1
     state.proximityEnabled = false

     -- Anima?ia pentru "Teleporting players..."
     local teleportAnimation = coroutine.create(function()
          while state.phase == "teleporting" do
               state.statusText = animateText("Teleporting players", state.statusDots, 3)
               state.statusDots = (state.statusDots % 3) + 1
               updateTeleporterGUI(teleporter, state)
               wait(0.5)
          end
     end)

     coroutine.resume(teleportAnimation)

     local floor = teleporter:FindFirstChild("Floor")
     if floor then
          -- Animeazã floor-ul în jos (mai lent)
          animateFloor(floor, FLOOR_TARGET_Y, 5, function()
               -- Teleporteazã playerul
               if state.playersInLift[1] then
                    local success = teleportPlayer(state.playersInLift[1])
                    if success then
                         -- Playerul a fost teleportat cu succes
                         table.remove(state.playersInLift, 1)
                         state.currentPlayers = 0
                    end
               end

               wait(2)

               -- Returneazã floor-ul la pozi?ia ini?ialã (mai lent)
               returnFloorToStart(floor, state.originalFloorY, 4, function()
                    -- Reseteazã starea pentru urmãtorul ciclu
                    state.phase = "waiting"
                    state.proximityEnabled = true
                    startCountdown(teleporter, state)
               end)
          end)
     end
end

-- Func?ie pentru adãugarea unui player în lift
function TeleporterManager.addPlayerToLift(teleporter, player)
     local teleporterName = teleporter.Name
     local state = teleporterStates[teleporterName]

     if not state or not state.proximityEnabled or state.currentPlayers >= MAX_PLAYERS then
          return false
     end

     -- Teleporteazã playerul la InPart
     local inPart = teleporter:FindFirstChild("InPart")
     if inPart and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
          player.Character.HumanoidRootPart.CFrame = inPart.CFrame + Vector3.new(0, 5, 0)
     end

     -- Adaugã playerul în lift
     table.insert(state.playersInLift, player)
     state.currentPlayers = state.currentPlayers + 1

     -- Activeazã Leave Button-ul pentru player
     playerJoinedLift:FireClient(player, teleporterName)

     -- Aratã TeleportFrame pentru player
     local showTeleportFrame = teleporterEvents:FindFirstChild("ShowTeleportFrame")
     if showTeleportFrame then
          showTeleportFrame:FireClient(player)
     end

     -- Verificã dacã sunt suficien?i playeri pentru teleportare
     if state.currentPlayers >= MIN_PLAYERS then
          startTeleportation(teleporter, state)
     else
          updateTeleporterGUI(teleporter, state)
     end

     return true
end

-- Func?ie pentru scoaterea unui player din lift
function TeleporterManager.removePlayerFromLift(teleporter, player)
     local teleporterName = teleporter.Name
     local state = teleporterStates[teleporterName]

     if not state then return false end

     -- Gãse?te ?i eliminã playerul din listã
     for i, p in ipairs(state.playersInLift) do
          if p == player then
               table.remove(state.playersInLift, i)
               state.currentPlayers = state.currentPlayers - 1
               break
          end
     end

     -- Teleporteazã playerul la OutPart
     local outPart = teleporter:FindFirstChild("OutPart")
     if outPart and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
          player.Character.HumanoidRootPart.CFrame = outPart.CFrame + Vector3.new(0, 5, 0)
     end

     -- Dezactiveazã Leave Button-ul pentru player
     playerLeftLift:FireClient(player)

     -- Ascunde TeleportFrame pentru player
     local hideTeleportFrame = teleporterEvents:FindFirstChild("HideTeleportFrame")
     if hideTeleportFrame then
          hideTeleportFrame:FireClient(player)
     end

     -- Dacã nu mai sunt playeri, reseteazã faza la waiting
     if state.currentPlayers == 0 then
          state.phase = "waiting"
          startCountdown(teleporter, state)
     else
          updateTeleporterGUI(teleporter, state)
     end

     return true
end

-- Func?ie pentru ini?ializarea unui teleporter
function TeleporterManager.initializeTeleporter(teleporter)
     local teleporterName = teleporter.Name
     local floor = teleporter:FindFirstChild("Floor")

     -- Ini?ializeazã starea
     teleporterStates[teleporterName] = {
          phase = "waiting", -- "waiting", "teleporting", "moving_floor"
          currentPlayers = 0,
          playersInLift = {},
          countdown = COUNTDOWN_TIME,
          statusText = "Waiting for players.",
          statusDots = 1,
          proximityEnabled = true,
          originalFloorY = floor and floor.Position.Y or 0
     }

     local state = teleporterStates[teleporterName]

     -- Configureazã ProximityPrompt
     local triggerPart = teleporter:FindFirstChild("TriggerPart")
     if triggerPart then
          local proximityPrompt = triggerPart:FindFirstChild("ProximityPrompt")
          if proximityPrompt then
               proximityPrompt.Triggered:Connect(function(player)
                    if state.proximityEnabled then
                         TeleporterManager.addPlayerToLift(teleporter, player)
                    end
               end)
          end
     end

     -- Porne?te countdown-ul ini?ial
     startCountdown(teleporter, state)
end

-- Func?ie pentru ini?ializarea tuturor teleporter-ilor
function TeleporterManager.initializeAllTeleporters()
     local workspace = game.Workspace
     local teleportersFolder = workspace:FindFirstChild("Teleporters")

     if teleportersFolder then
          for _, teleporter in pairs(teleportersFolder:GetChildren()) do
               if teleporter:IsA("Model") then
                    TeleporterManager.initializeTeleporter(teleporter)
               end
          end
     end
end

-- Func?ie pentru ob?inerea stãrii unui teleporter
function TeleporterManager.getTeleporterState(teleporterName)
     return teleporterStates[teleporterName]
end

return TeleporterManager