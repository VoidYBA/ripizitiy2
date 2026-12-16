Pride = Pride or {}
Pride.AutoSell = {}

local loopThread = nil
local currentClickCount = 0

local function normalizeText(text)
    text = tostring(text or ""):lower()
    text = text:gsub("[%c%p]", " ")
    text = text:gsub("%s+", " ")
    return text:match("^%s*(.-)%s*$") or ""
end

local function findMerchantPrompt()
    local Workspace = Pride.Workspace
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("ProximityPrompt") then
            local parent = obj.Parent
            local matched = false
            local depth = 0
            while parent and parent ~= Workspace and depth < 6 do
                if tostring(parent.Name):lower():find("merchant", 1, true) then
                    matched = true
                    break
                end
                parent = parent.Parent
                depth = depth + 1
            end
            local otext = normalizeText(obj.ObjectText)
            local atext = normalizeText(obj.ActionText)
            if matched or otext:find("merchant", 1, true) or atext:find("merchant", 1, true) then
                return obj
            end
        end
    end
    return nil
end

local function equipSellTool(itemName)
    local player = Pride.Player
    local char = player.Character
    if not char then return nil end
    local hum = char:FindFirstChildWhichIsA("Humanoid")
    if not hum then return nil end
    local tool = player.Backpack:FindFirstChild(itemName)
    if not tool then tool = char:FindFirstChild(itemName) end
    if not tool then return nil end
    if tool.Parent == player.Backpack then
        local ok = pcall(function() hum:EquipTool(tool) end)
        if not ok then return nil end
        task.wait(0.15)
    end
    local deadline = tick() + 1
    while tool.Parent ~= char and tick() < deadline do task.wait() end
    return tool
end

local function forceClick(optionName)
    local player = Pride.Player
    local DialogueGui = player.PlayerGui:FindFirstChild("DialogueGui")
    if not DialogueGui then return end
    local Frame = DialogueGui:FindFirstChild("Frame")
    if not Frame then return end
    local Options = Frame:FindFirstChild("Options")
    if not Options then return end
    local Option = Options:FindFirstChild(optionName)
    if not Option then return end
    local TextButton = Option:FindFirstChild("TextButton")
    if not TextButton or not TextButton.Visible then return end
    for _, connection in pairs(getconnections(TextButton.MouseButton1Click)) do
        if connection.Function then
            pcall(function() connection.Function() end)
        else
            pcall(function() connection:Fire() end)
        end
    end
    pcall(function() TextButton:Activated() end)
end

local function sellLoop()
    while Pride.AutoSell.IsEnabled() do
        task.wait(0.1)
        local player = Pride.Player
        local DialogueGui = player.PlayerGui:FindFirstChild("DialogueGui")
        if not DialogueGui then
            local char = player.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                local equipped = false
                for _, itemName in ipairs(Pride.Utils.SELL_ITEMS_DEFAULT) do
                    if Pride.AutoSellItems[itemName] and Pride.Utils.CountItem(itemName) > 0 then
                        equipSellTool(itemName)
                        equipped = true
                        break
                    end
                end
                if equipped then
                    local prompt = findMerchantPrompt()
                    if prompt then
                        pcall(function() fireproximityprompt(prompt) end)
                    end
                    task.wait(0.5)
                end
            end
        else
            local targetOption = "Option1"
            if currentClickCount >= 2 then targetOption = "Option5" end
            local Options = DialogueGui.Frame and DialogueGui.Frame:FindFirstChild("Options")
            if Options and Options:FindFirstChild(targetOption) then
                forceClick(targetOption)
                if targetOption == "Option1" then
                    currentClickCount = currentClickCount + 1
                elseif targetOption == "Option5" then
                    currentClickCount = 0
                end
                task.wait(0.3)
            end
        end
    end
end

function Pride.AutoSell.Start()
    if loopThread then return end
    loopThread = task.spawn(sellLoop)
end

function Pride.AutoSell.Stop()
    if loopThread then
        pcall(function() task.cancel(loopThread) end)
        loopThread = nil
    end
    currentClickCount = 0
end

function Pride.AutoSell.IsEnabled()
    local cfg = Pride.AutoFarmConfig or {}
    return cfg.AutoSell == true
end

function Pride.AutoSell.Cleanup()
    Pride.AutoSell.Stop()
end

return Pride.AutoSell
