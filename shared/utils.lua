local utils = {}
local Players = game:GetService("Players")

local function getHttpMethod(methodName)
    local ok, method = pcall(function()
        return game[methodName]
    end)
    if ok and type(method) == "function" then
        return method
    end
    return nil
end

local function getLoadMethod()
    if type(loadstring) == "function" then
        return loadstring
    end
    if type(load) == "function" then
        return load
    end
    return nil
end

function utils.HttpGet(url)
    if type(url) ~= "string" or url == "" then
        error("A valid URL is required")
    end

    local errors = {}
    for _, methodName in ipairs({ "HttpGet", "HttpGetAsync" }) do
        local method = getHttpMethod(methodName)
        if method then
            local ok, result = pcall(function()
                return method(game, url)
            end)

            if ok and type(result) == "string" and result ~= "" then
                return result
            end

            errors[#errors + 1] = tostring(result)
        end
    end

    if #errors == 0 then
        error("Unsupported executor: missing game:HttpGet or game:HttpGetAsync")
    end

    error(table.concat(errors, " | "))
end

function utils.LoadString(source, chunkName)
    if type(source) ~= "string" or source == "" then
        error("A non-empty script string is required")
    end

    local loader = getLoadMethod()
    if not loader then
        error("Unsupported executor: missing loadstring or load")
    end

    return loader(source, chunkName)
end

function utils.GetPlayerFromArg(argument)
    if typeof(argument) == "Instance" and argument:IsA("Player") then
        return argument
    end

    if type(argument) ~= "string" then
        return nil
    end

    local query = argument:match("^%s*(.-)%s*$")
    if query == "" then
        return nil
    end

    local lowered = string.lower(query)
    local players = Players:GetPlayers()

    for _, player in ipairs(players) do
        if string.lower(player.Name) == lowered or string.lower(player.DisplayName) == lowered then
            return player
        end
    end

    local match
    for _, player in ipairs(players) do
        local name = string.lower(player.Name)
        local displayName = string.lower(player.DisplayName)
        local matches = name:sub(1, #lowered) == lowered or displayName:sub(1, #lowered) == lowered

        if matches then
            if match then
                return nil
            end
            match = player
        end
    end

    return match
end

function utils.PlayerHasTool(player, toolName)
    if not player or type(toolName) ~= "string" or toolName == "" then
        return false
    end

    local containers = {}
    local backpack = player:FindFirstChildOfClass("Backpack") or player:FindFirstChild("Backpack")
    local character = player.Character

    if backpack then
        containers[#containers + 1] = backpack
    end
    if character then
        containers[#containers + 1] = character
    end

    for _, container in ipairs(containers) do
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Tool") and child.Name == toolName then
                return true
            end
        end
    end

    return false
end

return utils
