if _G.PrideHubUnload then
    pcall(_G.PrideHubUnload)
    _G.PrideHubUnload = nil
end
if _G.PrideWindow then
    pcall(function() _G.PrideWindow:Destroy() end)
    _G.PrideWindow = nil
end
if _G.PrideGui then
    pcall(function() _G.PrideGui:Destroy() end)
    _G.PrideGui = nil
end
if _G.VoidYBAFarm then
    pcall(function()
        if _G.VoidYBAFarm.cleanup then _G.VoidYBAFarm.cleanup() end
    end)
    _G.VoidYBAFarm = nil
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local CoreGui = game:GetService("CoreGui")
local Drawing = Drawing or {}

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local BASE_URL = "https://raw.githubusercontent.com/VoidYBA/ripizitiy2/main/"

if game.PlaceId ~= 2809202155 then
    warn("[Pride Hub] Внимание! Ты инжектишь скрипт не в YBA.")
    task.spawn(function()
        task.wait(2)
        if Window and Window.Notify then
            Window:Notify({ Title = "Pride Hub", Content = "Ты инжектишь скрипт не в YBA! (ID: " .. game.PlaceId .. ")", Duration = 5 })
        end
    end)
end

local config = {
    Key = "C",
    AutoBlock_NPC = true,
    HideGuiKey = "K",
    FlyKey = "Z",
    Cooldown = 1.5,
    Enabled = false,
    RequireGloves = false,
    IdleEnabled = false,
    IdleTime = 3,
    IdleAnimId = "rbxassetid://104415085160740",
    SP_T_Enabled = false,
    OldSP_Enabled = false,
    OldBoxing_Enabled = false,
    Fly_Enabled = false,
    Fly_Speed = 0.5,
    Fly_NoClip = true,
    Invis_Enabled = false,
    SyncStand_Enabled = false,
    ESP_Enabled = false,
    ESP_ShowHP = true,
    ESP_ShowStand = true,
    ESP_ShowSpec = true,
    ESP_Chams = false,
    ESP_ChamsOutline = true,
    ESP_StunnedIndicator = true,
    ESP_Skeleton = false,
    HideNick_Enabled = false,
    HideNick_Text = "Pride Hub",
    Watermark_Enabled = true,
    AutoBarrage_Enabled = false,
    AutoBarrage_Dist = 3,
    AutoBarrage_Ping = 15,
    AutoBarrage_Time = 2,
    AutoBarrage_AutoAim = true,
    FOV_Enabled = false,
    AutoBlock_Radius = 15,
    AutoBlock_IgnoreFriends = false,
    FOV_Value = 70,
    AspectRatio_Enabled = false,
    AspectRatio_Value = 0.8,
    OldWater_Enabled = false,
    AutoBlock_Enabled = false,
    Tracker_Enabled = false,
    ItemESP_Enabled = false,
    SkyboxColor = "255, 255, 255",
    SFE_Enabled = false,
    SFE_Spam = false,
    SFE_Targets = {},
    InfJump_Enabled = false,
    LowHpSound_Enabled = false,
    BoostFPS_Enabled = false,
    Aim_Enabled = false,
    Aim_Predict = false,
    Aim_Bind = false,
    Aim_Mode = "Default",
    Aim_Key = "Q",
    Aim_Part = "HumanoidRootPart"
}

local configPath = "PrideHub_V13_Config.json"

local function saveConfig()
    if writefile then
        pcall(function()
            local toSave = {}
            for k, v in pairs(config) do
                if k ~= "SFE_Targets" then
                    toSave[k] = v
                end
            end
            writefile(configPath, HttpService:JSONEncode(toSave))
        end)
    end
end

local function loadConfig()
    if isfile and isfile(configPath) then
        pcall(function()
            local decoded = HttpService:JSONDecode(readfile(configPath))
            for k, v in pairs(decoded) do
                if config[k] ~= nil then
                    config[k] = v
                end
            end
        end)
    end
end
loadConfig()

local friendsList = {}
local friendsLoaded = false
local ignoreFriends = config.AutoBlock_IgnoreFriends or false

local function loadFriendsList()
    if friendsLoaded then return end
    task.spawn(function()
        pcall(function()
            local success, pages = pcall(function()
                return Players:GetFriendsAsync(player.UserId)
            end)
            if success and pages then
                while true do
                    for _, friend in ipairs(pages:GetCurrentPage()) do
                        friendsList[friend.Id] = true
                    end
                    if pages.IsFinished then break end
                    pages:AdvanceToNextPageAsync()
                end
            end
            friendsLoaded = true
        end)
    end)
end

if ignoreFriends and not friendsLoaded then
    loadFriendsList()
end

local OldSP_StandAnimId = "rbxassetid://6048287469"
local OldSP_UserAnimId = "rbxassetid://6048287117"
local InvisAnimId = "rbxassetid://72675993856360"
local SP_T_KEY = "T"
local DEFAULT_WALKSPEED = 16
local currentWeatherIndex = 1
local weatherValues = {"Sunny", "Rainy", "Foggy", "Snowy"}
local originalFOV = camera.FieldOfView
local OldBoxing_AnimId1 = "rbxassetid://11886827025"
local OldBoxing_AnimId2 = "rbxassetid://11886825775"
local OldBoxing_Replacement1 = "rbxassetid://4211804997"
local OldBoxing_Replacement2 = "rbxassetid://4095625816"
local oldBoxingTracks = {}
local lastDashTime = 0
local lastSPTTime = 0
local spTSpinning = false
local shuffleBlockUntil = 0
local oldSPTrack = nil
local oldSPStandTrack = nil
local invisTrack = nil
local idleTrack = nil
local idleTimer = 0
local idlePlaying = false
local connections = {}
local originalAutoRotate = true
local skyboxOriginalColor = nil
local infJumpConn = nil
local aspectConn = nil
local lowHpSoundPlayed = false
local trackers = {}
local itemESPObjects = {}
local aimActive = false
local aimTarget = nil
local originalAimCFrame = nil
local noclipEnabled = false
local noclipConnection = nil

local function getStandMorph()
    local living = Workspace:FindFirstChild("Living")
    if not living then return nil end
    local livingPlayer = living:FindFirstChild(player.Name)
    if not livingPlayer then return nil end
    return livingPlayer:FindFirstChild("StandMorph")
end

local function hasBoxingGloves()
    local character = player.Character
    if not character then return false end
    for _, tool in ipairs(character:GetChildren()) do
        if tool:IsA("Tool") then
            local name = tostring(tool.Name):lower()
            if name:find("boxing") or name:find("glove") then return true end
        end
    end
    return false
end

local function doShuffle()
    if not config.Enabled then return end
    if config.RequireGloves and not hasBoxingGloves() then return end
    if tick() - lastDashTime < config.Cooldown then return end
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    lastDashTime = tick()
    shuffleBlockUntil = tick() + 0.15
    if _G.PrideCreateCooldown then
        _G.PrideCreateCooldown("MOVE STACKING SHUFFLE", config.Cooldown, config.Cooldown, false)
        task.delay(0.2, function() _G.PrideCreateCooldown("Shuffle Repair", 0.1, 0.1, true) end)
    end
    firesignal(ReplicatedStorage.ClientFX.OnClientEvent,
        "Boxing Shuffle",
        {
            Windup_Speed = 1,
            ExtraDashPower = 1.5,
            Windup_Duration = 0.3,
            Origin = hrp
        }
    )
end

local function doSpin()
    if not config.SP_T_Enabled then return end
    if spTSpinning then return end
    local hud = player.PlayerGui:FindFirstChild("HUD")
    if hud and hud:FindFirstChild("Cooldowns") and hud.Cooldowns:FindFirstChild("Frame") then
        local sfCD = hud.Cooldowns.Frame:FindFirstChild("STAR FINGER")
        if sfCD then
            local cdVal = sfCD:FindFirstChild("Cooldown")
            if cdVal and cdVal.Value > 0 then return end
        end
    end
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not hrp or not humanoid then return end
    spTSpinning = true
    lastSPTTime = tick()
    local originalAutoRotate = humanoid.AutoRotate
    humanoid.AutoRotate = false
    local startTime = tick()
    local spinConn
    spinConn = RunService.Heartbeat:Connect(function()
        if tick() - startTime >= 1.2 then
            spinConn:Disconnect()
            spTSpinning = false
            if humanoid and humanoid.Parent then humanoid.AutoRotate = originalAutoRotate end
            return
        end
        local hrpNow = character:FindFirstChild("HumanoidRootPart")
        if not hrpNow then spinConn:Disconnect() return end
        local pos = hrpNow.Position
        local currentYaw = math.atan2(-hrpNow.CFrame.LookVector.X, -hrpNow.CFrame.LookVector.Z)
        hrpNow.CFrame = CFrame.new(pos) * CFrame.Angles(0, currentYaw + math.rad(150), 0)
    end)
    table.insert(connections, spinConn)
end

local FlyState = { Keys = {W = 0, A = 0, S = 0, D = 0}, Connections = {} }
local KeyInfo = {
    W = {Operator = "+", Direction = "LookVector"},
    A = {Operator = "-", Direction = "RightVector"},
    S = {Operator = "-", Direction = "LookVector"},
    D = {Operator = "+", Direction = "RightVector"},
}

local function getCharacter() return player.Character or player.CharacterAdded:Wait() end
local function getHRP() local ch = getCharacter() return ch and ch:FindFirstChild("HumanoidRootPart") end
local function getHumanoid() local ch = getCharacter() return ch and ch:FindFirstChildWhichIsA("Humanoid") end
local function getHorse() return Workspace:FindFirstChild(player.Name .. "'s Horse") end
local function getMass(model) local mass = 0 for _, v in pairs(model:GetDescendants()) do if v:IsA("BasePart") then mass = mass + v:GetMass() end end return mass end
local function mathOp(op, a, b) if op == "-" then return a - b elseif op == "+" then return a + b end end

local function clearFlyConnections()
    for _, c in pairs(FlyState.Connections) do pcall(function() c:Disconnect() end) end
    FlyState.Connections = {}
end

local function enableFlyNoClip()
    local ch = player.Character
    if not ch then return end
    FlyState.NoClipConnection = RunService.Stepped:Connect(function()
        local char = player.Character
        if not char then return end
        for _, v in pairs(char:GetDescendants()) do
            if v:IsA("BasePart") then v.CanCollide = false end
        end
    end)
end

local function disableFlyNoClip()
    if FlyState.NoClipConnection then
        pcall(function() FlyState.NoClipConnection:Disconnect() end)
        FlyState.NoClipConnection = nil
    end
    local char = player.Character
    if char then
        for _, v in pairs(char:GetDescendants()) do
            if v:IsA("BasePart") then v.CanCollide = true end
        end
    end
