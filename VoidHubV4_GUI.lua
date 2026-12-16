-- VoidHub V4 / Native monochrome GUI. No Rayfield or third-party UI.
-- API compatibility for CreateTab/Button/Toggle/Input/Slider/Dropdown/ColorPicker.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local player=Players.LocalPlayer
local guiConnections={}
local activeToggles={}
local unloading=false
local unloadHandler=nil
local function trackSignal(signal,cb)
  local con=signal:Connect(cb)
  guiConnections[#guiConnections+1]=con
  return con
end
local old=player.PlayerGui:FindFirstChild("VoidHubV4Main")
if old then old:Destroy() end
local BLACK=Color3.fromRGB(12,12,13)
local PANEL=Color3.fromRGB(20,20,22)
local SOFT=Color3.fromRGB(30,30,33)
local BORDER=Color3.fromRGB(66,66,70)
local WHITE=Color3.fromRGB(246,246,248)
local MUTED=Color3.fromRGB(172,172,176)
local gui=Instance.new("ScreenGui")
gui.Name="VoidHubV4Main"
gui.DisplayOrder=850
gui.IgnoreGuiInset=false
gui.ResetOnSpawn=false
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=player:WaitForChild("PlayerGui")
local function corner(obj,r)
  local c=Instance.new("UICorner")
  c.CornerRadius=UDim.new(0,r or 8)
  c.Parent=obj
end
local function stroke(obj,c,th)
  local st=Instance.new("UIStroke")
  st.Color=c or BORDER
  st.Thickness=th or 1
  st.Transparency=0.35
  st.Parent=obj
end
local function el(cl,par,name)
  local obj=Instance.new(cl)
  obj.Name=name or cl
  if obj:IsA("GuiObject") then
    obj.BorderSizePixel=0
  end
  obj.Parent=par
  return obj
end
local function label(par,body,sz,color,bold)
  local t=el("TextLabel",par,"Label")
  t.BackgroundTransparency=1
  t.Text=tostring(body or "")
  t.Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham
  t.TextColor3=color or WHITE
  t.TextSize=sz or 12
  t.TextWrapped=true
  t.TextXAlignment=Enum.TextXAlignment.Left
  t.TextYAlignment=Enum.TextYAlignment.Center
  return t
end
local function btn(par,body)
  local b=el("TextButton",par,"Button")
  b.BackgroundColor3=SOFT
  b.TextColor3=WHITE
  b.Font=Enum.Font.GothamSemibold
  b.TextSize=12
  b.TextWrapped=true
  b.Text=tostring(body or "")
  b.AutoButtonColor=true
  corner(b,7)
  stroke(b)
  return b
end
local function call(fn,...)
  if type(fn)~="function" then return end
  local ok,err=pcall(fn,...)
  if not ok then warn("[VoidHub V4 GUI] "..tostring(err)) end
end
local function mkList(parent,pad)
  local list=el("UIListLayout",parent,"List")
  list.SortOrder=Enum.SortOrder.LayoutOrder
  list.Padding=UDim.new(0,pad or 8)
  local p=el("UIPadding",parent,"Padding")
  p.PaddingLeft=UDim.new(0,10)
  p.PaddingRight=UDim.new(0,10)
  p.PaddingTop=UDim.new(0,10)
  p.PaddingBottom=UDim.new(0,12)
  return list
end
-- V4 ECLIPSE R11: redesigned monochrome shell, polished spacing and clear navigation.
-- Full version is separate from V3's existing ScreenGui and gameplay scripts.
local container=el("Frame",gui,"Window")
container.AnchorPoint=Vector2.new(0.5,0.5)
container.Position=UDim2.fromScale(0.5,0.5)
container.Size=UDim2.fromOffset(790,535)
container.BackgroundColor3=Color3.fromRGB(9,10,12)
corner(container,15)
stroke(container,Color3.fromRGB(183,187,198),1.25)
local shellGradient=Instance.new("UIGradient")
shellGradient.Rotation=18
shellGradient.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,Color3.fromRGB(20,21,27)),
  ColorSequenceKeypoint.new(0.52,Color3.fromRGB(9,10,13)),
  ColorSequenceKeypoint.new(1,Color3.fromRGB(17,18,23))
})
shellGradient.Parent=container
local scale=el("UIScale",container,"ResponsiveScale")
local userScale=1
local clampToScreen
local function responsive()
  local camera=workspace.CurrentCamera
  if not camera then return end
  local size=camera.ViewportSize
  scale.Scale=math.clamp(math.min((size.X-18)/790,(size.Y-28)/535,1),0.30,1)*userScale
  if clampToScreen then clampToScreen() end
