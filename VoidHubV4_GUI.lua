-- VoidHub V4 / Native monochrome GUI. No Rayfield or third-party UI.
-- API compatibility for CreateTab/Button/Toggle/Input/Slider/Dropdown/ColorPicker.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local player=Players.LocalPlayer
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
local container=el("Frame",gui,"Window")
container.AnchorPoint=Vector2.new(0.5,0.5)
container.Position=UDim2.fromScale(0.5,0.5)
container.Size=UDim2.fromOffset(765,505)
container.BackgroundColor3=BLACK
corner(container,13)
stroke(container,Color3.fromRGB(130,130,134))
local rootScale=el("UIScale",container,"ResponsiveScale")
local function responsive()
  local camera=workspace.CurrentCamera
  if not camera then return end
  local v=camera.ViewportSize
  rootScale.Scale=math.clamp(math.min((v.X-14)/765,(v.Y-35)/505,1),0.43,1)
end
responsive()
if workspace.CurrentCamera then
  workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(responsive)
end
local top=el("Frame",container,"Topbar")
top.Size=UDim2.new(1,0,0,58)
top.BackgroundColor3=Color3.fromRGB(18,18,19)
corner(top,12)
local title=label(top,"VOIDHUB",21,WHITE,true)
title.Position=UDim2.fromOffset(20,8)
title.Size=UDim2.fromOffset(220,25)
local version=label(top,"V4  /  NIGHTFALL MONO",10,MUTED,true)
version.Position=UDim2.fromOffset(21,34)
version.Size=UDim2.fromOffset(280,14)
local close=btn(top,"×")
close.Name="CloseWindow"
close.Size=UDim2.fromOffset(30,30)
close.Position=UDim2.new(1,-44,0,14)
local minimize=btn(top,"—")
minimize.Name="MinimizeWindow"
minimize.Size=UDim2.fromOffset(30,30)
minimize.Position=UDim2.new(1,-81,0,14)
local side=el("ScrollingFrame",container,"Navigation")
side.Position=UDim2.fromOffset(9,66)
side.Size=UDim2.new(0,185,1,-76)
side.BackgroundColor3=Color3.fromRGB(18,18,19)
side.ScrollBarThickness=3
side.ScrollBarImageColor3=Color3.fromRGB(142,142,147)
side.CanvasSize=UDim2.fromOffset(0,0)
side.AutomaticCanvasSize=Enum.AutomaticSize.Y
corner(side,9)
local navList=mkList(side,5)
local content=el("Frame",container,"Content")
content.Position=UDim2.fromOffset(202,66)
content.Size=UDim2.new(1,-213,1,-76)
content.BackgroundTransparency=1
local banner=el("Frame",content,"CurrentTab")
banner.Size=UDim2.new(1,0,0,43)
banner.BackgroundColor3=Color3.fromRGB(26,26,29)
corner(banner,8)
local bannerLabel=label(banner,"OVERVIEW",15,WHITE,true)
bannerLabel.Size=UDim2.new(1,-20,1,0)
bannerLabel.Position=UDim2.fromOffset(12,0)
local tabs={}
local current=nil
local minimized=false
local dragStart,dragPosition,dragging=nil,nil,false
top.InputBegan:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1
    or input.UserInputType==Enum.UserInputType.Touch then
    dragging=true
    dragStart=input.Position
    dragPosition=container.Position
  end
end)
UIS.InputChanged:Connect(function(input)
  if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement
    or input.UserInputType==Enum.UserInputType.Touch) and dragStart and dragPosition then
    local dx=input.Position.X-dragStart.X
    local dy=input.Position.Y-dragStart.Y
    container.Position=UDim2.new(
      dragPosition.X.Scale,dragPosition.X.Offset+dx,
      dragPosition.Y.Scale,dragPosition.Y.Offset+dy)
  end
end)
UIS.InputEnded:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1
    or input.UserInputType==Enum.UserInputType.Touch then dragging=false end
end)
local function selectTab(tab)
  if current and current.page then current.page.Visible=false end
  for _,item in ipairs(tabs) do
    item.button.BackgroundColor3=SOFT
    item.button.TextColor3=WHITE
  end
  current=tab
  tab.page.Visible=true
  tab.button.BackgroundColor3=WHITE
  tab.button.TextColor3=BLACK
  bannerLabel.Text=string.upper(tab.title)
end
close.Activated:Connect(function() gui.Enabled=not gui.Enabled end)
minimize.Activated:Connect(function()
  minimized=not minimized
  side.Visible=not minimized
  content.Visible=not minimized
  container.Size=minimized and UDim2.fromOffset(765,58) or UDim2.fromOffset(765,505)
end)
UIS.InputBegan:Connect(function(input,processed)
  if processed then return end
  if input.KeyCode==Enum.KeyCode.K and not UIS:GetFocusedTextBox() then
    gui.Enabled=not gui.Enabled
  end
end)
local function sectionFrame(page,name,height)
  local block=el("Frame",page,"Control")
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
function W:Notify(arg)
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
    version.Text="V4  /  BLACK & WHITE"
  end
  return W
end
function W:CreateTab(name,icon)
  local tab={title=tostring(name or "Tab")}
  local button=btn(side,tab.title:upper())
  button.Size=UDim2.new(1,0,0,34)
  button.TextXAlignment=Enum.TextXAlignment.Left
  button.TextSize=11
  button.TextWrapped=false
  button.Name="Tab_"..tab.title
  tab.button=button
  local page=el("ScrollingFrame",content,"Page_"..tab.title)
  page.Size=UDim2.new(1,0,1,-49)
  page.Position=UDim2.fromOffset(0,49)
  page.BackgroundTransparency=1
  page.ScrollBarThickness=4
  page.ScrollBarImageColor3=MUTED
  page.CanvasSize=UDim2.fromOffset(0,0)
  page.AutomaticCanvasSize=Enum.AutomaticSize.Y
  page.Visible=false
  local layout=mkList(page,8)
  table.insert(tabs,tab)
  tab.page=page
  button.Activated:Connect(function() selectTab(tab) end)
  function tab:CreateSection(heading)
    local holder=sectionFrame(page,"Section",33)
    holder.BackgroundColor3=Color3.fromRGB(34,34,37)
    local t=titleIn(holder,"  "..tostring(heading or ""):upper(),2)
    t.TextColor3=WHITE
    t.TextSize=11
    return holder
  end
  function tab:CreateButton(opts)
    local holder=mkPageItem(page,48)
    local b=btn(holder,opts.Name)
    b.Position=UDim2.fromOffset(9,6)
    b.Size=UDim2.new(1,-18,1,-12)
    b.Activated:Connect(function() call(opts.Callback) end)
    return {Set=function(self,val) if type(val)=="string" then b.Text=val end end}
  end
  function tab:CreateToggle(opts)
    local holder=mkPageItem(page,51)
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
    return ref
  end
  function tab:CreateParagraph(opts)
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
    UIS.InputChanged:Connect(function(input)
      if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement
        or input.UserInputType==Enum.UserInputType.Touch) then
        fromPoint(input.Position)
      end
    end)
    UIS.InputEnded:Connect(function(input)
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
    local colors={Color3.fromRGB(245,245,245),Color3.fromRGB(175,175,175),
      Color3.fromRGB(80,80,80),Color3.fromRGB(20,20,20),
      Color3.fromRGB(255,75,75),Color3.fromRGB(75,165,255)}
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
  if #tabs==1 then selectTab(tab) end
  return tab
end
return W
