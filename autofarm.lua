Pride = Pride or {}
Pride.AutoFarm = {}

local enabled = false
local farmCoroutine = nil
local lockConnection = nil
local lockedPosition = nil
local animTrack = nil
local animConnection = nil
local hpMonitorThread = nil
local lastHP = 1
local hpRestartPending = false
local currentTarget = nil
local totalTPs = 0
local totalPicked = 0
local pickedItems = {}
local lastPickedItem = "—"
local lastTPTime = 0
local ANIM_ID = "rbxassetid://72675993856360"
local ANIM_START_TIME = 0.5
local CUSTOM_TP_POINTS = {
    Vector3.new(95, 62, 72), Vector3.new(-216, 10, -66),
    Vector3.new(-36, -42, 523), Vector3.new(39, -33, 23),
    Vector3.new(-200, -33, -269), Vector3.new(-65, -33, -606),
    Vector3.new(73, 24, -932), Vector3.new(97, 14, -531),
    Vector3.new(253, 57, -210), Vector3.new(509, 14, 106),
    Vector3.new(976, -43, -111), Vector3.new(-655, -21, -750),
    Vector3.new(-190, 15, -585), Vector3.new(-182, 0, -231)
}

local function getAutoCfg()
    return Pride.AutoFarmConfig or {}
end

local function getPromptPosition(prox)
    local part = prox.Parent
    if not part then return nil end
    if part:IsA("BasePart") then return part.Position end
    if part:IsA("Model") then
        local primary = part.PrimaryPart or part:FindFirstChildWhichIsA("BasePart", true)
        if primary then return primary.Position end
    end
    return nil
end

local function lockToPosition(position)
    local cfg = getAutoCfg()
    local cooldown = cfg.TPCooldown or 0.1
    local offset = cfg.TPOffset or 0
    local now = tick()
    local elapsed = now - lastTPTime
    if elapsed < cooldown then
        task.wait(cooldown - elapsed)
    end
    lastTPTime = tick()
    totalTPs = totalTPs + 1
    lockedPosition = Vector3.new(position.X, position.Y - offset, position.Z)
    if lockConnection then lockConnection:Disconnect() end
    local RunService = Pride.RunService
    lockConnection = RunService.Heartbeat:Connect(function()
        if not enabled or not lockedPosition then return end
        local player = Pride.Player
        local char = player.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local cam = Workspace.CurrentCamera
        local flatDir = Vector3.new(0, 0, -1)
        if cam then
            local look = cam.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            if flat.Magnitude > 0.01 then flatDir = flat.Unit end
        end
        hrp.CFrame = CFrame.new(lockedPosition, lockedPosition + flatDir)
        hrp.Velocity = Vector3.zero
    end)
end

local function unlockPosition()
    lockedPosition = nil
    if lockConnection then
        lockConnection:Disconnect()
        lockConnection = nil
    end
end

