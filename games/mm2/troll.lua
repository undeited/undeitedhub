local WindUI = undeitedhub.WindUI
local utils = undeitedhub.Utils
local config = undeitedhub.Config
local MathUtils = undeitedhub.MathUtils

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

if not undeitedhub.GetCurrentMurderer then
    function undeitedhub.GetCurrentMurderer()
        for _, player in ipairs(game.Players:GetPlayers()) do
            if player ~= game.Players.LocalPlayer then
                local char = player.Character
                if char then
                    local knife = char:FindFirstChild("Knife") or player.Backpack:FindFirstChild("Knife")
                    if not knife then
                        for _, child in ipairs(char:GetDescendants()) do
                            if child.Name:lower():find("knife") then
                                knife = child
                                break
                            end
                        end
                    end
                    if knife then return player end
                end
            end
        end
        return nil
    end
end

if not undeitedhub.GetCurrentSheriff then
    function undeitedhub.GetCurrentSheriff()
        for _, player in ipairs(game.Players:GetPlayers()) do
            if player == game.Players.LocalPlayer then continue end
            local char = player.Character
            if not char then continue end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then continue end
            local hasGun = char:FindFirstChild("Gun") or player.Backpack:FindFirstChild("Gun")
            if hasGun then
                return player
            end
        end
        return nil
    end
end

local TrollTab = undeitedhub.Window:Tab({ Title = "Troll" })

local function IsInLobby()
    local localPlayer = game.Players.LocalPlayer
    if not localPlayer then return false end
    local character = localPlayer.Character
    if not character then return false end
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not rootPart then return false end
    local lobby = workspace:FindFirstChild("Lobby") or workspace:FindFirstChild("RegularLobby")
    if not lobby then return false end
    local lobbyPos
    if lobby:IsA("BasePart") then
        lobbyPos = lobby.Position
    elseif lobby.PrimaryPart then
        lobbyPos = lobby.PrimaryPart.Position
    else
        for _, part in ipairs(lobby:GetDescendants()) do
            if part:IsA("BasePart") then
                lobbyPos = part.Position
                break
            end
        end
    end
    if not lobbyPos then return false end
    return (rootPart.Position - lobbyPos).Magnitude < 75
end

local function IsPlayerInLobby(player)
    if not player then return false end
    local char = player.Character
    if not char then return false end
    local rootPart = char:FindFirstChild("HumanoidRootPart")
    if not rootPart then return false end
    local lobby = workspace:FindFirstChild("Lobby") or workspace:FindFirstChild("RegularLobby")
    if not lobby then return false end
    local lobbyPos
    if lobby:IsA("BasePart") then
        lobbyPos = lobby.Position
    elseif lobby.PrimaryPart then
        lobbyPos = lobby.PrimaryPart.Position
    else
        for _, part in ipairs(lobby:GetDescendants()) do
            if part:IsA("BasePart") then
                lobbyPos = part.Position
                break
            end
        end
    end
    if not lobbyPos then return false end
    return (rootPart.Position - lobbyPos).Magnitude < 75
end

local function IsRoundActive()
    local roundTimer = workspace:FindFirstChild("RoundTimerPart")
    if roundTimer then
        local time = roundTimer:GetAttribute("Time")
        if time ~= nil and time > 0 then
            return true
        end
    end
    if IsInLobby() then
        return false
    end
    local localPlayer = game.Players.LocalPlayer
    for _, player in ipairs(game.Players:GetPlayers()) do
        if player ~= localPlayer then
            if not IsPlayerInLobby(player) then
                local char = player.Character
                if char then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then
                        return true
                    end
                end
            end
        end
    end
    return false
end

local flingManager = {}

flingManager.FlingVelocity = Vector3.new(9e7, -9e8, 9e7)
flingManager.FlingAngularVelocity = Vector3.new(9e8, 9e8, 9e8)
flingManager.MoverFlingVelocity = Vector3.new(9e8, 9e8, 9e8)
flingManager.cFlingOldPos = nil

function flingManager.IsFiniteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function flingManager.IsFiniteVector(value)
    return typeof(value) == "Vector3"
        and flingManager.IsFiniteNumber(value.X)
        and flingManager.IsFiniteNumber(value.Y)
        and flingManager.IsFiniteNumber(value.Z)
end

function flingManager.SetFlingVelocity(part)
    if not part then return end
    pcall(function() part.AssemblyLinearVelocity = flingManager.FlingVelocity end)
    pcall(function() part.AssemblyAngularVelocity = flingManager.FlingAngularVelocity end)
    pcall(function() part.Velocity = flingManager.FlingVelocity end)
    pcall(function() part.RotVelocity = flingManager.FlingAngularVelocity end)
