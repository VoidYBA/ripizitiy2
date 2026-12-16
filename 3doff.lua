Pride = Pride or {}
Pride.ThreeDOff = {}

local threeDDisabled = false
local overlayConn = nil
local transparencyBackup = {}
local threeDOverlay = nil
local overlayLabels = nil
local startFarmTime = 0
local totalPicked = 0
local totalSoldCount = 0
local hopCount = 0
local lastJobId = game.JobId
local statusThread = nil

local function formatNumber(n)
    local formatted = tostring(math.floor(n))
    while true do
        formatted, k = formatted:gsub("^(-?%d+)(%d%d%d)", '%1,%2')
        if k == 0 then break end
    end
    return formatted
end

local function formatTime(seconds)
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = math.floor(seconds % 60)
    return string.format("%02d:%02d:%02d", h, m, s)
end

local function getMoney()
    local player = Pride.Player
    local m = 0
    pcall(function()
        local stats = player:FindFirstChild("PlayerStats")
        if stats and stats:FindFirstChild("Money") then
            m = tonumber(stats.Money.Value) or 0
        end
    end)
    return m
end

local function applyTransparency()
    pcall(function()
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                if transparencyBackup[obj] == nil then
                    transparencyBackup[obj] = obj.LocalTransparencyModifier
                end
                obj.LocalTransparencyModifier = 1
            end
        end
    end)
end

local function restoreTransparency()
    pcall(function()
        for obj, orig in pairs(transparencyBackup) do
            if obj and obj.Parent then
                pcall(function() obj.LocalTransparencyModifier = orig or 0 end)
            end
        end
    end)
    transparencyBackup = {}
end

local function createOverlay()
    local player = Pride.Player
    local CoreGui = game:GetService("CoreGui")
    if threeDOverlay then threeDOverlay:Destroy() end
    local gui = Instance.new("ScreenGui")
    gui.Name = "Pride3DOffOverlay"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
    pcall(function() gui.Parent = CoreGui end)
    if not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end
    local bg = Instance.new("Frame")
    bg.Name = "BG"
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    bg.BorderSizePixel = 0
    bg.ZIndex = 1
    bg.Active = true
    bg.Parent = gui
    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 600, 0, 400)
    mainFrame.Position = UDim2.new(0.5, -300, 0.5, -200)
    mainFrame.BackgroundTransparency = 1
    mainFrame.Parent = bg
    local earned = Instance.new("TextLabel")
    earned.Size = UDim2.new(1, 0, 0, 50)
    earned.BackgroundTransparency = 1
    earned.Text = "+$0"
    earned.TextColor3 = Color3.fromRGB(255, 255, 255)
    earned.Font = Enum.Font.Code
    earned.TextSize = 36
    earned.ZIndex = 2
    earned.Parent = mainFrame
    local earnedLbl = Instance.new("TextLabel")
    earnedLbl.Size = UDim2.new(1, 0, 0, 20)
    earnedLbl.Position = UDim2.new(0, 0, 0, 50)
    earnedLbl.BackgroundTransparency = 1
    earnedLbl.Text = "Earned"
    earnedLbl.TextColor3 = Color3.fromRGB(100, 100, 100)
    earnedLbl.Font = Enum.Font.Code
    earnedLbl.TextSize = 14
    earnedLbl.ZIndex = 2
    earnedLbl.Parent = mainFrame
    local loadingLbl = Instance.new("TextLabel")
    loadingLbl.Size = UDim2.new(1, 0, 0, 20)
    loadingLbl.Position = UDim2.new(0, 0, 0, 80)
    loadingLbl.BackgroundTransparency = 1
    loadingLbl.Text = "Loading"
    loadingLbl.TextColor3 = Color3.fromRGB(100, 100, 100)
    loadingLbl.Font = Enum.Font.Code
    loadingLbl.TextSize = 14
    loadingLbl.ZIndex = 2
    loadingLbl.Parent = mainFrame
    local grid = Instance.new("Frame")
    grid.Size = UDim2.new(0, 500, 0, 250)
    grid.Position = UDim2.new(0.5, -250, 0, 140)
    grid.BackgroundTransparency = 1
    grid.ZIndex = 2
    grid.Parent = mainFrame
    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(0.5, -10, 0, 70)
    gridLayout.CellPadding = UDim2.new(0, 20, 0, 10)
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.Parent = grid
    local function createStatCell(order, title, initVal, valColor)
        local cell = Instance.new("Frame")
        cell.BackgroundTransparency = 1
        cell.LayoutOrder = order
        cell.Parent = grid
        local tLbl = Instance.new("TextLabel")
        tLbl.Size = UDim2.new(1, 0, 0, 20)
        tLbl.BackgroundTransparency = 1
        tLbl.Text = title
        tLbl.TextColor3 = Color3.fromRGB(100, 100, 100)
        tLbl.Font = Enum.Font.Code
        tLbl.TextSize = 14
        tLbl.ZIndex = 2
        tLbl.Parent = cell
        local vLbl = Instance.new("TextLabel")
        vLbl.Size = UDim2.new(1, 0, 0, 40)
        vLbl.Position = UDim2.new(0, 0, 0, 20)
        vLbl.BackgroundTransparency = 1
        vLbl.Text = tostring(initVal)
        vLbl.TextColor3 = valColor or Color3.fromRGB(255, 255, 255)
        vLbl.Font = Enum.Font.Code
        vLbl.TextSize = 28
        vLbl.ZIndex = 2
        vLbl.Parent = cell
        return vLbl
    end
    local balanceLbl = createStatCell(1, "Balance", "$0")
    local farmTimeLbl = createStatCell(2, "Farm Time", "00:00:00")
    local pickedLbl = createStatCell(3, "Picked Up", "0")
    local soldLbl = createStatCell(4, "Sold", "0")
    local backpackLbl = createStatCell(5, "In Backpack", "0")
    local arrowsLbl = createStatCell(6, "Lucky Arrows", "0 / 0")
    local hopsLbl = createStatCell(7, "Hops", "0")
    local pingLbl = createStatCell(8, "Ping", "0 ms", Color3.fromRGB(255, 200, 0))
    local hintLbl = Instance.new("TextLabel")
    hintLbl.Size = UDim2.new(1, 0, 0, 24)
    hintLbl.Position = UDim2.new(0, 0, 1, -40)
    hintLbl.BackgroundTransparency = 1
    hintLbl.Text = "PRESS L TO CANCEL \"No 3D\""
    hintLbl.TextColor3 = Color3.fromRGB(150, 150, 150)
    hintLbl.Font = Enum.Font.Code
    hintLbl.TextSize = 16
    hintLbl.ZIndex = 2
    hintLbl.Parent = bg
    threeDOverlay = gui
    overlayLabels = {
        earned = earned, balance = balanceLbl, farmTime = farmTimeLbl,
        picked = pickedLbl, sold = soldLbl, backpack = backpackLbl,
        arrows = arrowsLbl, hops = hopsLbl, ping = pingLbl
    }