end

local function enableFly()
    if FlyState.Enabled then return end
    FlyState.Enabled = true
    for key in pairs(FlyState.Keys) do
        if UserInputService:IsKeyDown(Enum.KeyCode[key]) then FlyState.Keys[key] = 1 end
    end
    table.insert(FlyState.Connections, UserInputService.InputBegan:Connect(function(key, typing)
        if typing then return end
        local name = key.KeyCode.Name
        if FlyState.Keys[name] ~= nil then FlyState.Keys[name] = 1 end
    end))
    table.insert(FlyState.Connections, UserInputService.InputEnded:Connect(function(key, typing)
        if typing then return end
        local name = key.KeyCode.Name
        if FlyState.Keys[name] ~= nil then FlyState.Keys[name] = 0 end
    end))
    if config.Fly_NoClip then enableFlyNoClip() end
    table.insert(FlyState.Connections, RunService.RenderStepped:Connect(function()
        if not FlyState.Enabled then return end
        local char = player.Character
        local hum = getHumanoid()
        local hrp = getHRP()
        if not char or not hum or not hrp then return end
        local horse = getHorse()
        local onHorse = horse and horse:FindFirstChild("Seat") and horse.Seat.Occupant == hum
        if not onHorse then
            hum.WalkSpeed = 0
            hum.JumpPower = 0
            hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Workspace.CurrentCamera.CFrame.LookVector)
            local mass = getMass(char)
            local velocity = Vector3.new(0, mass / Workspace.Gravity, 0)
            for key, pressed in pairs(FlyState.Keys) do
                if pressed ~= 0 then
                    velocity = mathOp(KeyInfo[key].Operator, velocity, hrp.CFrame[KeyInfo[key].Direction] * (config.Fly_Speed * 25) * mass)
                end
            end
            hrp.Velocity = velocity
        else
            local horseHum = horse:FindFirstChildWhichIsA("Humanoid")
            local primary = horse.PrimaryPart
            if horseHum then horseHum.WalkSpeed = 0 horseHum.JumpPower = 0 end
            local speedVal = horse:FindFirstChild("Speed")
            if speedVal then speedVal.Value = 0 end
            if primary then
                primary.CFrame = CFrame.new(primary.Position, primary.Position + Workspace.CurrentCamera.CFrame.LookVector)
                local mass = getMass(horse)
                local velocity = Vector3.new(0, mass / Workspace.Gravity, 0)
                for key, pressed in pairs(FlyState.Keys) do
                    if pressed ~= 0 then
                        velocity = mathOp(KeyInfo[key].Operator, velocity, primary.CFrame[KeyInfo[key].Direction] * (config.Fly_Speed * 25) * mass)
                    end
                end
                primary.Velocity = velocity
            end
        end
    end))
end

local function disableFly()
    if not FlyState.Enabled then return end
    FlyState.Enabled = false
    clearFlyConnections()
    disableFlyNoClip()
    local hum = getHumanoid()
    if hum then hum.WalkSpeed = DEFAULT_WALKSPEED end
end

local function setNoclip(state)
    noclipEnabled = state
    if state then
        if noclipConnection then noclipConnection:Disconnect() end
        noclipConnection = RunService.Stepped:Connect(function()
            if noclipEnabled and player.Character then
                for _, part in pairs(player.Character:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end
        end)
    else
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        if player.Character then
            for _, part in pairs(player.Character:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = true end
            end
        end
    end
end

Pride = Pride or {}
Pride.Config = config
Pride.Player = player
Pride.Players = Players
Pride.Workspace = Workspace
Pride.RunService = RunService
Pride.UserInputService = UserInputService
Pride.ReplicatedStorage = ReplicatedStorage
Pride.TweenService = TweenService
Pride.Lighting = Lighting
Pride.VirtualInputManager = VirtualInputManager
Pride.TeleportService = TeleportService
Pride.MarketplaceService = MarketplaceService
Pride.HttpService = HttpService
Pride.CoreGui = CoreGui
Pride.FriendsList = friendsList
Pride.Connections = connections
Pride.Camera = camera
Pride.Drawing = Drawing
Pride.SaveConfig = saveConfig
Pride.LoadConfig = loadConfig
Pride.GetStandMorph = getStandMorph
Pride.HasBoxingGloves = hasBoxingGloves
Pride.DoShuffle = doShuffle
Pride.DoSpin = doSpin
Pride.EnableFly = enableFly
Pride.DisableFly = disableFly
Pride.GetCharacter = getCharacter
Pride.GetHRP = getHRP
Pride.GetHumanoid = getHumanoid
Pride.GetHorse = getHorse
Pride.GetMass = getMass
Pride.MathOp = mathOp
Pride.IsFriendsLoaded = function() return friendsLoaded end
Pride.LoadFriendsList = loadFriendsList
Pride.SetIgnoreFriends = function(v) ignoreFriends = v config.AutoBlock_IgnoreFriends = v saveConfig() end
Pride.GetIgnoreFriends = function() return ignoreFriends end
Pride.DEFAULT_WALKSPEED = DEFAULT_WALKSPEED
Pride.OldSP_StandAnimId = OldSP_StandAnimId
Pride.OldSP_UserAnimId = OldSP_UserAnimId
Pride.InvisAnimId = InvisAnimId
Pride.SP_T_KEY = SP_T_KEY
Pride.InvisTrack = function() return invisTrack end
Pride.SetInvisTrack = function(t) invisTrack = t end
Pride.IdleTrack = function() return idleTrack end
Pride.SetIdleTrack = function(t) idleTrack = t end
Pride.IdleTimer = function() return idleTimer end
Pride.SetIdleTimer = function(t) idleTimer = t end
Pride.IdlePlaying = function() return idlePlaying end
Pride.SetIdlePlaying = function(v) idlePlaying = v end
Pride.OldSPTrack = function() return oldSPTrack end
Pride.SetOldSPTrack = function(t) oldSPTrack = t end
Pride.OldSPStandTrack = function() return oldSPStandTrack end
Pride.SetOldSPStandTrack = function(t) oldSPStandTrack = t end
Pride.OldBoxingTracks = oldBoxingTracks
Pride.OldBoxing_Replacement1 = OldBoxing_Replacement1
Pride.OldBoxing_Replacement2 = OldBoxing_Replacement2
Pride.OldBoxing_AnimId1 = OldBoxing_AnimId1
Pride.OldBoxing_AnimId2 = OldBoxing_AnimId2
Pride.OriginalFOV = originalFOV
Pride.SkyboxOriginalColor = function() return skyboxOriginalColor end
Pride.SetSkyboxOriginalColor = function(c) skyboxOriginalColor = c end
Pride.AspectConn = function() return aspectConn end
Pride.SetAspectConn = function(c) aspectConn = c end
Pride.InfJumpConn = function() return infJumpConn end
Pride.SetInfJumpConn = function(c) infJumpConn = c end
Pride.Trackers = trackers
Pride.ItemESPObjects = itemESPObjects
Pride.LowHpSoundPlayed = function() return lowHpSoundPlayed end
Pride.SetLowHpSoundPlayed = function(v) lowHpSoundPlayed = v end
Pride.AimActive = function() return aimActive end
Pride.SetAimActive = function(v) aimActive = v end
Pride.AimTarget = function() return aimTarget end
Pride.SetAimTarget = function(v) aimTarget = v end
Pride.OriginalAimCFrame = function() return originalAimCFrame end
Pride.SetOriginalAimCFrame = function(c) originalAimCFrame = c end
Pride.LastDashTime = function() return lastDashTime end
Pride.SetLastDashTime = function(v) lastDashTime = v end
Pride.LastSPTTime = function() return lastSPTTime end
Pride.SetLastSPTTime = function(v) lastSPTTime = v end
Pride.SpTSpinning = function() return spTSpinning end
Pride.SetSpTSpinning = function(v) spTSpinning = v end
Pride.ShuffleBlockUntil = function() return shuffleBlockUntil end
Pride.SetShuffleBlockUntil = function(v) shuffleBlockUntil = v end
Pride.OriginalAutoRotate = function() return originalAutoRotate end
Pride.SetOriginalAutoRotate = function(v) originalAutoRotate = v end
Pride.CurrentWeatherIndex = function() return currentWeatherIndex end
Pride.SetCurrentWeatherIndex = function(v) currentWeatherIndex = v end
Pride.WeatherValues = weatherValues
Pride.FlyState = FlyState
Pride.ClearFlyConnections = clearFlyConnections
Pride.EnableFlyNoClip = enableFlyNoClip
Pride.DisableFlyNoClip = disableFlyNoClip
Pride.SetNoclip = setNoclip

Pride.Utils = {}

Pride.Utils.CountItem = function(name)
    local count = 0
    if player.Backpack then
        for _, tool in ipairs(player.Backpack:GetChildren()) do
            if tool.Name == name then count = count + 1 end
        end
    end
    if player.Character then
        for _, obj in ipairs(player.Character:GetChildren()) do
            if obj:IsA("Tool") and obj.Name == name then count = count + 1 end
        end
    end
    return count
end

Pride.Utils.SELL_ITEMS_DEFAULT = {
    "Gold Coin", "Rokakaka", "Pure Rokakaka", "Mysterious Arrow",
    "Diamond", "Ancient Scroll", "Caesar's Headband", "Stone Mask",
    "Rib Cage of The Saint's Corpse", "Quinton's Glove",
    "Zeppeli's Hat", "Lucky Arrow", "Lucky Stone Mask", "Clackers",
    "Steel Ball", "Dio's Diary"
}

local BaseMaxAmounts = {
    ["Gold Coin"] = 45, ["Rokakaka"] = 25, ["Pure Rokakaka"] = 10,
    ["Mysterious Arrow"] = 25, ["Diamond"] = 30, ["Ancient Scroll"] = 10,
    ["Caesar's Headband"] = 10, ["Stone Mask"] = 10,
    ["Rib Cage of The Saint's Corpse"] = 20, ["Quinton's Glove"] = 10,
    ["Zeppeli's Hat"] = 10, ["Lucky Arrow"] = 10, ["Lucky Stone Mask"] = 10,
    ["Clackers"] = 10, ["Steel Ball"] = 10, ["Dio's Diary"] = 10,
}

Pride.MaxItemAmounts = {}
for k, v in pairs(BaseMaxAmounts) do Pride.MaxItemAmounts[k] = v end

local has2xInventory = false
local GAMEPASS_2X_INVENTORY = 14597778
task.spawn(function()
    pcall(function()
        has2xInventory = MarketplaceService:UserOwnsGamePassAsync(player.UserId, GAMEPASS_2X_INVENTORY)
    end)
    if has2xInventory then
        for k, v in pairs(BaseMaxAmounts) do Pride.MaxItemAmounts[k] = v * 2 end
    end
    Pride.Has2xInventory = has2xInventory
end)
Pride.Has2xInventory = has2xInventory

Pride.Utils.GetMaxAmount = function(name)
    return Pride.MaxItemAmounts[name] or 0
end

Pride.Utils.IsItemFull = function(name)
    local cap = Pride.MaxItemAmounts[name]
    if not cap then return false end
    return Pride.Utils.CountItem(name) >= cap
end

Pride.Utils.GetItemPosition = function(item)
    if item:IsA("Model") then
        local mesh = item:FindFirstChildWhichIsA("MeshPart", true)
        if mesh then return mesh.Position end
        local primary = item.PrimaryPart
        if primary then return primary.Position end
        for _, d in ipairs(item:GetChildren()) do
            if d:IsA("BasePart") then return d.Position end
        end
    elseif item:IsA("BasePart") then
        return item.Position
    end
    return nil
end

Pride.Utils.GetItemProximityPrompt = function(item)
    if not item then return nil end
    if item:IsA("Model") then
        local mesh = item:FindFirstChildWhichIsA("MeshPart", true)
        if mesh then
            local prox = mesh:FindFirstChildWhichIsA("ProximityPrompt")
            if prox then return prox end
        end
        return item:FindFirstChildWhichIsA("ProximityPrompt", true)
    elseif item:IsA("BasePart") then
        return item:FindFirstChildWhichIsA("ProximityPrompt")
    end
    return nil
end

Pride.Utils.GetItemName = function(item)
    if not item then return "" end
    local prox = Pride.Utils.GetItemProximityPrompt(item)
    if prox and prox.ObjectText and prox.ObjectText ~= "" then
        return prox.ObjectText
    end
    return item.Name
end

Pride.Utils.IsItemAvailable = function(item)
    if not item or not item.Parent then return false end
    if item:IsA("Model") then
        for _, d in ipairs(item:GetChildren()) do
            if d:IsA("BasePart") and d.Transparency < 0.95 then return true end
        end
        return false
    elseif item:IsA("BasePart") then
        return item.Transparency < 0.95
    end
    return false
end

Pride.Utils.GetItemFolder = function()
    local spawns = workspace:FindFirstChild("Item_Spawns")
    if not spawns then return nil end
    return spawns:FindFirstChild("Items")
end

Pride.Utils.GetAllItems = function()
    local folder = Pride.Utils.GetItemFolder()
    if not folder then return {} end
    local items = {}
    for _, item in ipairs(folder:GetChildren()) do
        if Pride.Utils.IsItemAvailable(item) then
            local name = Pride.Utils.GetItemName(item)
            if Pride.AutoCollectItems[name] ~= false and not Pride.Utils.IsItemFull(name) then
                local pos = Pride.Utils.GetItemPosition(item)
                if pos then table.insert(items, {item = item, pos = pos, name = name}) end
            end
        end
    end
    return items
end

local AutofarmConfig = {
    FPSCap = 60,
    RenderDistance = 5,
    RemoveTrees = false,
    ServerHop = false,
    TPOffset = 10,
    TPSpeed = 1.0,
    TPCooldown = 0.15,
    AutoSell = false,
    WebhookURL = "",
    CameraInItem = false,
    ShowClock = true,
    OptLowGraphics = false,
    OptDisableShadows = false,
    OptRemoveParticles = false,
    OptRemoveWeather = false,
    AutoReconnect = false,
}

local AutoSellItems = {}
local AutoCollectItems = {}
for _, name in ipairs(Pride.Utils.SELL_ITEMS_DEFAULT) do
    AutoSellItems[name] = true
    AutoCollectItems[name] = true
end

Pride.AutoSellItems = AutoSellItems
Pride.AutoCollectItems = AutoCollectItems
Pride.AutoFarmConfig = AutofarmConfig

local AUTOFARM_CONFIG_FILE = "pride_autofarm_config.json"

local function loadAutofarmConfig()
    if isfile and isfile(AUTOFARM_CONFIG_FILE) then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(AUTOFARM_CONFIG_FILE))
        end)
        if ok and type(data) == "table" then
            for k, v in pairs(data) do
                if k ~= "AutoSellItems" and k ~= "AutoCollectItems" then
                    AutofarmConfig[k] = v
                end
            end
            if type(data.AutoSellItems) == "table" then
                for k, v in pairs(data.AutoSellItems) do AutoSellItems[k] = v end
            end
            if type(data.AutoCollectItems) == "table" then
                for k, v in pairs(data.AutoCollectItems) do AutoCollectItems[k] = v end
            end
        end
    end
