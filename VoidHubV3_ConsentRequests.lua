-- VoidHub V3 | Consent Request card for the native PVP/Tools (Attack) page.
-- No unsolicited requests, repeated prompts, opt-out bypass, or forced acceptance.
-- Only 1 request per explicit opt-in chat message; OFF stops immediately.
-- V3 only. Designed as an external module so the packed core remains unchanged.

local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local TextChatService=game:GetService("TextChatService")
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
local consents={}
local selectedId=nil
local lastSend=-math.huge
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
    table.clear(consents)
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
                        if score>bestScore then
                            bestGui,bestPage,bestScore=screen,attack,score
                        end
                    end
                end
            end
        end
    end
    if bestPage then return bestGui,bestPage end
end


local CARD_HEIGHT=254
local CARD_GAP=16
local function reflow()
    if not alive or not page or not page.Parent or not card or not card.Parent then return end
    local layout=page:FindFirstChildOfClass("UIListLayout")
    local needed
    if layout then
        if not layoutSortOriginal then layoutSortOriginal=layout.SortOrder end
        if layout.SortOrder~=Enum.SortOrder.LayoutOrder then
            layout.SortOrder=Enum.SortOrder.LayoutOrder
        end
        local minimum=0
        for _,item in ipairs(page:GetChildren()) do
            if item~=card and item:IsA("GuiObject") then
                minimum=math.min(minimum,item.LayoutOrder)
            end
        end
        card.LayoutOrder=minimum-100
        needed=math.ceil(layout.AbsoluteContentSize.Y+24)
    else
        -- The native Attack page uses fixed card positions. Shift native
        -- direct children ONCE; the new card remains at the top.
        local bottom=CARD_HEIGHT+CARD_GAP+20
        for _,item in ipairs(page:GetChildren()) do
            if item~=card and item:IsA("GuiObject") then
                if shiftedNative[item]==nil then
                    shiftedNative[item]=item.Position
                    item.Position=item.Position+UDim2.fromOffset(0,CARD_HEIGHT+CARD_GAP)
                end
                local height=math.max(item.Size.Y.Offset,item.AbsoluteSize.Y)
                local top=item.Position.Y.Offset
                    +item.Position.Y.Scale*page.AbsoluteSize.Y
                    -item.AnchorPoint.Y*height
                if top>=0 and top<20000 then
                    bottom=math.max(bottom,top+height+20)
                end
            end
        end
        if card.Position~=UDim2.fromOffset(10,8) then
            card.Position=UDim2.fromOffset(10,8)
        end
        needed=math.ceil(bottom)
    end
    if page:IsA("ScrollingFrame") and page.CanvasSize.Y.Offset<needed then
        page.CanvasSize=UDim2.new(
            page.CanvasSize.X.Scale,page.CanvasSize.X.Offset,0,needed)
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
    if not plr or plr==localPlayer or not plr.Parent then return false end
    local item=consents[plr.UserId]
    return item and item.allowed==true and item.used~=true
        and os.clock()<item.expiresAt
end

local function getPromptRemote()
    local r=ReplicatedStorage:FindFirstChild("RequestPrompt")
    if r and r:IsA("RemoteEvent") then return r end
    return nil
end

local function sendOnce(plr)
    if not active then status("Request mode OFF. Turn ON to enable."); return end
    if not eligible(plr) then status("No fresh opt-in. Player must type !vhreq on."); return end
    local now=os.clock()
    if now-lastSend<5 then
        status("Cooldown active. One request at most every 5 seconds.")
        return
    end
    local remote=getPromptRemote()
    if not remote then
        status("RequestPrompt RemoteEvent not found. Cannot safely send.")
        return
    end
    -- Consume consent BEFORE touching the remote; no retries or prompt flooding.
    consents[plr.UserId].used=true
    lastSend=now
    local ok,err=pcall(function()
        remote:FireServer(plr)
    end)
    if ok then
        status("One request attempted for @"..plr.Name..
            ". Server handling is unverified; ask them before retrying.")
    else
        status("Send failed: "..string.sub(tostring(err),1,125))
    end
    if renderList then renderList() end
end

local function receiveConsent(sender,message)
    if not alive or not sender or sender==localPlayer then return end
    if type(message)~="string" then return end
    local command=string.lower(message):gsub("^%s+",""):gsub("%s+$","")
    if command~="!vhreq on" and command~="!vhreq off" then return end
    local userId=sender.UserId
    local record=consents[userId]
    if record and record.lastMessage==command and
        os.clock()-(record.lastAt or 0)<1.5 then
        return -- Player.Chatted and MessageReceived may report the same message.
    end
    if command=="!vhreq off" then
        consents[userId]={
            allowed=false,used=true,expiresAt=0,
            lastMessage=command,lastAt=os.clock()
        }
        status("@"..sender.Name.." opted OUT. No requests to them.")
    else
        consents[userId]={
            allowed=true,used=false,expiresAt=os.clock()+120,
            lastMessage=command,lastAt=os.clock()
        }
        selectedId=userId
        status("@"..sender.Name.." opted in for ONE request (2-minute expiry).")
        if active then sendOnce(sender) end
    end
    if renderList then renderList() end
end