end

local function updateOverlay()
    if not overlayLabels then return end
    local player = Pride.Player
    local cfg = Pride.AutoFarmConfig or {}
    local cashVal = getMoney()
    local earnedVal = math.max(0, cashVal - (Pride.ThreeDOff.StartBalance or 0))
    overlayLabels.earned.Text = "+$" .. formatNumber(earnedVal)
    overlayLabels.balance.Text = "$" .. formatNumber(cashVal)
    local elapsed = tick() - startFarmTime
    overlayLabels.farmTime.Text = formatTime(elapsed)
    overlayLabels.picked.Text = tostring(totalPicked)
    overlayLabels.sold.Text = tostring(totalSoldCount)
    local bpCount = 0
    if player.Backpack then bpCount = #player.Backpack:GetChildren() end
    if player.Character then
        for _, c in ipairs(player.Character:GetChildren()) do
            if c:IsA("Tool") then bpCount = bpCount + 1 end
        end
    end
    overlayLabels.backpack.Text = tostring(bpCount)
    local arrowCurrent = Pride.Utils.CountItem("Lucky Arrow")
    local arrowMax = Pride.Utils.GetMaxAmount("Lucky Arrow")
    overlayLabels.arrows.Text = tostring(arrowCurrent) .. " / " .. tostring(arrowMax)
    if game.JobId ~= lastJobId then
        hopCount = hopCount + 1
        lastJobId = game.JobId
    end
    overlayLabels.hops.Text = tostring(hopCount)
    local ping = 0
    local stats = game:GetService("Stats")
    local net = stats and stats.Network
    if net and net.ServerStatsItem then
        local pingItem = net.ServerStatsItem["Data Ping"]
        if pingItem then ping = pingItem:GetValue() end
    end
    overlayLabels.ping.Text = string.format("%d ms", ping)
end

local function startStatusLoop()
    if statusThread then return end
    statusThread = task.spawn(function()
        while threeDDisabled and threeDOverlay do
            task.wait(0.5)
            if not threeDOverlay then break end
            pcall(updateOverlay)
        end
    end)
end

local function stopStatusLoop()
    if statusThread then
        pcall(function() task.cancel(statusThread) end)
        statusThread = nil
    end
end

local keyConn = nil

function Pride.ThreeDOff.Enable()
    if threeDDisabled then return end
    threeDDisabled = true
    startFarmTime = tick()
    transparencyBackup = {}
    applyTransparency()
    if overlayConn then overlayConn:Disconnect() end
    overlayConn = Workspace.DescendantAdded:Connect(function(obj)
        if threeDDisabled and obj:IsA("BasePart") then
            task.wait()
            if threeDDisabled and obj.Parent then
                if transparencyBackup[obj] == nil then
                    transparencyBackup[obj] = obj.LocalTransparencyModifier
                end
                obj.LocalTransparencyModifier = 1
            end
        end
    end)
    createOverlay()
    local player = Pride.Player
    task.spawn(function()
        task.wait(1)
        Pride.ThreeDOff.StartBalance = getMoney()
    end)
    startStatusLoop()
    if not keyConn then
        local UserInputService = game:GetService("UserInputService")
        keyConn = UserInputService.InputBegan:Connect(function(input, gpe)
            if gpe then return end
            if input.KeyCode == Enum.KeyCode.L then
                if threeDDisabled then Pride.ThreeDOff.Disable() end
            end
        end)
    end
end

function Pride.ThreeDOff.Disable()
    if not threeDDisabled then return end
    threeDDisabled = false
    stopStatusLoop()
    if overlayConn then
        overlayConn:Disconnect()
        overlayConn = nil
    end
    restoreTransparency()
    if threeDOverlay then
        threeDOverlay:Destroy()
        threeDOverlay = nil
        overlayLabels = nil
    end
    if keyConn then
        keyConn:Disconnect()
        keyConn = nil
    end
end

function Pride.ThreeDOff.Set(state)
    if state then Pride.ThreeDOff.Enable() else Pride.ThreeDOff.Disable() end
end

function Pride.ThreeDOff.IsEnabled()
    return threeDDisabled
end

function Pride.ThreeDOff.Cleanup()
    Pride.ThreeDOff.Disable()
end

return Pride.ThreeDOff