end

local function saveAutofarmConfig()
    if writefile then
        local out = {}
        for k, v in pairs(AutofarmConfig) do out[k] = v end
        out.AutoSellItems = AutoSellItems
        out.AutoCollectItems = AutoCollectItems
        pcall(function()
            writefile(AUTOFARM_CONFIG_FILE, HttpService:JSONEncode(out))
        end)
    end
end
loadAutofarmConfig()
Pride.SaveAutofarmConfig = saveAutofarmConfig

local function loadModule(name)
    local url = BASE_URL .. name .. ".lua"
    local ok, res = pcall(function()
        local source = game:HttpGet(url)
        local fn = loadstring(source)
        if not fn then error("compile failed") end
        return fn()
    end)
    if not ok then
        warn("[Pride Hub] Failed to load module: " .. name .. " | " .. tostring(res))
        return nil
    end
    return res
end

local AIRFLOW_LIBRARY_URL = "https://raw.githubusercontent.com/VoidYBA/gulya/refs/heads/main/airflownewrep"
local libraryOk, AirflowLibrary = pcall(function()
    local source = game:HttpGet(AIRFLOW_LIBRARY_URL)
    assert(type(source) == "string" and #source > 0, "The Airflow library returned an empty response")
    local chunk, compileError = loadstring(source)
    assert(chunk, compileError or "Could not compile Airflow library")
    return chunk()
end)

if not libraryOk or type(AirflowLibrary) ~= "table" then
    warn("[Pride Hub] Could not load the Airflow library: " .. tostring(AirflowLibrary))
    return
end

pcall(function() AirflowLibrary:PreloadIcons() end)

local Window = AirflowLibrary:CreateWindow({
    Name = "Pride Hub",
    Title = "Pride Hub",
    Theme = "Default",
    LoadingSubtitle = "script by Profi",
    Icon = "",
    Size = UDim2.fromOffset(800, 600),
    MinSize = Vector2.new(700, 500),
    MaxSize = Vector2.new(1400, 1000),
    ToggleUIKeybind = "RightControl",
    OpenButton = { Title = "Pride Hub", Icon = "" },
    KeepOnScreen = true,
    MaxNotifications = 4,
    Loading = {
        Enabled = true,
        Duration = 1.1,
        Title = "Pride Hub",
        Text = "Preparing Pride Hub",
        Steps = { "Loading components", "Building controls", "Ready" },
    },
    ConfigurationSaving = { Enabled = false },
    Parent = game:GetService("CoreGui"),
})
_G.PrideWindow = Window
Pride.Window = Window

Pride.Notify = function(title, content, duration)
    if Window and Window.Notify then
        pcall(function()
            Window:Notify({ Title = title, Content = content, Duration = duration or 3 })
        end)
    end
end

Pride.AutoBlock = loadModule("autoblock")
Pride.ESP = loadModule("esp")
Pride.Barrage = loadModule("barrage")
Pride.SFE = loadModule("sfe")
Pride.AutoFarm = loadModule("autofarm")
Pride.AutoSell = loadModule("autosell")
Pride.AutoBuy = loadModule("autobuy")
Pride.ThreeDOff = loadModule("3doff")
Pride.SkinChanger = loadModule("skinchanger")
Pride.Finishers = loadModule("finishers")
Pride.Emotes = loadModule("emotes")
Pride.StandPilot = loadModule("pilot")

if Pride.ESP then
    if Pride.ESP.Start then Pride.ESP.Start() end
    if Pride.ESP.Set then Pride.ESP.Set(config.ESP_Enabled) end
end

local PlayerTab = Window:Tab({ Title = "Player 🏃", Icon = "user" })
local ModifiersTab = Window:Tab({ Title = "Modifiers ✨", Icon = "sparkles" })
local VisualsTab = Window:Tab({ Title = "Visuals 👁", Icon = "eye" })
local AutofarmTab = Window:Tab({ Title = "Autofarm 🌾", Icon = "leaf" })
local SkinChangerTab = Window:Tab({ Title = "Skin Changer 🎨", Icon = "palette" })
local SettingsTab = Window:Tab({ Title = "Settings ⚙", Icon = "settings" })

local ChowderTextures = {
    { name = "Cosmic",  id = "5837152878" },
    { name = "YBA",     id = "16989979226" },
    { name = "Rainbow", id = "2845339141" },
    { name = "Nurik",   id = "8301494574" },
}
local chowderActive = false
local chowderSurfaces = {}
local chowderOriginalDecals = {}
local chowderOriginalParts = {}
local chowderCurrentTexture = "5837152878"
local chowderTileSize = 128
local chowderTexSize = 1024
local chowderFaces = {Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom}

local function clearChowder()
    for part, guis in pairs(chowderSurfaces) do
        if part and part.Parent then
            for _, gui in ipairs(guis) do
                if gui and gui.Parent then gui:Destroy() end
            end
        end
    end
    chowderSurfaces = {}
    for decal, transp in pairs(chowderOriginalDecals) do
        if decal and decal.Parent then decal.Transparency = transp end
    end
    chowderOriginalDecals = {}
    for part, data in pairs(chowderOriginalParts) do
        if part and part.Parent then
            part.Transparency = data.transparency
            part.Color = data.color
        end
    end
    chowderOriginalParts = {}
end

local function createChowderForPart(part, textureId)
    local guis = {}
    for _, face in ipairs(chowderFaces) do
        local sg = Instance.new("SurfaceGui")
        sg.Name = "PrideChowderSG"
        sg.Face = face
        sg.AlwaysOnTop = true
        sg.LightInfluence = 0
        sg.Brightness = 1
        sg.PixelsPerStud = 64
        sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        sg.Parent = part
        local il = Instance.new("ImageLabel")
        il.Name = "PrideChowderImg"
        il.BackgroundTransparency = 1
        il.Size = UDim2.new(1, 0, 1, 0)
        il.Image = "rbxassetid://" .. textureId
        il.ScaleType = Enum.ScaleType.Tile
        il.TileSize = UDim2.new(0, chowderTileSize, 0, chowderTileSize)
        il.ImageRectSize = Vector2.new(chowderTexSize, chowderTexSize)
        il.ImageRectOffset = Vector2.new(0, 0)
        il.Parent = sg
        table.insert(guis, sg)
    end
    return guis
end

local function applyChowderToCharacter(char, textureId)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            if not chowderOriginalParts[part] then
                chowderOriginalParts[part] = { transparency = part.Transparency, color = part.Color }
            end
            part.Transparency = 0
            for _, child in ipairs(part:GetChildren()) do
                if (child:IsA("Decal") or child:IsA("Texture")) and child.Name ~= "PrideChowderSG" then
                    if chowderOriginalDecals[child] == nil then
                        chowderOriginalDecals[child] = child.Transparency
                    end
                    child.Transparency = 1
                end
            end
            local existing = part:FindFirstChild("PrideChowderSG")
            if existing then
                for _, c in ipairs(part:GetChildren()) do
                    if c.Name == "PrideChowderSG" then c:Destroy() end
                end
            end
            chowderSurfaces[part] = createChowderForPart(part, textureId)
        end
    end
end

local function refreshChowder()
    clearChowder()
    if not chowderActive then return end
    local char = player.Character
    if not char then return end
    applyChowderToCharacter(char, chowderCurrentTexture)
end

local function updateChowderScreenSpace()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local vp = camera.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    for part, guis in pairs(chowderSurfaces) do
        if part and part.Parent then
            local pos, onScreen = camera:WorldToViewportPoint(part.Position)
            if onScreen then
                local ox = (pos.X % chowderTileSize)
                local oy = (pos.Y % chowderTileSize)
                for _, sg in ipairs(guis) do
                    if sg and sg.Parent then
                        local il = sg:FindFirstChild("PrideChowderImg")
                        if il then
                            il.ImageRectOffset = Vector2.new(ox, oy)
                        end
                    end
                end
            else
                for _, sg in ipairs(guis) do
                    if sg and sg.Parent then
                        local il = sg:FindFirstChild("PrideChowderImg")
                        if il then il.ImageRectOffset = Vector2.new(0, 0) end
                    end
                end
            end
        end
    end
end

local ChowderSection = VisualsTab:Section({ Title = "Chowder Effect" })
ChowderSection:Toggle({ Title = "Enable Chowder", Value = false, Callback = function(v)
    chowderActive = v
    refreshChowder()
end })
ChowderSection:Dropdown({
    Title = "Texture",
    Values = {"Cosmic", "YBA", "Rainbow", "Nurik"},
    Default = "Cosmic",
    Callback = function(selected)
        for _, t in ipairs(ChowderTextures) do
            if t.name == selected then
                chowderCurrentTexture = t.id
                if chowderActive then refreshChowder() end
                break
            end
        end
    end,
})

player.CharacterAdded:Connect(function(char)
    task.wait(0.3)
    if chowderActive then refreshChowder() end
end)

table.insert(connections, RunService.RenderStepped:Connect(function()
    if chowderActive then
        pcall(updateChowderScreenSpace)
    end
end))

table.insert(connections, RunService.Heartbeat:Connect(function()
    if not chowderActive then return end
    local char = player.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and not chowderSurfaces[part] then
                if not chowderOriginalParts[part] then
                    chowderOriginalParts[part] = { transparency = part.Transparency, color = part.Color }
                end
                part.Transparency = 0
                for _, child in ipairs(part:GetChildren()) do
                    if (child:IsA("Decal") or child:IsA("Texture")) and child.Name ~= "PrideChowderSG" then
                        if chowderOriginalDecals[child] == nil then
                            chowderOriginalDecals[child] = child.Transparency
                        end
                        child.Transparency = 1
                    end
                end
                chowderSurfaces[part] = createChowderForPart(part, chowderCurrentTexture)
            end
        end
    end
end))

local PlayerSection1 = PlayerTab:Section({ Title = "Move Stacking Boxing Shuffle" })
PlayerSection1:Toggle({ Title = "Enable MS Shuffle", Value = config.Enabled, Callback = function(v) config.Enabled = v saveConfig() end })
PlayerSection1:Toggle({ Title = "Require Gloves", Value = config.RequireGloves, Callback = function(v) config.RequireGloves = v saveConfig() end })
PlayerSection1:Slider({ Title = "Cooldown", Min = 0.1, Max = 5, Step = 0.1, Default = config.Cooldown, Callback = function(v) config.Cooldown = v saveConfig() end })
PlayerSection1:Input({ Title = "Shuffle Keybind", Value = config.Key, Placeholder = "Key", Callback = function(v) config.Key = v saveConfig() end })

local PlayerSection2 = PlayerTab:Section({ Title = "Fly" })
PlayerSection2:Toggle({ Title = "Enable Fly", Value = config.Fly_Enabled, Callback = function(v) config.Fly_Enabled = v if v then enableFly() else disableFly() end saveConfig() end })
PlayerSection2:Input({ Title = "Fly Keybind", Value = config.FlyKey, Placeholder = "Key", Callback = function(v) config.FlyKey = v saveConfig() end })
PlayerSection2:Toggle({ Title = "Fly NoClip", Value = config.Fly_NoClip, Callback = function(v) config.Fly_NoClip = v saveConfig() end })
PlayerSection2:Slider({ Title = "Fly Speed", Min = 0.1, Max = 5, Step = 0.1, Default = config.Fly_Speed, Callback = function(v) config.Fly_Speed = v saveConfig() end })

local PlayerSection3 = PlayerTab:Section({ Title = "Instant Jump (No CD)" })
PlayerSection3:Toggle({ Title = "Enable Instant Jump", Value = config.InfJump_Enabled, Callback = function(v)
    config.InfJump_Enabled = v
    if v then
        if infJumpConn then infJumpConn:Disconnect() end
        infJumpConn = RunService.Heartbeat:Connect(function()
            local char = player.Character
            if char and config.InfJump_Enabled then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.UseJumpPower = true
                    hum.JumpPower = 50
                    if hum:GetState() == Enum.HumanoidStateType.Landed or hum:GetState() == Enum.HumanoidStateType.Running then
                        hum.JumpPower = 50
                    end
                end
            end
        end)
    else
        if infJumpConn then infJumpConn:Disconnect() infJumpConn = nil end
    end
    saveConfig()
end })

local PlayerSection4 = PlayerTab:Section({ Title = "Invisible" })
PlayerSection4:Toggle({ Title = "Enable Invis", Value = config.Invis_Enabled, Callback = function(v)
    config.Invis_Enabled = v
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if v then
        local anim = Instance.new("Animation")
        anim.AnimationId = InvisAnimId
        invisTrack = hum:LoadAnimation(anim)
        invisTrack.Looped = true
        invisTrack:Play()
        invisTrack.TimePosition = 0.3
        invisTrack:AdjustWeight(1, 0.2)
        hum.WalkSpeed = 0
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    else
        if invisTrack then invisTrack:Stop() invisTrack = nil end
        hum.WalkSpeed = DEFAULT_WALKSPEED
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = true end
        end
    end
    saveConfig()
end })

local PlayerSectionNoclip = PlayerTab:Section({ Title = "Noclip" })
PlayerSectionNoclip:Toggle({ Title = "Enable Noclip", Value = false, Callback = function(v) setNoclip(v) end })

local PlayerSection5 = PlayerTab:Section({ Title = "Auto Barrage" })
PlayerSection5:Toggle({ Title = "Enable Auto Barrage", Value = config.AutoBarrage_Enabled, Callback = function(v) config.AutoBarrage_Enabled = v saveConfig() end })
PlayerSection5:Toggle({ Title = "Auto-Aim to Enemy", Value = config.AutoBarrage_AutoAim, Callback = function(v) config.AutoBarrage_AutoAim = v saveConfig() end })
PlayerSection5:Slider({ Title = "Distance (Studs)", Min = 1, Max = 7, Step = 1, Default = config.AutoBarrage_Dist, Callback = function(v) config.AutoBarrage_Dist = v saveConfig() end })
PlayerSection5:Slider({ Title = "Ping/Delay (ms)", Min = 0, Max = 100, Step = 1, Default = config.AutoBarrage_Ping, Callback = function(v) config.AutoBarrage_Ping = v saveConfig() end })
PlayerSection5:Slider({ Title = "Barrage Time (s)", Min = 0, Max = 6, Step = 0.1, Default = config.AutoBarrage_Time, Callback = function(v) config.AutoBarrage_Time = v saveConfig() end })

local PlayerSection6 = PlayerTab:Section({ Title = "Auto Block (F)" })
PlayerSection6:Toggle({ Title = "Enable Auto Block", Value = config.AutoBlock_Enabled, Callback = function(v) config.AutoBlock_Enabled = v saveConfig() end })
PlayerSection6:Toggle({ Title = "Ignore Friends", Value = ignoreFriends, Callback = function(v)
    ignoreFriends = v
    config.AutoBlock_IgnoreFriends = v
    if v and not friendsLoaded then loadFriendsList() end
    saveConfig()
end })
PlayerSection6:Toggle({ Title = "Auto Block on NPC", Value = config.AutoBlock_NPC, Callback = function(v) config.AutoBlock_NPC = v saveConfig() end })
PlayerSection6:Slider({ Title = "Scan Radius (Studs)", Min = 5, Max = 50, Step = 1, Default = config.AutoBlock_Radius, Callback = function(v) config.AutoBlock_Radius = v saveConfig() end })

local PlayerSection8 = PlayerTab:Section({ Title = "Aim" })
PlayerSection8:Toggle({ Title = "Enable Aim", Value = config.Aim_Enabled, Callback = function(v) config.Aim_Enabled = v saveConfig() end })
PlayerSection8:Toggle({ Title = "Aim Bind", Value = config.Aim_Bind, Callback = function(v) config.Aim_Bind = v saveConfig() end })
PlayerSection8:Input({ Title = "Aim Keybind", Value = config.Aim_Key, Placeholder = "Key", Callback = function(v) config.Aim_Key = v saveConfig() end })
PlayerSection8:Toggle({ Title = "Predict", Value = config.Aim_Predict, Callback = function(v) config.Aim_Predict = v saveConfig() end })
PlayerSection8:Dropdown({ Title = "Aim Mode", Values = {"Default", "Silent"}, Default = config.Aim_Mode, Callback = function(v) config.Aim_Mode = v saveConfig() end })
PlayerSection8:Dropdown({ Title = "Aim Part", Values = {"HumanoidRootPart", "Head"}, Default = config.Aim_Part, Callback = function(v) config.Aim_Part = v saveConfig() end })

local PlayerSection7 = PlayerTab:Section({ Title = "Sticky Fingers Exploit" })
PlayerSection7:Toggle({ Title = "Enable SFE", Value = config.SFE_Enabled, Callback = function(v)
    config.SFE_Enabled = v
    if not v and Pride.SFE then Pride.SFE.Clear() end
    saveConfig()
end })
PlayerSection7:Toggle({ Title = "Auto Spam T, Z, X", Value = config.SFE_Spam, Callback = function(v) config.SFE_Spam = v saveConfig() end })

local sfePlayerList = PlayerSection7:Dropdown({
    Title = "Select Players",
    Values = {},
    Multi = true,
    Callback = function(selected)
        if Pride.SFE then Pride.SFE.SetTargets(selected) end
    end
})

local function refreshSfeDropdown()
    local names = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player then table.insert(names, p.Name) end
    end
    pcall(function() sfePlayerList:Refresh(names, true) end)
end
refreshSfeDropdown()
Players.PlayerAdded:Connect(refreshSfeDropdown)
Players.PlayerRemoving:Connect(function(p)
    if Pride.SFE then Pride.SFE.Targets[p] = nil end
    refreshSfeDropdown()
end)

local UnlockerSection = PlayerTab:Section({ Title = "Unlocker 🔓" })

if Pride.Finishers then
    UnlockerSection:Toggle({ Title = "Enable Finisher System", Value = true, Callback = function(v)
        Pride.Finishers.SetEnabled(v)
    end })
    UnlockerSection:Slider({ Title = "Finisher Cooldown (s)", Min = 0, Max = 30, Step = 0.5, Default = 4, Callback = function(v)
        Pride.Finishers.SetCooldown(v)
    end })
    UnlockerSection:Button({ Title = "Test Selected Finisher", Callback = function()
        Pride.Finishers.Test()
    end })

    local finisherDropdown = UnlockerSection:Dropdown({
        Title = "Selected Finisher",
        Values = {},
        Default = nil,
        Callback = function(v)
            Pride.Finishers.SetSelected(v)
        end,
    })

    local function refreshFinishersDropdown()
        local names = Pride.Finishers.FinisherNames
        if #names == 0 then return end
        pcall(function() finisherDropdown:Refresh(names, true) end)
    end
    refreshFinishersDropdown()
end

if Pride.Emotes then
    UnlockerSection:Button({ Title = "Unlock All YBA Emotes", Callback = function()
        Pride.Emotes.UnlockAll()
    end })
    UnlockerSection:Button({ Title = "Hook Network (Emotes)", Callback = function()
        Pride.Emotes.HookNetwork()
    end })
end

if Pride.StandPilot then
    local StandPilotSection = PlayerTab:Section({ Title = "Stand Pilot" })
    StandPilotSection:Button({ Title = "Toggle Stand", Callback = function()
        Pride.StandPilot.ToggleStand()
    end })
    StandPilotSection:Toggle({ Title = "Stand Pilot", Value = false, Callback = function(enabled)
        Pride.StandPilot.SetEnabled(enabled)
    end })
    StandPilotSection:Slider({ Title = "Walk Speed", Min = 1, Max = 100, Step = 1, Default = 16, Callback = function(value)
        Pride.StandPilot.SetWalkSpeed(value)
    end })
    StandPilotSection:Slider({ Title = "Run Speed", Min = 1, Max = 150, Step = 1, Default = 44, Callback = function(value)
        Pride.StandPilot.SetRunSpeed(value)
    end })
    StandPilotSection:Toggle({ Title = "Inf Pilot Range", Value = false, Callback = function(enabled)
        Pride.StandPilot.SetInfiniteRange(enabled)
    end })
end

local ModSection1 = ModifiersTab:Section({ Title = "Star Finger 360" })
ModSection1:Toggle({ Title = "Enable Star Finger 360", Value = config.SP_T_Enabled, Callback = function(v) config.SP_T_Enabled = v saveConfig() end })

local ModSection2 = ModifiersTab:Section({ Title = "OLD YBA" })
ModSection2:Toggle({ Title = "Old SP Enabled", Value = config.OldSP_Enabled, Callback = function(v)
    config.OldSP_Enabled = v
    if not v then
        if oldSPTrack then oldSPTrack:Stop() oldSPTrack = nil end
        if oldSPStandTrack then oldSPStandTrack:Stop() oldSPStandTrack = nil end
    end
    saveConfig()
end })
ModSection2:Toggle({ Title = "Old Boxing Move's", Value = config.OldBoxing_Enabled, Callback = function(v)
    config.OldBoxing_Enabled = v
    if not v then
        for _, track in ipairs(oldBoxingTracks) do
            pcall(function() track:Stop() end)
        end
        oldBoxingTracks = {}
    end
    saveConfig()
end })

local ModSection4 = ModifiersTab:Section({ Title = "BM After Kill" })
ModSection4:Toggle({ Title = "Idle Enabled", Value = config.IdleEnabled, Callback = function(v)
    config.IdleEnabled = v
    if not v then
        if idleTrack then idleTrack:Stop() idleTrack = nil end
        idlePlaying = false
    end
    saveConfig()
end })
ModSection4:Slider({ Title = "Idle Time", Min = 0, Max = 10, Step = 1, Default = config.IdleTime, Callback = function(v) config.IdleTime = v saveConfig() end })

local VisSection1 = VisualsTab:Section({ Title = "Player ESP" })
VisSection1:Toggle({ Title = "Enable ESP", Value = config.ESP_Enabled, Callback = function(v)
    config.ESP_Enabled = v
    if Pride.ESP and Pride.ESP.Set then Pride.ESP.Set(v) end
    saveConfig()
end })
VisSection1:Toggle({ Title = "Show HP", Value = config.ESP_ShowHP, Callback = function(v) config.ESP_ShowHP = v saveConfig() end })
VisSection1:Toggle({ Title = "Show Stand", Value = config.ESP_ShowStand, Callback = function(v) config.ESP_ShowStand = v saveConfig() end })
VisSection1:Toggle({ Title = "Show Spec", Value = config.ESP_ShowSpec, Callback = function(v) config.ESP_ShowSpec = v saveConfig() end })
VisSection1:Toggle({ Title = "Stunned Indicator", Value = config.ESP_StunnedIndicator, Callback = function(v) config.ESP_StunnedIndicator = v saveConfig() end })
VisSection1:Toggle({ Title = "Chams", Value = config.ESP_Chams, Callback = function(v) config.ESP_Chams = v saveConfig() end })
VisSection1:Toggle({ Title = "Chams Outline", Value = config.ESP_ChamsOutline, Callback = function(v)
    config.ESP_ChamsOutline = v
    if Pride.ESP and Pride.ESP.SetChamsOutline then Pride.ESP.SetChamsOutline(v) end
    saveConfig()
end })
VisSection1:Toggle({ Title = "Skeleton ESP", Value = config.ESP_Skeleton, Callback = function(v)
    config.ESP_Skeleton = v
    saveConfig()
end })
VisSection1:Toggle({ Title = "Enable Tracker", Value = config.Tracker_Enabled, Callback = function(v) config.Tracker_Enabled = v saveConfig() end })

local VisSection2 = VisualsTab:Section({ Title = "Hide Name" })
VisSection2:Toggle({ Title = "Enable Hide Name", Value = config.HideNick_Enabled, Callback = function(v)
    config.HideNick_Enabled = v
    if v then enableHideNick() else disableHideNick() end
    saveConfig()
end })
VisSection2:Input({ Title = "Replacement Text", Value = config.HideNick_Text, Callback = function(text) config.HideNick_Text = text saveConfig() end })

local VisSection3 = VisualsTab:Section({ Title = "Camera FOV" })
VisSection3:Toggle({ Title = "Enable FOV", Value = config.FOV_Enabled, Callback = function(v)
    config.FOV_Enabled = v
    if not v then camera.FieldOfView = originalFOV end
    saveConfig()
end })
VisSection3:Slider({ Title = "FOV Value", Min = 50, Max = 120, Step = 1, Default = config.FOV_Value, Callback = function(v)
    config.FOV_Value = v
    if config.FOV_Enabled then camera.FieldOfView = v end
    saveConfig()
end })

local VisSection4 = VisualsTab:Section({ Title = "Aspect Ratio" })
VisSection4:Toggle({ Title = "Enable Aspect Ratio", Value = config.AspectRatio_Enabled, Callback = function(v)
    config.AspectRatio_Enabled = v
    if aspectConn then aspectConn:Disconnect() aspectConn = nil end
    if v then
        aspectConn = RunService.RenderStepped:Connect(function()
            camera.CFrame = camera.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, config.AspectRatio_Value, 0, 0, 0, 1)
        end)
        table.insert(connections, aspectConn)
    end
    saveConfig()
end })
VisSection4:Slider({ Title = "Aspect Ratio Value", Min = 0.1, Max = 1, Step = 0.01, Default = config.AspectRatio_Value, Callback = function(v)
    config.AspectRatio_Value = v
    saveConfig()
end })

