local OrionLib = loadstring(game:HttpGet("https://pastebin.com/raw/9F6vPJWN"))()

local Window = OrionLib:MakeWindow({
    Name = "ZyneyHub | Emergency Hamburg v1.1 (BETA)",
    HidePremium = false,
    SaveConfig = true,
    ConfigFolder = "ZyneyHub",
    IntroEnabled = true,
    IntroText = "Loading ZyneyHub",
    IntroIcon = "rbxassetid://124268531295597",
    Icon = "rbxassetid://124268531295597"
})

OrionLib:MakeNotification({
    Name = "Welcome",
    Content = "The script is loading thank you for using ZyneyHub!",
    Image = "rbxassetid://124268531295597",
    Time = 5
})

local Tab = Window:MakeTab({
    Name = "Aimbot",
    Icon = "rbxassetid://131037496949366",
    PremiumOnly = false
})

local Section = Tab:AddSection({
    Name = "Aimbot"
})

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local aimEnabled = false
local bindActive = false
local teamCheckEnabled = true
local SMOOTHING = 0.18
local MAX_SCREEN_DIST = 200
local AIM_AT_HEAD = true

local function isValidTarget(player)
    if player == LocalPlayer then return false end
    local char = player.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildWhichIsA("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return false end

    if teamCheckEnabled and LocalPlayer.Team and player.Team and LocalPlayer.Team == player.Team then
        return false
    end

    return true
end

local function getTargetPoint(player)
    local char = player.Character
    if not char then return nil end
    if AIM_AT_HEAD then
        local head = char:FindFirstChild("Head")
        if head then return head.Position end
    end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then return hrp.Position end
    return nil
end

local function getClosestTargetToCrosshair()
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local best, bestDist = nil, MAX_SCREEN_DIST
    for _, pl in ipairs(Players:GetPlayers()) do
        if isValidTarget(pl) then
            local point = getTargetPoint(pl)
            if point then
                local screenPos, onScreen = Camera:WorldToScreenPoint(point)
                if onScreen then
                    local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if dist < bestDist then
                        bestDist = dist
                        best = pl
                    end
                end
            end
        end
    end
    return best
end

Tab:AddToggle({
    Name = "Aim Assist",
    Default = false,
    Callback = function(value)
        aimEnabled = value
        if not aimEnabled then bindActive = false end
    end
})

Tab:AddBind({
    Name = "Aim Key",
    Default = Enum.KeyCode.E,
    Hold = false,
    Callback = function(arg)
        if not aimEnabled then return end
        bindActive = not bindActive
    end
})

Tab:AddSlider({
    Name = "Aim Smoothness",
    Min = 0,
    Max = 1,
    Default = SMOOTHING,
    Increment = 0.01,
    Color = Color3.fromRGB(123, 182, 232), -- <-- Farbe des Sliders hier ändern
    Callback = function(value)
        SMOOTHING = math.clamp(value, 0, 1)
    end
})

Tab:AddToggle({
    Name = "Team Check",
    Default = true,
    Callback = function(value)
        teamCheckEnabled = value
    end
})

RunService.RenderStepped:Connect(function()
    if not aimEnabled or not bindActive then return end
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then return end

    local target = getClosestTargetToCrosshair()
    if not target then return end

    local targetPoint = getTargetPoint(target)
    if not targetPoint then return end

    local camPos = Camera.CFrame.Position
    local desiredCF = CFrame.new(camPos, targetPoint)
    Camera.CFrame = Camera.CFrame:Lerp(desiredCF, SMOOTHING)
end)

Tab:AddParagraph("How Aimbot works:",
    "For example, if you press your keybind, your player automatically aims at the next player; it depends on which functions you have enabled.")

local Tab = Window:MakeTab({
    Name = "Esp",
    Icon = "rbxassetid://118753826486219",
    PremiumOnly = false
})

local Section = Tab:AddSection({
    Name = "Esp"
})

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- Einstellungen
local settings = {
    showName = false,
    showWanted = false,
    showJob = false,
    showPosition = false,
    showDistance = false
}

-- ESP Verwaltung
local espGuis = {}
local cleanupInterval = 5 -- Sekunden zwischen Cleanups
local lastCleanup = os.time()

-- Cache für häufig genutzte Werte
local playerCache = {}

-- Optimierte Funktion zum Erstellen/Updaten von ESP
local function updateESP(player)
    if not player or not player.Character then return end

    local character = player.Character
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    -- BillboardGui erstellen falls nicht vorhanden
    if not espGuis[player] then
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "ESP_" .. player.Name
        billboard.Adornee = hrp
        billboard.Size = UDim2.new(0, 200, 0, 60)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.MaxDistance = 200 -- Begrenze Sichtbarkeitsdistanz

        local textLabel = Instance.new("TextLabel")
        textLabel.Size = UDim2.new(1, 0, 1, 0)
        textLabel.BackgroundTransparency = 1
        textLabel.TextScaled = false -- Bessere Performance als TextScaled
        textLabel.TextSize = 14
        textLabel.Font = Enum.Font.SourceSansBold
        textLabel.TextYAlignment = Enum.TextYAlignment.Top
        textLabel.TextXAlignment = Enum.TextXAlignment.Center
        textLabel.TextStrokeTransparency = 0.5
        textLabel.RichText = true
        textLabel.Parent = billboard

        billboard.Parent = workspace
        espGuis[player] = { billboard = billboard, label = textLabel }
    end

    -- Text nur aktualisieren wenn nötig
    local espData = espGuis[player]
    local textLines = {}
    local currentTime = os.clock()

    -- Cache für Player-Daten
    if not playerCache[player] then
        playerCache[player] = {
            lastUpdate = 0,
            cachedText = "",
            teamName = player.Team and player.Team.Name or "No Team"
        }
    end

    local cache = playerCache[player]

    -- Nur alle 0.1 Sekunden updaten (statt jedes Frame)
    if currentTime - cache.lastUpdate < 0.1 then
        return
    end

    -- Text zusammenbauen
    if settings.showName then
        table.insert(textLines, "<font color=\"#FFFFFF\">" .. player.Name .. "</font>")
    end

    if settings.showWanted then
        local isWanted = hrp:GetAttribute("IsWanted")
        if isWanted then
            table.insert(textLines, "<font color=\"#FF0000\">Wanted</font>")
        end
    end

    if settings.showJob then
        table.insert(textLines, "<font color=\"#ADD8E6\">[Team] " .. cache.teamName .. "</font>")
    end

    if settings.showPosition then
        local pos = hrp.Position
        table.insert(textLines,
            string.format("<font color=\"#FFFFFF\">Pos: %.0f, %.0f, %.0f</font>", pos.X, pos.Y, pos.Z))
    end

    if settings.showDistance and LocalPlayer.Character then
        local localHrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if localHrp then
            local distance = (hrp.Position - localHrp.Position).Magnitude
            table.insert(textLines, string.format("<font color=\"#FFFF00\">Dist: %.0f studs</font>", distance))
        end
    end

    local newText = table.concat(textLines, "\n")

    -- Nur aktualisieren wenn sich Text geändert hat
    if newText ~= cache.cachedText then
        espData.label.Text = newText
        cache.cachedText = newText
    end

    cache.lastUpdate = currentTime
end

-- Bereinige nicht mehr benötigte ESPs
local function cleanupESPs()
    local currentTime = os.time()
    if currentTime - lastCleanup < cleanupInterval then return end

    for player, espData in pairs(espGuis) do
        if not Players:FindFirstChild(player.Name) or not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
            if espData.billboard then
                espData.billboard:Destroy()
            end
            espGuis[player] = nil
            playerCache[player] = nil
        end
    end

    lastCleanup = currentTime
end

-- Haupt-Update Loop mit optimierter Frequenz
local updateConnection
local function updateESPLoop()
    if updateConnection then
        updateConnection:Disconnect()
    end

    -- Nur laufen lassen wenn mindestens eine Einstellung aktiv ist
    local anySettingEnabled = settings.showName or settings.showWanted or settings.showJob or settings.showPosition or
        settings.showDistance

    if anySettingEnabled then
        updateConnection = RunService.Heartbeat:Connect(function()
            -- Reduzierte Update-Frequenz
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    updateESP(player)
                end
            end
            cleanupESPs()
        end)
    else
        -- Alles cleanup wenn nichts aktiv ist
        for player, espData in pairs(espGuis) do
            if espData.billboard then
                espData.billboard:Destroy()
            end
        end
        espGuis = {}
        playerCache = {}
    end
end

-- Player Events
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        wait(1) -- Kurz warten bis Character geladen ist
        if settings.showName or settings.showWanted or settings.showJob or settings.showPosition or settings.showDistance then
            updateESP(player)
        end
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    if espGuis[player] then
        espGuis[player].billboard:Destroy()
        espGuis[player] = nil
        playerCache[player] = nil
    end
end)

