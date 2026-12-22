-- VoidHubV3 optional diagnostics (read-only).
-- Purpose: record console warnings/errors during the original V3 startup.
-- No anti-cheat bypass, no hooks, no remote edits, no webhook/network reporting
-- other than fetching the original VoidHubV3 file.
local LOG = game:GetService("LogService")
local SOURCE = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/main/VoidHubV3"
local LOGFILE = "VoidHubV3_Diagnostic_Log.txt"
local started = os.clock()
local history = {}
local active = true
local lastLog = nil
local function record(msg)
    if not active then return end
    local line = ("[%.2fs] %s"):format(os.clock() - started, tostring(msg))
    history[#history + 1] = line
    if #history > 160 then table.remove(history, 1) end
    if type(writefile) == "function" then
        pcall(function() writefile(LOGFILE, table.concat(history, "\n")) end)
    end
    print("[V3-DIAG] " .. line)
end

-- Avoid capturing the log's own messages, which would create recursion.
local messageConnection
messageConnection = LOG.MessageOut:Connect(function(message, messageType)
    if tostring(message):find("[V3-DIAG]", 1, true) then return end
    if messageType == Enum.MessageType.MessageError
        or messageType == Enum.MessageType.MessageWarning then
        record("F9 " .. tostring(messageType) .. ": " .. tostring(message))
    end
end)

record("Read-only diagnostics started. Original V3 has not been modified.")
record("Fetching original VoidHubV3...")
local okFetch, scriptText = pcall(function() return game:HttpGet(SOURCE) end)
if not okFetch or type(scriptText) ~= "string" or #scriptText == 0 then
    record("FETCH ERROR: " .. tostring(scriptText))
    return
end
record("Original V3 fetched; bytes=" .. tostring(#scriptText))
if type(loadstring) ~= "function" then
    record("LOAD ERROR: loadstring unavailable")
    return
end
local okCompile, compiledOrError = pcall(loadstring, scriptText)
if not okCompile or type(compiledOrError) ~= "function" then
    record("COMPILE ERROR: " .. tostring(compiledOrError))
    return
end
record("Compilation completed; starting original V3")
local okRun, runError = pcall(compiledOrError)
if not okRun then
    record("V3 STARTUP ERROR: " .. tostring(runError))
else
    record("Original V3 main chunk returned; monitoring warnings/errors.")
end
-- Deliberately remains connected to log later errors; no periodic scans.
