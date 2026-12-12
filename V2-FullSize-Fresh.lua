-- VoidHub V2 fresh entrypoint for GUI-size restoration (V372)
-- Loads only the active main V2 Share-script.lua. No V3 code.
if type(loadstring)~="function" then
    warn("[VOID HUB V2] This executor has no loadstring")
    return
end
local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/main/Share-script.lua"
local fresh=url.."?v2fullsize372="..tostring(os.time())..tostring(math.random(10000,99999))
local ok,src=pcall(function() return game:HttpGet(fresh) end)
if not ok or type(src)~="string" or src=="" then
    warn("[VOID HUB V2] Fresh loader URL failed, trying normal URL")
    ok,src=pcall(function() return game:HttpGet(url) end)
end
if not ok or type(src)~="string" or src=="" then
    warn("[VOID HUB V2] Cannot fetch loader: "..tostring(src))
    return
end
local fn,why=loadstring(src)
if not fn then
    warn("[VOID HUB V2] Loader compilation error: "..tostring(why))
    return
end
return fn()
