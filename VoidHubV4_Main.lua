-- VoidHub V4 / new native monochrome GUI + preserved gameplay modules.
-- Standalone V4 branch; V2/V3 remain untouched.
-- V4_ECLIPSE_MONO_R2_20261216: legacy R4 loader compatibility marker.
-- The actual UI is V4_FOUR_MAIN_TABS_R3_20261216; this comment prevents
-- stale executor loader copies from incorrectly rejecting this newer build.
-- The old hidden third-party chat admin is removed.
--═══════════════════════════════════════════════════════════════════
-- VoidHub V4 — WHITELIST GATE (Username version)
--═══════════════════════════════════════════════════════════════════

local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local LocalPlayer  = Players.LocalPlayer

-- V4 ACCESS HOTFIX R3: accept either exact username or exact display name.
-- Display names are not unique; for stronger identity checks use Roblox UserId.
local WHITELIST = {
    "kaximbojorge",
    "VoidDivineX",
}
local FORCE_DENY = false
local SKIP_LOAD = false

local function normalizeName(name)
    return string.lower((tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")))
end

local function isWhitelisted(player)
    if FORCE_DENY then return false end
    local username = normalizeName(player.Name)
    local displayName = normalizeName(player.DisplayName)
    for _, allowedName in ipairs(WHITELIST) do
        local allowed = normalizeName(allowedName)
        if allowed == username or allowed == displayName then
            print("[VOIDHUB V4 ACCESS R3] ACCEPT @"..tostring(player.Name)
                .." (display: "..tostring(player.DisplayName)..") matched "..allowed)
            return true
        end
    end
    warn("[VOIDHUB V4 ACCESS R3] DENIED username='"..tostring(player.Name)
        .."' display='"..tostring(player.DisplayName).."'")
    return false
end

local function makeCorner(inst, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = inst; return c
end

--═══════════════════════════════════════════════════════════════════
-- VOIDHUB V4 / ECLIPSE CINEMATIC INTRO R6 / PRIVATE ACCESS R6
-- Inspired by the original V3 "V 3 . 0" cinematic introduction.
-- UI only: Never allow the close/skip buttons to bypass the access gate.
local playerGui=LocalPlayer:WaitForChild("PlayerGui")
for _,oldName in ipairs({
    "VoidHub_LoadingGui","VoidHub_AccessDenied",
    "VoidHubV4Intro","VoidHubV4AccessDenied",
    "VoidHubV4Cinematic","VoidHubV4PrivateAccess"
}) do
    local old=playerGui:FindFirstChild(oldName)
    if old and old:IsA("ScreenGui") then old:Destroy() end
end
local function screen(name)
    local g=Instance.new("ScreenGui")
    g.Name=name
    g.ResetOnSpawn=false
    g.IgnoreGuiInset=true
    g.DisplayOrder=1300
    g.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    g.Parent=playerGui
    return g
end
local function visual(class,parent,name)
    local node=Instance.new(class)
    node.Name=name or class
    if node:IsA("GuiObject") then node.BorderSizePixel=0 end
    node.Parent=parent
    return node
end
local function label(parent,name,value,size,color,bold)
    local obj=visual("TextLabel",parent,name)
    obj.BackgroundTransparency=1
    obj.Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham
    obj.TextSize=size
    obj.Text=value
    obj.TextColor3=color or Color3.fromRGB(245,245,248)
    obj.TextXAlignment=Enum.TextXAlignment.Left
    obj.TextYAlignment=Enum.TextYAlignment.Center
    obj.TextWrapped=true
    return obj
end
local function round(node,radius)
    local c=Instance.new("UICorner")
    c.CornerRadius=UDim.new(0,radius or 10)
    c.Parent=node
end
local function edge(node,color,transparency)
    local s=Instance.new("UIStroke")
    s.Thickness=1
    s.Color=color or Color3.fromRGB(109,109,115)
    s.Transparency=transparency or 0.34
    s.Parent=node
    return s
end
local function action(parent,name,value)
    local b=visual("TextButton",parent,name)
    b.BackgroundColor3=Color3.fromRGB(42,42,46)
    b.TextColor3=Color3.fromRGB(245,245,248)
    b.Text=value
    b.TextSize=12
    b.Font=Enum.Font.GothamSemibold
    b.AutoButtonColor=true
    round(b,7)
    edge(b,Color3.fromRGB(109,109,115),0.55)
    return b
end
local function backdrop(gui)
    local full=visual("Frame",gui,"EclipseBackdrop")
    full.Size=UDim2.fromScale(1,1)
    full.BackgroundColor3=Color3.fromRGB(5,5,7)
    local g=Instance.new("UIGradient")
    g.Rotation=72
    g.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(6,6,8)),
        ColorSequenceKeypoint.new(0.55,Color3.fromRGB(22,22,26)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(5,5,7))
    })
    g.Parent=full
    pcall(function()
        TweenService:Create(g,
            TweenInfo.new(6.2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
            {Offset=Vector2.new(0.32,0)}):Play()
    end)
    return full
end
local function panel(parent,name,height,maxWidth)
    local p=visual("Frame",parent,name)
    p.AnchorPoint=Vector2.new(0.5,0.5)
    p.Position=UDim2.fromScale(0.5,0.5)
    p.Size=UDim2.new(0.91,0,0,height)
    p.BackgroundColor3=Color3.fromRGB(16,16,19)
    round(p,14)
    edge(p,Color3.fromRGB(188,188,198),0.2)
    local eclipse=Instance.new("UIGradient")
    eclipse.Rotation=22
    eclipse.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(31,31,36)),
        ColorSequenceKeypoint.new(0.45,Color3.fromRGB(14,14,17)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(25,25,29))
    })
    eclipse.Parent=p
    local appear=Instance.new("UIScale")
    appear.Scale=0.94
    appear.Parent=p
    pcall(function()
        TweenService:Create(appear,TweenInfo.new(0.43,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),
            {Scale=1}):Play()
    end)
    local limit=Instance.new("UISizeConstraint")
    limit.MinSize=Vector2.new(260,height)
    limit.MaxSize=Vector2.new(maxWidth or 560,height)
    limit.Parent=p
    local strip=visual("Frame",p,"EclipseTopLine")
    strip.Size=UDim2.new(1,-26,0,2)
    strip.Position=UDim2.fromOffset(13,0)
    strip.BackgroundColor3=Color3.fromRGB(225,225,231)
    round(strip,2)
    local scan=visual("Frame",p,"SilverScanLine")
    scan.Position=UDim2.fromOffset(14,10)
    scan.Size=UDim2.new(0,1,1,-20)
    scan.BackgroundColor3=Color3.fromRGB(246,246,250)
    scan.BackgroundTransparency=0.88
    pcall(function()
        TweenService:Create(scan,
            TweenInfo.new(4.0,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
            {Position=UDim2.new(1,-15,0,10)}):Play()
    end)
    return p
end

local isAllowed=isWhitelisted(LocalPlayer)
print("[VOIDHUB V4 INTRO R6] @"..tostring(LocalPlayer.Name)
    .." / "..tostring(LocalPlayer.DisplayName)
    .." | authorized="..tostring(isAllowed))

local intro=screen("VoidHubV4Cinematic")
local scene=backdrop(intro)
local shell=panel(scene,"NightfallIntro",305,610)
shell.BackgroundTransparency=0.12
local header=label(shell,"PrivateHeader","V O I D H U B     /     PRIVATE EDITION",10,
    Color3.fromRGB(168,168,174),true)
header.Position=UDim2.fromOffset(22,24)
header.Size=UDim2.new(1,-44,0,22)
local brand=label(shell,"Brand","VOIDHUB",39,Color3.fromRGB(249,249,252),true)
brand.Position=UDim2.fromOffset(20,54)
brand.Size=UDim2.new(1,-150,0,61)
brand.TextTransparency=1
local wordGlow=Instance.new("UIStroke")
wordGlow.Color=Color3.fromRGB(232,232,245)
wordGlow.Thickness=0.5
wordGlow.Transparency=0.77
wordGlow.Parent=brand
local version=label(shell,"Version","V 4 . 0",16,Color3.fromRGB(11,11,13),true)
version.BackgroundTransparency=0
version.BackgroundColor3=Color3.fromRGB(247,247,250)
version.TextXAlignment=Enum.TextXAlignment.Center
version.Position=UDim2.new(1,-135,0,68)
version.Size=UDim2.fromOffset(109,35)
round(version,8)
local strap=label(shell,"Strapline","N I G H T F A L L   /   M O N O C H R O M E",11,
    Color3.fromRGB(195,195,200),false)
strap.Position=UDim2.fromOffset(22,122)
strap.Size=UDim2.new(1,-44,0,25)
local rule=visual("Frame",shell,"SilverRule")
rule.Position=UDim2.fromOffset(22,162)
rule.Size=UDim2.new(1,-44,0,1)
rule.BackgroundColor3=Color3.fromRGB(86,86,94)
local stage=label(shell,"LoadingPhase","01   /   VERIFYING PRIVATE ACCESS",12,
    Color3.fromRGB(232,232,237),true)
stage.Position=UDim2.fromOffset(22,180)
stage.Size=UDim2.new(1,-44,0,24)
local progressText=label(shell,"ProgressLabel","STARTING UP",10,
    Color3.fromRGB(145,145,152),true)
progressText.Position=UDim2.fromOffset(22,210)
progressText.Size=UDim2.new(1,-44,0,19)
local track=visual("Frame",shell,"ProgressTrack")
track.Position=UDim2.fromOffset(22,243)
track.Size=UDim2.new(1,-44,0,4)
track.BackgroundColor3=Color3.fromRGB(55,55,61)
round(track,4)
local fill=visual("Frame",track,"Progress")
fill.Size=UDim2.fromScale(0,1)
fill.BackgroundColor3=Color3.fromRGB(251,251,253)
round(fill,4)
local skip=action(shell,"SkipIntro","SKIP")
skip.Position=UDim2.new(1,-95,1,-45)
skip.Size=UDim2.fromOffset(73,29)
local foot=label(shell,"Footer","VOIDHUB V4    •    PRIVATE ACCESS",9,
    Color3.fromRGB(145,145,151),false)
foot.Position=UDim2.fromOffset(22,264)
foot.Size=UDim2.new(1,-118,0,25)
local skipped=false
skip.Activated:Connect(function() skipped=true end)
local began=os.clock()
local duration=SKIP_LOAD and 0.3 or 2.1
TweenService:Create(fill,TweenInfo.new(duration,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),
    {Size=UDim2.fromScale(1,1)}):Play()
TweenService:Create(brand,TweenInfo.new(0.42,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),
    {TextTransparency=0}):Play()
while intro.Parent and not skipped and os.clock()-began<duration do
    local elapsed=os.clock()-began
    if elapsed>0.68 and elapsed<=1.35 then
        stage.Text="02   /   BUILDING INTERFACE"
        progressText.Text="PREPARING V4 CONTROLS"
    elseif elapsed>1.35 then
        stage.Text=isAllowed and "03   /   ACCESS VERIFIED"
            or "03   /   PRIVATE ACCESS REQUIRED"
        progressText.Text=isAllowed and "WELCOME TO VOIDHUB" or "CHECKING AUTHORIZATION"
    end
    task.wait(0.045)
end
if intro.Parent then intro:Destroy() end

-- V3-style PRIVATE ACCESS card. X and CLOSE dismiss only this card.
-- Access remains denied and the script MUST stop after showing it.
if not isAllowed then
    local denied=screen("VoidHubV4PrivateAccess")
    local bg=backdrop(denied)
    local card=panel(bg,"PrivateAccessPanel",325,565)
    local eyebrow=label(card,"PrivateAccessTitle","VOIDHUBV4   /   PRIVATE ACCESS",11,
        Color3.fromRGB(178,178,185),true)
    eyebrow.Position=UDim2.fromOffset(22,22)
    eyebrow.Size=UDim2.new(1,-80,0,26)
    local dismiss=action(card,"CloseAccessX","×")
    dismiss.Size=UDim2.fromOffset(32,31)
    dismiss.Position=UDim2.new(1,-52,0,17)
    dismiss.TextSize=21
    local badge=label(card,"DeniedBadge","ACCESS  /  DENIED",12,
        Color3.fromRGB(11,11,13),true)
    badge.BackgroundTransparency=0
    badge.BackgroundColor3=Color3.fromRGB(247,247,250)
    badge.TextXAlignment=Enum.TextXAlignment.Center
    badge.Position=UDim2.fromOffset(22,66)
    badge.Size=UDim2.fromOffset(155,30)
    round(badge,7)
    local headline=label(card,"Headline","ACCESS NOT GRANTED",23,
        Color3.fromRGB(248,248,251),true)
    headline.Position=UDim2.fromOffset(22,107)
    headline.Size=UDim2.new(1,-44,0,34)
    local explain=label(card,"Explanation",
        "This account is not authorized for VoidHub V4. Ask the script owner to whitelist your Roblox username.",
        12,Color3.fromRGB(190,190,197),false)
    explain.Position=UDim2.fromOffset(22,147)
    explain.Size=UDim2.new(1,-44,0,52)
    local identity=label(card,"Account",
        "@"..tostring(LocalPlayer.Name).."   /   "..tostring(LocalPlayer.DisplayName),
        13,Color3.fromRGB(238,238,242),true)
    identity.Position=UDim2.fromOffset(22,208)
    identity.Size=UDim2.new(1,-44,0,29)
    local close=action(card,"CloseAccess","CLOSE")
    close.Position=UDim2.new(0,22,1,-57)
    close.Size=UDim2.new(0.5,-28,0,35)
    local copy=action(card,"CopyUsername","COPY USERNAME")
    copy.Position=UDim2.new(0.5,6,1,-57)
    copy.Size=UDim2.new(0.5,-28,0,35)
    local function hide()
        if denied.Parent then denied:Destroy() end
    end
    dismiss.Activated:Connect(hide)
    close.Activated:Connect(hide)
    copy.Activated:Connect(function()
        local ok=false
        if type(setclipboard)=="function" then
            ok=pcall(setclipboard,LocalPlayer.Name)
        end
        copy.Text=ok and "COPIED" or "COPY UNAVAILABLE"
    end)
    return
end

--═══════════════════════════════════════════════════════════════════
-- ✅ WHITELISTED — VoidHub V4 CONTINUES BELOW
--═══════════════════════════════════════════════════════════════════
-- V4 SESSION R7: stop the previous V4 instance before a re-execute.
local v4SessionEnv=_G
pcall(function()
  if type(getgenv)=="function" and type(getgenv())=="table" then
    v4SessionEnv=getgenv()
  end
end)
if type(v4SessionEnv.__VOIDHUB_V4_UNLOAD)=="function" then
  pcall(v4SessionEnv.__VOIDHUB_V4_UNLOAD)
end
local v4SessionAlive=true
local originalFallenPartsDestroyHeight=workspace.FallenPartsDestroyHeight
print("[VOIDHUB V4] Whitelist passed for " .. LocalPlayer.Name .. " — loading hub...")
--═══════════════════════════════════════════════════════════════════
print("[VOIDHUB V4] Whitelist passed for " .. LocalPlayer.Name .. " (" .. LocalPlayer.UserId .. ") — loading hub...")
--═══════════════════════════════════════════════════════════════════
-- VoidHub V4 — Full Merge + Void/Bring + Force Field + Sync Autoclicker
--═══════════════════════════════════════════════════════════════════

local players = game:GetService("Players")
local coreGui = game:GetService("CoreGui")
local runService = game:GetService("RunService")
local userInputService = game:GetService("UserInputService")
local workspaceService = game:GetService("Workspace")
local virtualInputManager = game:GetService("VirtualInputManager")
local replicatedStorage = game:GetService("ReplicatedStorage")
local textChatService = game:GetService("TextChatService")
local starterGui = game:GetService("StarterGui")
local teleportService = game:GetService("TeleportService")
local localPlayer = players.LocalPlayer

-- Native V4 GUI replaces Rayfield entirely.
local ok2, result2 = pcall(function()
  local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v4/VoidHubV4_GUI.lua?rev=V4_LCTRL_BOTTOM_DRAG_UNLOAD_R7_20261216"
  local source=game:HttpGet(url)
  if type(source)~="string" or #source<9000 then error("V4 GUI source incomplete") end
  local init,err=loadstring(source)
  if type(init)~="function" then error("V4 GUI compile: "..tostring(err)) end
  return init()
end)
if not ok2 or type(result2)~="table" then
  warn("[VoidHub V4] Native GUI failed: "..tostring(result2))
  return
end

workspace.FallenPartsDestroyHeight = -50000

--═══════════════════════════════════════════════════════════════════
-- REMOTES (for Void / Bring / Shield)
--═══════════════════════════════════════════════════════════════════
local EventSystem = replicatedStorage:FindFirstChild("EventInviteSystem")
local EventTeleportEvent = EventSystem and EventSystem:FindFirstChild("EventTeleportEvent")
local CarryRequest = replicatedStorage:FindFirstChild("CarryRequest")
local StopCarry = replicatedStorage:FindFirstChild("StopCarry")

local EVENT_X = 53.5
local EVENT_Y = 4.0
local EVENT_Z = 118.2

--═══════════════════════════════════════════════════════════════════
-- CHAT
--═══════════════════════════════════════════════════════════════════
function sendToChat(p1)
  local ok, result = pcall(function()
    local rbxGeneral = textChatService:FindFirstChild("TextChannels")
      and textChatService.TextChannels:FindFirstChild("RBXGeneral")
    if rbxGeneral then rbxGeneral:SendAsync(p1)
    else
      local dc = replicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
      if dc then
        local sm = dc:FindFirstChild("SayMessageRequest")
        if sm then sm:FireServer(p1, "All") end
      end
    end
  end)
  if not ok then warn("Failed to send chat message:", result) end
end

starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
task.spawn(function()
  while v4SessionAlive do
    if not starterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) then
      starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
    end
    task.wait(0.1)
  end
end)

--═══════════════════════════════════════════════════════════════════
-- VoidHub V4 security: removed every unauthorized third-party chat-admin handler.

spamCarryEnabled = false
killAuraEnabled = false
stopCarryEnabled = false
spamCarryThread = nil
killAuraThread = nil
stopCarryThread = nil
carryName = "VoidHubCarry"
_G.CarrySpeed = 100
_G.AuraSpeed = 100

--═══════════════════════════════════════════════════════════════════
-- GLOBAL CONFIG FOR VOID / BRING / SHIELD
--═══════════════════════════════════════════════════════════════════
local CONFIG = {
  GlobalWhitelist = "",
  GlobalBlacklist = "",
  BringTargetName = "",
  InstaGymLength = 0,
  InstaGymHeight = 300,
  InstaGymDistance = 0,
  ShieldEnabled = false,
  ShieldSize = 15,
  ShieldPushDistance = 4,
  GymBanEnabled = false,
  GymBanTargetList = "",
}

--═══════════════════════════════════════════════════════════════════
-- GLOBAL LIST HELPERS
--═══════════════════════════════════════════════════════════════════
local function parseList(str)
  local t = {}
  if str == "" then return t end
  for w in str:gmatch("[^,%s]+") do table.insert(t, w:lower()) end
  return t
end

local function isTarget(n, targetList)
  if #targetList == 0 then return true end
  local ln = n:lower()
  for _, v in ipairs(targetList) do
    if ln:find(v, 1, true) then return true end
  end
  return false
end

local function isSafe(n, safeList)
  local ln = n:lower()
  for _, v in ipairs(safeList) do
    if ln:find(v, 1, true) then return true end
  end
  return false
end

local function isSafePlayer(plr)
  if not plr then return false end
  local whitelist = parseList(CONFIG.GlobalWhitelist)
  if #whitelist == 0 then return false end
  return isSafe(plr.Name, whitelist) or isSafe(plr.DisplayName, whitelist)
end

local function isGymBanned(plr)
  if not plr then return false end
  local gymBanList = parseList(CONFIG.GymBanTargetList)
  if #gymBanList == 0 then return true end -- void everyone if blank
  return isSafe(plr.Name, gymBanList) or isSafe(plr.DisplayName, gymBanList)
end

--═══════════════════════════════════════════════════════════════════
-- VOID / BRING LOGIC (sequential queue)
--═══════════════════════════════════════════════════════════════════
local VOID_STEP_DELAY  = 0.20
local BRING_STEP_DELAY = 0.11
local _queueRunning    = false

local function _startInstaReturn(savedCFrame, duration)
  local startTime = tick()
  local conn
  conn = runService.Heartbeat:Connect(function()
    if tick() - startTime > (duration or 0.8) then
      conn:Disconnect()
      return
    end
    local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    if hrp then
      pcall(function()
        hrp.CFrame = savedCFrame
        hrp.AssemblyLinearVelocity = Vector3.new(0, -1, 0)
      end)
    end
  end)
  return conn
end

