Pride = Pride or {}
Pride.SFE = {}

Pride.SFE.Targets = {}

function Pride.SFE.SetTargets(selectedNames)
    Pride.SFE.Targets = {}
    local Players = Pride.Players
    for _, name in ipairs(selectedNames) do
        local p = Players:FindFirstChild(name)
        if p then Pride.SFE.Targets[p] = true end
    end
end

function Pride.SFE.Clear()
    local Players = Pride.Players
    for p, _ in pairs(Pride.SFE.Targets) do
        if p.Character then
            local lt = p.Character:FindFirstChild("LowerTorso")
            if lt then
                lt.Size = Vector3.new(2, 2, 1)
                lt.Massless = false
            end
        end
    end
    Pride.SFE.Targets = {}
end

function Pride.SFE.Apply()
    local config = Pride.Config
    if not config or not config.SFE_Enabled then return end
    local player = Pride.Player
    for p, _ in pairs(Pride.SFE.Targets) do
        if p.Character then
            local lt = p.Character:FindFirstChild("LowerTorso")
            if lt then
                lt.Size = Vector3.new(300000, 300000, 300000)
                lt.Massless = true
                local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    p.Character:SetPrimaryPartCFrame(hrp.CFrame * CFrame.new(0, 5, 0))
                end
            end
        end
    end
end

function Pride.SFE.SpamKeys()
    local config = Pride.Config
    if not config or not config.SFE_Enabled or not config.SFE_Spam then return end
    local function press(keyStr)
        pcall(function()
            local keyCode = Enum.KeyCode[keyStr]
            if VirtualInputManager then
                VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
            else
                keypress(keyCode)
                task.wait(0.05)
                keyrelease(keyCode)
            end
        end)
    end
    press("T")
    task.wait(0.1)
    press("Z")
    task.wait(0.1)
    press("X")
end

return Pride.SFE
