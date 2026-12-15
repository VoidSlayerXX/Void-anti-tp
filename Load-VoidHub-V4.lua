-- VOIDHUB V4 / ECLIPSE MONO R4 FRESH LOADER (2026-12-16).
-- This file uses a new path to bypass cached copies of old V4 loaders.
local Players=game:GetService("Players")
local player=Players.LocalPlayer
if player then
    print("[VOIDHUB V4 R4] Booting @"..tostring(player.Name)
        .." / display="..tostring(player.DisplayName))
end
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
if type(env)~="table" then env=_G end
local root="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v4/VoidHubV4_Main.lua"
local nonce="R4_ECLIPSE_"..tostring(os.time()).."_"..tostring(math.random(10000,99999))
local url=root.."?v4_access_hotfix="..nonce
local function fetch()
    for _,reader in ipairs({env.request,env.http_request}) do
        if type(reader)=="function" then
            local ok,result=pcall(reader,{Url=url,Method="GET",Headers={["Cache-Control"]="no-cache"}})
            if ok and type(result)=="table" then
                local status=tonumber(result.StatusCode or result.Status)
                local body=result.Body or result.body
                if (not status or (status>=200 and status<300))
                    and type(body)=="string" and #body>100000 then
                    return body
                end
            end
        end
    end
    local ok,body=pcall(function() return game:HttpGet(url) end)
    if ok and type(body)=="string" and #body>100000 then return body end
    error("V4 Main download failed: "..tostring(body))
end
local ok,source=pcall(fetch)
if not ok then warn("[VOIDHUB V4 R4] "..tostring(source)); return end
if not source:find("V4 ACCESS HOTFIX R3",1,true)
    or not source:find("ECLIPSE CINEMATIC INTRO R4",1,true)
    or not source:find("V4_ECLIPSE_MONO_R2_20261216",1,true)
    or not source:find('"VoidDivineX"',1,true) then
    warn("[VOIDHUB V4 R4] OLD SOURCE RETURNED! V4 Eclipse R4 build not found. Check your loader or try a new Roblox session.")
    return
end
print("[VOIDHUB V4 R4] Eclipse R4 verified source loaded ("..#source.." bytes).")
local fn,err=loadstring(source)
if type(fn)~="function" then warn("[VOIDHUB V4 R4] Compile error: "..tostring(err)); return end
local success,why=pcall(fn)
if not success then warn("[VOIDHUB V4 R4] Runtime error: "..tostring(why))
else print("[VOIDHUB V4 R4] Boot finished. New Eclipse intro and GUI should be visible.") end