local function performVoidOne(targetPlayer)
  if not targetPlayer or not targetPlayer.Character then return end
  local hrp0 = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
  if not hrp0 then return end
  local mySavedCFrame = hrp0.CFrame

  pcall(function()
    if CarryRequest then
      CarryRequest:FireServer(table.unpack({
        [1] = targetPlayer, [2] = CONFIG.InstaGymLength, [3] = CONFIG.InstaGymHeight,
        [4] = CONFIG.InstaGymDistance, [5] = 0, [6] = 0, [7] = 0,
      }))
    end
  end)
  task.wait(0.08)
  pcall(function() if EventTeleportEvent then EventTeleportEvent:FireServer() end end)
  task.wait(0.08)
  pcall(function() if StopCarry then StopCarry:FireServer() end end)

  local h = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
  if h then
    pcall(function()
      h.CFrame = mySavedCFrame
      h.AssemblyLinearVelocity = Vector3.new(0, -1, 0)
    end)
  end
  local conn = _startInstaReturn(mySavedCFrame, 0.15)

  local waited = 0
  while waited < 0.25 do
    task.wait(0.03)
    waited = waited + 0.03
    local char = targetPlayer and targetPlayer.Character
    local th = char and char:FindFirstChild("HumanoidRootPart")
    if not th then break end
    if th.Position.Y < -100 or (th.Position - mySavedCFrame.Position).Magnitude > 500 then break end
  end
  if conn then conn:Disconnect() end
end

local function performBringOne(targetPlayer, customDestPos)
  if not targetPlayer or not targetPlayer.Character then return end
  local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
  if not hrp then return end

  local destPos = customDestPos or hrp.Position
  local mySpot = hrp.CFrame
  local argX = EVENT_X - destPos.X
  local argY = EVENT_Y - destPos.Y
  local argZ = EVENT_Z - destPos.Z

  pcall(function()
    if CarryRequest then
      CarryRequest:FireServer(table.unpack({
        [1] = targetPlayer, [2] = argX, [3] = argY, [4] = argZ, [5] = 0, [6] = 0, [7] = 0,
      }))
    end
  end)
  task.wait(0.05)
  pcall(function() if EventTeleportEvent then EventTeleportEvent:FireServer() end end)
  task.wait(0.05)
  pcall(function() if StopCarry then StopCarry:FireServer() end end)

  local startTime = tick()
  local conn
  conn = runService.Heartbeat:Connect(function()
    if tick() - startTime > 0.18 then
      conn:Disconnect()
      return
    end
    local h = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    if h then
      pcall(function()
        h.CFrame = mySpot
        h.AssemblyLinearVelocity = Vector3.new(0, -1, 0)
      end)
    end
  end)
  task.wait(0.18)
end

local function runSequentialQueue(playersList, actionName)
  if _queueRunning then
    warn("[Queue] Already running — try again in a moment")
    return
  end
  if #playersList == 0 then
    print("[Queue] No targets matched")
    return
  end
  _queueRunning = true
  task.spawn(function()
    for i, plr in ipairs(playersList) do
      if plr and plr.Character and plr ~= localPlayer then
        if actionName == "void" then
          performVoidOne(plr)
          task.wait(VOID_STEP_DELAY)
        else
          performBringOne(plr)
          task.wait(BRING_STEP_DELAY)
        end
      end
    end
    _queueRunning = false
  end)
end

local function collectTargets()
  local raw = CONFIG.BringTargetName
  if raw == nil or raw == "" then
    local out = {}
    for _, p in ipairs(players:GetPlayers()) do
      if p ~= localPlayer and not isSafePlayer(p) then
        table.insert(out, p)
      end
    end
    return out
  end

  local fragments = {}
  for w in raw:gmatch("[^,%s]+") do
    if #w > 0 then table.insert(fragments, w:lower()) end
  end
  if #fragments == 0 then
    local out = {}
    for _, p in ipairs(players:GetPlayers()) do
      if p ~= localPlayer and not isSafePlayer(p) then
        table.insert(out, p)
      end
    end
    return out
  end

  local out, seen = {}, {}
  for _, p in ipairs(players:GetPlayers()) do
    if p ~= localPlayer and not isSafePlayer(p) and not seen[p] then
      local pn = p.Name:lower()
      local dn = p.DisplayName:lower()
      for _, frag in ipairs(fragments) do
        if pn:find(frag, 1, true) or dn:find(frag, 1, true) then
          table.insert(out, p)
          seen[p] = true
          break
        end
      end
    end
  end
  return out
end

