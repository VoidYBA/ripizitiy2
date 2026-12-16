Pride = Pride or {}
Pride.AutoBlock = {}

Pride.AutoBlock.Timings = {
    ["4812642386"] = { delay = 462, hold = 500 },
    ["4096014941"] = { delay = 295, hold = 500 },
    ["4095625816"] = { delay = 205, hold = 500 },
    ["4139919881"] = { delay = 205, hold = 500 },
    ["4211804997"] = { delay = 258, hold = 500 },
    ["11886826413"] = { delay = 0, hold = 500 },
    ["10444683732"] = { delay = 76, hold = 500 },
    ["12733014191"] = { delay = 300, hold = 500 },
    ["5227558947"] = { delay = 424, hold = 500 },
    ["6049426097"] = { delay = 242, hold = 500 },
    ["6704817082"] = { delay = 212, hold = 500 },
    ["7250792726"] = { delay = 242, hold = 500 },
    ["6835249882"] = { delay = 205, hold = 500 },
    ["4608512208"] = { delay = 242, hold = 970 },
    ["4595562165"] = { delay = 205, hold = 500 },
    ["11886825775"] = { delay = 159, hold = 400 },
}

local busy = false
local playedAnims = {}
local lastTime = 0

local function pressF(delayMs, holdMs)
    task.spawn(function()
        if delayMs > 0 then task.wait(delayMs / 1000) end
        pcall(function()
            if VirtualInputManager then
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.F, false, game)
            else
                keypress(0x46)
            end
        end)
        task.wait(holdMs / 1000)
        pcall(function()
            if VirtualInputManager then
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.F, false, game)
            else
                keyrelease(0x46)
            end
        end)
        task.wait(0.05)
        busy = false
        lastTime = tick()
    end)
end

local function scanAnimator(animator, ownerKey, isFriendOwner, ignoreFriends)
    if not animator or not animator.Parent then return false end
    local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
    if not ok or not tracks then return false end
    for _, track in ipairs(tracks) do
        local id = ""
        pcall(function()
            if track.Animation then id = tostring(track.Animation.AnimationId) end
        end)
        if id ~= "" then
            for animId, timing in pairs(Pride.AutoBlock.Timings) do
                if id:find(animId) then
                    if isFriendOwner and ignoreFriends then return false end
                    local remaining = (track.Length or 0) - (track.TimePosition or 0)
                    if remaining > 0.05 then
                        local key = ownerKey .. "_" .. animId
                        if not playedAnims[key] then
                            playedAnims[key] = true
                            busy = true
                            pressF(timing.delay, timing.hold)
                            task.delay(timing.hold / 1000 + 0.2, function()
                                playedAnims[key] = nil
                            end)
                            return true
                        end
                    end
                    break
                end
            end
        end
    end
    return false
end

function Pride.AutoBlock.Check()
    local config = Pride.Config
    if not config or not config.AutoBlock_Enabled then return end
    if busy then return end
    local player = Pride.Player
    local Players = Pride.Players
    local Workspace = Pride.Workspace
    local char = player.Character
    if not char then return end
    local myHrp = char:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    local scanRadius = config.AutoBlock_Radius or 15
    local ignoreFriends = config.AutoBlock_IgnoreFriends or false
    local friendsList = Pride.FriendsList or {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local skip = false
            if ignoreFriends and friendsList[p.UserId] then skip = true end
            if not skip then
                local tHrp = p.Character:FindFirstChild("HumanoidRootPart")
                if tHrp and (tHrp.Position - myHrp.Position).Magnitude <= scanRadius then
                    local tHum = p.Character:FindFirstChildOfClass("Humanoid")
                    if tHum then
                        local animator = tHum:FindFirstChildOfClass("Animator")
                        if animator and scanAnimator(animator, tostring(p.UserId), false, ignoreFriends) then return end
                    end
                    local standMorph = p.Character:FindFirstChild("StandMorph")
                    if not standMorph then
                        local living = Workspace:FindFirstChild("Living")
                        if living and living:FindFirstChild(p.Name) then
                            standMorph = living[p.Name]:FindFirstChild("StandMorph")
                        end
                    end
                    if standMorph then
                        local sHum = standMorph:FindFirstChildOfClass("Humanoid")
                        if sHum then
                            local sAnimator = sHum:FindFirstChildOfClass("Animator")
                            if sAnimator and scanAnimator(sAnimator, tostring(p.UserId) .. "_stand", false, ignoreFriends) then return end
                        end
                    end
                end
            end
        end
    end
    if config.AutoBlock_NPC then
        local living = Workspace:FindFirstChild("Living")
        if living then
            for _, npc in ipairs(living:GetChildren()) do
                if npc:IsA("Model") then
                    local npcHrp = npc:FindFirstChild("HumanoidRootPart")
                    if npcHrp and (npcHrp.Position - myHrp.Position).Magnitude <= scanRadius then
                        local npcHum = npc:FindFirstChildOfClass("Humanoid")
                        if npcHum then
                            local animator = npcHum:FindFirstChildOfClass("Animator")
                            if animator and scanAnimator(animator, "npc_" .. npc.Name, false, ignoreFriends) then return end
                        end
                        local standMorph = npc:FindFirstChild("StandMorph")
                        if standMorph then
                            local sHum = standMorph:FindFirstChildOfClass("Humanoid")
                            if sHum then
                                local sAnimator = sHum:FindFirstChildOfClass("Animator")
                                if sAnimator and scanAnimator(sAnimator, "npc_stand_" .. npc.Name, false, ignoreFriends) then return end
                            end
                        end
                    end
                end
            end
        end
    end
end

function Pride.AutoBlock.Reset()
    busy = false
    playedAnims = {}
    lastTime = 0
end

return Pride.AutoBlock
