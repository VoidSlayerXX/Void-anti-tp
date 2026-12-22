-- VOID DIVINE V1 / SAFE READ-ONLY DIAGNOSTIC V2
-- Works independently of the full V1 GUI.
-- Does NOT invoke remotes, move players, or evade game protections.
print("[VD DIAG V2] Script entered")

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local p = Players.LocalPlayer
if not p then warn("[VD DIAG V2] Not running on a client"); return end

local pg = p:FindFirstChildOfClass("PlayerGui") or p:WaitForChild("PlayerGui", 8)
if not pg then warn("[VD DIAG V2] PlayerGui unavailable"); return end

local old = pg:FindFirstChild("VoidDivineV1Diagnostic")
if old then old:Destroy() end

-- FIRST create the visible panel. Data collection starts only AFTER it exists.
local gui = Instance.new("ScreenGui")
gui.Name = "VoidDivineV1Diagnostic"
gui.ResetOnSpawn = false
gui.Enabled = true
gui.DisplayOrder = 2000
gui.Parent = pg

local frame = Instance.new("Frame")
frame.Name = "Main"
frame.Size = UDim2.fromOffset(325, 236)
frame.Position = UDim2.fromOffset(22, 88)
frame.BackgroundColor3 = Color3.fromRGB(13, 13, 13)
frame.BorderColor3 = Color3.fromRGB(225, 225, 225)
frame.BorderSizePixel = 1
frame.Active = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 7)

local function makeText(t, posY, ht, size)
    local x = Instance.new("TextLabel")
    x.Size = UDim2.new(1, -18, 0, ht)
    x.Position = UDim2.fromOffset(9, posY)
    x.BackgroundTransparency = 1
    x.Text = t
    x.TextColor3 = Color3.fromRGB(245, 245, 245)
    x.TextSize = size
    x.Font = Enum.Font.Gotham
    x.TextXAlignment = Enum.TextXAlignment.Left
    x.TextWrapped = true
    x.Parent = frame
    return x
end

local heading = makeText("VOID DIVINE V1  |  DIAGNOSTIC V2", 7, 23, 14)
heading.Font = Enum.Font.GothamBold
local status = makeText("LOADED - select TEST GRAB or TEST BLOCK", 31, 33, 11)
status.TextColor3 = Color3.fromRGB(215, 215, 215)

local function makeButton(t, x, y)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(147, 34)
    b.Position = UDim2.fromOffset(x, y)
    b.Text = t
    b.TextColor3 = Color3.new(1,1,1)
    b.BackgroundColor3 = Color3.fromRGB(48,48,48)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
    return b
end
local grabBtn = makeButton("TEST GRAB", 9, 72)
local blockBtn = makeButton("TEST BLOCK", 169, 72)
local printBtn = makeButton("PRINT REPORT", 9, 112)
local exitBtn = makeButton("UNLOAD", 169, 112)
local countText = makeText("Events: 0", 151, 18, 11)
local latestText = makeText("Tap a test, then grab or block normally.", 174, 55, 10)
latestText.TextColor3 = Color3.fromRGB(190, 190, 190)
latestText.TextYAlignment = Enum.TextYAlignment.Top

warn("[VD DIAG V2] GUI created successfully")

local running = true
local mode = "OFF"
local untilTime = 0
local started = 0
local logs = {}
local lastLog = {}
local links = {}
local priorAttrs = {}
local priorProp = {}
local observed = {}
local priorPosition = nil
local priorChar = nil
local MAX = 200
local function subscribe(signal, callback)
    local con = signal:Connect(callback)
    table.insert(links, con)
    return con
end
local function stringify(v)
    if typeof(v) == "Instance" then return v.ClassName .. ":" .. v.Name end
    if typeof(v) == "Vector3" then
        return string.format("%.1f,%.1f,%.1f", v.X, v.Y, v.Z)
    end
    local r = tostring(v)
    if #r > 85 then r = string.sub(r, 1, 85) end
    return r
