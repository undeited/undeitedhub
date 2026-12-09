local hub = undeitedhub
local WindUI = hub.WindUI
local config = hub.Config or {}
local SettingsTab = hub.Window:Tab({ Title = "Settings" })

local themes = {}
local themeSet = {}

for _, name in ipairs(config.themes or { "Default" }) do
    if type(name) == "string" and name ~= "" and not themeSet[name] then
        themeSet[name] = true
        themes[#themes + 1] = name
    end
end

if not themeSet.Default then
    table.insert(themes, 1, "Default")
    themeSet.Default = true
end

local currentTheme = hub.CurrentTheme or "Default"
if not themeSet[currentTheme] then
    currentTheme = "Default"
end

local function ApplyTheme(themeName)
    if type(themeName) ~= "string" or not themeSet[themeName] then
        themeName = "Default"
    end

    local applied = pcall(function()
        WindUI:SetTheme(themeName)
    end)

    if not applied and themeName ~= "Default" then
        themeName = "Default"
        pcall(function()
            WindUI:SetTheme(themeName)
        end)
    end

    currentTheme = themeName
    hub.CurrentTheme = themeName

    if type(hub.SaveSettings) == "function" then
        pcall(hub.SaveSettings)
    end

    return currentTheme
end

SettingsTab:Dropdown({
    Title = "Theme",
    Values = themes,
    Value = currentTheme,
    Callback = ApplyTheme
})

hub.ApplyTheme = ApplyTheme
