local WindUI = undeitedhub.WindUI
local utils = undeitedhub.Utils

local MiscTab = undeitedhub.Window:Tab({ Title = "Misc" })
if not MiscTab then return end
task.wait(0.1)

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
    return (rootPart.Position - lobbyPos).Magnitude < 50
end

local function IsPlayerInLobby(player)
    if not player then return false end
    local character = player.Character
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
    return (rootPart.Position - lobbyPos).Magnitude < 50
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

local function IsPlayerAlive()
    local localPlayer = game.Players.LocalPlayer
    if not localPlayer then return false end
    local character = localPlayer.Character
    if not character then return false end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return false end
    return humanoid.Health > 0
end

local function SendChatMessage(message)
    pcall(function()
        local TextChatService = game:GetService("TextChatService")
        local channels = TextChatService:WaitForChild("TextChannels", 5)
        if not channels then error("TextChannels not available") end
        local generalChatChannel = channels:WaitForChild("RBXGeneral", 5)
        if not generalChatChannel then error("RBXGeneral not available") end
        generalChatChannel:SendAsync(message)
        return true
    end)
end

MiscTab:Button({
    Title = "Expose Murderer",
    Callback = function()
        local murderer = undeitedhub.GetCurrentMurderer()
        if murderer then
            SendChatMessage("Murderer is " .. murderer.Name)
        end
    end
})

MiscTab:Button({
    Title = "Expose Sheriff",
    Callback = function()
        local sheriff = undeitedhub.GetCurrentSheriff()
        if sheriff then
            SendChatMessage("Sheriff is " .. sheriff.Name)
        end
    end
})

local spectateMurdererEnabled = undeitedhub.Toggles.spectateMurdererEnabled or false
local spectateSheriffEnabled = undeitedhub.Toggles.spectateSheriffEnabled or false
local activeSpectateRole = nil
local savedCameraSubject = nil
local hasSavedCameraSubject = false
local spectateConnection = nil
local lastSpectateUpdate = 0

local function GetPlayerHumanoid(player)
    local character = player and player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return nil end
    return humanoid
end

local function UpdateSpectateCamera()
    local now = tick()
    if lastSpectateUpdate > 0 and now - lastSpectateUpdate < 0.25 then return end
    lastSpectateUpdate = now

    local camera = workspace.CurrentCamera
    if not camera then return end

    local target
    if activeSpectateRole == "Murderer" and spectateMurdererEnabled then
        target = undeitedhub.GetCurrentMurderer and undeitedhub.GetCurrentMurderer()
    elseif activeSpectateRole == "Sheriff" and spectateSheriffEnabled then
        target = undeitedhub.GetCurrentSheriff and undeitedhub.GetCurrentSheriff()
    end

    local subject = GetPlayerHumanoid(target) or GetPlayerHumanoid(game.Players.LocalPlayer)
    if subject and camera.CameraSubject ~= subject then
        camera.CameraSubject = subject
    end
end

local function SetupSpectate()
    if spectateConnection then
        spectateConnection:Disconnect()
        spectateConnection = nil
    end

    if spectateMurdererEnabled or spectateSheriffEnabled then
        local camera = workspace.CurrentCamera
        if camera and not hasSavedCameraSubject then
            savedCameraSubject = camera.CameraSubject
            hasSavedCameraSubject = true
        end
        lastSpectateUpdate = 0
        UpdateSpectateCamera()
        spectateConnection = undeitedhub.Track(game:GetService("RunService").RenderStepped:Connect(UpdateSpectateCamera))
        return
    end

    local camera = workspace.CurrentCamera
    if camera and hasSavedCameraSubject then
        local subject = savedCameraSubject
        if not subject or not subject:IsDescendantOf(game) then
            subject = GetPlayerHumanoid(game.Players.LocalPlayer)
        end
        if subject then
            camera.CameraSubject = subject
        end
    end
    savedCameraSubject = nil
    hasSavedCameraSubject = false
end

