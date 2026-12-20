-- VOID HUB V3 / KILL BOT R1
-- Native Attack-tab UI. Requires the matching server component in an
-- experience you own. No client-side forced teleport or damage exploit.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local me=Players.LocalPlayer
if not me then return end

local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then
        env=getgenv()
    end
end)
if type(env.__VOIDHUB_V3_KILLBOT_R1_STOP)=="function" then
    pcall(env.__VOIDHUB_V3_KILLBOT_R1_STOP)
end

local alive=true
local activeGui=nil
local activePage=nil
local card=nil
local usernameBox=nil
local resultLabel=nil
local remoteConnection=nil
local clickConnection=nil

local function status(message,good)
    if resultLabel and resultLabel.Parent then
        resultLabel.Text=tostring(message)
        resultLabel.TextColor3=good and Color3.fromRGB(134,235,178)
            or Color3.fromRGB(213,221,234)
    end
    print("[VOID HUB V3 KILL BOT] "..tostring(message))
end

local function findGuiAndAttack()
    local roots={me:FindFirstChildOfClass("PlayerGui")}
    pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
    pcall(function()
        if type(gethui)=="function" then roots[#roots+1]=gethui() end
    end)
    for _,root in ipairs(roots) do
        if root then
            for _,gui in ipairs(root:GetDescendants()) do
                if gui:IsA("ScreenGui")
                    and string.find(string.lower(gui.Name),"voidhub",1,true)
                    and not string.find(string.lower(gui.Name),"intro",1,true)
                    and not string.find(string.lower(gui.Name),"v2",1,true)
                    and gui:GetAttribute("V3NativeCombatLayout")==true
                    and gui:FindFirstChild("Main",true) then
                    local content=gui:FindFirstChild("Content",true)
                    local attack=content and content:FindFirstChild("Attack",true)
                    if attack and attack:IsA("ScrollingFrame") then
                        return gui,attack
                    end
                end
            end
        end
    end
    return nil,nil
end

local function layoutCard()
    if not (card and card.Parent and activePage and activePage.Parent) then return end
    local page=activePage
    local layout=page:FindFirstChildOfClass("UIListLayout")
    if layout then
        card.LayoutOrder=1000000
        local required=layout.AbsoluteContentSize.Y+24
        if page.CanvasSize.Y.Offset<required then
            page.CanvasSize=UDim2.fromOffset(0,required)
        end
        return
    end
    local bottom=12
    for _,item in ipairs(page:GetChildren()) do
        if item~=card and item:IsA("GuiObject") and item.Visible
            and item.Position.Y.Scale==0 then
            local size=item.Size.Y.Scale==0 and item.Size.Y.Offset
                or item.AbsoluteSize.Y
            if size>0 and size<1300 then
                bottom=math.max(bottom,item.Position.Y.Offset+size+12)
            end
        end
    end
    local newY=math.ceil(bottom)
    if card.Position.Y.Offset~=newY then
        card.Position=UDim2.fromOffset(9,newY)
    end
    local required=newY+card.Size.Y.Offset+24
    if page.CanvasSize.Y.Offset<required then
        page.CanvasSize=UDim2.new(page.CanvasSize.X.Scale,
            page.CanvasSize.X.Offset,0,required)
    end
end

local function disconnect()
    if clickConnection then clickConnection:Disconnect(); clickConnection=nil end
    if remoteConnection then remoteConnection:Disconnect(); remoteConnection=nil end
end
local function makeLabel(parent,name,txt,y,height,color)
    local x=Instance.new("TextLabel")
    x.Name=name
    x.BackgroundTransparency=1
    x.Size=UDim2.new(1,-28,0,height)
    x.Position=UDim2.fromOffset(14,y)
    x.Font=Enum.Font.GothamSemibold
    x.TextSize=11
    x.TextColor3=color or Color3.fromRGB(231,240,255)
    x.TextXAlignment=Enum.TextXAlignment.Left
    x.TextYAlignment=Enum.TextYAlignment.Center
    x.TextWrapped=true
    x.Text=txt
    x.Parent=parent
    return x
end
local function getRemote()
    local candidate=RS:FindFirstChild("VoidHubV3KillBotRequest")
    if not candidate then candidate=RS:FindFirstChild("KillBotRequest") end
    if candidate and candidate:IsA("RemoteEvent") then return candidate end
    return nil
end

local function install(gui,page)
    disconnect()
    if card and card.Parent then card:Destroy() end
    activeGui,activePage=gui,page
    local old=page:FindFirstChild("VoidHubV3KillBotR1")
    if old then old:Destroy() end

    card=Instance.new("Frame")
    card.Name="VoidHubV3KillBotR1"
    card.Size=UDim2.new(1,-18,0,164)
    card.Position=UDim2.fromOffset(9,0)
    card.LayoutOrder=1000000
    card.BackgroundColor3=Color3.fromRGB(19,28,42)
    card.BorderSizePixel=0
    card.Parent=page
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,10)
    corner.Parent=card
    local stroke=Instance.new("UIStroke")
    stroke.Color=Color3.fromRGB(118,186,253)
    stroke.Transparency=0.35
    stroke.Parent=card

    local title=makeLabel(card,"Title","KILL BOT  /  SERVER AUTHORIZED",7,24)
    title.Font=Enum.Font.GothamBold
    title.TextSize=13

    usernameBox=Instance.new("TextBox")
    usernameBox.Name="KillBotUsername"
    usernameBox.Position=UDim2.fromOffset(14,39)
    usernameBox.Size=UDim2.new(1,-28,0,34)
    usernameBox.BackgroundColor3=Color3.fromRGB(35,49,68)
    usernameBox.TextColor3=Color3.fromRGB(249,250,255)
    usernameBox.PlaceholderColor3=Color3.fromRGB(164,180,200)
    usernameBox.PlaceholderText="Exact Roblox username (not display name)"
    usernameBox.Text=""
    usernameBox.ClearTextOnFocus=false
    usernameBox.Font=Enum.Font.Gotham
    usernameBox.TextSize=12
    usernameBox.Parent=card
    local inputCorner=Instance.new("UICorner")
    inputCorner.CornerRadius=UDim.new(0,6)
    inputCorner.Parent=usernameBox

    local button=Instance.new("TextButton")
    button.Name="KillBotSubmit"
    button.Position=UDim2.fromOffset(14,81)
    button.Size=UDim2.new(1,-28,0,33)
    button.BackgroundColor3=Color3.fromRGB(158,46,53)
    button.TextColor3=Color3.fromRGB(255,255,255)
    button.Text="TP TARGET TO (0,50,0) + ELIMINATE"
    button.Font=Enum.Font.GothamBold
    button.TextSize=11
    button.AutoButtonColor=true
    button.Parent=card
    local buttonCorner=Instance.new("UICorner")
    buttonCorner.CornerRadius=UDim.new(0,6)
    buttonCorner.Parent=button

    resultLabel=makeLabel(card,"KillBotStatus",
        "Requires the owner-authorized KillBot server script in your game.",
        120,32,Color3.fromRGB(188,200,220))
    local lastSend=-math.huge
    clickConnection=button.Activated:Connect(function()
        local name=string.match(usernameBox.Text,"^%s*(.-)%s*$")
        if not name or #name<3 or #name>20
            or not string.match(name,"^[%w_]+$") then
            status("Enter an exact Roblox username.",false)
            return
        end
        if string.lower(name)==string.lower(me.Name) then
            status("Choose another player.",false)
            return
        end
        local now=os.clock()
        if now-lastSend<2 then status("Wait 2s between requests.",false);return end
        local remote=getRemote()
        if not remote then
            status("Unavailable: server KillBotRequest is not installed.",false)
            return
        end
        lastSend=now
        if remoteConnection then remoteConnection:Disconnect(); remoteConnection=nil end
        remoteConnection=remote.OnClientEvent:Connect(function(success,message)
            if not alive or not card or not card.Parent then return end
            status(tostring(message or (success and "Server confirmed" or "Server denied")),
                success==true)
        end)
        local ok,err=pcall(function() remote:FireServer(name) end)
        if ok then
            status("Request sent for @"..name.."; awaiting server confirmation.",false)
        else
            status("Request failed: "..tostring(err),false)
        end
    end)
    layoutCard()
    status("Kill Bot ready; server authorization required.",false)
    print("[VOID HUB V3 KILL BOT] Installed inside V3 Attack page")
end

local function stop()
    alive=false
    disconnect()
    if card and card.Parent then card:Destroy() end
    card=nil
end
env.__VOIDHUB_V3_KILLBOT_R1_STOP=stop

task.spawn(function()
    local lastLayout=0
    while alive do
        local ok,err=pcall(function()
            local gui,page=findGuiAndAttack()
            if gui and page and (activeGui~=gui or activePage~=page
                or not card or not card.Parent) then
                install(gui,page)
            elseif card and card.Parent and os.clock()-lastLayout>=2 then
                lastLayout=os.clock()
                layoutCard()
            end
        end)
        if not ok then warn("[VOID HUB V3 KILL BOT] UI attach error: "..tostring(err)) end
        task.wait(1.5)
    end
end)