local function handleVoidButton()
  local targets = collectTargets()
  print("[Void] Queued " .. #targets .. " target(s)")
  runSequentialQueue(targets, "void")
end

local function handleBringButton()
  local targets = collectTargets()
  print("[Bring] Queued " .. #targets .. " target(s)")
  runSequentialQueue(targets, "bring")
end

-- Gym Ban loop
local gymBanThread = nil
local function startGymBan()
  if gymBanThread then task.cancel(gymBanThread) end
  gymBanThread = task.spawn(function()
    while CONFIG.GymBanEnabled do
      local gymBanList = parseList(CONFIG.GymBanTargetList)
      local targets = {}
      for _, p in ipairs(players:GetPlayers()) do
        if p ~= localPlayer and isGymBanned(p) then
          table.insert(targets, p)
        end
      end
      if #targets > 0 then
        runSequentialQueue(targets, "void")
      end
      task.wait(1)
    end
    gymBanThread = nil
  end)
end

local function stopGymBan()
  CONFIG.GymBanEnabled = false
  if gymBanThread then
    pcall(function() task.cancel(gymBanThread) end)
    gymBanThread = nil
  end
end

--═══════════════════════════════════════════════════════════════════
-- FORCE FIELD SHIELD LOOP
--═══════════════════════════════════════════════════════════════════
local isPushing = false
runService.Heartbeat:Connect(function()
  if not CONFIG.ShieldEnabled or not localPlayer.Character then return end
  local hrp = localPlayer.Character:FindFirstChild("HumanoidRootPart")
  if not hrp then return end

  local box = hrp:FindFirstChild("RepelShieldBox")
  if not box then
    box = Instance.new("Part")
    box.Name = "RepelShieldBox"
    box.Shape = Enum.PartType.Ball
    box.Anchored = true
    box.CanCollide = false
    box.Material = Enum.Material.ForceField
    box.Color = Color3.fromRGB(173, 173, 173)
    box.Transparency = 0.7
    box.Parent = hrp
  end
  box.Size = Vector3.new(CONFIG.ShieldSize * 2, CONFIG.ShieldSize * 2, CONFIG.ShieldSize * 2)
  box.CFrame = hrp.CFrame

  if isPushing then return end

  for _, p in ipairs(players:GetPlayers()) do
    if p ~= localPlayer and p.Character then
      local tHRP = p.Character:FindFirstChild("HumanoidRootPart")
      local tHum = p.Character:FindFirstChildOfClass("Humanoid")
      if tHRP and tHum and tHum.Health > 0 then
        if not isSafePlayer(p) then
          local dist = (tHRP.Position - hrp.Position).Magnitude
          if dist <= CONFIG.ShieldSize then
            isPushing = true
            local myLook = hrp.CFrame.LookVector
            local pushPos = hrp.Position + (myLook * (CONFIG.ShieldSize + CONFIG.ShieldPushDistance))
            task.spawn(function()
              performBringOne(p, pushPos)
              isPushing = false
            end)
            break
          end
        end
      end
    end
  end
end)

--═══════════════════════════════════════════════════════════════════
-- VoidHub SHARED STATE + HELPERS
--═══════════════════════════════════════════════════════════════════
local v2t = {
  titleText = "VoidHub V4", titleColor = Color3.fromRGB(173, 173, 173),
  showTitle = true, rgbEnabled = false, rgbSpeed = 1,
  blackWhiteEnabled = false, blackWhiteSpeed = 2,
  showHP = true, hpColor = Color3.fromRGB(173, 173, 173),
  tpWalkEnabled = false, tpWalkSpeed = 1,
  followEnabled = false, followTarget = "", followDistance = 5,
  orbitEnabled = false, orbitTarget = "", orbitDistance = 5, orbitSpeed = 2,
  hitTPEnabled = false, hitTPPosition = Vector3.new(0, 10, 0), hitTPDelay = 1,
  antiGrabEnabled = false, antiGrabDelay = 0.2,
  noSlowEnabled = false, antiRagdollEnabled = false,
  hitboxAuraEnabled = false, hitboxSize = 10, hitboxDistance = 28,
  autoBlockEnabled = false, autoClickerEnabled = false,
  rushEnabled = false, rushTarget = "",
  autoKillTPEnabled = false, autoKillTarget = "", autoFarmPosition = "Front",
}

local function f1t(p1)
  if not p1 or p1 == "" then return nil end
  local lower = string.lower(p1)
  for _, value in ipairs(players:GetPlayers()) do
    if string.lower(value.Name) == lower or string.lower(value.DisplayName) == lower then return value end
  end
  return nil
end

local v3t = {}
local map = {}
local total = 0
local VoidHubHPInfo

local function f2t() if VoidHubHPInfo then VoidHubHPInfo:Destroy(); VoidHubHPInfo = nil end end
local function f3t(title, content, p2) result2:Notify({ Title = title, Content = content, Duration = p2 or 3 }) end
local f4t
local function getHumanoid(character)
  local instance = character or f4t()
  return instance and instance:FindFirstChildOfClass("Humanoid")
end
function f4t() return localPlayer.Character end
local function getHumanoidRootPart(character2)
  local instance2 = character2 or f4t()
  return instance2 and instance2:FindFirstChild("HumanoidRootPart")
end

local VoidHubCustomTitle, titleText
local function f5t() if VoidHubCustomTitle then VoidHubCustomTitle:Destroy(); VoidHubCustomTitle = nil; titleText = nil end end
local f6t
local function f7t(p3)
  local v4 = f1t(p3)
  if v4 and v4 ~= localPlayer then return v4.Character end
  return f6t(p3)
end
function f6t(p4)
  if not p4 or p4 == "" then return nil end
  local npCs = workspaceService:FindFirstChild("NPCs")
  if not npCs then return nil end
  local lower2 = string.lower(p4)
  for _, value2 in ipairs(npCs:GetChildren()) do
    if value2:IsA("Model") and string.lower(value2.Name) == lower2 then return value2 end
  end
  return nil
end

local function makeTextLabel()
  local instance3 = f4t()
  local head = instance3 and instance3:FindFirstChild("Head")
  if not v2t.showTitle or not head or v2t.titleText == "" then f5t(); return end
  if not VoidHubCustomTitle or VoidHubCustomTitle.Parent ~= head then
    f5t()
    VoidHubCustomTitle = Instance.new("BillboardGui")
    VoidHubCustomTitle.Name = "VoidHubCustomTitle"
    VoidHubCustomTitle.Size = UDim2.fromOffset(250, 48)
    VoidHubCustomTitle.StudsOffset = Vector3.new(0, 2.7, 0)
    VoidHubCustomTitle.AlwaysOnTop = true
    VoidHubCustomTitle.MaxDistance = 250
    VoidHubCustomTitle.Parent = head
    titleText = Instance.new("TextLabel")
    titleText.Name = "TitleText"
    titleText.Size = UDim2.fromScale(1, 1)
    titleText.BackgroundTransparency = 1
    titleText.Font = Enum.Font.GothamBold
    titleText.TextScaled = true
    titleText.TextStrokeTransparency = 0.25
    titleText.Parent = VoidHubCustomTitle
  end
  if titleText then
    titleText.Text = v2t.titleText
    titleText.TextColor3 = v2t.titleColor
  end
end

local function makeTextLabel2()
  local instance4 = f4t()
  local head2 = instance4 and instance4:FindFirstChild("Head")
  local humanoid = getHumanoid(instance4)
  if not v2t.showHP or not head2 or not humanoid then f2t(); return end
  if not VoidHubHPInfo or VoidHubHPInfo.Parent ~= head2 then
    f2t()
    VoidHubHPInfo = Instance.new("BillboardGui")
    VoidHubHPInfo.Name = "VoidHubHPInfo"
    VoidHubHPInfo.Size = UDim2.fromOffset(180, 30)
    VoidHubHPInfo.StudsOffset = Vector3.new(0, 2.05, 0)
    VoidHubHPInfo.AlwaysOnTop = true
    VoidHubHPInfo.MaxDistance = 200
    VoidHubHPInfo.Parent = head2
    local background = Instance.new("Frame")
    background.Name = "Background"
    background.Size = UDim2.new(1, 0, 0, 10)
    background.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
    background.BorderSizePixel = 0
    background.Parent = VoidHubHPInfo
    Instance.new("UICorner", background).CornerRadius = UDim.new(0, 4)
    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = v2t.hpColor
    fill.BorderSizePixel = 0
    fill.Parent = background
    Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)
    local hpText = Instance.new("TextLabel")
    hpText.Name = "HPText"
    hpText.Size = UDim2.new(1, 0, 0, 18)
    hpText.Position = UDim2.new(0, 0, 0, 11)
    hpText.BackgroundTransparency = 1
    hpText.Font = Enum.Font.GothamSemibold
    hpText.TextSize = 12
    hpText.TextStrokeTransparency = 0.5
    hpText.TextColor3 = Color3.new(1, 1, 1)
    hpText.Parent = VoidHubHPInfo
  end
  local background2 = VoidHubHPInfo:FindFirstChild("Background")
  local fill2 = background2 and background2:FindFirstChild("Fill")
  local hpText2 = VoidHubHPInfo:FindFirstChild("HPText")
  if fill2 then
    local clamped = 0
    if humanoid.MaxHealth > 0 then
      clamped = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
    end
    fill2.Size = UDim2.new(clamped, 0, 1, 0)
    fill2.BackgroundColor3 = v2t.hpColor
  end
  if hpText2 then
    hpText2.Text = string.format("%d / %d HP", math.floor(humanoid.Health + 0.5), math.floor(humanoid.MaxHealth + 0.5))
  end
end

--═══════════════════════════════════════════════════════════════════
-- WINDOW
--═══════════════════════════════════════════════════════════════════
local window = result2:CreateWindow({
  Name = "VoidHub V4 | Best B&G Highschool Script",
  Icon = 0,
  LoadingTitle = "Loading VoidHub Hub...",
  LoadingSubtitle = "by VoidHub!",
  ShowText = "VoidHub",
  Theme = "Default",
  ToggleUIKeybind = "LeftControl",
  ConfigurationSaving = { Enabled = true, FolderName = "VoidHubHub", FileName = "VoidHubConfig" },
  KeySystem = false,
})

-- V4 CORE DEFENSE R6: actual V3 Freeze V6 and Auto Decline M3.1
-- moved to V4-only code, not by opening/loading the V3 UI.
-- Server-authoritative gameplay may override client defenses.
local priorityPVPTab=window:CreateTab("PVP & Requests",nil)
local priorityDefenseTab=window:CreateTab("Combat & Defense","shield")
do -- V4 native defense module locals are scoped; avoids Luau 200-register startup limits.
local function loadV4NativeModule(file,minimum)
  local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v4/"..file
      .."?rev=V4_NATIVE_DEFENSE_APPROVED_ALL_R8_20261216"
  local ok,source=pcall(function() return game:HttpGet(url) end)
  if not ok or type(source)~="string" or #source<(minimum or 1000) then
    warn("[VOIDHUB V4 R6] Native module unavailable: "..file.." "..tostring(source))
    return nil
  end
  local compile,why=loadstring(source)
  if type(compile)~="function" then
    warn("[VOIDHUB V4 R6] Native module compile failed: "..file.." / "..tostring(why))
    return nil
  end
  local worked,api=pcall(compile)
  if not worked or type(api)~="table" then
    warn("[VOIDHUB V4 R6] Native module startup failed: "..file.." / "..tostring(api))
    return nil
  end
  return api
end
local v4Freeze=loadV4NativeModule("VoidHubV4_FreezeCore.lua",9000)
local v4Decline=loadV4NativeModule("VoidHubV4_AutoDeclineCore.lua",12000)
local v4Defense=loadV4NativeModule("VoidHubV4_SelfDefense.lua",4000)
do
  local tab=priorityPVPTab
  tab:CreateSection("V3 Freeze  /  Auto Decline+")
  tab:CreateInput({
    Name="Approved private testers (usernames, comma separated)",
    PlaceholderText="e.g. TesterOne, TesterTwo — approve consenting testers",
    CurrentValue="",
    RemoveTextAfterFocusLost=false,
    Callback=function(names)
      if not v4Freeze then
        f3t("V4 Freeze","Freeze module unavailable (F9).",3)
        return
      end
      local ok,message=v4Freeze.SetApprovedTesters(names)
      f3t("V4 Freeze",message,3)
    end
  })
  tab:CreateInput({
    Name="Freeze target (username or All)",
    PlaceholderText="Username or All (approved private testers)",
    CurrentValue="",
    RemoveTextAfterFocusLost=false,
    Callback=function(username)
      if v4Freeze then
        local ok,message=v4Freeze.SetTarget(username)
        f3t("V4 Freeze",message,3)
      else
        f3t("V4 Freeze","V4 Freeze module unavailable (F9).",3)
      end
    end
  })
  local freezeToggle
  freezeToggle=tab:CreateToggle({
    Name="Freeze V3 Port (Single / All Test)",
    CurrentValue=false,
    Callback=function(on)
      if not v4Freeze then
        f3t("V4 Freeze","Freeze module unavailable (F9).",3)
        if on then freezeToggle:Set(false) end
        return
      end
      if on then
        local ok,message=v4Freeze.Start()
        f3t("V3 Freeze",message,3)
        if not ok then freezeToggle:Set(false) end
      else
        v4Freeze.Stop()
        f3t("V3 Freeze","OFF",2)
      end
    end
  })
  tab:CreateToggle({
    Name="Auto Decline+  (V3 M3.1)",
    CurrentValue=false,
    Callback=function(on)
      if not v4Decline then
        f3t("V4 Auto Decline","V3 M3.1 module unavailable (F9).",3)
        return
      end
      v4Decline.SetEnabled(on)
      f3t("V4 Auto Decline",on and "Incoming carry defense ON" or "OFF",2)
    end
  })
  tab:CreateParagraph({
    Title="Native V4 controls  /  No V3 window",
    Content="No chat commands needed. Enter the usernames of people who agreed to your private test in Approved Testers, then enter All and enable Freeze. Only approved players are selected, with rate limits. Public servers are excluded. Auto Decline uses V3 M3.1."
  })
end
do
  local combatDefenseTab=priorityDefenseTab
  combatDefenseTab:CreateSection("TOP DEFENSE  /  HITS & RECOVERY")
  combatDefenseTab:CreateToggle({
    Name="Anti Farm (Self Recovery)",
    CurrentValue=false,
    Callback=function(on)
      if v4Defense then v4Defense.SetAntiFarm(on) end
      f3t("Anti Farm",on and "Confirmed-hit return monitoring ON" or "OFF",2)
    end
  })
  combatDefenseTab:CreateToggle({
    Name="God Mode (Hit Dodge)",
    CurrentValue=false,
    Callback=function(on)
      if v4Defense then v4Defense.SetGodMode(on) end
      f3t("God Mode",on and "Hit-triggered self dodge ON" or "OFF",2)
    end
  })
  combatDefenseTab:CreateParagraph({
    Title="Self-defense status",
    Content="Anti Farm and God Mode run inside V4. They respond to confirmed HP-loss events and use brief local recovery. These are V4 adaptations, not the original packed V3 implementations."
  })
  combatDefenseTab:CreateSection("ANTI GRAB  /  AUTO BLOCK  /  ANTI RAGDOLL")
  combatDefenseTab:CreateSection("Game-System Switches")

  local antiGrabEnabled = false
  local antiGrabDelay = 0.2
  local antiGrabCooldown = false

  local EventSystem = replicatedStorage:FindFirstChild("EventInviteSystem")
  local EventTeleportEvent = EventSystem and EventSystem:FindFirstChild("EventTeleportEvent")

  local function setupAntiGrab(character)
    local hum = character:WaitForChild("Humanoid", 10)
    local hrp = character:WaitForChild("HumanoidRootPart", 10)
    if not hum or not hrp then return end

    hum:GetPropertyChangedSignal("PlatformStand"):Connect(function()
      if not antiGrabEnabled or antiGrabCooldown then return end
      if not hum.PlatformStand then return end

      antiGrabCooldown = true
      local savedPos = hrp.Position
      local savedCFrame = hrp.CFrame

      pcall(function()
        if EventTeleportEvent then
          EventTeleportEvent:FireServer()
        end
      end)

      task.delay(antiGrabDelay, function()
        local currentHrp = localPlayer.Character
          and localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if currentHrp then
          pcall(function()
            currentHrp.CFrame = savedCFrame
            currentHrp.AssemblyLinearVelocity = Vector3.new(0, -1, 0)
            currentHrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
          end)
        end
        antiGrabCooldown = false
      end)
    end)
  end

  localPlayer.CharacterAdded:Connect(function(char) task.spawn(setupAntiGrab, char) end)
  if localPlayer.Character then task.spawn(setupAntiGrab, localPlayer.Character) end

  combatDefenseTab:CreateToggle({
    Name = "Anti Grab",
    CurrentValue = false,
    Callback = function(on)
      antiGrabEnabled = on
      result2:Notify({
        Title = "Anti Grab",
        Content = on and "Enabled (Event TP + Snap Back)" or "Disabled",
        Duration = 3,
      })
    end,
  })

  combatDefenseTab:CreateSlider({
    Name = "Anti Grab Delay",
    Range = { 0, 2 },
    Increment = 0.05,
    Suffix = " sec",
    CurrentValue = 0.2,
    Callback = function(v) antiGrabDelay = v end,
  })

  combatDefenseTab:CreateToggle({
    Name = "Auto Block",
    CurrentValue = false,
    Callback = function(value19)
      v2t.autoBlockEnabled = value19
      if value19 then
        task.spawn(function()
          -- V4 fix: stop on OFF and never spawn an infinite idle worker.
          while v2t.autoBlockEnabled do
            pcall(function()
              local package=replicatedStorage:FindFirstChild("Packages")
              local knit=package and package:FindFirstChild("Knit")
              local services=knit and knit:FindFirstChild("Services")
              local combat=services and services:FindFirstChild("CombatService")
              local rf=combat and combat:FindFirstChild("RF")
              local action=rf and rf:FindFirstChild("y")
              if action and action:IsA("RemoteFunction") then action:InvokeServer(true) end
            end)
            task.wait(1)
          end
        end)
      end
      f3t("Auto Block", value19 and "Enabled." or "Disabled.", 4)
    end,
  })

  combatDefenseTab:CreateToggle({
    Name = "No Slow",
    CurrentValue = false,
    Callback = function(value21) v2t.noSlowEnabled = value21; f3t("No Slow", value21 and "Enabled." or "Disabled.", 3) end,
  })

-- ═══════════════════════════════════════════════════════════════
  -- ANTI RAGDOLL
  -- ═══════════════════════════════════════════════════════════════
  combatDefenseTab:CreateSection("Anti Ragdoll")

  local antiRagdollEnabled = false
  local antiRagdollConnection = nil

  combatDefenseTab:CreateToggle({
      Name = "Anti Ragdoll",
      CurrentValue = false,
      Callback = function(state)
          antiRagdollEnabled = state
          
          if antiRagdollEnabled then
              if antiRagdollConnection then antiRagdollConnection:Disconnect() end
              
              antiRagdollConnection = runService.Heartbeat:Connect(function()
                  local char = localPlayer.Character
                  if not char then return end
                  
                  local hum = char:FindFirstChildOfClass("Humanoid")
                  if not hum then return end
                  
                  -- If we are ragdolled, force us out of it
                  if hum.PlatformStand or hum:GetState() == Enum.HumanoidStateType.Physics or hum:GetState() == Enum.HumanoidStateType.Ragdoll then
                      
                      -- 1. Disable platform stand
                      hum.PlatformStand = false
                      
                      -- 2. Force the Humanoid to get back up
                      if hum:GetState() ~= Enum.HumanoidStateType.GettingUp then
                          hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                      end
                  end
              end)
              
              f3t("Anti Ragdoll", "Enabled.", 3)
          else
              if antiRagdollConnection then
                  antiRagdollConnection:Disconnect()
                  antiRagdollConnection = nil
              end
              f3t("Anti Ragdoll", "Disabled.", 3)
          end
      end,
  })
end
end -- end native defense module scope

-- V4 R7 UNLOAD: toggle callbacks turn off active features first, then
-- remove this session's workers, module listeners and temporary settings.
local function unloadV4()
  if type(window.Unload)=="function" then window:Unload() end
end
if type(window.SetUnloadHandler)=="function" then
  window:SetUnloadHandler(function()
    if not v4SessionAlive then return end
    v4SessionAlive=false
    spamCarryEnabled=false
    killAuraEnabled=false
    stopCarryEnabled=false
    if CONFIG then
      CONFIG.ShieldEnabled=false
      CONFIG.GymBanEnabled=false
    end
    for _,flag in ipairs({
      "tpWalkEnabled","followEnabled","orbitEnabled","hitTPEnabled",
      "autoBlockEnabled","autoClickerEnabled","hitboxAuraEnabled",
      "rushEnabled","autoKillTPEnabled","rgbEnabled","blackWhiteEnabled"
    }) do
      if v2t then v2t[flag]=false end
    end
    local threads={spamCarryThread,killAuraThread,stopCarryThread}
    for _,worker in ipairs(threads) do
      if type(worker)=="thread" and coroutine.running()~=worker then
        pcall(task.cancel,worker)
      end
    end
    local function stopModule(flag)
      local fn=v4SessionEnv[flag]
      if type(fn)=="function" then pcall(fn) end
    end
    stopModule("__VOIDHUB_V4_FREEZE_STOP")
    stopModule("__VOIDHUB_V4_AUTO_DECLINE_STOP")
    stopModule("__VOIDHUB_V4_SELF_DEFENSE_STOP")
    stopModule("__VOIDHUB_V4_PERFORMANCE_STOP")
    pcall(function() workspace.FallenPartsDestroyHeight=originalFallenPartsDestroyHeight end)
    pcall(function()
      if type(f2t)=="function" then f2t() end
      if type(f5t)=="function" then f5t() end
    end)
    if v4SessionEnv.__VOIDHUB_V4_UNLOAD==unloadV4 then
      v4SessionEnv.__VOIDHUB_V4_UNLOAD=nil
    end
    print("[VOIDHUB V4 R7] Unload requested; V4-managed modules and GUI stopped.")
  end)
end
v4SessionEnv.__VOIDHUB_V4_UNLOAD=unloadV4

-- The original red Rayfield recoloring has been removed.

-- SCOPED TABS (To prevent "Out of local registers" error)
--═══════════════════════════════════════════════════════════════════

do -- Titles & HP Bar Tab
  local tab = window:CreateTab("Visuals & HP", "palette")
  tab:CreateSection("Custom Title")
  tab:CreateInput({
    Name = "Enter Custom Title",
    PlaceholderText = "Write your own title...",
    CurrentValue = v2t.titleText,
    RemoveTextAfterFocusLost = false,
    Callback = function(value3) v2t.titleText = value3; makeTextLabel() end,
  })
  tab:CreateColorPicker({
    Name = "Title Color",
    Color = v2t.titleColor,
    Callback = function(value4) v2t.titleColor = value4; makeTextLabel() end,
  })
  tab:CreateToggle({
    Name = "Show Custom Title",
    CurrentValue = true,
    Callback = function(value5) v2t.showTitle = value5; makeTextLabel() end,
  })
  tab:CreateSection("Health Bar")
  tab:CreateToggle({
    Name = "Show HP Information",
    CurrentValue = true,
    Callback = function(value6) v2t.showHP = value6; makeTextLabel2() end,
  })
  tab:CreateColorPicker({
    Name = "HP Bar Color",
    Color = v2t.hpColor,
    Callback = function(value7) v2t.hpColor = value7; makeTextLabel2() end,
  })
  tab:CreateSection("VoidHub Title Animation")
  tab:CreateSlider({
    Name = "VoidHub Change Speed",
    Range = { 1, 100 }, Increment = 1, Suffix = "x", CurrentValue = 1,
    Callback = function(value8) v2t.rgbSpeed = value8 end,
  })
  tab:CreateToggle({
    Name = "VoidHub Title Animation",
    CurrentValue = false,
    Callback = function(value9) v2t.rgbEnabled = value9 end,
  })
  tab:CreateSection("Black / White Title Animation")
  tab:CreateSlider({
    Name = "Black / White Change Speed",
    Range = { 1, 100 }, Increment = 1, Suffix = "x", CurrentValue = 2,
    Callback = function(value10) v2t.blackWhiteSpeed = value10 end,
  })
  tab:CreateToggle({
    Name = "Black / White Title Animation",
    CurrentValue = false,
    Callback = function(value11) v2t.blackWhiteEnabled = value11 end,
  })
end

do -- PVP & Carry Spam Tab
  local tab2 = priorityPVPTab
  tab2:CreateSection("Combat controls")
  toxicMessages = {
    "Pov: I was literally playing with one hand there | VoidHubV4", "You are actually so ez it is funny | VoidHubV4",
    "Oh my bad thought you was afk 🥀 | VoidHubV4", "Hold that L bro you are ez | VoidHubV4",
    "Im not even trying and ur still losing | VoidHubV4", "Pov: you use VoidHub scripts 👑",
  }
  toxicSpamActive = false
  toxicSpamThread = nil

  tab2:CreateToggle({
    Name = "Toxic Chat",
    CurrentValue = false,
    Flag = "ToxicSpamToggle",
    Callback = function(value2)
      toxicSpamActive = value2
      if toxicSpamActive then
        if toxicSpamThread then task.cancel(toxicSpamThread) end
        msgIndex = 1
        toxicSpamThread = task.spawn(function()
          while toxicSpamActive do
            sendToChat(toxicMessages[msgIndex])
            msgIndex = msgIndex % #toxicMessages + 1
            task.wait(5)
          end
        end)
        result2:Notify({ Title = "Auto Toxic", Content = "Started – spamming every 5 seconds", Duration = 2 })
      else
        if toxicSpamThread then task.cancel(toxicSpamThread); toxicSpamThread = nil end
        result2:Notify({ Title = "Auto Toxic", Content = "Stopped", Duration = 2 })
      end
    end,
  })

  -- Third-party URL loaders removed. Core controls preserved.

  tab2:CreateSection("Semi GodMode")
  local flag2 = false
  local v3b = 134769837801223
  local function makeAnimation()
    local character4 = players.LocalPlayer.Character
    if character4 then
      local humanoid3 = character4:FindFirstChild("Humanoid")
      if humanoid3 then
        local animation = Instance.new("Animation")
        animation.AnimationId = "rbxassetid://" .. v3b
        humanoid3:LoadAnimation(animation):Play()
      end
    end
  end

  local f6, v4
  local function f7()
    flag2 = not flag2
    if flag2 then
      f6()
      result2:Notify({ Title = "Emote Spam", Content = "Started! Playing emote every 3 seconds", Duration = 3 })
    else
      if v4 then task.cancel(v4); v4 = nil end
      result2:Notify({ Title = "Emote Spam", Content = "Stopped!", Duration = 3 })
    end
  end
  function f6()
    v4 = task.spawn(function()
      while flag2 do makeAnimation(); task.wait(3) end
    end)
  end

  tab2:CreateToggle({
    Name = "Emote Godmode ",
    CurrentValue = false,
    Flag = "EmoteToggle",
    Callback = function(value3) f7() end,
  })

  tab2:CreateParagraph({
    Title = "Information",
    Content = "It basically keeps moving your character at a constant rate, very useful when fighting",
  })

  tab2:CreateSection("Carrying Vulnerability")
  local carryNameInput = tab2:CreateInput({
    Name = "Carry Name",
    PlaceholderText = "Enter carry name...",
    RemoveTextAfterFocus = false,
    CurrentValue = carryName,
    Flag = "CarryNameInput",
    Callback = function(value4)
      carryName = value4
      result2:Notify({ Title = "Carry Name Updated", Content = "New carry name: " .. carryName, Duration = 2 })
    end,
  })

  tab2:CreateButton({
    Name = "Request Everyone Once",
    Callback = function()
      local requestPrompt = replicatedStorage:FindFirstChild("RequestPrompt")
      if not requestPrompt then
        result2:Notify({ Title = "Error", Content = "RequestPrompt not found!", Duration = 3 })
        return
      end
      local getPlayers = players:GetPlayers()
      local count = 0
      for _, value5 in ipairs(getPlayers) do
        if value5 ~= localPlayer then
          pcall(function()
            requestPrompt:FireServer(70932517024004, carryName, value5, 0, 0.75, -1.5, 0, 0, 0)
            count = count + 1
          end)
        end
      end
      result2:Notify({ Title = "Requests Sent", Content = "Sent to " .. count .. " players with name: " .. carryName, Duration = 3 })
    end,
  })

  tab2:CreateToggle({
    Name = "Spam Carry (Auto)",
    CurrentValue = false,
    Flag = "SpamCarryToggle",
    Callback = function(value6)
      spamCarryEnabled = value6
      local requestPrompt2 = replicatedStorage:FindFirstChild("RequestPrompt")
      if value6 then
        if not requestPrompt2 then
          result2:Notify({ Title = "Error", Content = "RequestPrompt not found!", Duration = 3 })
          return
        end
        if spamCarryThread then task.cancel(spamCarryThread) end
        function getCarryDelay()
          return 0.2 - 0.199 * ((_G.CarrySpeed or 100) / 100)
        end
        spamCarryThread = task.spawn(function()
          while spamCarryEnabled do
            local getPlayers2 = players:GetPlayers()
            local v6 = getCarryDelay()
            for _, _ in ipairs(getPlayers2) do
              if not spamCarryEnabled then break end
            end
            task.wait(v6)
          end
        end)
        result2:Notify({ Title = "Spam Carry", Content = "Activated with name: " .. carryName, Duration = 2 })
      else
        if spamCarryThread then task.cancel(spamCarryThread); spamCarryThread = nil end
        result2:Notify({ Title = "Spam Carry", Content = "Deactivated", Duration = 2 })
      end
    end,
  })

  tab2:CreateToggle({
    Name = "Spam Stop Carry ",
    CurrentValue = false,
    Flag = "StopCarryToggle",
    Callback = function(value7)
      stopCarryEnabled = value7
      local stopCarry = replicatedStorage:FindFirstChild("StopCarry")
      if value7 then
        if not stopCarry then
          result2:Notify({ Title = "Error", Content = "StopCarry not found!", Duration = 3 })
          return
        end
        if stopCarryThread then task.cancel(stopCarryThread) end
        stopCarryThread = task.spawn(function()
          while stopCarryEnabled do
            pcall(function() stopCarry:FireServer() end)
            task.wait(0.01)
          end
        end)
        result2:Notify({ Title = "Stop Carry", Content = "Activated", Duration = 2 })
      else
        if stopCarryThread then task.cancel(stopCarryThread); stopCarryThread = nil end
        result2:Notify({ Title = "Stop Carry", Content = "Deactivated", Duration = 2 })
      end
    end,
  })

-- ═══════════════════════════════════════════════════════════════
  -- ANNOUNCEMENT & DETENTION (VoidHub Hub)
  -- ═══════════════════════════════════════════════════════════════
  
  local AnnouncementRequest = replicatedStorage:FindFirstChild("AnnouncementRequest")
  local DetentionRequest = replicatedStorage:FindFirstChild("DetentionRequest")

  tab2:CreateSection("Announcement System")

  local announcementText = "Announce Here"

  tab2:CreateInput({
      Name = "Announcement Message",
      PlaceholderText = "Type your message here...",
      CurrentValue = announcementText,
      RemoveTextAfterFocusLost = false,
      Callback = function(text)
          announcementText = text
      end,
  })

  tab2:CreateButton({
      Name = "Send Announcement",
      Callback = function()
          if not AnnouncementRequest then
              return result2:Notify({ Title = "Error", Content = "Remote not found.", Duration = 3 })
          end
          if announcementText == "" then
              return result2:Notify({ Title = "Error", Content = "Message cannot be empty.", Duration = 3 })
          end
          
          pcall(function()
              AnnouncementRequest:FireServer(announcementText)
          end)
          
          result2:Notify({
              Title = "Sent",
              Content = "Announcement: " .. announcementText,
              Duration = 3,
          })
      end,
  })

  -- ═══════════════════════════════════════════════════════════════
  -- DETENTION LOOP
  -- ═══════════════════════════════════════════════════════════════
  local DetentionLooping = false

  tab2:CreateSection("Detention")

  tab2:CreateToggle({
      Name = "Loop Detention on Everyone",
      CurrentValue = false,
      Callback = function(state)
          DetentionLooping = state
          if DetentionLooping then
              task.spawn(function()
                  while DetentionLooping do
                      if DetentionRequest then
                          for _, p in ipairs(players:GetPlayers()) do
                              if p ~= localPlayer then
                                  pcall(function()
                                      DetentionRequest:FireServer(p, "Breaking Rules")
                                  end)
                              end
                          end
                      end
                      task.wait(0.1)
                  end
              end)
              result2:Notify({ Title = "Detention", Content = "Looping detention on everyone.", Duration = 3 })
          end
      end,
  })
end

do -- Combat & Defense Tab
  local combatDefenseTab = priorityDefenseTab

  combatDefenseTab:CreateSection("Void / Bring")

  combatDefenseTab:CreateInput({
    Name = "Void X Offset", PlaceholderText = "default 0", CurrentValue = "0",
    RemoveTextAfterFocusLost = false,
    Callback = function(txt) local v = tonumber(txt); if v then CONFIG.InstaGymLength = v end end,
  })
  combatDefenseTab:CreateInput({
    Name = "Void Y Offset", PlaceholderText = "default 300", CurrentValue = "300",
    RemoveTextAfterFocusLost = false,
    Callback = function(txt) local v = tonumber(txt); if v then CONFIG.InstaGymHeight = v end end,
  })
  combatDefenseTab:CreateInput({
    Name = "Void Z Offset", PlaceholderText = "default 0", CurrentValue = "0",
    RemoveTextAfterFocusLost = false,
    Callback = function(txt) local v = tonumber(txt); if v then CONFIG.InstaGymDistance = v end end,
  })

  combatDefenseTab:CreateButton({
    Name = "🌀 VOID 🌀",
    Callback = function() handleVoidButton() end,
  })

  combatDefenseTab:CreateButton({
    Name = " BRING ",
    Callback = function() handleBringButton() end,
  })

  combatDefenseTab:CreateSection("Force Field (Anti Hit V2)")

  combatDefenseTab:CreateToggle({
    Name = "Force Field Shield",
    CurrentValue = false,
    Callback = function(on)
      CONFIG.ShieldEnabled = on
      if not on then
        local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
          local box = hrp:FindFirstChild("RepelShieldBox")
          if box then box:Destroy() end
        end
      end
      f3t("Force Field", on and "Enabled" or "Disabled", 2)
    end,
  })

  combatDefenseTab:CreateSlider({
    Name = "Force Field Size",
    Range = {5, 50}, Increment = 1, Suffix = " studs", CurrentValue = 15,
    Callback = function(v) CONFIG.ShieldSize = v end,
  })

  combatDefenseTab:CreateSlider({
    Name = "Force Field Push Distance",
    Range = {1, 20}, Increment = 1, Suffix = " studs", CurrentValue = 4,
    Callback = function(v) CONFIG.ShieldPushDistance = v end,
  })

-- ═══════════════════════════════════════════════════════════════
  -- AUTO GRAB FARMER (Built-in PC Aura Logic - Fixed)
  -- ═══════════════════════════════════════════════════════════════
  combatDefenseTab:CreateSection("Auto Grab Farmer")

  local CONFIG_Farmer = {
      ClickCPS = 15, -- 🎯 Perfect speed (not too fast, not too slow)
      TeleportOffset = 3,
      WaitAfterGrab = 5,
      GymCenter = Vector3.new(65.89, 5.01, -11.90),
      GymX = 56, 
      GymZ = 103,
      ShiftX = 34 
  }

  local isFarming = false
  local isWaitingForEmpty = false
  local waitUntilTime = 0
  local farmThread = nil
  local hitboxThread = nil 
  local statusText = "Status: Idle"
  local lastGrabSpot = nil
  local recentlyHit = {}
  local farmerHitboxes = {}

  local farmerStatusLabel = combatDefenseTab:CreateParagraph({ Title = "Live Status", Content = statusText })

  -- Built-in Clicker
  local function farmerClick()
      local cam = workspaceService.CurrentCamera
      if not cam then return end
      local vp = cam.ViewportSize
      local x = math.floor(vp.X / 2)
      local y = math.floor(vp.Y / 2)
      pcall(function() virtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1) end)
      task.wait(0.01)
      pcall(function() virtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1) end)
  end

  -- Built-in Hitbox Logic
  local function expandFarmerHitbox(plr)
      if not plr or not plr.Character then return end
      local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
      if not hrp then return end
      if not farmerHitboxes[plr] then
          farmerHitboxes[plr] = {
              Size = hrp.Size, Transparency = hrp.Transparency,
              Material = hrp.Material, CanCollide = hrp.CanCollide,
              Color = hrp.Color, Shape = hrp.Shape,
          }
      end
      pcall(function()
          hrp.Size = Vector3.new(25, 25, 25)
          hrp.Transparency = 0.5
          hrp.Color = Color3.fromRGB(173, 173, 173)
          hrp.Material = Enum.Material.Neon
          hrp.CanCollide = false
          hrp.Shape = Enum.PartType.Ball
      end)
  end

  local function restoreFarmerHitbox(plr)
      if not plr or not plr.Character then return end
      local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
      local saved = farmerHitboxes[plr]
      if hrp and saved then
          pcall(function()
              hrp.Size = saved.Size
              hrp.Transparency = saved.Transparency
              hrp.Material = saved.Material
              hrp.CanCollide = saved.CanCollide
              hrp.Color = saved.Color
              hrp.Shape = saved.Shape
          end)
      end
      farmerHitboxes[plr] = nil
  end

  local function restoreAllFarmerHitboxes()
      for plr in pairs(farmerHitboxes) do
          restoreFarmerHitbox(plr)
      end
  end

  local function startFarm()
      if farmThread then task.cancel(farmThread) end
      if hitboxThread then task.cancel(hitboxThread) end
      
      isFarming = true
      isWaitingForEmpty = false
      waitUntilTime = 0
      statusText = "Status: Hunting..."
      recentlyHit = {}
      restoreAllFarmerHitboxes()

      -- 📦 Hitbox Loop
      hitboxThread = task.spawn(function()
          while isFarming do
              if not isWaitingForEmpty then
                  for _, plr in ipairs(players:GetPlayers()) do
                      if plr ~= localPlayer and plr.Character then
                          local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                          local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
                          if tHrp and tHum and tHum.Health > 0 then
                              local pos = tHrp.Position
                              local inBox = false
                              local boxCenterX = CONFIG_Farmer.GymCenter.X + CONFIG_Farmer.ShiftX
                              
                              if math.abs(pos.X - boxCenterX) <= (CONFIG_Farmer.GymX / 2) and
                                 math.abs(pos.Z - CONFIG_Farmer.GymCenter.Z) <= (CONFIG_Farmer.GymZ / 2) then
                                  inBox = true
                              end

                              if inBox then
                                  expandFarmerHitbox(plr)
                              else
                                  restoreFarmerHitbox(plr)
                              end
                          end
                      end
                  end
              end
              task.wait(0.1) 
          end
      end)

      -- 🏃 Teleport & Click Loop (Balanced Speed)
      farmThread = task.spawn(function()
          while isFarming do
              if not isWaitingForEmpty and tick() >= waitUntilTime then
                  local myChar = localPlayer.Character
                  local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                  
                  if myHrp then
                      local validTargets = {}
                      for _, plr in ipairs(players:GetPlayers()) do
                          if plr ~= localPlayer and plr.Character then
                              local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                              local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
                              
                              if tHrp and tHum and tHum.Health > 0 then
                                  local pos = tHrp.Position
                                  local inBox = false
                                  local boxCenterX = CONFIG_Farmer.GymCenter.X + CONFIG_Farmer.ShiftX
                                  
                                  if math.abs(pos.X - boxCenterX) <= (CONFIG_Farmer.GymX / 2) and
                                     math.abs(pos.Z - CONFIG_Farmer.GymCenter.Z) <= (CONFIG_Farmer.GymZ / 2) then
                                      inBox = true
                                  end

                                  if inBox and not recentlyHit[plr] then
                                      table.insert(validTargets, plr)
                                  end
                              end
                          end
                      end

                      if #validTargets > 0 then
                          local chosen = validTargets[math.random(1, #validTargets)]
                          local tHrp = chosen.Character:FindFirstChild("HumanoidRootPart")
                          
                          if tHrp then
                              statusText = "Status: Hitting " .. chosen.Name
                              
                              local dest = tHrp.Position - (tHrp.CFrame.LookVector * CONFIG_Farmer.TeleportOffset)
                              myHrp.CFrame = CFrame.lookAt(dest, tHrp.Position)
                              myHrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                              
                              lastGrabSpot = myHrp.CFrame
                              
                              -- ⏱️ Small pause to let the game register the teleport
                              task.wait(0.13) 
                              
                              farmerClick()
                              
                              recentlyHit[chosen] = true
                              task.delay(1, function()
                                  recentlyHit[chosen] = nil
                              end)
                          end
                      else
                          statusText = "Status: No targets in gym..."
                      end
                  end
              end
              task.wait(1 / CONFIG_Farmer.ClickCPS) 
          end
      end)
  end

  local function stopFarm()
      isFarming = false
      isWaitingForEmpty = false
      waitUntilTime = 0
      if farmThread then
          pcall(function() task.cancel(farmThread) end)
          farmThread = nil
      end
      if hitboxThread then
          pcall(function() task.cancel(hitboxThread) end)
          hitboxThread = nil
      end
      recentlyHit = {}
      
      -- 🧹 Guarantee hitboxes get restored even if we toggle off mid-loop
      task.wait(0.1) 
      restoreAllFarmerHitboxes() 
      
      statusText = "Status: Idle"
  end

  local grabConnection
  local function setupGrabListener()
      if grabConnection then grabConnection:Disconnect() end
      grabConnection = localPlayer:GetAttributeChangedSignal("GrabPower"):Connect(function()
          if not isFarming then return end
          local grabPower = localPlayer:GetAttribute("GrabPower") or 0
          
          if grabPower >= 100 and not isWaitingForEmpty then
              isWaitingForEmpty = true
              restoreAllFarmerHitboxes() 
              
              if lastGrabSpot then
                  local myChar = localPlayer.Character
                  local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                  if myHrp then
                      myHrp.CFrame = lastGrabSpot
                      myHrp.AssemblyLinearVelocity = Vector3.new(0, -1, 0)
                  end
              end
              statusText = "Status: Grab Full! Waiting..."
          end
          
          if grabPower <= 0 and isWaitingForEmpty then
              isWaitingForEmpty = false
              waitUntilTime = tick() + CONFIG_Farmer.WaitAfterGrab
              statusText = "Status: Finishing grab animation..."
          end
      end)
  end

  -- Backup Checker
  task.spawn(function()
      while v4SessionAlive do
          task.wait(0.2) 
          if isFarming then
              local grabPower = localPlayer:GetAttribute("GrabPower") or 0
              if grabPower >= 100 and not isWaitingForEmpty then
                  isWaitingForEmpty = true
                  restoreAllFarmerHitboxes()
                  if lastGrabSpot then
                      local myChar = localPlayer.Character
                      local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                      if myHrp then
                          myHrp.CFrame = lastGrabSpot
                          myHrp.AssemblyLinearVelocity = Vector3.new(0, -1, 0)
                      end
                  end
                  statusText = "Status: Grab Full! Waiting..."
              end
          end
      end
  end)

  combatDefenseTab:CreateToggle({
      Name = "Auto Farm Grab (Built-in Clicker)",
      CurrentValue = false,
      Callback = function(on)
          if on then
              local myChar = localPlayer.Character
              local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
              if myHrp then lastGrabSpot = myHrp.CFrame end
              
              startFarm()
              setupGrabListener()
              f3t("Auto Farm", "Started!", 3)
          else
              if grabConnection then grabConnection:Disconnect() end
              stopFarm()
              f3t("Auto Farm", "Stopped.", 3)
          end
      end,
  })

  task.spawn(function()
      while v4SessionAlive do
          task.wait(0.5)
          if farmerStatusLabel and farmerStatusLabel.Set then
              pcall(function() farmerStatusLabel:Set({ Title = "Live Status", Content = statusText }) end)
          end
      end
  end)

  combatDefenseTab:CreateSection("PC Aura (Auto-Clicker Synced)")

  local list4 = {}
  local v43 = {}
  local text10 = ""
  local v44 = true
  flag8 = false
  local clamped3 = 16
  local range = 15
  local hitboxSize = 25
  local hitboxVisibility = 1
  local v45 = true
  local map4 = {}
  local flag9 = false

  local v46 = {
    ["rbxassetid://78215114906302"] = true,
    ["rbxassetid://82990592496976"] = true,
    ["rbxassetid://118382180791352"] = true,
    ["rbxassetid://134836817604323"] = true,
    ["rbxassetid://140420997560896"] = true,
    ["rbxassetid://90109303183886"] = true,
    ["rbxassetid://72156524420062"] = true,
  }

  local function f26(p18)
    if p18 and p18.Animation and v46[p18.Animation.AnimationId] then
      pcall(function() p18:Stop() end)
    end
  end

  local v47
  local function f27()
    local v48 = v47
    v47 = nil
    if v48 then pcall(function() task.cancel(v48) end) end
  end

  local function f28(p19)
    if not p19 or not p19.Character then return false end
    local humanoid6 = p19.Character:FindFirstChildOfClass("Humanoid")
    return humanoid6 ~= nil and humanoid6.Health > 0
  end

  local function f29(player)
    if not player or not player.Character then return end
    local humanoidRootPart11 = player.Character:FindFirstChild("HumanoidRootPart")
    local v49 = map4[player]
    if humanoidRootPart11 and v49 then
      pcall(function()
        humanoidRootPart11.Size = v49.Size
        humanoidRootPart11.Transparency = v49.Transparency
        humanoidRootPart11.Material = v49.Material
        humanoidRootPart11.CanCollide = v49.CanCollide
        humanoidRootPart11.Color = v49.Color
        humanoidRootPart11.Shape = v49.Shape
      end)
    end
    map4[player] = nil
  end

  local v50
  local function f30()
    if v47 then return end
    v47 = task.spawn(function()
      while flag8 and v50 do
        task.wait(1 / math.max(1, clamped3))
      end
      v47 = nil
    end)
  end

  local connect, connect2
  local function f31()
    flag9 = false
    if connect then pcall(function() connect:Disconnect() end); connect = nil end
    if connect2 then pcall(function() connect2:Disconnect() end); connect2 = nil end
  end

  local function f32(key7)
    if not key7 or not key7.Character then return end
    local humanoidRootPart12 = key7.Character:FindFirstChild("HumanoidRootPart")
    if not humanoidRootPart12 then return end
    if not map4[key7] then
      map4[key7] = {
        Size = humanoidRootPart12.Size, Transparency = humanoidRootPart12.Transparency,
        Material = humanoidRootPart12.Material, CanCollide = humanoidRootPart12.CanCollide,
        Color = humanoidRootPart12.Color, Shape = humanoidRootPart12.Shape,
      }
    end
    pcall(function()
      humanoidRootPart12.Size = Vector3.new(hitboxSize, hitboxSize, hitboxSize)
      humanoidRootPart12.Transparency = hitboxVisibility
      humanoidRootPart12.Color = Color3.fromRGB(173, 173, 173)
      humanoidRootPart12.Material = Enum.Material.Neon
      humanoidRootPart12.CanCollide = false
      humanoidRootPart12.Shape = Enum.PartType.Ball
    end)
  end

  local function f33(character6)
    if not flag8 or not v45 or not character6 then return end
    local humanoid7 = character6:FindFirstChildOfClass("Humanoid") or character6:WaitForChild("Humanoid", 3)
    if not humanoid7 then return end
    local animator = humanoid7:FindFirstChildOfClass("Animator") or humanoid7:WaitForChild("Animator", 3)
    if not animator then return end
    for _, value48 in ipairs(animator:GetPlayingAnimationTracks()) do f26(value48) end
    if connect then pcall(function() connect:Disconnect() end) end
    connect = animator.AnimationPlayed:Connect(f26)
  end

  local function f34()
    if not v45 or flag9 then return end
    flag9 = true
    if localPlayer.Character then task.spawn(f33, localPlayer.Character) end
    if connect2 then pcall(function() connect2:Disconnect() end) end
    connect2 = localPlayer.CharacterAdded:Connect(function(character7)
      task.wait(0.4)
      if flag8 and v45 then f33(character7) end
    end)
  end

  local function f35()
    for key8 in pairs(map4) do f29(key8) end
    v50 = nil
  end

  f36 = function()
    flag8 = false
    f35()
    f31()
    f27()
  end

  local f37
  local function f38()
    local huge2 = math.huge
    local humanoidRootPart13 = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not humanoidRootPart13 then return nil, math.huge end
    local v51
    for _, value49 in ipairs(players:GetPlayers()) do
      if value49 ~= localPlayer and value49.Character and f28(value49) and not f37(value49) then
        local humanoidRootPart14 = value49.Character:FindFirstChild("HumanoidRootPart")
        if humanoidRootPart14 then
          local magnitude3 = (humanoidRootPart13.Position - humanoidRootPart14.Position).Magnitude
          if magnitude3 < huge2 then v51 = value49; huge2 = magnitude3 end
        end
      end
    end
    return v51, huge2
  end

  local renderStepped = runService.RenderStepped
  local f39

  local function makeTextLabel7(player2)
    f39(player2)
    if not v44 or player2 == localPlayer or not f37(player2) then return end
    local character8 = player2.Character
    local humanoidRootPart15 = character8 and character8:FindFirstChild("HumanoidRootPart")
    if not humanoidRootPart15 then return end
    local VoidHubWhitelistTag = Instance.new("BillboardGui")
    VoidHubWhitelistTag.Name = "VoidHubWhitelistTag"
    VoidHubWhitelistTag.Size = UDim2.fromOffset(120, 26)
    VoidHubWhitelistTag.StudsOffset = Vector3.new(0, 3.4, 0)
    VoidHubWhitelistTag.AlwaysOnTop = true
    VoidHubWhitelistTag.Adornee = humanoidRootPart15
    VoidHubWhitelistTag.Parent = humanoidRootPart15
    local textLabel8 = Instance.new("TextLabel")
    textLabel8.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
    textLabel8.BackgroundTransparency = 0.15
    textLabel8.BorderSizePixel = 0
    textLabel8.Size = UDim2.fromScale(1, 1)
    textLabel8.Font = Enum.Font.GothamBold
    textLabel8.Text = "WHITELISTED"
    textLabel8.TextColor3 = Color3.fromRGB(173, 173, 173)
    textLabel8.TextScaled = true
    textLabel8.Parent = VoidHubWhitelistTag
    Instance.new("UICorner", textLabel8).CornerRadius = UDim.new(0, 6)
    local uiStroke2 = Instance.new("UIStroke")
    uiStroke2.Color = Color3.fromRGB(173, 173, 173)
    uiStroke2.Thickness = 1.25
    uiStroke2.Parent = textLabel8
    v43[player2] = VoidHubWhitelistTag
  end

  renderStepped:Connect(function()
    if not flag8 then return end
    local v52, huge3 = f38()
    if not (localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart"))
      or not v52 or not f28(v52) or huge3 > range then
      if v50 then f35(); f31(); f27() end
      return
    end
    if v50 ~= v52 then f35(); v50 = v52 end
    f32(v52)
    if v45 then f34() else f31() end
    f30()
  end)

  local function getGsub(p20) return tostring(p20 or ""):lower():gsub("%s+", "") end

  f37 = function(p21)
    if not p21 then return false end
    local gsub = getGsub(p21.Name)
    local gsub2 = getGsub(p21.DisplayName)
    for _, value50 in ipairs(list4) do
      local gsub3 = getGsub(value50)
      if gsub3 ~= "" and (gsub == gsub3 or gsub2 == gsub3) then return true end
    end
    return false
  end

  f39 = function(key9)
    local instance7 = v43[key9]
    if instance7 then pcall(function() instance7:Destroy() end); v43[key9] = nil end
  end

  f40 = function()
    for _, value51 in ipairs(players:GetPlayers()) do makeTextLabel7(value51) end
  end

  autoClickerToggleRef = nil
  local autoClickerThread = nil
  local autoClickerInternalState = false

  local function doViewportClick()
    if not virtualInputManager then return end
    local cam = workspaceService.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local x = math.floor(vp.X / 2)
    local y = math.floor(vp.Y / 2)
    pcall(function()
      virtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
    end)
    task.wait(0.0001)
    pcall(function()
      virtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
    end)
  end

  local function startAutoClicker()
    if autoClickerThread then return end
    autoClickerInternalState = true
    autoClickerThread = task.spawn(function()
      while autoClickerInternalState do
        doViewportClick()
        task.wait(1 / math.max(1, clamped3))
      end
      autoClickerThread = nil
    end)
  end

  local function stopAutoClicker()
    autoClickerInternalState = false
    if autoClickerThread then
      pcall(function() task.cancel(autoClickerThread) end)
      autoClickerThread = nil
    end
  end

  local function setAutoClickerUISilently(on)
    if autoClickerToggleRef then
      pcall(function() autoClickerToggleRef:Set(on) end)
    end
    if on then startAutoClicker() else stopAutoClicker() end
  end

  pcAuraToggleRef = combatDefenseTab:CreateToggle({
    Name = "PC Aura: OFF / ON (auto enables AutoClicker)",
    CurrentValue = false,
    Callback = function(value52)
      if value52 then
        flag8 = true
        f3t("PC Aura", "Enabled. Auto-Clicker auto-enabled.", 4)
        setAutoClickerUISilently(true)
      else
        f36()
        f3t("PC Aura", "Disabled; hitboxes restored. Auto-Clicker auto-disabled.", 3)
        setAutoClickerUISilently(false)
      end
    end,
  })

  combatDefenseTab:CreateSlider({
    Name = "CPS (clicks per second)",
    Range = { 1, 20 }, Increment = 1, Suffix = " CPS", CurrentValue = clamped3,
    Callback = function(value53) clamped3 = math.clamp(value53, 1, 30) end,
  })

  combatDefenseTab:CreateSlider({
    Name = "Range",
    Range = { 5, 20 }, Increment = 1, Suffix = " studs", CurrentValue = range,
    Callback = function(value54) range = value54 end,
  })

  combatDefenseTab:CreateSlider({
    Name = "Hitbox Size",
    Range = { 2, 35 }, Increment = 1, Suffix = " studs", CurrentValue = hitboxSize,
    Callback = function(value55) hitboxSize = value55 end,
  })

  combatDefenseTab:CreateSlider({
    Name = "Hitbox Visibility",
    Range = { 0, 1 }, Increment = 0.1, Suffix = " transparency", CurrentValue = hitboxVisibility,
    Callback = function(value56) hitboxVisibility = value56 end,
  })

  combatDefenseTab:CreateToggle({
    Name = "No Hit Anims",
    CurrentValue = true,
    Callback = function(value57)
      v45 = value57
      if flag8 then
        if value57 then f34() else f31() end
      end
    end,
  })

  autoClickerToggleRef = combatDefenseTab:CreateToggle({
    Name = "AutoClicker",
    CurrentValue = false,
    Callback = function(value20)
      if value20 then
        startAutoClicker()
        if not flag8 and pcAuraToggleRef then
          pcall(function() pcAuraToggleRef:Set(true) end)
          flag8 = true
          f3t("PC Aura", "Auto-enabled by AutoClicker", 3)
        end
        f3t("AutoClicker", "Enabled", 3)
      else
        stopAutoClicker()
        if flag8 and pcAuraToggleRef then
          pcall(function() pcAuraToggleRef:Set(false) end)
          f36()
          f3t("PC Aura", "Auto-disabled by AutoClicker", 3)
        end
        f3t("AutoClicker", "Disabled", 3)
      end
    end,
  })

  combatDefenseTab:CreateParagraph({
    Title = "PC Aura Settings",
    Content = "PC Aura uses the CPS, Range, Hitbox Size, Visibility and No Hit Anims above. Auto-Clicker is auto-synced with PC Aura both ways.",
  })

  players.PlayerAdded:Connect(function(player3)
    player3.CharacterAdded:Connect(function()
      task.wait(0.5)
      makeTextLabel7(player3)
    end)
    task.defer(function() makeTextLabel7(player3) end)
  end)

  players.PlayerRemoving:Connect(function(player4)
    f39(player4)
    f29(player4)
    if v50 == player4 then f35(); f27() end
  end)

  for _, value61 in ipairs(players:GetPlayers()) do
    value61.CharacterAdded:Connect(function()
      task.wait(0.5)
      makeTextLabel7(value61)
    end)
  end

combatDefenseTab:CreateSection("Hitbox")

  local localPlayer3 = players.LocalPlayer
  local hitboxAura = false
  local hitboxAuraThread = nil
  local hitboxSaved = {} -- [player] = { Size, Transparency, Material, CanCollide, Color, Shape }
  local hitboxCPS = 16
  local hitboxAnimator = nil
  local hitboxAnimConn = nil
  local hitboxNoAnims = true

  -- Same animation IDs PC Aura strips
  local HITBOX_STRIP_ANIMS = {    ["rbxassetid://78215114906302"] = true,
    ["rbxassetid://82990592496976"] = true,
    ["rbxassetid://118382180791352"] = true,
    ["rbxassetid://134836817604323"] = true,
    ["rbxassetid://140420997560896"] = true,
    ["rbxassetid://90109303183886"] = true,
    ["rbxassetid://72156524420062"] = true,
  }

  local function hitboxRestore(plr)
    if not plr or not plr.Character then return end
    local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
    local saved = hitboxSaved[plr]
    if hrp and saved then
      pcall(function()
        hrp.Size         = saved.Size
        hrp.Transparency = saved.Transparency
        hrp.Material     = saved.Material
        hrp.CanCollide   = saved.CanCollide
        hrp.Color        = saved.Color
        hrp.Shape        = saved.Shape
      end)
    end
    hitboxSaved[plr] = nil
  end

  local function hitboxExpand(plr)
    if not plr or not plr.Character then return end
    local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if not hitboxSaved[plr] then
      hitboxSaved[plr] = {
        Size         = hrp.Size,
        Transparency = hrp.Transparency,
        Material     = hrp.Material,
        CanCollide   = hrp.CanCollide,
        Color        = hrp.Color,
        Shape        = hrp.Shape,
      }
    end
    pcall(function()
      hrp.Size         = Vector3.new(v2t.hitboxSize, v2t.hitboxSize, v2t.hitboxSize)
      hrp.Transparency = 0.5
      hrp.Color        = Color3.fromRGB(173, 173, 173)
      hrp.Material     = Enum.Material.Neon
      hrp.CanCollide   = false
      hrp.Shape        = Enum.PartType.Ball
    end)
  end

  local function stripHitboxAnim(track)
    if track and track.Animation and HITBOX_STRIP_ANIMS[track.Animation.AnimationId] then
      pcall(function() track:Stop() end)
    end
  end

  local function attachHitboxAnims(character)
    if hitboxAnimConn then pcall(function() hitboxAnimConn:Disconnect() end); hitboxAnimConn = nil end
    hitboxAnimator = nil
    if not hitboxNoAnims or not character then return end
    local hum = character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
    if not animator then return end
    hitboxAnimator = animator
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
      stripHitboxAnim(track)
    end
    hitboxAnimConn = animator.AnimationPlayed:Connect(stripHitboxAnim)
  end

  local function stopHitboxAura()
    hitboxAura = false
    if hitboxAuraThread then
      pcall(function() task.cancel(hitboxAuraThread) end)
      hitboxAuraThread = nil
    end
    for plr in pairs(hitboxSaved) do hitboxRestore(plr) end
    hitboxSaved = {}
    if hitboxAnimConn then pcall(function() hitboxAnimConn:Disconnect() end); hitboxAnimConn = nil end
    hitboxAnimator = nil
  end

  local function startHitboxAura()
    if hitboxAuraThread then return end
    hitboxAura = true

    attachHitboxAnims(localPlayer3.Character)

    hitboxAuraThread = task.spawn(function()
      while hitboxAura do
        local myChar = localPlayer3.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if myHrp and myHum and myHum.Health > 0 then

          -- find closest valid target within range
          local closest, closestDist = nil, math.huge
          for _, plr in ipairs(players:GetPlayers()) do
            if plr ~= localPlayer3 and plr.Character then
              local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
              local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
              if tHrp and tHum and tHum.Health > 0 and not isSafePlayer(plr) then
                local d = (myHrp.Position - tHrp.Position).Magnitude
                if d <= v2t.hitboxDistance and d < closestDist then
                  closest = plr
                  closestDist = d
                end
              end
            end
          end

          -- also check NPCs in workspace.NPCs
          local npCs = workspaceService:FindFirstChild("NPCs")
          if npCs then
            for _, npc in ipairs(npCs:GetChildren()) do
              if npc:IsA("Model") then
                local tHrp = npc:FindFirstChild("HumanoidRootPart")
                local tHum = npc:FindFirstChildOfClass("Humanoid")
                if tHrp and tHum and tHum.Health > 0 then
                  local d = (myHrp.Position - tHrp.Position).Magnitude
                  if d <= v2t.hitboxDistance and d < closestDist then
                    closest = npc
                    closestDist = d
                  end
                end
              end
            end
          end

          -- restore anyone no longer in range
          for plr in pairs(hitboxSaved) do
            if plr ~= closest then hitboxRestore(plr) end
          end

          -- expand closest
          if closest then hitboxExpand(closest) end
        end
        task.wait(1 / math.max(1, hitboxCPS))
      end
      hitboxAuraThread = nil
    end)
  end

  combatDefenseTab:CreateSlider({
    Name = "Hitbox Size",
    Range = { 2, 35 }, Increment = 1, Suffix = " studs", CurrentValue = v2t.hitboxSize,
    Callback = function(v) v2t.hitboxSize = v end,
  })
  combatDefenseTab:CreateSlider({
    Name = "Hitbox Range",
    Range = { 5, 100 }, Increment = 1, Suffix = " studs", CurrentValue = v2t.hitboxDistance,
    Callback = function(v) v2t.hitboxDistance = v end,
  })

  combatDefenseTab:CreateToggle({
    Name = "Hitbox ",
    CurrentValue = false,
    Callback = function(on)
      v2t.hitboxAuraEnabled = on
      if on then
        startHitboxAura()
        f3t("Hitbox Aura", "Enabled — expanding closest target's hitbox.", 3)
      else
        stopHitboxAura()
        f3t("Hitbox Aura", "Disabled — hitboxes restored.", 3)
      end
    end,
  })

  -- restore on character respawn
  localPlayer3.CharacterAdded:Connect(function()
    if hitboxAura then
      for plr in pairs(hitboxSaved) do hitboxRestore(plr) end
      hitboxSaved = {}
      hitboxAnimConn = nil
      task.wait(0.5)
      attachHitboxAnims(localPlayer3.Character)
    end
  end)

  -- restore on player leaving
  players.PlayerRemoving:Connect(function(plr)
    hitboxRestore(plr)
  end)


end

do -- Movement & Anti Hit Tab
  local tab2m = window:CreateTab("Movement", "move")
  tab2m:CreateSection("TP Walk")
  tab2m:CreateSlider({
    Name = "TP Walk Step", Range = { 0.1, 5 }, Increment = 0.1, Suffix = " studs/frame",
    CurrentValue = v2t.tpWalkSpeed, Callback = function(value23) v2t.tpWalkSpeed = value23 end,
  })
  tab2m:CreateToggle({
    Name = "TP Walk", CurrentValue = false,
    Callback = function(value24) v2t.tpWalkEnabled = value24; f3t("TP Walk", value24 and "Enabled." or "Disabled.") end,
  })

  tab2m:CreateSection("Follow")
  tab2m:CreateInput({
    Name = "Follow Target", PlaceholderText = "Player name or NPC in workspace.NPCs",
    CurrentValue = "", RemoveTextAfterFocusLost = false,
    Callback = function(value25) v2t.followTarget = value25 end,
  })
  tab2m:CreateSlider({
    Name = "Follow Distance", Range = { 2, 25 }, Increment = 1, Suffix = " studs",
    CurrentValue = v2t.followDistance, Callback = function(value26) v2t.followDistance = value26 end,
  })
  tab2m:CreateToggle({
    Name = "Follow", CurrentValue = false,
    Callback = function(value27)
      v2t.followEnabled = value27
      if value27 then v2t.orbitEnabled = false; f3t("Follow", "Following.") else f3t("Follow", "Stopped.") end
    end,
  })

  tab2m:CreateSection("VoidHub Orbitter")

  local orbiting = false
  local orbitSpeed = 500
  local orbitRadius = 3
  local orbitConnection = nil
  local currentTarget = nil
  local orbitHrp = nil

  local function findPlayerByPartial(input)
      if input == nil or input == "" then return nil end
      local lowerInput = string.lower(input)
      for _, p in pairs(players:GetPlayers()) do
          if p ~= localPlayer then
              local name = string.lower(p.Name)
              local display = string.lower(p.DisplayName)
              if string.find(name, lowerInput, 1, true) or string.find(display, lowerInput, 1, true) then
                  return p
              end
          end
      end
      return nil
  end

  local function getTargetRootPart(targetPlayer)
      if targetPlayer and targetPlayer.Character then
          return targetPlayer.Character:FindFirstChild("HumanoidRootPart")
      end
      return nil
  end

  local function updateTargetFromInput(inputText)
      local targetPlayer = findPlayerByPartial(inputText)
      if targetPlayer then
          local rootPart = getTargetRootPart(targetPlayer)
          if rootPart then
              currentTarget = rootPart
              return true
          end
      end
      currentTarget = nil
      return false
  end

  local function startOrbitLoop()
      if orbitConnection then orbitConnection:Disconnect() end
      orbitConnection = runService.RenderStepped:Connect(function()
          if not orbiting then return end
          if not orbitHrp or not orbitHrp.Parent then
              orbiting = false
              if orbitConnection then orbitConnection:Disconnect() end
              return
          end
          if not currentTarget or not currentTarget.Parent then
              orbiting = false
              if orbitConnection then orbitConnection:Disconnect() end
              return
          end
          local angle = tick() * orbitSpeed
          local offset = Vector3.new(math.cos(angle) * orbitRadius, 0, math.sin(angle) * orbitRadius)
          local orbitPos = currentTarget.Position + offset
          orbitHrp.CFrame = CFrame.lookAt(orbitPos, currentTarget.Position)
          
          local targetHumanoid = currentTarget.Parent:FindFirstChild("Humanoid")
          if targetHumanoid then
              workspaceService.CurrentCamera.CameraSubject = targetHumanoid
          end
      end)
  end

  local function stopOrbit()
      orbiting = false
      if orbitConnection then 
          orbitConnection:Disconnect() 
          orbitConnection = nil
      end
      local myChar = localPlayer.Character
      if myChar then
          workspaceService.CurrentCamera.CameraSubject = myChar:FindFirstChild("Humanoid")
      end
      f3t("Orbit", "Stopped", 3)
  end

  local targetInput = tab2m:CreateInput({
      Name = "Orbit Target",
      PlaceholderText = "Enter username or display name",
      CurrentValue = "",
      RemoveTextAfterFocusLost = false,
      Callback = function(txt)
          updateTargetFromInput(txt)
      end,
  })

  tab2m:CreateSlider({
      Name = "Orbit Distance (Radius)",
      Range = { 1, 12 },
      Increment = 1,
      Suffix = " studs",
      CurrentValue = orbitRadius,
      Callback = function(val)
          orbitRadius = val
      end,
  })

  tab2m:CreateToggle({
      Name = "VoidHub Orbitter",
      CurrentValue = false,
      Callback = function(state)
          orbiting = state
          if orbiting then
              local myChar = localPlayer.Character
              orbitHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
              
              if not currentTarget or not currentTarget.Parent then
                  if targetInput and targetInput.Text ~= "" then
                      updateTargetFromInput(targetInput.Text)
                  end
              end
              
              if currentTarget and currentTarget.Parent and orbitHrp then
                  startOrbitLoop()
                  f3t("Orbit", "Started", 3)
              else
                  orbiting = false
                  f3t("Orbit", "No valid target found.", 3)
              end
          else
              stopOrbit()
          end
      end,
  })

  localPlayer.CharacterAdded:Connect(function(char)
      orbitHrp = char:WaitForChild("HumanoidRootPart")
      if orbiting then
          startOrbitLoop()
      end
  end) 

  tab2m:CreateSection("Hit TP")
  tab2m:CreateInput({
    Name = "X Coordinate", PlaceholderText = "0", CurrentValue = "0", RemoveTextAfterFocusLost = false,
    Callback = function(value32)
      local v7 = tonumber(value32)
      if v7 then v2t.hitTPPosition = Vector3.new(v7, v2t.hitTPPosition.Y, v2t.hitTPPosition.Z) end
    end,
  })
  tab2m:CreateInput({
    Name = "Y Coordinate", PlaceholderText = "10", CurrentValue = "10", RemoveTextAfterFocusLost = false,
    Callback = function(value33)
      local v8 = tonumber(value33)
      if v8 then v2t.hitTPPosition = Vector3.new(v2t.hitTPPosition.X, v8, v2t.hitTPPosition.Z) end
    end,
  })
  tab2m:CreateInput({
    Name = "Z Coordinate", PlaceholderText = "0", CurrentValue = "0", RemoveTextAfterFocusLost = false,
    Callback = function(value34)
      local v9 = tonumber(value34)
      if v9 then v2t.hitTPPosition = Vector3.new(v2t.hitTPPosition.X, v2t.hitTPPosition.Y, v9) end
    end,
  })
  tab2m:CreateSlider({
    Name = "Anti Hit Delay", Range = { 0.1, 5 }, Increment = 0.1, Suffix = " sec",
    CurrentValue = v2t.hitTPDelay, Callback = function(value35) v2t.hitTPDelay = value35 end,
  })
  tab2m:CreateToggle({
    Name = "Anti Hit (Hit tp)", CurrentValue = false,
    Callback = function(value36)
      v2t.hitTPEnabled = value36
      f3t("Hit TP", value36 and "Enabled." or "Disabled.")
    end,
  })
  tab2m:CreateButton({
    Name = "Teleport to Coordinates Now",
    Callback = function()
      local humanoidRootPart5 = getHumanoidRootPart()
      if humanoidRootPart5 then
        humanoidRootPart5.CFrame = CFrame.new(v2t.hitTPPosition)
        f3t("Hit TP", "Teleported.")
      else f3t("Hit TP", "Character not ready.") end
    end,
  })
end

do -- Kill Farming Bot Tab
  local tab3 = window:CreateTab("Farming Tools", "bot")
  tab3:CreateSection("Rush (Player Target)")
  tab3:CreateInput({
    Name = "Player Target", PlaceholderText = "Player username or display name",
    CurrentValue = "", RemoveTextAfterFocusLost = false,
    Callback = function(value37) v2t.rushTarget = value37 end,
  })
  tab3:CreateToggle({
    Name = "Rush", CurrentValue = false,
    Callback = function(value38)
      v2t.rushEnabled = value38
      if value38 then
        v2t.autoKillTPEnabled = false; v2t.tpWalkEnabled = false
        v2t.followEnabled = false; v2t.orbitEnabled = false
      end
      f3t("Rush", value38 and "Rush started." or "Stopped.")
    end,
  })

  tab3:CreateSection("Auto Farm Position (Player Target)")
  tab3:CreateInput({
    Name = "Player Target", PlaceholderText = "Player username or display name",
    CurrentValue = "", RemoveTextAfterFocusLost = false,
    Callback = function(value39) v2t.autoKillTarget = value39 end,
  })
  tab3:CreateDropdown({
    Name = "Auto Farm Position", Options = { "Front", "Above" },
    CurrentOption = { "Front" }, MultipleOptions = false,
    Callback = function(value40)
      if typeof(value40) == "table" then v2t.autoFarmPosition = value40[1] or "Front"
      else v2t.autoFarmPosition = value40 end
    end,
  })
  tab3:CreateToggle({
    Name = "Kill Farm Bot", CurrentValue = false,
    Callback = function(value41)
      v2t.autoKillTPEnabled = value41
      if value41 then v2t.rushEnabled = false end
      f3t("Auto Farm", value41 and "Moving." or "Disabled.")
    end,
  })
end

--═══════════════════════════════════════════════════════════════════
-- VoidHub MAIN LOOP
--═══════════════════════════════════════════════════════════════════
local now = 0
local health
local cframe

v3t.main = runService.Heartbeat:Connect(function(delta)
  local v10 = f4t()
  local humanoid2 = getHumanoid(v10)
  local humanoidRootPart6 = getHumanoidRootPart(v10)

  if v2t.blackWhiteEnabled then
    local v11 = math.sin(os.clock() * v2t.blackWhiteSpeed * 2)
    local v12 = math.floor((v11 + 1) / 2 * 255 + 0.5) / 255
    v2t.titleColor = Color3.new(v12, v12, v12)
    if titleText then titleText.TextColor3 = v2t.titleColor end
  elseif v2t.rgbEnabled then
    local now2 = os.clock()
    local rgbSpeed = v2t.rgbSpeed
    local pulse=0.74+0.24*math.sin(now2*rgbSpeed)
    v2t.titleColor = Color3.new(pulse,pulse,pulse)
    if titleText then titleText.TextColor3 = v2t.titleColor end
  end

  local vector, v13, cframe2
  if humanoid2 then
    makeTextLabel2()
    if health == nil then
      health = humanoid2.Health
      if humanoidRootPart6 then cframe = humanoidRootPart6.CFrame end
    elseif humanoid2.Health < health then
      cframe2 = cframe or humanoidRootPart6 and humanoidRootPart6.CFrame
      if v2t.hitTPEnabled and humanoidRootPart6 and os.clock() - now >= 0.35 then
        now = os.clock()
        local v14 = cframe2 and -cframe2.LookVector * 12
        local vector2 = v14 or Vector3.new(0, 8, 0)
        if cframe2 then
          humanoidRootPart6.CFrame = cframe2 + vector2 + Vector3.new(0, 5, 0)
          task.delay(v2t.hitTPDelay, function()
            if localPlayer.Character == v10 then
              local humanoidRootPart7 = getHumanoidRootPart(v10)
              if humanoidRootPart7 and cframe2 then humanoidRootPart7.CFrame = cframe2 end
            end
          end)
        end
      end
    elseif humanoidRootPart6 then
      cframe = humanoidRootPart6.CFrame
    end
    health = humanoid2.Health
    if v2t.noSlowEnabled and humanoid2.WalkSpeed < 16 then humanoid2.WalkSpeed = 16 end
    if v2t.tpWalkEnabled and humanoidRootPart6 and humanoid2.MoveDirection.Magnitude > 0 then
      humanoidRootPart6.CFrame = humanoidRootPart6.CFrame + humanoid2.MoveDirection * v2t.tpWalkSpeed
    end
    if v2t.followEnabled and humanoidRootPart6 then
      local humanoidRootPart8 = getHumanoidRootPart((f7t(v2t.followTarget)))
      if humanoidRootPart8 then
        local v15 = humanoidRootPart8.Position - humanoidRootPart8.CFrame.LookVector * v2t.followDistance
        local vector3 = Vector3.new(v15.X, humanoidRootPart8.Position.Y, v15.Z)
        humanoidRootPart6.CFrame = CFrame.lookAt(
          humanoidRootPart6.Position:Lerp(vector3, math.clamp(delta * 5, 0, 1)),
          humanoidRootPart8.Position
        )
      end
    end
    if v2t.orbitEnabled and humanoidRootPart6 then
      local humanoidRootPart9 = getHumanoidRootPart((f7t(v2t.orbitTarget)))
      if humanoidRootPart9 then
        total = total + delta * v2t.orbitSpeed
        local new = Vector3.new
        local v16 = math.cos(total)
        local orbitDistance = v2t.orbitDistance
        local v17 = math.sin(total)
        local orbitDistance2 = v2t.orbitDistance
        local v18 = new(v16 * orbitDistance, 0, v17 * orbitDistance2)
        local position2 = humanoidRootPart9.Position
        humanoidRootPart6.CFrame = CFrame.lookAt(
          humanoidRootPart6.Position:Lerp(position2 + v18, math.clamp(delta * 5, 0, 1)),
          humanoidRootPart9.Position
        )
      end
    end
    if v2t.rushEnabled and humanoidRootPart6 and humanoid2 then
      local v19 = f1t(v2t.rushTarget)
      local character4 = v19 and v19.Character
      local v20 = v19 and v19 ~= localPlayer and getHumanoidRootPart(character4) or nil
      local humanoid3 = getHumanoid(character4)
      if v20 and humanoid3 and humanoid3.Health > 0 then
        local lookVector = v20.CFrame.LookVector
        local vector4 = Vector3.new(lookVector.X, 0, lookVector.Z)
        if vector4.Magnitude < 0.001 then vector = Vector3.new(0, 0, -1)
        else vector = vector4.Unit end
        local v21 = v20.Position - vector * 4
        local vector5 = Vector3.new(v21.X, v20.Position.Y, v21.Z)
        if (vector5 - humanoidRootPart6.Position).Magnitude > 0.6 then
          local clamped2 = math.clamp(delta * 4, 0, 1)
          local lerp = humanoidRootPart6.Position:Lerp(vector5, clamped2)
          humanoid2:Move(Vector3.zero, false)
          humanoidRootPart6.CFrame = CFrame.lookAt(lerp, v20.Position)
        else
          humanoid2:Move(Vector3.zero, false)
          humanoidRootPart6.CFrame = CFrame.lookAt(humanoidRootPart6.Position, v20.Position)
        end
      end
    end
    if v2t.autoKillTPEnabled and humanoidRootPart6 then
      local v22 = f1t(v2t.autoKillTarget)
      local character5 = v22 and v22.Character
      local v23 = v22 ~= localPlayer and getHumanoidRootPart(character5) or nil
      local humanoid4 = getHumanoid(character5)
      if v23 and humanoid4 and humanoid4.Health > 0 then
        if v2t.autoFarmPosition == "Above" then v13 = v23.Position + Vector3.new(0, 3, 0)
        else v13 = v23.Position - v23.CFrame.LookVector * 4 end
        humanoidRootPart6.CFrame = CFrame.lookAt(v13, v23.Position)
      end
    end
  end

  if v2t.hitboxAuraEnabled and humanoidRootPart6 then
    local npCs2 = workspaceService:FindFirstChild("NPCs")
    local hitboxDistance = v2t.hitboxDistance
    local v24
    if npCs2 then
      for _, value42 in ipairs(npCs2:GetChildren()) do
        if value42:IsA("Model") then
          local humanoidRootPart10 = value42:FindFirstChild("HumanoidRootPart")
          local humanoid5 = value42:FindFirstChildOfClass("Humanoid")
          if humanoidRootPart10 and humanoid5 and humanoid5.Health > 0 then
            local magnitude2 = (humanoidRootPart6.Position - humanoidRootPart10.Position).Magnitude
            if magnitude2 <= hitboxDistance then hitboxDistance = magnitude2; v24 = humanoidRootPart10 end
          end
        end
      end
    end
    if v24 then
      if not map[v24] then
        map[v24] = {
          Size = v24.Size, Transparency = v24.Transparency, Color = v24.Color,
          Material = v24.Material, CanCollide = v24.CanCollide,
        }
      end
      v24.Size = Vector3.new(v2t.hitboxSize, v2t.hitboxSize, v2t.hitboxSize)
      v24.Transparency = 0.5
      v24.Color = Color3.fromRGB(173, 173, 173)
      v24.Material = Enum.Material.Neon
      v24.CanCollide = false
    else
      for key4, value43 in pairs(map) do
        if key4 and key4.Parent then
          key4.Size = value43.Size; key4.Transparency = value43.Transparency
          key4.Color = value43.Color; key4.Material = value43.Material
          key4.CanCollide = value43.CanCollide
        end
        map[key4] = nil
      end
    end
  end
end)

localPlayer.CharacterAdded:Connect(function()
  health = nil
  cframe = nil
  task.wait(1)
  makeTextLabel()
  makeTextLabel2()
end)
localPlayer.CharacterRemoving:Connect(function()
  f5t()
  f2t()
end)
makeTextLabel()
makeTextLabel2()

-- V4: retired obsolete V3 Defense Engine page. V4 now uses its own modules.

do -- Animation Changer & Hitback Tab
  local function makeTextButton2()
    local localPlayer5 = players.LocalPlayer
    local playerGui = localPlayer5:WaitForChild("PlayerGui")

    local list5 = {
      {"Astronaut", "891621366", "891633237", "891636393", "891636393", "891627522", "891617961", "891609353", "891639666", "891663592"},
      {"Bubbly", "910004836", "910009958", "910034870", "910025107", "910016857", "910001910", "909997997", "910028158", "910030921"},
      {"Cartoony", "742637151", "742638445", "742640026", "742638842", "742637942", "742637544", "742636889", "742639220", "742639812"},
      {"Elder", "845398858", "845400520", "845403856", "845386501", "845403127", "845397899", "845392038", "845396048", "845401742"},
      {"Knight", "657557095", "657568135", "657552124", "657564596", "658409194", "657595757", "658360781", "657600338", "657560551"},
      {"Levitation", "616006778", "616008087", "616013216", "616010382", "616008936", "616005863", "616003713", "616011509", "616012453"},
      {"Mage", "707853694", "707855907", "707897309", "707861613", "707894699", "707742142", "707826056", "707829716", "707876443"},
      {"Ninja", "656117400", "656118341", "656121766", "656118852", "656117878", "656115606", "656114359", "656119721", "656121397"},
      {"Pirate", "750782230", "750782770", "750785693", "750783738", "750781874", "750780242", "750779899", "750784579", "750785176"},
      {"Robot", "616088211", "616089559", "616095330", "616091570", "616090535", "616087089", "616086039", "616092998", "616094091"},
      {"Rthro", "2510197830", "2510197257", "2510202577", "2510198475", "2510201162", "2510195892", "2510192778", "2510199791", "2510196951"},
      {"Stylish", "616139451", "616138447", "616146177", "616140816", "616136790", "616134815", "616133594", "616143378", "616144772"},
      {"Superhero", "616115533", "616113536", "616122287", "616117076", "616111295", "616108001", "616104706", "616119360", "616120861"},
      {"Toy", "782847020", "782845736", "782843345", "782842708", "782841498", "782846423", "782843869", "782844582", "782845186"},
      {"Vampire", "1083455352", "1083450166", "1083473930", "1083462077", "1083445855", "1083443587", "1083439238", "1083464683", "1083467779"},
      {"Werewolf", "1083218792", "1083214717", "1083178339", "1083216690", "1083195517", "1083189019", "1083182000", "1083222527", "1083225406"},
      {"Zombie", "616161997", "616160636", "616168032", "616163682", "616158929", "616157476", "616156119", "616165109", "616166655"},
    }

    local animationHub = playerGui:FindFirstChild("AnimationHub")
    if animationHub then animationHub:Destroy() end

    local animationHub2 = Instance.new("ScreenGui")
    animationHub2.Name = "AnimationHub"
    animationHub2.ResetOnSpawn = false
    animationHub2.DisplayOrder = 20
    animationHub2.Parent = playerGui

    local frame7 = Instance.new("Frame")
    frame7.Size = UDim2.fromOffset(290, 390)
    frame7.Position = UDim2.new(0.5, -145, 0.5, -195)
    frame7.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
    frame7.BorderSizePixel = 0
    frame7.Parent = animationHub2
    Instance.new("UICorner", frame7).CornerRadius = UDim.new(0, 10)
    local stroke7 = Instance.new("UIStroke", frame7)
    stroke7.Color = Color3.fromRGB(173, 173, 173)

    local frame8 = Instance.new("Frame")
    frame8.Size = UDim2.new(1, 0, 0, 42)
    frame8.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
    frame8.BorderSizePixel = 0
    frame8.Active = true
    frame8.Parent = frame7
    Instance.new("UICorner", frame8).CornerRadius = UDim.new(0, 10)

    local textLabel9 = Instance.new("TextLabel")
    textLabel9.Size = UDim2.new(1, -48, 1, 0)
    textLabel9.Position = UDim2.fromOffset(12, 0)
    textLabel9.BackgroundTransparency = 1
    textLabel9.Text = "ANIMATION CHANGER"
    textLabel9.TextColor3 = Color3.fromRGB(239, 239, 239)
    textLabel9.Font = Enum.Font.GothamBold
    textLabel9.TextSize = 14
    textLabel9.TextXAlignment = Enum.TextXAlignment.Left
    textLabel9.Parent = frame8

    local textButton3 = Instance.new("TextButton")
    textButton3.Size = UDim2.fromOffset(30, 28)
    textButton3.Position = UDim2.new(1, -36, 0, 7)
    textButton3.BackgroundColor3 = Color3.fromRGB(75, 75, 75)
    textButton3.Text = "X"
    textButton3.TextColor3 = Color3.new(1, 1, 1)
    textButton3.Font = Enum.Font.GothamBold
    textButton3.TextSize = 14
    textButton3.Parent = frame8
    Instance.new("UICorner", textButton3).CornerRadius = UDim.new(0, 6)
    textButton3.Activated:Connect(function() animationHub2:Destroy() end)

    local textBox2 = Instance.new("TextBox")
    textBox2.Position = UDim2.fromOffset(10, 52)
    textBox2.Size = UDim2.new(1, -20, 0, 34)
    textBox2.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
    textBox2.BorderSizePixel = 0
    textBox2.PlaceholderText = "Search animation packs..."
    textBox2.PlaceholderColor3 = Color3.fromRGB(239, 239, 239)
    textBox2.Text = ""
    textBox2.TextColor3 = Color3.new(1, 1, 1)
    textBox2.Font = Enum.Font.Gotham
    textBox2.TextSize = 12
    textBox2.ClearTextOnFocus = false
    textBox2.Parent = frame7
    Instance.new("UICorner", textBox2).CornerRadius = UDim.new(0, 7)

    local scrollingFrame7 = Instance.new("ScrollingFrame")
    scrollingFrame7.Position = UDim2.fromOffset(10, 96)
    scrollingFrame7.Size = UDim2.new(1, -20, 1, -132)
    scrollingFrame7.BackgroundTransparency = 1
    scrollingFrame7.BorderSizePixel = 0
    scrollingFrame7.ScrollBarThickness = 3
    scrollingFrame7.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollingFrame7.CanvasSize = UDim2.new()
    scrollingFrame7.Parent = frame7

    local uiListLayout = Instance.new("UIListLayout")
    uiListLayout.Padding = UDim.new(0, 6)
    uiListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    uiListLayout.Parent = scrollingFrame7

    local textLabel10 = Instance.new("TextLabel")
    textLabel10.Position = UDim2.new(0, 10, 1, -29)
    textLabel10.Size = UDim2.new(1, -20, 0, 19)
    textLabel10.BackgroundTransparency = 1
    textLabel10.Text = #list5 .. " animation packs"
    textLabel10.TextColor3 = Color3.fromRGB(239, 239, 239)
    textLabel10.Font = Enum.Font.Gotham
    textLabel10.TextSize = 11
    textLabel10.TextXAlignment = Enum.TextXAlignment.Left
    textLabel10.Parent = frame7

    local function getFindFirstChild(animate, list6)
      local findFirstChild2 = animate
      for _, value62 in ipairs(list6) do
        findFirstChild2 = findFirstChild2:FindFirstChild(value62)
        if not findFirstChild2 then return nil end
      end
      if findFirstChild2:IsA("Animation") then return findFirstChild2 end
      return nil
    end

    local map5 = {
      [4] = { "walk", "WalkAnim" }, [5] = { "run", "RunAnim" },
      [6] = { "jump", "JumpAnim" }, [7] = { "fall", "FallAnim" },
      [8] = { "climb", "ClimbAnim" }, [9] = { "swim", "Swim" },
      [10] = { "swimidle", "SwimIdle" },
    }

    local function f41(text11)
      local character9 = localPlayer5.Character
      if not character9 then textLabel10.Text = "Character not loaded"; return end
      local humanoid8 = character9:FindFirstChildOfClass("Humanoid")
      local v53 = not humanoid8
      local animate2 = character9:FindFirstChild("Animate")
      if v53 or not animate2 then textLabel10.Text = "Animate script not found"; return end
      if humanoid8.RigType ~= Enum.HumanoidRigType.R15 then textLabel10.Text = "R15 avatar required"; return end
      local animator2 = humanoid8:FindFirstChildOfClass("Animator")
      if animator2 then
        for _, value63 in ipairs(animator2:GetPlayingAnimationTracks()) do value63:Stop(0) end
      end
      local count = 0
      local idle = animate2:FindFirstChild("idle")
      if idle then
        local animation1 = idle:FindFirstChild("Animation1")
        local animation2 = idle:FindFirstChild("Animation2")
        if animation1 and animation1:IsA("Animation") then
          animation1.AnimationId = "rbxassetid://" .. text11[2]; count = count + 1
        end
        if animation2 and animation2:IsA("Animation") then
          animation2.AnimationId = "rbxassetid://" .. text11[3]; count = count + 1
        end
      end
      for key10, value64 in pairs(map5) do
        local findFirstChild3 = getFindFirstChild(animate2, value64)
        if findFirstChild3 then
          findFirstChild3.AnimationId = "rbxassetid://" .. text11[key10]
          count = count + 1
        end
      end
      local enabled = animate2.Enabled
      animate2.Enabled = false
      task.wait(0.15)
      if animate2.Parent then animate2.Enabled = enabled end
      textLabel10.Text = text11[1] .. " applied (" .. count .. " slots)"
    end

    local v54 = {}
    for index, value65 in ipairs(list5) do
      local frame9 = Instance.new("Frame")
      frame9.Name = value65[1]
      frame9.Size = UDim2.new(1, -4, 0, 52)
      frame9.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
      frame9.BorderSizePixel = 0
      frame9.LayoutOrder = index
      frame9.Parent = scrollingFrame7
      Instance.new("UICorner", frame9).CornerRadius = UDim.new(0, 7)

      local textLabel11 = Instance.new("TextLabel")
      textLabel11.Position = UDim2.fromOffset(10, 0)
      textLabel11.Size = UDim2.new(1, -88, 1, 0)
      textLabel11.BackgroundTransparency = 1
      textLabel11.Text = value65[1]
      textLabel11.TextColor3 = Color3.fromRGB(239, 239, 239)
      textLabel11.Font = Enum.Font.GothamBold
      textLabel11.TextSize = 13
      textLabel11.TextXAlignment = Enum.TextXAlignment.Left
      textLabel11.Parent = frame9

      local textButton4 = Instance.new("TextButton")
      textButton4.Size = UDim2.fromOffset(64, 29)
      textButton4.Position = UDim2.new(1, -72, 0.5, -14)
      textButton4.BackgroundColor3 = Color3.fromRGB(173, 173, 173)
      textButton4.Text = "Apply"
      textButton4.TextColor3 = Color3.new(1, 1, 1)
      textButton4.Font = Enum.Font.GothamBold
      textButton4.TextSize = 12
      textButton4.Parent = frame9
      Instance.new("UICorner", textButton4).CornerRadius = UDim.new(0, 6)
      textButton4.Activated:Connect(function() f41(value65) end)
      v54[index] = frame9
    end

    textBox2:GetPropertyChangedSignal("Text"):Connect(function()
      local lower6 = string.lower(textBox2.Text)
      local count2 = 0
      for index2, value66 in ipairs(list5) do
        local visible = string.find(string.lower(value66[1]), lower6, 1, true) ~= nil
        v54[index2].Visible = visible
        if visible then count2 = count2 + 1 end
      end
      textLabel10.Text = count2 .. " packs found"
    end)

    local flag10 = false
    local position3, position4
    frame8.InputBegan:Connect(function(input2)
      if input2.UserInputType == Enum.UserInputType.MouseButton1
        or input2.UserInputType == Enum.UserInputType.Touch then
        flag10 = true
        position3 = input2.Position
        position4 = frame7.Position
        input2.Changed:Connect(function()
          if input2.UserInputState == Enum.UserInputState.End then flag10 = false end
        end)
      end
    end)
    local connect3
    connect3 = userInputService.InputChanged:Connect(function(input3)
      if not animationHub2.Parent then
        if connect3 then connect3:Disconnect() end
        return
      end
      if flag10 and (input3.UserInputType == Enum.UserInputType.MouseMovement
        or input3.UserInputType == Enum.UserInputType.Touch) then
        local v55 = input3.Position - position3
        frame7.Position = UDim2.new(
          position4.X.Scale, position4.X.Offset + v55.X,
          position4.Y.Scale, position4.Y.Offset + v55.Y
        )
      end
    end)
    animationHub2.Destroying:Connect(function()
      if connect3 then connect3:Disconnect() end
    end)
  end

  local flag11 = true
  local map6 = {}
  local instance8, connect4, connect5, connect6

  local function makeTextButton3()
    if instance8 and instance8.Parent then
      instance8.Enabled = true
      local mainFrame2 = instance8:FindFirstChild("MainFrame")
      if mainFrame2 then mainFrame2.Visible = true end
      return
    end

    local VoidHubHitBack = Instance.new("ScreenGui")
    VoidHubHitBack.Name = "VoidHubHitBack"
    VoidHubHitBack.ResetOnSpawn = false
    VoidHubHitBack.DisplayOrder = 20
    VoidHubHitBack.Parent = localPlayer:WaitForChild("PlayerGui")
    instance8 = VoidHubHitBack

    local mainFrame3 = Instance.new("Frame")
    mainFrame3.Name = "MainFrame"
    mainFrame3.Size = UDim2.fromOffset(290, 285)
    mainFrame3.Position = UDim2.new(0, 25, 0.35, 0)
    mainFrame3.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
    mainFrame3.BorderSizePixel = 0
    mainFrame3.Active = true
    mainFrame3.Draggable = true
    mainFrame3.Parent = VoidHubHitBack
    Instance.new("UICorner", mainFrame3).CornerRadius = UDim.new(0, 10)

    local uiStroke3 = Instance.new("UIStroke")
    uiStroke3.Color = Color3.fromRGB(173, 173, 173)
    uiStroke3.Thickness = 1.5
    uiStroke3.Parent = mainFrame3

    local function makeTextLabel8(text12, p22, p23)
      local textLabel12 = Instance.new("TextLabel")
      textLabel12.Position = UDim2.fromOffset(12, p22)
      textLabel12.Size = UDim2.new(1, -24, 0, p23)
      textLabel12.BackgroundTransparency = 1
      textLabel12.Text = text12
      textLabel12.TextColor3 = Color3.new(1, 1, 1)
      textLabel12.TextSize = 13
      textLabel12.Font = Enum.Font.GothamBold
      textLabel12.TextXAlignment = Enum.TextXAlignment.Left
      textLabel12.TextWrapped = true
      textLabel12.Parent = mainFrame3
      return textLabel12
    end

    local function makeTextButton4(text13, p24)
      local textButton5 = Instance.new("TextButton")
      textButton5.Position = UDim2.fromOffset(12, p24)
      textButton5.Size = UDim2.new(1, -24, 0, 32)
      textButton5.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
      textButton5.TextColor3 = Color3.new(1, 1, 1)
      textButton5.Text = text13
      textButton5.TextSize = 12
      textButton5.Font = Enum.Font.GothamBold
      textButton5.Parent = mainFrame3
      Instance.new("UICorner", textButton5).CornerRadius = UDim.new(0, 6)
      return textButton5
    end

    makeTextLabel8("VoidHub V4 | HITBACK", 10, 25)
    local textLabel13 = makeTextLabel8("Status: ON", 40, 20)
    local textLabel14 = makeTextLabel8("Health: --", 62, 20)
    local textLabel15 = makeTextLabel8("Damage monitor: READY", 84, 20)
    local textButton6 = makeTextButton4("HitBack Monitor: ON / OFF", 112)

    local textBox3 = Instance.new("TextBox")
    textBox3.Position = UDim2.fromOffset(12, 153)
    textBox3.Size = UDim2.new(1, -24, 0, 30)
    textBox3.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
    textBox3.TextColor3 = Color3.new(1, 1, 1)
    textBox3.PlaceholderText = "Username / Displayname"
    textBox3.Text = ""
    textBox3.TextSize = 12
    textBox3.Font = Enum.Font.Gotham
    textBox3.ClearTextOnFocus = false
    textBox3.Parent = mainFrame3
    Instance.new("UICorner", textBox3).CornerRadius = UDim.new(0, 6)

    local textButton7 = makeTextButton4("Whitelist hinzufügen", 191)
    local textButton8 = makeTextButton4("Whitelist entfernen", 229)
    local textLabel16 = makeTextLabel8("Whitelist: leer", 263, 18)

    local function f42(text14)
      local lower7 = string.lower(text14 or "")
      for _, value67 in ipairs(players:GetPlayers()) do
        if string.lower(value67.Name) == lower7 or string.lower(value67.DisplayName) == lower7 then
          return value67
        end
      end
      return nil
    end

    local function f43()
      local list7 = {}
      for _, value68 in pairs(map6) do table.insert(list7, value68) end
      table.sort(list7)
      textLabel16.Text = #list7 > 0 and "Whitelist: " .. table.concat(list7, ", ") or "Whitelist: leer"
    end

    textButton7.Activated:Connect(function()
      local v56 = f42(textBox3.Text)
      if not v56 then textLabel13.Text = "Spieler nicht gefunden"; return end
      map6[v56.UserId] = v56.Name
      f43()
      textLabel13.Text = v56.Name .. " hinzugefügt"
    end)

    textButton8.Activated:Connect(function()
      local v57 = f42(textBox3.Text)
      if not v57 then textLabel13.Text = "Spieler nicht gefunden"; return end
      map6[v57.UserId] = nil
      f43()
      textLabel13.Text = v57.Name .. " entfernt"
    end)

    local function f44(instance9)
      if connect4 then connect4:Disconnect(); connect4 = nil end
      local humanoid9 = instance9:WaitForChild("Humanoid")
      local health2 = humanoid9.Health
      textLabel14.Text = "Health: " .. math.floor(health2)
      connect4 = humanoid9.HealthChanged:Connect(function(text15)
        local v58 = text15 < health2
        health2 = text15
        textLabel14.Text = "Health: " .. math.floor(text15)
        if v58 and flag11 then
          textLabel15.Text = "Damage detected"
          textLabel13.Text = "Status: Damage detected"
        end
      end)
    end

    if localPlayer.Character then task.spawn(f44, localPlayer.Character) end
    if connect5 then connect5:Disconnect() end
    connect5 = localPlayer.CharacterAdded:Connect(f44)

    textButton6.Activated:Connect(function()
      flag11 = not flag11
      textButton6.Text = flag11 and "HitBack Monitor: ON / OFF" or "HitBack Monitor: OFF / ON"
      textLabel13.Text = flag11 and "Status: ON" or "Status: OFF"
      if not flag11 then textLabel15.Text = "Damage monitor: PAUSED" end
    end)

    connect6 = userInputService.InputBegan:Connect(function(input4, p25)
      if not p25 and input4.KeyCode == Enum.KeyCode.RightShift and VoidHubHitBack.Parent then
        mainFrame3.Visible = not mainFrame3.Visible
      end
    end)

    VoidHubHitBack.Destroying:Connect(function()
      if connect4 then connect4:Disconnect(); connect4 = nil end
      if connect5 then connect5:Disconnect(); connect5 = nil end
      if connect6 then connect6:Disconnect(); connect6 = nil end
    end)
  end

  local tab4 = window:CreateTab("Animations & HitBack", "person-standing")
  tab4:CreateSection("Animation Packs")
  tab4:CreateButton({
    Name = "Open Animation Changer GUI",
    Callback = function()
      local ok5, result5 = pcall(makeTextButton2)
      if not ok5 then
        warn("VoidHub Animation Changer GUI failed:", result5)
        result2:Notify({ Title = "Animation Changer", Content = "Could not open GUI.", Duration = 4 })
      end
    end,
  })
  tab4:CreateSection("HitBack")
  tab4:CreateButton({
    Name = "Open HitBack GUI",
    Callback = function()
      local ok6, result6 = pcall(makeTextButton3)
      if not ok6 then
        warn("[VoidHub V4] HitBack GUI failed:", result6)
        result2:Notify({ Title = "HitBack GUI", Content = "Could not open GUI.", Duration = 4 })
      end
    end,
  })
end

do -- Invisibilities Tab
  local invisibilitiesTab = window:CreateTab("Utility Defense", nil)
  -- External orbit loaders removed; the built-in Orbit remains in Movement.
  invisibilitiesTab:CreateSection("Death TP & No Slow")
  DeathTPToggle = invisibilitiesTab:CreateToggle({
    Name = "Death TP", CurrentValue = false, Flag = "DeathTP",
    Callback = function(value25)
      deathTpEnabled = value25
      if not value25 then lastDeathPos = nil end
    end,
  })
  local connect6b
  NoSlowToggle = invisibilitiesTab:CreateToggle({
    Name = "No Slow", CurrentValue = false, Flag = "NoSlow",
    Callback = function(value26)
      noSlowEnabled = value26
      if noSlowEnabled then
        connect6b = runService.Heartbeat:Connect(function()
          local character14 = localPlayer.Character
          local humanoid7 = character14 and character14:FindFirstChildOfClass("Humanoid")
          if humanoid7 and humanoid7.WalkSpeed < 16 then humanoid7.WalkSpeed = 16 end
        end)
      elseif connect6b then
        connect6b:Disconnect()
        connect6b = nil
      end
    end,
  })
end

do -- Whitelist Tab
  local whitelistTab = window:CreateTab("Player Lists", "list")

  whitelistTab:CreateSection("Global Whitelist")
  whitelistTab:CreateParagraph({
    Title = "Protected Players",
    Content = "These players are exempt from all features (PC Aura, Force Field, Void/Bring, etc). Add names separated by commas or spaces.",
  })
  whitelistTab:CreateInput({
    Name = "Global Whitelist",
    PlaceholderText = "Enter names (comma or space separated)...",
    CurrentValue = CONFIG.GlobalWhitelist,
    RemoveTextAfterFocusLost = false,
    Callback = function(txt)
      CONFIG.GlobalWhitelist = txt
    end,
  })
  whitelistTab:CreateButton({
    Name = "Refresh Whitelist",
    Callback = function()
      f40()
      result2:Notify({ Title = "Whitelist", Content = "Refreshed whitelist tags.", Duration = 2 })
    end,
  })
  whitelistTab:CreateButton({
    Name = "Clear Whitelist",
    Callback = function()
      CONFIG.GlobalWhitelist = ""
      result2:Notify({ Title = "Whitelist", Content = "Cleared.", Duration = 2 })
    end,
  })

  whitelistTab:CreateSection("Global Target List (Void/Bring)")
  whitelistTab:CreateParagraph({
    Title = "Target List",
    Content = "If blank, Void/Bring will affect everyone (except whitelisted). Enter names separated by commas or spaces.",
  })
  whitelistTab:CreateInput({
    Name = "Target List",
    PlaceholderText = "Leave blank for everyone, or enter names...",
    CurrentValue = CONFIG.BringTargetName,
    RemoveTextAfterFocusLost = false,
    Callback = function(txt) CONFIG.BringTargetName = txt end,
  })
  whitelistTab:CreateButton({
    Name = "Clear Target List",
    Callback = function()
      CONFIG.BringTargetName = ""
      result2:Notify({ Title = "Target List", Content = "Cleared.", Duration = 2 })
    end,
  })

  whitelistTab:CreateSection("Gym Ban")
  whitelistTab:CreateParagraph({
    Title = "Gym Ban (Auto Void Loop)",
    Content = "Voids the selected players every 1 second. If the list is blank, it voids everyone.",
  })
  whitelistTab:CreateInput({
    Name = "Gym Ban Target List",
    PlaceholderText = "Leave blank to void everyone, or enter names...",
    CurrentValue = CONFIG.GymBanTargetList,
    RemoveTextAfterFocusLost = false,
    Callback = function(txt) CONFIG.GymBanTargetList = txt end,
  })
  whitelistTab:CreateButton({
    Name = "Clear Gym Ban List",
    Callback = function()
      CONFIG.GymBanTargetList = ""
      result2:Notify({ Title = "Gym Ban List", Content = "Cleared.", Duration = 2 })
    end,
  })
  gymBanToggle = whitelistTab:CreateToggle({
    Name = "Enable Gym Ban (Void every 1s)",
    CurrentValue = false,
    Callback = function(on)
      if on then
        CONFIG.GymBanEnabled = true
        startGymBan()
        result2:Notify({ Title = "Gym Ban", Content = "Enabled - voiding every 1 second.", Duration = 3 })
      else
        CONFIG.GymBanEnabled = false
        stopGymBan()
        result2:Notify({ Title = "Gym Ban", Content = "Disabled.", Duration = 2 })
      end
    end,
  })

  whitelistTab:CreateSection("Custom Keybinds")
  whitelistTab:CreateParagraph({
    Title = "Keybind Info",
    Content = "Choose a keybind for each feature. The keybind will toggle the feature on/off.",
  })

  whitelistTab:CreateInput({
    Name = "Gym Ban Keybind",
    PlaceholderText = "e.g. G (single key)",
    CurrentValue = "G",
    RemoveTextAfterFocusLost = false,
    Callback = function(txt)
      if #txt > 0 then
        local key = txt:sub(1,1):upper()
        if key:match("[A-Z]") or key:match("[0-9]") then
          local keyCode = Enum.KeyCode[key]
          if not keyCode then
            result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
            return
          end
          if CONFIG._gymBanKeybindConn then
            CONFIG._gymBanKeybindConn:Disconnect()
          end
          CONFIG._gymBanKeybindConn = userInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.KeyCode == keyCode then
              CONFIG.GymBanEnabled = not CONFIG.GymBanEnabled
              if gymBanToggle then gymBanToggle:Set(CONFIG.GymBanEnabled) end
              if CONFIG.GymBanEnabled then
                startGymBan()
                result2:Notify({ Title = "Gym Ban", Content = "Toggled ON via keybind.", Duration = 2 })
              else
                stopGymBan()
                result2:Notify({ Title = "Gym Ban", Content = "Toggled OFF via keybind.", Duration = 2 })
              end
            end
          end)
          result2:Notify({ Title = "Gym Ban Keybind", Content = "Set to " .. key, Duration = 2 })
        else
          result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
        end
      end
    end,
  })

  whitelistTab:CreateInput({
    Name = "PC Aura Keybind",
    PlaceholderText = "e.g. P (single key)",
    CurrentValue = "P",
    RemoveTextAfterFocusLost = false,
    Callback = function(txt)
      if #txt > 0 then
        local key = txt:sub(1,1):upper()
        if key:match("[A-Z]") or key:match("[0-9]") then
          local keyCode = Enum.KeyCode[key]
          if not keyCode then
            result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
            return
          end
          if CONFIG._pcAuraKeybindConn then
            CONFIG._pcAuraKeybindConn:Disconnect()
          end
          CONFIG._pcAuraKeybindConn = userInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.KeyCode == keyCode then
              local newState = not flag8
              if pcAuraToggleRef then pcAuraToggleRef:Set(newState) end
              if newState then
                flag8 = true
                f3t("PC Aura", "Enabled via keybind. Auto-Clicker auto-enabled.", 3)
                setAutoClickerUISilently(true)
              else
                f36()
                f3t("PC Aura", "Disabled via keybind. Auto-Clicker auto-disabled.", 3)
                setAutoClickerUISilently(false)
              end
            end
          end)
          result2:Notify({ Title = "PC Aura Keybind", Content = "Set to " .. key, Duration = 2 })
        else
          result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
        end
      end
    end,
  })

  whitelistTab:CreateInput({
    Name = "Void Keybind",
    PlaceholderText = "e.g. V (single key)",
    CurrentValue = "V",
    RemoveTextAfterFocusLost = false,
    Callback = function(txt)
      if #txt > 0 then
        local key = txt:sub(1,1):upper()
        if key:match("[A-Z]") or key:match("[0-9]") then
          local keyCode = Enum.KeyCode[key]
          if not keyCode then
            result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
            return
          end
          if CONFIG._voidKeybindConn then
            CONFIG._voidKeybindConn:Disconnect()
          end
          CONFIG._voidKeybindConn = userInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.KeyCode == keyCode then
              handleVoidButton()
            end
          end)
          result2:Notify({ Title = "Void Keybind", Content = "Set to " .. key, Duration = 2 })
        else
          result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
        end
      end
    end,
  })

  whitelistTab:CreateInput({
    Name = "Bring Keybind",
    PlaceholderText = "e.g. B (single key)",
    CurrentValue = "B",
    RemoveTextAfterFocusLost = false,
    Callback = function(txt)
      if #txt > 0 then
        local key = txt:sub(1,1):upper()
        if key:match("[A-Z]") or key:match("[0-9]") then
          local keyCode = Enum.KeyCode[key]
          if not keyCode then
            result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
            return
          end
          if CONFIG._bringKeybindConn then
            CONFIG._bringKeybindConn:Disconnect()
          end
          CONFIG._bringKeybindConn = userInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.KeyCode == keyCode then
              handleBringButton()
            end
          end)
          result2:Notify({ Title = "Bring Keybind", Content = "Set to " .. key, Duration = 2 })
        else
          result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
        end
      end
    end,
  })

  whitelistTab:CreateInput({    Name = "Force Field Keybind",
    PlaceholderText = "e.g. F (single key)",
    CurrentValue = "F",
    RemoveTextAfterFocusLost = false,
    Callback = function(txt)
      if #txt > 0 then
        local key = txt:sub(1,1):upper()
        if key:match("[A-Z]") or key:match("[0-9]") then
          local keyCode = Enum.KeyCode[key]
          if not keyCode then
            result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
            return
          end
          if CONFIG._forceFieldKeybindConn then
            CONFIG._forceFieldKeybindConn:Disconnect()
          end
          CONFIG._forceFieldKeybindConn = userInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.KeyCode == keyCode then
              CONFIG.ShieldEnabled = not CONFIG.ShieldEnabled
              local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
              if not CONFIG.ShieldEnabled and hrp then
                local box = hrp:FindFirstChild("RepelShieldBox")
                if box then box:Destroy() end
              end
              result2:Notify({ Title = "Force Field", Content = CONFIG.ShieldEnabled and "Enabled via keybind." or "Disabled via keybind.", Duration = 2 })
            end
          end)
          result2:Notify({ Title = "Force Field Keybind", Content = "Set to " .. key, Duration = 2 })
        else
          result2:Notify({ Title = "Keybind", Content = "Invalid key. Use A-Z or 0-9.", Duration = 3 })
        end
      end
    end,
  })
