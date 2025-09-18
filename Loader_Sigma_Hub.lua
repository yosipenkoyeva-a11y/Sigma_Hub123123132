local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Налаштування меню
local menu = {
    visible = true,
    currentTab = "Legit",
    tabs = {"Legit", "Visual", "Misc"},
    key = Enum.KeyCode.RightControl
}

-- Налаштування функцій
local settings = {
    legit = {
        aimbot = {
            enabled = true,
            key = Enum.UserInputType.MouseButton2,
            smoothness = 2.5,
            fov = 200,
            visibleCheck = true,
            teamCheck = true,
            targetPart = "Head"  -- Фіксовано: за замовчуванням вибрана голова
        }
    },
    visual = {
        esp = {
            enabled = true,
            box = true,
            name = true,
            health = true,
            distance = true,
            healthBar = true
        },
        hitbox = {
            enabled = false,
            size = Vector3.new(4, 4, 4),
            transparency = 0.5
        }
    },
    misc = {
        fly = {
            enabled = false,
            speed = 50,
            key = Enum.KeyCode.F
        },
        speed = {
            enabled = false,
            multiplier = 2.0,
            key = Enum.KeyCode.G
        },
        noclip = {
            enabled = false,
            key = Enum.KeyCode.V
        }
    }
}

-- Колірна схема для ESP
local espColors = {
    enemy = Color3.fromRGB(255, 50, 50),
    teammate = Color3.fromRGB(50, 150, 255),
    text = Color3.fromRGB(255, 255, 255),
    healthGreen = Color3.fromRGB(50, 255, 50),
    healthYellow = Color3.fromRGB(255, 255, 50),
    healthRed = Color3.fromRGB(255, 50, 50)
}

-- Функція для перевірки чи гравець є ворогом
function isEnemy(player)
    if not settings.legit.aimbot.teamCheck then return true end
    return player.Team ~= LocalPlayer.Team
end

-- Функція для отримання позиції частини тіла на екрані
function getScreenPosition(character, partName)
    local part = character:FindFirstChild(partName)
    if part then
        local screenPos, visible = Camera:WorldToViewportPoint(part.Position)
        return Vector2.new(screenPos.X, screenPos.Y), visible
    end
    return nil, false
end

-- Функція для пошуку найближчого гравця
function findClosestPlayer()
    local closestPlayer = nil
    local closestDistance = math.huge
    local mousePos = UserInputService:GetMouseLocation()
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local character = player.Character
            
            -- Перевірка на життя
            if not character:FindFirstChild("Humanoid") or character.Humanoid.Health <= 0 then
                continue
            end
            
            -- Перевірка на команду
            if not isEnemy(player) then
                continue
            end
            
            -- Отримуємо позицію голови на екрані
            local headPos, visible = getScreenPosition(character, "Head")
            if visible and headPos then
                local distance = (headPos - mousePos).Magnitude
                
                -- Перевірка на видимість (якщо увімкнено)
                if settings.legit.aimbot.visibleCheck then
                    local raycastParams = RaycastParams.new()
                    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
                    raycastParams.FilterDescendantsInstances = {LocalPlayer.Character, character}
                    
                    local raycastResult = workspace:Raycast(
                        Camera.CFrame.Position,
                        (character.Head.Position - Camera.CFrame.Position).Unit * 1000,
                        raycastParams
                    )
                    
                    if raycastResult and raycastResult.Instance:IsDescendantOf(character) then
                        if distance < closestDistance then
                            closestDistance = distance
                            closestPlayer = player
                        end
                    end
                else
                    if distance < closestDistance then
                        closestDistance = distance
                        closestPlayer = player
                    end
                end
            end
        end
    end
    
    return closestPlayer
end

-- Аімбот
local aimbotCircle = Drawing.new("Circle")
aimbotCircle.Visible = true
aimbotCircle.Radius = settings.legit.aimbot.fov
aimbotCircle.Color = Color3.fromRGB(255, 0, 0)
aimbotCircle.Transparency = 0.5
aimbotCircle.Thickness = 2
aimbotCircle.Position = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)