end

function flingManager.SetMoverFlingVelocity(mover)
    if not mover then return end
    pcall(function() mover.Velocity = flingManager.MoverFlingVelocity end)
end

function flingManager.ClearPartVelocity(part)
    if not part then return end
    local zero = Vector3.new(0, 0, 0)
    pcall(function() part.AssemblyLinearVelocity = zero end)
    pcall(function() part.AssemblyAngularVelocity = zero end)
    pcall(function() part.Velocity = zero end)
    pcall(function() part.RotVelocity = zero end)
end

function flingManager.GetPartVelocity(part)
    local best = Vector3.new(0, 0, 0)
    local bestSq = 0
    if not part then return best, 0 end
    local ok, assemblyVel = pcall(function() return part.AssemblyLinearVelocity end)
    if ok and flingManager.IsFiniteVector(assemblyVel) then
        best = assemblyVel
        bestSq = assemblyVel:Dot(assemblyVel)
    end
    local legacyOk, legacyVel = pcall(function() return part.Velocity end)
    if legacyOk and flingManager.IsFiniteVector(legacyVel) then
        local legacySq = legacyVel:Dot(legacyVel)
        if legacySq > bestSq then
            best = legacyVel
            bestSq = legacySq
        end
    end
    return best, math.sqrt(bestSq)
end

function flingManager.GetPlayerCharacter(plr)
    if not plr or typeof(plr) ~= "Instance" or not plr:IsA("Player") then
        return nil
    end
    local char = plr.Character
    if char and char.Parent and char:IsDescendantOf(workspace) then
        return char
    end
    return char
end

local function getRoot(model)
    if not model then return nil end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.RootPart then return hum.RootPart end
    return model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
end

local function getHum(model)
    if not model then return nil end
    return model:FindFirstChildOfClass("Humanoid")
end

local function getHead(model)
    if not model then return nil end
    return model:FindFirstChild("Head") or model:FindFirstChildWhichIsA("BasePart")
end

local function IsSeated(player)
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    return hum and (hum.SeatPart or hum:GetState() == Enum.HumanoidStateType.Seated)
end

local activeFling = nil

