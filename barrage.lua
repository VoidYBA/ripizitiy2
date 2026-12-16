Pride = Pride or {}
Pride.Barrage = {}

local autoBlocking = false
local autoBlockEnd = 0
local isDelayActive = false
local barrageTarget = nil
local originalAutoRotate = true
local blockConn = nil
local barrageRestartCount = 0
local aimConn = nil
local BTText = nil
local BTRect = nil

function Pride.Barrage.SetUI(textLabel, rect)
    BTText = textLabel
    BTRect = rect
end

local function forceHoldE()
    pcall(function()
        if VirtualInputManager then
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
        else
            keypress(0x45)
        end
    end)
end

local function forceReleaseE()
    pcall(function()
        if VirtualInputManager then
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
        else
            keyrelease(0x45)
        end
    end)
end

function Pride.Barrage.TriggerRestart()
    local config = Pride.Config
    barrageRestartCount = barrageRestartCount + 1
    if autoBlocking then
        autoBlockEnd = tick() + config.AutoBarrage_Time
        forceHoldE()
        if barrageRestartCount % 2 == 0 then
            if blockConn then blockConn:Disconnect() end
            blockConn = RunService.Heartbeat:Connect(function()
                if autoBlocking and not Pride.Barrage.IsHoldingE() then
                    forceHoldE()
                end
            end)
        end
    end
end

local isHoldingE = false

function Pride.Barrage.SetHoldingE(v)
    isHoldingE = v
end

function Pride.Barrage.IsHoldingE()
    return isHoldingE
end

function Pride.Barrage.Check()
    local config = Pride.Config
    if not config or not config.AutoBarrage_Enabled then return end
    if isHoldingE or isDelayActive or autoBlocking then return end
    local player = Pride.Player
    local Players = Pride.Players
    local Workspace = Pride.Workspace
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end
    local dist = config.AutoBarrage_Dist
    local blockTime = config.AutoBarrage_Time
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local tHrp = p.Character:FindFirstChild("HumanoidRootPart")
            if tHrp and (tHrp.Position - hrp.Position).Magnitude <= dist then
                local isBarrage = false
                local tHum = p.Character:FindFirstChildOfClass("Humanoid")
                if tHum then
                    for _, track in ipairs(tHum:GetPlayingAnimationTracks()) do
                        if tostring(track.Animation.AnimationId):find("6696150108") then isBarrage = true break end
                    end
                end
                local standMorph = p.Character:FindFirstChild("StandMorph")
                if not standMorph then
                    local living = Workspace:FindFirstChild("Living")
                    if living and living:FindFirstChild(p.Name) then
                        standMorph = living[p.Name]:FindFirstChild("StandMorph")
                    end
                end
                if standMorph and not isBarrage then
                    local sHum = standMorph:FindFirstChildOfClass("Humanoid")
                    if sHum then
                        for _, track in ipairs(sHum:GetPlayingAnimationTracks()) do
                            if tostring(track.Animation.AnimationId):find("11154840409") then isBarrage = true break end
                        end
                    end
                end
                if isBarrage then
                    barrageTarget = tHrp
                    isDelayActive = true
                    task.delay(config.AutoBarrage_Ping / 1000, function()
                        if isHoldingE or not config.AutoBarrage_Enabled then
                            isDelayActive = false
                            return
                        end
                        autoBlocking = true
                        autoBlockEnd = tick() + blockTime
                        if BTRect then BTRect.Visible = true end
                        pcall(function() firetouchinterest(hrp, char.HumanoidRootPart, 0) end)
                        if config.AutoBarrage_AutoAim and barrageTarget then
                            originalAutoRotate = hum.AutoRotate
                            hum.AutoRotate = false
                            if aimConn then aimConn:Disconnect() end
                            aimConn = RunService.RenderStepped:Connect(function()
                                local myHrp = char:FindFirstChild("HumanoidRootPart")
                                if myHrp and barrageTarget and barrageTarget.Parent then
                                    local pos = myHrp.Position
                                    local targetPos = barrageTarget.Position
                                    myHrp.CFrame = CFrame.lookAt(pos, Vector3.new(targetPos.X, pos.Y, targetPos.Z))
                                else
                                    aimConn:Disconnect()
                                end
                            end)
                        end
                        if blockConn then blockConn:Disconnect() end
                        blockConn = RunService.Heartbeat:Connect(function()
                            if autoBlocking and not isHoldingE then forceHoldE() end
                        end)
                        task.delay(blockTime, function()
                            if blockConn then blockConn:Disconnect() blockConn = nil end
                            if not isHoldingE then forceReleaseE() end
                            autoBlocking = false
                            isDelayActive = false
                            if BTRect then BTRect.Visible = false end
                            if config.AutoBarrage_AutoAim and hum then hum.AutoRotate = originalAutoRotate end
                            if aimConn then aimConn:Disconnect() aimConn = nil end
                            barrageTarget = nil
                        end)
                    end)
                    return
                end
            end
        end
    end
end

function Pride.Barrage.UpdateUI()
    if autoBlocking then
        local rem = autoBlockEnd - tick()
        if rem > 0 then
            if BTText then
                BTText.Text = string.format("Barrage %.1fs", rem)
            end
        else
            if BTRect then BTRect.Visible = false end
        end
    end
end

function Pride.Barrage.Reset()
    if blockConn then blockConn:Disconnect() blockConn = nil end
    if aimConn then aimConn:Disconnect() aimConn = nil end
    autoBlocking = false
    isDelayActive = false
    barrageTarget = nil
    barrageRestartCount = 0
end

return Pride.Barrage
