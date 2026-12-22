-- VoidHub V3 Selected Upgrades R1 (2026-12-22)
-- Self-contained companion. Does not replace the existing GUI or loader.
-- No hidden admin listeners, carry/teleport remotes, or mass player actions.
do
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local VirtualInputManager = game:GetService("VirtualInputManager")
    local HttpService = game:GetService("HttpService")
    local LocalPlayer = Players.LocalPlayer
    if not LocalPlayer then return end

    local env = _G
    pcall(function()
        if type(getgenv) == "function" and type(getgenv()) == "table" then
            env = getgenv()
        end
    end)
    if type(env.__VOIDHUB_V3_SELECTED_CLEANUP) == "function" then
        pcall(env.__VOIDHUB_V3_SELECTED_CLEANUP)
    end

    local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    gui = gui and gui:FindFirstChild("VoidHubV1")
    if not gui or not gui.Parent then
        warn("[VOID V3 SELECTED] Original VoidHubV1 GUI missing; no add-on installed")
        return
    end

    local alive = true
    local conns = {}
    local charConns = {}
    local auraButtons = {}
    local whitelist = {}
    local selectedId = nil
    local selectedName = ""
    local syncClicks = false
    local clickRate = 12 -- conservative client-input rate; never fires combat remotes
    local clickRange = 25
    local lastClick = 0
    local lastStatus = 0
    local configPath = "VoidHubV3_SelectedTargets.json"
    local tags = {}
    local items = {}
    local rebuild
    local refreshStatus

    local function listen(signal, fn, bucket)
        local c = signal:Connect(fn)
        table.insert(bucket or conns, c)
        return c
    end
    local function disconnect(bucket)
        for _, c in ipairs(bucket) do pcall(function() c:Disconnect() end) end
        table.clear(bucket)
    end
    local function getPlayer()
        if selectedId then return Players:GetPlayerByUserId(selectedId) end
        return nil
    end
    local function isProtected(player)
        return player and whitelist[tostring(player.UserId)] == true
    end
    local function save()
        env.__VOIDHUB_V3_SELECTED_TARGET = selectedName
        env.__VOIDHUB_V3_SELECTED_TARGET_USERID = selectedId
        env.__VOIDHUB_V3_SELECTED_WHITELIST = whitelist
        if type(writefile) == "function" then
            pcall(function()
                writefile(configPath, HttpService:JSONEncode({
                    whitelist = whitelist, target = selectedName, targetUserId = selectedId
                }))
            end)
        end
    end
    if type(readfile) == "function" then
        pcall(function()
            local cfg = HttpService:JSONDecode(readfile(configPath))
            if type(cfg) == "table" then
                if type(cfg.whitelist) == "table" then
                    for k, v in pairs(cfg.whitelist) do
                        if v == true then whitelist[tostring(k)] = true end
                    end
                end
                if type(cfg.target) == "string" then selectedName = cfg.target end
                if type(cfg.targetUserId) == "number" then selectedId = cfg.targetUserId end
            end
        end)
    end
    env.__VOIDHUB_V3_SELECTED_TARGET = selectedName
    env.__VOIDHUB_V3_SELECTED_TARGET_USERID = selectedId
    env.__VOIDHUB_V3_SELECTED_WHITELIST = whitelist

    local C_BG = Color3.fromRGB(20,20,22)
    local C_SURFACE = Color3.fromRGB(34,34,38)
    local C_EDGE = Color3.fromRGB(90,90,94)
    local C_TEXT = Color3.fromRGB(247,247,247)
    local C_DIM = Color3.fromRGB(184,184,184)
    local function rounded(obj, r)
        local u = Instance.new("UICorner")
        u.CornerRadius = UDim.new(0, r or 6)
        u.Parent = obj
        return obj
    end
    local function makeButton(parent, name, text, pos, size)
        local b = Instance.new("TextButton")
        b.Name = name
        b.Text = text
        b.TextColor3 = C_TEXT
        b.TextSize = 11
        b.Font = Enum.Font.GothamSemibold
        b.BackgroundColor3 = C_SURFACE
        b.BorderSizePixel = 0
        b.AutoButtonColor = true
        b.Position = pos
        b.Size = size
        b.Parent = parent
        rounded(b, 5)
        return b
    end
    local function makeLabel(parent, txt, pos, size)
        local t = Instance.new("TextLabel")
        t.BackgroundTransparency = 1
        t.Text = txt
        t.TextColor3 = C_DIM
        t.Font = Enum.Font.Gotham
        t.TextSize = 11
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.TextTruncate = Enum.TextTruncate.AtEnd
        t.Position = pos
        t.Size = size
        t.Parent = parent
        return t
    end

    -- Same ScreenGui, collapsed by default; no second window and no spacing edits.
    local overlay = Instance.new("Frame")
    overlay.Name = "VoidV3_SelectedUpgrades"
    overlay.BackgroundTransparency = 1
    overlay.Size = UDim2.new(1,0,1,0)
    overlay.ZIndex = 150
    overlay.Parent = gui

    local launcher = makeButton(overlay, "TargetsLauncher", "TARGETS", UDim2.new(1,-96,0,38), UDim2.fromOffset(84,24))
    launcher.AnchorPoint = Vector2.new(0,0)
    launcher.ZIndex = 152
    local panel = Instance.new("Frame")
    panel.Name = "TargetsPanel"
    panel.AnchorPoint = Vector2.new(1,0)
    panel.Position = UDim2.new(1,-12,0,66)
    panel.Size = UDim2.fromOffset(224,308)
    panel.BackgroundColor3 = C_BG
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.ZIndex = 151
    panel.Parent = overlay
    rounded(panel,7)
    local stroke = Instance.new("UIStroke")
    stroke.Color = C_EDGE
    stroke.Thickness = 1
    stroke.Parent = panel
    local heading = makeLabel(panel,"V3  /  TARGETS",UDim2.fromOffset(9,8),UDim2.fromOffset(178,20))
    heading.TextColor3 = C_TEXT
    heading.Font = Enum.Font.GothamBold
    heading.ZIndex = 152
    local close = makeButton(panel,"CloseTargets","×",UDim2.fromOffset(190,6),UDim2.fromOffset(26,22))
    close.ZIndex = 152
    local selection = makeLabel(panel,"Selected: none",UDim2.fromOffset(10,34),UDim2.fromOffset(203,18))
    selection.ZIndex = 152
    local playerList = Instance.new("ScrollingFrame")
    playerList.Name = "Players"
    playerList.Position = UDim2.fromOffset(9,58)
    playerList.Size = UDim2.fromOffset(206,157)
    playerList.BackgroundColor3 = C_SURFACE
    playerList.BorderSizePixel = 0
    playerList.ScrollBarThickness = 3
    playerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    playerList.CanvasSize = UDim2.new()
    playerList.ZIndex = 152
    playerList.Parent = panel
    rounded(playerList,5)
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0,2)
    layout.Parent = playerList
    local allow = makeButton(panel,"ProtectTarget","PROTECT: SELECT PLAYER",UDim2.fromOffset(9,222),UDim2.fromOffset(206,25))
    allow.ZIndex = 152
    local clickToggle = makeButton(panel,"SyncAuraClick","SYNC CLICK: OFF",UDim2.fromOffset(9,252),UDim2.fromOffset(206,25))
    clickToggle.ZIndex = 152
    local status = makeLabel(panel,"Select a player; Aura uses native V3 button.",UDim2.fromOffset(10,284),UDim2.fromOffset(206,17))
    status.TextSize = 10
    status.ZIndex = 152
    listen(launcher.Activated,function()
        panel.Visible = not panel.Visible
    end)
    listen(close.Activated,function() panel.Visible = false end)

    -- User-editable target selection. Only affects this companion's synchronized clicker.
    rebuild = function()
        for _, node in ipairs(items) do
            if node.Parent then node:Destroy() end
        end
        table.clear(items)
        local roster = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then table.insert(roster,p) end
        end
        table.sort(roster,function(a,b) return a.Name:lower() < b.Name:lower() end)
        for i, p in ipairs(roster) do
            local mark = isProtected(p) and "✓ " or ""
            local current = p.UserId == selectedId
            local b = makeButton(playerList,"Select_"..p.UserId,(current and "› " or "")..mark..p.Name,
                UDim2.fromOffset(2,0),UDim2.new(1,-7,0,24))
            b.LayoutOrder = i
            b.TextXAlignment = Enum.TextXAlignment.Left
            b.TextSize = 10
            b.ZIndex = 153
            if current then b.BackgroundColor3 = Color3.fromRGB(76,76,79) end
            table.insert(items,b)
            listen(b.Activated,function()
                if not alive then return end
                selectedId,selectedName = p.UserId,p.Name
                save()
                rebuild()
            end, charConns)
        end
        local p = getPlayer()
        selection.Text = p and ("Selected: "..p.Name) or (selectedName ~= "" and "Selected: "..selectedName or "Selected: none")
        allow.Text = p and (isProtected(p) and "REMOVE WHITELIST" or "ADD TO WHITELIST") or "PROTECT: SELECT PLAYER"
    end
    -- Row listeners are disconnected when rows rebuild to avoid stale closures.
    local originalRebuild = rebuild
    rebuild = function()
        disconnect(charConns)
        originalRebuild()
    end

    local function removeTag(p)
        local tag = tags[p]
        if tag then pcall(function() tag:Destroy() end) end
        tags[p] = nil
    end
    local function refreshTag(p)
        removeTag(p)
        if not alive or not p or p == LocalPlayer or not isProtected(p) then return end
        local char = p.Character
        local head = char and char:FindFirstChild("Head")
        if not head then return end
        local bb = Instance.new("BillboardGui")
        bb.Name = "VoidV3_Protected"
        bb.Adornee = head
        bb.AlwaysOnTop = true
        bb.StudsOffset = Vector3.new(0,3.2,0)
        bb.Size = UDim2.fromOffset(135,21)
        bb.MaxDistance = 125
        bb.Parent = head
        local txt = Instance.new("TextLabel")
        txt.BackgroundTransparency = 0.25
        txt.BackgroundColor3 = C_BG
        txt.Size = UDim2.fromScale(1,1)
        txt.Text = "✓ WHITELIST"
        txt.Font = Enum.Font.GothamSemibold
        txt.TextSize = 10
        txt.TextColor3 = C_TEXT
        txt.Parent = bb
        rounded(txt,5)
        tags[p] = bb
    end
    local function track(p)
        listen(p.CharacterAdded,function()
            task.delay(0.3,function()
                if alive then refreshTag(p) end
            end)
        end)
        if p.Character then refreshTag(p) end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then track(p) end
    end
    listen(Players.PlayerAdded,function(p)
        track(p)
        if alive then rebuild() end
    end)
    listen(Players.PlayerRemoving,function(p)
        removeTag(p)
        if selectedId == p.UserId then
            selectedId = nil
            selectedName = ""
            save()
        end
        task.defer(function() if alive then rebuild() end end)
    end)
    listen(allow.Activated,function()
        local p = getPlayer()
        if not p then return end
        local k = tostring(p.UserId)
        if whitelist[k] then whitelist[k] = nil else whitelist[k] = true end
        refreshTag(p)
        save()
        rebuild()
    end)
    rebuild()

    -- Aura bridge: never sends combat remotes, never enables the user's native aura.
    -- Sync clicks are optional and run only when a native Aura toggle is known ON.
    local function parseAura(button)
        local s = button.Text:lower()
        local on = s:match("%f[%a]on%f[%A]") or s:match("%f[%a]enabled%f[%A]")
        local off = s:match("%f[%a]off%f[%A]") or s:match("%f[%a]disabled%f[%A]")
        if on and not off then return true end
        if off and not on then return false end
        local att = button:GetAttribute("Enabled")
        if type(att) == "boolean" then return att end
        return nil
    end
    local function isNativeAuraButton(b)
        if not b:IsA("TextButton") or b:IsDescendantOf(overlay) then return false end
        local title = (b.Name.." "..b.Text):lower():gsub("[_%-%s]+"," ")
        return title:find("kill aura",1,true) ~= nil
            or title:find("pc aura",1,true) ~= nil
            or title:find("killaura",1,true) ~= nil
    end
    local function trackAura(b)
        if not isNativeAuraButton(b) or auraButtons[b] ~= nil then return end
        local flag = parseAura(b)
        auraButtons[b] = flag == nil and false or flag
        listen(b:GetPropertyChangedSignal("Text"),function()
            local v = parseAura(b)
            if v ~= nil then auraButtons[b] = v end
        end)
        listen(b.Activated,function()
            -- Prefer native state text; otherwise infer from user pressing its toggle.
            local previous = auraButtons[b]
            task.defer(function()
                if not alive then return end
                local v = parseAura(b)
                auraButtons[b] = v == nil and not previous or v
            end)
        end)
    end
    for _, node in ipairs(gui:GetDescendants()) do trackAura(node) end
    listen(gui.DescendantAdded, trackAura)

    local function auraEnabled()
        for b,v in pairs(auraButtons) do
            if b.Parent and v then return true end
        end
        return false
    end
    local function chooseTarget()
        local c = LocalPlayer.Character
        local own = c and c:FindFirstChild("HumanoidRootPart")
        if not own then return nil end
        local preferred = getPlayer()
        local function valid(p)
            if not p or p == LocalPlayer or isProtected(p) then return false end
            local ch = p.Character
            local h = ch and ch:FindFirstChildOfClass("Humanoid")
            local rp = ch and ch:FindFirstChild("HumanoidRootPart")
            return h and h.Health > 0 and rp and (own.Position-rp.Position).Magnitude <= clickRange
        end
        if preferred then return valid(preferred) and preferred or nil end
        local nearest, distance = nil, clickRange
        for _, p in ipairs(Players:GetPlayers()) do
            if valid(p) then
                local d = (own.Position-p.Character.HumanoidRootPart.Position).Magnitude
                if d < distance then nearest, distance = p,d end
            end
        end
        return nearest
    end
    local lastClickWarning = false
    local function safeClick()
        if type(mouse1click) == "function" then
            return pcall(mouse1click)
        end
        local camera = workspace.CurrentCamera
        if not camera then return false end
        local size = camera.ViewportSize
        local x,y = math.floor(size.X/2),math.floor(size.Y/2)
        return pcall(function()
            VirtualInputManager:SendMouseButtonEvent(x,y,0,true,game,0)
            VirtualInputManager:SendMouseButtonEvent(x,y,0,false,game,0)
        end)
    end
    refreshStatus = function()
        clickToggle.Text = syncClicks and "SYNC CLICK: ON" or "SYNC CLICK: OFF"
        if not syncClicks then status.Text = "Sync is optional; 12 CPS cap."
        elseif not auraEnabled() then status.Text = "Enable V3 Kill Aura to sync clicks."
        elseif not chooseTarget() then status.Text = "No valid target within 25 studs."
        else status.Text = "Synced to V3 Aura / 12 CPS" end
    end
    listen(clickToggle.Activated,function()
        syncClicks = not syncClicks
        refreshStatus()
    end)
    listen(RunService.Heartbeat,function()
        if not alive then return end
        local now = os.clock()
        if now-lastStatus > 0.6 then
            lastStatus = now
            if panel.Visible then refreshStatus() end
        end
        if not syncClicks or now-lastClick < 1/clickRate then return end
        if not auraEnabled() or UserInputService:GetFocusedTextBox() then return end
        local ch = LocalPlayer.Character
        local h = ch and ch:FindFirstChildOfClass("Humanoid")
        if not h or h.Health <= 0 or not chooseTarget() then return end
        lastClick = now
        if not safeClick() and not lastClickWarning then
            lastClickWarning = true
            warn("[VOID V3 SELECTED] Executor does not support automated mouse input")
            syncClicks = false
            refreshStatus()
        end
    end)
    refreshStatus()

    local function cleanup()
        if not alive then return end
        alive = false
        syncClicks = false
        disconnect(charConns)
        disconnect(conns)
        for p in pairs(tags) do removeTag(p) end
        if overlay.Parent then overlay:Destroy() end
        if env.__VOIDHUB_V3_SELECTED_CLEANUP == cleanup then
            env.__VOIDHUB_V3_SELECTED_CLEANUP = nil
        end
    end
    env.__VOIDHUB_V3_SELECTED_CLEANUP = cleanup
    listen(gui.Destroying, cleanup)
    print("[VOID HUB V3 SELECTED] Targeting, whitelist labels and optional Aura sync installed")
end