RunService.RenderStepped:Connect(function()
    -- Оновлюємо позицію кола
    aimbotCircle.Position = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    aimbotCircle.Radius = settings.legit.aimbot.fov
    aimbotCircle.Visible = settings.legit.aimbot.enabled
    
    -- Аімбот
    if settings.legit.aimbot.enabled and UserInputService:IsMouseButtonPressed(settings.legit.aimbot.key) then
        local targetPlayer = findClosestPlayer()
        
        if targetPlayer and targetPlayer.Character then
            local targetPart = targetPlayer.Character:FindFirstChild(settings.legit.aimbot.targetPart)
            
            -- Якщо обраної частини тіла немає, використовуємо голову
            if not targetPart then
                targetPart = targetPlayer.Character:FindFirstChild("Head")
            end
            
            if targetPart then
                local screenPos = Camera:WorldToViewportPoint(targetPart.Position)
                local targetPos = Vector2.new(screenPos.X, screenPos.Y)
                local currentPos = UserInputService:GetMouseLocation()
                local delta = (targetPos - currentPos) * (settings.legit.aimbot.smoothness / 10)
                
                mousemoverel(delta.X, delta.Y)
            end
        end
    end
end)

-- Покращений ESP
local espList = {}

function createESP(player)
    local espData = {
        box = Drawing.new("Square"),
        name = Drawing.new("Text"),
        health = Drawing.new("Text"),
        distance = Drawing.new("Text"),
        healthBar = Drawing.new("Line"),
        healthBarBackground = Drawing.new("Line")
    }
    
    -- Налаштування ESP
    espData.box.Thickness = 2
    espData.box.Filled = false
    espData.box.Transparency = 1
    
    espData.name.Size = 16
    espData.name.Center = true
    espData.name.Outline = true
    
    espData.health.Size = 14
    espData.health.Center = true
    espData.health.Outline = true
    
    espData.distance.Size = 14
    espData.distance.Center = true
    espData.distance.Outline = true
    
    espData.healthBar.Thickness = 3
    espData.healthBarBackground.Thickness = 3
    espData.healthBarBackground.Color = Color3.fromRGB(50, 50, 50)
    
    local function updateESP()
        if not settings.visual.esp.enabled then
            for _, drawing in pairs(espData) do
                drawing.Visible = false
            end
            return
        end
        
        if player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") and player.Character:FindFirstChild("Humanoid") then
            local character = player.Character
            local humanoid = character.Humanoid
            
            -- Перевірка на життя
            if humanoid.Health <= 0 then
                for _, drawing in pairs(espData) do
                    drawing.Visible = false
                end
                return
            end
            
            local rootPos, onScreen = Camera:WorldToViewportPoint(character.HumanoidRootPart.Position)
            
            if onScreen then
                -- Визначаємо колір в залежності від команди
                local color = isEnemy(player) and espColors.enemy or espColors.teammate
                espData.box.Color = color
                espData.name.Color = espColors.text
                espData.distance.Color = espColors.text
                
                -- Розрахунок розмірів ESP
                local scale = 1000 / rootPos.Z
                local width = 4 * scale
                local height = 6 * scale
                local boxPos = Vector2.new(rootPos.X - width/2, rootPos.Y - height/2)
                
                -- Box ESP
                if settings.visual.esp.box then
                    espData.box.Visible = true
                    espData.box.Size = Vector2.new(width, height)
                    espData.box.Position = boxPos
                else
                    espData.box.Visible = false
                end
                
                -- Name ESP
                if settings.visual.esp.name then
                    espData.name.Visible = true
                    espData.name.Position = Vector2.new(rootPos.X, boxPos.Y - 20)
                    espData.name.Text = player.Name
                else
                    espData.name.Visible = false
                end
                
                -- Health ESP
                if settings.visual.esp.health then
                    local health = humanoid.Health
                    local maxHealth = humanoid.MaxHealth
                    local healthPercent = health / maxHealth
                    
                    -- Колір здоров'я
                    if healthPercent > 0.7 then
                        espData.health.Color = espColors.healthGreen
                    elseif healthPercent > 0.3 then
                        espData.health.Color = espColors.healthYellow
                    else
                        espData.health.Color = espColors.healthRed
                    end
                    
                    espData.health.Visible = true
                    espData.health.Position = Vector2.new(rootPos.X, boxPos.Y + height + 5)
                    espData.health.Text = tostring(math.floor(health)) .. " HP"
                else
                    espData.health.Visible = false
                end
                
                -- Health Bar
                if settings.visual.esp.healthBar then
                    local barWidth = width
                    local barHeight = 4
                    local barPos = Vector2.new(boxPos.X, boxPos.Y - 10)
                    
                    espData.healthBarBackground.Visible = true
                    espData.healthBarBackground.From = barPos
                    espData.healthBarBackground.To = Vector2.new(barPos.X + barWidth, barPos.Y)
                    
                    espData.healthBar.Visible = true
                    espData.healthBar.From = barPos
                    espData.healthBar.To = Vector2.new(barPos.X + barWidth * healthPercent, barPos.Y)
                    espData.healthBar.Color = espData.health.Color or espColors.healthGreen
                else
                    espData.healthBar.Visible = false
                    espData.healthBarBackground.Visible = false
                end
                
                -- Distance ESP
                if settings.visual.esp.distance then
                    local distance = (character.HumanoidRootPart.Position - Camera.CFrame.Position).Magnitude
                    
                    espData.distance.Visible = true
                    espData.distance.Position = Vector2.new(rootPos.X, boxPos.Y + height + 25)
                    espData.distance.Text = tostring(math.floor(distance)) .. "m"
                else
                    espData.distance.Visible = false
                end
            else
                for _, drawing in pairs(espData) do
                    drawing.Visible = false
                end
            end
        else
            for _, drawing in pairs(espData) do
                drawing.Visible = false
            end
        end
    end

    local updater = RunService.RenderStepped:Connect(updateESP)
    
    return {
        data = espData,
        updater = updater
    }