MiscTab:Toggle({
    Title = "Spectate Murderer",
    Value = spectateMurdererEnabled,
    Callback = function(state)
        spectateMurdererEnabled = state
        undeitedhub.Toggles.spectateMurdererEnabled = state
        if state then activeSpectateRole = "Murderer" end
        if not state and activeSpectateRole == "Murderer" then
            activeSpectateRole = spectateSheriffEnabled and "Sheriff" or nil
        end
        if undeitedhub.SaveSettings then undeitedhub.SaveSettings() end
        SetupSpectate()
    end
})

MiscTab:Toggle({
    Title = "Spectate Sheriff",
    Value = spectateSheriffEnabled,
    Callback = function(state)
        spectateSheriffEnabled = state
        undeitedhub.Toggles.spectateSheriffEnabled = state
        if state then activeSpectateRole = "Sheriff" end
        if not state and activeSpectateRole == "Sheriff" then
            activeSpectateRole = spectateMurdererEnabled and "Murderer" or nil
        end
        if undeitedhub.SaveSettings then undeitedhub.SaveSettings() end
        SetupSpectate()
    end
})

if spectateMurdererEnabled or spectateSheriffEnabled then
    activeSpectateRole = spectateSheriffEnabled and "Sheriff" or "Murderer"
    SetupSpectate()
end

local function TeleportToPlayer(target)
    if not target then return end
    local localPlayer = game.Players.LocalPlayer
    if not localPlayer then return end
    local targetCharacter = target.Character
    if not targetCharacter then return end
    local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
    if not targetRoot then return end
    local localCharacter = localPlayer.Character
    if not localCharacter then return end
    local localRoot = localCharacter:FindFirstChild("HumanoidRootPart")
    if not localRoot then return end
    localRoot.CFrame = targetRoot.CFrame
end

MiscTab:Button({
    Title = "Teleport to Murderer",
    Callback = function()
        TeleportToPlayer(undeitedhub.GetCurrentMurderer())
    end
})

MiscTab:Button({
    Title = "Teleport to Sheriff",
    Callback = function()
        TeleportToPlayer(undeitedhub.GetCurrentSheriff())
    end
})

MiscTab:Button({
    Title = "Server Hop",
    Callback = function()
        local placeId = game.PlaceId
        if not placeId then return end

        local HttpService = game:GetService("HttpService")
        local TeleportService = game:GetService("TeleportService")
        local currentJobId = game.JobId

        local candidates = {}
        local cursor = ""
        local maxPages = 10
        local pageCount = 0
        local minPlayers = 6

        local function fetchPage(cursor)
            local url = string.format(
                "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&cursor=%s",
                placeId,
                cursor
            )
            local success, result = pcall(function()
                return game:HttpGet(url)
            end)
            if not success then
                return nil, result
            end
            local decoded
            local ok, err = pcall(function()
                decoded = HttpService:JSONDecode(result)
            end)
            if not ok or not decoded or not decoded.data then
                return nil, result
            end
            return decoded, nil
        end

        while pageCount < maxPages do
            local data, err = fetchPage(cursor)
            if not data then
                break
            end
            for _, server in ipairs(data.data) do
                if server.id ~= currentJobId and server.playing < server.maxPlayers then
                    table.insert(candidates, {
                        id = server.id,
                        playing = server.playing,
                        maxPlayers = server.maxPlayers
                    })
                end
            end
            cursor = data.nextPageCursor or ""
            if cursor == "" then break end
            pageCount = pageCount + 1
            task.wait(0.1)
        end

        if #candidates == 0 then
            return
        end

        table.sort(candidates, function(a, b)
            return a.playing > b.playing
        end)

        local targetServers = {}
        local fallbackServers = {}

        for _, server in ipairs(candidates) do
            if server.playing >= minPlayers then
                table.insert(targetServers, server.id)
            else
                table.insert(fallbackServers, server.id)
            end
        end

        if #targetServers == 0 then
            targetServers = fallbackServers
            if #targetServers == 0 then
                return
            end
        end

        local maxAttempts = #targetServers
        local attempts = 0

        while attempts < maxAttempts do
            attempts = attempts + 1
            local targetServer = targetServers[attempts]
            local success, err = pcall(function()
                TeleportService:TeleportToPlaceInstance(placeId, targetServer, game.Players.LocalPlayer)
            end)
            if success then
                return
            else
                local errStr = tostring(err)
                if errStr:find("772") or string.lower(errStr):find("full") then
                    task.wait(0.5)
                else
                    return
                end
            end
        end

        pcall(function()
            TeleportService:Teleport(placeId)
        end)
    end
})

