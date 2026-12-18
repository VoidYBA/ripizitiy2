Pride = Pride or {}
Pride.ESP = Pride.ESP or {}
Pride.ESP.Players = Pride.ESP.Players or {}
Pride.ESP.Chams = Pride.ESP.Chams or {}
Pride.ESP.Skeletons = Pride.ESP.Skeletons or {}

local ESP = Pride.ESP.Players
local Chams = Pride.ESP.Chams
local Skeletons = Pride.ESP.Skeletons

local StunAnimIds = {
    ["12583470482"] = true,
    ["11887114574"] = true,
}

local hasDrawing = (type(Drawing) == "table" and type(Drawing.new) == "function")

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

local function getBonePositions(char)
    local bones = {}
    local function get(name)
        local part = char:FindFirstChild(name)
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
    line.Color = Color3.fromRGB(255, 255, 255)
    line.Thickness = 1.5
    line.Transparency = 1
    line.Visible = false
    return line
end

local function updateSkeleton(p, char)
    if not hasDrawing then return end
    if not Skeletons[p] then Skeletons[p] = {} end
    local lines = Skeletons[p]
    local camera = workspace.CurrentCamera
    if not camera then return end
    local bones = getBonePositions(char)
    local idx = 0
    for _, joint in ipairs(SKELETON_JOINTS) do
        local a, b = joint[1], joint[2]
        local posA = bones[a]
        local posB = bones[b]
        idx = idx + 1
        local line = lines[idx]
        if not line then
            line = createSkeletonLine()
            lines[idx] = line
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
end

local function hideSkeleton(p)
    if Skeletons[p] then
        for _, line in ipairs(Skeletons[p]) do
            if line then line.Visible = false end
        end
    end
end

function Pride.ESP.Update(p)
    local config = Pride.Config
    local player = Pride.Player
    local Workspace = Pride.Workspace
    if p == player then return end
    if not config.ESP_Enabled then
        if ESP[p] then ESP[p]:Destroy(); ESP[p] = nil end
        if Chams[p] then Chams[p]:Destroy(); Chams[p] = nil end
        hideSkeleton(p)
        return
    end
    local char = p.Character
    if not char then
        if ESP[p] then ESP[p]:Destroy(); ESP[p] = nil end
        if Chams[p] then Chams[p]:Destroy(); Chams[p] = nil end
        hideSkeleton(p)
        return
    end
    local head = char:FindFirstChild("Head")
    if not head then return end
    if not ESP[p] or not ESP[p].Parent then
        if ESP[p] then ESP[p]:Destroy() end
        local box = Instance.new("BillboardGui")
        box.Name = "PrideESP"
        box.Size = UDim2.new(0, 200, 0, 50)
        box.StudsOffset = Vector3.new(0, 3, 0)
        box.AlwaysOnTop = true
        box.Parent = head
        local text = Instance.new("TextLabel")
        text.Size = UDim2.new(1, 0, 1, 0)
        text.BackgroundTransparency = 1
        text.Text = ""
        text.TextColor3 = Color3.new(1, 1, 1)
        text.TextSize = 14
        text.Font = Enum.Font.GothamBold
        text.Parent = box
        local stunFrame = Instance.new("Frame")
        stunFrame.Name = "StunIndicator"
        stunFrame.Size = UDim2.new(0, 20, 0, 20)
        stunFrame.Position = UDim2.new(0.5, -10, 0.5, -30)
        stunFrame.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
        stunFrame.Visible = false
        stunFrame.Parent = box
        ESP[p] = box
    end
    if config.ESP_Chams then
        if not Chams[p] or not Chams[p].Parent then
            if Chams[p] then Chams[p]:Destroy() end
            local hl = Instance.new("Highlight")
            hl.Parent = char
            hl.FillColor = Color3.fromRGB(160, 80, 255)
            hl.FillTransparency = 0.5
            hl.OutlineTransparency = config.ESP_ChamsOutline and 0 or 1
            Chams[p] = hl
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    local decal = part:FindFirstChild("PrideChamDecal")
                    if not decal then
                        decal = Instance.new("Decal")
                        decal.Name = "PrideChamDecal"
                        decal.Texture = "rbxassetid://13297209241"
                        decal.Face = Enum.NormalId.Front
                        decal.Parent = part
                    end
                end
            end
        end
    else
        if Chams[p] then Chams[p]:Destroy(); Chams[p] = nil end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                local d = part:FindFirstChild("PrideChamDecal")
                if d then d:Destroy() end
            end
        end
    end
    if config.ESP_Skeleton then
        updateSkeleton(p, char)
    else
        hideSkeleton(p)
    end