local function FlingPlayer(target, silent)
    if not target or target == game.Players.LocalPlayer then
        return false
    end

    if not IsRoundActive() then
        return false
    end

    local targetChar = target.Character
    if not targetChar then
        return false
    end
    local targetHum = targetChar:FindFirstChildOfClass("Humanoid")
    if not targetHum or targetHum.Health <= 0 then
        return false
    end

    if IsPlayerInLobby(target) then
        return false
    end

    if IsSeated(target) then
        return false
    end

    local localPlayer = game.Players.LocalPlayer
    local character = flingManager.GetPlayerCharacter(localPlayer) or localPlayer.Character
    local humanoid = getHum(character)
    local rootPart = humanoid and humanoid.RootPart or getRoot(character)

    if not rootPart or not humanoid then
        return false
    end

    local tChar = flingManager.GetPlayerCharacter(target)
    if not tChar then
        return false
    end

    local tHum = getHum(tChar)
    local tRoot = tHum and tHum.RootPart or getRoot(tChar)
    local tHead = getHead(tChar)

    if not tRoot or not tHum or tHum.Health <= 0 then
        return false
    end

    local acc = tChar:FindFirstChildOfClass("Accessory")
    local handle = acc and acc:FindFirstChild("Handle")
    local originalFPDH = workspace.FallenPartsDestroyHeight

    workspace.FallenPartsDestroyHeight = 0 / 0
    flingManager.cFlingOldPos = rootPart.CFrame

    local flingPart = Instance.new("Part")
    activeFling = { part = flingPart, fpdh = originalFPDH }
    flingPart.Anchored = false
    flingPart.CanCollide = false
    flingPart.Transparency = 1
    flingPart.Size = Vector3.new(1, 1, 1)
    flingPart.CFrame = rootPart.CFrame
    flingPart.Parent = workspace

    local flingWeld = Instance.new("WeldConstraint")
    flingWeld.Part0 = flingPart
    flingWeld.Part1 = rootPart
    flingWeld.Parent = flingPart

    local function cleanupFlingPart()
        if flingPart then
            flingPart:Destroy()
            flingPart = nil
        end
    end

    if tHead then
        workspace.CurrentCamera.CameraSubject = tHead
    elseif handle then
        workspace.CurrentCamera.CameraSubject = handle
    elseif tHum and tRoot then
        workspace.CurrentCamera.CameraSubject = tHum
    end

    if not tChar:FindFirstChildWhichIsA("BasePart") then
        cleanupFlingPart()
        workspace.FallenPartsDestroyHeight = originalFPDH
        activeFling = nil
        return false
    end

    local function FPos(BasePart, Pos, Ang)
        if undeitedhub.IsClosed() then return end
        local targetCFrame = CFrame.new(BasePart.Position) * Pos * Ang
        flingPart.CFrame = targetCFrame
        character:PivotTo(targetCFrame)
        flingManager.SetFlingVelocity(flingPart)
    end

    local function SFBasePart(BasePart)
        local timeLimit = 2
        local startTime = tick()
        local angle = 0
        repeat
            if rootPart and tHum then
                local _, baseSpeed = flingManager.GetPartVelocity(BasePart)
                if baseSpeed < 50 then
                    angle = angle + 100
                    FPos(BasePart, CFrame.new(0, 1.5, 0) + tHum.MoveDirection * baseSpeed / 1.25, CFrame.Angles(math.rad(angle), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0) + tHum.MoveDirection * baseSpeed / 1.25, CFrame.Angles(math.rad(angle), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(2.25, 1.5, -2.25) + tHum.MoveDirection * baseSpeed / 1.25, CFrame.Angles(math.rad(angle), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(-2.25, -1.5, 2.25) + tHum.MoveDirection * baseSpeed / 1.25, CFrame.Angles(math.rad(angle), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, 1.5, 0) + tHum.MoveDirection, CFrame.Angles(math.rad(angle), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0) + tHum.MoveDirection, CFrame.Angles(math.rad(angle), 0, 0))
                    task.wait()
                else
                    local _, targetRootSpeed = flingManager.GetPartVelocity(tRoot)
                    FPos(BasePart, CFrame.new(0, 1.5, tHum.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, -tHum.WalkSpeed), CFrame.Angles(0, 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, 1.5, tHum.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, 1.5, targetRootSpeed / 1.25), CFrame.Angles(math.rad(90), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, -targetRootSpeed / 1.25), CFrame.Angles(0, 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, 1.5, targetRootSpeed / 1.25), CFrame.Angles(math.rad(90), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(-90), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                    task.wait()
                end
            else
                break
            end
        until not BasePart:IsDescendantOf(tChar)
            or not target
            or target.Parent ~= game.Players
            or tHum.Health <= 0
            or tick() > startTime + timeLimit
            or undeitedhub.IsClosed()
    end

    local bv = Instance.new("BodyVelocity")
    bv.Parent = flingPart
    flingManager.SetMoverFlingVelocity(bv)
    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)

    humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)

    local basePartToUse
    if tRoot and tHead and (tRoot.Position - tHead.Position).Magnitude > 5 then
        basePartToUse = tHead
    elseif tRoot then
        basePartToUse = tRoot
    elseif tHead then
        basePartToUse = tHead
    elseif handle then
        basePartToUse = handle
    end

    if basePartToUse then
        SFBasePart(basePartToUse)
    end

    bv:Destroy()
    cleanupFlingPart()

    humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
    workspace.CurrentCamera.CameraSubject = humanoid

    repeat
        rootPart.CFrame = flingManager.cFlingOldPos * CFrame.new(0, 0.5, 0)
        character:PivotTo(flingManager.cFlingOldPos * CFrame.new(0, 0.5, 0))
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        for _, x in ipairs(character:GetChildren()) do
            if x:IsA("BasePart") then
                flingManager.ClearPartVelocity(x)
            end
        end
        task.wait()
    until (rootPart.Position - flingManager.cFlingOldPos.Position).Magnitude < 25
        or undeitedhub.IsClosed()

    workspace.FallenPartsDestroyHeight = originalFPDH
    activeFling = nil

    return true
end

local autoFlingMurdererEnabled = undeitedhub.Toggles.autoFlingMurdererEnabled or false
local autoFlingSheriffEnabled = undeitedhub.Toggles.autoFlingSheriffEnabled or false
local autoFlingCooldown = 5
local lastFlingMurdererTime = 0
local lastFlingSheriffTime = 0

undeitedhub.Track(game:GetService("RunService").Heartbeat:Connect(function()
    if undeitedhub.IsClosed() then return end
    if autoFlingMurdererEnabled and _G.UNDEITEDHUB_WINDOW_VISIBLE then
        local now = tick()
        if now - lastFlingMurdererTime >= autoFlingCooldown and IsRoundActive() then
            local target = undeitedhub.GetCurrentMurderer()
            if target then
                local char = target.Character
                if char then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 and not IsPlayerInLobby(target) then
                        lastFlingMurdererTime = now
                        pcall(FlingPlayer, target, true)
                    end
                end
            end
        end
    end

    if autoFlingSheriffEnabled and _G.UNDEITEDHUB_WINDOW_VISIBLE then
        local now = tick()
        if now - lastFlingSheriffTime >= autoFlingCooldown and IsRoundActive() then
            local target = undeitedhub.GetCurrentSheriff()
            if target then
                local char = target.Character
                if char then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 and not IsPlayerInLobby(target) then
                        if char:FindFirstChild("Gun") or target.Backpack:FindFirstChild("Gun") then
                            lastFlingSheriffTime = now
                            pcall(FlingPlayer, target, true)
                        end
                    end
                end
            end
        end
    end
end))

local walkFlingEnabled = undeitedhub.Toggles.walkFlingEnabled or false
local walkFlingSession = 0
local walkFlingToggle = nil
local settingWalkFlingToggle = false

local function stopWalkFling()
    walkFlingSession = walkFlingSession + 1
end

local function startWalkFling()
    if not walkFlingEnabled or undeitedhub.IsClosed() then return end
    walkFlingSession = walkFlingSession + 1
    local mySession = walkFlingSession

    task.spawn(function()
        while walkFlingEnabled and mySession == walkFlingSession and not undeitedhub.IsClosed() do
            local currentChar = game.Players.LocalPlayer.Character
            if not currentChar or not currentChar.Parent then break end

            local root = currentChar:FindFirstChild("HumanoidRootPart")
            local humanoid = currentChar:FindFirstChildOfClass("Humanoid")

            if root and humanoid and humanoid.Health > 0 then
                RunService.Heartbeat:Wait()
                local ok = pcall(function()
                    local vel = root.AssemblyLinearVelocity
                    root.AssemblyLinearVelocity = vel * 99999999 + Vector3.new(0, 99999999, 0)
                    RunService.RenderStepped:Wait()
                    root.AssemblyLinearVelocity = vel
                    RunService.Stepped:Wait()
                    root.AssemblyLinearVelocity = vel
                end)
                if not ok then
                    task.wait()
                end
            else
                RunService.Heartbeat:Wait()
            end
        end
    end)
end

local function setWalkFling(state, fromToggle)
    walkFlingEnabled = state
    undeitedhub.Toggles.walkFlingEnabled = state
    if undeitedhub.SaveSettings then undeitedhub.SaveSettings() end

    if state then
        startWalkFling()
    else
        stopWalkFling()
    end

    if not fromToggle and walkFlingToggle then
        settingWalkFlingToggle = true
        pcall(function() walkFlingToggle:SetValue(state) end)
        settingWalkFlingToggle = false
    end
end

local antiFlingEnabled = undeitedhub.Toggles.antiFlingEnabled or false
local antiFlingGuards = {}
local antiFlingDescConn = nil
local antiFlingToggle = nil
local settingAntiFlingToggle = false

local function isLocalPart(part)
    if not part or not part.Parent then return false end
    local lp = game.Players.LocalPlayer
    if game.Players:GetPlayerFromCharacter(part.Parent) == lp then return true end
    local char = lp.Character
    return char ~= nil and part:IsDescendantOf(char)
end

local function guardPart(part)
    if not part or antiFlingGuards[part] or isLocalPart(part) then return end

    pcall(function()
        part.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0, 0, 0, 0)
    end)

    local conn
    conn = RunService.Heartbeat:Connect(function()
        if not antiFlingEnabled or undeitedhub.IsClosed() or not part or not part.Parent or isLocalPart(part) then
            if conn then
                pcall(function() conn:Disconnect() end)
            end
            antiFlingGuards[part] = nil
            return
        end
        pcall(function()
            part.AssemblyLinearVelocity  = Vector3.zero
            part.AssemblyAngularVelocity = Vector3.zero
            part.CanCollide              = false
        end)
    end)
    antiFlingGuards[part] = conn
end

local function scanForGuards()
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") and v.Name == "HumanoidRootPart" and not v.Anchored then
            guardPart(v)
        end
    end
end

local function setAntiFling(state, fromToggle)
    antiFlingEnabled = state
    undeitedhub.Toggles.antiFlingEnabled = state
    if undeitedhub.SaveSettings then undeitedhub.SaveSettings() end

    if state then
        scanForGuards()
        if not antiFlingDescConn then
            antiFlingDescConn = workspace.DescendantAdded:Connect(function(part)
                if not antiFlingEnabled or undeitedhub.IsClosed() then return end
                if part:IsA("BasePart") and part.Name == "HumanoidRootPart" then
                    task.delay(2, function()
                        if antiFlingEnabled and part.Parent then
                            guardPart(part)
                        end
                    end)
                end
            end)
        end
    else
        if antiFlingDescConn then
            antiFlingDescConn:Disconnect()
            antiFlingDescConn = nil
        end
        for part, conn in pairs(antiFlingGuards) do
            pcall(function() conn:Disconnect() end)
            antiFlingGuards[part] = nil
        end
    end

    if not fromToggle and antiFlingToggle then
        settingAntiFlingToggle = true
        pcall(function() antiFlingToggle:SetValue(state) end)
        settingAntiFlingToggle = false
    end
end

undeitedhub.Track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if undeitedhub.IsClosed() then return end
    if input.KeyCode == Enum.KeyCode.Q then
        setWalkFling(not walkFlingEnabled)
    end
end))

