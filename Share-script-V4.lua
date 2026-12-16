-- VOIDHUB V4 / ECLIPSE R11 FOUR-TAB LOADER (2026-12-16).
-- This file uses a new path to bypass cached copies of old V4 loaders.
local Players=game:GetService("Players")
local player=Players.LocalPlayer
if player then
    print("[VOIDHUB V4 ECLIPSE] Booting @"..tostring(player.Name)
        .." / display="..tostring(player.DisplayName))
end
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
if type(env)~="table" then env=_G end
local root="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v4/VoidHubV4_Main.lua"
local nonce="R11_ECLIPSE_"..tostring(os.time()).."_"..tostring(math.random(10000,99999))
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
if not ok then warn("[VOIDHUB V4 ECLIPSE] "..tostring(source)); return end
-- Validate stable safety and entry-point markers, NOT a hardcoded GUI
-- revision. A newer V4 GUI is valid and must not be rejected as "old".
local missing={}
if not source:find('"kaximbojorge"',1,true) then
    missing[#missing+1]="authorized username"
end
if not source:find("if not isAllowed then",1,true) then
    missing[#missing+1]="whitelist gate"
end
if not source:find("VoidHubV4_GUI.lua",1,true) then
    missing[#missing+1]="V4 GUI entry point"
end
if #missing>0 then
    warn("[VOIDHUB V4 ECLIPSE] Missing source elements: "..table.concat(missing,", "))
    warn("[VOIDHUB V4 ECLIPSE] The downloaded file may be outdated or incomplete.")
    return
end
print("[VOIDHUB V4 ECLIPSE] V4 source validated (GUI revision independent) ("..#source.." bytes).")
local fn,err=loadstring(source)
if type(fn)~="function" then warn("[VOIDHUB V4 ECLIPSE] Compile error: "..tostring(err)); return end
local success,why=pcall(fn)
if not success then warn("[VOIDHUB V4 ECLIPSE] Runtime error: "..tostring(why))
else print("[VOIDHUB V4 ECLIPSE] Boot completed (check F9 for any GUI or runtime errors).") end
