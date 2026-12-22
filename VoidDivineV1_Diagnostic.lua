-- VoidDivine V1 / Boys and Girls Highschool - READ-ONLY DIAGNOSTIC
-- This reports evidence for grab/block mechanics. It DOES NOT call remotes,
-- teleport, suppress anti-cheat, change character properties, or move others.
-- Test with VoidDivine V1 unloaded to prevent mixed signals.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then return end

local env = _G
pcall(function()
    if type(getgenv) == "function" and type(getgenv()) == "table" then
        env = getgenv()
    end
end)
if type(env.__VOIDDIVINE_DIAG_STOP) == "function" then
    pcall(env.__VOIDDIVINE_DIAG_STOP)
end

local alive, mode, endsAt = true, "IDLE", 0
local logs, connections, characterConnections = {}, {}, {}
local MAX_LOGS, TEST_LENGTH = 220, 45
local char, hum, root
local prevPosition, prevSnapshot, lastMotionLog = nil, nil, 0
local seenAnimations, recentlyLogged = {}, {}
local lastExternalScan = -math.huge
local ui, statusLabel, eventsLabel, countLabel

local function hook(signal, fn, list)
    local c = signal:Connect(fn)
    table.insert(list or connections, c)
    return c
end
local function disconnectAll(list)
    for _, c in ipairs(list) do pcall(function() c:Disconnect() end) end
    table.clear(list)
end
local function stringify(value)
    if typeof(value) == "Instance" then
        return value.ClassName .. ":" .. value.Name
    end
    if typeof(value) == "Vector3" then
        return ("(%.1f, %.1f, %.1f)"):format(value.X, value.Y, value.Z)
    end
    local s = tostring(value)
    if #s > 90 then s = s:sub(1, 87) .. "..." end
    return s