local observed={}
local function watchPlayer(plr)
    if plr==localPlayer or observed[plr] then return end
    observed[plr]=true
    bind(plr.Chatted,function(message)
        receiveConsent(plr,message)
    end)
end
for _,plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end
bind(Players.PlayerAdded,watchPlayer)
bind(Players.PlayerRemoving,function(plr)
    consents[plr.UserId]=nil
    observed[plr]=nil
    if selectedId==plr.UserId then selectedId=nil end
    if renderList then renderList() end
end)
pcall(function()
    bind(TextChatService.MessageReceived,function(message)
        local source=message.TextSource
        local plr=source and Players:GetPlayerByUserId(source.UserId)
        if plr then receiveConsent(plr,message.Text) end
    end)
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
    card.Position=UDim2.fromOffset(10,8)
    card.BackgroundColor3=Color3.fromRGB(244,246,250)
    card.BorderSizePixel=0
    card.Parent=page
    card.ClipsDescendants=true
    round(card,10)
    local outline=Instance.new("UIStroke")
    outline.Color=Color3.fromRGB(190,201,220)
    outline.Thickness=1
    outline.Parent=card

    local title=makeLabel(card,"Title","CONSENT REQUESTS  |  V3",14,6,-28,31,15,true)
    local instructions=makeLabel(card,"Instructions",
        "Players type  !vhreq on  in chat to opt in;  !vhreq off  to opt out.",
        14,35,-28,32,11,false)
    instructions.TextColor3=Color3.fromRGB(91,104,122)
    toggleButton=makeButton(card,"ConsentToggle","REQUEST MODE: OFF")
    toggleButton.Position=UDim2.new(0,14,0,73)
    toggleButton.Size=UDim2.new(0.5,-22,0,33)
    sendButton=makeButton(card,"ConsentSend","SEND ONCE TO SELECTED")
    sendButton.Position=UDim2.new(0.5,7,0,73)
    sendButton.Size=UDim2.new(0.5,-21,0,33)
    statusLabel=makeLabel(card,"Status","Ready. Request mode starts OFF.",
        14,113,-28,35,11,false)
    statusLabel.TextColor3=Color3.fromRGB(89,92,113)
    listFrame=Instance.new("ScrollingFrame")
    listFrame.Name="OptedInPlayers"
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
        "One request per fresh consent. No forced acceptance or repeat spam.",
        14,231,-28,18,10,false)
    foot.TextColor3=Color3.fromRGB(104,118,137)

    renderList=function()
        if not alive or not listFrame or not listFrame.Parent then return end
        for _,child in ipairs(listFrame:GetChildren()) do
            if child:IsA("TextButton") or child:IsA("TextLabel") then
                child:Destroy()
            end
        end
        local users={}
        for userId,record in pairs(consents) do
            if record.allowed and os.clock()<record.expiresAt then
                local plr=Players:GetPlayerByUserId(userId)
                if plr then users[#users+1]=plr end
            end
        end
        table.sort(users,function(a,b) return a.Name:lower()<b.Name:lower() end)
        if #users==0 then
            local label=makeLabel(listFrame,"Empty",
                "No opted-in players. Waiting for  !vhreq on",8,0,-16,30,11,false)
            label.LayoutOrder=1
        else
            for i,plr in ipairs(users) do
                local row=makeButton(listFrame,"ConsentPlayer"..tostring(plr.UserId),"")
                row.Size=UDim2.new(1,-4,0,30)
                row.LayoutOrder=i
                local allowed=eligible(plr)
                local selected=selectedId==plr.UserId
                row.Text=(selected and "● " or "").."@"..plr.Name
                    ..(allowed and "  /  READY" or "  /  USED")
                row.BackgroundColor3=selected
                    and Color3.fromRGB(51,118,106)
                    or Color3.fromRGB(78,94,120)
                bind(row.Activated,function()
                    if not alive then return end
                    selectedId=plr.UserId
                    renderList()
                end)
            end
        end
        listFrame.CanvasSize=UDim2.fromOffset(0,math.max(32,#users*33))
    end

    bind(toggleButton.Activated,function()
        active=not active
        toggleButton.Text=active and "REQUEST MODE: ON" or "REQUEST MODE: OFF"
        toggleButton.BackgroundColor3=active
            and Color3.fromRGB(45,140,112)
            or Color3.fromRGB(82,93,111)
        status(active and "ON. Waiting for opt-in. One request per opt-in."
            or "OFF. No requests will be sent.")
    end)
    bind(sendButton.Activated,function()
        local target=selectedId and Players:GetPlayerByUserId(selectedId)
        if target then sendOnce(target)
        else status("Select an opted-in player first.") end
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
    renderList()
    reflow()
    task.spawn(function()
        while alive and card and card.Parent do
            task.wait(2)
            if not alive then break end
            local expired=false
            for id,record in pairs(consents) do
                if record.allowed and os.clock()>=record.expiresAt then
                    record.allowed=false
                    expired=true
                end
            end
            if expired and renderList then renderList() end
            reflow()
        end
    end)
    print("[VOID HUB V3 CONSENT CR2] Card visible at TOP of native PVP/Tools; native cards shifted down; OFF by default")
end

task.spawn(function()
    local ok,err=pcall(mount)
    if not ok then warn("[VOID HUB V3 CONSENT] UI install failed: "..tostring(err)) end
end)
