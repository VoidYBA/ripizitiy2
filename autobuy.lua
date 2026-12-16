Pride = Pride or {}
Pride.AutoBuy = {}

local buyThread = nil
local enabled = false

local function getLuckyArrowCount()
    local player = Pride.Player
    local count = 0
    if player.Backpack then
        for _, tool in ipairs(player.Backpack:GetChildren()) do
            if tool.Name == "Lucky Arrow" then count = count + 1 end
        end
    end
    if player.Character then
        for _, obj in ipairs(player.Character:GetChildren()) do
            if obj:IsA("Tool") and obj.Name == "Lucky Arrow" then count = count + 1 end
        end
    end
    return count
end

local function getPlayerMoney()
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

local function tryBuyLuckyArrow()
    if getPlayerMoney() < 75000 then return false end
    local maxLucky = Pride.Has2xInventory and 19 or 9
    if getLuckyArrowCount() >= maxLucky then return false end
    local player = Pride.Player
    local btn
    pcall(function()
        btn = player.PlayerGui.HUD.Main.Frames.Store.List.ItemShop.List["1x Lucky Arrow"]
    end)
    if not btn then return false end
    pcall(function()
        if firesignal then
            firesignal(btn.MouseButton1Click)
        elseif getconnections then
            for _, c in ipairs(getconnections(btn.MouseButton1Click)) do
                if c.Function then c.Function() else c:Fire() end
            end
        end
        if btn.Activated then btn:Activated() end
    end)
    return true
end

local function buyLoop()
    while enabled do
        task.wait(1)
        if enabled then tryBuyLuckyArrow() end
    end
end

function Pride.AutoBuy.Start()
    if buyThread then return end
    enabled = true
    buyThread = task.spawn(buyLoop)
end

function Pride.AutoBuy.Stop()
    enabled = false
    if buyThread then
        pcall(function() task.cancel(buyThread) end)
        buyThread = nil
    end
end

function Pride.AutoBuy.Cleanup()
    Pride.AutoBuy.Stop()
end

return Pride.AutoBuy