undeitedhub.Track(game.Players.LocalPlayer.CharacterAdded:Connect(function()
    if walkFlingEnabled then
        startWalkFling()
    end
end))

TrollTab:Button({
    Title = "Fling Murderer",
    Callback = function()
        if not IsRoundActive() then
            return
        end
        local murderer = undeitedhub.GetCurrentMurderer()
        if murderer then
            FlingPlayer(murderer, false)
        end
    end
})

TrollTab:Toggle({
    Title = "Auto Fling Murderer",
    Value = autoFlingMurdererEnabled,
    Callback = function(state)
        autoFlingMurdererEnabled = state
        undeitedhub.Toggles.autoFlingMurdererEnabled = state
        if undeitedhub.SaveSettings then undeitedhub.SaveSettings() end
        if state then lastFlingMurdererTime = tick() end
    end
})

TrollTab:Button({
    Title = "Fling Sheriff",
    Callback = function()
        if not IsRoundActive() then
            return
        end
        local sheriff = undeitedhub.GetCurrentSheriff()
        if sheriff then
            local char = sheriff.Character
            if char and (char:FindFirstChild("Gun") or sheriff.Backpack:FindFirstChild("Gun")) then
                FlingPlayer(sheriff, false)
            end
        end
    end
})

TrollTab:Toggle({
    Title = "Auto Fling Sheriff",
    Value = autoFlingSheriffEnabled,
    Callback = function(state)
        autoFlingSheriffEnabled = state
        undeitedhub.Toggles.autoFlingSheriffEnabled = state
        if undeitedhub.SaveSettings then undeitedhub.SaveSettings() end
        if state then lastFlingSheriffTime = tick() end
    end
})