local VisSection6 = VisualsTab:Section({ Title = "Item ESP" })
VisSection6:Toggle({ Title = "Enable Item ESP", Value = config.ItemESP_Enabled, Callback = function(v) config.ItemESP_Enabled = v saveConfig() end })

local VisSection8 = VisualsTab:Section({ Title = "Watermark" })
VisSection8:Toggle({ Title = "Enable Watermark", Value = config.Watermark_Enabled, Callback = function(v)
    config.Watermark_Enabled = v
    WatermarkGui.Enabled = v
    saveConfig()
end })

local VisSection9 = VisualsTab:Section({ Title = "Map" })
local oldWaterOriginalColor = Color3.fromRGB(0, 0, 0)
VisSection9:Toggle({ Title = "Old Water", Value = config.OldWater_Enabled, Callback = function(v)
    config.OldWater_Enabled = v
    local map = Workspace:FindFirstChild("Map")
    if map and map:FindFirstChild("IMPORTANT") and map.IMPORTANT:FindFirstChild("Ocean") then
        local ocean = map.IMPORTANT.Ocean
        if v then
            local wtm = ocean:FindFirstChild("WaterTextMaterial")
            if wtm then wtm:Destroy() end
            local oldColor = ocean.Color
            oldWaterOriginalColor = Color3.fromRGB(oldColor.R, oldColor.G, oldColor.B)
            ocean.Color = Color3.fromRGB(88, 177, 255)
        else
            ocean.Color = oldWaterOriginalColor
        end
    end
    saveConfig()
end })
VisSection9:Input({ Title = "Skybox Color", Value = config.SkyboxColor, Callback = function(text)
    config.SkyboxColor = text
    local r, g, b = text:match("(%d+),%s*(%d+),%s*(%d+)")
    if r and g and b then
        if not skyboxOriginalColor then skyboxOriginalColor = Lighting.FogColor end
        Lighting.Ambient = Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))
        Lighting.OutdoorAmbient = Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))
    end
    saveConfig()