end
-- Center-anchored bounds: always keep the top and bottom drag handles reachable,
-- even after a resize or a previous offscreen placement.
clampToScreen=function()
  local cam=workspace.CurrentCamera
  if not cam then return end
  local view=cam.ViewportSize
  if view.X<20 or view.Y<20 then return end
  local sx=container.Size.X.Offset*scale.Scale
  local sy=container.Size.Y.Offset*scale.Scale
  local maxHalfX=math.max(0,(view.X-18)/2)
  local maxHalfY=math.max(0,(view.Y-40)/2)
  local halfX=math.min(sx*0.5,maxHalfX)
  local halfY=math.min(sy*0.5,maxHalfY)
  local left=halfX+8
  local right=math.max(left,view.X-halfX-8)
  local topEdge=halfY+24
  local bottom=math.max(topEdge,view.Y-halfY-8)
  local pos=container.Position
  local x=pos.X.Scale*view.X+pos.X.Offset
  local y=pos.Y.Scale*view.Y+pos.Y.Offset
  container.Position=UDim2.fromOffset(
    math.clamp(x,left,right),math.clamp(y,topEdge,bottom))
end
responsive()
local camera=workspace.CurrentCamera
if camera then
  trackSignal(camera:GetPropertyChangedSignal("ViewportSize"),responsive)
end

local top=el("Frame",container,"Topbar")
top.Size=UDim2.new(1,0,0,67)
top.BackgroundColor3=Color3.fromRGB(20,20,23)
corner(top,15)
local upperAccent=el("Frame",top,"SilverEdge")
upperAccent.Position=UDim2.fromOffset(16,1)
upperAccent.Size=UDim2.new(1,-32,0,2)
upperAccent.BackgroundColor3=Color3.fromRGB(210,210,218)
corner(upperAccent,2)
local glow=Instance.new("UIGradient")
glow.Color=ColorSequence.new(Color3.fromRGB(90,90,98),Color3.fromRGB(246,246,253))
glow.Offset=Vector2.new(-1,0)
glow.Parent=upperAccent
pcall(function()
  TweenService:Create(glow,TweenInfo.new(4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Offset=Vector2.new(1,0)}):Play()
end)
local logo=btn(top,"V")
logo.Name="VoidHubLogo"
logo.Position=UDim2.fromOffset(15,16)
logo.Size=UDim2.fromOffset(35,35)
logo.BackgroundColor3=WHITE
logo.TextColor3=BLACK
logo.TextSize=18
local title=label(top,"VOIDHUB",19,WHITE,true)
title.Position=UDim2.fromOffset(61,13)
title.Size=UDim2.fromOffset(200,27)
local version=label(top,"V 4 . 0    /    E C L I P S E",10,MUTED,true)
version.Position=UDim2.fromOffset(62,37)
version.Size=UDim2.fromOffset(265,18)
local build=label(top,"●  PRIVATE  /  V4",10,WHITE,true)
build.Position=UDim2.new(1,-346,0,20)
build.Size=UDim2.fromOffset(104,27)
build.TextXAlignment=Enum.TextXAlignment.Right
local resize=btn(top,"SIZE")
resize.Name="CompactSize"
resize.Position=UDim2.new(1,-155,0,17)
resize.Size=UDim2.fromOffset(59,32)
resize.TextSize=10
resize.Activated:Connect(function()
  if userScale>0.9 then userScale=0.80
  elseif userScale>0.70 then userScale=0.65
  else userScale=1 end
  responsive()
  resize.Text=userScale==1 and "SIZE" or (tostring(math.floor(userScale*100)).."%")
end)
local minimize=btn(top,"—")
minimize.Name="MinimizeWindow"
minimize.Position=UDim2.new(1,-87,0,17)
minimize.Size=UDim2.fromOffset(31,32)
local close=btn(top,"×")
close.Name="CloseWindow"
close.Position=UDim2.new(1,-47,0,17)
close.Size=UDim2.fromOffset(31,32)
close.TextSize=19

