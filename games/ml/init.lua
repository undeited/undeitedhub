local BASE_URL = "https://raw.githubusercontent.com/undeited/undeitedhub/main/"

local function HttpGet(url)
    local errors = {}
    if game and type(game.HttpGet) == "function" then
        local ok, result = pcall(function()
            return game:HttpGet(url)
        end)
        if ok and type(result) == "string" and result ~= "" then
            return result
        end
        errors[#errors + 1] = tostring(result)
    end
    if game and type(game.HttpGetAsync) == "function" then
        local ok, result = pcall(function()
            return game:HttpGetAsync(url)
        end)
        if ok and type(result) == "string" and result ~= "" then
            return result
        end
        errors[#errors + 1] = tostring(result)
    end
    error(#errors > 0 and table.concat(errors, " | ") or "HTTP requests are unavailable")
end

local function LoadString(script, chunkName)
    if type(loadstring) == "function" then
        return loadstring(script, chunkName)
    end
    if type(load) == "function" then
        return load(script, chunkName)
    end
    error("Unsupported executor: missing loadstring or load")
end

local function LoadScript(name)
    local source = HttpGet(BASE_URL .. name)
    if type(source) ~= "string" or source == "" then
        error("Empty script response: " .. tostring(name))
    end
    local fn, err = LoadString(source, name)
    if type(fn) ~= "function" then
        error(err or "Unable to compile script: " .. tostring(name))
    end
    return fn()
end

local function CheckExecutor()
    local missing = {}
    if not game then table.insert(missing, "game") end
    if not Instance then table.insert(missing, "Instance") end
    if not task then table.insert(missing, "task") end
    if not pcall then table.insert(missing, "pcall") end
    if not (type(loadstring) == "function" or type(load) == "function") then table.insert(missing, "loadstring/load") end
    if not (game and (type(game.HttpGet) == "function" or type(game.HttpGetAsync) == "function")) then table.insert(missing, "game:HttpGet or game:HttpGetAsync") end
    if #missing > 0 then
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "Executor Incompatible",
                Text = "Missing executor support: " .. table.concat(missing, ", "),
                Duration = 5,
            })
        end)
        return false
    end
    return true
end

if not CheckExecutor() then return end

local GAME_FOLDER = "ml"

pcall(LoadScript, "shared/adonisbypass.lua")

local WindUI = LoadScript("shared/windui.lua")
local utils = LoadScript("shared/utils.lua")
local config = LoadScript("shared/config.lua")
local MathUtils = LoadScript("shared/mathutils.lua")

if not WindUI then return end

undeitedhub = undeitedhub or {}
undeitedhub.WindUI = WindUI
undeitedhub.Utils = utils
undeitedhub.Config = config
undeitedhub.MathUtils = MathUtils
undeitedhub.Toggles = undeitedhub.Toggles or {}
undeitedhub.BASE_URL = BASE_URL
undeitedhub.SettingsFile = "undeitedhub/" .. GAME_FOLDER .. "/settings.json"

LoadScript("shared/cleanup.lua")

local function ResolveThemeName(themeName)
    local available = config and config.themes or { "Default" }
    if type(themeName) ~= "string" or themeName == "" then
        return available[1] or "Default"
    end
    if themeName == "Undelted" then
        return "Default"
    end
    for _, name in ipairs(available) do
        if name == themeName then
            return name
        end
    end
    return available[1] or "Default"
end

local function LoadSettings()
    pcall(function()
        if isfile and isfile(undeitedhub.SettingsFile) then
            local data = game:GetService("HttpService"):JSONDecode(readfile(undeitedhub.SettingsFile))
            if data then
                if data.toggles then
                    for k, v in pairs(data.toggles) do
                        undeitedhub.Toggles[k] = v
                    end
                end
                if data.theme then
                    undeitedhub.CurrentTheme = ResolveThemeName(data.theme)
                end
                if data.toggleKey then
                    undeitedhub.ToggleKey = data.toggleKey
                end
                return
            end
        end

        if _G.UNDEITEDHUB_STORAGE and _G.UNDEITEDHUB_STORAGE[game.PlaceId] then
            local stored = _G.UNDEITEDHUB_STORAGE[game.PlaceId]
            if stored.toggles then
                for k, v in pairs(stored.toggles) do
                    undeitedhub.Toggles[k] = v
                end
            end
            if stored.theme then
                undeitedhub.CurrentTheme = ResolveThemeName(stored.theme)
            end
            if stored.toggleKey then
                undeitedhub.ToggleKey = stored.toggleKey
            end
        end
    end)