end

-- Управління ESP
function enableESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and not espList[player] then
            espList[player] = createESP(player)
        end
    end
end

function cleanupESP(player)
    if espList[player] then
        espList[player].updater:Disconnect()
        for _, drawing in pairs(espList[player].data) do
            drawing:Remove()
        end
        espList[player] = nil
    end
end

Players.PlayerAdded:Connect(function(player)
    if player ~= LocalPlayer then
        espList[player] = createESP(player)
    end
end)

Players.PlayerRemoving:Connect(function(player)
    cleanupESP(player)
end)

enableESP()

-- Хітбокси
local hitboxList = {}

function createHitbox(character)
    local head = character:FindFirstChild("Head")
    if not head then return end
    
    local hitbox = Instance.new("Part")
    hitbox.Size = settings.visual.hitbox.size
    hitbox.Transparency = settings.visual.hitbox.transparency
    hitbox.Color = Color3.fromRGB(255, 0, 0)
    hitbox.Material = Enum.Material.Neon
    hitbox.Anchored = true
    hitbox.CanCollide = false
    hitbox.Name = "AimHitbox"
    hitbox.Parent = character
    
    hitboxList[character] = hitbox
    return hitbox
end

function updateHitboxes()
    if not settings.visual.hitbox.enabled then
        for _, hitbox in pairs(hitboxList) do
            if hitbox then
                hitbox:Destroy()
            end
        end
        hitboxList = {}
        return
    end
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local character = player.Character
            
            -- Перевірка на життя
            if not character:FindFirstChild("Humanoid") or character.Humanoid.Health <= 0 then
                if hitboxList[character] then
                    hitboxList[character]:Destroy()
                    hitboxList[character] = nil
                end
                continue
            end
            
            -- Перевірка на команду
            if not isEnemy(player) then
                if hitboxList[character] then
                    hitboxList[character]:Destroy()
                    hitboxList[character] = nil
                end
                continue
            end
            
            local head = character:FindFirstChild("Head")
            if head then
                if not hitboxList[character] then
                    createHitbox(character)
                else
                    -- Оновлення позиції хітбокса
                    hitboxList[character].CFrame = head.CFrame
                end
            end
        end
    end
end