MiscTab:Button({
    Title = "Rejoin Server",
    Callback = function()
        local placeId = game.PlaceId
        local jobId = game.JobId
        if not placeId or not jobId then return end
        local TeleportService = game:GetService("TeleportService")
        pcall(function()
            TeleportService:TeleportToPlaceInstance(placeId, jobId, game.Players.LocalPlayer)
        end)
    end
})

local antiFlingEnabled = undeitedhub.Toggles.antiFlingEnabled or false
local antiFlingGuards = {}
local antiFlingOriginals = {}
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
        antiFlingOriginals[part] = {
            CanCollide = part.CanCollide,
            CustomPhysicalProperties = part.CustomPhysicalProperties,
        }
        part.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0, 0, 0, 0)
    end)

    local RunService = game:GetService("RunService")
    local conn
    conn = RunService.Heartbeat:Connect(function()
        if not antiFlingEnabled or undeitedhub.IsClosed() or not part or not part.Parent or isLocalPart(part) then
            if conn then
                pcall(function() conn:Disconnect() end)
            end
            antiFlingGuards[part] = nil
            antiFlingOriginals[part] = nil
            return
        end
        if not _G.UNDEITEDHUB_WINDOW_VISIBLE or _G.UNDEITEDHUB_AUTOFARM_MOVING then return end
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
            local original = antiFlingOriginals[part]
            if original and part and part.Parent then
                pcall(function()
                    part.CanCollide = original.CanCollide
                    part.CustomPhysicalProperties = original.CustomPhysicalProperties
                end)
            end
            antiFlingGuards[part] = nil
            antiFlingOriginals[part] = nil
        end
    end

    if not fromToggle and antiFlingToggle then
        settingAntiFlingToggle = true
        pcall(function() antiFlingToggle:SetValue(state) end)
        settingAntiFlingToggle = false
    end
end

antiFlingToggle = MiscTab:Toggle({
    Title = "Anti Fling",
    Value = antiFlingEnabled,
    Callback = function(state)
        if settingAntiFlingToggle then return end
        setAntiFling(state, true)
    end
})

if antiFlingEnabled then
    setAntiFling(true, true)
end

local noclipEnabled = undeitedhub.Toggles.noclipEnabled or false
local noclipConnection = nil
local noclipCharacterConn = nil

local function DisablePartCollision(part)
    if not part or not part:IsA("BasePart") then return end
    pcall(function()
        part.CanCollide = false
    end)
end

local function ApplyNoclip(character)
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        DisablePartCollision(part)
    end
    local root = character:FindFirstChild("HumanoidRootPart")
    if root then
        DisablePartCollision(root)
    end
end

local function StartNoclipLoop()
    if noclipConnection then return end

    local localPlayer = game.Players.LocalPlayer
    if localPlayer then
        noclipCharacterConn = undeitedhub.Track(localPlayer.CharacterAdded:Connect(function(char)
            task.wait(0.1)
            if noclipEnabled then
                ApplyNoclip(char)
            end
        end))
    end

    local RunService = game:GetService("RunService")
    noclipConnection = undeitedhub.Track(RunService.Stepped:Connect(function()
        if not noclipEnabled then return end
        if not _G.UNDEITEDHUB_WINDOW_VISIBLE then return end
        local player = game.Players.LocalPlayer
        local character = player and player.Character
        if character then
            ApplyNoclip(character)
        end
    end))
end

local function StopNoclipLoop()
    if noclipConnection then
        noclipConnection:Disconnect()
        noclipConnection = nil
    end
    if noclipCharacterConn then
        noclipCharacterConn:Disconnect()
        noclipCharacterConn = nil
    end
    local localPlayer = game.Players.LocalPlayer
    local character = localPlayer and localPlayer.Character
    if character then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                pcall(function()
                    part.CanCollide = true
                end)
            end
        end
    end
end

local function ToggleNoclip(state)
    noclipEnabled = state
    undeitedhub.Toggles.noclipEnabled = state
    if undeitedhub.SaveSettings then undeitedhub.SaveSettings() end
    if state then
        StartNoclipLoop()
    else
        StopNoclipLoop()
    end
end

MiscTab:Toggle({
    Title = "Noclip",
    Value = noclipEnabled,
    Callback = function(state)
        ToggleNoclip(state)
    end
})

local function SafeNotify(data)
    if type(data) ~= "table" then return end
    if WindUI and type(WindUI.Notify) == "function" then
        pcall(WindUI.Notify, WindUI, data)
    else
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = data.Title or "",
                Text = data.Content or "",
                Duration = data.Duration or 3,
            })
        end)
    end
