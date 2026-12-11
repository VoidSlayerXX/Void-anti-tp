-- VoidHub V3 NIGHTFALL R1 | Command Me removed | Auto Decline M3.1 retained
-- Source: v3/VoidHubV3_Test.lua, with live Nightfall GUI add-on
print("[VOID HUB V3 NIGHTFALL R1] Starting V3 / refreshed GUI, head UI and intro")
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

-- G23 core loads the fresh Command Bot from the v3 branch; avoid duplicate starts.
local success, result = pcall(run)
if not success then
    warn("[VOID HUB V3] Runtime error: " .. tostring(result))
    return
end
return result