end

function Pride.ESP.UpdateText()
    local config = Pride.Config
    local Workspace = Pride.Workspace
    for p, box in pairs(ESP) do
        if box and box.Parent and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local txt = box:FindFirstChild("TextLabel")
            local stunFrame = box:FindFirstChild("StunIndicator")
            if hum and txt then
                local s = p.Name
                if config.ESP_ShowHP and hum.Health > 0 then
                    s = s .. " | HP: " .. math.floor(hum.Health)
                end
                local stats = p:FindFirstChild("PlayerStats")
                if stats then
                    if config.ESP_ShowStand then
                        local stand = stats:FindFirstChild("Stand")
                        if stand and stand.Value ~= "" then
                            s = s .. " | " .. stand.Value
                        end
                    end
                    if config.ESP_ShowSpec then
                        local spec = stats:FindFirstChild("Spec")
                        if spec and spec.Value ~= "" then
                            s = s .. " | " .. spec.Value
                        end
                    end
                end
                txt.Text = s
                if config.ESP_StunnedIndicator and stunFrame then
                    local isStunned = false
                    local tHum = p.Character:FindFirstChildOfClass("Humanoid")
                    if tHum then
                        for _, track in ipairs(tHum:GetPlayingAnimationTracks()) do
                            local id = tostring(track.Animation.AnimationId)
                            for stunId, _ in pairs(StunAnimIds) do
                                if id:find(stunId) then
                                    isStunned = true
                                    break
                                end
                            end
                            if isStunned then break end
                        end
                    end
                    if not isStunned then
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
                                for _, track in ipairs(sHum:GetPlayingAnimationTracks()) do
                                    local id = tostring(track.Animation.AnimationId)
                                    for stunId, _ in pairs(StunAnimIds) do
                                        if id:find(stunId) then
                                            isStunned = true
                                            break
                                        end
                                    end
                                    if isStunned then break end
                                end
                            end
                        end
                    end
                    stunFrame.Visible = true
                    stunFrame.BackgroundColor3 = isStunned and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 255, 0)
                elseif stunFrame then
                    stunFrame.Visible = false
                end
            end
        end
    end
end

function Pride.ESP.Clear(p)
    if ESP[p] then ESP[p]:Destroy(); ESP[p] = nil end
    if Chams[p] then Chams[p]:Destroy(); Chams[p] = nil end
    if Skeletons[p] then
        for _, line in ipairs(Skeletons[p]) do
            if line then pcall(function() line:Remove() end) end
        end
        Skeletons[p] = nil
    end
end

function Pride.ESP.ClearAll()
    for p, _ in pairs(ESP) do
        if ESP[p] then ESP[p]:Destroy() end
        ESP[p] = nil
    end
    for p, _ in pairs(Chams) do
        if Chams[p] then Chams[p]:Destroy() end
        Chams[p] = nil
    end
    for p, lines in pairs(Skeletons) do
        for _, line in ipairs(lines) do
            if line then pcall(function() line:Remove() end) end
        end
        Skeletons[p] = nil
    end
end

function Pride.ESP.SetChamsOutline(v)
    for p, hl in pairs(Chams) do
        if hl then hl.OutlineTransparency = v and 0 or 1 end
    end
end

return Pride.ESP
