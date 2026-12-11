-- VoidHub V3 compatibility check v1.0
-- Diagnostic only: does not load VoidHub, execute remotes, teleport, or modify gameplay.
-- Ask testers to run this BEFORE testing V3 and share the [V3 COMPAT] summary.
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local result = {version="1.0", platform="Unknown", capabilities={}, performance={}}
local function check(name, fn)
    local ok, value = pcall(fn)
    result.capabilities[name] = ok and (value == nil and "OK" or tostring(value))
        or ("FAIL: " .. tostring(value):sub(1, 160))
end

check("local_player", function()
    assert(Players.LocalPlayer, "not executing in a client")
    return "OK"
end)
check("loadstring", function()
    assert(type(loadstring)=="function", "missing")
    local f, err = loadstring("return (2 + 3)")
    assert(type(f)=="function", tostring(err))
    assert(f()==5, "incorrect result")
    return "OK"
end)
check("bit32", function()
    assert(type(bit32)=="table" and type(bit32.bxor)=="function", "missing")
    return bit32.bxor(5,3)==6 and "OK" or error("xor mismatch")
end)
check("getgenv", function()
    assert(type(getgenv)=="function", "missing")
    assert(type(getgenv())=="table", "no environment table")
    return "OK"
end)
check("httpget_api", function()
    assert(type(game.HttpGet)=="function", "game:HttpGet missing")
    return "present (network not tested)"
end)
check("executor_ui_api", function()
    if type(gethui)=="function" then return "gethui available" end
    return "gethui missing (optional)"
end)
check("local_memory_mb", function()
    local s=game:GetService("Stats")
    return math.floor(s:GetTotalMemoryUsageMb()+0.5)
end)
check("platform", function()
    local uis=game:GetService("UserInputService")
    if uis.TouchEnabled and not uis.KeyboardEnabled then
        result.platform="Touch"
    elseif uis.KeyboardEnabled then
        result.platform="Keyboard"
    else
        result.platform="Unknown"
    end
    return result.platform
end)

-- Sample idle frame rate for 2 seconds; does not simulate attacks or stress the server.
local frames=0
local start=os.clock()
local c=RunService.RenderStepped:Connect(function() frames=frames+1 end)
task.wait(2)
c:Disconnect()
local elapsed=math.max(os.clock()-start,0.001)
result.performance.idle_fps=math.floor((frames/elapsed)*10+0.5)/10
result.performance.sample_seconds=math.floor(elapsed*100+0.5)/100
local summary
local ok, encoded=pcall(function() return HttpService:JSONEncode(result) end)
summary=ok and encoded or "JSON encode unavailable"
print("[V3 COMPAT] " .. summary)
print("[V3 COMPAT] Diagnostic finished. Copy the summary or take a console screenshot.")
return result
