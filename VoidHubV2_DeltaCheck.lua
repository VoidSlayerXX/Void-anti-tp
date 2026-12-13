-- VoidHub V2 / Delta diagnostic. Read-only checks until the normal V2 runtime starts.
-- This helper leaves the main V2 loader and whitelist unchanged.
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local player = Players.LocalPlayer
if not player then warn("[V2 DELTA CHECK] LocalPlayer unavailable"); return end

local pg = player:WaitForChild("PlayerGui", 15)
if not pg then warn("[V2 DELTA CHECK] PlayerGui unavailable"); return end
local old = pg:FindFirstChild("VoidHubV2DeltaCheck")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "VoidHubV2DeltaCheck"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 999
gui.Parent = pg

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 14)
panel.Size = UDim2.new(0.94, 0, 0, 326)
panel.BackgroundColor3 = Color3.fromRGB(18, 19, 23)
panel.BorderSizePixel = 0
panel.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(420, 340)
limit.Parent = panel
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -74, 0, 36)
title.Position = UDim2.fromOffset(12, 4)
title.BackgroundTransparency = 1
title.Text = "VOID HUB V2  /  DELTA CHECK"
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = Color3.fromRGB(250, 250, 250)
title.Parent = panel

local close = Instance.new("TextButton")
close.Name = "Close"
close.Position = UDim2.new(1, -42, 0, 6)
close.Size = UDim2.fromOffset(34, 30)
close.BackgroundColor3 = Color3.fromRGB(48, 48, 54)
close.Text = "X"
close.Font = Enum.Font.GothamBold
close.TextSize = 16
close.TextColor3 = Color3.new(1, 1, 1)
close.Parent = panel
close.Activated:Connect(function() gui:Destroy() end)

local output = Instance.new("TextBox")
output.Name = "Results"
output.Position = UDim2.fromOffset(11, 44)
output.Size = UDim2.new(1, -22, 1, -88)
output.BackgroundColor3 = Color3.fromRGB(29, 31, 36)
output.TextColor3 = Color3.fromRGB(240, 242, 247)
output.Font = Enum.Font.Code
output.TextSize = 13
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.TextWrapped = true
output.MultiLine = true
output.ClearTextOnFocus = false
output.TextEditable = false
output.Text = "Starting V2 diagnostic..."
output.Parent = panel

local copy = Instance.new("TextButton")
copy.Name = "Copy"
copy.Position = UDim2.new(0, 12, 1, -36)
copy.Size = UDim2.new(1, -24, 0, 28)
copy.BackgroundColor3 = Color3.fromRGB(62, 66, 77)
copy.Text = "COPY LOG  /  OR SEND SCREENSHOT"
copy.Font = Enum.Font.GothamBold
copy.TextSize = 12
copy.TextColor3 = Color3.new(1, 1, 1)
copy.Parent = panel

local lines = {}
local function log(s)
    local message = tostring(s)
    print("[V2 DELTA CHECK] " .. message)
    lines[#lines + 1] = message
    if #lines > 18 then table.remove(lines, 1) end
    if output.Parent then output.Text = table.concat(lines, "\n") end
end
copy.Activated:Connect(function()
    if type(setclipboard) == "function" then
        local ok = pcall(setclipboard, table.concat(lines, "\n"))
        copy.Text = ok and "COPIED" or "COPY FAILED - SEND SCREENSHOT"
    else
        copy.Text = "SEND A SCREENSHOT OF THIS PANEL"
    end
end)

local subscribed = LogService.MessageOut:Connect(function(message, typ)
    if type(message) ~= "string" then return end
    if string.find(message, "[VOID HUB", 1, true) and
       (typ == Enum.MessageType.MessageError or
        typ == Enum.MessageType.MessageWarning) then
        log("V2 LOG: " .. string.sub(message, 1, 190))
    end
end)
gui.Destroying:Connect(function()
    if subscribed then subscribed:Disconnect() end
end)

task.spawn(function()
    if not game:IsLoaded() then game.Loaded:Wait() end
    log("STEP 1 / Username: @" .. tostring(player.Name))
    log("Display name: " .. tostring(player.DisplayName))
    if string.lower(player.Name or "") == "whost4y" then
        log("Username matches WhosT4y's V2 whitelist entry.")
    elseif string.lower(player.DisplayName or "") == "tay" then
        log("NOTE: Tay is a display name, not an access username.")
    end
    if type(loadstring) ~= "function" then
        log("FAIL STEP 2 / Delta does not expose loadstring.")
        return
    end
    log("STEP 2 / loadstring available.")

    local url = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/main/VoidHubV2_Test.lua"
    log("STEP 3 / Downloading V2 main file...")
    local ok, source = pcall(function()
        return game:HttpGet(url .. "?deltacheck=" .. tostring(os.time()))
    end)
    if not ok or type(source) ~= "string" or source == "" then
        log("Cached URL failed; trying plain raw URL...")
        ok, source = pcall(function() return game:HttpGet(url) end)
    end
    if not ok or type(source) ~= "string" or source == "" then
        log("FAIL STEP 3 / Download: " .. string.sub(tostring(source), 1, 180))
        return
    end
    log("STEP 3 / Download OK: " .. tostring(#source) .. " bytes.")

    log("STEP 4 / Compiling V2 package...")
    local compiledOk, compiled, why = pcall(loadstring, source)
    source = nil
    if not compiledOk then
        log("FAIL STEP 4 / Exception: " .. string.sub(tostring(compiled), 1, 180))
        return
    end
    if type(compiled) ~= "function" then
        log("FAIL STEP 4 / Compile: " .. string.sub(tostring(why), 1, 180))
        return
    end
    log("STEP 4 / Compile OK.")
    log("STEP 5 / Starting normal V2 now...")

    local finished = false
    task.delay(20, function()
        if not finished and gui.Parent then
            log("STEP 5 / Still running after 20s; send this screen.")
        end
    end)
    local runOk, runResult = pcall(compiled)
    finished = true
    if not runOk then
        log("FAIL STEP 5 / Runtime: " .. string.sub(tostring(runResult), 1, 230))
        return
    end
    log("STEP 5 / Runtime returned normally.")
    local function findV2(root)
        if not root then return false end
        local success, obj = pcall(function()
            return root:FindFirstChild("VoidHubV2", true)
                or root:FindFirstChild("VoidHubV1", true)
        end)
        return success and obj ~= nil
    end
    task.wait(2)
    local found = findV2(pg)
    if not found then
        pcall(function() found = findV2(game:GetService("CoreGui")) end)
    end
    if not found and type(gethui) == "function" then
        pcall(function() found = findV2(gethui()) end)
    end
    log(found and "GUI detected. Tell owner if it is hidden."
        or "NO GUI detected. Send this full diagnostic.")
end)
