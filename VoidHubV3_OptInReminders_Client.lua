-- VoidHub V3: recipient-side reminder consent control.
-- Install this LocalScript in StarterPlayer > StarterPlayerScripts in an experience you own.
-- Install VoidHubV3_OptInReminders_Server.lua in ServerScriptService as well.
-- Opt-in is NEVER automatic and users can unsubscribe at any time.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local StarterGui=game:GetService("StarterGui")

local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local remote=ReplicatedStorage:WaitForChild("VoidHubOptInReminder",15)
if not remote or not remote:IsA("RemoteEvent") then
    warn("[VOID HUB V3 REMINDERS] No owned-game opt-in service available.")
    return
end
if playerGui:FindFirstChild("VoidHubReminderConsentGui") then return end

local gui=Instance.new("ScreenGui")
gui.Name="VoidHubReminderConsentGui"
gui.ResetOnSpawn=false
gui.IgnoreGuiInset=false
gui.DisplayOrder=7
gui.Parent=playerGui

local button=Instance.new("TextButton")
button.Name="ReminderConsentToggle"
button.AnchorPoint=Vector2.new(1,0)
button.Position=UDim2.new(1,-12,0,10)
button.Size=UDim2.fromOffset(192,34)
button.BackgroundColor3=Color3.fromRGB(40,51,67)
button.TextColor3=Color3.fromRGB(255,255,255)
button.TextSize=12
button.Font=Enum.Font.GothamSemibold
button.AutoButtonColor=true
button.Parent=gui
local corner=Instance.new("UICorner")
corner.CornerRadius=UDim.new(0,7)
corner.Parent=button

local info=Instance.new("TextLabel")
info.Name="ReminderConsentInfo"
info.AnchorPoint=Vector2.new(1,0)
info.Position=UDim2.new(1,-12,0,48)
info.Size=UDim2.fromOffset(220,44)
info.BackgroundColor3=Color3.fromRGB(27,32,45)
info.BackgroundTransparency=0.14
info.TextColor3=Color3.fromRGB(230,235,244)
info.TextWrapped=true
info.TextSize=11
info.Font=Enum.Font.Gotham
info.Text="Optional reminders (max once/minute). Tap to join or leave."
info.Parent=gui
local infoCorner=Instance.new("UICorner")
infoCorner.CornerRadius=UDim.new(0,7)
infoCorner.Parent=info

local function refresh()
    local on=player:GetAttribute("VoidHubOptInReminder")==true
    button.Text=on and "REMINDERS: ON (TAP OFF)" or "ENABLE REMINDERS"
    button.BackgroundColor3=on and Color3.fromRGB(49,110,80)
        or Color3.fromRGB(40,51,67)
end
button.Activated:Connect(function()
    local nextValue=player:GetAttribute("VoidHubOptInReminder")~=true
    remote:FireServer("subscribe",nextValue)
end)
player:GetAttributeChangedSignal("VoidHubOptInReminder"):Connect(refresh)
refresh()

local lastToast=0
remote.OnClientEvent:Connect(function(action,senderDisplay)
    if action~="reminder"
        or player:GetAttribute("VoidHubOptInReminder")~=true then return end
    local now=os.clock()
    if now-lastToast<3 then return end
    lastToast=now
    local message="Reminder from "..tostring(senderDisplay or "the game")
    local ok=pcall(function()
        StarterGui:SetCore("SendNotification",{
            Title="VoidHub reminder",
            Text=message,
            Duration=4
        })
    end)
    if not ok then
        info.Text=message
        task.delay(4,function()
            if info.Parent then
                info.Text="Optional reminders (max once/minute). Tap to join or leave."
            end
        end)
    end
end)
