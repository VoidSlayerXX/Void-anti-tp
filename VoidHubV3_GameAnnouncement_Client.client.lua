-- VoidHub V3: game notification display and owner ON/OFF button.
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer

local announcement = ReplicatedStorage:WaitForChild("VoidHubV3_Announcement")
local control = ReplicatedStorage:WaitForChild("VoidHubV3_AnnouncementControl")
local state = ReplicatedStorage:WaitForChild("VoidHubV3_AnnouncementState")

local gui = Instance.new("ScreenGui")
gui.Name = "VoidHubV3_AnnouncementControls"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local toggle = Instance.new("TextButton")
toggle.Name = "NotifyToggle"
toggle.Size = UDim2.fromOffset(180, 36)
toggle.Position = UDim2.new(1, -194, 1, -94)
toggle.BackgroundColor3 = Color3.fromRGB(42, 43, 49)
toggle.TextColor3 = Color3.fromRGB(245, 246, 249)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 13
toggle.Text = "NOTIFY: OFF"
toggle.Visible = false
toggle.Parent = gui
Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 8)

local mute = Instance.new("TextButton")
mute.Name = "MuteAnnouncements"
mute.Size = UDim2.fromOffset(180, 30)
mute.Position = UDim2.new(1, -194, 1, -50)
mute.BackgroundColor3 = Color3.fromRGB(42, 43, 49)
mute.TextColor3 = Color3.fromRGB(245, 246, 249)
mute.Font = Enum.Font.Gotham
mute.TextSize = 12
mute.Text = "Announcements: ON"
mute.Parent = gui
Instance.new("UICorner", mute).CornerRadius = UDim.new(0, 8)

local muted = false
mute.Activated:Connect(function()
    muted = not muted
    mute.Text = muted and "Announcements: MUTED" or "Announcements: ON"
end)

toggle.Activated:Connect(function()
    control:FireServer("toggle")
end)

state.OnClientEvent:Connect(function(admin, enabled)
    toggle.Visible = admin == true
    toggle.Text = enabled and "NOTIFY: ON" or "NOTIFY: OFF"
    toggle.BackgroundColor3 = enabled and Color3.fromRGB(52, 93, 69)
        or Color3.fromRGB(42, 43, 49)
end)

announcement.OnClientEvent:Connect(function(title, message)
    if muted then return end
    -- SetCore becomes available shortly after PlayerGui initializes.
    task.spawn(function()
        for _ = 1, 5 do
            local ok = pcall(function()
                StarterGui:SetCore("SendNotification", {
                    Title = tostring(title),
                    Text = tostring(message),
                    Duration = 5,
                })
            end)
            if ok then return end
            task.wait(0.5)
        end
    end)
end)

control:FireServer("state")