local quick=el("Frame",container,"V4QuickNavigation")
quick.BackgroundColor3=Color3.fromRGB(24,24,27)
quick.Position=UDim2.fromOffset(12,76)
quick.Size=UDim2.new(1,-24,0,41)
corner(quick,9)
local quickButtons={}
for i,entry in ipairs({
  {"PVP","PVP"},
  {"DEFENSE","Defense"},
  {"MOVEMENT","Movement"},
  {"VISUALS","Visuals"}
}) do
  local b=btn(quick,entry[1])
  b.Name="Quick_"..entry[2]
  b.Position=UDim2.new((i-1)/4,5,0,5)
  b.Size=UDim2.new(0.25,-10,1,-10)
  b.TextSize=11
  b.BackgroundColor3=Color3.fromRGB(36,36,40)
  quickButtons[#quickButtons+1]={name=entry[2],button=b}
end

local nav=el("Frame",container,"NavigationDock")
nav.Position=UDim2.fromOffset(12,125)
nav.Size=UDim2.new(0,173,1,-166)
nav.BackgroundColor3=Color3.fromRGB(21,21,24)
corner(nav,9)
stroke(nav,BORDER,0.7)
local navigationHeading=label(nav,"SECTIONS  /  SEARCH",11,WHITE,true)
navigationHeading.Position=UDim2.fromOffset(13,9)
navigationHeading.Size=UDim2.new(1,-26,0,21)
local navSearch=el("TextBox",nav,"FindSection")
navSearch.Position=UDim2.fromOffset(9,36)
navSearch.Size=UDim2.new(1,-18,0,33)
navSearch.BackgroundColor3=Color3.fromRGB(34,34,37)
navSearch.TextColor3=WHITE
navSearch.PlaceholderColor3=MUTED
navSearch.PlaceholderText="Search controls..."
navSearch.Text=""
navSearch.ClearTextOnFocus=false
navSearch.TextSize=11
navSearch.Font=Enum.Font.Gotham
navSearch.TextXAlignment=Enum.TextXAlignment.Left
corner(navSearch,7)
stroke(navSearch,BORDER,0.7)
local side=el("ScrollingFrame",nav,"Navigation")
side.Position=UDim2.fromOffset(3,75)
side.Size=UDim2.new(1,-6,1,-105)
side.BackgroundTransparency=1
side.ScrollBarThickness=3
side.ScrollBarImageColor3=MUTED
side.CanvasSize=UDim2.fromOffset(0,0)
side.AutomaticCanvasSize=Enum.AutomaticSize.Y
local navList=mkList(side,6)
local navFooter=label(nav,"PVP  •  DEFENSE  •  MOVE  •  VISUALS",9,MUTED,true)
navFooter.Position=UDim2.new(0,13,1,-26)
navFooter.Size=UDim2.new(1,-26,0,18)
navFooter.Text="V4   •   LEFT CTRL  TO TOGGLE"

local content=el("Frame",container,"Content")
content.Position=UDim2.fromOffset(193,125)
content.Size=UDim2.new(1,-205,1,-166)
content.BackgroundTransparency=1
local minimized=false
local navExpanded=true
local navToggle=btn(top,"☰ NAV")
navToggle.Name="ToggleSidebar"
navToggle.Position=UDim2.new(1,-237,0,17)
navToggle.Size=UDim2.fromOffset(65,32)
navToggle.TextSize=11
local function setNavigation(on)
  navExpanded=on==true
  nav.Visible=navExpanded and not minimized
  navToggle.Text=navExpanded and "☰ NAV" or "☰ OPEN"
  if navExpanded then
    content.Position=UDim2.fromOffset(193,125)
    content.Size=UDim2.new(1,-205,1,-166)
  else
    content.Position=UDim2.fromOffset(12,125)
    content.Size=UDim2.new(1,-24,1,-166)
  end
end
navToggle.Activated:Connect(function() setNavigation(not navExpanded) end)
local banner=el("Frame",content,"CurrentTab")
banner.Size=UDim2.new(1,0,0,49)
banner.BackgroundColor3=Color3.fromRGB(29,29,33)
corner(banner,9)
stroke(banner,BORDER,0.7)
local bannerLabel=label(banner,"V4   /   CONTROL CENTER",14,WHITE,true)
bannerLabel.Position=UDim2.fromOffset(13,6)
bannerLabel.Size=UDim2.new(1,-24,0,25)
local bannerInfo=label(banner,"SELECT A SECTION  /  VOIDHUB V4",10,MUTED)
bannerInfo.Position=UDim2.fromOffset(14,30)
bannerInfo.Size=UDim2.new(1,-28,0,14)
local footer=el("Frame",container,"StatusFooter")
footer.Position=UDim2.new(0,12,1,-34)
footer.Size=UDim2.new(1,-24,0,24)
footer.BackgroundColor3=Color3.fromRGB(23,23,27)
corner(footer,7)
local footerLabel=label(footer,"⋮⋮  V4 ECLIPSE   •   DRAG TO MOVE   •   LEFT CTRL",10,MUTED,true)
footerLabel.Position=UDim2.fromOffset(9,0)
footerLabel.Size=UDim2.new(1,-18,1,0)
footer.Name="BottomDragHandle"
footer.Active=true
footerLabel.Active=true
local tabs={}
local categoryTabs={}
local current=nil
local dragging=false
local dragStart=nil
local dragPosition=nil
local function paintNavigation()
  for _,item in ipairs(tabs) do
    local selected=(item==current)
    item.button.BackgroundColor3=selected and WHITE or SOFT
    item.button.TextColor3=selected and BLACK or WHITE
    if item.leftIndicator then item.leftIndicator.BackgroundColor3=selected and WHITE or BORDER end
  end
  for _,item in ipairs(quickButtons) do
    local selected=current and current.title==item.name
    item.button.BackgroundColor3=selected and WHITE or Color3.fromRGB(36,36,40)
    item.button.TextColor3=selected and BLACK or WHITE
  end
end
local function selectTab(tab)
  if not tab or not tab.page then return end
  if current and current.page then current.page.Visible=false end
  current=tab
  tab.page.Visible=true
  bannerLabel.Text=string.upper(tab.title)
  bannerInfo.Text="VOIDHUB V4  /  "..tostring(#tab.page:GetChildren()).." CONTROLS & SECTIONS"
  footerLabel.Text="⋮⋮  V4 ECLIPSE  /  "..string.upper(tab.title).."   •   LEFT CTRL"
  paintNavigation()
end
local function selectByName(name)
  for _,tab in ipairs(tabs) do
    if tab.title==name then selectTab(tab); return end
  end
end
for _,item in ipairs(quickButtons) do
  item.button.Activated:Connect(function() selectByName(item.name) end)
end
-- Fast feature-name search. Collapsed groups expand only for matching queries.
-- Search terms are cached per group to avoid scanning hundreds of UI descendants.
local searchRevision=0
local function applyGroupView(group,match,forceOpen)
  group.frame.Visible=match
  group.body.Visible=forceOpen or group.expanded
  group.header.Text=(group.body.Visible and "▾  " or "▸  ")..group.name:upper()
end
navSearch:GetPropertyChangedSignal("Text"):Connect(function()
  searchRevision+=1
  local revision=searchRevision
  task.delay(0.16,function()
    if revision~=searchRevision or not gui.Parent then return end
    local query=navSearch.Text:lower():gsub("^%s+",""):gsub("%s+$","")
    local firstMatch=nil
    for _,cat in ipairs(tabs) do
      local matchingCategory=query~="" and cat.title:lower():find(query,1,true)~=nil
      local hasMatches=query==""
      for _,group in ipairs(cat.groups or {}) do
        local match=query=="" or matchingCategory
          or group.keywords:find(query,1,true)~=nil
        if match then hasMatches=true end
        applyGroupView(group,match,query~="" and match)
      end
      cat.button.Visible=hasMatches
      if hasMatches and not firstMatch then firstMatch=cat end
    end
    if query~="" and firstMatch then
      selectTab(firstMatch)
    elseif query=="" and current then
      paintNavigation()
    end
  end)
end)

local dragInputType=nil
local function bindWindowDrag(handle)
  handle.Active=true
  handle.InputBegan:Connect(function(input)
    if unloading then return end
    if input.UserInputType==Enum.UserInputType.MouseButton1
      or input.UserInputType==Enum.UserInputType.Touch then
      dragging=true
      dragInputType=input.UserInputType
      dragStart=input.Position
      dragPosition=container.Position
    end
  end)
end
bindWindowDrag(top)
bindWindowDrag(footer)
bindWindowDrag(footerLabel)
trackSignal(UIS.InputChanged,function(input)
  if not gui.Parent or not dragging or not dragStart or not dragPosition then return end
  if dragInputType==Enum.UserInputType.Touch then
    if input.UserInputType~=Enum.UserInputType.Touch then return end
  elseif input.UserInputType~=Enum.UserInputType.MouseMovement then
    return
  end
  local dx=input.Position.X-dragStart.X
  local dy=input.Position.Y-dragStart.Y
  container.Position=UDim2.new(
    dragPosition.X.Scale,dragPosition.X.Offset+dx,
    dragPosition.Y.Scale,dragPosition.Y.Offset+dy)
  clampToScreen()
end)
trackSignal(UIS.InputEnded,function(input)
  if dragging and (input.UserInputType==dragInputType
    or (dragInputType==Enum.UserInputType.MouseButton1
      and input.UserInputType==Enum.UserInputType.MouseButton1)) then
    dragging=false
    dragInputType=nil
    clampToScreen()
  end
end)
local function setMinimized(state)
  minimized=state
  nav.Visible=navExpanded and not state
  content.Visible=not state
  quick.Visible=not state
  footer.Visible=not state
  container.Size=state and UDim2.fromOffset(790,67) or UDim2.fromOffset(790,535)
  minimize.Text=state and "+" or "—"
  task.defer(clampToScreen)
end
minimize.Activated:Connect(function() setMinimized(not minimized) end)
-- Persistent, draggable V dock. A tap opens/closes the window;
-- dragging it does not change the toggle state.
local restore=btn(gui,"V")
restore.Name="VoidHubV4FloatingLauncher"
restore.Size=UDim2.fromOffset(46,46)
restore.AnchorPoint=Vector2.new(1,1)
restore.Position=UDim2.new(1,-12,1,-12)
restore.BackgroundColor3=WHITE
restore.TextColor3=BLACK
restore.TextSize=23
restore.ZIndex=100
restore.Visible=true
corner(restore,12)
local floatRing=Instance.new("UIStroke")
floatRing.Thickness=1.5
floatRing.Color=Color3.fromRGB(183,183,195)
floatRing.Transparency=0.1
floatRing.Parent=restore
local dragV=false
local draggedV=false
local started=nil
local positionBefore=nil
restore.InputBegan:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1
    or input.UserInputType==Enum.UserInputType.Touch then
    dragV=true
    draggedV=false
    started=input.Position
    positionBefore=restore.Position
  end
end)
trackSignal(UIS.InputChanged,function(input)
  if not gui.Parent or not dragV or not started then return end
  if input.UserInputType~=Enum.UserInputType.MouseMovement
    and input.UserInputType~=Enum.UserInputType.Touch then return end
  local d=input.Position-started
  if d.Magnitude>8 then draggedV=true end
  if draggedV then
    restore.Position=UDim2.new(positionBefore.X.Scale,positionBefore.X.Offset+d.X,
      positionBefore.Y.Scale,positionBefore.Y.Offset+d.Y)
  end
end)
trackSignal(UIS.InputEnded,function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1
    or input.UserInputType==Enum.UserInputType.Touch then
    dragV=false
  end
end)
local function toggleMain(visible)
  container.Visible=visible
  if visible and minimized then setMinimized(false) end
  if visible then task.defer(clampToScreen) end
end
close.Activated:Connect(function()
  toggleMain(false)
end)
restore.Activated:Connect(function()
  if draggedV then draggedV=false; return end
  toggleMain(not container.Visible)
end)

logo.Activated:Connect(function()
  if tabs[1] then selectTab(tabs[1]) end
end)
trackSignal(UIS.InputBegan,function(input,processed)
  if processed or not gui.Parent or unloading then return end
  if input.KeyCode==Enum.KeyCode.LeftControl and not UIS:GetFocusedTextBox() then
    toggleMain(not container.Visible)
  end
end)

local function sectionFrame(page,name,height)
  local block=el("Frame",page,name or "Control")
  -- Monotonic layout order: headings/toggles remain in the exact order they
  -- were authored, instead of overlapping or sorting by duplicate names.
  local nextOrder=(page:GetAttribute("V4ControlOrder") or 0)+1
  page:SetAttribute("V4ControlOrder",nextOrder)
  block.LayoutOrder=nextOrder*10
  block.Size=UDim2.new(1,0,0,height)
  block.BackgroundColor3=PANEL
  corner(block,9)
  stroke(block)
  block.ClipsDescendants=false
  return block
end
local function addPageItem(page,height)
  local block=sectionFrame(page,height)
  return block
end
local function mkPageItem(page,height)
  return sectionFrame(page,"Control",height)
end
local function titleIn(block,titleText,topY)
  local a=label(block,titleText,12,WHITE,true)
  a.Position=UDim2.fromOffset(13,topY or 6)
  a.Size=UDim2.new(1,-26,0,29)
  return a
end
local W={}
function W:SetUnloadHandler(fn)
  if type(fn)=="function" then unloadHandler=fn end
end
-- This stops V4-native modules and active GUI toggles before removing the
-- window; it also disconnects all keyboard/drag/slider listeners.
function W:Unload()
  if unloading then return end
  unloading=true
  for i=#activeToggles,1,-1 do
    local item=activeToggles[i]
    if item and type(item.Get)=="function" and type(item.Set)=="function" then
      local ok,isOn=pcall(function() return item:Get() end)
      if ok and isOn then pcall(function() item:Set(false) end) end
    end
  end
  if type(unloadHandler)=="function" then
    local ok,reason=pcall(unloadHandler)
    if not ok then warn("[VOIDHUB V4 UNLOAD] Session cleanup: "..tostring(reason)) end
  end
  for _,link in ipairs(guiConnections) do
    pcall(function() link:Disconnect() end)
  end
  table.clear(guiConnections)
  table.clear(activeToggles)
  if gui.Parent then gui:Destroy() end
  print("[VOIDHUB V4] Unload finished. Run original V4 loader to restart.")
end
function W:Notify(arg)
  if unloading or not gui.Parent then return end
  arg=type(arg)=="table" and arg or {Title="VoidHub V4",Content=tostring(arg)}
  local toast=el("Frame",gui,"Toast")
  toast.AnchorPoint=Vector2.new(1,1)
  toast.Position=UDim2.new(1,-14,1,-14)
  toast.Size=UDim2.fromOffset(330,79)
  toast.BackgroundColor3=WHITE
  corner(toast,9)
  stroke(toast,Color3.fromRGB(25,25,25))
  local ttl=label(toast,tostring(arg.Title or "VoidHub V4"),12,BLACK,true)
  ttl.Position=UDim2.fromOffset(12,7)
  ttl.Size=UDim2.new(1,-24,0,20)
  local body=label(toast,tostring(arg.Content or ""),11,BLACK)
  body.Position=UDim2.fromOffset(12,27)
  body.Size=UDim2.new(1,-24,0,47)
  task.delay(math.clamp(tonumber(arg.Duration) or 3,1,12),function()
    if toast.Parent then toast:Destroy() end
  end)
end
function W:CreateWindow(opts)
  if type(opts)=="table" and type(opts.Name)=="string" then
    title.Text="VOIDHUB"
    version.Text="V 4 . 0    /    E C L I P S E"
  end
  return W
end
-- Map the old implementation's module tabs into precisely FOUR top-level
-- pages. All callbacks remain attached to the original feature controls.
local aliasToCategory={
  ["Visuals & HP"]="Visuals",
  ["PVP & Requests"]="PVP",
  ["Combat & Defense"]="Defense",
  ["Movement"]="Movement",
  ["Player Lists"]="Defense",
  ["Keybinds"]="Visuals",
  ["Chat Commands"]="PVP",
  ["Auto Target"]="PVP",
  ["Bot Tools"]="PVP",
  ["Performance"]="Visuals",
  ["Settings"]="Visuals",
  ["PVP"]="PVP",["Defense"]="Defense",["Visuals"]="Visuals"
}
local categoryOrder={PVP=1,Defense=2,Movement=3,Visuals=4}
function W:CreateTab(name,icon)
  local origin=tostring(name or "Tools")
  local category=aliasToCategory[origin] or "Visuals"
  local rootTab=categoryTabs[category]
  if not rootTab then
    rootTab={title=category,groups={}}
    local button=btn(side,"  "..category:upper())
    button.Size=UDim2.new(1,0,0,38)
    button.TextXAlignment=Enum.TextXAlignment.Left
    button.TextSize=12
    button.TextWrapped=false
    button.Name="Tab_"..category
    button.LayoutOrder=categoryOrder[category]
    local activeRail=el("Frame",button,"ActiveRail")
    activeRail.Position=UDim2.fromOffset(2,7)
    activeRail.Size=UDim2.fromOffset(3,24)
    activeRail.BackgroundColor3=BORDER
    corner(activeRail,3)
    rootTab.leftIndicator=activeRail
    rootTab.button=button
    local rootPage=el("ScrollingFrame",content,"Page_"..category)
    rootPage.Size=UDim2.new(1,0,1,-56)
    rootPage.Position=UDim2.fromOffset(0,56)
    rootPage.BackgroundTransparency=1
    rootPage.ScrollBarThickness=4
    rootPage.ScrollBarImageColor3=MUTED
    rootPage.CanvasSize=UDim2.fromOffset(0,0)
    rootPage.AutomaticCanvasSize=Enum.AutomaticSize.Y
    rootPage.Visible=false
    mkList(rootPage,8)
    rootTab.page=rootPage
    categoryTabs[category]=rootTab
    tabs[#tabs+1]=rootTab
    button.Activated:Connect(function() selectTab(rootTab) end)
    if category=="PVP" or #tabs==1 then selectTab(rootTab) end
  end
  -- A collapsible subcategory for each legacy tab, not another navigation tab.
  local groupFrame=el("Frame",rootTab.page,"Group_"..origin:gsub("[^%w]",""))
  groupFrame.BackgroundColor3=Color3.fromRGB(21,21,24)
  groupFrame.Size=UDim2.new(1,0,0,0)
  groupFrame.AutomaticSize=Enum.AutomaticSize.Y
  groupFrame.LayoutOrder=#rootTab.groups+1
  corner(groupFrame,9)
  stroke(groupFrame,BORDER,0.8)
  local groupLayout=el("UIListLayout",groupFrame,"GroupStack")
  groupLayout.SortOrder=Enum.SortOrder.LayoutOrder
  groupLayout.Padding=UDim.new(0,0)
  local groupHeader=btn(groupFrame,"")
  groupHeader.Name="Open_"..origin:gsub("[^%w]","")
  groupHeader.Size=UDim2.new(1,0,0,42)
  groupHeader.TextXAlignment=Enum.TextXAlignment.Left
  groupHeader.TextSize=12
  groupHeader.BackgroundColor3=Color3.fromRGB(34,34,38)
  groupHeader.LayoutOrder=1
  local page=el("Frame",groupFrame,"Controls")
  page.Size=UDim2.new(1,0,0,0)
  page.AutomaticSize=Enum.AutomaticSize.Y
  page.BackgroundTransparency=1
  page.LayoutOrder=2
  mkList(page,8)
  local g={name=origin,frame=groupFrame,body=page,header=groupHeader,
    expanded=#rootTab.groups==0,keywords=origin:lower()}
  rootTab.groups[#rootTab.groups+1]=g
  local function addKeyword(value)
    if value~=nil then
      g.keywords=g.keywords.." "..tostring(value):lower()
    end
  end
  groupHeader.Activated:Connect(function()
    g.expanded=not g.expanded
    applyGroupView(g,true,g.expanded)
  end)
  applyGroupView(g,true,g.expanded)
  local tab={title=origin,page=page,root=rootTab,group=g}

  function tab:CreateSection(heading)
    addKeyword(heading)
    local holder=sectionFrame(page,"Section",34)
    holder.BackgroundColor3=Color3.fromRGB(34,34,37)
    local t=titleIn(holder,"  "..tostring(heading or ""):upper(),2)
    t.TextColor3=WHITE
    t.TextSize=11
    return holder
  end
  function tab:CreateButton(opts)
    addKeyword(opts.Name)
    local holder=mkPageItem(page,48)
    local b=btn(holder,opts.Name)
    b.Position=UDim2.fromOffset(9,6)
    b.Size=UDim2.new(1,-18,1,-12)
    b.Activated:Connect(function() call(opts.Callback) end)
    return {Set=function(self,val) if type(val)=="string" then b.Text=val end end}
  end
  function tab:CreateToggle(opts)
    addKeyword(opts.Name)
    local holder=mkPageItem(page,50)
    local t=titleIn(holder,tostring(opts.Name or "Toggle"),11)
    t.Size=UDim2.new(1,-120,0,29)
    local b=btn(holder,"OFF")
    b.Name=tostring(opts.Flag or opts.Name or "Toggle")
    b.Position=UDim2.new(1,-101,0,9)
    b.Size=UDim2.fromOffset(91,33)
    local state=not not opts.CurrentValue
    local function paint()
      b.Text=state and "ON" or "OFF"
      b.BackgroundColor3=state and WHITE or SOFT
      b.TextColor3=state and BLACK or WHITE
    end
    local ref={}
    function ref:Set(v)
      local nextState=not not v
      if state~=nextState then
        state=nextState
        paint()
        call(opts.Callback,state)
      else paint() end
    end
    function ref:Get() return state end
    b.Activated:Connect(function() ref:Set(not state) end)
    paint()
    activeToggles[#activeToggles+1]=ref
    return ref
  end
  function tab:CreateParagraph(opts)
    addKeyword(opts.Title)
    local holder=mkPageItem(page,87)
    holder.BackgroundColor3=Color3.fromRGB(24,24,26)
    local a=titleIn(holder,tostring(opts.Title or "Information"),4)
    local desc=label(holder,tostring(opts.Content or ""),11,MUTED)
    desc.Position=UDim2.fromOffset(13,31)
    desc.Size=UDim2.new(1,-26,1,-38)
    desc.TextYAlignment=Enum.TextYAlignment.Top
    desc.TextWrapped=true
    local r={}
    function r:Set(values)
      if type(values)=="table" then
        a.Text=tostring(values.Title or a.Text)
        desc.Text=tostring(values.Content or desc.Text)
      end
    end
    return r
  end
  function tab:CreateLabel(value)
    return self:CreateParagraph({Title="NOTE",Content=tostring(value)})
  end
  function tab:CreateInput(opts)
    addKeyword(opts.Name)
    local holder=mkPageItem(page,81)
    local a=titleIn(holder,tostring(opts.Name or "Input"),4)
    local input=el("TextBox",holder,"Field")
    input.Position=UDim2.fromOffset(12,35)
    input.Size=UDim2.new(1,-24,0,34)
    input.BackgroundColor3=SOFT
    input.TextColor3=WHITE
    input.PlaceholderColor3=MUTED
    input.PlaceholderText=tostring(opts.PlaceholderText or "")
    input.Text=tostring(opts.CurrentValue or "")
    input.ClearTextOnFocus=false
    input.Font=Enum.Font.Gotham
    input.TextSize=12
    input.TextXAlignment=Enum.TextXAlignment.Left
    corner(input,7)
    stroke(input)
    input.FocusLost:Connect(function(enter)
      call(opts.Callback,input.Text)
      if opts.RemoveTextAfterFocusLost==true then input.Text="" end
    end)
    local ref={}
    function ref:Set(v)
      input.Text=tostring(v or "")
      call(opts.Callback,input.Text)
    end
    function ref:Get() return input.Text end
    return ref
  end
  function tab:CreateSlider(opts)
    addKeyword(opts.Name)
    local holder=mkPageItem(page,89)
    local minV=(opts.Range and tonumber(opts.Range[1])) or 0
    local maxV=(opts.Range and tonumber(opts.Range[2])) or 100
    local inc=tonumber(opts.Increment) or 1
    local value=math.clamp(tonumber(opts.CurrentValue) or minV,minV,maxV)
    local a=titleIn(holder,tostring(opts.Name or "Slider"),4)
    a.Size=UDim2.new(1,-110,0,30)
    local number=label(holder,"",12,WHITE,true)
    number.Position=UDim2.new(1,-100,0,4)
    number.Size=UDim2.fromOffset(90,30)
    number.TextXAlignment=Enum.TextXAlignment.Right
    local bar=btn(holder,"")
    bar.Name="SliderTrack"
    bar.Position=UDim2.fromOffset(14,50)
    bar.Size=UDim2.new(1,-28,0,16)
    bar.BackgroundColor3=Color3.fromRGB(70,70,73)
    local fill=el("Frame",bar,"Progress")
    fill.BackgroundColor3=WHITE
    fill.BorderSizePixel=0
    fill.Size=UDim2.fromScale(0.5,1)
    corner(fill,7)
    local function repaint()
      fill.Size=UDim2.fromScale(maxV==minV and 1 or (value-minV)/(maxV-minV),1)
      number.Text=tostring(math.floor(value*1000+0.5)/1000)..tostring(opts.Suffix or "")
    end
    local function apply(v)
      v=math.clamp(v,minV,maxV)
      v=math.floor((v-minV)/inc+0.5)*inc+minV
      value=math.floor(v*10000+0.5)/10000
      repaint()
      call(opts.Callback,value)
    end
    local dragging=false
    local function fromPoint(pos)
      if bar.AbsoluteSize.X<=0 then return end
      local portion=math.clamp((pos.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
      apply(minV+portion*(maxV-minV))
    end
    bar.InputBegan:Connect(function(input)
      if input.UserInputType==Enum.UserInputType.MouseButton1
        or input.UserInputType==Enum.UserInputType.Touch then
        dragging=true
        fromPoint(input.Position)
      end
    end)
    trackSignal(UIS.InputChanged,function(input)
      if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement
        or input.UserInputType==Enum.UserInputType.Touch) then
        fromPoint(input.Position)
      end
    end)
    trackSignal(UIS.InputEnded,function(input)
      if input.UserInputType==Enum.UserInputType.MouseButton1
        or input.UserInputType==Enum.UserInputType.Touch then dragging=false end
    end)
    repaint()
    local ref={}
    function ref:Set(v) if tonumber(v) then apply(tonumber(v)) end end
    function ref:Get() return value end
    return ref
  end
  function tab:CreateDropdown(opts)
    addKeyword(opts.Name)
    local holder=mkPageItem(page,78)
    local head=titleIn(holder,tostring(opts.Name or "Select"),4)
    local entries={}
    for _,v in ipairs(type(opts.Options)=="table" and opts.Options or {}) do
      entries[#entries+1]=tostring(v)
    end
    local curr=opts.CurrentOption
    if type(curr)=="table" then curr=curr[1] end
    local selected=tostring(curr or entries[1] or "Select")
    local b=btn(holder,selected.."  ▾")
    b.Position=UDim2.fromOffset(10,35)
    b.Size=UDim2.new(1,-20,0,32)
    local open=false
    local choices=el("ScrollingFrame",holder,"Choices")
    choices.Position=UDim2.fromOffset(10,72)
    choices.Size=UDim2.new(1,-20,0,0)
    choices.ScrollBarThickness=3
    choices.BackgroundColor3=SOFT
    choices.CanvasSize=UDim2.fromOffset(0,0)
    choices.AutomaticCanvasSize=Enum.AutomaticSize.Y
    choices.Visible=false
    corner(choices,7)
    local ll=mkList(choices,3)
    local function showChoices(v)
      open=v
      choices.Visible=v
      local extra=v and math.min(160,#entries*29+17) or 0
      holder.Size=UDim2.new(1,0,0,78+extra)
      choices.Size=UDim2.new(1,-20,0,extra)
    end
    local function rebuild()
      for _,c in ipairs(choices:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
      end
      for _,word in ipairs(entries) do
        local pick=btn(choices,word)
        pick.Size=UDim2.new(1,0,0,27)
        pick.TextXAlignment=Enum.TextXAlignment.Left
        pick.Activated:Connect(function()
          selected=word
          b.Text=word.."  ▾"
          showChoices(false)
          call(opts.Callback,{word})
        end)
      end
    end
    b.Activated:Connect(function()
      if #entries==0 then return end
      if not open then rebuild() end
      showChoices(not open)
    end)
    local ref={}
    function ref:Set(newValue)
      if type(newValue)=="table" then
        if #newValue>1 then
          entries={}
          for _,v in ipairs(newValue) do entries[#entries+1]=tostring(v) end
          selected=entries[1] or "Select"
          b.Text=selected.."  ▾"
          showChoices(false)
          return
        elseif #newValue==1 then newValue=newValue[1] end
      end
      selected=tostring(newValue or "")
      b.Text=selected.."  ▾"
      showChoices(false)
      call(opts.Callback,{selected})
    end
    return ref
  end
  function tab:CreateColorPicker(opts)
    addKeyword(opts.Name)
    local colors={Color3.fromRGB(255,255,255),Color3.fromRGB(210,210,210),
      Color3.fromRGB(160,160,160),Color3.fromRGB(110,110,110),
      Color3.fromRGB(65,65,65),Color3.fromRGB(18,18,18)}
    local holder=mkPageItem(page,62)
    local a=titleIn(holder,tostring(opts.Name or "Color"),12)
    a.Size=UDim2.new(1,-260,0,30)
    for i,c in ipairs(colors) do
      local swatch=btn(holder,"")
      swatch.Name="Swatch"..i
      swatch.Size=UDim2.fromOffset(28,28)
      swatch.Position=UDim2.new(1,-(35*(#colors-i+1)),0,17)
      swatch.BackgroundColor3=c
      swatch.Activated:Connect(function() call(opts.Callback,c) end)
    end
    local ref={}
    function ref:Set(c) if typeof(c)=="Color3" then call(opts.Callback,c) end end
    return ref
  end
  return tab
end
return W
