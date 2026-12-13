-- VoidHub V3 | Notify card for native PVP/Tools (Attack) page.
-- One normal carry request per other player when enabled. No request flooding,
-- no acceptance override, and the other player can respond normally.
-- V3 only. The packed combat core is unchanged.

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

local alive=true
local active=false
local connections={}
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

local function bind(signal,callback)
    local ok,connection=pcall(function()
        return signal:Connect(callback)
    end)
    if ok and connection then
        connections[#connections+1]=connection
    end
    return ok and connection or nil
end

local function destroy()
    if not alive then return end
    alive=false
    active=false
    for _,connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(connections)
    runId=runId+1
    table.clear(sentPlayers)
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
    print("[VOID HUB V3 CONSENT] "..tostring(s))
end

local function eligible(plr)
    return plr and plr~=localPlayer and plr.Parent==Players
        and not sentPlayers[plr.UserId]
end

-- From the uploaded Auto Send & Accept snippet: CarryRequest is the
-- outbound RemoteEvent, while SendRequestGui is for incoming notifications.
-- Remote schema is game-specific and still needs an in-game test.
local function getCarryRemote()
    local r=ReplicatedStorage:FindFirstChild("CarryRequest")
    if r and r:IsA("RemoteEvent") then return r end
    return nil
end

local function sendOnce(plr)
    if not alive or not active then return false end
    if not eligible(plr) then return false end
    local remote=getCarryRemote()
    if not remote then
        status("CarryRequest RemoteEvent not found. Nothing sent.")
        return false
    end
    -- Mark before calling the remote so no response or error causes retry spam.
    sentPlayers[plr.UserId]=true
    lastSend=os.clock()
    local ok,err=pcall(function()
        remote:FireServer(plr,1,0,1,0,180,0)
    end)
    if ok then
        status("Sent one normal request to @"..plr.Name..
            " (game/server delivery not verified).")
    else
        status("Request attempt failed for @"..plr.Name..": "
            ..string.sub(tostring(err),1,90))
    end
    if renderList then renderList() end
    return ok
end

local function sendToAllOnce()
    if sweepRunning or not alive or not active then return end
    sweepRunning=true
    local token=runId
    task.spawn(function()
        local users={}
        for _,plr in ipairs(Players:GetPlayers()) do
            if eligible(plr) then users[#users+1]=plr end
        end
        table.sort(users,function(x,y) return x.Name:lower()<y.Name:lower() end)
        for _,plr in ipairs(users) do
            if not alive or not active or token~=runId then break end
            if eligible(plr) then
                sendOnce(plr)
                -- Gentle interval between recipients, not a Heartbeat flood.
                task.wait(2)
            end
        end
        sweepRunning=false
        if alive and active then
            status("Notify finished. No repeats to previously notified players.")
        end
    end)
end

bind(Players.PlayerAdded,function()
    if renderList then renderList() end
end)
bind(Players.PlayerRemoving,function(plr)
    -- Session-wide deduplication persists if the same player rejoins.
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
    local parentGui,attack
    for attempt=1,180 do
        if not alive then return end
        parentGui,attack=findAttack()
        if parentGui and attack then break end
        task.wait(0.60)
    end
    if not attack then
        warn("[VOID HUB V3 CONSENT CR3] Native Attack ScrollingFrame not found. No card was mounted.")
        return
    end
    if not alive then return end
    gui,page=parentGui,attack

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

    local title=makeLabel(card,"Title","NOTIFY  |  V3",14,6,-28,31,15,true)
    local instructions=makeLabel(card,"Instructions",
        "ON: one normal carry request per player, spaced 2 seconds apart.",
        14,35,-28,32,11,false)
    instructions.TextColor3=Color3.fromRGB(91,104,122)
    toggleButton=makeButton(card,"ConsentToggle","NOTIFY: OFF")
    toggleButton.Position=UDim2.new(0,14,0,73)
    toggleButton.Size=UDim2.new(0.5,-22,0,33)
    sendButton=makeButton(card,"ConsentSend","SEND ONCE TO SELECTED")
    sendButton.Position=UDim2.new(0.5,7,0,73)
    sendButton.Size=UDim2.new(0.5,-21,0,33)
    statusLabel=makeLabel(card,"Status","Ready. Notify starts OFF.",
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
        "No repeating prompts. Players can accept or decline normally.",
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
        if #users==0 then
            local label=makeLabel(listFrame,"Empty",
                "No other players in this server.",8,0,-16,30,11,false)
            label.LayoutOrder=1
        else
            for i,plr in ipairs(users) do
                local row=makeButton(listFrame,"NotifyPlayer"..tostring(plr.UserId),"")
                row.Size=UDim2.new(1,-4,0,30)
                row.LayoutOrder=i
                local ready=eligible(plr)
                local selected=selectedId==plr.UserId
                row.Text=(selected and "● " or "").."@"..plr.Name
                    ..(ready and "  /  READY" or "  /  SENT")
                row.BackgroundColor3=selected and skinAccent or skinButtonColor
                bind(row.Activated,function()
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
            status("ON. Sending one request per player, 2s apart.")
            sendToAllOnce()
        else
            status("OFF. Pending requests cancelled.")
        end
    end)
    bind(sendButton.Activated,function()
        local target=selectedId and Players:GetPlayerByUserId(selectedId)
        if target then
            if not active then
                status("Turn NOTIFY ON before sending.")
            elseif not eligible(target) then
                status("Already notified @"..target.Name.." this session.")
            else
                -- Never double-send while an automatic sweep is running.
                if sweepRunning then
                    status("Automatic notify is still running.")
                else
                    sendOnce(target)
                end
            end
        else
            status("Select a player first.")
        end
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
    print("[VOID HUB V3 NOTIFY R2] Notify is AFTER Forcefield and native PVP/Tools; OFF by default")
end

task.spawn(function()
    local ok,err=pcall(mount)
    if not ok then warn("[VOID HUB V3 CONSENT] UI install failed: "..tostring(err)) end
end)
