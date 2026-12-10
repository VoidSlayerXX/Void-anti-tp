-- VoidHub V3 Command Bot add-on (V3 branch only).
-- Incoming commands control THIS CLIENT'S character; other users never run the hub.
-- Works with standard delivered chat; server-side combat validation still applies.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Chat = game:GetService("TextChatService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Me = Players.LocalPlayer
if not Me then return end

local env = _G
pcall(function() if type(getgenv) == "function" then env = getgenv() end end)
if type(env) == "table" and type(env.__VOIDHUB_V3_BOT_CLEANUP) == "function" then
    pcall(env.__VOIDHUB_V3_BOT_CLEANUP)
end

local active, gui, page, card, statusLabel, rosterLabel = true
local listeners, generation = {}, 0
local lastMessages = {}
local stateFile = "VoidHubV3_CommandBot_" .. tostring(Me.UserId) .. ".json"
local config = {enabled = false, users = {}}
-- Keep settings across executor re-execution even without readfile/writefile.
if type(env) == "table" and type(env.__VOIDHUB_V3_BOT_SETTINGS) == "table" then
    local previous = env.__VOIDHUB_V3_BOT_SETTINGS
    config.enabled = previous.enabled == true
    if type(previous.users) == "table" then
        for id, username in pairs(previous.users) do
            if tonumber(id) and type(username) == "string" then
                config.users[tostring(id)] = username
            end
        end
    end
end
local currentJob, botMessage = nil, "OFF. Add trusted players and enable the bot."

pcall(function()
    if type(readfile) == "function" then
        local saved = HttpService:JSONDecode(readfile(stateFile))
        if type(saved) == "table" then
            config.enabled = saved.enabled == true
            if type(saved.users) == "table" then
                for id, username in pairs(saved.users) do
                    if tonumber(id) and type(username) == "string" then
                        config.users[tostring(id)] = username
                    end
                end
            end
        end
    end
end)

local function save()
    if type(env) == "table" then
        env.__VOIDHUB_V3_BOT_SETTINGS = {
            enabled = config.enabled, users = table.clone(config.users)
        }
    end
    pcall(function()
        if type(writefile) == "function" then
            writefile(stateFile, HttpService:JSONEncode(config))
        end
    end)
end
local function bind(signal, callback)
    local connection = signal:Connect(callback)
    listeners[#listeners + 1] = connection
    return connection
end
local function say(message)
    botMessage = tostring(message)
    if statusLabel and statusLabel.Parent then statusLabel.Text = botMessage end
    print("[VOID HUB V3 BOT] " .. botMessage)
end
local function countUsers()
    local n = 0
    for _ in pairs(config.users) do n += 1 end
    return n
end
local function allowed(player)
    return player and (player == Me or config.users[tostring(player.UserId)] ~= nil)
end
local function trimmed(input)
    if type(input) ~= "string" then return "" end
    return input:match("^%s*(.-)%s*$") or ""
end
local function resolvePlayer(input)
    -- Prefer exact usernames, then exact display names, then unique
    -- prefixes, then unique contained matches. Never guess between players.
    local value = trimmed(input):gsub("^@", "")
    if value == "" or #value > 64 or value:lower() == "all" then
        return nil, "Use one specific player name (not ALL)."
    end
    local needle = value:lower()
    local tiers = {{}, {}, {}, {}, {}, {}}
    for _, plr in ipairs(Players:GetPlayers()) do
        local username = plr.Name:lower()
        local display = plr.DisplayName:lower()
        if username == needle then
            tiers[1][#tiers[1] + 1] = plr
        elseif display == needle then
            tiers[2][#tiers[2] + 1] = plr
        elseif username:sub(1, #needle) == needle then
            tiers[3][#tiers[3] + 1] = plr
        elseif display:sub(1, #needle) == needle then
            tiers[4][#tiers[4] + 1] = plr
        elseif username:find(needle, 1, true) then
            tiers[5][#tiers[5] + 1] = plr
        elseif display:find(needle, 1, true) then
            tiers[6][#tiers[6] + 1] = plr
        end
    end
    for _, matches in ipairs(tiers) do
        if #matches == 1 then return matches[1] end
        if #matches > 1 then
            table.sort(matches, function(a, b)
                return a.Name:lower() < b.Name:lower()
            end)
            local suggestions = {}
            for i = 1, math.min(#matches, 3) do
                suggestions[#suggestions + 1] = matches[i].Name
            end
            local suffix = #matches > 3 and ", ..." or ""
            return nil, "Multiple matches for '" .. value .. "': "
                .. table.concat(suggestions, ", ") .. suffix
                .. ". Type more of the username."
        end
    end
    return nil, "Player not in this server: " .. value
end
local function roots()
    local result = {}
    local pg = Me:FindFirstChildOfClass("PlayerGui")
    if pg then result[#result + 1] = pg end
    pcall(function() result[#result + 1] = game:GetService("CoreGui") end)
    pcall(function()
        if type(gethui) == "function" then result[#result + 1] = gethui() end
    end)
    return result
end
local function findHub()
    -- The V3 hub has TWO objects named Attack: a navigation TextButton
    -- and the actual Content/Attack ScrollingFrame. Always select the page.
    local bestGui, bestPage, bestScore = nil, nil, -1
    for _, root in ipairs(roots()) do
        local candidates = {}
        if root:IsA("ScreenGui") then
            candidates[#candidates + 1] = root
        end
        for _, node in ipairs(root:GetDescendants()) do
            if node:IsA("ScreenGui") then
                candidates[#candidates + 1] = node
            end
        end
        for _, candidate in ipairs(candidates) do
            local normalized = candidate.Name:lower():gsub("[^%w]", "")
            if normalized:find("voidhub", 1, true)
                or candidate:GetAttribute("VoidHubRelease") then
                local main = candidate:FindFirstChild("Main", true)
                local content = main and main:FindFirstChild("Content", true)
                local attack = content and content:FindFirstChild("Attack")
                if not (attack and attack:IsA("ScrollingFrame")) then
                    attack = nil
                    for _, node in ipairs(candidate:GetDescendants()) do
                        if node.Name == "Attack" and node:IsA("ScrollingFrame") then
                            attack = node
                            break
                        end
                    end
                end
                if attack then
                    local score = (candidate.Enabled and 10 or 0)
                        + (attack.Visible and 5 or 0)
                    if main and main:IsA("GuiObject") and main.Visible then
                        score += 10
                    end
                    if score > bestScore then
                        bestGui, bestPage, bestScore = candidate, attack, score
                    end
                end
            end
        end
    end
    return bestGui, bestPage
end

local function invokeAction(action, target)
    if not gui or not gui.Parent then return false, "V3 GUI not found." end
    local events = {
        bring = "VoidHubV271_BringRequest",
        jail = "VoidHubV255_JailRequest",
        locker = "VoidHubV255_LockerRequest",
    }
    if events[action] then
        local event = gui:FindFirstChild(events[action], true)
        if not event or not event:IsA("BindableEvent") then
            return false, events[action] .. " isn't ready."
        end
        local ok, problem = pcall(function() event:Fire(target.Name) end)
        if not ok then return false, tostring(problem) end
        return true
    elseif action == "void" then
        local bridge = gui:FindFirstChild("VoidHubV213_InstaBridge", true)
            or gui:FindFirstChild("VoidHubV206_InstaBridge", true)
        if not bridge or not bridge:IsA("BindableFunction") then
            return false, "V3 Void/Insta bridge isn't available."
        end
        local ok, result, reason = pcall(function() return bridge:Invoke(target) end)
        if not ok then return false, tostring(result) end
        if result == false then return false, tostring(reason or "Void refused") end
        return true
    end
    return false, "Unknown action."
end


-- Delegate .kill to the hub's existing Follow and Kill Aura controls.
-- Never create a second attack worker or change the core combat settings.
local function nativeControls()
    local movement = gui and gui:FindFirstChild("MovementFollow", true)
    local combat = gui and gui:FindFirstChild("AttackKillAuraTest", true)
    return {
        follow = movement and movement:FindFirstChild("FollowToggle", true),
        input = movement and movement:FindFirstChild("FollowTargetInput", true),
        aura = combat and combat:FindFirstChild("KillAuraToggle", true)
    }
end
local function nativeOn(button)
    if not button or not button:IsA("GuiButton") then return nil end
    local label = tostring(button.Text):upper()
    if label:find("OFF", 1, true) then return false end
    if label:find("ON", 1, true) then return true end
    return nil
end
local function pressNative(button)
    if not button then return false end
    -- Signal invocation is executor-dependent; never fake a changed GUI state.
    if type(firesignal) == "function" then
        local ok = pcall(firesignal, button.Activated)
        if ok then return true end
    end
    if type(getconnections) == "function" then
        local ok, connections = pcall(getconnections, button.Activated)
        if ok and type(connections) == "table" then
            local fired = false
            for _, connection in ipairs(connections) do
                local success = false
                if type(connection.Fire) == "function" then
                    success = pcall(function() connection:Fire() end)
                elseif type(connection.Function) == "function" then
                    success = pcall(connection.Function)
                end
                fired = fired or success
            end
            if fired then return true end
        end
    end
    return false
end
local function ensureNative(button, on)
    local before = nativeOn(button)
    if before == on then return true end
    if before == nil or not pressNative(button) then return false end
    -- Allow any queued GUI state update to complete.
    task.wait()
    return nativeOn(button) == on
end
local function restoreNative(job)
    local native = job and job.native
    if not native then return end
    local controls = native.controls
    if native.followChanged and controls.follow and controls.follow.Parent then
        if nativeOn(controls.follow) == true then
            pressNative(controls.follow)
        end
        if controls.input and controls.input.Parent then
            controls.input.Text = native.previousTarget
        end
        if native.followWasOn then
            pressNative(controls.follow)
        end
    end
    if native.auraChanged and controls.aura and controls.aura.Parent
        and nativeOn(controls.aura) == true then
        pressNative(controls.aura)
    end
end
local function prepareNativeKill(target)
    local controls = nativeControls()
    if not controls.follow or not controls.input or not controls.aura then
        return nil, "Follow / Kill Aura controls aren't loaded."
    end
    if not controls.input:IsA("TextBox")
        or nativeOn(controls.follow) == nil
        or nativeOn(controls.aura) == nil then
        return nil, "Follow / Kill Aura state isn't readable."
    end
    local native = {
        controls = controls,
        followWasOn = nativeOn(controls.follow),
        previousTarget = controls.input.Text,
        followChanged = false,
        auraChanged = false
    }
    -- If Follow is already chasing another target, retarget it cleanly.
    if native.followWasOn then
        if not ensureNative(controls.follow, false) then
            return nil, "Cannot retarget the native Follow switch."
        end
        native.followChanged = true
    end
    controls.input.Text = target.Name
    native.followChanged = true
    if not ensureNative(controls.follow, true) then
        restoreNative({native = native})
        return nil, "Cannot activate native Follow from Command Me."
    end
    if nativeOn(controls.aura) == false then
        if not ensureNative(controls.aura, true) then
            restoreNative({native = native})
            return nil, "Cannot activate native Kill Aura from Command Me."
        end
        native.auraChanged = true
    end
    return native
end

local function stopKill(reason)
    generation += 1
    local old = currentJob
    currentJob = nil
    if old then
        if old.anim then pcall(function() old.anim:Disconnect() end) end
        if old.root and old.root.Parent and old.hum and old.hum.Parent then
            pcall(function() old.hum:MoveTo(old.root.Position) end)
        end
        if old.mouseDown and old.vim then
            pcall(function()
                old.vim:SendMouseButtonEvent(old.x, old.y, 0, false, game, 0)
            end)
        end
        restoreNative(old)
    end
    if reason then say(reason) end
end

local function attackClick(job)
    -- Use exactly the local attack input that the existing PC Aura uses;
    -- no direct-damage remote or fabricated hit is sent.
    if type(mouse1click) == "function" then
        local ok = pcall(mouse1click)
        if ok then return true end
    end
    if not job.vim then return false end
    local camera = workspace.CurrentCamera
    if not camera then return false end
    local size = camera.ViewportSize
    local x, y = math.floor(size.X * 0.5), math.floor(size.Y * 0.5)
    local ok = pcall(function()
        job.vim:SendMouseButtonEvent(x, y, 0, true, game, 0)
        job.mouseDown, job.x, job.y = true, x, y
        task.wait(0.012)
        job.vim:SendMouseButtonEvent(x, y, 0, false, game, 0)
        job.mouseDown = false
    end)
    return ok
end

local function startKill(target, commander)
    stopKill()
    local char = Me.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local enemyHum = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then
        say("KILL: Your own character isn't alive/ready.")
        return
    end
    if not enemyHum or enemyHum.Health <= 0 then
        say("KILL: " .. target.Name .. " isn't alive.")
        return
    end
    local native, nativeError = prepareNativeKill(target)
    if not native then
        say("KILL unavailable: " .. tostring(nativeError))
        return
    end
    local job = {target = target, commander = commander, root = root, hum = hum,
        char = char, mouseDown = false, native = native}
    currentJob = job
    generation += 1
    local token = generation

    -- Only hide local outgoing attack tracks. Locomotion, blocking and emotes stay intact.
    local animator = hum:FindFirstChildOfClass("Animator")
    local protected = {"walk","run","idle","jump","fall","swim","climb","emote",
        "block","guard","parry","dance","sit","ragdoll","equip"}
    local attacks = {"punch","jab","hook","strike","swing","kick","attack",
        "uppercut","combo","m1","m2","melee"}
    if animator then
        job.anim = animator.AnimationPlayed:Connect(function(track)
            if currentJob ~= job then return end
            local name = (tostring(track.Name) .. " " ..
                tostring(track.Animation and track.Animation.Name or "")):lower()
            for _, word in ipairs(protected) do
                if name:find(word, 1, true) then return end
            end
            for _, word in ipairs(attacks) do
                if name:find(word, 1, true) then
                    pcall(function() track:AdjustWeight(0, 0.02) end)
                    return
                end
            end
        end)
    end
    say("KILL " .. target.Name .. ": " .. commander.Name ..
        " is controlling YOUR avatar via native Follow + Kill Aura.")
    task.spawn(function()
        while active and currentJob == job and generation == token do
            local targetChar = target.Character
            local th = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
            local tr = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
            if target.Parent ~= Players or not th or th.Health <= 0 then
                stopKill("KILL finished: " .. target.Name .. " died or left. Bot idle.")
                return
            end
            if Me.Character ~= char or not root.Parent or hum.Health <= 0 then
                stopKill("KILL cancelled: your avatar died or respawned.")
                return
            end
            if not tr then
                stopKill("KILL stopped: target is no longer loaded.")
                return
            end
            -- Follow and Kill Aura run their original, already-tested workers.
            -- The bot only monitors the target's life and cancellation.
            task.wait(0.10)
        end
    end)
end

local function handleCommand(sender, message)
    if not active or type(message) ~= "string" then return end
    local command, raw = trimmed(message):match("^%.([%a]+)%s*(.-)%s*$")
    if not command then return end
    command = command:lower()
    if command ~= "void" and command ~= "jail" and command ~= "locker"
        and command ~= "bring" and command ~= "kill" and command ~= "stop" then
        return
    end
    if not allowed(sender) then return end
    if command ~= "stop" and not config.enabled then return end
    local key = tostring(sender.UserId)
    local previous = lastMessages[key]
    local now = os.clock()
    local signature = command .. " " .. raw:lower()
    if previous and previous.text == signature and now - previous.time < 0.7 then
        return
    end
    lastMessages[key] = {text = signature, time = now}
    if command == "stop" then
        stopKill("STOP: cancelled by " .. sender.Name .. ".")
        return
    end
    local target, problem = resolvePlayer(raw)
    if not target then say(command:upper() .. ": " .. problem); return end
    if target == Me then
        say("Command refused: cannot target your own avatar.")
        return
    end
    -- Don't allow delegated users to target the other trusted controllers.
    if config.users[tostring(target.UserId)] then
        say("Command refused: target is an authorized controller.")
        return
    end
    if currentJob then stopKill("Previous KILL stopped; new command accepted.") end
    if command == "kill" then
        startKill(target, sender)
    else
        local success, reason = invokeAction(command, target)
        say(success and (sender.Name .. " requested " .. command:upper() ..
            " " .. target.Name .. " using YOUR avatar.")
            or (command:upper() .. ": " .. reason))
    end
end
-- Some experiences use legacy chat; never let an unavailable text-chat event
-- abort initialization of the Attack GUI and the Chatted fallback.
local chatBound, chatError = pcall(function()
    bind(Chat.MessageReceived, function(packet)
        if not packet or not packet.TextSource then return end
        local sender = Players:GetPlayerByUserId(packet.TextSource.UserId)
        if sender then handleCommand(sender, packet.Text) end
    end)
end)
if not chatBound then
    warn("[VOID HUB V3 BOT] TextChatService unavailable; using Player.Chatted: " .. tostring(chatError))
end

local function onPlayer(plr)
    bind(plr.Chatted, function(message) handleCommand(plr, message) end)
end
for _, plr in ipairs(Players:GetPlayers()) do onPlayer(plr) end
bind(Players.PlayerAdded, onPlayer)
bind(Players.PlayerRemoving, function(plr)
    if currentJob and currentJob.target == plr then
        stopKill("KILL stopped: target left the server.")
    end
end)

local function refreshRoster()
    if not rosterLabel or not rosterLabel.Parent then return end
    local names = {}
    for id, name in pairs(config.users) do
        names[#names + 1] = name .. " (" .. id .. ")"
    end
    table.sort(names)
    rosterLabel.Text = (#names == 0) and "No controllers added."
        or table.concat(names, "  |  ")
end
local function createUi(hub, attack)
    if not active then return end
    if gui == hub and card and card.Parent == attack then return end
    if card and card.Parent then card:Destroy() end
    gui, page = hub, attack

    -- V3G20: reliable append-only placement. Never move or cover Forcefield.
    -- Remove any older card first, including when executor globals did not
    -- survive a re-execution. Existing Attack controls stay in place.
    for _, node in ipairs(attack:GetChildren()) do
        if node.Name == "V3CommandBot" and node:IsA("GuiObject") then
            node:Destroy()
        end
    end

    -- Repair the original V3G17 top-shift when reusing an older GUI.
    if attack:GetAttribute("V3CommandBotTopSpace") == true then
        for _, node in ipairs(attack:GetChildren()) do
            if node:IsA("GuiObject") then
                local pos = node.Position
                node.Position = UDim2.new(pos.X.Scale, pos.X.Offset,
                    pos.Y.Scale, pos.Y.Offset - 324)
            end
        end
        attack:SetAttribute("V3CommandBotTopSpace", nil)
        local cs = attack.CanvasSize
        attack.CanvasSize = UDim2.new(cs.X.Scale, cs.X.Offset,
            cs.Y.Scale, math.max(0, cs.Y.Offset - 324))
    end

    -- V3G19 used to move the native second section and everything after it.
    -- Collapse that old inserted gap once, based on the recorded card anchor.
    local previousAnchor = attack:GetAttribute("V3CommandBotAfterForcefieldY")
    if type(previousAnchor) == "number" then
        local headings = {}
        for _, node in ipairs(attack:GetChildren()) do
            if node:IsA("TextLabel") and node.Name == "V1SectionTitle"
                and node.Position.Y.Offset >= 70 then
                headings[#headings + 1] = node
            end
        end
        table.sort(headings, function(a, b)
            return a.Position.Y.Offset < b.Position.Y.Offset
        end)
        if #headings >= 2 then
            local after = headings[2].Position.Y.Offset
            local marker = previousAnchor + 320 -- 296px card + 24px gap
            if math.abs(after - marker) <= 12 then
                local firstBottom = headings[1].Position.Y.Offset + 28
                for _, node in ipairs(attack:GetChildren()) do
                    if node:IsA("GuiObject") then
                        local y = node.Position.Y.Offset
                        if y >= headings[1].Position.Y.Offset and y < after then
                            firstBottom = math.max(firstBottom,
                                y + math.max(node.Size.Y.Offset,
                                    node.AbsoluteSize.Y))
                        end
                    end
                end
                local desired = math.max(firstBottom + 20, 125)
                local correction = after - desired
                if correction > 0 and correction < 600 then
                    for _, node in ipairs(attack:GetChildren()) do
                        if node:IsA("GuiObject")
                            and node.Position.Y.Offset >= after then
                            local pos = node.Position
                            node.Position = UDim2.new(pos.X.Scale, pos.X.Offset,
                                pos.Y.Scale, pos.Y.Offset - correction)
                        end
                    end
                    local cs = attack.CanvasSize
                    attack.CanvasSize = UDim2.new(cs.X.Scale, cs.X.Offset,
                        cs.Y.Scale, math.max(0, cs.Y.Offset - correction))
                end
            end
        end
        attack:SetAttribute("V3CommandBotAfterForcefieldY", nil)
    end

    -- V3G21: identify the actual NO HIT ANIMS controls, not an estimated
    -- section height. Search the live PVP tree (including nested labels).
    local function getLayoutBottom()
        local maxBottom, noHitStart, noHitBottom, maxOrder = 90, nil, nil, 0
        local native = {}
        local viewport = math.max(attack.AbsoluteSize.Y, 1)
        local function bounds(node)
            local top = node.Position.Y.Offset
                + node.Position.Y.Scale * viewport
            local height = math.max(node.Size.Y.Offset
                + node.Size.Y.Scale * viewport, node.AbsoluteSize.Y)
            -- Rendered coordinates account for UIListLayout and scale.
            local renderedTop = node.AbsolutePosition.Y
                - attack.AbsolutePosition.Y + attack.CanvasPosition.Y
            if node.AbsoluteSize.Y > 0
                and renderedTop >= 0 and renderedTop < 50000 then
                top = math.max(top, renderedTop)
            end
            return top, top + math.max(0, height)
        end
        for _, node in ipairs(attack:GetChildren()) do
            if node:IsA("GuiObject") and node ~= card
                and node.Name ~= "V3CommandBot"
                and node.Visible
                and not node.Name:find("InactiveNav", 1, true) then
                local top, bottom = bounds(node)
                if top >= 0 and top < 50000 and bottom < 60000 then
                    native[#native + 1] = {node = node, top = top, bottom = bottom}
                    maxBottom = math.max(maxBottom, bottom)
                    maxOrder = math.max(maxOrder, node.LayoutOrder)
                end
            end
        end
        for _, descendant in ipairs(attack:GetDescendants()) do
            if descendant ~= card and not descendant:IsDescendantOf(card)
                and (descendant:IsA("TextLabel")
                    or descendant:IsA("TextButton")
                    or descendant:IsA("Frame")) then
                local name = descendant.Name:lower()
                local visibleText = (descendant:IsA("TextLabel")
                    or descendant:IsA("TextButton"))
                    and tostring(descendant.Text):lower() or ""
                local combined = name .. " " .. visibleText
                local noHit = combined:find("no hit", 1, true)
                    or combined:find("nohit", 1, true)
                    or combined:find("no-hit", 1, true)
                if noHit and combined:find("anim", 1, true) then
                    local direct = descendant
                    while direct and direct.Parent ~= attack do
                        direct = direct.Parent
                    end
                    if direct and direct:IsA("GuiObject") then
                        local top, bottom = bounds(direct)
                        noHitStart = math.max(noHitStart or 0, top)
                        noHitBottom = math.max(noHitBottom or 0, bottom)
                    end
                end
            end
        end
        if noHitStart then
            -- Include every last-section card after the No Hit Anims heading.
            for _, item in ipairs(native) do
                if item.top >= noHitStart - 8 then
                    noHitBottom = math.max(noHitBottom, item.bottom)
                end
            end
        end
        return math.ceil(math.max(maxBottom, noHitBottom or 0)),
            noHitStart ~= nil, maxOrder
    end

    local cardHeight = 296
    local insertAt = 100
    local function placeAfterNoHit()
        if not active or not card or card.Parent ~= attack then return end
        local bottom, foundNoHit, maxOrder = getLayoutBottom()
        local layout = attack:FindFirstChildOfClass("UIListLayout")
        if layout then
            card.LayoutOrder = maxOrder + 100
        else
            local nextY = bottom + 24
            if card.Position.Y.Offset ~= nextY then
                card.Position = UDim2.fromOffset(0, nextY)
            end
        end
        local needed = bottom + cardHeight + 64
        if layout then needed = math.max(needed, layout.AbsoluteContentSize.Y + 28) end
        local cs = attack.CanvasSize
        if cs.Y.Offset < needed then
            attack.CanvasSize = UDim2.new(cs.X.Scale, cs.X.Offset,
                cs.Y.Scale, needed)
        end
        local version = card:FindFirstChild("Title")
        if version and version:IsA("TextLabel") then
            local caption = foundNoHit
                and "COMMAND ME  |  V3 G21 - AFTER NO HIT ANIMS"
                or "COMMAND ME  |  V3 G21 - BELOW PVP TOOLS"
            if version.Text ~= caption then version.Text = caption end
        end
        if attack:GetAttribute("V3CommandBotG21LocatedNoHit")
            ~= foundNoHit then
            attack:SetAttribute("V3CommandBotG21LocatedNoHit", foundNoHit)
            print("[VOID HUB V3 BOT G21] No Hit Anims anchor="
                .. tostring(foundNoHit) .. "; native bottom=" .. bottom)
        end
    end

    local main = hub:FindFirstChild("Main", true)
    local baseColor = (main and main:IsA("GuiObject"))
        and main.BackgroundColor3 or Color3.fromRGB(22, 23, 27)
    local textColor = Color3.fromRGB(240, 241, 245)
    local actionButtons = {}
    local toggle, input
    local paintTheme

    card = Instance.new("Frame")
    card.Name = "V3CommandBot"
    card.Position = UDim2.fromOffset(0, insertAt)
    card.Size = UDim2.fromOffset(880, cardHeight)
    card.BackgroundColor3 = baseColor
    card.BorderSizePixel = 0
    card.LayoutOrder = 100000
    card.ZIndex = 3
    card.Parent = attack
    local round = Instance.new("UICorner")
    round.CornerRadius = UDim.new(0, 10)
    round.Parent = card
    local border = Instance.new("UIStroke")
    border.Thickness = 1
    border.Transparency = 0.46
    border.Parent = card
    local accentLine = Instance.new("Frame")
    accentLine.Name = "ChromeAccentLine"
    accentLine.Position = UDim2.fromOffset(12, 0)
    accentLine.Size = UDim2.fromOffset(856, 2)
    accentLine.BorderSizePixel = 0
    accentLine.Parent = card
    -- Initial placement and subsequent fixes run after native V3 layout
    -- completes, including when No Hit Anims appears after Command Me.
    placeAfterNoHit()
    local thisCard = card
    task.spawn(function()
        while active and card == thisCard and thisCard.Parent == attack do
            local ok, why = pcall(placeAfterNoHit)
            if not ok then
                warn("[VOID HUB V3 BOT G21] Layout refresh error: " .. tostring(why))
            end
            task.wait(1.5)
        end
    end)
    print("[VOID HUB V3 BOT G21] Dynamic No Hit Anims placement active")

    local function label(name, txt, x, yPos, w, h, size)
        local item = Instance.new("TextLabel")
        item.Name, item.Text = name, txt
        item.Position = UDim2.fromOffset(x, yPos)
        item.Size = UDim2.fromOffset(w, h)
        item.BackgroundTransparency = 1
        item.TextColor3 = textColor
        item.Font = Enum.Font.Gotham
        item.TextSize = size or 13
        item.TextXAlignment = Enum.TextXAlignment.Left
        item.TextWrapped = true
        item.Parent = card
        return item
    end
    local function button(name, txt, x, yPos, w, callback)
        local item = Instance.new("TextButton")
        item.Name, item.Text = name, txt
        item.Position = UDim2.fromOffset(x, yPos)
        item.Size = UDim2.fromOffset(w, 36)
        item.BackgroundColor3 = Color3.fromRGB(80, 80, 88)
        item.TextColor3 = Color3.fromRGB(255, 255, 255)
        item.Font = Enum.Font.GothamBold
        item.TextSize = 12
        item.BorderSizePixel = 0
        item.Parent = card
        actionButtons[#actionButtons + 1] = item
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 8)
        c.Parent = item
        item.Activated:Connect(callback)
        return item
    end

    label("Title", "COMMAND ME  |  V3 G21 - BELOW PVP TOOLS", 16, 8, 830, 24, 16)
    label("Help", "Authorized players type .void / .jail / .locker / .bring / .kill NAME or .stop", 16, 35, 850, 35, 12)

    input = Instance.new("TextBox")
    input.Name = "ControllerUsername"
    input.Position = UDim2.fromOffset(16, 83)
    input.Size = UDim2.fromOffset(286, 36)
    input.PlaceholderText = "Add or remove exact username"
    input.Text = ""
    input.TextColor3 = Color3.fromRGB(20, 24, 35)
    input.BackgroundColor3 = Color3.fromRGB(247, 249, 253)
    input.Font = Enum.Font.Gotham
    input.TextSize = 13
    input.ClearTextOnFocus = false
    input.Parent = card
    local inputCorner = Instance.new("UICorner")
    inputCorner.CornerRadius = UDim.new(0, 8)
    inputCorner.Parent = input

    button("AddController", "ADD PLAYER", 316, 83, 130, function()
        local raw = trimmed(input.Text):gsub("^@", "")
        if raw == "" then say("Type a username first."); return end
        if countUsers() >= 10 then say("Maximum 10 controllers."); return end
        task.spawn(function()
            local plr = resolvePlayer(raw)
            local id, name
            if plr then
                id, name = plr.UserId, plr.Name
            else
                local ok, foundId = pcall(function()
                    return Players:GetUserIdFromNameAsync(raw)
                end)
                if ok and foundId then id, name = foundId, raw end
            end
            if not active or not id then
                say("ADD failed: use an exact Roblox username.")
                return
            end
            if id == Me.UserId then say("Your own account is already the owner."); return end
            config.users[tostring(id)] = name
            input.Text = ""
            save()
            refreshRoster()
            say("Authorized " .. name .. " (" .. tostring(countUsers()) .. "/10).")
        end)
    end)
    button("RemoveController", "REMOVE", 458, 83, 110, function()
        local raw = trimmed(input.Text):gsub("^@", "")
        if raw == "" then say("Type a username to remove."); return end
        local found
        for id, name in pairs(config.users) do
            if name:lower() == raw:lower() or id == raw then
                found = id
                break
            end
        end
        if not found then say("Controller not found in saved list."); return end
        config.users[found] = nil
        input.Text = ""
        save()
        refreshRoster()
        say("Controller removed.")
    end)
    toggle = button("CommandBotToggle", "", 581, 83, 142, function()
        config.enabled = not config.enabled
        if not config.enabled then stopKill() end
        save()
        toggle.Text = config.enabled and "BOT: ON" or "BOT: OFF"
        if paintTheme then paintTheme() end
        say(config.enabled and "ON. Trusted players can command YOUR avatar."
            or "OFF. Incoming commands disabled.")
    end)
    toggle.Text = config.enabled and "BOT: ON" or "BOT: OFF"
    button("CancelKill", "STOP", 735, 83, 120, function()
        stopKill("STOP: owner cancelled the active kill command.")
    end)

    label("RosterTitle", "TRUSTED CONTROLLERS (max 10, owner always allowed)", 16, 134, 820, 24, 12)
    rosterLabel = label("Roster", "", 16, 159, 840, 54, 12)
    refreshRoster()
    statusLabel = label("BotStatus", botMessage, 16, 226, 840, 52, 12)
    -- Mirror the exact same Settings attributes used by the V3 God Mode
    -- and Lock Emote cards. All colours update without re-execution.
    paintTheme = function()
        if not active or not card or card.Parent ~= attack then return end
        local bg = (main and main:IsA("GuiObject"))
            and main.BackgroundColor3 or baseColor
        local light = (bg.R * 0.22 + bg.G * 0.70 + bg.B * 0.08) > 0.48
        local fg = light and Color3.fromRGB(28, 29, 32)
            or Color3.fromRGB(243, 244, 247)
        local accent = hub:GetAttribute("V188ThemeAccent")
        if typeof(accent) ~= "Color3" then accent = fg end
        local edge = hub:GetAttribute("V188ThemeEdge")
        if typeof(edge) ~= "Color3" then edge = accent end
        local brightAccent = accent.R * 0.2126 + accent.G * 0.7152
            + accent.B * 0.0722 > 0.54
        local onAccent = brightAccent and Color3.fromRGB(18, 19, 21)
            or Color3.fromRGB(251, 251, 253)

        card.BackgroundColor3 = bg:Lerp(accent, light and 0.055 or 0.085)
        border.Color = edge
        accentLine.BackgroundColor3 = accent
        for _, node in ipairs(card:GetChildren()) do
            if node:IsA("TextLabel") then
                node.TextColor3 = node == statusLabel
                    and (light and Color3.fromRGB(72, 74, 79)
                        or Color3.fromRGB(179, 184, 195))
                    or fg
            end
        end
        input.BackgroundColor3 = bg:Lerp(fg, light and 0.09 or 0.18)
        input.TextColor3 = fg
        input.PlaceholderColor3 = fg:Lerp(bg, 0.47)
        for _, button in ipairs(actionButtons) do
            if button.Parent then
                if button == toggle and not config.enabled then
                    button.BackgroundColor3 = bg:Lerp(fg, light and 0.12 or 0.19)
                    button.TextColor3 = fg
                else
                    button.BackgroundColor3 = accent
                    button.TextColor3 = onAccent
                end
            end
        end
    end
    bind(hub:GetAttributeChangedSignal("V188ThemeAccent"), paintTheme)
    bind(hub:GetAttributeChangedSignal("V188ThemeEdge"), paintTheme)
    if main and main:IsA("GuiObject") then
        bind(main:GetPropertyChangedSignal("BackgroundColor3"), paintTheme)
    end
    paintTheme()
end

local function cleanup()
    if not active then return end
    active = false
    stopKill()
    for _, connection in ipairs(listeners) do
        pcall(function() connection:Disconnect() end)
    end
    listeners = {}
    if card and card.Parent then card:Destroy() end
end
if type(env) == "table" then env.__VOIDHUB_V3_BOT_CLEANUP = cleanup end

task.spawn(function()
    local nextLog = 0
    while active do
        local foundGui, attack = findHub()
        if foundGui and attack then
            if gui ~= foundGui or not card or card.Parent ~= attack then
                -- Give the original V3 attack layout a moment to finish.
                task.wait(2)
                if active and foundGui.Parent then
                    local ok, problem = pcall(createUi, foundGui, attack)
                    if not ok then
                        warn("[VOID HUB V3 BOT] ATTACK GUI ERROR: " .. tostring(problem))
                    else
                        print("[VOID HUB V3 BOT G21] Command Me dynamically anchored after No Hit Anims.")
                    end
                end
            end
        elseif os.clock() >= nextLog then
            nextLog = os.clock() + 12
            print("[VOID HUB V3 BOT] Waiting for the Attack GUI.")
        end
        task.wait(2)
    end
end)
print("[VOID HUB V3 BOT] Client command listener initialized")
