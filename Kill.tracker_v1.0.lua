-- KILL TRACKER v1.0 - Universal
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local UIS = game:GetService("UserInputService")

-- ================= CONFIG =================
local CONFIG = {
    ButtonText = "KILL TRACKER",
    ButtonSize = UDim2.new(0, 140, 0, 40),
    ButtonPosition = UDim2.new(0, 10, 0, 60), -- Kiri atas, dibawah tombol drop
    TextColor = Color3.fromRGB(255, 100, 100),
    BgColor = Color3.fromRGB(50, 50, 50),
    MaxKillLogs = 10 -- Maksimal log yang disimpan
}

-- ================= GUI SETUP =================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "KillTrackerGUI"
screenGui.Parent = game:GetService("CoreGui")
screenGui.ResetOnSpawn = false

-- Tombol utama
local trackerButton = Instance.new("TextButton")
trackerButton.Name = "KillTrackerBtn"
trackerButton.Text = CONFIG.ButtonText
trackerButton.Font = Enum.Font.GothamBold
trackerButton.TextSize = 13
trackerButton.TextColor3 = CONFIG.TextColor
trackerButton.BackgroundColor3 = CONFIG.BgColor
trackerButton.BackgroundTransparency = 0
trackerButton.BorderSizePixel = 0
trackerButton.AutoButtonColor = false
trackerButton.Size = CONFIG.ButtonSize
trackerButton.Position = CONFIG.ButtonPosition
trackerButton.Visible = true
trackerButton.Draggable = true  -- Bisa digeser beda dengan drop button

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = trackerButton

-- Log frame (akan muncul saat tombol diklik)
local logFrame = Instance.new("Frame")
logFrame.Name = "KillLogFrame"
logFrame.Size = UDim2.new(0, 300, 0, 200)
logFrame.Position = UDim2.new(0, 10, 0, 105)
logFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
logFrame.BackgroundTransparency = 0.2
logFrame.Visible = false
logFrame.Parent = screenGui

local logCorner = Instance.new("UICorner")
logCorner.CornerRadius = UDim.new(0, 10)
logCorner.Parent = logFrame

local logTitle = Instance.new("TextLabel")
logTitle.Text = "🔪 KILL LOG (Last 10)"
logTitle.TextColor3 = Color3.fromRGB(255, 80, 80)
logTitle.BackgroundTransparency = 1
logTitle.Size = UDim2.new(1, 0, 0, 25)
logTitle.Font = Enum.Font.GothamBold
logTitle.TextSize = 14
logTitle.Parent = logFrame

local scrollingFrame = Instance.new("ScrollingFrame")
scrollingFrame.Size = UDim2.new(1, -10, 1, -35)
scrollingFrame.Position = UDim2.new(0, 5, 0, 30)
scrollingFrame.BackgroundTransparency = 1
scrollingFrame.BorderSizePixel = 0
scrollingFrame.ScrollBarThickness = 5
scrollingFrame.Parent = logFrame

local killLogs = {}  -- Menyimpan log kill

-- ================= KILL TRACKING SYSTEM =================
local function addKillLog(killerName, timestamp)
    local timeStr = os.date("%H:%M:%S", timestamp)
    
    table.insert(killLogs, 1, {killer = killerName, time = timeStr})
    
    -- Hapus log lama jika melebihi max
    if #killLogs > CONFIG.MaxKillLogs then
        table.remove(killLogs, #killLogs)
    end
    
    -- Update UI
    scrollingFrame:ClearAllChildren()
    
    for i, log in ipairs(killLogs) do
        local logLabel = Instance.new("TextLabel")
        logLabel.Text = string.format("[%s] Killed by: %s", log.time, log.killer)
        logLabel.TextColor3 = i == 1 and Color3.fromRGB(255, 100, 100) 
                               or Color3.fromRGB(180, 180, 180)
        logLabel.BackgroundTransparency = 1
        logLabel.Size = UDim2.new(1, 0, 0, 20)
        logLabel.Position = UDim2.new(0, 5, 0, (i-1) * 22)
        logLabel.Font = Enum.Font.Gotham
        logLabel.TextSize = 12
        logLabel.TextXAlignment = Enum.TextXAlignment.Left
        logLabel.Parent = scrollingFrame
    end
    
    scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, #killLogs * 22)
    
    -- Update tombol
    trackerButton.Text = "KILLED: " .. killerName
    task.wait(2)
    trackerButton.Text = CONFIG.ButtonText
end

-- METHOD 1: Monitor leaderstats Kills
local function monitorLeaderstats()
    for _, otherPlayer in pairs(Players:GetPlayers()) do
        if otherPlayer ~= player then
            local leaderstats = otherPlayer:FindFirstChild("leaderstats")
            if leaderstats then
                local killsStat = leaderstats:FindFirstChild("Kills")
                if killsStat then
                    local lastKills = killsStat.Value
                    
                    killsStat:GetPropertyChangedSignal("Value"):Connect(function()
                        if killsStat.Value > lastKills then
                            -- Kemungkinan dia baru kill seseorang (mungkin kita)
                            print("[KillTracker] " .. otherPlayer.Name .. " got a kill!")
                            addKillLog(otherPlayer.Name, os.time())
                            lastKills = killsStat.Value
                        end
                    end)
                end
            end
        end
    end
end

-- METHOD 2: Monitor karakter death
player.CharacterAdded:Connect(function(char)
    local humanoid = char:WaitForChild("Humanoid")
    
    humanoid.Died:Connect(function()
        print("[KillTracker] You died! Attempting to find killer...")
        
        -- Cari player dengan kill stat naik baru saja
        task.wait(1)  -- Kasih waktu untuk server update
        
        for _, otherPlayer in pairs(Players:GetPlayers()) do
            if otherPlayer ~= player then
                local leaderstats = otherPlayer:FindFirstChild("leaderstats")
                if leaderstats then
                    local kills = leaderstats:FindFirstChild("Kills")
                    if kills then
                        -- Jika game punya kill feed system
                        addKillLog(otherPlayer.Name .. " (Suspected)", os.time())
                    end
                end
            end
        end
    end)
end)

-- METHOD 3: Listen for remote events
task.spawn(function()
    for _, obj in pairs(game:GetDescendants()) do
        if obj:IsA("RemoteEvent") then
            local name = obj.Name:lower()
            if name:find("kill") or name:find("death") or name:find("combat") then
                print("[KillTracker] Found combat RemoteEvent: " .. obj.Name)
            end
        end
    end
end)

-- ================= UI TOGGLE =================
local logVisible = false

trackerButton.MouseButton1Click:Connect(function()
    logVisible = not logVisible
    logFrame.Visible = logVisible
    
    if logVisible then
        trackerButton.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
    else
        trackerButton.BackgroundColor3 = CONFIG.BgColor
    end
end)

-- Drag system untuk tombol
local dragging, dragInput, dragStart, startPos

trackerButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = trackerButton.Position
        
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

trackerButton.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement then
        dragInput = input
    end
end)

UIS.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        trackerButton.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

-- ================= INITIALIZE =================
trackerButton.Parent = screenGui
scrollingFrame.Parent = logFrame

-- Mulai monitoring
monitorLeaderstats()

-- Monitor player baru yang join
Players.PlayerAdded:Connect(function(newPlayer)
    task.wait(2)
    monitorLeaderstats()
end)

print("╔══════════════════════════════════════╗")
print("║       KILL TRACKER v1.0 LOADED       ║")
print("║     Tracking kills via leaderstats   ║")
print("║     Drag button to move              ║")
print("║     Click to show/hide kill log      ║")
print("╚══════════════════════════════════════╝")
