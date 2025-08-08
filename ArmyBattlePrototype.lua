-- ArmyBattlePrototype.lua
-- Pune acest script in ServerScriptService in Roblox Studio pentru test rapid!

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

-- CONFIGURARE
local INITIAL_SOLDIERS = 3
local SOLDIER_HEALTH = 100
local SOLDIER_DAMAGE = 20
local ENEMY_HEALTH = 80
local ENEMY_DAMAGE = 15
local ENEMIES_PER_MAP = 4
local OBSTACLES_PER_MAP = 6
local MAP_SIZE = 80

-- MODELE SIMPLE (folosim Part-uri pentru simplitate)
function createSoldier()
    local soldier = Instance.new("Part")
    soldier.Size = Vector3.new(2, 3, 2)
    soldier.BrickColor = BrickColor.new("Bright blue")
    soldier.Name = "Soldier"
    soldier.Anchored = false
    soldier.CanCollide = true
    soldier.TopSurface = Enum.SurfaceType.Smooth
    soldier.BottomSurface = Enum.SurfaceType.Smooth
    local health = Instance.new("IntValue", soldier)
    health.Name = "Health"
    health.Value = SOLDIER_HEALTH
    return soldier
end

function createEnemy()
    local enemy = Instance.new("Part")
    enemy.Size = Vector3.new(2, 3, 2)
    enemy.BrickColor = BrickColor.new("Bright red")
    enemy.Name = "Enemy"
    enemy.Anchored = false
    enemy.CanCollide = true
    enemy.TopSurface = Enum.SurfaceType.Smooth
    enemy.BottomSurface = Enum.SurfaceType.Smooth
    local health = Instance.new("IntValue", enemy)
    health.Name = "Health"
    health.Value = ENEMY_HEALTH
    return enemy
end

function createObstacle()
    local obs = Instance.new("Part")
    obs.Size = Vector3.new(math.random(2,4), math.random(3,6), math.random(2,4))
    obs.BrickColor = BrickColor.new("Earth green")
    obs.Name = "Obstacle"
    obs.Anchored = true
    obs.CanCollide = true
    obs.Position = Vector3.new(math.random(-MAP_SIZE,MAP_SIZE), obs.Size.Y/2, math.random(-MAP_SIZE,MAP_SIZE))
    return obs
end

-- Utility
function randomPosition()
    return Vector3.new(math.random(-MAP_SIZE,MAP_SIZE), 2, math.random(-MAP_SIZE,MAP_SIZE))
end

-- Soldații urmăresc playerul
function followPlayer(soldier, player)
    spawn(function()
        while soldier.Parent and player.Character and player.Character:FindFirstChild("HumanoidRootPart") do
            local dist = (soldier.Position - player.Character.HumanoidRootPart.Position).magnitude
            if dist > 6 then
                local dir = (player.Character.HumanoidRootPart.Position - soldier.Position).unit
                soldier.Velocity = dir * 20
            else
                soldier.Velocity = Vector3.new(0,0,0)
            end
            wait(0.1)
        end
    end)
end

-- Soldații atacă automat inamicii apropiați
function autoAttack(soldier, enemies)
    spawn(function()
        while soldier.Parent and soldier:FindFirstChild("Health") and soldier.Health.Value > 0 do
            local closest, minDist = nil, 9999
            for _,enemy in pairs(enemies) do
                if enemy.Parent and enemy:FindFirstChild("Health") and enemy.Health.Value > 0 then
                    local dist = (soldier.Position - enemy.Position).magnitude
                    if dist < minDist then
                        minDist = dist
                        closest = enemy
                    end
                end
            end
            if closest and minDist < 8 then
                -- Atacă
                closest.Health.Value = closest.Health.Value - SOLDIER_DAMAGE
                if closest.Health.Value <= 0 then
                    closest.BrickColor = BrickColor.new("Black")
                    closest.Anchored = true
                end
                wait(0.7)
            end
            wait(0.1)
        end
    end)
end

-- Inamicii atacă soldații apropiați
function enemyAttack(enemy, soldiers)
    spawn(function()
        while enemy.Parent and enemy:FindFirstChild("Health") and enemy.Health.Value > 0 do
            local closest, minDist = nil, 9999
            for _,soldier in pairs(soldiers) do
                if soldier.Parent and soldier:FindFirstChild("Health") and soldier.Health.Value > 0 then
                    local dist = (enemy.Position - soldier.Position).magnitude
                    if dist < minDist then
                        minDist = dist
                        closest = soldier
                    end
                end
            end
            if closest and minDist < 8 then
                -- Atacă
                closest.Health.Value = closest.Health.Value - ENEMY_DAMAGE
                if closest.Health.Value <= 0 then
                    closest.BrickColor = BrickColor.new("Dark stone grey")
                    closest.Anchored = true
                end
                wait(0.9)
            end
            wait(0.1)
        end
    end)
end

-- Curăță harta
function clearMap()
    for _,obj in pairs(Workspace:GetChildren()) do
        if obj.Name == "Soldier" or obj.Name == "Enemy" or obj.Name == "Obstacle" then
            obj:Destroy()
        end
    end
end

-- Generează harta
function generateMap()
    local enemies = {}
    for i=1,ENEMIES_PER_MAP do
        local enemy = createEnemy()
        enemy.Position = randomPosition()
        enemy.Parent = Workspace
        table.insert(enemies, enemy)
    end
    for i=1,OBSTACLES_PER_MAP do
        local obs = createObstacle()
        obs.Parent = Workspace
    end
    return enemies
end

-- Generează armata
function spawnArmy(player, count)
    local soldiers = {}
    for i=1,count do
        local soldier = createSoldier()
        soldier.Position = player.Character and player.Character:FindFirstChild("HumanoidRootPart") and (player.Character.HumanoidRootPart.Position + Vector3.new(i*2,0,0)) or randomPosition()
        soldier.Parent = Workspace
        followPlayer(soldier, player)
        table.insert(soldiers, soldier)
    end
    return soldiers
end

-- Verifică dacă toți soldații sau inamicii au murit
function allDead(units)
    for _,unit in pairs(units) do
        if unit.Parent and unit:FindFirstChild("Health") and unit.Health.Value > 0 then
            return false
        end
    end
    return true
end

-- Jocul principal pentru fiecare player
function startGame(player)
    local armyCount = INITIAL_SOLDIERS
    while true do
        clearMap()
        wait(1)
        local enemies = generateMap()
        local soldiers = spawnArmy(player, armyCount)
        -- Atacuri automate
        for _,soldier in pairs(soldiers) do
            autoAttack(soldier, enemies)
        end
        for _,enemy in pairs(enemies) do
            enemyAttack(enemy, soldiers)
        end
        -- Așteaptă finalul luptei
        repeat
            wait(1)
        until allDead(enemies) or allDead(soldiers)
        if allDead(enemies) then
            armyCount = armyCount + 1
            print("Felicitări! Ai câștigat! Primești încă un soldat. Armata ta are acum "..armyCount.." soldați.")
        else
            armyCount = INITIAL_SOLDIERS
            print("Ai pierdut! Armata ta a fost resetată la "..INITIAL_SOLDIERS.." soldați.")
        end
        wait(2)
    end
end

-- Pornește jocul când playerul intră
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        wait(1)
        startGame(player)
    end)
end)

-- END OF SCRIPT