end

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
    local RunService = game:GetService("RunService")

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

    SafeNotify({
        Title = "Walk Fling",
        Content = state and "Enabled (Q to toggle)" or "Disabled",
        Duration = 2,
    })

    if not fromToggle and walkFlingToggle then
        settingWalkFlingToggle = true
        pcall(function() walkFlingToggle:SetValue(state) end)
        settingWalkFlingToggle = false
    end
end

undeitedhub.Track(game:GetService("UserInputService").InputBegan:Connect(function(input, gameProcessed)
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

walkFlingToggle = MiscTab:Toggle({
    Title = "Walk Fling",
    Value = walkFlingEnabled,
    Callback = function(state)
        if settingWalkFlingToggle then return end
        setWalkFling(state, true)
    end
})

if walkFlingEnabled then
    startWalkFling()
end

local floatEnabled = false
local floatPart = nil
local floatLoop = nil
local floatConnections = {}
local floatGuis = {}
local floatVars = {
    increase = false,
    decrease = false,
    isTyping = false,
    offset = 0,
}

local function StopFloat()
    floatEnabled = false
    if floatLoop then
        floatLoop:Disconnect()
        floatLoop = nil
    end
    if floatPart then
        pcall(function() floatPart:Destroy() end)
        floatPart = nil
    end
    for _, conn in ipairs(floatConnections) do
        pcall(function() conn:Disconnect() end)
    end
    floatConnections = {}
    for _, gui in ipairs(floatGuis) do
        pcall(function() gui:Destroy() end)
    end
    floatGuis = {}
    floatVars.increase = false
    floatVars.decrease = false
    floatVars.isTyping = false
end

local function CreateFloatGui()
    local parent
    pcall(function()
        if gethui then parent = gethui() end
    end)
    if not parent then
        local lp = game.Players.LocalPlayer
        parent = lp and lp:FindFirstChildOfClass("PlayerGui")
    end
    if not parent then return end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "UndeitedFloatGui"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = parent
    undeitedhub.Track(screenGui)
    table.insert(floatGuis, screenGui)

    local function makeButton(text, position, down, up)
        local button = Instance.new("TextButton")
        button.Name = "Float" .. text .. "Button"
        button.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
        button.Position = position
        button.Size = UDim2.new(0.05, 0, 0.1, 0)
        button.Font = Enum.Font.Gotham
        button.Text = text
        button.TextColor3 = Color3.fromRGB(255, 255, 255)
        button.TextScaled = true
        button.AutoButtonColor = false
        button.Parent = screenGui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = button

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(255, 255, 255)
        stroke.Thickness = 2
        stroke.Parent = button

        button.MouseButton1Down:Connect(down)
        button.MouseButton1Up:Connect(up)
        button.MouseLeave:Connect(up)
        return button
    end

    makeButton("UP", UDim2.new(0.9, 0, 0.5, 0),
        function() floatVars.increase = true end,
        function() floatVars.increase = false end)
    makeButton("DOWN", UDim2.new(0.9, 0, 0.7, 0),
        function() floatVars.decrease = true end,
        function() floatVars.decrease = false end)
end

local function StartFloat()
    StopFloat()
    floatEnabled = true

    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

    if isMobile then
        CreateFloatGui()
    else
        table.insert(floatConnections, undeitedhub.Track(UserInputService.TextBoxFocused:Connect(function()
            floatVars.isTyping = true
        end)))
        table.insert(floatConnections, undeitedhub.Track(UserInputService.TextBoxFocusReleased:Connect(function()
            floatVars.isTyping = false
        end)))
        table.insert(floatConnections, undeitedhub.Track(UserInputService.InputBegan:Connect(function(input, gpe)
            if gpe or floatVars.isTyping then return end
            if input.KeyCode == Enum.KeyCode.E then floatVars.increase = true end
            if input.KeyCode == Enum.KeyCode.Q then floatVars.decrease = true end
        end)))
        table.insert(floatConnections, undeitedhub.Track(UserInputService.InputEnded:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.E then floatVars.increase = false end
            if input.KeyCode == Enum.KeyCode.Q then floatVars.decrease = false end
        end)))
    end

    floatPart = Instance.new("Part")
    floatPart.Name = "UndeitedFloatPart"
    floatPart.Size = Vector3.new(10, 2, 10)
    floatPart.Transparency = 1
    floatPart.Anchored = true
    floatPart.CanCollide = true
    floatPart.Parent = workspace
    undeitedhub.Track(floatPart)

    floatLoop = undeitedhub.Track(RunService.RenderStepped:Connect(function()
        if not floatEnabled or not floatPart then return end

        local lp = game.Players.LocalPlayer
        local char = lp and lp.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (char and root and hum) then return end

        local hrpHalf = root.Size.Y * 0.5
        local partHalf = floatPart.Size.Y * 0.5

        local feetFromRoot
        if hum.RigType == Enum.HumanoidRigType.R6 then
            feetFromRoot = hrpHalf + 2
            if hum.HipHeight and hum.HipHeight > 0 then
                feetFromRoot = hrpHalf + hum.HipHeight
            end
        else
            feetFromRoot = hrpHalf + (hum.HipHeight or 2)
        end

        local baseOffset = feetFromRoot + partHalf
        local delta = (floatVars.decrease and 1.5) or (floatVars.increase and -1.5) or 0
        floatVars.offset = math.max(0, baseOffset + delta)

        floatPart.CFrame = CFrame.new(root.Position.X, root.Position.Y - floatVars.offset, root.Position.Z)
    end))
end

MiscTab:Toggle({
    Title = "Float",
    Value = false,
    Callback = function(state)
        if state then
            StartFloat()
        else
            StopFloat()
        end
        SafeNotify({
            Title = "Float",
            Content = state and "Enabled (Q / E to go down / up)" or "Disabled",
            Duration = 2,
        })
    end
})

undeitedhub.OnClose(function()
    spectateMurdererEnabled = false
    spectateSheriffEnabled = false
    activeSpectateRole = nil
    SetupSpectate()

    antiFlingEnabled = false
    if antiFlingDescConn then
        pcall(function() antiFlingDescConn:Disconnect() end)
        antiFlingDescConn = nil
    end
    for part, conn in pairs(antiFlingGuards) do
        pcall(function() conn:Disconnect() end)
        local original = antiFlingOriginals[part]
        if original and part and part.Parent then
            pcall(function()
                part.CanCollide = original.CanCollide
                part.CustomPhysicalProperties = original.CustomPhysicalProperties
            end)
        end
        antiFlingGuards[part] = nil
        antiFlingOriginals[part] = nil
    end

    walkFlingEnabled = false
    stopWalkFling()

    local localPlayer = game.Players.LocalPlayer
    if localPlayer and localPlayer.Character then
        local hum = localPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = false
            hum.WalkSpeed = 16
            hum.JumpPower = 50
        end
    end

    if noclipEnabled then
        StopNoclipLoop()
        noclipEnabled = false
    end
    StopFloat()
end)
