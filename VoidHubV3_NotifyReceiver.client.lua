-- VoidHub V3 Tester Notify receiver
-- Install this LocalScript in StarterPlayer > StarterPlayerScripts.
-- Players can opt in or out with a visible button; no chat command required.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local StarterGui=game:GetService("StarterGui")
local player=Players.LocalPlayer
local remote=ReplicatedStorage:WaitForChild("VoidHubV3Notify",20)
if not remote or not remote:IsA("RemoteEvent") then return end

local screen=Instance.new("ScreenGui")
screen.Name="VoidHubV3TesterConsent"
screen.ResetOnSpawn=false
screen.Parent=player:WaitForChild("PlayerGui")

local button=Instance.new("TextButton")
button.Name="TesterOptIn"
button.Size=UDim2.fromOffset(205,38)
button.Position=UDim2.new(1,-215,1,-90)
button.AnchorPoint=Vector2.new(0,0)
button.Font=Enum.Font.GothamBold
button.TextSize=12
button.TextColor3=Color3.fromRGB(245,245,245)
button.BackgroundColor3=Color3.fromRGB(40,42,48)
button.Text="Tester Alerts: OFF"
button.Parent=screen
local corner=Instance.new("UICorner")
corner.CornerRadius=UDim.new(0,7)
corner.Parent=button

local optedIn=false
local consentRevision=0
button.Activated:Connect(function()
    optedIn=not optedIn
    consentRevision+=1
    local revision=consentRevision
    button.Text=optedIn and "Tester Alerts: ON (10 min)" or "Tester Alerts: OFF"
    remote:FireServer("SetConsent",optedIn)
    if optedIn then
        task.delay(600,function()
            if consentRevision==revision and optedIn then
                optedIn=false
                button.Text="Tester Alerts: OFF"
                remote:FireServer("SetConsent",false)
            end
        end)
    end
end)

remote.OnClientEvent:Connect(function(action,detail)
    if action=="Deliver" and optedIn then
        pcall(function()
            StarterGui:SetCore("SendNotification",{
                Title="VoidHub V3 Tester",
                Text="Tester request from "..tostring(detail or "Host"),
                Duration=5
            })
        end)
    elseif action=="Status" then
        print("[VOID HUB V3 TESTER NOTIFY] Delivered to "..tostring(detail).." opted-in tester(s)")
    elseif action=="ConsentStatus" then
        if detail==false and optedIn then
            optedIn=false
            consentRevision+=1
            button.Text="Tester Alerts: OFF"
        end
    end
end)