end })
VisSection9:Button({ Title = "Delete Event Decore", Callback = function()
    local map = Workspace:FindFirstChild("Map")
    if map then
        local deleted = false
        local hallow = map:FindFirstChild("Halloween_Parts")
        if hallow then hallow:Destroy() deleted = true end
        local xmas = map:FindFirstChild("Christmas_Parts")
        if xmas then xmas:Destroy() deleted = true end
        if deleted then
            Window:Notify({ Title = "Pride Hub", Content = "Deleted Decor!", Duration = 3 })
        else
            Window:Notify({ Title = "Pride Hub", Content = "NO EVENT NOW", Duration = 3 })
        end
    end
end })
VisSection9:Button({ Title = "Change Weather", Callback = function()
    local weatherVal = Workspace:FindFirstChild("Weather")
    if weatherVal and weatherVal:IsA("StringValue") then
        currentWeatherIndex = currentWeatherIndex + 1
        if currentWeatherIndex > #weatherValues then currentWeatherIndex = 1 end
        weatherVal.Value = weatherValues[currentWeatherIndex]
    end
end })

local VisSection11 = VisualsTab:Section({ Title = "Boost FPS" })
VisSection11:Toggle({ Title = "Enable Boost FPS", Value = config.BoostFPS_Enabled, Callback = function(v)
    config.BoostFPS_Enabled = v
    if v then
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                obj.CastShadow = false
                if obj:IsA("MeshPart") then obj.TextureID = "" end
            end
            if obj:IsA("Decal") or obj:IsA("Texture") then obj.Texture = "" end
            if obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then obj:Destroy() end
        end
    end
    saveConfig()
end })

