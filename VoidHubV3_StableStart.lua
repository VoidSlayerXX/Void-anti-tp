-- VoidHubV3 Stable Start / diagnostic launcher
-- This file does not hide an executor, bypass any server checks, or modify V3.
-- It keeps the original V3 GUI and all V3 modules as they currently exist.
-- Changes: prevent accidental duplicate startup and surface ordinary failures.

local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local player = Players.LocalPlayer
if not player then
    warn("[V3 STABLE] This loader runs only on a Roblox client")
    return
end

local env = _G
pcall(function()
    if type(getgenv) == "function" and type(getgenv()) == "table" then
        env = getgenv()
    end
end)

local TOKEN = "__VOIDHUB_V3_STABLE_STARTING_OR_LOADED"
if env[TOKEN] then
    warn("[V3 STABLE] Already started in this client session. Skipping duplicate launch.")
    return
end

-- Do not destroy or overwrite a GUI created by an earlier V3 session.
-- Duplicated execution can create conflicting loops and multiple panels.
local pg = player:FindFirstChildOfClass("PlayerGui")
if pg then
    for _, child in ipairs(pg:GetChildren()) do
        if child:IsA("ScreenGui") and (
            child.Name == "VoidHubV1" or child.Name == "VoidHubV2"
            or child.Name == "VoidHubV3") then
            warn("[V3 STABLE] Existing VoidHub GUI detected: " .. child.Name)
            warn("[V3 STABLE] Skipping duplicate startup. Rejoin to test a clean load.")
            return
        end
    end
end

env[TOKEN] = true
local began = os.clock()
local recent = {}
local function status(label, detail)
    local txt = ("[V3 STABLE +%.2fs] %s%s"):format(
        os.clock()-began, label,
        detail and (": " .. tostring(detail)) or ""
    )
    print(txt)
    recent[#recent + 1] = txt
    if #recent > 100 then table.remove(recent, 1) end
end

local messages = LogService.MessageOut:Connect(function(msg, kind)
    if tostring(msg):find("[V3 STABLE", 1, true) then return end
    if kind == Enum.MessageType.MessageError
        or kind == Enum.MessageType.MessageWarning then
        status("F9 " .. tostring(kind), msg)
    end
end)

local sourceUrl = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/main/VoidHubV3"
status("Downloading ORIGINAL V3 (unmodified)")
local got, source = pcall(function() return game:HttpGet(sourceUrl) end)
if not got or type(source) ~= "string" or #source == 0 then
    status("Download failed", source)
    messages:Disconnect()
    env[TOKEN] = nil
    return
end
status("Downloaded V3 bytes", #source)

if type(loadstring) ~= "function" then
    status("Compile unavailable", "loadstring is not available")
    messages:Disconnect()
    env[TOKEN] = nil
    return
end

local compileOk, compiled, why = pcall(loadstring, source)
if not compileOk or type(compiled) ~= "function" then
    status("Compile failed", compileOk and why or compiled)
    messages:Disconnect()
    env[TOKEN] = nil
    return
end
status("Compiled, entering ORIGINAL V3 startup")

local runOk, runResult = pcall(compiled)
if runOk then
    status("Main chunk returned", "async modules may continue initializing")
    -- Keep the startup guard active: V3 installs ongoing GUI/worker connections.
    -- Keep logging F9 warnings in case a deferred module fails later.
else
    status("Startup error", runResult)
    env[TOKEN] = nil
end
-- No hooks, remote changes, anti-cheat modifications, or external webhooks.
