-- VOID HUB V3 COMPACT | experimental loader
-- Keeps the original V3 unchanged. Load this only for compatibility testing.
local url = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_Compact_Builder.lua"
if type(loadstring) ~= "function" then
    warn("[VOID HUB V3 COMPACT] This executor does not support loadstring.")
    return
end
local ok, data = pcall(function()
    return game:HttpGet(url .. "?test=" .. tostring(os.time()))
end)
if not ok or type(data) ~= "string" or #data < 100000 then
    warn("[VOID HUB V3 COMPACT] Download failed or truncated: " .. tostring(ok and #data or data))
    return
end
local compiled, err = loadstring(data)
if type(compiled) ~= "function" then
    warn("[VOID HUB V3 COMPACT] Compiler rejected builder: " .. tostring(err))
    return
end
local success, result = pcall(compiled)
if not success then
    warn("[VOID HUB V3 COMPACT] Startup failed: " .. tostring(result))
    return
end
print("[VOID HUB V3 COMPACT] Startup completed.")
return result
