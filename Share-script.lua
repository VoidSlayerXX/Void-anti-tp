-- VOID HUB V2 | shared loader | V355 cache-safe syntax fix
-- Fetches fresh V2 and falls back to the verified fixed commit.
local base = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/"
local mainURL = base .. "main/VoidHubV2_Test.lua"
local fixedURL = base .. "ced6e44b47e47dc294c9fe2ad3495e314a8a74a5/VoidHubV2_Test.lua"

if type(loadstring) ~= "function" then
    warn("[VOID HUB SHARE] This executor does not provide loadstring.")
    return
end

local function fetchCompiled(url, label)
    local fetched, source = pcall(function()
        return game:HttpGet(url)
    end)
    if not fetched or type(source) ~= "string" or source == "" then
        warn("[VOID HUB SHARE] " .. label .. " download failed: " .. tostring(source))
        return nil
    end

    local compiled, reason = loadstring(source)
    if type(compiled) ~= "function" then
        warn("[VOID HUB SHARE] " .. label .. " compile failed: " .. tostring(reason))
        return nil
    end

    print("[VOID HUB SHARE] Compiled " .. label .. " (" .. tostring(#source) .. " bytes)")
    return compiled
end

-- Unique query string avoids a stale cached copy of the previously broken V2.
local nonce = tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
local run = fetchCompiled(mainURL .. "?cachefix=" .. nonce, "fresh main V2")

if not run then
    warn("[VOID HUB SHARE] Trying pinned V355 syntax-fixed version...")
    run = fetchCompiled(fixedURL .. "?cachefix=" .. nonce, "verified V355 fix")
end

if not run then
    warn("[VOID HUB SHARE] Unable to compile either V2 source.")
    return
end

local success, result = pcall(run)
if not success then
    warn("[VOID HUB SHARE] V2 runtime error: " .. tostring(result))
    return
end
return result
