-- VoidHub V3 | Independent branch share loader
-- Source: v3/VoidHubV3_Test.lua
local sourceURL = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_Test.lua"

if type(loadstring) ~= "function" then
    warn("[VOID HUB V3] loadstring is not available.")
    return
end

local nonce = tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
local ok, source = pcall(function()
    return game:HttpGet(sourceURL .. "?cachefix=" .. nonce)
end)
if not ok or type(source) ~= "string" or source == "" then
    warn("[VOID HUB V3] Download failed: " .. tostring(source))
    return
end

local run, compileError = loadstring(source)
if type(run) ~= "function" then
    warn("[VOID HUB V3] Compile error: " .. tostring(compileError))
    return
end

-- Install the owner's V3 Command Bot independently of the protected core.
-- The bot observes the Attack GUI and listens to trusted players' chat.
task.defer(function()
    local addonURL = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_CommandBot.lua"
    local got, addonSource = pcall(function()
        return game:HttpGet(addonURL .. "?cachefix=" .. nonce)
    end)
    if not got or type(addonSource) ~= "string" or addonSource == "" then
        warn("[VOID HUB V3 BOT] Add-on download failed: " .. tostring(addonSource))
        return
    end
    local addon, problem = loadstring(addonSource)
    if type(addon) ~= "function" then
        warn("[VOID HUB V3 BOT] Add-on compile failed: " .. tostring(problem))
        return
    end
    local okAddon, issue = pcall(addon)
    if not okAddon then
        warn("[VOID HUB V3 BOT] Add-on startup failed: " .. tostring(issue))
    end
end)

local success, result = pcall(run)
if not success then
    warn("[VOID HUB V3] Runtime error: " .. tostring(result))
    return
end
return result