-- Originale Toggle Funktionen
Tab:AddToggle({
    Name = "Show Name",
    Default = false,
    Callback = function(Value)
        settings.showName = Value
        updateESPLoop()
    end
})

Tab:AddToggle({
    Name = "Show IsWanted",
    Default = false,
    Callback = function(Value)
        settings.showWanted = Value
        updateESPLoop()
    end
})

Tab:AddToggle({
    Name = "Show Job/Team",
    Default = false,
    Callback = function(Value)
        settings.showJob = Value
        updateESPLoop()
    end
})

Tab:AddToggle({
    Name = "Show Position",
    Default = false,
    Callback = function(Value)
        settings.showPosition = Value
        updateESPLoop()
    end
})

Tab:AddToggle({
    Name = "Show Distance",
    Default = false,
    Callback = function(Value)
        settings.showDistance = Value
        updateESPLoop()
    end
})

Tab:AddParagraph("Esp how does it work:",
    "If they have the toggle on, all players nearby will be shown to them with names.")

local Tab = Window:MakeTab({
    Name = "CarMods",
    Icon = "rbxassetid://116168291641514",
    PremiumOnly = false
})



local Section = Tab:AddSection({
    Name = "Car"
})



Tab:AddButton({
    Name = "Sit in car",
    Callback = function()
        local player = game.Players.LocalPlayer
        local vehicle = workspace:FindFirstChild("Vehicles") and workspace.Vehicles:FindFirstChild(player.Name)
        local character = player.Character or player.CharacterAdded:Wait()

        if vehicle and character then
            local humanoid = character:FindFirstChildWhichIsA("Humanoid")
            local driveSeat = vehicle:FindFirstChild("DriveSeat")
            if humanoid and driveSeat and humanoid.SeatPart ~= driveSeat then
                driveSeat:Sit(humanoid)
            end
        end
    end
})

Tab:AddButton({
    Name = "Get out car",
    Callback = function()
        local player = game.Players.LocalPlayer
        local character = player.Character or player.CharacterAdded:Wait()
        local humanoid = character:FindFirstChildWhichIsA("Humanoid")
        local vehicle = workspace:FindFirstChild("Vehicles") and workspace.Vehicles:FindFirstChild(player.Name)
        if not humanoid or not vehicle then return end

        local driveSeat = vehicle:FindFirstChild("DriveSeat")
        if not driveSeat then return end

        if humanoid.SeatPart == driveSeat then
            humanoid.Sit = false
        else
            driveSeat:Sit(humanoid)
        end
    end
})




local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer
local flightEnabled = false
local flightSpeed = 2
local buttonLabel = script.Parent
local toggleObj

local Knockback = {
    Strength = 120,
    Upward = 80,
    Duration = 0.25,
    Cooldown = 1.0,
    UseVectorForce = true,
}

local knockbackCooldowns = {}

local function updateUI()
    if buttonLabel and (buttonLabel:IsA("TextButton") or buttonLabel:IsA("TextLabel")) then
        buttonLabel.Text = ("Car Fly: %s"):format(flightEnabled and "ON" or "OFF")
    end

    if toggleObj and typeof(toggleObj.Set) == "function" then
        pcall(toggleObj.Set, toggleObj, flightEnabled)
    end
end

local function sitInCar()
    local player = LP
    local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(player.Name)
    local character = player.Character or player.CharacterAdded:Wait()

    if vehicle and character then
        local humanoid = character:FindFirstChildWhichIsA("Humanoid")
        local driveSeat = vehicle:FindFirstChild("DriveSeat")

        if humanoid and driveSeat and humanoid.SeatPart ~= driveSeat then
            driveSeat:Sit(humanoid)
        end
    end
end

local function applyKnockbackToCharacter(hitChar, sourcePart)
    if not hitChar then return end
    local player = Players:GetPlayerFromCharacter(hitChar)
    if not player then return end
    if player == LP then return end

    local hrp = hitChar:FindFirstChild("HumanoidRootPart")
    if not hrp or not hrp:IsA("BasePart") then return end

    local now = tick()
    local cd = knockbackCooldowns[player] or 0
    if now < cd then return end
    knockbackCooldowns[player] = now + Knockback.Cooldown

    local dirVector = (hrp.Position - sourcePart.Position)
    if dirVector.Magnitude <= 0.001 then
        dirVector = (hrp.CFrame.LookVector)
    end
    local horizontalDir = Vector3.new(dirVector.X, 0, dirVector.Z).Unit
    if not horizontalDir or horizontalDir.Magnitude == 0 then
        horizontalDir = Vector3.new(0, 0, 1)
    end

    local forceVec = horizontalDir * Knockback.Strength + Vector3.new(0, Knockback.Upward, 0)

    local createdForce
    local bond = nil

    if Knockback.UseVectorForce then
        local attachment = hrp:FindFirstChild("KnockbackAttachment_Forcescript")
        if not attachment then
            attachment = Instance.new("Attachment")
            attachment.Name = "KnockbackAttachment_Forcescript"
            attachment.Parent = hrp
            attachment.Position = Vector3.new(0, 0, 0)
        end

        local vf = hrp:FindFirstChild("Knockback_VectorForce_Forcescript")
        if vf and vf:IsA("VectorForce") then
            vf:Destroy()
        end

        vf = Instance.new("VectorForce")
        vf.Name = "Knockback_VectorForce_Forcescript"
        vf.Force = forceVec * hrp.AssemblyMass
        vf.Attachment0 = attachment
        vf.Parent = hrp

        createdForce = vf

        task.delay(Knockback.Duration, function()
            if vf and vf.Parent then
                vf:Destroy()
            end
            if attachment and attachment.Parent then
                local other = attachment:GetChildren()
                local hasVectorForce = false
                for _, c in ipairs(other) do
                    if c:IsA("VectorForce") then
                        hasVectorForce = true
                        break
                    end
                end
                if not hasVectorForce then
                    attachment:Destroy()
                end
            end
        end)
    else
        local bv = Instance.new("BodyVelocity")
        bv.Name = "Knockback_BodyVelocity_Forcescript"
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.Velocity = forceVec
        bv.Parent = hrp

        createdForce = bv

        task.delay(Knockback.Duration, function()
            if bv and bv.Parent then
                bv:Destroy()
            end
        end)
    end
end

local function setupVehicleKnockback(vehicle)
    if not vehicle or not vehicle:IsA("Model") then return end
    if vehicle:GetAttribute("KnockbackSetup") then return end
    vehicle:SetAttribute("KnockbackSetup", true)

    for _, part in ipairs(vehicle:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Touched:Connect(function(hit)
                local hitChar = hit and hit.Parent
                if hitChar and hitChar:FindFirstChild("Humanoid") then
                    pcall(applyKnockbackToCharacter, hitChar, part)
                end
            end)
        end
    end
end

local function setFlight(state)
    if flightEnabled == state then return end
    flightEnabled = state
    updateUI()
    print("Car Fly:", flightEnabled and "ON" or "OFF")

    if flightEnabled then
        sitInCar()
    end
end

local function toggleFlight()
    setFlight(not flightEnabled)
end

toggleObj = Tab:AddToggle({
    Name = "Car Fly",
    Default = false,
    Callback = setFlight
})

Tab:AddSlider({
    Name = "Fly Speed",
    Min = 1,
    Max = 10,
    Default = flightSpeed,
    Color = Color3.fromRGB(255, 255, 255),
    Increment = 1,
    ValueName = "Studs/s",
    Callback = function(Value)
        flightSpeed = Value
        print("Fly Speed:", flightSpeed)
    end
})

if buttonLabel and buttonLabel:IsA("TextButton") then
    buttonLabel.MouseButton1Up:Connect(toggleFlight)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    -- NUR X schaltet den Car Fly um
    if input.KeyCode == Enum.KeyCode.X then
        toggleFlight()
    end
end)

spawn(function()
    while true do
        if flightEnabled then
            setFlight(false)
            task.wait(0.5)
            setFlight(true)
        end
        task.wait(5)
    end
end)

