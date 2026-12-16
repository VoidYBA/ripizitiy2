Pride = Pride or {}
Pride.ESP = {}
Pride.ESP.Players = {}
Pride.ESP.Chams = {}

local ESP = Pride.ESP.Players
local Chams = Pride.ESP.Chams

local StunAnimIds = {
    ["12583470482"] = true,
    ["11887114574"] = true,
}

function Pride.ESP.Update(p)
    local config = Pride.Config
    local player = Pride.Player
    local Workspace = Pride.Workspace
    if p == player then return end
    if not config.ESP_Enabled then
        if ESP[p] then ESP[p]:Destroy() ESP[p] = nil end
        if Chams[p] then Chams[p]:Destroy() Chams[p] = nil end
        return
    end
    local char = p.Character
    if not char then return end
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
        if Chams[p] then Chams[p]:Destroy() Chams[p] = nil end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                local d = part:FindFirstChild("PrideChamDecal")
                if d then d:Destroy() end
            end
        end
    end
end

function Pride.ESP.UpdateText()
    local config = Pride.Config
    local Workspace = Pride.Workspace
    for p, box in pairs(ESP) do
        if p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local txt = box:FindFirstChild("TextLabel")
            local stunFrame = box:FindFirstChild("StunIndicator")
            if hum and txt then
                local s = p.Name
                if config.ESP_ShowHP and hum.Health > 0 then s = s .. " | HP: " .. math.floor(hum.Health) end
                local stats = p:FindFirstChild("PlayerStats")
                if stats then
                    if config.ESP_ShowStand then
                        local stand = stats:FindFirstChild("Stand")
                        if stand and stand.Value ~= "" then s = s .. " | " .. stand.Value end
                    end
                    if config.ESP_ShowSpec then
                        local spec = stats:FindFirstChild("Spec")
                        if spec and spec.Value ~= "" then s = s .. " | " .. spec.Value end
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
                                if id:find(stunId) then isStunned = true break end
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
                                        if id:find(stunId) then isStunned = true break end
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
    if ESP[p] then ESP[p]:Destroy() ESP[p] = nil end
    if Chams[p] then Chams[p]:Destroy() Chams[p] = nil end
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
end

function Pride.ESP.SetChamsOutline(v)
    for p, hl in pairs(Chams) do
        if hl then hl.OutlineTransparency = v and 0 or 1 end
    end
end

return Pride.ESP