local function randomTeleport()
    if #CUSTOM_TP_POINTS > 0 then
        local chosen = CUSTOM_TP_POINTS[math.random(1, #CUSTOM_TP_POINTS)]
        lockToPosition(chosen)
    end
end

local function enableAnim()
    local player = Pride.Player
    local char = player.Character
    if not char then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end
    local anim = Instance.new("Animation")
    anim.AnimationId = ANIM_ID
    pcall(function()
        animTrack = animator:LoadAnimation(anim)
        animTrack.Priority = Enum.AnimationPriority.Action
        animTrack.Looped = false
        animTrack:Play()
        animTrack.TimePosition = ANIM_START_TIME
    end)
    if not animTrack then return end
    if animConnection then animConnection:Disconnect() end
    animConnection = animTrack.Stopped:Connect(function()
        if not enabled then return end
        task.wait(0.05)
        if animTrack and enabled then
            pcall(function()
                animTrack:Play()
                animTrack.TimePosition = ANIM_START_TIME
            end)
        end
    end)
end

local function disableAnim()
    if animConnection then
        animConnection:Disconnect()
        animConnection = nil
    end
    if animTrack then
        pcall(function() animTrack:Stop() end)
        animTrack = nil
    end
end

local function waitForPickup(item, timeout)
    timeout = timeout or 5
    local startTime = tick()
    while enabled do
        if not item or not item.Parent then return true end
        if not Pride.Utils.IsItemAvailable(item) then return true end
        if tick() - startTime >= timeout then return false end
        task.wait(0.05)
    end
    return false
end

local function tryFirePrompt(item)
    local prox = Pride.Utils.GetItemProximityPrompt(item)
    if not prox then return false end
    local player = Pride.Player
    local char = player.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local proxPos = getPromptPosition(prox)
    if proxPos then
        local dist = (proxPos - hrp.Position).Magnitude
        local maxDist = (prox.MaxActivationDistance or 10)
        if dist > maxDist * 0.8 then
            lockToPosition(proxPos)
            task.wait(0.08)
        end
    end

    for attempt = 1, 5 do
        if not enabled then break end
        if not prox.Parent then break end
        if not Pride.Utils.IsItemAvailable(item) then return true end

        if prox.Enabled ~= false then
            pcall(function()
                if fireproximityprompt then
                    fireproximityprompt(prox)
                end
            end)
            if prox.Triggered and firesignal then
                pcall(function()
                    firesignal(prox.Triggered)
                end)
            end
            pcall(function()
                if prox.HoldDuration and prox.HoldDuration > 0 then
                    prox:InputHoldBegin()
                    task.wait(prox.HoldDuration + 0.05)
                    prox:InputHoldEnd()
                end
            end)
        end

        if waitForPickup(item, 0.5) then
            return true
        end
        task.wait(0.08)
    end
    return false
end

local function startHPMonitor()
    if hpMonitorThread then return end
    hpMonitorThread = task.spawn(function()
        while enabled do
            task.wait(0.5)
            local player = Pride.Player
            local char = player.Character
            if not char then continue end
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            if not humanoid then continue end
            local hpPercent = humanoid.Health / humanoid.MaxHealth
            if hpPercent < 0.05 and lastHP >= 0.05 and not hpRestartPending then
                hpRestartPending = true
                task.spawn(function()
                    task.wait(6)
                    if enabled then
                        disableAnim()
                        task.wait(0.1)
                        if enabled then enableAnim() end
                    end
                    hpRestartPending = false
                end)
            end
            lastHP = hpPercent
        end
    end)
end

local function stopHPMonitor()
    if hpMonitorThread then
        pcall(function() task.cancel(hpMonitorThread) end)
        hpMonitorThread = nil
    end
    lastHP = 1
end

local function autofarmLoop()
    while enabled do
        local player = Pride.Player
        local char = player.Character
        if not char or not char:FindFirstChild("HumanoidRootPart") then
            task.wait(0.3)
        else
            local allItems = Pride.Utils.GetAllItems()
            local collected = false
            if #allItems > 0 then
                for _, entry in ipairs(allItems) do
                    if not enabled then break end
                    if Pride.Utils.IsItemAvailable(entry.item) then
                        currentTarget = entry.item
                        local prox = Pride.Utils.GetItemProximityPrompt(entry.item)
                        local pos = entry.pos
                        if prox then
                            local pp = getPromptPosition(prox)
                            if pp then pos = pp end
                        end
                        lockToPosition(pos)
                        task.wait(0.08)
                        local picked = tryFirePrompt(entry.item)
                        if picked then
                            totalPicked = totalPicked + 1
                            local itemName = entry.name or entry.item.Name
                            table.insert(pickedItems, itemName)
                            lastPickedItem = itemName
                            collected = true
                        end
                        currentTarget = nil
                    end
                end
            end
            if not collected and Pride.AutoFarm.RandomTP then
                for i = 1, 3 do
                    if not enabled then break end
                    randomTeleport()
                    local cfg = getAutoCfg()
                    task.wait(cfg.TPSpeed or 1.0)
                end
            end
        end
        task.wait(0.1)
    end
end

function Pride.AutoFarm.Start()
    if enabled then return end
    enabled = true
    totalTPs = 0
    totalPicked = 0
    pickedItems = {}
    lastPickedItem = "—"
    enableAnim()
    startHPMonitor()
    farmCoroutine = task.spawn(autofarmLoop)
end

function Pride.AutoFarm.Stop()
    if not enabled then return end
    enabled = false
    unlockPosition()
    disableAnim()
    stopHPMonitor()
    currentTarget = nil
    if farmCoroutine then
        pcall(function() task.cancel(farmCoroutine) end)
        farmCoroutine = nil
    end
end

function Pride.AutoFarm.IsEnabled()
    return enabled
end

function Pride.AutoFarm.GetStats()
    return {
        totalTPs = totalTPs,
        totalPicked = totalPicked,
        pickedItems = pickedItems,
        lastPickedItem = lastPickedItem
    }
end

function Pride.AutoFarm.ResetStats()
    totalTPs = 0
    totalPicked = 0
    pickedItems = {}
    lastPickedItem = "—"
end

function Pride.AutoFarm.Cleanup()
    Pride.AutoFarm.Stop()
    if lockConnection then pcall(function() lockConnection:Disconnect() end) lockConnection = nil end
end

Pride.AutoFarm.RandomTP = true

return Pride.AutoFarm
