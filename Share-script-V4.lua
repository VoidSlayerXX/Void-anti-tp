-- VoidHub V4 / official loader (black and white / native interface).
-- Branch v4 only. V2 and V3 are unaffected.
local URL="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v4/VoidHubV4_Main.lua?rev=V4_INTRO_WHITELIST_R2_20261216"
local env=_G
pcall(function()
  if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
local source=nil
local readers={env.request,env.http_request}
if type(env.syn)=="table" then readers[#readers+1]=env.syn.request end
if type(env.http)=="table" then readers[#readers+1]=env.http.request end
for _,fn in ipairs(readers) do
  if type(fn)=="function" then
    local ok,r=pcall(fn,{Url=URL,Method="GET"})
    if ok and type(r)=="table" then
      local status=tonumber(r.StatusCode or r.Status)
      local body=r.Body or r.body
      if (not status or (status>=200 and status<300))
        and type(body)=="string" and #body>100000 then
        source=body
        break
      end
    end
  end
end
if not source then
  local ok,r=pcall(function() return game:HttpGet(URL) end)
  if not ok or type(r)~="string" or #r<100000 then
    warn("[VOID HUB V4] Download failed / incomplete: "..tostring(r))
    return
  end
  source=r
end
local compiled,why=loadstring(source)
if type(compiled)~="function" then
  warn("[VOID HUB V4] Compile failed: "..tostring(why))
  return
end
local ok,err=pcall(compiled)
if not ok then
  warn("[VOID HUB V4] Runtime failed: "..tostring(err))
else
  print("[VOID HUB V4] Loaded native black/white GUI.")
end