end

local function SaveSettings()
    pcall(function()
        local data = {
            toggles = undeitedhub.Toggles,
            theme = ResolveThemeName(undeitedhub.CurrentTheme or "Default"),
            toggleKey = undeitedhub.ToggleKey or config.toggleKey or "K",
        }

        if writefile then
            pcall(function()
                if makefolder then
                    if not isfolder or not isfolder("undeitedhub") then
                        pcall(makefolder, "undeitedhub")
                    end
                    if not isfolder or not isfolder("undeitedhub/" .. GAME_FOLDER) then
                        pcall(makefolder, "undeitedhub/" .. GAME_FOLDER)
                    end
                end
                writefile(undeitedhub.SettingsFile, game:GetService("HttpService"):JSONEncode(data))
            end)
        end

        _G.UNDEITEDHUB_STORAGE = _G.UNDEITEDHUB_STORAGE or {}
        _G.UNDEITEDHUB_STORAGE[game.PlaceId] = data
    end)
end

LoadSettings()
undeitedhub.Toggles.autoHalloweenBoss = nil
undeitedhub.Toggles.halloweenBossSelection = nil
undeitedhub.ToggleKey = undeitedhub.ToggleKey or config.toggleKey or "K"

local themeToApply = ResolveThemeName(undeitedhub.CurrentTheme or "Default")
WindUI:SetTheme(themeToApply)

local Window = WindUI:CreateWindow({
    Title = "Undeited Hub",
    Author = "by undeited",
    Folder = "undeitedhub/" .. GAME_FOLDER,
    Size = UDim2.fromOffset(580, 460),
    MinSize = Vector2.new(560, 350),
    MaxSize = Vector2.new(850, 560),
    Transparent = true,
    Theme = themeToApply,
    Resizable = true,
    SideBarWidth = 200,
    HideSearchBar = true,
    ScrollBarEnabled = false,
})

local toggleKey = Enum.KeyCode[undeitedhub.ToggleKey]
if not toggleKey then
    undeitedhub.ToggleKey = "K"
    toggleKey = Enum.KeyCode.K
end
if type(Window.SetToggleKey) == "function" then
    Window:SetToggleKey(toggleKey)
end

undeitedhub.Window = Window
undeitedhub.SaveSettings = SaveSettings
undeitedhub.LoadSettings = LoadSettings

_G.UNDEITEDHUB_WINDOW_VISIBLE = true
undeitedhub.HookWindow(Window)
local frame = Window.Frame
if frame then
    undeitedhub.Track(frame:GetPropertyChangedSignal("Visible"):Connect(function()
        _G.UNDEITEDHUB_WINDOW_VISIBLE = frame.Visible
    end))
end

local function SafeLoad(name)
    local success, err = pcall(LoadScript, name)
    if success then return true end
    local message = tostring(err):sub(1, 200)
    local notified = pcall(function()
        if WindUI and type(WindUI.Notify) == "function" then
            WindUI:Notify({
                Title = "Error: " .. name,
                Content = message,
                Duration = 6,
            })
        else
            error("Notification service unavailable")
        end
    end)
    if not notified then
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "Error: " .. name,
                Text = message,
                Duration = 6,
            })
        end)
    end
    return false
end

SafeLoad("games/ml/esp.lua")
task.wait(0.05)
SafeLoad("games/ml/combat.lua")
task.wait(0.05)
SafeLoad("games/ml/autofarm.lua")
task.wait(0.05)
SafeLoad("games/ml/gym.lua")
task.wait(0.05)
SafeLoad("games/ml/boss.lua")
task.wait(0.05)
SafeLoad("games/ml/egg.lua")
task.wait(0.05)
SafeLoad("games/ml/misc.lua")
task.wait(0.05)
SafeLoad("shared/settings.lua")

if _G.UNDEITEDHUB_STATES then
    for key, value in pairs(_G.UNDEITEDHUB_STATES) do
        undeitedhub.Toggles[key] = value
    end
    _G.UNDEITEDHUB_STATES = nil
end

if undeitedhub.RestoreStates then
    undeitedhub.RestoreStates()
end

undeitedhub.Toggles.autoHalloweenBoss = nil
undeitedhub.Toggles.halloweenBossSelection = nil
SaveSettings()