walkFlingToggle = TrollTab:Toggle({
    Title = "Walk Fling (Q)",
    Value = walkFlingEnabled,
    Callback = function(state)
        if settingWalkFlingToggle then return end
        setWalkFling(state, true)
    end
})

antiFlingToggle = TrollTab:Toggle({
    Title = "Anti Fling",
    Value = antiFlingEnabled,
    Callback = function(state)
        if settingAntiFlingToggle then return end
        setAntiFling(state, true)
    end
})

if walkFlingEnabled then
    startWalkFling()
end

if antiFlingEnabled then
    setAntiFling(true, true)
end

undeitedhub.OnClose(function()
    autoFlingMurdererEnabled = false
    autoFlingSheriffEnabled = false

    walkFlingEnabled = false
    stopWalkFling()

    antiFlingEnabled = false
    if antiFlingDescConn then
        pcall(function() antiFlingDescConn:Disconnect() end)
        antiFlingDescConn = nil
    end
    for part, conn in pairs(antiFlingGuards) do
        pcall(function() conn:Disconnect() end)
        antiFlingGuards[part] = nil
    end

    if activeFling then
        local fling = activeFling
        activeFling = nil
        pcall(function() workspace.FallenPartsDestroyHeight = fling.fpdh end)
        pcall(function()
            if fling.part then fling.part:Destroy() end
        end)
        pcall(function()
            local lp = game.Players.LocalPlayer
            local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            if hum and workspace.CurrentCamera then
                workspace.CurrentCamera.CameraSubject = hum
                hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
            end
        end)
    end

end)