RunService.RenderStepped:Connect(function()
    if not flightEnabled then return end

    local char = LP.Character
    if not char then return end

    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not humanoid.Sit then return end

    local seat = humanoid.SeatPart
    if not seat or seat.Name ~= "DriveSeat" then return end

    local vehicle = seat.Parent
    if not vehicle then return end

    if not vehicle.PrimaryPart then
        vehicle.PrimaryPart = seat
    end

    if not vehicle:GetAttribute("KnockbackSetup") then
        setupVehicleKnockback(vehicle)
    end

    local cam = workspace.CurrentCamera
    local lookVector = cam.CFrame.LookVector
    local pos = vehicle.PrimaryPart.Position

    local dir = Vector3.new(
        (UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0),
        (UserInputService:IsKeyDown(Enum.KeyCode.E) and 0.5 or 0) -
        (UserInputService:IsKeyDown(Enum.KeyCode.Q) and 0.5 or 0),
        (UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
    )

    local targetCFrame = CFrame.new(pos, pos + lookVector) * CFrame.new(dir * flightSpeed)
    vehicle:SetPrimaryPartCFrame(vehicle.PrimaryPart.CFrame:Lerp(targetCFrame, 0.5))

    if seat and seat:IsA("BasePart") then
        seat.AssemblyLinearVelocity = Vector3.zero
        seat.AssemblyAngularVelocity = Vector3.zero
    end
end)


local Section = Tab:AddSection({
    Name = "Car Misc"
})


local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local toggleEnabled = false


Tab:AddToggle({
    Name = "Inf Health",
    Default = false,
    Callback = function(Value)
        toggleEnabled = Value
        print("Toggle is now:", Value)
    end
})

RunService.Heartbeat:Connect(function()
    if toggleEnabled then
        local vehicle = workspace.Vehicles:FindFirstChild(player.Name)
        if vehicle then
            vehicle:SetAttribute("currentHealth", 9999)
            vehicle:SetAttribute("currentFuel", 9999)
        end
    end
end)

local toggleFuel = false

Tab:AddToggle({
    Name = "Inf Fuel",
    Default = false,
    Callback = function(Value)
        toggleFuel = Value
        print("Toggle is now:", Value)
    end
})

RunService.Heartbeat:Connect(function()
    if toggleFuel then
        local vehicle = workspace.Vehicles:FindFirstChild(player.Name)
        if vehicle then
            vehicle:SetAttribute("currentFuel", 9999)
        end
    end
end)

local Section = Tab:AddSection({
    Name = "Tuning"
})

Tab:AddSlider({
    Name = "Brakes Level",
    Min = 0,
    Max = 6,
    Default = 3,
    Color = Color3.fromRGB(255, 255, 255),
    Increment = 1,
    ValueName = "level",
    Callback = function(Value)
        local vehicle = workspace.Vehicles:FindFirstChild(player.Name)
        if vehicle then
            vehicle:SetAttribute("brakesLevel", Value)
        end
        print("Brakes Level set to:", Value)
    end
})

Tab:AddSlider({
    Name = "Engine Level",
    Min = 0,
    Max = 6,
    Default = 3,
    Color = Color3.fromRGB(255, 255, 255),
    Increment = 1,
    ValueName = "level",
    Callback = function(Value)
        local vehicle = workspace.Vehicles:FindFirstChild(player.Name)
        if vehicle then
            vehicle:SetAttribute("engineLevel", Value)
        end
        print("Engine Level set to:", Value)
    end
})

Tab:AddSlider({
    Name = "Armor Level",
    Min = 0,
    Max = 6,
    Default = 3,
    Color = Color3.fromRGB(255, 255, 255),
    Increment = 1,
    ValueName = "level",
    Callback = function(Value)
        local vehicle = workspace.Vehicles:FindFirstChild(player.Name)
        if vehicle then
            vehicle:SetAttribute("armorLevel", Value)
        end
        print("Armor Level set to:", Value)
    end
})



Tab:AddButton({
    Name = "Sit in car",
    Callback = sitInCar
})

local Tab = Window:MakeTab({
    Name = "GunMods",
    Icon = "rbxassetid://73683159789345",
    PremiumOnly = false
})

local Section = Tab:AddSection({
    Name = "Rapid Fire"
})

local Tab = Window:MakeTab({
    Name = "Teleports",
    Icon = "rbxassetid://104519326129385",
    PremiumOnly = false
})

Tab:AddParagraph("Warning!", "The teleport is currently detected use it at you own risk")

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")

local Config = {
    Speed = 200,
    StopTime = 6,
    TurnSmoothness = 0.1,
    StopDistance = 8,
    MaxTurnAngle = 1
}

local Route = {
    Vector3.new(-986.55, 5.22, -1521.37),
    Vector3.new(489.79, 10.17, -1522.74),
    Vector3.new(-1002.26, 10.18, -1562.80),
    Vector3.new(-1102.22, 10.19, -235.92),
    Vector3.new(-1438.85, 10.19, 790.13),
    Vector3.new(-1105.36, 22.36, 800.63),
    Vector3.new(-1527.89, 10.18, 2732.94),
    Vector3.new(-875.26, 10.17, 2733.40),
    Vector3.new(-330.53, 10.18, 3610.08),
    Vector3.new(-878.68, 10.18, 2694.42),
    Vector3.new(-1558.99, 10.19, 2694.58)
}

local function ensurePlayerInVehicle(vehicle)
    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    if not vehicle or not character then return end

    local humanoid = character:FindFirstChildWhichIsA("Humanoid")
    local driveSeat = vehicle:FindFirstChild("DriveSeat")
    if humanoid and driveSeat and humanoid.SeatPart ~= driveSeat then
        driveSeat:Sit(humanoid)
    end
end

local function smoothLookAt(currentPos, targetPos, currentCFrame, smoothness)
    local direction = (targetPos - currentPos)
    if direction.Magnitude < 0.01 then
        return currentCFrame
    end

    local targetCFrame = CFrame.lookAt(currentPos, targetPos)
    return currentCFrame:Lerp(targetCFrame, smoothness)
end

Tab:AddButton({
    Name = "Car Boost",
    Callback = function()
        local vehicleFolder = Workspace:FindFirstChild("Vehicles")
        if not vehicleFolder then
            warn("Ordner 'Vehicles' nicht gefunden.")
            return
        end

        local vehicle = vehicleFolder:FindFirstChild(LocalPlayer.Name)
        if not vehicle then
            warn("Kein Fahrzeug gefunden.")
            return
        end

        local driveSeat = vehicle:FindFirstChild("DriveSeat")
        if not driveSeat then
            warn("Kein DriveSeat gefunden.")
            return
        end

        print("")

        task.spawn(function()
            for i, targetPos in ipairs(Route) do
                print(("➡️ Fahre zu Stop %d: %s"):format(i, tostring(targetPos)))

                local stopReached = false
                local lastPosition = driveSeat.Position

                while driveSeat and driveSeat.Parent and not stopReached do
                    ensurePlayerInVehicle(vehicle)

                    local currentPos = driveSeat.Position
                    local direction = (targetPos - currentPos)
                    local distance = direction.Magnitude

                    if distance < Config.StopDistance then
                        print("", i, "", Config.StopTime, "Sekunden.")

                        driveSeat.AssemblyLinearVelocity = Vector3.zero
                        driveSeat.AssemblyAngularVelocity = Vector3.zero

                        task.wait(Config.StopTime)
                        stopReached = true
                        break
                    end

                    local currentCFrame = driveSeat.CFrame
                    local smoothCFrame = smoothLookAt(currentPos, targetPos, currentCFrame, Config.TurnSmoothness)

                    local _, currentY, _ = currentCFrame:ToEulerAnglesYXZ()
                    local _, targetY, _ = smoothCFrame:ToEulerAnglesYXZ()

                    local angleDiff = targetY - currentY
                    if angleDiff > math.pi then
                        angleDiff = angleDiff - 2 * math.pi
                    elseif angleDiff < -math.pi then
                        angleDiff = angleDiff + 2 * math.pi
                    end

                    local smoothY = currentY + (angleDiff * Config.TurnSmoothness)
                    local newCFrame = CFrame.new(currentPos) * CFrame.Angles(0, smoothY, 0)

                    local moveDirection = newCFrame.LookVector
                    local velocity = moveDirection * Config.Speed

                    driveSeat.AssemblyLinearVelocity = velocity

                    local currentRot = driveSeat.CFrame - driveSeat.CFrame.Position
                    local targetRot = newCFrame - newCFrame.Position
                    local rotDifference = targetRot - currentRot

                    local _, rotY, _ = rotDifference:ToEulerAnglesYXZ()
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, rotY * 5, 0)

                    RunService.Heartbeat:Wait()
                end

                task.wait(0.5)
            end

            if driveSeat and driveSeat.Parent then
                driveSeat.AssemblyLinearVelocity = Vector3.zero
                driveSeat.AssemblyAngularVelocity = Vector3.zero
            end

            print("")
        end)
    end
})




local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local Config = {
    Speed = 250
}