end
local function note(label, value)
    if mode == "OFF" then return end
    local msg = string.format("[VD-%s +%.1fs] %s: %s",
        mode, os.clock() - started, label, tostring(value))
    if lastLog[msg] then return end
    lastLog[msg] = true
    logs[#logs+1] = msg
    if #logs > MAX then
        table.remove(logs,1)
    end
    print(msg)
    countText.Text = "Events: " .. tostring(#logs)
    latestText.Text = string.sub(msg, 1, 190)
end
local function remotePaths()
    local found = 0
    for _, obj in ipairs(RS:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            local n = string.lower(obj.Name)
            if string.find(n, "grab", 1, true)
                or string.find(n, "carry", 1, true)
                or string.find(n, "block", 1, true)
                or string.find(n, "combat", 1, true) then
                note("REMOTE NAME ONLY", obj:GetFullName() .. " [" .. obj.ClassName .. "]")
                found = found + 1
            end
        end
    end
    note("REMOTE MATCH COUNT", found)
end
local function begin(name)
    mode = name
    started = os.clock()
    untilTime = started + 35
    logs, lastLog, priorAttrs, priorProp, observed = {}, {}, {}, {}, {}
    priorPosition, priorChar = nil, nil
    latestText.Text = "Capturing " .. name .. " behavior..."
    countText.Text = "Events: 0"
    status.Text = name .. " active for 35s. Perform the normal game action."
    note("START", "Place ID " .. tostring(game.PlaceId))
    remotePaths()
end
local function report()
    print("========== VOID DIVINE V1 DIAGNOSTIC REPORT ==========")
    print("GAME PLACE ID: " .. tostring(game.PlaceId))
    print("TEST: " .. mode .. " / TOTAL: " .. tostring(#logs))
    for _, entry in ipairs(logs) do print(entry) end
    print("================== END REPORT ========================")
    if type(writefile) == "function" then
        pcall(function()
            writefile("VoidDivineV1_Diagnostic.txt",
                "GAME PLACE ID: " .. tostring(game.PlaceId) .. "\n" ..
                table.concat(logs, "\n"))
        end)
    end
    status.Text = "Report printed to F9 Client console."
end
subscribe(grabBtn.Activated, function() begin("GRAB") end)
subscribe(blockBtn.Activated, function() begin("BLOCK") end)
subscribe(printBtn.Activated, report)
subscribe(exitBtn.Activated, function()
    if not running then return end
    running, mode = false, "OFF"
    for _,c in ipairs(links) do pcall(function() c:Disconnect() end) end
    if gui and gui.Parent then gui:Destroy() end
end)

-- Drag by heading on PC/mobile.
local moving = false
local startInput, original = nil, nil
subscribe(heading.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        moving = true
        startInput = input.Position
        original = frame.Position
    end
end)
subscribe(UIS.InputChanged, function(input)
    if moving and original and startInput and
        (input.UserInputType == Enum.UserInputType.MouseMovement
          or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - startInput
        frame.Position = UDim2.new(original.X.Scale, original.X.Offset + d.X,
            original.Y.Scale, original.Y.Offset + d.Y)
    end
end)
subscribe(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then moving = false end
end)

-- This records manual inputs; it does NOT simulate keys or call block.
subscribe(UIS.InputBegan, function(input, processed)
    if mode ~= "BLOCK" then return end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        note("KEY", input.KeyCode.Name .. " processed=" .. tostring(processed))
    elseif input.UserInputType == Enum.UserInputType.Touch then
        note("TOUCH", "screen touch processed=" .. tostring(processed))
    end
end)

local function snapshotAttributes(obj, prefix)
    if not obj then return end
    local ok, attrs = pcall(function() return obj:GetAttributes() end)
    if not ok then return end
    for key, value in pairs(attrs) do
        local k = prefix .. "." .. tostring(key)
        local txt = stringify(value)
        if priorAttrs[k] ~= txt then
            note("ATTRIBUTE " .. k, txt)
            priorAttrs[k] = txt
        end
    end
end

local function snapshotProperty(name, value)
    local txt = stringify(value)
    if priorProp[name] ~= txt then
        note("STATE " .. name, txt)
        priorProp[name] = txt
    end
end

local function watchJoints(character, tag)
    if not character then return end
    for _,obj in ipairs(character:GetDescendants()) do
        if obj:IsA("Weld") or obj:IsA("WeldConstraint")
            or obj:IsA("Motor6D") then
            local n = string.lower(obj.Name)
            if string.find(n, "grab", 1, true)
                or string.find(n, "carry", 1, true)
                or string.find(n, "hold", 1, true) then
                local key = tostring(obj)
                if not observed[key] then
                    observed[key] = true
                    local a,b = obj.Part0,obj.Part1
                    note("JOINT " .. tag, obj:GetFullName() ..
                        " (" .. stringify(a) .. " -> " .. stringify(b) .. ")")
                end
            end
        end
    end
end

task.spawn(function()
    while running do
        task.wait(0.18)
        if mode ~= "OFF" then
            if os.clock() > untilTime then
                note("FINISHED", "Press PRINT REPORT")
                status.Text = mode .. " finished. Press PRINT REPORT."
                mode = "OFF"
            else
                local character = p.Character
                local hum = character and character:FindFirstChildOfClass("Humanoid")
                local root = character and character:FindFirstChild("HumanoidRootPart")
                if character ~= priorChar then
                    priorChar = character
                    priorAttrs, priorProp, observed = {}, {}, {}
                    priorPosition = nil
                    note("CHARACTER", character and character.Name or "nil")
                end
                if character then
                    snapshotAttributes(p, "Player")
                    snapshotAttributes(character, "Character")
                    if hum then
                        snapshotAttributes(hum, "Humanoid")
                        snapshotProperty("HumanoidState", hum:GetState().Name)
                        snapshotProperty("PlatformStand", hum.PlatformStand)
                        snapshotProperty("Sit", hum.Sit)
                        snapshotProperty("WalkSpeed", hum.WalkSpeed)
                        snapshotProperty("Health", math.floor(hum.Health*10)/10)
                    end
                    if root then
                        snapshotAttributes(root, "RootPart")
                        snapshotProperty("Anchored", root.Anchored)
                        if priorPosition and (root.Position-priorPosition).Magnitude > 22 then
                            note("POSITION JUMP",
                                stringify(priorPosition) .. " -> " .. stringify(root.Position))
                        end
                        priorPosition = root.Position
                    end
                    if mode == "GRAB" then
                        watchJoints(character, "SELF")
                        -- Server may attach carrier joints to another player's avatar.
                        if root then
                            local scanned = 0
                            for _,other in ipairs(Players:GetPlayers()) do
                                if other ~= p and other.Character then
                                    local theirRoot = other.Character:FindFirstChild("HumanoidRootPart")
                                    if theirRoot and (theirRoot.Position-root.Position).Magnitude < 20 then
                                        watchJoints(other.Character, other.Name)
                                        scanned = scanned + 1
                                        if scanned >= 5 then break end
                                    end
                                end
                            end
                        end
                    elseif mode == "BLOCK" and hum then
                        local animator = hum:FindFirstChildOfClass("Animator")
                        if animator then
                            local ok, tracks = pcall(function()
                                return animator:GetPlayingAnimationTracks()
                            end)
                            if ok then
                                for _,track in ipairs(tracks) do
                                    local key = "anim-" .. tostring(track)
                                    if not observed[key] then
                                        observed[key] = true
                                        note("ANIMATION", track.Name)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)

print("[VD DIAG V2] Ready. Click TEST GRAB or TEST BLOCK.")