end

do -- Keybinds Tab
  local keybindsTab = window:CreateTab("Keybinds")
  keybindsTab:CreateButton({
    Name = "Toggle Auto Grab",
    Callback = function()
      local grabRemote = replicatedStorage.Packages
        and replicatedStorage.Packages.Knit
        and replicatedStorage.Packages.Knit.Services
        and replicatedStorage.Packages.Knit.Services.CombatService
        and replicatedStorage.Packages.Knit.Services.CombatService.RF
        and replicatedStorage.Packages.Knit.Services.CombatService.RF.Grab
      if grabRemote then
        pcall(function() grabRemote:InvokeServer() end)
        result2:Notify({ Title = "Grab", Content = "Invoked once", Duration = 2 })
      end
    end,
  })
end

do -- Commands Tab
  local commandsTab = window:CreateTab("Chat Commands", nil)
  local v29 = players.LocalPlayer
  local giveCommands = false

  local function f18c()
    local list3 = {}
    for _, value31 in ipairs(players:GetPlayers()) do
      if value31 ~= v29 then table.insert(list3, value31.Name) end
    end
    if #list3 == 0 then table.insert(list3, "No Players") end
    return list3
  end

  local flag8c = false
  local flag9c = false
  local instance10, connect9

  local function f19c()
    if connect9 then connect9:Disconnect(); connect9 = nil end
    flag8c = false
    instance10 = nil
  end

  local function getRbxGeneral()
    return textChatService:FindFirstChild("TextChannels")
      and textChatService.TextChannels:FindFirstChild("RBXGeneral")
  end

  local flag10c = false
  local connect10
  local function f20c()
    if connect9 then connect9:Disconnect(); connect9 = nil end
    flag8c = false
    instance10 = nil
    if connect10 then connect10:Disconnect(); connect10 = nil end
    flag10c = true
    connect10 = runService.Heartbeat:Connect(function()
      if not flag10c then
        if connect10 then connect10:Disconnect() end
        return
      end
      local character15 = v29.Character
      if not character15 then return end
      local humanoidRootPart13 = character15:FindFirstChild("HumanoidRootPart")
      if not humanoidRootPart13 then return end
      humanoidRootPart13.CFrame = CFrame.new(52, 20, 24)
      task.wait(0.01)
    end)
  end

  local function f21c(p16)
    local rbxGeneral3 = getRbxGeneral()
    if rbxGeneral3 then rbxGeneral3:SendAsync(p16) end
  end

  local function f22c(text4)
    local lower = text4:lower()
    for _, value32 in ipairs(players:GetPlayers()) do
      if value32 ~= v29 then
        if value32.Name:lower():sub(1, #lower) == lower then return value32 end
        if value32.DisplayName and value32.DisplayName:lower():sub(1, #lower) == lower then return value32 end
        if value32.Name:lower():match(lower) then return value32 end
        if value32.DisplayName and value32.DisplayName:lower():match(lower) then return value32 end
      end
    end
    return nil
  end

  local function f23c()
    if connect10 then connect10:Disconnect(); connect10 = nil end
    flag10c = false
  end

  local function f24c(p17)
    f23c()
    local v30 = not p17
    f19c()
    if v30 or not p17.Character then return false end
    flag8c = true
    instance10 = p17
    connect9 = runService.Heartbeat:Connect(function()
      if not flag8c or not instance10 then
        if connect9 then connect9:Disconnect() end
        return
      end
      if not instance10 or not instance10.Parent then f19c(); return end
      local character16 = instance10.Character
      if not character16 then return end
      local humanoid8 = character16:FindFirstChild("Humanoid")
      if humanoid8 and humanoid8.Health <= 0 then
        local character17 = v29.Character
        if character17 then
          local humanoidRootPart14 = character17:FindFirstChild("HumanoidRootPart")
          if humanoidRootPart14 then humanoidRootPart14.CFrame = CFrame.new(52, 20, 24) end
        end
        return
      end
      local humanoidRootPart15 = character16:FindFirstChild("HumanoidRootPart")
      if not humanoidRootPart15 then return end
      local character18 = v29.Character
      if not character18 then return end
      local humanoidRootPart16 = character18:FindFirstChild("HumanoidRootPart")
      if not humanoidRootPart16 then return end
      local position5 = humanoidRootPart15.Position
      humanoidRootPart16.CFrame = CFrame.new(position5)
      task.wait(0.01)
    end)
    return true
  end

  local function f25c(gsub, findFirstChild2)
    if not gsub or gsub == "" then return end
    local v31 = f22c(gsub)
    if not v31 then f21c("[-] Player not found: " .. gsub); return end
    if flag8c and instance10 then f21c("[-] Killing another user currently"); return end
    f23c()
    if f24c(v31) then f21c("[+] Killing " .. v31.Name)
    else f21c("[-] Failed to kill " .. v31.Name) end
  end

  local function f26c()
    if flag8c and instance10 then
      local name = instance10.Name
      f19c()
      f21c("[+] Stopped Killing " .. name)
    end
    f20c()
  end

  local after
  local function f27c()
    if flag9c then return end
    flag9c = true
    f23c()
    local v32 = flag8c
    local instance11 = instance10
    f19c()
    local character19 = v29.Character
    if character19 then
      local humanoidRootPart17 = character19:FindFirstChild("HumanoidRootPart")
      if humanoidRootPart17 then humanoidRootPart17.CFrame = CFrame.new(52, 20, 24) end
    end
    f21c("[] Fixing Bot")
    if after then after:Disconnect() end
    task.delay(1, function()
      flag9c = false
      if v32 and instance11 and instance11.Parent then f24c(instance11) end
      after = nil
    end)
  end

  local connect11
  local function f28c()
    if connect11 then connect11:Disconnect(); connect11 = nil end
  end

  local findFirstChild3
  local function f29c()
    if connect11 then connect11:Disconnect() end
    if not findFirstChild3 then return end
    connect11 = textChatService.MessageReceived:Connect(function(p18)
      if p18.TextSource and p18.TextSource.Name == findFirstChild3.Name then
        local text5 = p18.Text
        if text5:lower():match("^%.kill") then
          f25c(text5:lower():gsub("%.kill", ""):gsub("^%s+", ""), findFirstChild3)
        end
        if text5:lower() == ".fix" then f27c() end
        if text5:lower() == ".stop" then f26c() end
      end
    end)
  end

  local dropdown = commandsTab:CreateDropdown({
    Name = "Select User to Monitor",
    Options = f18c(),
    CurrentOption = "",
    Multiple = false,
    Flag = "CommandUser",
    Callback = function(value33)
      local v33 = value33[1]
      if v33 and v33 ~= "No Players" then
        findFirstChild3 = players:FindFirstChild(v33)
        result2:Notify({ Title = "User Selected", Content = "Monitoring: " .. v33, Duration = 2 })
        if giveCommands then f28c(); f29c() end
      end
    end,
  })

  local v34 = f18c()
  if #v34 > 0 and v34[1] ~= "No Players" then
    dropdown:Set({ v34[1] })
    findFirstChild3 = players:FindFirstChild(v34[1])
  end

  commandsTab:CreateButton({
    Name = "Refresh Players",
    Callback = function()
      local v35 = f18c()
      dropdown:Set(v35)
      if #v35 > 0 and v35[1] ~= "No Players" then
        dropdown:Set({ v35[1] })
        findFirstChild3 = players:FindFirstChild(v35[1])
        result2:Notify({ Title = "Players Refreshed", Content = "Now monitoring: " .. v35[1], Duration = 2 })
        if giveCommands then f28c(); f29c() end
      else
        findFirstChild3 = nil
        if giveCommands then f28c() end
        result2:Notify({ Title = "Players Refreshed", Content = "No players found", Duration = 2 })
      end
    end,
  })

  local giveCommandsToggle
  giveCommandsToggle = commandsTab:CreateToggle({
    Name = "Give Commands",
    CurrentValue = false,
    Flag = "GiveCommands",
    Callback = function(value34)
      giveCommands = value34
      if giveCommands then
        if not findFirstChild3 then
          result2:Notify({ Title = "Error", Content = "Please select a user first!", Duration = 3 })
          giveCommandsToggle:Set(false)
          giveCommands = false
          return
        end
        f29c()
        result2:Notify({ Title = "Commands Enabled", Content = "Listening to " .. findFirstChild3.Name, Duration = 3 })
      else
        f28c(); f19c(); f23c()
        result2:Notify({ Title = "Commands Disabled", Content = "Stopped listening", Duration = 2 })
      end
    end,
  })

  local flag11c = false
  local jumpDelay = 0.1
  local function f30c()
    local character20 = players.LocalPlayer.Character
    if character20 then
      local humanoid9 = character20:FindFirstChild("Humanoid")
      if humanoid9 and humanoid9.Sit == false then
        humanoid9:ChangeState(Enum.HumanoidStateType.Jumping)
      end
    end
  end

  local f31c
  local v36
  local function f32c()
    flag11c = not flag11c
    if flag11c then
      f31c()
      result2:Notify({ Title = "Jump Spam", Content = "Started! Jumping every " .. jumpDelay .. " seconds", Duration = 3 })
    else
      if v36 then task.cancel(v36); v36 = nil end
      result2:Notify({ Title = "Jump Spam", Content = "Stopped!", Duration = 3 })
    end
  end
  function f31c()
    v36 = task.spawn(function()
      while flag11c do f30c(); task.wait(jumpDelay) end
    end)
  end

  commandsTab:CreateSection("Anti Sit")
  commandsTab:CreateToggle({
    Name = "Auto Jump Spam", CurrentValue = false, Flag = "JumpToggle",
    Callback = function(value35) f32c() end,
  })
  commandsTab:CreateSlider({
    Name = "Jump Delay", Range = { 0.05, 1 }, Increment = 0.01, Suffix = " Seconds",
    CurrentValue = 0.1, Flag = "JumpDelay",
    Callback = function(value36)
      jumpDelay = value36
      if flag11c then
        if v36 then task.cancel(v36); v36 = nil end
        f31c()
        result2:Notify({ Title = "Jump Speed Updated", Content = "Now jumping every " .. jumpDelay .. " seconds", Duration = 2 })
      end
    end,
  })
  commandsTab:CreateToggle({
    Name = "Super Jump", CurrentValue = false, Flag = "SuperJump",
    Callback = function(value37)
      if value37 then
        local char = localPlayer.Character
        local hum = char and char:FindFirstChild("Humanoid")
        if hum then hum.JumpPower = 80 end
        result2:Notify({ Title = "Super Jump", Content = "Enabled! Jump power increased", Duration = 2 })
      else
        local char = localPlayer.Character
        local hum = char and char:FindFirstChild("Humanoid")
        if hum then hum.JumpPower = 50 end
        result2:Notify({ Title = "Super Jump", Content = "Disabled! Jump power reset", Duration = 2 })
      end
    end,
  })

  result2:Notify({ Title = "Loaded", Content = "Toggle Auto Jump to start/stop", Duration = 3 })

  commandsTab:CreateParagraph({
    Title = "Mandatory/Needed",
    Content = "Enable PC Aura located in the Combat & Defense tab!",
  })
  commandsTab:CreateParagraph({
    Title = "Status",
    Content = "Select a user and enable 'Give Commands' to begin",
  })
  commandsTab:CreateParagraph({
    Title = "Available Commands",
    Content = [[
.kill {user} - Kill a player (partial names work)
.fix - Stop killing, teleport to 52,20,24 once, then resume killing after 1 second
.stop - Stop killing and spam teleport to 52,20,24]],
  })
  commandsTab:CreateParagraph({
    Title = "Examples",
    Content = [[
.kill alex
.kill John
.kill player123
.fix
.stop]],
  })

  players.PlayerAdded:Connect(function(player)
    task.wait(0.5)
    local newList = f18c()
    if #newList > 0 and newList[1] ~= "No Players" and not findFirstChild3 then
      dropdown:Set({ newList[1] })
      findFirstChild3 = players:FindFirstChild(newList[1])
      if giveCommands then f28c(); f29c() end
    end
  end)

  players.PlayerRemoving:Connect(function(player2)
    task.wait(0.5)
    if findFirstChild3 and findFirstChild3.Name == player2.Name then
      findFirstChild3 = nil
      if giveCommands then
        f28c()
        result2:Notify({ Title = "User Left", Content = "Monitored user left the game", Duration = 2 })
        giveCommandsToggle:Set(false)
      end
      f19c(); f23c()
      local newList = f18c()
      if #newList > 0 and newList[1] ~= "No Players" then
        dropdown:Set({ newList[1] })
        findFirstChild3 = players:FindFirstChild(newList[1])
      end
    end
    if instance10 and instance10.Name == player2.Name then f19c() end
  end)

  v29.CharacterAdded:Connect(function()
    if flag8c and instance10 then f24c(instance10) end
  end)
end

do -- Auto Kill Tab
  local autoKillTab = window:CreateTab("Auto Target", nil)
  local v39 = players.LocalPlayer
  local v40 = false

  local function f33c()
    local list4 = {}
    for _, value38 in ipairs(players:GetPlayers()) do
      if value38 ~= v39 then table.insert(list4, value38.Name) end
    end
    if #list4 == 0 then table.insert(list4, "No Players") end
    return list4
  end

  local findFirstChild4
  local selectTargetDropdown = autoKillTab:CreateDropdown({
    Name = "Select Target",
    Options = f33c(),
    CurrentOption = "",
    Multiple = false,
    Flag = "TargetPlayer",
    Callback = function(value39)
      local v41 = value39[1]
      if v41 and v41 ~= "No Players" then
        findFirstChild4 = players:FindFirstChild(v41)
        result2:Notify({ Title = "Target Selected", Content = "Target: " .. v41, Duration = 2 })
      end
    end,
  })

  local v42 = f33c()
  if #v42 > 0 and v42[1] ~= "No Players" then
    selectTargetDropdown:Set({ v42[1] })
    findFirstChild4 = players:FindFirstChild(v42[1])
  end

  autoKillTab:CreateButton({
    Name = "Refresh Players",
    Callback = function()
      local v43 = f33c()
      selectTargetDropdown:Set(v43)
      if #v43 > 0 and v43[1] ~= "No Players" then
        selectTargetDropdown:Set({ v43[1] })
        findFirstChild4 = players:FindFirstChild(v43[1])
        result2:Notify({ Title = "Players Refreshed", Content = "Selected: " .. v43[1], Duration = 2 })
      else
        findFirstChild4 = nil
        result2:Notify({ Title = "Players Refreshed", Content = "No players found", Duration = 2 })
      end
    end,
  })

  local connect12
  local toggleAK = autoKillTab:CreateToggle({
    Name = "Start Auto Kill",
    CurrentValue = false,
    Flag = "AutoKill",
    Callback = function(value40)
      v40 = value40
      if v40 then
        if not findFirstChild4 or findFirstChild4 == v39 then
          result2:Notify({ Title = "Error", Content = "Please select a valid target first!", Duration = 3 })
          toggleAK:Set(false)
          v40 = false
          return
        end
        if not findFirstChild4.Character then
          result2:Notify({ Title = "Error", Content = "Target has no character!", Duration = 3 })
          toggleAK:Set(false)
          v40 = false
          return
        end
        connect12 = runService.Heartbeat:Connect(function()
          if not v40 then
            if connect12 then connect12:Disconnect() end
            return
          end
          if not findFirstChild4 or not findFirstChild4.Parent then
            result2:Notify({ Title = "Target Lost", Content = "Target no longer exists", Duration = 2 })
            toggleAK:Set(false)
            v40 = false
            return
          end
          local character21 = findFirstChild4.Character
          if not character21 then return end
          local humanoidRootPart18 = character21:FindFirstChild("HumanoidRootPart")
          if not humanoidRootPart18 then return end
          local character22 = v39.Character
          if not character22 then return end
          local humanoidRootPart19 = character22:FindFirstChild("HumanoidRootPart")
          if not humanoidRootPart19 then return end
          local position6 = humanoidRootPart18.Position
          local vector2 = Vector3.new(0, 8, 0)
          humanoidRootPart19.CFrame = CFrame.new(position6 + vector2)
          task.wait(0.01)
        end)
        result2:Notify({ Title = "Auto Kill", Content = "Killing " .. findFirstChild4.Name, Duration = 2 })
      else
        if connect12 then connect12:Disconnect(); connect12 = nil end
        result2:Notify({ Title = "Auto Kill", Content = "Stopped", Duration = 2 })
      end
    end,
  })

  autoKillTab:CreateParagraph({
    Title = "Tutorial",
    Content = "YOU MUST NEED PC Aura Enabled, located in Combat & Defense tab!",
  })
  autoKillTab:CreateParagraph({
    Title = "How to use",
    Content = [[
1. Select a player from dropdown
2. Click 'Refresh Players' to update list
3. Toggle 'Start Auto Kill' to begin
4. Script teleports you 8 studs above target every 0.01s]],
  })

  players.PlayerAdded:Connect(function(player3)
    task.wait(0.5)
    local newList = f33c()
    if #newList > 0 and newList[1] ~= "No Players" and not findFirstChild4 then
      selectTargetDropdown:Set({ newList[1] })
      findFirstChild4 = players:FindFirstChild(newList[1])
    end
  end)

  players.PlayerRemoving:Connect(function(player4)
    task.wait(0.5)
    if findFirstChild4 and findFirstChild4.Name == player4.Name then
      findFirstChild4 = nil
      if v40 then
        toggleAK:Set(false)
        result2:Notify({ Title = "Target Left", Content = "Your target left the game", Duration = 2 })
      end
      local newList = f33c()
      if #newList > 0 and newList[1] ~= "No Players" then
        selectTargetDropdown:Set({ newList[1] })
        findFirstChild4 = players:FindFirstChild(newList[1])
      end
    end
  end)
end

do -- Bot Killer Tab
  local botKillerTab = window:CreateTab("Bot Tools")
  local v44 = players.LocalPlayer
  local flag12 = false
  local v45 = false
  local v46 = "T"
  local list5 = { -10000, -20000, -30000, -40000 }

  local function f34c()
    if flag12 then
      result2:Notify({ Title = "Error", Content = "Already teleporting!", Duration = 2 })
      return
    end
    local character23 = v44.Character
    if not character23 then
      result2:Notify({ Title = "Error", Content = "No character found!", Duration = 2 })
      return
    end
    local humanoidRootPart20 = character23:FindFirstChild("HumanoidRootPart")
    if not humanoidRootPart20 then
      result2:Notify({ Title = "Error", Content = "No HumanoidRootPart!", Duration = 2 })
      return
    end
    flag12 = true
    local position7 = humanoidRootPart20.Position
    local cframe5 = humanoidRootPart20.CFrame
    for index, value41 in ipairs(list5) do
      local character24 = v44.Character
      if not character24 then break end
      local humanoidRootPart21 = character24:FindFirstChild("HumanoidRootPart")
      if not humanoidRootPart21 then break end
      local new = Vector3.new
      local x2 = position7.X
      local y = position7.Y
      local z2 = position7.Z
      local v47b = new(x2, y + value41, z2)
      humanoidRootPart21.CFrame = CFrame.new(v47b)
      if index < #list5 then task.wait(0.75) end
    end
    task.wait(0.5)
    local character25 = v44.Character
    if character25 then
      local humanoidRootPart22 = character25:FindFirstChild("HumanoidRootPart")
      if humanoidRootPart22 then
        humanoidRootPart22.CFrame = cframe5
        result2:Notify({ Title = "Success", Content = "Returned to surface!", Duration = 2 })
      end
    end
    flag12 = false
  end

  local connect13
  local function f35c()
    if connect13 then connect13:Disconnect(); connect13 = nil end
    if v45 then
      connect13 = userInputService.InputBegan:Connect(function(input5, p19)
        if p19 then return end
        if input5.KeyCode == Enum.KeyCode[v46] then f34c() end
      end)
      result2:Notify({ Title = "Hotkey", Content = "Enabled: " .. v46, Duration = 2 })
    end
  end

  botKillerTab:CreateSection("Kill all bots on you :D")
  botKillerTab:CreateButton({ Name = "Kill Bot (if there is any bots on you)", Callback = f34c })
  botKillerTab:CreateToggle({
    Name = "Enable Hotkey for Bot Kill", CurrentValue = false,
    Callback = function(value42) v45 = value42; f35c() end,
  })
  botKillerTab:CreateDropdown({
    Name = "Hotkey (dont change the hotkey cause it will break if you change it)",
    Options = { "T", "G", "H", "B", "Y", "U", "J", "F", "R", "V" },
    CurrentOption = "T",
    Callback = function(value43)
      v46 = value43
      if v45 then f35c(); result2:Notify({ Title = "Hotkey", Content = "Changed to: " .. value43, Duration = 2 }) end
    end,
  })
  botKillerTab:CreateLabel("DO NOT CHANGE THE Keybind, if you do the keybinds will break! (Will be Fixed Later)")
end

-- VOIDHUB V4 / PERFORMANCE R1
-- Local client-side graphics optimization only. Does not alter game physics.
do
  local RunService=game:GetService("RunService")
  local Lighting=game:GetService("Lighting")
  local Stats=game:GetService("Stats")
  local performanceEnv=_G
  pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then
      performanceEnv=getgenv()
    end
  end)
  if type(performanceEnv.__VOIDHUB_V4_PERFORMANCE_STOP)=="function" then
    pcall(performanceEnv.__VOIDHUB_V4_PERFORMANCE_STOP)
  end
  local perfTab=window:CreateTab("Performance","gauge")
  perfTab:CreateSection("FPS Booster  /  Anti-Lag")
  local summary=perfTab:CreateParagraph({
    Title="LIVE PERFORMANCE",
    Content="FPS: measuring... | RAM: measuring...\nGraphics: OFF — no changes made."
  })
  perfTab:CreateParagraph({
    Title="What this changes",
    Content="Reversible local visual settings only: particles, shadows, postprocessing, map texture and water effects. It cannot remove server or internet lag."
  })
  perfTab:CreateSection("Choose Performance Mode")
  local mode="OFF"
  local original=setmetatable({},{__mode="k"})
  local changed=0
  local version=0
  local watcher=nil
  local enabled=true
  local modePicker=nil
  local opts={particles=true,materials=true,shadows=true,water=true}
  local activeHUD=nil
  local hudText=nil
  local sampleFrames=0
  local sampleSeconds=0
  local fps=0
  local ram=0
  local statsLast=-math.huge
  local frameConnection=nil
  local function saveProperty(obj,key,value)
    if not obj then return end
    local ok,old=pcall(function() return obj[key] end)
    if not ok or old==value then return end
    local row=original[obj]
    if not row then row={};original[obj]=row end
    if row[key]==nil then row[key]=old end
    if pcall(function() obj[key]=value end) then changed+=1 end
  end
  local function restore()
    for obj,values in pairs(original) do
      for property,old in pairs(values) do
        pcall(function() obj[property]=old end)
      end
      original[obj]=nil
    end
    changed=0
  end
  local function isAvatar(node)
    local p=node.Parent
    for i=1,5 do
      if not p or p==workspace then return false end
      if p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") then
        return true
      end
      p=p.Parent
    end
    return false
  end
  local function applyVisual(obj)
    if mode=="OFF" or not obj or not obj.Parent then return end
    local fast=(mode=="FPS BOOST" or mode=="ULTRA LOW")
    local ultra=mode=="ULTRA LOW"
    if obj:IsA("PostEffect") then
      saveProperty(obj,"Enabled",false)
    elseif obj:IsA("ParticleEmitter") and opts.particles then
      if mode=="BALANCED" then
        saveProperty(obj,"Rate",math.max(0,math.floor(obj.Rate*0.55)))
      else
        saveProperty(obj,"Enabled",false)
      end
    elseif opts.particles and fast and
      (obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Smoke")
      or obj:IsA("Fire") or obj:IsA("Sparkles")) then
      saveProperty(obj,"Enabled",false)
    elseif obj:IsA("Light") and ultra then
      saveProperty(obj,"Enabled",false)
    elseif obj:IsA("BasePart") and fast and not isAvatar(obj) then
      if opts.shadows then saveProperty(obj,"CastShadow",false) end
      if opts.materials then
        saveProperty(obj,"Material",Enum.Material.Plastic)
        if ultra then saveProperty(obj,"Reflectance",0) end
      end
    elseif fast and opts.materials and
       (obj:IsA("Texture") or obj:IsA("Decal")) and not isAvatar(obj) then
      saveProperty(obj,"Transparency",1)
    end
  end
  local function renderGlobal()
    if opts.shadows and mode~="BALANCED" then
      saveProperty(Lighting,"GlobalShadows",false)
    end
    local terrain=workspace:FindFirstChildOfClass("Terrain")
    if terrain and opts.water and mode~="BALANCED" then
      saveProperty(terrain,"WaterWaveSize",0)
      saveProperty(terrain,"WaterWaveSpeed",0)
      saveProperty(terrain,"WaterReflectance",0)
    end
  end
  local function useMode(nextMode)
    nextMode=tostring(nextMode or "OFF"):upper()
    if nextMode~="BALANCED" and nextMode~="FPS BOOST" and
      nextMode~="ULTRA LOW" then nextMode="OFF" end
    version+=1
    local myVersion=version
    if watcher then watcher:Disconnect();watcher=nil end
    restore()
    mode=nextMode
    if mode=="OFF" then
      f3t("V4 Performance","Original graphics restored.",2)
      return
    end
    renderGlobal()
    watcher=workspace.DescendantAdded:Connect(function(obj)
      if enabled and version==myVersion and mode~="OFF" then
        pcall(applyVisual,obj)
      end
    end)
    task.spawn(function()
      local nodes=workspace:GetDescendants()
      for i,obj in ipairs(nodes) do
        if not enabled or version~=myVersion then return end
        pcall(applyVisual,obj)
        if i%125==0 then task.wait() end
      end
      for i,obj in ipairs(Lighting:GetDescendants()) do
        if not enabled or version~=myVersion then return end
        pcall(applyVisual,obj)
        if i%125==0 then task.wait() end
      end
      print("[VOID HUB V4 PERFORMANCE] Applied "..mode.." | adjusted "..changed.." visual properties")
    end)
    f3t("V4 Performance",mode.." enabled. Graphics can be restored anytime.",2)
  end
  local function refresh()
    if mode~="OFF" then useMode(mode) end
  end
  modePicker=perfTab:CreateDropdown({
    Name="Graphics preset",
    Options={"OFF","BALANCED","FPS BOOST","ULTRA LOW"},
    CurrentOption="OFF",
    Callback=function(value)
      useMode(type(value)=="table" and value[1] or value)
    end
  })
  perfTab:CreateToggle({Name="Reduce particles & trails",CurrentValue=true,
    Callback=function(v) opts.particles=v;refresh() end})
  perfTab:CreateToggle({Name="Simplify textures & materials",CurrentValue=true,
    Callback=function(v) opts.materials=v;refresh() end})
  perfTab:CreateToggle({Name="Reduce dynamic shadows",CurrentValue=true,
    Callback=function(v) opts.shadows=v;refresh() end})
  perfTab:CreateToggle({Name="Lower water detail",CurrentValue=true,
    Callback=function(v) opts.water=v;refresh() end})
  local function hideHUD()
    if activeHUD then
      pcall(function() activeHUD:Destroy() end)
      activeHUD=nil
      hudText=nil
    end
  end
  perfTab:CreateSection("Monitor")
  perfTab:CreateToggle({Name="Show FPS / RAM overlay",CurrentValue=false,
    Callback=function(value)
      hideHUD()
      if not value then return end
      local pg=localPlayer:FindFirstChildOfClass("PlayerGui")
      if not pg then return end
      local existing=pg:FindFirstChild("VoidHubV4FPS")
      if existing then existing:Destroy() end
      local g=Instance.new("ScreenGui")
      g.Name="VoidHubV4FPS"
      g.ResetOnSpawn=false
      g.DisplayOrder=875
      g.Parent=pg
      local bg=Instance.new("Frame")
      bg.Name="FPSStats"
      bg.Size=UDim2.fromOffset(166,47)
      bg.Position=UDim2.new(1,-180,0,35)
      bg.BackgroundColor3=Color3.fromRGB(17,17,19)
      bg.BorderSizePixel=0
      bg.Parent=g
      local corner=Instance.new("UICorner")
      corner.CornerRadius=UDim.new(0,8)
      corner.Parent=bg
      hudText=Instance.new("TextLabel")
      hudText.Size=UDim2.new(1,-12,1,-8)
      hudText.Position=UDim2.fromOffset(6,4)
      hudText.BackgroundTransparency=1
      hudText.TextColor3=Color3.fromRGB(244,244,245)
      hudText.Font=Enum.Font.GothamBold
      hudText.TextSize=11
      hudText.TextWrapped=true
      hudText.Text="FPS: ..." 
      hudText.Parent=bg
      activeHUD=g
    end})
  perfTab:CreateButton({Name="Re-scan current map visuals",
    Callback=function()
      if mode=="OFF" then f3t("V4 Performance","Choose a preset first.",2)
      else useMode(mode) end
    end})
  perfTab:CreateButton({Name="RESTORE ORIGINAL GRAPHICS",
    Callback=function()
      if modePicker and type(modePicker.Set)=="function" then
        modePicker:Set("OFF")
      else useMode("OFF") end
    end})
  frameConnection=RunService.RenderStepped:Connect(function(dt)
    if not enabled then return end
    sampleFrames+=1
    sampleSeconds+=math.max(dt,0)
    if sampleSeconds<1.8 then return end
    fps=math.floor(sampleFrames/math.max(sampleSeconds,0.001)+0.5)
    sampleFrames=0
    sampleSeconds=0
    if os.clock()-statsLast>=5 then
      statsLast=os.clock()
      local ok,mb=pcall(function() return Stats:GetTotalMemoryUsageMb() end)
      if ok and type(mb)=="number" then ram=math.floor(mb+0.5) end
    end
    if hudText and hudText.Parent then
      hudText.Text="FPS  "..fps.."   |   RAM  "..ram.." MB\n"..mode
    end
    if summary and type(summary.Set)=="function" then
      summary:Set({Title="LIVE PERFORMANCE",
        Content="FPS: "..fps.."  |  RAM: "..ram.." MB\nGraphics: "..mode
          .."  |  Visual properties optimized: "..changed
          .."\nNetwork or server lag cannot be removed by local graphics settings."})
    end
  end)
  local function cleanup()
    if not enabled then return end
    enabled=false
    version+=1
    if watcher then watcher:Disconnect(); watcher=nil end
    if frameConnection then frameConnection:Disconnect(); frameConnection=nil end
    restore()
    hideHUD()
  end
  performanceEnv.__VOIDHUB_V4_PERFORMANCE_STOP=cleanup
  print("[VOID HUB V4 PERFORMANCE] FPS Booster / Anti-Lag controls mounted")
end

do -- Settings Tab
  local settingsTab = window:CreateTab("Settings", nil)
  settingsTab:CreateSection("Combat Settings")
  settingsTab:CreateSlider({
    Name = "PC Aura Speed", Range = { 1, 100 }, Increment = 1, Suffix = "% Speed",
    CurrentValue = 100, Flag = "AuraSpeedSlider",
    Callback = function(value44)
      _G.AuraSpeed = value44
      result2:Notify({ Title = "PC Aura Speed", Content = "Set to " .. value44 .. "%", Duration = 1 })
    end,
  })
  settingsTab:CreateSlider({
    Name = "PC Aura Range", Range = { 10, 50 }, Increment = 1, Suffix = " Studs",
    CurrentValue = 30, Flag = "RangeSlider",
    Callback = function(value45) _G.AuraRange = value45 end,
  })
  settingsTab:CreateSlider({
    Name = "Spam Carry Speed", Range = { 1, 100 }, Increment = 1, Suffix = "% Speed",
    CurrentValue = 100, Flag = "CarrySpeedSlider",
    Callback = function(value46)
      _G.CarrySpeed = value46
      result2:Notify({ Title = "Carry Speed", Content = "Set to " .. value46 .. "%", Duration = 1 })
    end,
  })
  settingsTab:CreateSection("Utilities")
  settingsTab:CreateParagraph({
    Title="V4 WINDOW CONTROLS",
    Content="Press LEFT CTRL to open or close the GUI. Drag the top or bottom bar to move it. SIZE cycles between 100%, 80%, and 65%. The floating V launcher stays available."
  })
  settingsTab:CreateButton({
    Name="UNLOAD SCRIPT  /  STOP VOIDHUB V4",
    Callback=function()
      unloadV4()
    end,
  })
  settingsTab:CreateButton({
    Name = "🔄 Rejoin Game",
    Callback = function()
      result2:Notify({ Title = "Rejoining", Content = "Teleporting to same game...", Duration = 2 })
      wait(1)
      teleportService:Teleport(game.PlaceId)
    end,
  })
end

--═══════════════════════════════════════════════════════════════════
-- STARTUP
--═══════════════════════════════════════════════════════════════════
-- V4 startup: do not send unsolicited loading messages to public chat.

result2:Notify({
  Title = "Loaded VoidHub V4",
  Content = "V4 loaded. Press LEFT CTRL or use the floating V button.",
  Duration = 6,
  Image = 4579527842,
})

print("VoidHub V4 loaded.")
