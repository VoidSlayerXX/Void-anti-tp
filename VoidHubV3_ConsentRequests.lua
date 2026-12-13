-- VoidHub V3 | Native PVP/Tools Notify - NORMAL Yes/No requests.
local __VOIDHUB_V3_NOTIFY_BUILD="R9_OPT_IN_BATCH15"
-- RequestPrompt call is grounded in the game's CarryUI.Controller:
-- RequestPrompt:FireServer(receiverAnim, requesterName, target,
--    offsetX, offsetY, offsetZ, rotationX, rotationY, rotationZ).
-- Opt-in only: recipient explicitly types "!voidnotify yes" in chat.
-- Attempts at most once per opted-in player, in groups of up to 15.
-- A player can withdraw with "!voidnotify no"; original Yes/No still works.
-- The game server may enforce proximity/rate constraints. V3 only.

local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local localPlayer=Players.LocalPlayer
if not localPlayer then return end
local scope=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then
        scope=getgenv()
    end
end)
if type(scope.__VOIDHUB_V3_CONSENT_CLEANUP)=="function" then
    pcall(scope.__VOIDHUB_V3_CONSENT_CLEANUP)
end

local notifyHealth={
    version=__VOIDHUB_V3_NOTIFY_BUILD,
    state="loading",
    mounted=false,
    currentPlayers=math.max(0,#Players:GetPlayers()-1),
    attempts=0,
    optedInCount=0,
    batchSize=15,
    lastStatus="",
}
scope.__VOIDHUB_V3_NOTIFY_STATUS=notifyHealth
print("[VOID HUB V3 NOTIFY R9] module started; GUI mount pending; hide native React prompt")

local alive=true
local active=false
local connections={}
local hiddenReactPrompts={}
local optedIn={}
local withdrawn={}
local sentPlayers={}
local selectedId=nil
local lastSend=-math.huge
local runId=0
local sweepRunning=false
local card=nil
local page=nil
local gui=nil
local statusLabel=nil
local toggleButton=nil
local sendButton=nil
local listFrame=nil
local listLayout=nil
local shiftedNative={}
local layoutSortOriginal=nil
local renderList
local refreshStatus
local sendOptInBatches

local function bind(signal,callback)
    local ok,connection=pcall(function()
        return signal:Connect(callback)
    end)
    if ok and connection then
        connections[#connections+1]=connection
    end
    return ok and connection or nil
end

-- Hide ONLY the native CarryUI controller's "React" interaction prompt.
-- The game's code creates this under another player's HumanoidRootPart.
-- Notify RequestPrompt + Yes/No request dialogs are separate and unchanged.
local function hideNativeReact(prompt)
    if not alive or not prompt or not prompt:IsA("ProximityPrompt") then return end
    if prompt.Name~="InteractionPrompt" or prompt.ActionText~="React" then return end
    local root=prompt.Parent
    if not root or root.Name~="HumanoidRootPart" then return end
    local target=Players:GetPlayerFromCharacter(root.Parent)
    if not target or target==localPlayer then return end
    if hiddenReactPrompts[prompt]==nil then
        hiddenReactPrompts[prompt]=prompt.Enabled
        notifyHealth.reactHidden=(notifyHealth.reactHidden or 0)+1
    end
    if prompt.Enabled then prompt.Enabled=false end
end

local function scanNativeReactPrompts()
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr~=localPlayer and plr.Character then
            local root=plr.Character:FindFirstChild("HumanoidRootPart")
            if root then
                for _,child in ipairs(root:GetChildren()) do
                    hideNativeReact(child)
                end
            end
        end
    end
end

-- The original CarryUI can create its native prompts after V3 loads.
-- Watch only new ProximityPrompts and apply the same exact-name filter.
bind(workspace.DescendantAdded,function(node)
    if node:IsA("ProximityPrompt") then hideNativeReact(node) end
end)
scanNativeReactPrompts()

local function destroy()
    if not alive then return end
    alive=false
    active=false
    notifyHealth.state="unloaded"
    notifyHealth.mounted=false
    for _,connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(connections)
    -- Restore the original prompt states when unloading/re-executing.
    for prompt,previousEnabled in pairs(hiddenReactPrompts) do
        if prompt and prompt.Parent then
            pcall(function() prompt.Enabled=previousEnabled end)
        end
    end
    table.clear(hiddenReactPrompts)
    runId=runId+1
    table.clear(sentPlayers)
    table.clear(optedIn)
    table.clear(withdrawn)
    -- Restore every native card if this module is unloaded/re-executed.
    for item,original in pairs(shiftedNative) do
        if item and item.Parent then pcall(function() item.Position=original end) end
    end
    table.clear(shiftedNative)
    if page and page.Parent and layoutSortOriginal then
        local layout=page:FindFirstChildOfClass("UIListLayout")
        if layout then pcall(function() layout.SortOrder=layoutSortOriginal end) end
    end
    if card and card.Parent then card:Destroy() end
    card=nil
    scope.__VOIDHUB_V3_CONSENT_CLEANUP=nil
end
scope.__VOIDHUB_V3_CONSENT_CLEANUP=destroy

local function round(target,r)
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,r or 9)
    corner.Parent=target
end

-- V3 CR3: locate the actual native Attack ScrollingFrame across executor GUIs.
local function findAttack()
    -- V3 CR3: Do not assume the GUI name contains "V3".
    -- The native V3 hub may use its older VoidHubV1/V2 screen name.
    local roots={}
    local pg=localPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then roots[#roots+1]=pg end
    pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
    pcall(function()
        if type(gethui)=="function" then
            local root=gethui()
            if root then roots[#roots+1]=root end
        end
    end)
    local seen={}
    local bestGui,bestPage,bestScore
    bestScore=-math.huge
    for _,root in ipairs(roots) do
        if root then
            local screens={}
            if root:IsA("ScreenGui") then screens[#screens+1]=root end
            for _,item in ipairs(root:GetDescendants()) do
                if item:IsA("ScreenGui") then screens[#screens+1]=item end
            end
            for _,screen in ipairs(screens) do
                if not seen[screen] then
                    seen[screen]=true
                    -- Search by CLASS, not just FindFirstChild("Attack"): the
                    -- navigation tab can also be named Attack.
                    local v3Marker=screen:FindFirstChild("DefenseGodMode",true)
                        or screen:FindFirstChild("AttackNoHitAnims",true)
                        or screen:FindFirstChild("V3R21ScriptWatchHeader",true)
                        or screen:FindFirstChild("ScriptWatch",true)
                    local attacks={}
                    for _,node in ipairs(screen:GetDescendants()) do
                        if node.Name=="Attack"
                            and node:IsA("ScrollingFrame") then
                            attacks[#attacks+1]=node
                        end
                    end
                    for _,attack in ipairs(attacks) do
                        local score=0
                        if screen.Enabled then score+=10 end
                        if screen:FindFirstChild("Defense",true) then score+=10 end
                        if screen:FindFirstChild("Movement",true) then score+=10 end
                        if screen:FindFirstChild("DefenseGodMode",true) then score+=100 end
                        if screen:FindFirstChild("AttackNoHitAnims",true) then score+=60 end
                        if screen:FindFirstChild("AttackCarryControl",true) then score+=30 end
                        if screen:FindFirstChild("ScriptWatch",true) then score+=30 end
                        if screen:FindFirstChild("V3ConsentRequestsCard",true) then score+=60 end
                        if string.find(string.lower(screen.Name),"void",1,true) then score+=15 end
                        -- This is the V3 loader: never mount inside an old V2 GUI.
                        if v3Marker and score>bestScore then
                            bestGui,bestPage,bestScore=screen,attack,score
                        end
                    end
                end
            end
        end
    end
    if bestPage then return bestGui,bestPage end
end


-- V3 NOTIFY R2: use a native-style card at the END of PVP/Tools.
-- The real V3 page uses its own section organizer (Counter TP > Forcefield
-- > Bring > other tools). Never shift its child cards: the previous top-card
-- offset competed with that organizer and could overlap Forcefield.
local CARD_HEIGHT=254
local CARD_GAP=18
local function reflow()
    if not alive or not page or not page.Parent or not card or not card.Parent then
        return
    end
    local layout=page:FindFirstChildOfClass("UIListLayout")
    if layout then
        -- Preserve the native list's sort policy and every existing LayoutOrder.
        -- LayoutOrder is used by V3 when this page has a UIListLayout.
        local highest=-100000
        for _,item in ipairs(page:GetChildren()) do
            if item~=card and item:IsA("GuiObject") then
                highest=math.max(highest,item.LayoutOrder)
            end
        end
        if layout.SortOrder==Enum.SortOrder.LayoutOrder then
            card.LayoutOrder=highest+10
        end
        local total=math.ceil(layout.AbsoluteContentSize.Y+CARD_GAP+25)
        if page.CanvasSize.Y.Scale==0 and page.CanvasSize.Y.Offset<total then
            page.CanvasSize=UDim2.fromOffset(page.CanvasSize.X.Offset,total)
        end
        return
    end

    -- No native UIListLayout: read the original fixed Y positions exactly
    -- as authored, WITHOUT rewriting or shifting any other card.
    local bottom=0
    for _,item in ipairs(page:GetChildren()) do
        if item~=card and item:IsA("GuiObject")
            and item.Visible and item.Size.Y.Scale<2 then
            local height=math.max(item.Size.Y.Offset,
                item.AbsoluteSize.Y)
            local top=item.Position.Y.Offset
                +item.Position.Y.Scale*page.AbsoluteSize.Y
                -item.AnchorPoint.Y*height
            if top>=-15 and top<20000 and height>1 and height<2000 then
                bottom=math.max(bottom,top+height)
            end
        end
    end
    local y=math.ceil(bottom+CARD_GAP)
    local desired=UDim2.fromOffset(10,y)
    if card.Position~=desired then card.Position=desired end
    local total=y+CARD_HEIGHT+26
    if page.CanvasSize.Y.Scale==0 and page.CanvasSize.Y.Offset<total then
        page.CanvasSize=UDim2.fromOffset(page.CanvasSize.X.Offset,total)
    end
end


local function status(s)
    if not alive then return end
    if statusLabel and statusLabel.Parent then
        statusLabel.Text=tostring(s)
    end
    notifyHealth.lastStatus=tostring(s)
    print("[VOID HUB V3 NOTIFY R9] "..tostring(s))
end

-- R9: recipient opt-in is received from their own player chat messages.
-- This is only client-observed consent; no one is marked opted-in by the sender.
local BATCH_SIZE=15
local PAUSE_BETWEEN_BATCHES=0.75

local function updateOptInCount()
    local count=0
    for userId,allowed in pairs(optedIn) do
        if allowed and Players:GetPlayerByUserId(userId) then count+=1 end
    end
    notifyHealth.optedInCount=count
end

local function handleChatCommand(plr,message)
    if not alive or not plr or plr==localPlayer or plr.Parent~=Players
        or type(message)~="string" then return end
    local cmd=string.lower(message):gsub("^%s+",""):gsub("%s+$","")
    if cmd=="!voidnotify yes" then
        if withdrawn[plr.UserId] then
            -- A previously withdrawn player may freely opt in again.
            withdrawn[plr.UserId]=nil
        end
        if not optedIn[plr.UserId] then
            optedIn[plr.UserId]=true
            updateOptInCount()
            status("@"..plr.Name.." opted in to Notify. "
                ..tostring(notifyHealth.optedInCount).." opted in.")
            if renderList then renderList() end
            if active and sendOptInBatches and not sweepRunning then
                task.defer(sendOptInBatches)
            end
        end
    elseif cmd=="!voidnotify no" then
        optedIn[plr.UserId]=nil
        withdrawn[plr.UserId]=true
        updateOptInCount()
        status("@"..plr.Name.." opted out. No more requests queued for them.")
        if renderList then renderList() end
    end
end

local function listenPlayerChat(plr)
    if not plr or plr==localPlayer then return end
    bind(plr.Chatted,function(message)
        handleChatCommand(plr,message)
    end)
end

-- Both the modern TextChatService and legacy Player.Chatted are supported.
-- Double events are harmless because consent state is idempotent.
local gotTCS,TextChatService=pcall(function()
    return game:GetService("TextChatService")
end)
if gotTCS and TextChatService then
    bind(TextChatService.MessageReceived,function(message)
        local src=message.TextSource
        if not src then return end
        local sender=Players:GetPlayerByUserId(src.UserId)
        if sender then handleChatCommand(sender,message.Text) end
    end)
end

for _,plr in ipairs(Players:GetPlayers()) do listenPlayerChat(plr) end

local function eligible(plr)
    return alive and plr and plr~=localPlayer and plr.Parent==Players
        and optedIn[plr.UserId]==true and not withdrawn[plr.UserId]
        and not sentPlayers[plr.UserId]
end

-- Read real receiver animation and offset/rotation Value objects from the
-- live CarryUI emote buttons. Never invent these protocol arguments.
local function findEmoteSettings()
    local pg=localPlayer:FindFirstChildOfClass("PlayerGui")
    local carry=pg and pg:FindFirstChild("CarryUI")
    local frame=carry and carry:FindFirstChild("EmoteFrame")
    if not frame then return nil,"CarryUI.EmoteFrame not available" end
    local buttons={}
    for _,node in ipairs(frame:GetChildren()) do
        if node:IsA("TextButton") and
            node.Name:match("^EmoteButton") then
            buttons[#buttons+1]=node
        end
    end
    table.sort(buttons,function(a,b)
        return a.Name<b.Name
    end)
    for _,btn in ipairs(buttons) do
        local names={"ReceiverAnim","OffsetX","OffsetY","OffsetZ",
            "RotationX","RotationY","RotationZ"}
        local values={}
        local valid=true
        for _,name in ipairs(names) do
            local obj=btn:FindFirstChild(name)
            if not obj or not obj:IsA("ValueBase")
                or type(obj.Value)~="number" then
                valid=false
                break
            end
            values[#values+1]=obj.Value
        end
        if valid and values[1]>0 then
            return {name=btn.Name,values=values},nil
        end
    end
    return nil,"No configured carry emote with ReceiverAnim and offsets found"
end

local function getPromptRemote()
    local remote=ReplicatedStorage:FindFirstChild("RequestPrompt")
    if remote and remote:IsA("RemoteEvent") then return remote end
end

local function sendOnce(plr,quiet)
    if not active or not alive then return false end
    if sentPlayers[plr.UserId] then
        status("@"..plr.Name.." already got a request this session.")
        return false
    end
    if not eligible(plr) then
        status("@"..plr.Name.." has not opted in, withdrew, or was already notified.")
        return false
    end
    local remote=getPromptRemote()
    if not remote then
        status("RequestPrompt RemoteEvent not found. Nothing sent.")
        return false
    end
    local emote,reason=findEmoteSettings()
    if not emote then
        status(reason or "Configured emote not found.")
        return false
    end
    local p=emote.values
    -- Mark before FireServer to prevent duplicate bursts, even on failure.
    sentPlayers[plr.UserId]=true
    notifyHealth.attempts=notifyHealth.attempts+1
    lastSend=os.clock()
    local ok,err=pcall(function()
        remote:FireServer(p[1],localPlayer.Name,plr,
            p[2],p[3],p[4],p[5],p[6],p[7])
    end)
    if not quiet then
        if ok then
            status("Yes/No request attempted for @"..plr.Name..
                " using "..emote.name..". Server delivery not confirmed.")
        else
            status("Failed to send to @"..plr.Name..": "
                ..string.sub(tostring(err),1,110))
        end
        if renderList then renderList() end
    end
    return ok
end

-- Dispatch a bounded batch of consenting players in the SAME frame.
-- Never target all server users by default, and never repeat a recipient.
sendOptInBatches=function()
    if sweepRunning or not alive or not active then return end
    if not getPromptRemote() then
        status("RequestPrompt RemoteEvent missing. Nothing sent.")
        return
    end
    local emote,reason=findEmoteSettings()
    if not emote then
        status(reason or "No available emote settings; nothing sent.")
        return
    end
    local token=runId
    local queue={}
    for _,plr in ipairs(Players:GetPlayers()) do
        if eligible(plr) then queue[#queue+1]=plr end
    end
    table.sort(queue,function(a,b) return a.Name:lower()<b.Name:lower() end)
    if #queue==0 then
        status("No opted-in players waiting. Players type !voidnotify yes in chat.")
        return
    end
    sweepRunning=true
    task.spawn(function()
        local total=#queue
        local dispatched=0
        local batchNumber=0
        for first=1,total,BATCH_SIZE do
            if not alive or not active or token~=runId then break end
            batchNumber+=1
            local batchAttempts=0
            for index=first,math.min(first+BATCH_SIZE-1,total) do
                if not alive or not active or token~=runId then break end
                local plr=queue[index]
                -- There is no task.wait here: up to 15 targets per batch.
                if eligible(plr) then
                    if sendOnce(plr,true) then
                        dispatched+=1
                        batchAttempts+=1
                    end
                end
            end
            if renderList then renderList() end
            status("Opt-in batch "..batchNumber..": attempted "
                ..batchAttempts.." requests; "..dispatched.."/"..total
                ..". Server delivery not guaranteed.")
            if first+BATCH_SIZE<=total then
                task.wait(PAUSE_BETWEEN_BATCHES)
            end
        end
        sweepRunning=false
        if alive and active and token==runId then
            status("Opt-in batch run finished: "..dispatched.." request attempts.")
            -- Include players who opted in after the initial queue snapshot.
            for _,plr in ipairs(Players:GetPlayers()) do
                if eligible(plr) then
                    task.defer(sendOptInBatches)
                    break
                end
            end
        end
    end)
end

-- When a player declines, withdraw consent for this session.
local DeclineRequest=ReplicatedStorage:FindFirstChild("DeclineRequest")
if DeclineRequest and DeclineRequest:IsA("RemoteEvent") then
    bind(DeclineRequest.OnClientEvent,function(name)
        if type(name)~="string" then return end
        local plr=Players:FindFirstChild(name)
        if plr and plr~=localPlayer then
            optedIn[plr.UserId]=nil
            withdrawn[plr.UserId]=true
            updateOptInCount()
            if renderList then renderList() end
        end
    end)
end


bind(Players.PlayerAdded,function(plr)
    listenPlayerChat(plr)
    notifyHealth.currentPlayers=math.max(0,#Players:GetPlayers()-1)
    if renderList then renderList() end
end)
bind(Players.PlayerRemoving,function(plr)
    notifyHealth.currentPlayers=math.max(0,#Players:GetPlayers()-2)
    optedIn[plr.UserId]=nil
    withdrawn[plr.UserId]=nil
    updateOptInCount()
    if selectedId==plr.UserId then selectedId=nil end
    if renderList then renderList() end
end)


local function makeLabel(parent,name,caption,x,y,width,height,size,strong)
    local label=Instance.new("TextLabel")
    label.Name=name
    label.BackgroundTransparency=1
    label.Position=UDim2.fromOffset(x,y)
    label.Size=UDim2.new(1,width,0,height)
    label.Font=strong and Enum.Font.GothamBold or Enum.Font.Gotham
    label.TextSize=size or 12
    label.TextWrapped=true
    label.TextXAlignment=Enum.TextXAlignment.Left
    label.TextYAlignment=Enum.TextYAlignment.Center
    label.TextColor3=Color3.fromRGB(45,52,69)
    label.Text=caption
    label.Parent=parent
    return label
end

local function makeButton(parent,name,caption)
    local b=Instance.new("TextButton")
    b.Name=name
    b.Font=Enum.Font.GothamBold
    b.TextSize=12
    b.TextColor3=Color3.fromRGB(255,255,255)
    b.BackgroundColor3=Color3.fromRGB(82,93,111)
    b.Text=caption
    b.AutoButtonColor=true
    round(b,7)
    b.Parent=parent
    return b
end

-- V3 CR4: the packed V3 core may replace its ScreenGui during re-execute.
-- Remount the consent card if the old GUI/page is removed.
local mount
local remountScheduled=false
local function scheduleRemount()
    if not alive or remountScheduled then return end
    remountScheduled=true
    task.delay(0.9,function()
        remountScheduled=false
        if not alive then return end
        if card and card.Parent and gui and gui.Parent then return end
        notifyHealth.state="remounting"
        notifyHealth.mounted=false
        card=nil
        page=nil
        gui=nil
        statusLabel=nil
        toggleButton=nil
        sendButton=nil
        listFrame=nil
        listLayout=nil
        active=false
        runId=runId+1
        -- Restore native positions before re-adding the card; never stack offsets.
        for item,original in pairs(shiftedNative) do
            if item and item.Parent then pcall(function() item.Position=original end) end
        end
        table.clear(shiftedNative)
        layoutSortOriginal=nil
        if mount then
            local ok,err=pcall(mount)
            if not ok then warn("[VOID HUB V3 CONSENT CR4] Remount error: "..tostring(err)) end
        end
    end)
end

mount=function()
    notifyHealth.state="waiting_for_v3_gui"
    local parentGui,attack
    for attempt=1,180 do
        if not alive then return end
        parentGui,attack=findAttack()
        if parentGui and attack then break end
        task.wait(0.60)
    end
    if not attack then
        notifyHealth.state="error_gui_not_found"
        notifyHealth.lastStatus="V3 Attack page missing; cannot mount Notify."
        warn("[VOID HUB V3 NOTIFY R9] Native Attack ScrollingFrame not found. No card was mounted.")
        return
    end
    if not alive then return end
    gui,page=parentGui,attack
    notifyHealth.state="mounting"
    notifyHealth.guiName=gui:GetFullName()
    notifyHealth.pageName=page:GetFullName()

    local old=page:FindFirstChild("V3ConsentRequestsCard")
    if old then old:Destroy() end
    card=Instance.new("Frame")
    card.Name="V3ConsentRequestsCard"
    card.Size=UDim2.new(1,-20,0,CARD_HEIGHT)
    card.Position=UDim2.fromOffset(10,0)
    card.BackgroundColor3=Color3.fromRGB(244,246,250)
    card.BorderSizePixel=0
    card.Parent=page
    card.ClipsDescendants=true
    round(card,10)
    local outline=Instance.new("UIStroke")
    outline.Color=Color3.fromRGB(190,201,220)
    outline.Thickness=1
    outline.Parent=card

    local title=makeLabel(card,"Title","NOTIFY  |  OPT-IN BATCH 15  |  R9",14,6,-28,31,15,true)
    local instructions=makeLabel(card,"Instructions",
        "Opt in: !voidnotify yes  |  Opt out: !voidnotify no",
        14,35,-28,32,11,false)
    instructions.TextColor3=Color3.fromRGB(91,104,122)
    toggleButton=makeButton(card,"ConsentToggle","NOTIFY: OFF")
    toggleButton.Position=UDim2.new(0,14,0,73)
    toggleButton.Size=UDim2.new(0.5,-22,0,33)
    sendButton=makeButton(card,"ConsentSend","SEND OPT-INS IN BATCHES")
    sendButton.Position=UDim2.new(0.5,7,0,73)
    sendButton.Size=UDim2.new(0.5,-21,0,33)
    statusLabel=makeLabel(card,"Status","R9 loaded. Only opted-in players receive a request attempt.",
        14,113,-28,35,11,false)
    statusLabel.TextColor3=Color3.fromRGB(89,92,113)
    listFrame=Instance.new("ScrollingFrame")
    listFrame.Name="NotifyPlayers"
    listFrame.Position=UDim2.fromOffset(14,156)
    listFrame.Size=UDim2.new(1,-28,0,74)
    listFrame.BackgroundColor3=Color3.fromRGB(231,234,241)
    listFrame.BorderSizePixel=0
    listFrame.ScrollBarThickness=3
    listFrame.CanvasSize=UDim2.fromOffset(0,0)
    listFrame.Parent=card
    round(listFrame,6)
    listLayout=Instance.new("UIListLayout")
    listLayout.SortOrder=Enum.SortOrder.LayoutOrder
    listLayout.Padding=UDim.new(0,3)
    listLayout.Parent=listFrame

    local foot=makeLabel(card,"Footnote",
        "Batches of 15; once per consenting player; server may restrict.",
        14,231,-28,18,10,false)
    foot.TextColor3=Color3.fromRGB(104,118,137)

    -- Copy the actual Forcefield card's style, not hardcoded Notify colors.
    -- The user's Settings accent is applied to selected and ON states.
    local skinButtonColor=Color3.fromRGB(78,94,120)
    local skinAccent=Color3.fromRGB(95,152,218)
    local function applyTheme()
        if not alive or not card or not card.Parent or not gui then return end
        local reference=page:FindFirstChild("AttackPushForcefield")
            or page:FindFirstChild("AttackCounterTP")
            or page:FindFirstChild("AttackCarryControl")
        local bg=Color3.fromRGB(255,255,255)
        local textColor=Color3.fromRGB(34,38,49)
        if reference and reference:IsA("GuiObject") then
            bg=reference.BackgroundColor3
            local originalTitle=reference:FindFirstChildOfClass("TextLabel")
            if originalTitle then
                textColor=originalTitle.TextColor3
                title.Font=originalTitle.Font
            end
            local refBorder=reference:FindFirstChildOfClass("UIStroke")
            if refBorder then
                outline.Color=refBorder.Color
                outline.Thickness=refBorder.Thickness
                outline.Transparency=refBorder.Transparency
            end
            local nativeButton=reference:FindFirstChildWhichIsA("TextButton",true)
            if nativeButton then
                skinButtonColor=nativeButton.BackgroundColor3
                toggleButton.Font=nativeButton.Font
                sendButton.Font=nativeButton.Font
                toggleButton.TextColor3=nativeButton.TextColor3
                sendButton.TextColor3=nativeButton.TextColor3
            end
        end
        card.BackgroundColor3=bg
        local brightness=(bg.R+bg.G+bg.B)/3
        local subdued=(brightness<0.5)
            and Color3.fromRGB(177,185,204)
            or Color3.fromRGB(93,100,118)
        local accent=gui:GetAttribute("V188ThemeAccent")
        if typeof(accent)=="Color3" then skinAccent=accent end
        title.TextColor3=textColor
        instructions.TextColor3=subdued
        statusLabel.TextColor3=subdued
        foot.TextColor3=subdued
        listFrame.BackgroundColor3=(brightness<0.5)
            and bg:Lerp(Color3.new(1,1,1),0.07)
            or bg:Lerp(Color3.new(0,0,0),0.035)
        toggleButton.BackgroundColor3=active and skinAccent or skinButtonColor
        sendButton.BackgroundColor3=skinButtonColor
        if listFrame.Parent then
            for _,node in ipairs(listFrame:GetChildren()) do
                if node:IsA("TextButton") then
                    local userId=tonumber(string.match(node.Name,"^NotifyPlayer(%d+)$"))
                    node.BackgroundColor3=(userId and selectedId==userId)
                        and skinAccent or skinButtonColor
                    node.TextColor3=toggleButton.TextColor3
                elseif node:IsA("TextLabel") then
                    node.TextColor3=subdued
                end
            end
        end
    end

    renderList=function()
        if not alive or not listFrame or not listFrame.Parent then return end
        for _,child in ipairs(listFrame:GetChildren()) do
            if child:IsA("TextButton") or child:IsA("TextLabel") then
                child:Destroy()
            end
        end
        local users={}
        for _,plr in ipairs(Players:GetPlayers()) do
            if plr~=localPlayer then users[#users+1]=plr end
        end
        table.sort(users,function(x,y) return x.Name:lower()<y.Name:lower() end)
        notifyHealth.currentPlayers=#users
        if #users==0 then
            local label=makeLabel(listFrame,"Empty",
                "No other players in this server.",8,0,-16,30,11,false)
            label.LayoutOrder=1
        else
            for i,plr in ipairs(users) do
                local row=makeButton(listFrame,"NotifyPlayer"..tostring(plr.UserId),"")
                row.Size=UDim2.new(1,-4,0,30)
                row.LayoutOrder=i
                local selected=selectedId==plr.UserId
                local info=sentPlayers[plr.UserId] and "  /  ATTEMPTED"
                    or (withdrawn[plr.UserId] and "  /  OPTED OUT"
                    or (optedIn[plr.UserId] and "  /  OPTED IN"
                    or "  /  WAITING OPT-IN"))
                row.Text=(selected and "● " or "").."@"..plr.Name..info
                row.BackgroundColor3=selected and skinAccent or skinButtonColor
                row.Activated:Connect(function()
                    if not alive then return end
                    selectedId=plr.UserId
                    renderList()
                end)
            end
        end
        listFrame.CanvasSize=UDim2.fromOffset(0,math.max(32,#users*33))
        applyTheme()
    end

    bind(toggleButton.Activated,function()
        active=not active
        if not active then runId=runId+1 end
        toggleButton.Text=active and "NOTIFY: ON" or "NOTIFY: OFF"
        applyTheme()
        if active then
            status("ON: sending to opted-in players, 15 per batch.")
            sendOptInBatches()
        else
            status("OFF. Pending requests stopped; already delivered prompts remain.")
        end
        if renderList then renderList() end
    end)
    bind(sendButton.Activated,function()
        if not active then
            status("Turn NOTIFY ON first.")
            return
        end
        if sweepRunning then
            status("Opt-in batch is still running.")
            return
        end
        sendOptInBatches()
    end)
    bind(gui.Destroying,scheduleRemount)
    bind(page.Destroying,scheduleRemount)
    bind(card.Destroying,scheduleRemount)
    bind(page.ChildAdded,function(child)
        if child~=card then task.defer(reflow) end
    end)
    bind(page.ChildRemoved,function(child)
        if child==card then scheduleRemount() else task.defer(reflow) end
    end)
    bind(page:GetPropertyChangedSignal("AbsoluteSize"),reflow)
    bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),applyTheme)
    renderList()
    reflow()
    task.spawn(function()
        while alive and card and card.Parent do
            task.wait(2)
            if not alive then break end
            reflow()
            applyTheme()
        end
    end)
    notifyHealth.state="mounted"
    notifyHealth.mounted=true
    notifyHealth.lastStatus=statusLabel.Text
    print("[VOID HUB V3 NOTIFY R9] Opt-in batches of 15 ready; native React hidden in "..page:GetFullName())
end

task.spawn(function()
    local ok,err=pcall(mount)
    if not ok then
        notifyHealth.state="error_mount"
        notifyHealth.lastStatus=tostring(err)
        warn("[VOID HUB V3 NOTIFY R9] UI install failed: "..tostring(err))
    end
end)
