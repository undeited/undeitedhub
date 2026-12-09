local hub = undeitedhub

hub.Closed = false
hub.Connections = {}
hub.ConnectionSet = setmetatable({}, { __mode = "k" })
hub.TrackedInstances = {}
hub.CloseHandlers = {}
hub.HookedWindows = setmetatable({}, { __mode = "k" })

local PRUNE_THRESHOLD = 64

local function isConnected(connection)
    local ok, connected = pcall(function()
        return connection.Connected
    end)
    return ok and connected == true
end

local function pruneConnections()
    local kept = {}
    local connectionSet = setmetatable({}, { __mode = "k" })

    for _, connection in ipairs(hub.Connections) do
        if isConnected(connection) then
            kept[#kept + 1] = connection
            connectionSet[connection] = true
        end
    end

    hub.Connections = kept
    hub.ConnectionSet = connectionSet
end

function hub.IsClosed()
    return hub.Closed == true
end

function hub.Track(object)
    if object == nil then
        return object
    end

    local kind = typeof(object)

    if kind == "RBXScriptConnection" then
        if hub.Closed or not isConnected(object) then
            pcall(function()
                object:Disconnect()
            end)
            return object
        end

        if not hub.ConnectionSet[object] then
            hub.ConnectionSet[object] = true
            hub.Connections[#hub.Connections + 1] = object

            if #hub.Connections >= PRUNE_THRESHOLD and #hub.Connections % PRUNE_THRESHOLD == 0 then
                pruneConnections()
            end
        end
    elseif kind == "Instance" then
        if hub.Closed then
            pcall(function()
                object:Destroy()
            end)
            return object
        end

        hub.TrackedInstances[object] = true
    end

    return object
end

function hub.Untrack(object)
    if object == nil then
        return false
    end

    local kind = typeof(object)
    if kind == "RBXScriptConnection" then
        if not hub.ConnectionSet[object] then
            return false
        end

        hub.ConnectionSet[object] = nil
        for index = #hub.Connections, 1, -1 do
            if hub.Connections[index] == object then
                table.remove(hub.Connections, index)
                break
            end
        end
        return true
    end

    if kind == "Instance" and hub.TrackedInstances[object] then
        hub.TrackedInstances[object] = nil
        return true
    end

    return false
end

function hub.OnClose(callback)
    if type(callback) ~= "function" then
        return false
    end

    if hub.Closed then
        pcall(callback)
        return false
    end

    hub.CloseHandlers[#hub.CloseHandlers + 1] = callback
    return true
end

function hub.Close(reason)
    if hub.Closed then
        return
    end

    hub.Closed = true
    _G.UNDEITEDHUB_WINDOW_VISIBLE = false

    local handlers = hub.CloseHandlers
    hub.CloseHandlers = {}

    for index = #handlers, 1, -1 do
        pcall(handlers[index])
    end

    for _, connection in ipairs(hub.Connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end

    hub.Connections = {}
    hub.ConnectionSet = setmetatable({}, { __mode = "k" })

    for instance in pairs(hub.TrackedInstances) do
        pcall(function()
            instance:Destroy()
        end)
    end

    hub.TrackedInstances = {}

    pcall(function()
        local players = game:GetService("Players")
        local player = players.LocalPlayer
        local character = player and player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.PlatformStand = false
        end
    end)

    local window = hub.Window
    if reason ~= "window" and window then
        pcall(function()
            if type(window.Destroy) == "function" then
                window:Destroy()
            end
        end)
    end

    local screenGui
    pcall(function()
        local library = hub.WindUI
        if library and typeof(library.ScreenGui) == "Instance" then
            screenGui = library.ScreenGui
        end
    end)

    if screenGui then
        local destroyGui = function()
            pcall(function()
                if screenGui.Parent then
                    screenGui:Destroy()
                end
            end)
        end

        if task and type(task.delay) == "function" then
            task.delay(1, destroyGui)
        else
            destroyGui()
        end
    end

    hub.Window = nil
end

hub.DisableAll = function()
    hub.Close("disableall")
end

function hub.HookWindow(window)
    if not window or hub.Closed or hub.HookedWindows[window] then
        return
    end

    hub.HookedWindows[window] = true

    local function onWindowGone()
        if hub.Closed then
            return
        end

        local disable = hub.DisableAll
        if type(disable) == "function" then
            pcall(disable)
        end

        if not hub.Closed then
            hub.Close("window")
        end
    end

    pcall(function()
        if type(window.OnDestroy) == "function" then
            window:OnDestroy(onWindowGone)
        end
    end)

    local main
    pcall(function()
        main = window.UIElements and window.UIElements.Main
    end)

    if typeof(main) == "Instance" then
        local connection = main.AncestryChanged:Connect(function()
            if hub.Closed or main:IsDescendantOf(game) then
                return
            end

            local checkWindow = function()
                if not hub.Closed and not main:IsDescendantOf(game) then
                    onWindowGone()
                end
            end

            if task and type(task.delay) == "function" then
                task.delay(0.15, checkWindow)
            else
                checkWindow()
            end
        end)

        hub.Track(connection)
    end
end
