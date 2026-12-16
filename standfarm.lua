Pride = Pride or {}
Pride.StandFarm = {}

Pride.StandFarm.Enabled = false
Pride.StandFarm.WantedStands = {}
Pride.StandFarm.PityTarget = 0
Pride.StandFarm.KeepAnyShiny = false
Pride.StandFarm.Delay = 0.25
Pride.StandFarm.LoopThread = nil

local function countItemSF(name)
    local player = Pride.Player
    local count = 0
    local bp = player:FindFirstChild("Backpack")
    if bp then
        for _, v in ipairs(bp:GetChildren()) do
            if v:IsA("Tool") and v.Name == name then count += 1 end
        end
    end
    local char = player.Character
    if char then
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("Tool") and v.Name == name then count += 1 end
        end
    end
    return count
end

local function findToolSF(name)
    local player = Pride.Player
    local char = player.Character
    if char then
        local t = char:FindFirstChild(name)
        if t and t:IsA("Tool") then return t end
    end
    local bp = player:FindFirstChild("Backpack")
    if bp then
        local t = bp:FindFirstChild(name)
        if t and t:IsA("Tool") then return t end
    end
    return nil
end

local function equipToolSF(tool)
    if not tool or not tool.Parent then return false end
    local player = Pride.Player
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    if tool.Parent == player.Character then return true end
    pcall(function() hum:EquipTool(tool) end)
    task.wait(0.05)
    return tool.Parent == player.Character
end

local function hasStandSF()
    local player = Pride.Player
    local ps = player:FindFirstChild("PlayerStats")
    if not ps then return false end
    local stand = ps:FindFirstChild("Stand")
    return stand and stand.Value ~= "None"
end

local function getStandNameSF()
    local player = Pride.Player
    local ps = player:FindFirstChild("PlayerStats")
    if not ps then return "" end
    local stand = ps:FindFirstChild("Stand")
    return stand and stand.Value or ""
end

local function getPityCountSF()
    local player = Pride.Player
    local ps = player:FindFirstChild("PlayerStats")
    if not ps then return 0 end
    local p = ps:FindFirstChild("PityCount")
    return p and tonumber(p.Value) or 0
end

local function checkShinySF()
    local player = Pride.Player
    local char = player.Character
    if not char then return nil end
    local rf = char:FindFirstChild("RemoteFunction")
    if not rf then return nil end
    local ok, res = pcall(function()
        return rf:InvokeServer("ReturnStandSkin", "Stand")
    end)
    if ok then return res end
    return nil
end

local function learnSkillsSF()
    local player = Pride.Player
    local char = player.Character
    if not char then return end
    local rf = char:FindFirstChild("RemoteFunction")
    if not rf then return end
    local skills = {"Agility I", "Agility II", "Agility III", "Worthiness"}
    for _, s in ipairs(skills) do
        pcall(function()
            rf:InvokeServer("LearnSkill", {Skill = s, SkillTreeType = "Character"})
        end)
    end
end

local function clickDialogueOptionSF()
    local player = Pride.Player
    local pg = player:FindFirstChild("PlayerGui")
    if not pg then return end
    local gui = pg:FindFirstChild("DialogueGui")
    if not gui then return end
    local frame = gui:FindFirstChild("Frame")
    local options = frame and frame:FindFirstChild("Options")
    local opt = options and options:FindFirstChild("Option1")
    if opt then
        pcall(function()
            for _, conn in pairs(getconnections(opt.MouseButton1Click)) do
                conn:Fire()
            end
        end)
    end
    if not options or not options:FindFirstChild("Option1") then
        pcall(function()
            VirtualInputManager:SendMouseButtonEvent(0, 8, 0, true, game, 1)
        end)
    end
end

local function waitForDialogueSF(timeout)
    local player = Pride.Player
    local t = tick()
    while tick() - t < (timeout or 5) do
        local pg = player:FindFirstChild("PlayerGui")
        if pg and pg:FindFirstChild("DialogueGui") then return true end
        task.wait(0.05)
    end
    return false
end

local function closeDialogueSF(timeout)
    local player = Pride.Player
    local t = tick()
    while tick() - t < (timeout or 5) do
        local pg = player:FindFirstChild("PlayerGui")
        local gui = pg and pg:FindFirstChild("DialogueGui")
        if not gui then return true end
        local frame = gui:FindFirstChild("Frame")
        local options = frame and frame:FindFirstChild("Options")
        local opt = options and options:FindFirstChild("Option1")
        if opt then
            pcall(function()
                for _, conn in pairs(getconnections(opt.MouseButton1Click)) do
                    conn:Fire()
                end
            end)
        else
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(0, 8, 0, true, game, 1)
            end)
        end
        task.wait(0.05)
    end
    return false
end

local function useItemSF(itemName)
    local tool = findToolSF(itemName)
    if not tool then return false end
    equipToolSF(tool)
    task.wait(0.1)
    local t = tick()
    while tick() - t < 3 do
        clickDialogueOptionSF()
        if waitForDialogueSF(0.2) then break end
        task.wait(0.05)
    end
    task.wait(0.2)
    closeDialogueSF(3)
    task.wait(0.15)
    return true
end

function Pride.StandFarm.SetWanted(list)
    Pride.StandFarm.WantedStands = {}
    for _, name in ipairs(list) do
        Pride.StandFarm.WantedStands[name] = true
    end
end

function Pride.StandFarm.Toggle(state)
    Pride.StandFarm.Enabled = state == true
    if Pride.StandFarm.Enabled then
        if Pride.StandFarm.LoopThread then
            pcall(function() task.cancel(Pride.StandFarm.LoopThread) end)
        end
        Pride.StandFarm.LoopThread = task.spawn(Pride.StandFarm.Loop)
    else
        if Pride.StandFarm.LoopThread then
            pcall(function() task.cancel(Pride.StandFarm.LoopThread) end)
            Pride.StandFarm.LoopThread = nil
        end
    end
end

function Pride.StandFarm.Loop()
    local notify = Pride.Notify
    while Pride.StandFarm.Enabled do
        if hasStandSF() then
            local stand = getStandNameSF()
            if Pride.StandFarm.WantedStands[stand] then
                if notify then notify("Stand Farm", "Got wanted stand: " .. stand) end
                Pride.StandFarm.Enabled = false
                break
            end
            if Pride.StandFarm.KeepAnyShiny then
                local shiny = checkShinySF()
                if shiny and shiny ~= "None" and shiny ~= "nil" then
                    if notify then notify("Stand Farm", "Got shiny: " .. shiny) end
                    Pride.StandFarm.Enabled = false
                    break
                end
            end
        end
        if Pride.StandFarm.PityTarget > 0 and getPityCountSF() >= Pride.StandFarm.PityTarget then
            Pride.Player:Kick("Reached Pity Target")
            break
        end
        if countItemSF("Mysterious Arrow") == 0 or countItemSF("Rokakaka") == 0 then
            if notify then notify("Stand Farm", "No arrows/rokas, need farm") end
            task.wait(1)
        end
        if not hasStandSF() then
            if countItemSF("Mysterious Arrow") > 0 then
                learnSkillsSF()
                useItemSF("Mysterious Arrow")
            else
                task.wait(0.5)
            end
        else
            if not Pride.StandFarm.WantedStands[getStandNameSF()] then
                if countItemSF("Rokakaka") > 0 then
                    useItemSF("Rokakaka")
                else
                    task.wait(0.5)
                end
            end
        end
        task.wait(Pride.StandFarm.Delay)
    end
end

function Pride.StandFarm.Cleanup()
    Pride.StandFarm.Toggle(false)
end

return Pride.StandFarm