if Pride.SkinChanger then
    local skinTabSection = SkinChangerTab:Section({ Title = "Select Stand" })
    skinTabSection:Dropdown({
        Title = "Stand",
        Values = Pride.SkinChanger.GetStandNames(),
        Default = Pride.SkinChanger.GetStandNames()[1],
        Callback = function(selected)
            Pride.SkinChanger.ApplyByStand(selected)
        end,
    })

    local skinButtonsSection = SkinChangerTab:Section({ Title = "Skins" })
    for _, skin in ipairs(Pride.SkinChanger.SKINS_CONFIG) do
        local hasId = skin.Id and skin.Id ~= ""
        skinButtonsSection:Button({
            Title = hasId and skin.Name or (skin.Name .. " — No skin yet"),
            Callback = function()
                Pride.SkinChanger.Apply(skin.Name)
            end,
        })
    end

    local skinOrigBtn = SkinChangerTab:Section({ Title = "Reset" })
    skinOrigBtn:Button({
        Title = "Original Stand (Off)",
        Callback = function()
            Pride.SkinChanger.Clear()
        end,
    })
end

local SettingsSection = SettingsTab:Section({ Title = "GUI Settings" })
SettingsSection:Input({ Title = "Hide GUI Keybind", Value = config.HideGuiKey, Callback = function(k) config.HideGuiKey = k saveConfig() end })

local AutofarmSection1 = AutofarmTab:Section({ Title = "Farm Controls" })
AutofarmSection1:Toggle({ Title = "Autofarm", Value = false, Callback = function(v)
    if not Pride.AutoFarm then return end
    if v then Pride.AutoFarm.Start() else Pride.AutoFarm.Stop() end
end })
AutofarmSection1:Toggle({ Title = "3D OFF (AFK Farm)", Value = false, Callback = function(v)
    if Pride.ThreeDOff then Pride.ThreeDOff.Set(v) end
end })
AutofarmSection1:Toggle({ Title = "Camera in Item", Value = AutofarmConfig.CameraInItem, Callback = function(v)
    AutofarmConfig.CameraInItem = v
    saveAutofarmConfig()
end })
AutofarmSection1:Toggle({ Title = "Random TP", Value = true, Callback = function(v)
    if Pride.AutoFarm then Pride.AutoFarm.RandomTP = v end
end })
AutofarmSection1:Toggle({ Title = "Auto Buy Lucky Arrow", Value = false, Callback = function(v)
    if not Pride.AutoBuy then return end
    if v then Pride.AutoBuy.Start() else Pride.AutoBuy.Stop() end
end })

local AutofarmSection2 = AutofarmTab:Section({ Title = "TP Settings" })
AutofarmSection2:Slider({ Title = "TP Cooldown (s)", Min = 0, Max = 1, Step = 0.01, Default = AutofarmConfig.TPCooldown or 0.15, Callback = function(v)
    AutofarmConfig.TPCooldown = v
    saveAutofarmConfig()
end })
AutofarmSection2:Slider({ Title = "TP Offset", Min = 0, Max = 40, Step = 1, Default = AutofarmConfig.TPOffset, Callback = function(v)
    AutofarmConfig.TPOffset = v
    saveAutofarmConfig()
end })
AutofarmSection2:Slider({ Title = "TP Speed (s)", Min = 0.8, Max = 1.2, Step = 0.01, Default = AutofarmConfig.TPSpeed, Callback = function(v)
    AutofarmConfig.TPSpeed = math.floor(v * 100) / 100
    saveAutofarmConfig()
end })

local AutofarmSection4 = AutofarmTab:Section({ Title = "Auto Sell" })
AutofarmSection4:Toggle({ Title = "Auto Sell Loop", Value = AutofarmConfig.AutoSell, Callback = function(v)
    AutofarmConfig.AutoSell = v
    saveAutofarmConfig()
    if not Pride.AutoSell then return end
    if v then Pride.AutoSell.Start() else Pride.AutoSell.Stop() end
end })
AutofarmSection4:Input({ Title = "Webhook URL", Value = AutofarmConfig.WebhookURL or "", Placeholder = "https://discord.com/api/webhooks/...", Callback = function(text)
    AutofarmConfig.WebhookURL = text
    saveAutofarmConfig()
end })

for _, itemName in ipairs(Pride.Utils.SELL_ITEMS_DEFAULT) do
    AutofarmSection4:Toggle({ Title = "Sell: " .. itemName, Value = AutoSellItems[itemName] ~= false, Callback = function(v)
        AutoSellItems[itemName] = v
        saveAutofarmConfig()
    end })
end

local AutofarmSection5 = AutofarmTab:Section({ Title = "Collect Items" })
AutofarmSection5:Button({ Title = "ALL ON", Callback = function()
    for _, itemName in ipairs(Pride.Utils.SELL_ITEMS_DEFAULT) do AutoCollectItems[itemName] = true end
    saveAutofarmConfig()
    Window:Notify({ Title = "Pride Hub", Content = "All collect items ON", Duration = 2 })
end })
AutofarmSection5:Button({ Title = "ALL OFF", Callback = function()
    for _, itemName in ipairs(Pride.Utils.SELL_ITEMS_DEFAULT) do AutoCollectItems[itemName] = false end
    saveAutofarmConfig()
    Window:Notify({ Title = "Pride Hub", Content = "All collect items OFF", Duration = 2 })
end })
for _, itemName in ipairs(Pride.Utils.SELL_ITEMS_DEFAULT) do
    AutofarmSection5:Toggle({ Title = "Collect: " .. itemName, Value = AutoCollectItems[itemName] ~= false, Callback = function(v)
        AutoCollectItems[itemName] = v
        saveAutofarmConfig()
    end })
end

local WatermarkGui = Instance.new("ScreenGui")
WatermarkGui.Name = "PrideWatermark"
WatermarkGui.ResetOnSpawn = false
WatermarkGui.Enabled = config.Watermark_Enabled
WatermarkGui.Parent = player:WaitForChild("PlayerGui")
_G.PrideGui = WatermarkGui

local WMFrame = Instance.new("Frame")
WMFrame.Size = UDim2.new(0, 250, 0, 30)
WMFrame.Position = UDim2.new(0.5, -125, 0, 0)
WMFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
WMFrame.BackgroundTransparency = 0.5
WMFrame.BorderSizePixel = 0
WMFrame.Parent = WatermarkGui
local wmCorner = Instance.new("UICorner")
wmCorner.CornerRadius = UDim.new(0, 15)
wmCorner.Parent = WMFrame

local WMText = Instance.new("TextLabel")
WMText.Size = UDim2.new(1, 0, 1, 0)
WMText.BackgroundTransparency = 1
WMText.Text = "Pride Hub | 00:00 | 0ms | 60 FPS"
WMText.TextColor3 = Color3.new(1, 1, 1)
WMText.Font = Enum.Font.GothamBold
WMText.TextSize = 12
WMText.Parent = WMFrame

local BlockTimerGui = Instance.new("ScreenGui")
BlockTimerGui.Name = "PrideBlockTimer"
BlockTimerGui.ResetOnSpawn = false
BlockTimerGui.Parent = player:WaitForChild("PlayerGui")

local BTRect = Instance.new("Frame")
BTRect.Size = UDim2.new(0, 150, 0, 30)
BTRect.Position = UDim2.new(0.5, -75, 0, 35)
BTRect.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
BTRect.BackgroundTransparency = 0.5
BTRect.BorderSizePixel = 0
BTRect.Visible = false
BTRect.Parent = BlockTimerGui
local btCorner = Instance.new("UICorner")
btCorner.CornerRadius = UDim.new(0, 15)
btCorner.Parent = BTRect

local BTText = Instance.new("TextLabel")
BTText.Size = UDim2.new(1, 0, 1, 0)
BTText.BackgroundTransparency = 1
BTText.Text = "Barrage"
BTText.TextColor3 = Color3.new(1, 0.3, 0.3)
BTText.Font = Enum.Font.GothamBold
BTText.TextSize = 14
BTText.Parent = BTRect

if Pride.Barrage then Pride.Barrage.SetUI(BTText, BTRect) end