-- Очищення хітбоксів при видаленні гравця
Players.PlayerRemoving:Connect(function(player)
    if player.Character and hitboxList[player.Character] then
        hitboxList[player.Character]:Destroy()
        hitboxList[player.Character] = nil
    end
end)

-- Флай функція (Misc)
local flyConnection
local originalGravity

function toggleFly()
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
        return
    end
    
    settings.misc.fly.enabled = not settings.misc.fly.enabled
    
    if settings.misc.fly.enabled then
        -- Зберігаємо оригінальну гравітацію
        originalGravity = workspace.Gravity
        
        -- Встановлюємо нульову гравітацію
        workspace.Gravity = 0
        
        -- Додаємо обробник руху
        flyConnection = RunService.Stepped:Connect(function()
            if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                return
            end
            
            local root = LocalPlayer.Character.HumanoidRootPart
            local velocity = Vector3.new(0, 0, 0)
            
            -- Обробка клавіш руху
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then
                velocity = velocity + (Camera.CFrame.LookVector * settings.misc.fly.speed)
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then
                velocity = velocity + (Camera.CFrame.LookVector * -settings.misc.fly.speed)
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then
                velocity = velocity + (Camera.CFrame.RightVector * -settings.misc.fly.speed)
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then
                velocity = velocity + (Camera.CFrame.RightVector * settings.misc.fly.speed)
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                velocity = velocity + (Vector3.new(0, 1, 0) * settings.misc.fly.speed)
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
                velocity = velocity + (Vector3.new(0, -1, 0) * settings.misc.fly.speed)
            end
            
            -- Застосовуємо швидкість
            root.Velocity = velocity
        end)
    else
        -- Відновлюємо гравітацію
        if originalGravity then
            workspace.Gravity = originalGravity
        end
        
        -- Відключаємо обробник
        if flyConnection then
            flyConnection:Disconnect()
            flyConnection = nil
        end
    end
end

-- Спід функція (Misc)
local speedConnection

function toggleSpeed()
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("Humanoid") then
        return
    end
    
    settings.misc.speed.enabled = not settings.misc.speed.enabled
    
    if settings.misc.speed.enabled then
        local humanoid = LocalPlayer.Character.Humanoid
        
        speedConnection = RunService.Stepped:Connect(function()
            if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("Humanoid") then
                return
            end
            
            -- Збільшуємо швидкість руху
            humanoid.WalkSpeed = 16 * settings.misc.speed.multiplier
            humanoid.JumpPower = 50 * settings.misc.speed.multiplier
        end)
    else
        -- Відновлюємо стандартну швидкість
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
            LocalPlayer.Character.Humanoid.WalkSpeed = 16
            LocalPlayer.Character.Humanoid.JumpPower = 50
        end
        
        -- Відключаємо обробник
        if speedConnection then
            speedConnection:Disconnect()
            speedConnection = nil
        end
    end
end

-- Ноукліп функція (Misc)
local noclipConnection

function toggleNoclip()
    if not LocalPlayer.Character then
        return
    end
    
    settings.misc.noclip.enabled = not settings.misc.noclip.enabled
    
    if settings.misc.noclip.enabled then
        noclipConnection = RunService.Stepped:Connect(function()
            if not LocalPlayer.Character then
                return
            end
            
            -- Робимо всі частини тіла непересічними
            for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end)
    else
        -- Відновлюємо колізію
        if LocalPlayer.Character then
            for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
        
        -- Відключаємо обробник
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
    end
end

-- Меню
local menuGui = Instance.new("ScreenGui")
menuGui.Name = "CheatMenu"
menuGui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")

local menuFrame = Instance.new("Frame")
menuFrame.Size = UDim2.new(0, 300, 0, 400)
menuFrame.Position = UDim2.new(0.05, 0, 0.1, 0)
menuFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
menuFrame.BorderSizePixel = 0
menuFrame.Visible = menu.visible
menuFrame.Active = true
menuFrame.Draggable = true
menuFrame.Parent = menuGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
title.Text = "Cheat Menu - " .. menu.currentTab
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.SourceSansBold
title.TextSize = 18
title.Parent = menuFrame

