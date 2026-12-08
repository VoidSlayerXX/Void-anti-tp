-- VOID HUB V2 | shared loader | V355 + Auto Decline+ R4
-- Routes to VoidHubV2_Test.lua, which loads the R4 add-on.
-- Keep this link stable for people who use Share-script.lua.
local url = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/main/VoidHubV2_Test.lua"

if type(loadstring) ~= "function" then
    warn("[VOID HUB SHARE] Your executor does not provide loadstring.")
    return
end

local fetched, source = pcall(function()
    return game:HttpGet(url)
end)
if not fetched or type(source) ~= "string" or source == "" then
    warn("[VOID HUB SHARE] Could not fetch V2: " .. tostring(source))
    return
end

local run, compileError = loadstring(source)
if type(run) ~= "function" then
    warn("[VOID HUB SHARE] V2 compile failed: " .. tostring(compileError))
    return
end

print("[VOID HUB SHARE] Loading V355 + Auto Decline+ R4")
local success, result = pcall(run)
if not success then
    warn("[VOID HUB SHARE] V2 runtime error: " .. tostring(result))
    return
end
return result
