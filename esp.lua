Pride = Pride or {}
Pride.ESP = Pride.ESP or {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

local ESP = {
    enabled = false,
    connections = {},
    entries = {},
    gui = nil,
    espLayer = nil,
    chams = {},
    chamsOutline = true,
}
Pride.ESP = ESP

local VITALITY_HP = {
    ["Vitality I"] = 115,
    ["Vitality II"] = 130,
    ["Vitality III"] = 145,
    ["Vitality IV"] = 160,
    ["Vitality V"] = 175,
    ["Vitality VI"] = 190,
    ["Vitality VII"] = 205,
    ["Vitality VIII"] = 220,
    ["Vitality IX"] = 235,
    ["Vitality X"] = 250,
}

local maxHPCache = {}
local hasDrawing = (type(Drawing) == "table" and type(Drawing.new) == "function")
local hasCircle = hasDrawing and pcall(function() Drawing.new("Circle"):Remove() end)

local StunAnimIds = {
    ["12583470482"] = true,
    ["11887114574"] = true,
}

local SKELETON_JOINTS = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"},
    {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"},
    {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"},
    {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"},
    {"RightLowerLeg", "RightFoot"},
}

local function getConfig()
    return Pride.Config or {
        ESP_Enabled = false,
        ESP_ShowHP = true,
        ESP_ShowStand = true,
        ESP_ShowSpec = true,
        ESP_Chams = false,
        ESP_ChamsOutline = true,
        ESP_StunnedIndicator = true,
        ESP_Skeleton = true,
    }
end

local function addConnection(c)
    table.insert(ESP.connections, c)
    return c
end

local function makePill(parent, radius)
    local f = Instance.new("Frame")
    f.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    f.BackgroundTransparency = 0.15
    f.BorderSizePixel = 0
    f.AutomaticSize = Enum.AutomaticSize.X
    f.Parent = parent
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 4)
    c.Parent = f
    return f
end

local function makeLabel(parent, text, color)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = color or Color3.fromRGB(255, 255, 255)
    l.Font = Enum.Font.Gotham
    l.TextSize = 13
    l.TextXAlignment = Enum.TextXAlignment.Center
    l.TextYAlignment = Enum.TextYAlignment.Center
    l.Size = UDim2.new(1, 0, 1, 0)
    l.Parent = parent
    return l
end

local function makePad(frame, px)
    local p = Instance.new("UIPadding")
    p.PaddingLeft = UDim.new(0, px)
    p.PaddingRight = UDim.new(0, px)
    p.Parent = frame
    return p
end

local function buildRootGui()
    if ESP.gui and ESP.gui.Parent then return end
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "PrideESP"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.IgnoreGuiInset = true
    local ok = pcall(function() screenGui.Parent = CoreGui end)
    if not ok or not screenGui.Parent then
        pcall(function() screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end)
    end
    ESP.gui = screenGui

    local espLayer = Instance.new("Frame")
    espLayer.Name = "ESPLayer"
    espLayer.BackgroundTransparency = 1
    espLayer.Size = UDim2.new(1, 0, 1, 0)
    espLayer.Parent = screenGui
    ESP.espLayer = espLayer
end

local function clearSkeletonEntry(entry)
    if entry.skeletonLines then
        for _, line in ipairs(entry.skeletonLines) do
            if line then pcall(function() line:Remove() end) end
        end
        entry.skeletonLines = {}
    end
    if entry.skeletonPoints then
        for _, dot in ipairs(entry.skeletonPoints) do
            if dot then pcall(function() dot:Remove() end) end
        end
        entry.skeletonPoints = {}
    end
end

local function destroyEntry(player)
    local entry = ESP.entries[player]
    if entry then
        if entry.topRow then entry.topRow:Destroy() end
        if entry.bottomRow then entry.bottomRow:Destroy() end
        if entry.stunFrame then entry.stunFrame:Destroy() end
        clearSkeletonEntry(entry)
        ESP.entries[player] = nil
    end
end

local function createEntry(player)
    destroyEntry(player)
    if not ESP.espLayer then buildRootGui() end
    local entry = { player = player, lastScale = -1, dead = false }

    local topRow = Instance.new("Frame")
    topRow.BackgroundTransparency = 1
    topRow.Size = UDim2.new(0, 0, 0, 22)
    topRow.AutomaticSize = Enum.AutomaticSize.X
    topRow.Position = UDim2.new(0.5, 0, 0.5, 0)
    topRow.AnchorPoint = Vector2.new(0.5, 1)
    topRow.Parent = ESP.espLayer
    topRow.Visible = false
    entry.topRow = topRow

    local topLayout = Instance.new("UIListLayout")
    topLayout.FillDirection = Enum.FillDirection.Horizontal
    topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    topLayout.Padding = UDim.new(0, 2)
    topLayout.Parent = topRow

    local distFrame = makePill(topRow, 4)
    distFrame.Size = UDim2.new(0, 0, 0, 22)
    entry.distPad = makePad(distFrame, 5)
    entry.distFrame = distFrame
    entry.distText = makeLabel(distFrame, "", Color3.fromRGB(255, 255, 255))

    local nameFrame = makePill(topRow, 4)
    nameFrame.Size = UDim2.new(0, 0, 0, 22)
    entry.namePad = makePad(nameFrame, 5)
    entry.nameFrame = nameFrame
    entry.nameText = makeLabel(nameFrame, "", Color3.fromRGB(255, 255, 255))

    local hpFrame = makePill(topRow, 4)
    hpFrame.Size = UDim2.new(0, 0, 0, 22)
    entry.hpPad = makePad(hpFrame, 5)
    entry.hpFrame = hpFrame
    entry.hpText = makeLabel(hpFrame, "", Color3.fromRGB(255, 255, 255))

    local bottomRow = Instance.new("Frame")
    bottomRow.BackgroundTransparency = 1
    bottomRow.Size = UDim2.new(0, 0, 0, 20)
    bottomRow.AutomaticSize = Enum.AutomaticSize.X
    bottomRow.Position = UDim2.new(0.5, 0, 0.5, 0)
    bottomRow.AnchorPoint = Vector2.new(0.5, 0)
    bottomRow.Parent = ESP.espLayer
    bottomRow.Visible = false
    entry.bottomRow = bottomRow

    local bottomLayout = Instance.new("UIListLayout")
    bottomLayout.FillDirection = Enum.FillDirection.Horizontal
    bottomLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    bottomLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    bottomLayout.Padding = UDim.new(0, 2)
    bottomLayout.Parent = bottomRow

    local standFrame = makePill(bottomRow, 4)
    standFrame.Size = UDim2.new(0, 0, 0, 20)
    entry.standPad = makePad(standFrame, 5)
    entry.standFrame = standFrame
    entry.standText = makeLabel(standFrame, "", Color3.fromRGB(255, 255, 255))

    local specFrame = makePill(bottomRow, 4)
    specFrame.Size = UDim2.new(0, 0, 0, 20)
    entry.specPad = makePad(specFrame, 5)
    entry.specFrame = specFrame
    entry.specText = makeLabel(specFrame, "", Color3.fromRGB(255, 255, 255))

    local stunFrame = Instance.new("Frame")
    stunFrame.Name = "StunIndicator"
    stunFrame.Size = UDim2.new(0, 16, 0, 16)
    stunFrame.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    stunFrame.BorderSizePixel = 0
    stunFrame.Visible = false
    stunFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    stunFrame.Parent = ESP.espLayer
    local stunCorner = Instance.new("UICorner")
    stunCorner.CornerRadius = UDim.new(0, 8)
    stunCorner.Parent = stunFrame
    entry.stunFrame = stunFrame

    entry.skeletonLines = {}
    entry.skeletonPoints = {}
    ESP.entries[player] = entry
    return entry
end

local function getStandName(player)
    local stats = player:FindFirstChild("PlayerStats")
    if stats then
        local stand = stats:FindFirstChild("Stand")
        if stand then return tostring(stand.Value) end
    end
    return "No Stand"
end

local function getSpecName(player)
    local stats = player:FindFirstChild("PlayerStats")
    if stats then
        local spec = stats:FindFirstChild("Spec")
        if spec then return tostring(spec.Value) end
    end
    return "No Spec"
end

local function getSkillMaxHP(player)
    local now = tick()
    local cached = maxHPCache[player]
    if cached and (now - cached.time) < 1 then
        return cached.value
    end
    local maxHP = 100
    local tree = player:FindFirstChild("CharacterSkillTree")
    if tree then
        for skillName, hpValue in pairs(VITALITY_HP) do
            local v = tree:FindFirstChild(skillName)
            if v and v:IsA("BoolValue") and v.Value then
                if hpValue > maxHP then
                    maxHP = hpValue
                end
            end
        end
    end
    maxHPCache[player] = { value = maxHP, time = now }
    return maxHP
end

local function getDistance(character, localRoot)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root or not localRoot then return 0 end
    return (root.Position - localRoot.Position).Magnitude
end

local function getBonePositions(character)
    local bones = {}
    local function get(name)
        local part = character:FindFirstChild(name)
        if part and part:IsA("BasePart") then return part.Position end
        return nil
    end
    bones.Head = get("Head")
    bones.UpperTorso = get("UpperTorso")
    bones.LowerTorso = get("LowerTorso")
    bones.LeftUpperArm = get("LeftUpperArm")
    bones.LeftLowerArm = get("LeftLowerArm")
    bones.LeftHand = get("LeftHand")
    bones.RightUpperArm = get("RightUpperArm")
    bones.RightLowerArm = get("RightLowerArm")
    bones.RightHand = get("RightHand")
    bones.LeftUpperLeg = get("LeftUpperLeg")
    bones.LeftLowerLeg = get("LeftLowerLeg")
    bones.LeftFoot = get("LeftFoot")
    bones.RightUpperLeg = get("RightUpperLeg")
    bones.RightLowerLeg = get("RightLowerLeg")
    bones.RightFoot = get("RightFoot")
    return bones
end

local function createSkeletonLine()
    if not hasDrawing then return nil end
    local line = Drawing.new("Line")
    line.Thickness = 1.5
    line.Transparency = 1
    line.Visible = false
    return line
end

local function createSkeletonDot()
    if not hasDrawing then return nil end
    local dot
    if hasCircle then
        dot = Drawing.new("Circle")
        dot.Radius = 1
        dot.Filled = true
    else
        dot = Drawing.new("Square")
        dot.Size = Vector2.new(2, 2)
        dot.Filled = true
    end
    dot.Color = Color3.fromRGB(255, 40, 40)
    dot.Thickness = 1
    dot.Transparency = 1
    dot.Visible = false
    return dot
end

local function updateSkeleton(player, entry, character, camera)
    if not hasDrawing then return end
    local bones = getBonePositions(character)
    local lineIndex = 0
    for _, joint in ipairs(SKELETON_JOINTS) do
        local a, b = joint[1], joint[2]
        local posA = bones[a]
        local posB = bones[b]
        lineIndex = lineIndex + 1
        local line = entry.skeletonLines[lineIndex]
        if not line then
            line = createSkeletonLine()
            entry.skeletonLines[lineIndex] = line
        end
        if line then
            if posA and posB then
                local screenA, onA = camera:WorldToViewportPoint(posA)
                local screenB, onB = camera:WorldToViewportPoint(posB)
                if onA and onB then
                    line.From = Vector2.new(screenA.X, screenA.Y)
                    line.To = Vector2.new(screenB.X, screenB.Y)
                    line.Visible = true
                else
                    line.Visible = false
                end
            else
                line.Visible = false
            end
        end
    end

    local boneNames = {"Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"}
    for i, boneName in ipairs(boneNames) do
        local pos = bones[boneName]
        local dot = entry.skeletonPoints[i]
        if not dot then
            dot = createSkeletonDot()
            entry.skeletonPoints[i] = dot
        end
        if dot then
            if pos then
                local screenPos, onScreen = camera:WorldToViewportPoint(pos)
                if onScreen then
                    if dot.Center then
                        dot.Center = Vector2.new(screenPos.X, screenPos.Y)
                    else
                        dot.Position = Vector2.new(screenPos.X - 1, screenPos.Y - 1)
                    end
                    dot.Visible = true
                else
                    dot.Visible = false
                end
            else
                dot.Visible = false
            end
        end
    end
end

local function hideEntry(entry)
    if entry.topRow and entry.topRow.Visible then
        entry.topRow.Visible = false
        entry.bottomRow.Visible = false
    end
    if entry.stunFrame then entry.stunFrame.Visible = false end
    if entry.skeletonLines then
        for _, line in ipairs(entry.skeletonLines) do
            if line then line.Visible = false end
        end
    end
    if entry.skeletonPoints then
        for _, dot in ipairs(entry.skeletonPoints) do
            if dot then dot.Visible = false end
        end
    end
end

local function checkStunned(player)
    local isStunned = false
    local char = player.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
                local id = tostring(track.Animation.AnimationId)
                for stunId, _ in pairs(StunAnimIds) do
                    if id:find(stunId) then isStunned = true break end
                end
                if isStunned then break end
            end
        end
    end
    if not isStunned then
        local standMorph = player.Character and player.Character:FindFirstChild("StandMorph")
        if not standMorph then
            local living = workspace:FindFirstChild("Living")
            if living and living:FindFirstChild(player.Name) then
                standMorph = living[player.Name]:FindFirstChild("StandMorph")
            end
        end
        if standMorph then
            local sHum = standMorph:FindFirstChildOfClass("Humanoid")
            if sHum then
                for _, track in ipairs(sHum:GetPlayingAnimationTracks()) do
                    local id = tostring(track.Animation.AnimationId)
                    for stunId, _ in pairs(StunAnimIds) do
                        if id:find(stunId) then isStunned = true break end
                    end
                    if isStunned then break end
                end
            end
        end
    end
    return isStunned
end

local function updateChams(player, character, enabled, outline)
    local existing = ESP.chams[player]
    if enabled then
        if not existing or not existing.Parent then
            local hl = Instance.new("Highlight")
            hl.Name = "PrideESPChams"
            hl.FillColor = Color3.fromRGB(255, 0, 0)
            hl.FillTransparency = 0.5
            hl.OutlineColor = Color3.fromRGB(255, 255, 255)
            hl.OutlineTransparency = outline and 0 or 1
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = character
            hl.Parent = character
            ESP.chams[player] = hl
        else
            existing.Adornee = character
            existing.OutlineTransparency = outline and 0 or 1
        end
    else
        if existing then
            pcall(function() existing:Destroy() end)
            ESP.chams[player] = nil
        end
    end
end

local function updateESP()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local config = getConfig()

    local localChar = LocalPlayer.Character
    local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")

    for player, entry in pairs(ESP.entries) do
        if player == LocalPlayer or not ESP.enabled or not config.ESP_Enabled then
            hideEntry(entry)
            if ESP.chams[player] then
                pcall(function() ESP.chams[player]:Destroy() end)
                ESP.chams[player] = nil
            end
        else
            local character = player.Character
            local head = character and character:FindFirstChild("Head")
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if not character or not head or not root or not humanoid or humanoid.Health <= 0 then
                if not entry.dead and humanoid and humanoid.Health <= 0 then
                    entry.dead = true
                end
                hideEntry(entry)
                if ESP.chams[player] then
                    pcall(function() ESP.chams[player]:Destroy() end)
                    ESP.chams[player] = nil
                end
            else
                if entry.dead then
                    entry.dead = false
                    clearSkeletonEntry(entry)
                end
                local headScreen, onScreenTop = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
                local feetScreen, onScreenBottom = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
                if not onScreenTop or not onScreenBottom then
                    hideEntry(entry)
                else
                    local dist = getDistance(character, localRoot)
                    local scale = math.clamp(1 - (dist - 100) / 1500, 0.55, 1)

                    if math.abs(scale - entry.lastScale) > 0.01 then
                        entry.lastScale = scale
                        local textSize = math.max(9, math.floor(13 * scale))
                        local frameH = math.max(16, math.floor(22 * scale))
                        local padPx = math.max(3, math.floor(5 * scale))

                        entry.distText.TextSize = textSize
                        entry.distFrame.Size = UDim2.new(0, 0, 0, frameH)
                        entry.distPad.PaddingLeft = UDim.new(0, padPx)
                        entry.distPad.PaddingRight = UDim.new(0, padPx)

                        entry.nameText.TextSize = textSize
                        entry.nameFrame.Size = UDim2.new(0, 0, 0, frameH)
                        entry.namePad.PaddingLeft = UDim.new(0, padPx)
                        entry.namePad.PaddingRight = UDim.new(0, padPx)

                        entry.hpText.TextSize = textSize
                        entry.hpFrame.Size = UDim2.new(0, 0, 0, frameH)
                        entry.hpPad.PaddingLeft = UDim.new(0, padPx)
                        entry.hpPad.PaddingRight = UDim.new(0, padPx)

                        entry.standText.TextSize = textSize
                        entry.standFrame.Size = UDim2.new(0, 0, 0, frameH - 2)
                        entry.standPad.PaddingLeft = UDim.new(0, padPx)
                        entry.standPad.PaddingRight = UDim.new(0, padPx)

                        entry.specText.TextSize = textSize
                        entry.specFrame.Size = UDim2.new(0, 0, 0, frameH - 2)
                        entry.specPad.PaddingLeft = UDim.new(0, padPx)
                        entry.specPad.PaddingRight = UDim.new(0, padPx)
                    end

                    local skillMax = getSkillMaxHP(player)
                    local baseMax = humanoid.MaxHealth
                    local ratio = 0
                    if baseMax > 0 then
                        ratio = humanoid.Health / baseMax
                    end
                    local scaledHP = math.clamp(math.ceil(ratio * skillMax), 0, skillMax)

                    entry.distText.Text = string.format("%dm", math.floor(dist))
                    entry.nameText.Text = player.Name
                    entry.hpText.Text = string.format("%d/%d", scaledHP, skillMax)
                    entry.standText.Text = getStandName(player)
                    entry.specText.Text = getSpecName(player)

                    local centerX = (headScreen.X + feetScreen.X) * 0.5
                    entry.topRow.Position = UDim2.new(0, centerX, 0, headScreen.Y - 6)
                    entry.bottomRow.Position = UDim2.new(0, centerX, 0, feetScreen.Y + 6)
                    entry.topRow.Visible = true
                    entry.bottomRow.Visible = true

                    entry.hpFrame.Visible = config.ESP_ShowHP ~= false
                    entry.standFrame.Visible = config.ESP_ShowStand ~= false
                    entry.specFrame.Visible = config.ESP_ShowSpec ~= false

                    if config.ESP_StunnedIndicator then
                        local stunned = checkStunned(player)
                        entry.stunFrame.Visible = true
                        entry.stunFrame.Position = UDim2.new(0, centerX, 0, headScreen.Y - 42)
                        entry.stunFrame.BackgroundColor3 = stunned and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 255, 0)
                    else
                        entry.stunFrame.Visible = false
                    end

                    if config.ESP_Skeleton then
                        updateSkeleton(player, entry, character, camera)
                    else
                        for _, line in ipairs(entry.skeletonLines) do
                            if line then line.Visible = false end
                        end
                        for _, dot in ipairs(entry.skeletonPoints) do
                            if dot then dot.Visible = false end
                        end
                    end

                    updateChams(player, character, config.ESP_Chams, config.ESP_ChamsOutline)
                end
            end
        end
    end
end

local function setupPlayer(player)
    if player == LocalPlayer then return end
    if ESP.entries[player] then return end
    createEntry(player)
    addConnection(player.CharacterAdded:Connect(function(char)
        task.wait(0.2)
        local entry = ESP.entries[player]
        if entry then
            entry.dead = false
            clearSkeletonEntry(entry)
        else
            createEntry(player)
        end
    end))
end

local function setupAllPlayers()
    for _, player in ipairs(Players:GetPlayers()) do
        setupPlayer(player)
    end
    addConnection(Players.PlayerAdded:Connect(function(player)
        task.wait(0.1)
        setupPlayer(player)
    end))
    addConnection(Players.PlayerRemoving:Connect(function(player)
        maxHPCache[player] = nil
        destroyEntry(player)
        if ESP.chams[player] then
            pcall(function() ESP.chams[player]:Destroy() end)
            ESP.chams[player] = nil
        end
    end))
end

function Pride.ESP.Enable()
    buildRootGui()
    ESP.enabled = true
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and not ESP.entries[player] then
            setupPlayer(player)
        end
    end
end

function Pride.ESP.Disable()
    ESP.enabled = false
    for _, entry in pairs(ESP.entries) do
        hideEntry(entry)
    end
    for player, hl in pairs(ESP.chams) do
        pcall(function() hl:Destroy() end)
    end
    ESP.chams = {}
end

function Pride.ESP.Set(state)
    if state then Pride.ESP.Enable() else Pride.ESP.Disable() end
end

function Pride.ESP.Start()
    buildRootGui()
    setupAllPlayers()
    if Pride.Config and Pride.Config.ESP_Enabled then
        Pride.ESP.Enable()
    end
end

function Pride.ESP.IsEnabled()
    return ESP.enabled
end

function Pride.ESP.SetChamsOutline(v)
    ESP.chamsOutline = v == true
    for player, hl in pairs(ESP.chams) do
        if hl and hl.Parent then
            hl.OutlineTransparency = ESP.chamsOutline and 0 or 1
        end
    end
end

function Pride.ESP.Cleanup()
    for player, entry in pairs(ESP.entries) do
        destroyEntry(player)
    end
    ESP.entries = {}
    maxHPCache = {}
    for _, c in pairs(ESP.connections) do
        pcall(function() c:Disconnect() end)
    end
    ESP.connections = {}
    for player, hl in pairs(ESP.chams) do
        pcall(function() hl:Destroy() end)
    end
    ESP.chams = {}
    if ESP.gui then
        pcall(function() ESP.gui:Destroy() end)
        ESP.gui = nil
        ESP.espLayer = nil
    end
end

Pride.ESP.ClearAll = Pride.ESP.Cleanup
Pride.ESP.Update = function() end
Pride.ESP.UpdateText = function() end

pcall(buildRootGui)
pcall(setupAllPlayers)

addConnection(RunService.RenderStepped:Connect(function()
    pcall(updateESP)
end))

return Pride.ESP