-- Функція для створення перемикачів
function createToggle(name, yPosition, value, callback)
    local toggleFrame = Instance.new("Frame")
    toggleFrame.Size = UDim2.new(1, -20, 0, 30)
    toggleFrame.Position = UDim2.new(0, 10, 0, yPosition)
    toggleFrame.BackgroundTransparency = 1
    toggleFrame.Parent = menuFrame
    
    local toggleText = Instance.new("TextLabel")
    toggleText.Size = UDim2.new(0.7, 0, 1, 0)
    toggleText.Position = UDim2.new(0, 0, 0, 0)
    toggleText.BackgroundTransparency = 1
    toggleText.Text = name
    toggleText.TextColor3 = Color3.fromRGB(255, 255, 255)
    toggleText.Font = Enum.Font.SourceSans
    toggleText.TextSize = 16
    toggleText.TextXAlignment = Enum.TextXAlignment.Left
    toggleText.Parent = toggleFrame
    
    local toggleButton = Instance.new("TextButton")
    toggleButton.Size = UDim2.new(0.3, 0, 1, 0)
    toggleButton.Position = UDim2.new(0.7, 0, 0, 0)
    toggleButton.BackgroundColor3 = value and Color3.fromRGB(0, 255, 127) or Color3.fromRGB(255, 69, 58)
    toggleButton.Text = value and "ON" or "OFF"
    toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    toggleButton.Font = Enum.Font.SourceSansBold
    toggleButton.TextSize = 14
    toggleButton.Parent = toggleFrame
    
    toggleButton.MouseButton1Click:Connect(function()
        local newValue = not value
        value = newValue
        toggleButton.BackgroundColor3 = newValue and Color3.fromRGB(0, 255, 127) or Color3.fromRGB(255, 69, 58)
        toggleButton.Text = newValue and "ON" or "OFF"
        callback(newValue)
    end)
    
    return toggleFrame
end