end
local function log(category, message)
    if not alive or mode == "IDLE" then return end
    local msg = ("[VD-DIAG %s +%.2fs] %s | %s"):format(
        mode, os.clock() - (endsAt - TEST_LENGTH), category, message)
    logs[#logs + 1] = msg
    if #logs > MAX_LOGS then table.remove(logs, 1) end
    print(msg)
    if eventsLabel and eventsLabel.Parent then
        local last = {}
        for i = math.max(1, #logs - 3), #logs do
            last[#last + 1] = logs[i]:gsub("^%[VD%-DIAG.-%] ", "")
        end
        eventsLabel.Text = table.concat(last, "\n")
    end
    if countLabel then countLabel.Text = "EVENTS: " .. tostring(#logs) end
end
local function logThrottled(key, period, category, message)
    local now = os.clock()
    if now - (recentlyLogged[key] or -math.huge) < period then return end
    recentlyLogged[key] = now
    log(category, message)
end
local function formatPos(pos)
    return pos and ("X %.1f | Y %.1f | Z %.1f"):format(pos.X,pos.Y,pos.Z) or "unknown"
end
local function captureAttrs(label, object)
    if not object then return end
    local a = object:GetAttributes()
    local pieces, n = {}, 0
    for key, value in pairs(a) do
        n += 1
        if n <= 20 then pieces[#pieces+1] = key .. "=" .. stringify(value) end
    end
    log("ATTR SNAPSHOT", label .. ": " .. (next(a) and table.concat(pieces, ", ") or "(none)"))
end
local function watchAttrs(label, object, list)
    if not object then return end
    captureAttrs(label, object)
    hook(object.AttributeChanged, function(attr)
        if mode == "IDLE" then return end
        logThrottled(label .. ":" .. attr, 0.07, "ATTR",
            label .. "." .. attr .. " -> " .. stringify(object:GetAttribute(attr)))
    end, list)
end
local function isInterestingObject(obj)
    if obj:IsA("Weld") or obj:IsA("WeldConstraint")
        or obj:IsA("Motor6D") or obj:IsA("AlignPosition")
        or obj:IsA("AlignOrientation") or obj:IsA("ObjectValue")
        or obj:IsA("BoolValue") then
        local name = obj.Name:lower()
        for _, word in ipairs({
            "grab", "carry", "hold", "block", "rag", "restrain",
            "stun", "drag", "weld", "combat", "joint"
        }) do
            if name:find(word,1,true) then return true end
        end
        -- New objects attached directly to the HumanoidRootPart can be significant.
        if obj.Parent and obj.Parent.Name == "HumanoidRootPart" then return true end
    end
    return false
end
local function objectInfo(obj)
    local result = obj.ClassName .. " " .. obj:GetFullName()
    if obj:IsA("Weld") or obj:IsA("WeldConstraint") then
        result ..= " | part0=" .. stringify(obj.Part0)
            .. " part1=" .. stringify(obj.Part1)
    elseif obj:IsA("BoolValue") or obj:IsA("ObjectValue") then
        result ..= " | value=" .. stringify(obj.Value)
    end
    return result
end
local watchedValueObjects = {}
local function watchRelevantValue(obj)
    if not obj or watchedValueObjects[obj] then return end
    if not (obj:IsA("BoolValue") or obj:IsA("ObjectValue")
        or obj:IsA("StringValue") or obj:IsA("IntValue")
        or obj:IsA("NumberValue")) then return end
    local n = obj.Name:lower()
    local relevant = false
    for _, key in ipairs({"grab","carry","hold","block","guard","stun","combat","restrain"}) do
        if n:find(key,1,true) then relevant = true; break end
    end
    if not relevant then return end
    watchedValueObjects[obj] = true
    log("VALUE SNAPSHOT", obj:GetFullName() .. " = " .. stringify(obj.Value))
    hook(obj.Changed, function(value)
        logThrottled("value:"..tostring(obj),0.08,"VALUE",
            obj:GetFullName() .. " -> " .. stringify(value))
    end,characterConnections)
end
local function recordCharacter(character)
    disconnectAll(characterConnections)
    watchedValueObjects = {}
    char = character
    hum = character:FindFirstChildOfClass("Humanoid")
    root = character:FindFirstChild("HumanoidRootPart")
    prevPosition = root and root.Position or nil
    prevSnapshot = nil
    seenAnimations = {}
    log("CHARACTER", "Character attached; root " .. formatPos(prevPosition))
    watchAttrs("Player", player, characterConnections)
    watchAttrs("Character", char, characterConnections)
    if hum then
        watchAttrs("Humanoid", hum, characterConnections)
        hook(hum.StateChanged, function(oldState, newState)
            log("HUM STATE", oldState.Name .. " -> " .. newState.Name)
        end, characterConnections)
        hook(hum.HealthChanged, function(newHealth)
            logThrottled("health", 0.08, "HEALTH", ("%.1f"):format(newHealth))
        end, characterConnections)
    end
    if root then watchAttrs("RootPart", root, characterConnections) end
    -- Dynamic objects/welds are useful for identifying a carry attachment.
    for _, obj in ipairs(character:GetDescendants()) do watchRelevantValue(obj) end
    hook(character.DescendantAdded, function(obj)
        watchRelevantValue(obj)
        if isInterestingObject(obj) then
            logThrottled("object+" .. tostring(obj), 0.2,
                "ADDED", objectInfo(obj))
        end
    end, characterConnections)
    hook(character.DescendantRemoving, function(obj)
        if isInterestingObject(obj) then
            logThrottled("object-" .. tostring(obj), 0.2,
                "REMOVED", objectInfo(obj))
        end
    end, characterConnections)
end

local function remoteScan()
    local results = {}
    for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            local n = obj.Name:lower()
            if n:find("block",1,true) or n:find("grab",1,true)
                or n:find("carry",1,true) or n:find("combat",1,true)
                or n:find("hold",1,true) then
                results[#results+1] = obj.ClassName .. " " .. obj:GetFullName()
            end
        end
    end
    table.sort(results)
    for i = 1, math.min(35, #results) do log("REMOTE PATH ONLY", results[i]) end
    log("REMOTE SCAN", tostring(#results) .. " name matches; none invoked")
end
local function snapshot()
    if not char or not hum or not root or not hum.Parent or not root.Parent then return nil end
    return {
        platform = hum.PlatformStand, sit = hum.Sit,
        speed = hum.WalkSpeed, jump = hum.JumpPower,
        hp = hum.Health, state = hum:GetState().Name,
        autoRotate = hum.AutoRotate, anchored = root.Anchored,
        equipped = (function()
            local t = char:FindFirstChildOfClass("Tool")
            return t and t.Name or "-"
        end)()
    }
end
local function compareSnapshot(a, b)
    if not a or not b then return end
    for key, value in pairs(b) do
        if a[key] ~= value then
            logThrottled("property:" .. key, 0.08, "PROPERTY",
                key .. ": " .. stringify(a[key]) .. " -> " .. stringify(value))
        end
    end
end
local function printReport()
    print("============== VOID DIVINE DIAGNOSTIC REPORT ==============")
    print("Place ID: " .. tostring(game.PlaceId))
    print("Captured events: " .. tostring(#logs))
    for _, line in ipairs(logs) do print(line) end
    print("======================= END REPORT =======================")
    if type(writefile) == "function" then
        local ok, err = pcall(function()
            writefile("VoidDivineV1_Diagnostic.txt",
                "Place ID: " .. tostring(game.PlaceId)
                .. "\n" .. table.concat(logs, "\n"))
        end)
        if ok then print("[VD-DIAG] Local file: VoidDivineV1_Diagnostic.txt")
        else warn("[VD-DIAG] Local file unavailable: " .. tostring(err)) end
    end
end

-- V3-style compact black/white diagnostic window, for PC and mobile.
local pg = player:WaitForChild("PlayerGui")
local previous = pg:FindFirstChild("VoidDivineV1Diagnostic")
if previous then previous:Destroy() end
ui = Instance.new("ScreenGui")
ui.Name = "VoidDivineV1Diagnostic"
ui.ResetOnSpawn = false
ui.DisplayOrder = 999
ui.Parent = pg

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(350, 250)
frame.Position = UDim2.new(0.5, -175, 0.24, 0)
frame.Active = true
frame.BackgroundColor3 = Color3.fromRGB(17,17,17)
frame.BorderColor3 = Color3.fromRGB(130,130,130)
frame.BorderSizePixel = 1
frame.Parent = ui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0,8)

local function label(txt, y, h, sz)
    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1,-20,0,h)
    t.Position = UDim2.fromOffset(10,y)
    t.BackgroundTransparency = 1
    t.Text = txt
    t.TextColor3 = Color3.fromRGB(241,241,241)
    t.TextSize = sz or 12
    t.Font = Enum.Font.Gotham
    t.TextWrapped = true
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = frame
    return t
end
local title = label("VOID DIVINE V1   |   DIAGNOSTIC", 7, 23, 15)
title.Font = Enum.Font.GothamBold
statusLabel = label("Select a test. Do NOT run V1 at the same time.",31,37,11)
local function button(txt, x, y, w)
    local b = Instance.new("TextButton")
    b.Position = UDim2.fromOffset(x,y)
    b.Size = UDim2.fromOffset(w,34)
    b.BackgroundColor3 = Color3.fromRGB(47,47,47)
    b.Text = txt
    b.TextColor3 = Color3.new(1,1,1)
    b.TextSize = 11
    b.Font = Enum.Font.GothamBold
    b.Parent = frame
    Instance.new("UICorner",b).CornerRadius = UDim.new(0,5)
    return b
end
local grabButton = button("TEST GRAB",10,77,158)
local blockButton = button("TEST BLOCK",181,77,159)
local reportButton = button("PRINT REPORT",10,116,158)
local stopButton = button("UNLOAD",181,116,159)
countLabel = label("EVENTS: 0",153,18,11)
eventsLabel = label("Latest events will appear here.",174,69,10)
eventsLabel.TextYAlignment = Enum.TextYAlignment.Top
eventsLabel.TextColor3 = Color3.fromRGB(188,188,188)
eventsLabel.TextTruncate = Enum.TextTruncate.AtEnd

-- Header draggable using mouse or touch.
local dragging, starting, originalPos, activeInput = false, nil, nil, nil
hook(title.InputBegan,function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging, starting, originalPos, activeInput = true, input.Position, frame.Position, input
    end
end)
hook(UIS.InputChanged,function(input)
    if not dragging or not originalPos then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input == activeInput then
        local d = input.Position - starting
        frame.Position = UDim2.new(originalPos.X.Scale,originalPos.X.Offset+d.X,
            originalPos.Y.Scale,originalPos.Y.Offset+d.Y)
    end
end)
hook(UIS.InputEnded,function(input)
    if input == activeInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging, activeInput = false,nil
    end
end)

local function beginTest(name)
    mode, endsAt = name, os.clock() + TEST_LENGTH
    lastExternalScan = -math.huge
    logs, recentlyLogged, prevSnapshot, prevPosition = {}, {}, nil, nil
    countLabel.Text = "EVENTS: 0"
    eventsLabel.Text = "Capturing passive game state..."
    statusLabel.Text = name .. " TEST: Now perform the normal in-game action."
    recordCharacter(player.Character or player.CharacterAdded:Wait())
    remoteScan()
    log("START", name .. " test; 45 seconds; no remotes invoked")
    local position = char and char:GetPivot().Position
    log("POSITION", "Starting " .. formatPos(position))
end
hook(grabButton.Activated,function() beginTest("GRAB") end)
hook(blockButton.Activated,function() beginTest("BLOCK") end)
hook(reportButton.Activated, printReport)

local function stop()
    if not alive then return end
    alive, mode = false, "IDLE"
    disconnectAll(characterConnections)
    disconnectAll(connections)
    if ui.Parent then ui:Destroy() end
    if env.__VOIDDIVINE_DIAG_STOP == stop then
        env.__VOIDDIVINE_DIAG_STOP = nil
    end
end
env.__VOIDDIVINE_DIAG_STOP = stop
hook(stopButton.Activated,stop)
hook(player.CharacterAdded, function(character)
    if mode ~= "IDLE" then recordCharacter(character) end
end)
hook(UIS.InputBegan,function(input,processed)
    if mode ~= "BLOCK" then return end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        logThrottled("key:"..input.KeyCode.Name,0.2,"MANUAL INPUT",
            "Key pressed " .. input.KeyCode.Name
            .. " | processed=" .. tostring(processed))
    elseif input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        logThrottled("screeninput",0.4,"MANUAL INPUT",
            tostring(input.UserInputType.Name) .. " | processed=" .. tostring(processed))
    end
end)

-- Read-only polls to observe jumps, property changes and animation playback.
task.spawn(function()
    while alive do
        task.wait(0.16)
        if mode == "IDLE" then continue end
        if os.clock() >= endsAt then
            local ended = mode
            log("END", "Test finished; tap PRINT REPORT")
            mode = "IDLE"
            statusLabel.Text = ended .. " TEST complete - tap PRINT REPORT (F9)"
            continue
        end
        statusLabel.Text = mode .. " TEST | " .. math.ceil(endsAt-os.clock())
            .. "s left | perform the normal action"
        if player.Character ~= char then
            if player.Character then
                recordCharacter(player.Character)
            else
                disconnectAll(characterConnections)
                char,hum,root=nil,nil,nil
                prevPosition=nil
                prevSnapshot=nil
            end
        end
        if not char then continue end
        hum = char:FindFirstChildOfClass("Humanoid")
        root = char:FindFirstChild("HumanoidRootPart")
        if not hum or not root then continue end

        local position = root.Position
        if prevPosition then
            local dist = (position-prevPosition).Magnitude
            if dist > 24 then
                log("POSITION JUMP", formatPos(prevPosition) .. " -> "
                    .. formatPos(position) .. (" | delta %.1f studs"):format(dist))
            end
        end
        prevPosition = position

        local nowSnapshot = snapshot()
        compareSnapshot(prevSnapshot, nowSnapshot)
        prevSnapshot = nowSnapshot

        -- Playback is only observed: animation tracks are not modified.
        local animator = hum:FindFirstChildOfClass("Animator")
        if animator then
            local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
            if ok then
                for _, track in ipairs(tracks) do
                    local key = tostring(track)
                    if not seenAnimations[key] then
                        seenAnimations[key] = true
                        local anim = track.Animation
                        logThrottled("anim:"..key,0.1,"ANIMATION",
                            tostring(track.Name) .. " (" ..
                            (anim and tostring(anim.AnimationId) or "?") .. ")")
                    end
                end
            end
        end
        if mode == "GRAB" then
            -- Relevant attachments on OUR character.
            for _, obj in ipairs(char:GetDescendants()) do
                if isInterestingObject(obj) then
                    logThrottled("present:" .. tostring(obj), 200, "ATTACHMENT",
                        objectInfo(obj))
                end
            end
            -- Carry welds can instead belong to the carrier. Passively
            -- inspect nearby characters for joints connected to OUR parts.
            if os.clock() - lastExternalScan >= 0.65 then
                lastExternalScan = os.clock()
                local scanned = 0
                for _, other in ipairs(Players:GetPlayers()) do
                    if other ~= player and other.Character then
                        local theirChar = other.Character
                        local theirRoot = theirChar:FindFirstChild("HumanoidRootPart")
                        if theirRoot and (theirRoot.Position - root.Position).Magnitude <= 32 then
                            for _, obj in ipairs(theirChar:GetDescendants()) do
                                if obj:IsA("Weld") or obj:IsA("WeldConstraint")
                                    or obj:IsA("Motor6D") then
                                    local a,b = obj.Part0,obj.Part1
                                    if (a and a:IsDescendantOf(char))
                                        or (b and b:IsDescendantOf(char)) then
                                        logThrottled("external:"..tostring(obj),200,
                                            "EXTERNAL JOINT",objectInfo(obj))
                                    end
                                end
                            end
                            scanned += 1
                            if scanned >= 8 then break end
                        end
                    end
                end
            end
        end
    end
end)

print("[VD-DIAG] Read-only diagnostic loaded. Test GRAB and BLOCK separately.")