local function ensurePlayerInVehicle(vehicle)
    local character = LocalPlayer.Character
    if not character or not vehicle then return end

    local humanoid = character:FindFirstChildWhichIsA("Humanoid")
    local driveSeat = vehicle:FindFirstChild("DriveSeat")

    if humanoid and driveSeat and humanoid.SeatPart ~= driveSeat then
        driveSeat:Sit(humanoid)
    end
end

-- SaveZone 1
Tab:AddButton({
    Name = "SaveZone 1",
    Callback = function()
        local targetPos = Vector3.new(1367.51, -35.86, 3510.83)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)

        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            -- ERST NACH OBEN
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude

                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            -- OBEN BLEIBEN und zur X/Z Koordinate bewegen
            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude

                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            -- RUNTER zur endgültigen Position
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude

                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

-- TUNER mit SaveZone System
Tab:AddButton({
    Name = "Tuner",
    Callback = function()
        local targetPos = Vector3.new(-1511.446533203125, 5.223511695861816, 125.05514526367188)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)

        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

-- TO PLAYER System
local function getPlayerNames()
    local names = {}
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(names, player.Name)
        end
    end
    return names
end

local PlayerDropdown = Tab:AddDropdown({
    Name = "To Player",
    Default = "Spieler wählen",
    Options = getPlayerNames(),
    Callback = function(selectedName)
        local targetPlayer = Players:FindFirstChild(selectedName)
        if not targetPlayer or not targetPlayer.Character or not targetPlayer.Character:FindFirstChild("HumanoidRootPart") then
            return
        end

        local targetPos = targetPlayer.Character.HumanoidRootPart.Position
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

Players.PlayerAdded:Connect(function()
    PlayerDropdown:Refresh(getPlayerNames(), true)
end)

Players.PlayerRemoving:Connect(function()
    PlayerDropdown:Refresh(getPlayerNames(), true)
end)

-- NEAREST VENDING MACHINE
Tab:AddButton({
    Name = "Nearest VendingMaschine",
    Callback = function()
        local vendingFolder = Workspace:FindFirstChild("Robberies") and
            Workspace.Robberies:FindFirstChild("VendingMachines")
        if not vendingFolder then return end

        local character = LocalPlayer.Character
        if not character or not character:FindFirstChild("HumanoidRootPart") then return end
        local hrp = character.HumanoidRootPart

        local closestMachine = nil
        local shortestDist = math.huge
        for _, machine in ipairs(vendingFolder:GetChildren()) do
            if machine:FindFirstChild("Main") and machine.Main:IsA("BasePart") then
                local dist = (machine.Main.Position - hrp.Position).Magnitude
                if dist < shortestDist then
                    shortestDist = dist
                    closestMachine = machine
                end
            end
        end

        if not closestMachine then return end
        local targetPos = closestMachine.Main.Position + Vector3.new(0, 5, 0)

        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

-- NEAREST DEALER
Tab:AddButton({
    Name = "Nearest Dealer",
    Callback = function()
        local character = LocalPlayer.Character
        if not character or not character:FindFirstChild("HumanoidRootPart") then return end
        local hrp = character.HumanoidRootPart

        local dealersFolder = Workspace:FindFirstChild("Dealers")
        if not dealersFolder then return end

        local closestDealer = nil
        local shortestDist = math.huge
        for _, dealer in ipairs(dealersFolder:GetChildren()) do
            if dealer:FindFirstChild("Head") then
                local dist = (dealer.Head.Position - hrp.Position).Magnitude
                if dist < shortestDist then
                    shortestDist = dist
                    closestDealer = dealer.Head
                end
            end
        end

        if not closestDealer then return end
        local targetPos = closestDealer.Position + Vector3.new(0, 5, 0)

        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

-- SECTIONS
local Section = Tab:AddSection({
    Name = "Main"
})

local Section2 = Tab:AddSection({
    Name = "Robbaries"
})

-- JUWELIER
Tab:AddButton({
    Name = "Juwelier",
    Callback = function()
        local targetPos = Vector3.new(-426.16, 5.66, 3524.05)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)

        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

-- GAS N GO
Tab:AddButton({
    Name = "Gas n Go",
    Callback = function()
        local targetPos = Vector3.new(-1547.31, 5.60, 3809.94)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

-- ARES TANK
Tab:AddButton({
    Name = "Ares Tank",
    Callback = function()
        local targetPos = Vector3.new(-869.28, 5.60, 1507.59)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

-- TOOL SHOP
Tab:AddButton({
    Name = "Tool Shop",
    Callback = function()
        local targetPos = Vector3.new(-752.73, 5.60, 676.94)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

local Section3 = Tab:AddSection({
    Name = "Jobs"
})

-- POLICE
Tab:AddButton({
    Name = "Police",
    Callback = function()
        local targetPos = Vector3.new(-1678.01, 7.50, 2794.04)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

-- FIRESTATION
Tab:AddButton({
    Name = "Firestation",
    Callback = function()
        local targetPos = Vector3.new(-961.41, 5.47, 3895.91)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude
                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then moveDelta = direction end
                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})



local Tab = Window:MakeTab({
    Name = "Graphics",
    Icon = "rbxassetid://102918484699757",
    PremiumOnly = false
})

--[[
Name = <string> - The name of the tab.
Icon = <string> - The icon of the tab.
PremiumOnly = <bool> - Makes the tab accessible to Sirus Premium users only.
]]




local Tab = Window:MakeTab({
    Name = "Movement",
    Icon = "rbxassetid://118370617455568",
    PremiumOnly = false
})

local Section = Tab:AddSection({
    Name = "Speed Hack"
})

--[[
Name = <string> - The name of the section.
]]


local Player = game.Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")

local SpeedEnabled = false
local SpeedValue = 5

-- Slider
Tab:AddSlider({
    Name = "SpeedHack Speed 2x",
    Min = 0,
    Max = 8,
    Default = 2,
    Color = Color3.fromRGB(255, 255, 255),
    Increment = 2,
    ValueName = "Speed",
    Callback = function(Value)
        SpeedValue = Value
    end
})

-- Toggle
Tab:AddToggle({
    Name = "Speedhack",
    Default = false,
    Callback = function(Value)
        SpeedEnabled = Value
        if SpeedEnabled then
            -- Starte Loop
            task.spawn(function()
                while SpeedEnabled do
                    task.wait()
                    if Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then
                        local HRP = Player.Character.HumanoidRootPart
                        local moveDirection = Player.Character.Humanoid.MoveDirection
                        HRP.CFrame = HRP.CFrame + moveDirection * (SpeedValue / 10)
                    end
                end
            end)
        end
    end
})



local Section = Tab:AddSection({
    Name = "Player fly"
})

--[[
Name = <string> - The name of the section.
]]


local player = game:GetService("Players").LocalPlayer
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local flyingSpeed = 49
local isFlying = false

-- Fly-Funktionen
local attachment, alignPosition, alignOrientation

-- Flight Speed Slider hinzufügen
Tab:AddSlider({
    Name = "Flight Speed",
    Min = 0,
    Max = 60,
    Default = 20,
    Color = Color3.fromRGB(0, 120, 255),
    Increment = 5,
    ValueName = "Speed",
    Callback = function(Value)
        flyingSpeed = Value
        print("Flight Speed set to:", flyingSpeed)
    end
})

local function canFly()
    -- Spieler darf nicht fliegen, wenn er auf einem Sitz sitzt
    return player.Character and player.Character:FindFirstChild("Humanoid") and
        player.Character:FindFirstChild("Humanoid").SeatPart == nil
end

local function enableFly()
    if not canFly() or isFlying then return end

    local humanoidRootPart = player.Character:FindFirstChild("HumanoidRootPart")
    local humanoid = player.Character:FindFirstChild("Humanoid")

    attachment = Instance.new("Attachment", humanoidRootPart)

    alignPosition = Instance.new("AlignPosition")
    alignPosition.Attachment0 = attachment
    alignPosition.Mode = Enum.PositionAlignmentMode.OneAttachment
    alignPosition.MaxForce = 5000
    alignPosition.Responsiveness = 45
    alignPosition.Parent = humanoidRootPart

    alignOrientation = Instance.new("AlignOrientation")
    alignOrientation.Attachment0 = attachment
    alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
    alignOrientation.MaxTorque = 5000
    alignOrientation.Responsiveness = 45
    alignOrientation.Parent = humanoidRootPart

    humanoid.PlatformStand = true
    isFlying = true

    local lastPosition = humanoidRootPart.Position
    alignPosition.Position = lastPosition

    local function flyLoop()
        while isFlying do
            local moveDirection = Vector3.new()
            local camCFrame = workspace.CurrentCamera.CFrame

            if UserInputService:IsKeyDown(Enum.KeyCode.W) then
                moveDirection += camCFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then
                moveDirection -= camCFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then
                moveDirection -= camCFrame.RightVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then
                moveDirection += camCFrame.RightVector
            end

            if moveDirection.Magnitude > 0 then
                moveDirection = moveDirection.Unit
                local newPosition = lastPosition + (moveDirection * flyingSpeed * RunService.Heartbeat:Wait())
                alignPosition.Position = newPosition
                lastPosition = newPosition
            end

            alignOrientation.CFrame = CFrame.new(Vector3.new(), camCFrame.LookVector)
            RunService.Heartbeat:Wait()
        end
    end

    task.spawn(flyLoop)
end

local function disableFly()
    if not isFlying then return end

    isFlying = false
    local humanoid = player.Character and player.Character:FindFirstChild("Humanoid")
    if humanoid then
        humanoid.PlatformStand = false
    end
    if attachment then attachment:Destroy() end
    if alignPosition then alignPosition:Destroy() end
    if alignOrientation then alignOrientation:Destroy() end
end

-- GUI Button hinzufügen
Tab:AddButton({
    Name = "Fly",
    Callback = function()
        if isFlying then
            print("")
            disableFly()
        else
            print("")
            enableFly()
        end
    end
})



local Tab = Window:MakeTab({
    Name = "Police",
    Icon = "rbxassetid://89197383614322",
    PremiumOnly = false
})

local rs = game:GetService("ReplicatedStorage")
local player = game.Players.LocalPlayer

-- Initialisiere Character und HRP
local char = player.Character or player.CharacterAdded:Wait()
local hrp = char:WaitForChild("HumanoidRootPart")

_G.RadarFarmEnabled = false

-- Event-Listener für Character-Wechsel
player.CharacterAdded:Connect(function(newChar)
    char = newChar
    hrp = newChar:WaitForChild("HumanoidRootPart")
end)

local function startRadarFarm()
    local remote = rs:WaitForChild("8WX"):FindFirstChild("35b3ffbf-8881-4eba-aaa2-6d0ce8f8bf8b")
    if not remote then
        warn("RemoteEvent nicht gefunden!")
        return
    end

    _G.RadarFarmEnabled = true

    while _G.RadarFarmEnabled and task.wait(1) do
        -- Überprüfe ob Character noch existiert
        if not char or not char.Parent then
            char = player.Character or player.CharacterAdded:Wait()
            hrp = char:WaitForChild("HumanoidRootPart")
        end

        local radarGun = char:FindFirstChild("Radar Gun")
        if radarGun then
            local vehicles = workspace:FindFirstChild("Vehicles")
            if vehicles then
                for _, vehicle in ipairs(vehicles:GetChildren()) do
                    if not _G.RadarFarmEnabled then break end -- Sofort stoppen wenn deaktiviert

                    local driveSeat = vehicle:FindFirstChild("DriveSeat")
                    if driveSeat and driveSeat.Occupant then
                        local direction = (driveSeat.Position - hrp.Position).Unit
                        pcall(function()
                            remote:FireServer(radarGun, driveSeat.Position, direction)
                        end)
                    end
                end
            end
        end
    end
end

local function stopRadarFarm()
    _G.RadarFarmEnabled = false
end

Tab:AddToggle({
    Name = "Auto Radar",
    Default = false,
    Callback = function(Value)
        if Value then
            task.spawn(startRadarFarm)
        else
            stopRadarFarm()
        end
    end
})



local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local Config = {
    Speed = 250
}

local function ensurePlayerInVehicle(vehicle)
    local character = LocalPlayer.Character
    if not character or not vehicle then return end

    local humanoid = character:FindFirstChildWhichIsA("Humanoid")
    local driveSeat = vehicle:FindFirstChild("DriveSeat")

    if humanoid and driveSeat and humanoid.SeatPart ~= driveSeat then
        driveSeat:Sit(humanoid)
    end
end

local function getOutOfCar()
    local player = game.Players.LocalPlayer
    local character = player.Character or player.CharacterAdded:Wait()
    local humanoid = character:FindFirstChildWhichIsA("Humanoid")
    local vehicle = workspace:FindFirstChild("Vehicles") and workspace.Vehicles:FindFirstChild(player.Name)
    if not humanoid or not vehicle then return end

    local driveSeat = vehicle:FindFirstChild("DriveSeat")
    if not driveSeat then return end

    if humanoid.SeatPart == driveSeat then
        humanoid.Sit = false
    end
end

-- SaveZone 2
Tab:AddButton({
    Name = "Radar Zone",
    Callback = function()
        local targetPos = Vector3.new(-1022.86, 47.08, 2826.54)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)

        if not vehicle then return end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        task.spawn(function()
            -- ERST NACH OBEN
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude

                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            -- OBEN BLEIBEN und zur X/Z Koordinate bewegen
            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude

                if distance < 1 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            -- RUNTER zur endgültigen Position
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle(vehicle)
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude

                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    -- Automatisch aussteigen
                    getOutOfCar()
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

local TweenService = game:GetService("TweenService")

Tab:AddToggle({
    Name = "Anti Afk",
    Default = false,
    Callback = function(Value)
        if Value then
            antiAFK = true
            spawn(function()
                while antiAFK do
                    local char = game.Players.LocalPlayer.Character
                    local root = char and char:FindFirstChild("HumanoidRootPart")

                    if root then
                        local currentCFrame = root.CFrame

                        -- Nach rechts drehen
                        local rightCFrame = currentCFrame * CFrame.Angles(0, math.rad(10), 0)
                        local tweenRight = TweenService:Create(root, TweenInfo.new(0.3), { CFrame = rightCFrame })
                        tweenRight:Play()
                        tweenRight.Completed:Wait()

                        if not antiAFK then break end

                        wait(0.3)

                        if not antiAFK then break end

                        -- Nach links drehen
                        local leftCFrame = currentCFrame * CFrame.Angles(0, math.rad(-10), 0)
                        local tweenLeft = TweenService:Create(root, TweenInfo.new(0.3), { CFrame = leftCFrame })
                        tweenLeft:Play()
                        tweenLeft.Completed:Wait()

                        wait(math.random(2, 4))
                    else
                        wait(1)
                    end
                end
            end)
        else
            antiAFK = false
        end
    end
})

Tab:AddParagraph("How does it works?:", "It automatically tags all cars that are speeding with auto radar")



local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local Config = {
    Speed = 200
}

local function ensurePlayerInVehicle()
    local player = LocalPlayer
    local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(player.Name)
    local character = player.Character or player.CharacterAdded:Wait()

    if vehicle and character then
        local humanoid = character:FindFirstChildWhichIsA("Humanoid")
        local driveSeat = vehicle:FindFirstChild("DriveSeat")
        if humanoid and driveSeat and humanoid.SeatPart ~= driveSeat then
            driveSeat:Sit(humanoid)
        end
    end
end

local function getNextWantedPlayer()
    local closestPlayer = nil
    local closestDistance = math.huge
    local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
    if not vehicle or not vehicle.PrimaryPart then return nil end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local character = player.Character
            local hrp = character and character:FindFirstChild("HumanoidRootPart")
            if hrp and hrp:GetAttribute("IsWanted") then
                local distance = (vehicle.PrimaryPart.Position - hrp.Position).Magnitude
                if distance < closestDistance then
                    closestDistance = distance
                    closestPlayer = hrp
                end
            end
        end
    end
    return closestPlayer
end

Tab:AddButton({
    Name = "Nearest Wanted",
    Callback = function()
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then return end
        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end
        vehicle.PrimaryPart = primaryPart

        task.spawn(function()
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle()

                local targetHRP = getNextWantedPlayer()
                if not targetHRP then break end
                local targetPos = targetHRP.Position

                local currentPos = primaryPart.Position
                local direction = targetPos - currentPos
                local distance = direction.Magnitude
                if distance < 2 then break end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})


local Tab = Window:MakeTab({
    Name = "AutoFarm",
    Icon = "rbxassetid://108628606827442",
    PremiumOnly = false
})

--[[
Name = <string> - The name of the tab.
Icon = <string> - The icon of the tab.
PremiumOnly = <bool> - Makes the tab accessible to Sirus Premium users only.
]]


local Section = Tab:AddSection({
    Name = "AutoFarm"
})

--[[
Name = <string> - The name of the section.
]]



local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local Config = {
    Speed = 60, -- Mittelgeschwindigkeit
    StopTime = 4,
    StopDistance = 6
}

local Route = {
    Vector3.new(-1650.31, 5.22, -1386.42),
    Vector3.new(-963.55, 5.61, -1521.11),
    Vector3.new(489.79, 10.17, -1522.74),
    Vector3.new(-1002.26, 10.18, -1562.80), 
    Vector3.new(-1105.18, 9.29, -239.58),
    Vector3.new(-1105.36, 22.36, 800.63),
    Vector3.new(-1438.85, 10.19, 790.13),
    Vector3.new(-1874.99, 9.02, 2703.23),
    Vector3.new(-1870.97, 5.60, 2716.51), 
    Vector3.new(-1527.89, 10.18, 2732.94),
    Vector3.new(-865.25, 5.22, 2735.85),
    Vector3.new(-342.52, 4.97, 2709.90),
    Vector3.new(-330.53, 10.18, 3610.08),
    Vector3.new(-345.01, 4.97, 2710.29),
    Vector3.new(-878.68, 10.18, 2694.42),
    Vector3.new(-1558.99, 10.19, 2694.58),
    Vector3.new(-1888.18, 10.14, 810.12),
    Vector3.new(-1407.28, 10.17, 829.45),
    Vector3.new(-1089.32, 10.14, -284.01),
    Vector3.new(-1105.16, 10.19, -1534.80),
}


local isRunning = false
local currentTask = nil
local webhookUrl = ""
local webhookEnabled = false

-- Webhook Textbox
Tab:AddTextbox({
    Name = "Webhook URL",
    Default = "",
    TextDisappear = false,
    Callback = function(Value)
        webhookUrl = Value
        print("Webhook URL set")
    end
})

-- Webhook Toggle
Tab:AddToggle({
    Name = "Enable Webhook",
    Default = false,
    Callback = function(Value)
        webhookEnabled = Value
        if Value then
            if webhookUrl ~= "" then
                print("Webhook notifications enabled")
                sendWebhook("Webhook notifications activated", "SYSTEM")
            else
                print("Please enter Webhook URL first!")
                webhookEnabled = false
            end
        else
            print("Webhook notifications disabled")
        end
    end
})

-- Working webhook function with light blue for system
local function sendWebhook(message, messageType)
    if not webhookEnabled or webhookUrl == "" then
        return
    end

    task.spawn(function()
        local success, result = pcall(function()
            local embedColor = 3447003 -- Blue color

            -- Determine title based on message type
            local title = "AutoFarm Update"
            if messageType == "ERROR" then
                title = "Error"
                embedColor = 15158332 -- Red for errors
            elseif messageType == "SUCCESS" then
                title = "Success"
                embedColor = 3066993 -- Green for success
            elseif messageType == "SYSTEM" then
                title = "System"
                embedColor = 1752220 -- Light Blue for system
            end

            local payload = {
                embeds = { {
                    title = title,
                    description = message,
                    color = embedColor,
                    timestamp = DateTime.now():ToIsoDate(),
                    footer = {
                        text = "Rureal Bus AutoFarm"
                    }
                } },
                username = "Rureal Bus AutoFarm"
            }

            local jsonPayload = HttpService:JSONEncode(payload)

            local request = http_request or request or HttpPost or syn.request
            local webhookRequest = {
                Url = webhookUrl,
                Body = jsonPayload,
                Method = "POST",
                Headers = {
                    ["content-type"] = "application/json"
                }
            }
            request(webhookRequest)
        end)

        if not success then
            warn("Webhook failed: " .. tostring(result))
        end
    end)
end

-- Funktion zum Überprüfen ob Fahrzeug noch existiert
local function getPlayerVehicle()
    local vehiclesFolder = Workspace:FindFirstChild("Vehicles")
    if not vehiclesFolder then
        return nil
    end
    return vehiclesFolder:FindFirstChild(LocalPlayer.Name)
end

-- Funktion zum Erstellen eines neuen Fahrzeugs
local function spawnNewVehicle()
    print("Attempting to spawn new vehicle...")
    sendWebhook("Attempting to spawn new vehicle...", "SYSTEM")

    local success, result = pcall(function()
        local replicatedStorage = game:GetService("ReplicatedStorage")
        local spawnEvent = replicatedStorage:FindFirstChild("SpawnBus") or
            replicatedStorage:FindFirstChild("SpawnVehicle")
        if spawnEvent then
            spawnEvent:FireServer()
            return true
        end
        return false
    end)

    if success and result then
        print("Vehicle spawn event triggered")
        sendWebhook("Vehicle spawn event triggered", "SYSTEM")
        return true
    end

    -- Auf Bus spawnen warten
    print("Waiting for bus to spawn naturally...")
    sendWebhook("Waiting for bus to spawn naturally...", "SYSTEM")

    local maxWaitTime = 30
    local startTime = tick()

    while tick() - startTime < maxWaitTime do
        local vehicle = getPlayerVehicle()
        if vehicle then
            print("New vehicle found!")
            sendWebhook("New vehicle found!", "SUCCESS")
            return vehicle
        end
        task.wait(1)
    end

    print("Failed to spawn new vehicle within time limit")
    sendWebhook("Failed to spawn new vehicle within time limit", "ERROR")
    return nil
end

local function ensurePlayerInVehicle(vehicle)
    if not vehicle then return false end

    local character = LocalPlayer.Character
    if not character then
        character = LocalPlayer.CharacterAdded:Wait()
        task.wait(1)
    end

    if not character then return false end

    local humanoid = character:FindFirstChildWhichIsA("Humanoid")
    local driveSeat = vehicle:FindFirstChild("DriveSeat")

    if not humanoid or not driveSeat then
        return false
    end

    if humanoid.SeatPart == driveSeat then
        return true
    end

    local success = pcall(function()
        if humanoid.Sit then
            humanoid.Sit = false
            task.wait(0.2)
        end
        driveSeat:Sit(humanoid)
    end)

    if success then
        task.wait(0.5)
        return humanoid.SeatPart == driveSeat
    end

    return false
end

local function forcePlayerIntoVehicle(vehicle)
    local maxAttempts = 5
    for attempt = 1, maxAttempts do
        if ensurePlayerInVehicle(vehicle) then
            return true
        end
        print("Seating attempt " .. attempt .. "/" .. maxAttempts .. " failed")
        task.wait(0.1)
    end
    return false
end

-- ANTI-CHEAT OPTIMIERTE Bewegungsfunktion
local function smoothMoveToPosition(vehicle, primaryPart, targetPos)
    local driveSeat = vehicle:FindFirstChild("DriveSeat")
    local lastVehicleCheck = tick()
    local stuckCheckCounter = 0
    local lastPosition = primaryPart.Position
    local movementCounter = 0

    while primaryPart and primaryPart.Parent and isRunning do
        -- Fahrzeug-Check alle 3 Sekunden
        if tick() - lastVehicleCheck > 3 then
            lastVehicleCheck = tick()
            if not getPlayerVehicle() then
                print("Vehicle disappeared during movement!")
                sendWebhook("Vehicle disappeared during movement!", "ERROR")
                return "VEHICLE_LOST"
            end
        end

        -- Variable Pausen alle 4-7 Sekunden (unregelmäßig)
        movementCounter = movementCounter + 1
        if movementCounter >= math.random(40, 70) then
            task.wait(math.random(1, 3) / 10) -- 0.1-0.3 Sekunden Pause
            movementCounter = 0
        end

        -- Stuck Detection
        local currentPos = primaryPart.Position
        local positionChanged = (currentPos - lastPosition).Magnitude > 1
        lastPosition = currentPos

        if positionChanged then
            stuckCheckCounter = 0
        else
            stuckCheckCounter = stuckCheckCounter + 1
            if stuckCheckCounter > 50 then
                print("Vehicle stuck detected, attempting recovery...")
                sendWebhook("Vehicle stuck detected, attempting recovery...", "SYSTEM")

                -- Sanfte Recovery
                local recoveryPos = currentPos - (targetPos - currentPos).Unit * 5
                pcall(function()
                    vehicle:PivotTo(CFrame.new(recoveryPos))
                end)
                task.wait(0.5)
                stuckCheckCounter = 0
            end
        end

        -- Spieler im Auto halten
        if not ensurePlayerInVehicle(vehicle) then
            warn("Player not in vehicle, stopping route")
            sendWebhook("Player not in vehicle, stopping route", "ERROR")
            return "PLAYER_OUT"
        end

        local direction = (targetPos - currentPos)
        local distance = direction.Magnitude

        if distance < Config.StopDistance then
            return "SUCCESS"
        end

        -- Variable Geschwindigkeit für menschliches Verhalten
        local currentSpeed = Config.Speed * (0.9 + math.random() * 0.2) -- ±10% Variation
        local moveStep = math.min(currentSpeed * task.wait(), distance)
        local moveDirection = direction.Unit * moveStep

        local newPos = currentPos + moveDirection

        -- Sanfte Ausrichtung
        local lookCFrame = CFrame.lookAt(newPos, targetPos)

        -- Stabiler Teleport
        pcall(function()
            vehicle:PivotTo(lookCFrame)
        end)

        if driveSeat then
            driveSeat.AssemblyLinearVelocity = Vector3.zero
            driveSeat.AssemblyAngularVelocity = Vector3.zero
        end
    end

    return "STOPPED"
end

-- Einfacher Position Checker
local function checkPosition(vehicle, targetPos)
    if not vehicle or not vehicle.PrimaryPart then
        return false
    end

    local currentPos = vehicle.PrimaryPart.Position
    local distance = (targetPos - currentPos).Magnitude

    return distance <= 5
end

-- Haupt-AutoFarm Funktion
local function startAutoFarm()
    local currentVehicle = getPlayerVehicle()
    local currentStopIndex = 1
    local totalStops = #Route
    local routeCount = 0

    print("Starting route with " .. totalStops .. " stops")
    sendWebhook("Starting route with " .. totalStops .. " stops", "SYSTEM")

    while isRunning do
        -- Fahrzeug sicherstellen
        if not currentVehicle then
            print("No vehicle found, attempting to spawn...")
            sendWebhook("No vehicle found, attempting to spawn...", "SYSTEM")

            currentVehicle = spawnNewVehicle()
            if not currentVehicle then
                print("Failed to spawn vehicle, stopping farm")
                sendWebhook("Failed to spawn vehicle, stopping farm", "ERROR")
                isRunning = false
                break
            end

            task.wait(2)
        end

        local primaryPart = currentVehicle:FindFirstChild("DriveSeat") or currentVehicle.PrimaryPart
        if not primaryPart then
            print("No primary part found in vehicle")
            sendWebhook("No primary part found in vehicle", "ERROR")
            currentVehicle = nil
            continue
        end

        currentVehicle.PrimaryPart = primaryPart

        -- Spieler ins Fahrzeug setzen
        if not forcePlayerIntoVehicle(currentVehicle) then
            print("Failed to seat player in vehicle")
            sendWebhook("Failed to seat player in vehicle", "ERROR")
            currentVehicle = nil
            continue
        end

        -- Aktuelle Position verarbeiten
        local targetPos = Route[currentStopIndex]
        print(("Processing stop %d/%d (Route #%d)"):format(currentStopIndex, totalStops, routeCount + 1))
        sendWebhook(("Processing stop %d/%d (Route #%d)"):format(currentStopIndex, totalStops, routeCount + 1), "SYSTEM")

        -- Zur Haltestelle bewegen
        local moveResult = smoothMoveToPosition(currentVehicle, primaryPart, targetPos)

        if moveResult == "VEHICLE_LOST" then
            currentVehicle = nil
            continue
        elseif moveResult == "PLAYER_OUT" then
            continue
        elseif moveResult == "STOPPED" then
            break
        end

        if not isRunning then break end

        -- Final check
        if checkPosition(currentVehicle, targetPos) then
            print("Correctly arrived at position " .. currentStopIndex)
            sendWebhook("Correctly arrived at position " .. currentStopIndex, "SUCCESS")
        else
            print("Position not perfect but continuing...")
            sendWebhook("Position not perfect but continuing...", "SYSTEM")
        end

        -- Variable Wartezeit an der Haltestelle
        local waitTime = Config.StopTime + math.random(-1, 1) -- 3-5 Sekunden
        print("Waiting " .. waitTime .. " seconds at stop " .. currentStopIndex)
        sendWebhook(("Waiting %d seconds at stop %d"):format(waitTime, currentStopIndex), "SYSTEM")

        local waitStart = tick()
        while tick() - waitStart < waitTime and isRunning do
            if not getPlayerVehicle() then
                print("Vehicle disappeared during wait!")
                sendWebhook("Vehicle disappeared during wait!", "ERROR")
                currentVehicle = nil
                break
            end
            task.wait(1)
            ensurePlayerInVehicle(currentVehicle)
        end

        if not isRunning then break end

        -- Zur nächsten Haltestelle gehen
        currentStopIndex = currentStopIndex + 1

        -- Wenn letzte Haltestelle erreicht, wieder von vorne beginnen
        if currentStopIndex > totalStops then
            currentStopIndex = 1
            routeCount = routeCount + 1
            print(("Route completed! Starting route #%d"):format(routeCount + 1))
            sendWebhook(("Route completed! Starting route #%d"):format(routeCount + 1), "SUCCESS")
        end
    end

    -- Final Status
    if not isRunning then
        print("Route stopped at stop " .. (currentStopIndex - 1) .. " of " .. totalStops)
        sendWebhook("Route stopped at stop " .. (currentStopIndex - 1) .. " of " .. totalStops, "SYSTEM")
    end

    isRunning = false
end

Tab:AddToggle({
    Name = "AutoFarm Rureal Bus",
    Default = false,
    Callback = function(Value)
        isRunning = Value
        if Value then
            print("Starting bus route...")
            sendWebhook("Starting bus route...", "SYSTEM")

            currentTask = task.spawn(function()
                startAutoFarm()
            end)
        else
            if currentTask then
                task.cancel(currentTask)
                currentTask = nil
            end
            print("Route stopped!")
            sendWebhook("Route stopped!", "SYSTEM")
        end
    end
})

-- SLIDER FÜR GESCHWINDIGKEIT
Tab:AddSlider({
    Name = "Teleport Speed",
    Min = 40,
    Max = 120,
    Default = 80,
    Color = Color3.fromRGB(255, 255, 255),
    Increment = 5,
    ValueName = "Studs/s",
    Callback = function(Value)
        Config.Speed = Value
        print("Speed changed to: " .. Value .. " Studs/s")
        sendWebhook("Speed changed to: " .. Value .. " Studs/s", "SYSTEM")
    end
})


local Tab = Window:MakeTab({
    Name = "Misc",
    Icon = "rbxassetid://100735748551948",
    PremiumOnly = false
})

local Section = Tab:AddSection({
    Name = "Car"
})




local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local Config = {
    Speed = 180
}

Tab:AddButton({
    Name = "Bring Car",
    Callback = function()
        local player = LocalPlayer
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(player.Name)

        if not vehicle then
            warn("Kein Fahrzeug gefunden!")
            return
        end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then
            warn("")
            return
        end
        vehicle.PrimaryPart = primaryPart

        local character = player.Character or player.CharacterAdded:Wait()
        if not character:FindFirstChild("HumanoidRootPart") then
            warn("")
            return
        end

        local targetPos = character.HumanoidRootPart.Position
        vehicle:SetAttribute("ParkingBrake", true)

        print("")

        task.spawn(function()
            while primaryPart and primaryPart.Parent do
                if not character:FindFirstChild("HumanoidRootPart") then break end
                targetPos = character.HumanoidRootPart.Position

                local currentPos = primaryPart.Position
                local direction = targetPos - currentPos
                local distance = direction.Magnitude

                if distance < 5 then
                    print("Auto ist angekommen.")
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * Config.Speed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end
        end)
    end
})

local Section = Tab:AddSection({
    Name = "Safety"
})



local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- Globale Teleport Geschwindigkeit
local TeleportSpeed = 250

-- SLIDER MUSS ALS ERSTES KOMMEN
Tab:AddSlider({
    Name = "Teleportion speed for Self Revive",
    Min = 0,
    Max = 250,
    Default = 100,
    Color = Color3.fromRGB(255, 255, 255),
    Increment = 10,
    ValueName = "Speed",
    Callback = function(Value)
        TeleportSpeed = Value
        print("" .. Value)
    end
})

local startPosition

Tab:AddButton({
    Name = "Self Revive",
    Callback = function()
        -- Startposition speichern
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if vehicle then
            local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
            if primaryPart then
                startPosition = primaryPart.Position
                print("Startposition gespeichert: " .. tostring(startPosition))
            end
        end

        -- Schritt 1: Zur ersten Position mit Auto teleportieren (Hospital Position)
        local targetPos = Vector3.new(-97.47, 5.47, 1076.42)
        local vehicle = Workspace:FindFirstChild("Vehicles") and Workspace.Vehicles:FindFirstChild(LocalPlayer.Name)
        if not vehicle then
            print("Kein Fahrzeug gefunden")
            return
        end

        local primaryPart = vehicle:FindFirstChild("DriveSeat") or vehicle.PrimaryPart
        if not primaryPart then return end

        vehicle.PrimaryPart = primaryPart
        vehicle:SetAttribute("ParkingBrake", true)

        -- Ins Auto steigen
        local function ensurePlayerInVehicle()
            local character = LocalPlayer.Character
            if character then
                local humanoid = character:FindFirstChildWhichIsA("Humanoid")
                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if humanoid and driveSeat and humanoid.SeatPart ~= driveSeat then
                    driveSeat:Sit(humanoid)
                    task.wait(0.5)
                    return true
                end
            end
            return false
        end

        ensurePlayerInVehicle()
        task.wait(0.5)

        -- ZUM HOSPITAL FAHREN MIT SAVEZONE SYSTEM
        task.spawn(function()
            -- ERST NACH OBEN (60 Studs hoch)
            local currentPos = primaryPart.Position
            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle()
                local currentPos = primaryPart.Position
                local direction = (highPos - currentPos)
                local distance = direction.Magnitude

                if distance < 1 then break end

                local moveDelta = direction.Unit * TeleportSpeed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            -- OBEN BLEIBEN und zur X/Z Koordinate bewegen
            local highTargetPos = Vector3.new(targetPos.X, highPos.Y, targetPos.Z)

            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle()
                local currentPos = primaryPart.Position
                local direction = (highTargetPos - currentPos)
                local distance = direction.Magnitude

                if distance < 1 then break end

                local moveDelta = direction.Unit * TeleportSpeed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            -- RUNTER zur Hospital Position
            while primaryPart and primaryPart.Parent do
                ensurePlayerInVehicle()
                local currentPos = primaryPart.Position
                local direction = (targetPos - currentPos)
                local distance = direction.Magnitude

                if distance < 1 then
                    vehicle:SetAttribute("ParkingBrake", false)
                    break
                end

                local moveDelta = direction.Unit * TeleportSpeed * task.wait()
                if moveDelta.Magnitude > distance then
                    moveDelta = direction
                end

                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                if driveSeat then
                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end

            -- AUS DEM AUTO AUSSTEIGEN
            local character = LocalPlayer.Character
            if character then
                local humanoid = character:FindFirstChildWhichIsA("Humanoid")
                if humanoid and humanoid.SeatPart then
                    humanoid.Sit = false
                    task.wait(1.0)
                end
            end

            -- ZU DEN GENAUEN KOORDINATEN TELEPORTIEREN
            local teleportPos = Vector3.new(-107.09, 7.62, 1074.17)
            if character then
                character:PivotTo(CFrame.new(teleportPos))
                task.wait(0.5)
            end

            -- SOFORT IN DEN HOSPITAL SEAT SETZEN
            local hospitalSeat = workspace.Buildings.Hospital.HospitalBed.Seat
            local character = LocalPlayer.Character
            if hospitalSeat and character then
                local humanoid = character:FindFirstChildWhichIsA("Humanoid")
                if humanoid and humanoid.SeatPart ~= hospitalSeat then
                    hospitalSeat:Sit(humanoid)
                    print("In Hospital Seat gesetzt - warte auf 100 Health")
                end
            end

            -- WARTEN BIS 100 HEALTH ERRECHT IST
            local character = LocalPlayer.Character
            if character then
                local humanoid = character:FindFirstChildWhichIsA("Humanoid")
                if humanoid then
                    while humanoid.Health < 100 do
                        print("Aktuelle Health: " .. humanoid.Health)
                        task.wait(1)
                    end
                    print("100 Health erreicht!")
                end
            end

            -- ZURÜCKFAHRT MIT SAVEZONE SYSTEM
            if vehicle and vehicle.Parent then
                print("Bereite Rückfahrt vor...")

                -- Spieler aus dem Hospital Seat aussteigen
                local character = LocalPlayer.Character
                if character then
                    local humanoid = character:FindFirstChildWhichIsA("Humanoid")
                    if humanoid and humanoid.SeatPart then
                        humanoid.Sit = false
                        task.wait(0.5)
                    end

                    -- Auto zum Spieler teleportieren
                    vehicle:PivotTo(character:GetPivot() + Vector3.new(3, 0, 3))
                    task.wait(0.5)

                    -- Spieler direkt ins Auto setzen
                    local driveSeat = vehicle:FindFirstChild("DriveSeat")
                    if humanoid and driveSeat then
                        driveSeat:Sit(humanoid)
                        print("Ins Auto eingestiegen")
                        task.wait(1.0)

                        -- ZURÜCK ZUR STARTPOSITION MIT SAVEZONE SYSTEM
                        if startPosition then
                            print("Fahre zurück zur Startposition...")

                            vehicle:SetAttribute("ParkingBrake", true)

                            -- ERST NACH OBEN
                            local currentPos = primaryPart.Position
                            local highPos = Vector3.new(currentPos.X, currentPos.Y + 60, currentPos.Z)

                            while primaryPart and primaryPart.Parent do
                                ensurePlayerInVehicle()
                                local currentPos = primaryPart.Position
                                local direction = (highPos - currentPos)
                                local distance = direction.Magnitude
                                if distance < 1 then break end

                                local moveDelta = direction.Unit * TeleportSpeed * task.wait()
                                if moveDelta.Magnitude > distance then
                                    moveDelta = direction
                                end

                                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                                if driveSeat then
                                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                                end
                            end

                            -- OBEN BLEIBEN und zur X/Z Koordinate bewegen
                            local highTargetPos = Vector3.new(startPosition.X, highPos.Y, startPosition.Z)

                            while primaryPart and primaryPart.Parent do
                                ensurePlayerInVehicle()
                                local currentPos = primaryPart.Position
                                local direction = (highTargetPos - currentPos)
                                local distance = direction.Magnitude
                                if distance < 1 then break end

                                local moveDelta = direction.Unit * TeleportSpeed * task.wait()
                                if moveDelta.Magnitude > distance then
                                    moveDelta = direction
                                end

                                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                                if driveSeat then
                                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                                end
                            end

                            -- RUNTER zur Startposition
                            while primaryPart and primaryPart.Parent do
                                ensurePlayerInVehicle()
                                local currentPos = primaryPart.Position
                                local direction = (startPosition - currentPos)
                                local distance = direction.Magnitude
                                if distance < 1 then
                                    vehicle:SetAttribute("ParkingBrake", false)
                                    break
                                end

                                local moveDelta = direction.Unit * TeleportSpeed * task.wait()
                                if moveDelta.Magnitude > distance then
                                    moveDelta = direction
                                end

                                vehicle:PivotTo(CFrame.new(currentPos + moveDelta))

                                local driveSeat = vehicle:FindFirstChild("DriveSeat")
                                if driveSeat then
                                    driveSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                                    driveSeat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                                end
                            end

                            -- Aus dem Auto aussteigen
                            humanoid.Sit = false
                            print("Zurück an Startposition - aus Auto ausgestiegen")
                            task.wait(1.0)
                        end
                    end
                end
            else
                print("Auto nicht mehr vorhanden")
            end
        end)
    end
})



local LocalPlayer = Players.LocalPlayer
local SlowFallLoop
local SlowFallSpeed = -10

Tab:AddToggle({
    Name = "Anti-Fall",
    Default = false,
    Callback = function(Value)
        local character = LocalPlayer.Character
        if not character then return end
        local root = character:FindFirstChild("HumanoidRootPart")
        local hum = character:FindFirstChild("Humanoid")
        if not root or not hum then return end

        if Value then
            SlowFallLoop = RunService.Heartbeat:Connect(function(deltaTime)
                if hum.FloorMaterial == Enum.Material.Air then
                    local velocity = root.Velocity
                    root.Velocity = Vector3.new(velocity.X, SlowFallSpeed, velocity.Z)
                end
            end)
        else
            if SlowFallLoop then
                SlowFallLoop:Disconnect()
                SlowFallLoop = nil
            end
        end
    end,
})

local healthLoop

Tab:AddButton({
    Name = "Anti Damage",
    Callback = function()
        if healthLoop then return end
        healthLoop = RunService.Heartbeat:Connect(function()
            local humanoid = workspace:FindFirstChild(player.Name) and workspace[player.Name]:FindFirstChild("Humanoid")
            if humanoid then
                humanoid.Health = 9999
            end
        end)
        print("Player Health set to constant 9999")
    end
})

local Tab = Window:MakeTab({
    Name = "Server",
    Icon = "rbxassetid://98510692857301",
    PremiumOnly = false
})




Tab:AddSlider({
    Name = "Suspension Offset",
    Min = -5,
    Max = 5,
    Default = 1.4,
    Color = Color3.fromRGB(255, 255, 255),
    Increment = 0.1,
    ValueName = "Offset",
    Callback = function(Value)
        local vehicle = workspace:FindFirstChild("Vehicles") and
            workspace.Vehicles:FindFirstChild(game.Players.LocalPlayer.Name)
        if vehicle then
            for _, spring in pairs(vehicle:GetDescendants()) do
                if spring:IsA("SpringConstraint") then
                    spring.FreeLength = math.clamp(spring.FreeLength + Value, 0, 10)
                end
            end
        end
    end
})