local function hideNick()
    local targetName = player.Name
    local replacement = config.HideNick_Text
    local function process(gui)
        if gui:IsA("TextLabel") or gui:IsA("TextButton") or gui:IsA("TextBox") then
            if gui.Text == targetName then gui.Text = replacement end
        end
    end
    for _, gui in ipairs(player.PlayerGui:GetDescendants()) do process(gui) end
    for _, gui in ipairs(Workspace:GetDescendants()) do process(gui) end
end

local hideNickConn = nil

local function enableHideNick()
    if hideNickConn then return end
    hideNickConn = Workspace.DescendantAdded:Connect(function(obj)
        if config.HideNick_Enabled then
            task.wait()
            if config.HideNick_Enabled and obj and obj.Parent then
                if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                    if obj.Text == player.Name then obj.Text = config.HideNick_Text end
                end
            end
        end
    end)
end

local function disableHideNick()
    if hideNickConn then hideNickConn:Disconnect() hideNickConn = nil end
end

if config.HideNick_Enabled then enableHideNick() end

task.spawn(function()
    while task.wait(1) do
        if config.Watermark_Enabled then
            local time = os.date("%H:%M")
            local ping = player:GetNetworkPing() * 1000
            local fps = math.floor(1 / RunService.RenderStepped:Wait())
            WMText.Text = string.format("Pride Hub | %s | %dms | %d FPS", time, math.floor(ping), fps)
        end
    end
end)

task.spawn(function()
    while task.wait(1) do
        if config.HideNick_Enabled then hideNick() end
    end
end)

task.spawn(function()
    while task.wait(0.1) do
        local char = player.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                if hum.Health / hum.MaxHealth < 0.2 and not lowHpSoundPlayed then
                    lowHpSoundPlayed = true
                    local s = Instance.new("Sound")
                    s.SoundId = "rbxassetid://91265646712549"
                    s.Volume = 1
                    s.Looped = false
                    s.Parent = Workspace
                    s:Play()
                    s.Ended:Connect(function() s:Destroy() end)
                elseif hum.Health / hum.MaxHealth >= 0.2 then
                    lowHpSoundPlayed = false
                end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.05) do
        if Pride.Barrage then
            Pride.Barrage.Check()
            Pride.Barrage.UpdateUI()
        end
        if Pride.AutoBlock then Pride.AutoBlock.Check() end
    end
end)

task.spawn(function()
    while task.wait(0.1) do
        if config.OldBoxing_Enabled then
            local char = player.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then
                    for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
                        local id = tostring(track.Animation.AnimationId)
                        local replacement = nil
                        local speed = 0.85
                        if id:find("11886827025") then replacement = OldBoxing_Replacement1
                        elseif id:find("11886825775") then replacement = OldBoxing_Replacement2 end
                        if replacement then
                            track:Stop(0)
                            local found = false
                            for _, data in ipairs(oldBoxingTracks) do
                                if data.id == replacement and data.track.IsPlaying then
                                    data.track:AdjustSpeed(speed)
                                    found = true
                                    break
                                end
                            end
                            if not found then
                                local anim = Instance.new("Animation")
                                anim.AnimationId = replacement
                                local newTrack = hum:LoadAnimation(anim)
                                newTrack:Play()
                                newTrack:AdjustSpeed(speed)
                                newTrack.Stopped:Connect(function()
                                    for i, data in ipairs(oldBoxingTracks) do
                                        if data.track == newTrack then
                                            table.remove(oldBoxingTracks, i)
                                            break
                                        end
                                    end
                                end)
                                table.insert(oldBoxingTracks, {track = newTrack, id = replacement})
                            end
                        end
                    end
                end
            end
        else
            if #oldBoxingTracks > 0 then
                for _, data in ipairs(oldBoxingTracks) do
                    pcall(function() data.track:Stop() end)
                end
                oldBoxingTracks = {}
            end
        end
    end
end)

RunService.Heartbeat:Connect(function(dt)
    local char = player.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if config.Invis_Enabled and hum then
            for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
                if track.Animation.AnimationId ~= InvisAnimId then track:Stop(0) end
            end
            if not invisTrack or not invisTrack.IsPlaying then
                local anim = Instance.new("Animation")
                anim.AnimationId = InvisAnimId
                invisTrack = hum:LoadAnimation(anim)
                invisTrack.Looped = true
                invisTrack:Play()
                invisTrack:AdjustWeight(1, 0)
            end
            invisTrack.TimePosition = 0.3
        end
        if config.IdleEnabled and hum then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                if hum.MoveDirection.Magnitude > 0.1 or hum.JumpPower > 0 then
                    idleTimer = 0
                    if idleTrack then idleTrack:Stop() idleTrack = nil idlePlaying = false end
                else
                    idleTimer = idleTimer + dt
                    if idleTimer >= config.IdleTime and not idlePlaying then
                        if not idleTrack then
                            local anim = Instance.new("Animation")
                            anim.AnimationId = config.IdleAnimId
                            idleTrack = hum:LoadAnimation(anim)
                            idleTrack.Looped = true
                        end
                        idleTrack:Play()
                        idleTrack:AdjustWeight(1, 0)
                        idlePlaying = true
                    end
                    if idlePlaying and idleTrack then
                        idleTrack:AdjustWeight(1, 0)
                        if not idleTrack.IsPlaying then idleTrack:Play() end
                    end
                end
            end
        else
            if idlePlaying and idleTrack then
                idleTrack:Stop() idleTrack = nil idlePlaying = false
            end
        end
        if config.OldSP_Enabled then
            local standMorph = getStandMorph()
            if standMorph then
                local hum = standMorph:FindFirstChildOfClass("Humanoid")
                if hum then
                    if not oldSPStandTrack or not oldSPStandTrack.IsPlaying then
                        if oldSPStandTrack then oldSPStandTrack:Stop() end
                        local anim = Instance.new("Animation")
                        anim.AnimationId = OldSP_StandAnimId
                        oldSPStandTrack = hum:LoadAnimation(anim)
                        oldSPStandTrack.Looped = true
                        oldSPStandTrack:Play()
                        oldSPStandTrack:AdjustWeight(1, 0)
                    end
                end
                if char then
                    local hum2 = char:FindFirstChildOfClass("Humanoid")
                    if hum2 then
                        if not oldSPTrack or not oldSPTrack.IsPlaying then
                            if oldSPTrack then oldSPTrack:Stop() end
                            local anim = Instance.new("Animation")
                            anim.AnimationId = OldSP_UserAnimId
                            oldSPTrack = hum2:LoadAnimation(anim)
                            oldSPTrack.Looped = true
                            oldSPTrack:Play()
                            oldSPTrack:AdjustWeight(1, 0)
                        end
                    end
                end
            else
                if oldSPTrack then oldSPTrack:Stop() oldSPTrack = nil end
                if oldSPStandTrack then oldSPStandTrack:Stop() oldSPStandTrack = nil end
            end
        end
    end
    if config.Tracker_Enabled then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character then
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local screenPos, onScreen = camera:WorldToViewportPoint(hrp.Position)
                    if onScreen then
                        if not trackers[p] then
                            trackers[p] = Drawing.new("Line")
                            trackers[p].Thickness = 2
                            trackers[p].Color = Color3.fromRGB(160, 80, 255)
                            trackers[p].Transparency = 1
                        end
                        trackers[p].From = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y)
                        trackers[p].To = Vector2.new(screenPos.X, screenPos.Y)
                        trackers[p].Visible = true
                    else
                        if trackers[p] then trackers[p].Visible = false end
                    end
                end
            end
        end
        for p, line in pairs(trackers) do
            if not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then
                line.Visible = false
            end
        end
    else
        for p, line in pairs(trackers) do
            line:Remove()
            trackers[p] = nil
        end
    end
    if config.ItemESP_Enabled then
        local spawns = Workspace:FindFirstChild("Item_Spawns")
        local itemsFolder = spawns and spawns:FindFirstChild("Items")
        if itemsFolder then
            for _, model in ipairs(itemsFolder:GetChildren()) do
                if model:IsA("Model") then
                    local prox = model:FindFirstChildWhichIsA("ProximityPrompt", true)
                    local itemName = prox and prox.ObjectText and prox.ObjectText ~= "" and prox.ObjectText or model.Name
                    local box = itemESPObjects[model]
                    if not box or not box.ad or not box.ad.Parent then
                        if box then
                            if box.ad then box.ad:Destroy() end
                            if box.bb then box.bb:Destroy() end
                        end
                        local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
                        if root then
                            local ad = Instance.new("BoxHandleAdornment")
                            ad.Size = root.Size + Vector3.new(0.5, 0.5, 0.5)
                            ad.Adornee = root
                            ad.AlwaysOnTop = true
                            ad.ZIndex = 5
                            ad.Transparency = 0.4
                            ad.Color3 = Color3.fromRGB(255, 255, 0)
                            ad.Parent = root
                            local bb = Instance.new("BillboardGui")
                            bb.Size = UDim2.new(0, 150, 0, 20)
                            bb.StudsOffset = Vector3.new(0, 2, 0)
                            bb.AlwaysOnTop = true
                            bb.Parent = root
                            local tl = Instance.new("TextLabel")
                            tl.Size = UDim2.new(1, 0, 1, 0)
                            tl.BackgroundTransparency = 1
                            tl.Text = itemName
                            tl.TextColor3 = Color3.fromRGB(255, 255, 0)
                            tl.TextSize = 14
                            tl.Font = Enum.Font.GothamBold
                            tl.Parent = bb
                            itemESPObjects[model] = { ad = ad, bb = bb, tl = tl }
                        end
                    else
                        if box.tl then box.tl.Text = itemName end
                    end
                end
            end
        end
        for model, data in pairs(itemESPObjects) do
            if not model or not model.Parent then
                if data.ad then data.ad:Destroy() end
                if data.bb then data.bb:Destroy() end
                itemESPObjects[model] = nil
            end
        end
    else
        for model, data in pairs(itemESPObjects) do
            if data.ad then data.ad:Destroy() end
            if data.bb then data.bb:Destroy() end
            itemESPObjects[model] = nil
        end
    end
    if config.SFE_Enabled and Pride.SFE then Pride.SFE.Apply() end
end)

RunService.RenderStepped:Connect(function()
    if config.FOV_Enabled then
        if camera.FieldOfView ~= config.FOV_Value then
            camera.FieldOfView = config.FOV_Value
        end
    end
end)