-- Функція для створення слайдерів
function createSlider(name, yPosition, minValue, maxValue, currentValue, callback)
    local sliderFrame = Instance.new("Frame")
    sliderFrame.Size = UDim2.new(1, -20, 0, 50)
    sliderFrame.Position = UDim2.new(0, 10, 0, yPosition)
    sliderFrame.BackgroundTransparency = 1
    sliderFrame.Parent = menuFrame
    
    local sliderText = Instance.new("TextLabel")
    sliderText.Size = UDim2.new(1, 0, 0, 20)
    sliderText.Position = UDim2.new(0, 0, 0, 0)
    sliderText.BackgroundTransparency = 1
    sliderText.Text = name .. ": " .. currentValue
    sliderText.TextColor3 = Color3.fromRGB(255, 255, 255)
    sliderText.Font = Enum.Font.SourceSans
    sliderText.TextSize = 16
    sliderText.TextXAlignment = Enum.TextXAlignment.Left
    sliderText.Parent = sliderFrame
    
    local slider = Instance.new("Frame")
    slider.Size = UDim2.new(1, 0, 0, 10)
    slider.Position = UDim2.new(0, 0, 0, 25)
    slider.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
    slider.BorderSizePixel = 0
    slider.Parent = sliderFrame
    
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((currentValue - minValue) / (maxValue - minValue), 0, 1, 0)
    fill.Position = UDim2.new(0, 0, 0, 0)
    fill.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
    fill.BorderSizePixel = 0
    fill.Parent = slider
    
    local handle = Instance.new("TextButton")
    handle.Size = UDim2.new(0, 15, 0, 15)
    handle.Position = UDim2.new((currentValue - minValue) / (maxValue - minValue), -7, 0, -2)
    handle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    handle.Text = ""
    handle.Parent = slider
    
    local dragging = false
    
    handle.MouseButton1Down:Connect(function()
        dragging = true
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    
    RunService.RenderStepped:Connect(function()
        if dragging then
            local mousePos = UserInputService:GetMouseLocation()
            local absolutePosition = slider.AbsolutePosition
            local absoluteSize = slider.AbsoluteSize
            local relativeX = math.clamp((mousePos.X - absolutePosition.X) / absoluteSize.X, 0, 1)
            local value = math.floor(minValue + relativeX * (maxValue - minValue))
            fill.Size = UDim2.new(relativeX, 0, 1, 0)
            handle.Position = UDim2.new(relativeX, -7, 0, -2)
            sliderText.Text = name .. ": " .. value
            callback(value)
        end
    end)
    
    return sliderFrame
end

-- Функція для створення кнопок вибору частини тіла
function createPartButton(name, xPosition, yPosition, currentPart, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0.3, -5, 0, 25)
    button.Position = UDim2.new(xPosition, 0, 0, yPosition)
    button.BackgroundColor3 = (settings.legit.aimbot.targetPart == name) and Color3.fromRGB(0, 120, 215) or Color3.fromRGB(60, 60, 60)
    button.Text = name
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.Font = Enum.Font.SourceSans
    button.TextSize = 14
    button.Parent = menuFrame
    
    button.MouseButton1Click:Connect(function()
        callback(name)
    end)
    
    return button
end

-- Функція для оновлення меню
function updateMenu()
    -- Очищаємо меню
    for _, child in pairs(menuFrame:GetChildren()) do
        if child ~= title and child:IsA("Frame") then
            child:Destroy()
        end
    end
    
    -- Оновлюємо заголовок
    title.Text = "Cheat Menu - " .. menu.currentTab
    
    local yOffset = 40
    
    if menu.currentTab == "Legit" then
        createToggle("Aimbot", yOffset, settings.legit.aimbot.enabled, function(value)
            settings.legit.aimbot.enabled = value
        end)
        yOffset = yOffset + 40
        
        createSlider("Smoothness", yOffset, 1, 10, settings.legit.aimbot.smoothness, function(value)
            settings.legit.aimbot.smoothness = value
        end)
        yOffset = yOffset + 60
        
        createSlider("FOV", yOffset, 10, 200, settings.legit.aimbot.fov, function(value)
            settings.legit.aimbot.fov = value
        end)
        yOffset = yOffset + 60
        
        createToggle("Visible Check", yOffset, settings.legit.aimbot.visibleCheck, function(value)
            settings.legit.aimbot.visibleCheck = value
        end)
        yOffset = yOffset + 40
        
        createToggle("Team Check", yOffset, settings.legit.aimbot.teamCheck, function(value)
            settings.legit.aimbot.teamCheck = value
        end)
        yOffset = yOffset + 40
        
        -- Додаємо кнопки вибору частини тіла
        local partFrame = Instance.new("Frame")
        partFrame.Size = UDim2.new(1, -20, 0, 30)
        partFrame.Position = UDim2.new(0, 10, 0, yOffset)
        partFrame.BackgroundTransparency = 1
        partFrame.Parent = menuFrame
        
        createPartButton("Head", 0, 0, settings.legit.aimbot.targetPart, function(part)
            settings.legit.aimbot.targetPart = part
            updateMenu()
        end)
        
        createPartButton("Torso", 0.33, 0, settings.legit.aimbot.targetPart, function(part)
            settings.legit.aimbot.targetPart = part
            updateMenu()
        end)
        
        createPartButton("Legs", 0.66, 0, settings.legit.aimbot.targetPart, function(part)
            settings.legit.aimbot.targetPart = part
            updateMenu()
        end)
        
    elseif menu.currentTab == "Visual" then
        createToggle("ESP", yOffset, settings.visual.esp.enabled, function(value)
            settings.visual.esp.enabled = value
        end)
        yOffset = yOffset + 40
        
        createToggle("Box ESP", yOffset, settings.visual.esp.box, function(value)
            settings.visual.esp.box = value
        end)
        yOffset = yOffset + 40
        
        createToggle("Name ESP", yOffset, settings.visual.esp.name, function(value)
            settings.visual.esp.name = value
        end)
        yOffset = yOffset + 40
        
        createToggle("Health ESP", yOffset, settings.visual.esp.health, function(value)
            settings.visual.esp.health = value
        end)
        yOffset = yOffset + 40
        
        createToggle("Health Bar", yOffset, settings.visual.esp.healthBar, function(value)
            settings.visual.esp.healthBar = value
        end)
        yOffset = yOffset + 40
        
        createToggle("Distance ESP", yOffset, settings.visual.esp.distance, function(value)
            settings.visual.esp.distance = value
        end)
        yOffset = yOffset + 40
        
        createToggle("Hitbox", yOffset, settings.visual.hitbox.enabled, function(value)
            settings.visual.hitbox.enabled = value
        end)
        
    elseif menu.currentTab == "Misc" then
        createToggle("Fly (F)", yOffset, settings.misc.fly.enabled, function(value)
            settings.misc.fly.enabled = value
            if value then
                toggleFly()
            else
                toggleFly()
            end
        end)
        yOffset = yOffset + 40
        
        createSlider("Fly Speed", yOffset, 10, 100, settings.misc.fly.speed, function(value)
            settings.misc.fly.speed = value
        end)
        yOffset = yOffset + 60
        
        createToggle("Speed (G)", yOffset, settings.misc.speed.enabled, function(value)
            settings.misc.speed.enabled = value
            if value then
                toggleSpeed()
            else
                toggleSpeed()
            end
        end)
        yOffset = yOffset + 40
        
        createSlider("Speed Multiplier", yOffset, 1, 5, settings.misc.speed.multiplier, function(value)
            settings.misc.speed.multiplier = value
        end)
        yOffset = yOffset + 60
        
        createToggle("Noclip (V)", yOffset, settings.misc.noclip.enabled, function(value)
            settings.misc.noclip.enabled = value
            if value then
                toggleNoclip()
            else
                toggleNoclip()
            end
        end)
    end
end

-- Кнопки для перемикання вкладок
local tabButtons = {}
for i, tabName in ipairs(menu.tabs) do
    local tabButton = Instance.new("TextButton")
    tabButton.Size = UDim2.new(1/#menu.tabs, 0, 0, 30)
    tabButton.Position = UDim2.new((i-1)/#menu.tabs, 0, 0, 30)
    tabButton.BackgroundColor3 = menu.currentTab == tabName and Color3.fromRGB(80, 80, 80) or Color3.fromRGB(60, 60, 60)
    tabButton.Text = tabName
    tabButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    tabButton.Font = Enum.Font.SourceSans
    tabButton.TextSize = 16
    tabButton.Parent = menuFrame
    
    tabButton.MouseButton1Click:Connect(function()
        menu.currentTab = tabName
        updateMenu()
        for _, button in pairs(tabButtons) do
            button.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        end
        tabButton.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
    end)
    
    tabButtons[tabName] = tabButton
end

-- Кнопка згортання/розгортання меню
local toggleButton = Instance.new("TextButton")
toggleButton.Size = UDim2.new(0, 30, 0, 30)
toggleButton.Position = UDim2.new(1, -30, 0, 0)
toggleButton.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
toggleButton.Text = "-"
toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleButton.Font = Enum.Font.SourceSansBold
toggleButton.TextSize = 18
toggleButton.Parent = menuFrame

toggleButton.MouseButton1Click:Connect(function()
    menu.visible = not menu.visible
    menuFrame.Visible = menu.visible
    toggleButton.Text = menu.visible and "-" or "+"
end)

-- Гарячі клавіші
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == menu.key then
        menu.visible = not menu.visible
        menuFrame.Visible = menu.visible
        toggleButton.Text = menu.visible and "-" or "+"
    elseif input.KeyCode == settings.misc.fly.key then
        toggleFly()
    elseif input.KeyCode == settings.misc.speed.key then
        toggleSpeed()
    elseif input.KeyCode == settings.misc.noclip.key then
        toggleNoclip()
    end
end)

-- Основний цикл оновлення
RunService.RenderStepped:Connect(function()
    updateHitboxes()
end)

-- Ініціалізація меню
updateMenu()

print("AIM + ESP + HITBOX + FLY + SPEED завантажено!")
print("Клавіші керування:")
print("RightControl - відкрити/закрити меню")
print("F - увімкн./вимкн. політ")
print("G - увімкн./вимкн. швидкість")
print("V - увімкн./вимкн. ноукліп")
print("ПКМ - аімбот")
print("Вибір частини тіла для аімбота: Head/Torso/Legs")
