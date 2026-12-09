local BASE_URL = "https://raw.githubusercontent.com/undeited/undeitedhub/main/"

local function HttpGet(url)
    local errors = {}
    for _, methodName in ipairs({ "HttpGet", "HttpGetAsync" }) do
        local ok, method = pcall(function()
            return game and game[methodName]
        end)
        if ok and type(method) == "function" then
            local requestOk, result = pcall(function()
                return method(game, url)
            end)
            if requestOk and type(result) == "string" and result ~= "" then
                return result
            end
            errors[#errors + 1] = tostring(result)
        end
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

_G.UNDEITEDHUB_STORAGE = _G.UNDEITEDHUB_STORAGE or {}

if undeitedhub then
    pcall(function()
        if undeitedhub.DisableAll then
            undeitedhub.DisableAll()
        end
        if undeitedhub.Window and undeitedhub.Window.Destroy then
            undeitedhub.Window:Destroy()
        end
    end)
    undeitedhub = nil
end

local function Fetch(url)
    local source = HttpGet(url)
    if type(source) ~= "string" or source == "" or source:match("^%s*<") then
        error("Invalid script response: " .. tostring(url))
    end
    return source
end

local function LoadScript(name)
    local script = Fetch(BASE_URL .. name)
    local fn, err = LoadString(script, name)
    if not fn then error(err) end
    return fn()
end

local gamesList = Fetch(BASE_URL .. "games.lua")
local games = assert(LoadString(gamesList, "games"))()

local placeId = game.PlaceId or game.GameId
local gameEntry = games[placeId]

if not gameEntry then
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Undeited Hub",
            Text = "This game is not supported.",
            Duration = 5,
        })
    end)
    return
end

_G.UNDEITEDHUB_WINDOW_VISIBLE = true
local ok, err = pcall(LoadScript, gameEntry)
if not ok then
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Undeited Hub",
            Text = tostring(err):sub(1, 200),
            Duration = 6,
        })
    end)
    _G.UNDEITEDHUB_WINDOW_VISIBLE = false
end