task.spawn(function()
    while task.wait(3) do
        if config.SFE_Enabled and config.SFE_Spam and Pride.SFE then
            Pride.SFE.SpamKeys()
        end
    end
end)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp or input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.LeftShift then return end
    if input.KeyCode == Enum.KeyCode.E then
        if Pride.Barrage then
            Pride.Barrage.SetHoldingE(true)
            Pride.Barrage.TriggerRestart()
        end
    end
    if input.KeyCode == Enum.KeyCode[config.FlyKey] then
        config.Fly_Enabled = not config.Fly_Enabled
        if config.Fly_Enabled then enableFly() else disableFly() end
        saveConfig()
        return
    end
    if input.KeyCode == Enum.KeyCode[config.HideGuiKey] then
        Window:Toggle()
        return
    end
    if input.KeyCode == Enum.KeyCode[config.Key] then doShuffle() end
    if input.KeyCode == Enum.KeyCode[SP_T_KEY] then doSpin() end
    if config.Aim_Enabled and config.Aim_Bind and input.KeyCode == Enum.KeyCode[config.Aim_Key] then
        aimActive = true
    end
end)

UserInputService.InputEnded:Connect(function(input, gp)
    if input.KeyCode == Enum.KeyCode.E then
        if Pride.Barrage then Pride.Barrage.SetHoldingE(false) end
    end
    if config.Aim_Enabled and config.Aim_Bind and input.KeyCode == Enum.KeyCode[config.Aim_Key] then
        aimActive = false
        if config.Aim_Mode == "Silent" and originalAimCFrame then
            camera.CFrame = originalAimCFrame
        end
    end
end)

local function getClosestTarget()
    local char = player.Character
    if not char then return nil end
    local myHrp = char:FindFirstChild("HumanoidRootPart")
    if not myHrp then return nil end
    local closest = math.huge
    local target = nil
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local tHrp = p.Character:FindFirstChild("HumanoidRootPart")
            if tHrp then
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local part = p.Character:FindFirstChild(config.Aim_Part) or tHrp
                    if part then
                        local dist = (part.Position - myHrp.Position).Magnitude
                        if dist < closest and dist < 500 then
                            closest = dist
                            target = part
                        end
                    end
                end
            end
        end
    end
    return target
end

RunService.RenderStepped:Connect(function()
    if not config.Aim_Enabled then return end
    if config.Aim_Bind and not aimActive then return end
    local target = getClosestTarget()
    if not target then return end
    local targetPos = target.Position
    if config.Aim_Predict then
        local velocity = target.AssemblyLinearVelocity
        local ping = player:GetNetworkPing()
        targetPos = targetPos + velocity * ping * 2
    end
    if config.Aim_Mode == "Default" then
        local myHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if myHrp then
            local myPos = camera.CFrame.Position
            camera.CFrame = CFrame.lookAt(myPos, targetPos)
        end
    elseif config.Aim_Mode == "Silent" then
        originalAimCFrame = camera.CFrame
        camera.CFrame = CFrame.lookAt(camera.CFrame.Position, targetPos)
    end
end)

_G.PrideCreateCooldown = function(abilityName, cooldownDuration, duration, isFake)
    local playerGui = player:WaitForChild("PlayerGui")
    local hud = playerGui:WaitForChild("HUD", 5)
    if not hud then return end
    local cooldowns = hud:WaitForChild("Cooldowns", 5)
    if not cooldowns then return end
    local cooldownsFrame = cooldowns:WaitForChild("Frame", 5)
    if not cooldownsFrame then return end
    local existing = cooldownsFrame:FindFirstChild(abilityName)
    if existing then existing:Destroy() end
    local moveStack = Instance.new("ImageButton")
    moveStack.Name = abilityName
    moveStack.Size = UDim2.new(0.193, 0, 0.076, 0)
    moveStack.Position = UDim2.new(0.806, 0, 0.796, 0)
    moveStack.BackgroundTransparency = 1
    moveStack.Image = "rbxassetid://10041182185"
    moveStack.ImageColor3 = Color3.new(1, 1, 1)
    moveStack.ScaleType = Enum.ScaleType.Stretch
    moveStack.SliceCenter = Rect.new(190, 78, 504, 78)
    moveStack.Parent = cooldownsFrame
    local skillName = Instance.new("TextLabel")
    skillName.Name = "SkillName"
    skillName.Size = UDim2.new(0.973, 0, 0.41, 0)
    skillName.Position = UDim2.new(0.174, 0, 0.1, 0)
    skillName.AnchorPoint = Vector2.new(0.5, 0)
    skillName.BackgroundTransparency = 1
    skillName.Text = abilityName
    skillName.TextColor3 = Color3.new(1, 1, 1)
    skillName.Font = Enum.Font.TitilliumWeb
    skillName.TextSize = 27
    skillName.TextXAlignment = Enum.TextXAlignment.Right
    skillName.Parent = moveStack
    local cooldownText = Instance.new("TextLabel")
    cooldownText.Name = "CooldownText"
    cooldownText.Size = UDim2.new(0.195, 0, 0.41, 0)
    cooldownText.Position = UDim2.new(0.785, 0, 0.1, 0)
    cooldownText.AnchorPoint = Vector2.new(0.5, 0)
    cooldownText.BackgroundTransparency = 1
    cooldownText.Text = ""
    cooldownText.TextColor3 = Color3.new(1, 0.384, 0.341)
    cooldownText.Font = Enum.Font.TitilliumWeb
    cooldownText.TextSize = 35
    cooldownText.TextXAlignment = Enum.TextXAlignment.Left
    cooldownText.Parent = moveStack
    local indicatorShadow = Instance.new("ImageLabel")
    indicatorShadow.Size = UDim2.new(0.675, 0, 0.148, 0)
    indicatorShadow.Position = UDim2.new(0.487, 0, 0.748, 0)
    indicatorShadow.AnchorPoint = Vector2.new(0.5, 1)
    indicatorShadow.BackgroundTransparency = 1
    indicatorShadow.Image = "rbxassetid://10041197582"
    indicatorShadow.ImageColor3 = Color3.new(0, 0, 0)
    indicatorShadow.ScaleType = Enum.ScaleType.Stretch
    indicatorShadow.Parent = moveStack
    local indicatorFrame = Instance.new("ImageLabel")
    indicatorFrame.Size = UDim2.new(0.675, 0, 0.148, 0)
    indicatorFrame.Position = UDim2.new(0.487, 0, 0.748, 0)
    indicatorFrame.AnchorPoint = Vector2.new(0.5, 1)
    indicatorFrame.BackgroundTransparency = 1
    indicatorFrame.ImageColor3 = Color3.new(0, 0, 0)
    indicatorFrame.ImageTransparency = 1
    indicatorFrame.Parent = moveStack
    local indicator = Instance.new("ImageLabel")
    indicator.Size = UDim2.new(1, 0, 1, 0)
    indicator.BackgroundTransparency = 1
    indicator.Image = "rbxassetid://10041197582"
    indicator.ImageColor3 = Color3.new(1, 1, 1)
    indicator.ScaleType = Enum.ScaleType.Slice
    indicator.SliceCenter = Rect.new(3, 6, 497, 6)
    indicator.Parent = indicatorFrame
    local startTime = tick()
    local conn
    conn = RunService.RenderStepped:Connect(function()
        local elapsed = tick() - startTime
        local alpha = 1 - math.clamp(elapsed / cooldownDuration, 0, 1)
        indicator.Size = UDim2.new(alpha, 0, 1, 0)
        local remTime = math.clamp(cooldownDuration - elapsed, 0, cooldownDuration)
        if remTime > 0 then
            cooldownText.Text = tostring(math.ceil(remTime))
        else
            cooldownText.Text = ""
        end
        if alpha <= 0 then
            conn:Disconnect()
            moveStack:Destroy()
        end
    end)
    table.insert(connections, conn)
    if isFake then
        task.delay(duration, function()
            if moveStack and moveStack.Parent then moveStack:Destroy() end
        end)
    end
end

_G.PrideHubUnload = function()
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    if Window then Window:Destroy() end
    if WatermarkGui then WatermarkGui:Destroy() end
    if BlockTimerGui then BlockTimerGui:Destroy() end
    if hideNickConn then pcall(function() hideNickConn:Disconnect() end) end
    for p, line in pairs(trackers) do line:Remove() end
    for model, data in pairs(itemESPObjects) do
        if data.ad then data.ad:Destroy() end
        if data.bb then data.bb:Destroy() end
    end
    for _, data in ipairs(oldBoxingTracks) do pcall(function() data.track:Stop() end) end
    oldBoxingTracks = {}
    if Pride.AutoFarm then Pride.AutoFarm.Cleanup() end
    if Pride.AutoSell then Pride.AutoSell.Cleanup() end
    if Pride.AutoBuy then Pride.AutoBuy.Cleanup() end
    if Pride.ThreeDOff then Pride.ThreeDOff.Cleanup() end
    if Pride.SFE then Pride.SFE.Clear() end
    if Pride.Barrage then Pride.Barrage.Reset() end
    if Pride.ESP then
        if Pride.ESP.Cleanup then Pride.ESP.Cleanup() elseif Pride.ESP.ClearAll then Pride.ESP.ClearAll() end
    end
    if Pride.SkinChanger then Pride.SkinChanger.Cleanup() end
    if Pride.Finishers then Pride.Finishers.Cleanup() end
    if Pride.Emotes then Pride.Emotes.Cleanup() end
    if Pride.StandPilot then Pride.StandPilot.Cleanup() end
    if noclipConnection then pcall(function() noclipConnection:Disconnect() end) end
    if infJumpConn then pcall(function() infJumpConn:Disconnect() end) end
    if aspectConn then pcall(function() aspectConn:Disconnect() end) end
    pcall(clearChowderDecals)
end

local function applyFPSCap(cap)
    if setfpscap then pcall(setfpscap, cap) end
end
applyFPSCap(AutofarmConfig.FPSCap)

_G.VoidYBAFarm = {
    gui = nil,
    cleanup = function()
        if Pride.AutoFarm then Pride.AutoFarm.Cleanup() end
        if Pride.AutoSell then Pride.AutoSell.Cleanup() end
        if Pride.AutoBuy then Pride.AutoBuy.Cleanup() end
        if Pride.ThreeDOff then Pride.ThreeDOff.Cleanup() end
        if Pride.SFE then Pride.SFE.Clear() end
        if Pride.SkinChanger then Pride.SkinChanger.Cleanup() end
        if Pride.Finishers then Pride.Finishers.Cleanup() end
        if Pride.Emotes then Pride.Emotes.Cleanup() end
        if Pride.StandPilot then Pride.StandPilot.Cleanup() end
        if Pride.ESP then
            if Pride.ESP.Cleanup then Pride.ESP.Cleanup() elseif Pride.ESP.ClearAll then Pride.ESP.ClearAll() end
        end
        pcall(clearChowderDecals)
    end,
}
