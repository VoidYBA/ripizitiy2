Pride = Pride or {}
Pride.SkinChanger = {}

Pride.SkinChanger.SKINS_CONFIG = {
    { Name = "OVA Platinum", Id = "79661680582199" },
    { Name = "Jack-O-Platinum", Id = "72238327850407" },
    { Name = "Pilgrim Platinum", Id = "106016234950341" },
    { Name = "Festive Platinum", Id = "110653418780641" },
    { Name = "Pine Experience", Id = "84624885499424" },
}

Pride.SkinChanger.SKIN_STAND_LIST = {
    "Shadow The World","Scary Monsters","The World Over Heaven","Gold Experience Requiem",
    "Gold Experience","Crazy Diamond Requiem","Tusk Act 4","The World","Silver Chariot Requiem",
    "Star Platinum: The World","Diver Down","Crazy Diamond","The World Alternate Universe",
    "Weather Report","Killer Queen","Made In Heaven","King Crimson Requiem","Anubis",
    "Magician's Red","Chili Pepper Alternate Universe","Star Platinum","Mr. President",
    "Silver Chariot","Soft & Wet: Go Beyond","Dirty Deeds Done Dirt Cheap: Love Train",
    "Red Hot Chili Pepper","C-Moon","Killer Queen: Bites The Dust","Soft & Wet",
    "Whitesnake","Hierophant Green","Stone Free","Cream","The Hand","Sticky Fingers",
    "Beach Boy","White Album","Aerosmith","Hermit Purple","Purple Haze","Dirty Deeds Done Dirt Cheap",
}

local skinEnv = {
    Active = true,
    Connections = {},
    CurrentVisual = nil,
    SelectedSkin = nil,
    ModelCache = {},
}

local skinPlayers = game:GetService("Players")
local skinRunService = game:GetService("RunService")
local skinLocalPlayer = skinPlayers.LocalPlayer

local function skinGetModelTemplate(rawId)
    local cleanId = tostring(rawId):gsub("rbxassetid://", "")
    if skinEnv.ModelCache[cleanId] then return skinEnv.ModelCache[cleanId] end
    local ok, objects = pcall(function() return game:GetObjects("rbxassetid://" .. cleanId) end)
    if ok and objects and #objects > 0 then
        skinEnv.ModelCache[cleanId] = objects[1]
        return objects[1]
    end
    return nil
end

local function skinClearVisual()
    if skinEnv.CurrentVisual then
        skinEnv.CurrentVisual:Destroy()
        skinEnv.CurrentVisual = nil
    end
    local living = workspace:FindFirstChild("Living")
    local char = (living and living:FindFirstChild(skinLocalPlayer.Name)) or skinLocalPlayer.Character
    local oldMorph = char and char:FindFirstChild("StandMorph")
    if oldMorph then
        for _, obj in ipairs(oldMorph:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
                if not skinEnv.SelectedSkin then obj.Transparency = 0 end
            elseif obj:IsA("Decal") or obj:IsA("Texture") then
                if not skinEnv.SelectedSkin then obj.Transparency = 0 end
            elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
                if not skinEnv.SelectedSkin then obj.Enabled = true end
            end
        end
    end
end

local skinActiveRenderConn = nil

local function skinBindVisualStand(oldMorph)
    if skinActiveRenderConn and skinActiveRenderConn.Connected then
        skinActiveRenderConn:Disconnect()
        skinActiveRenderConn = nil
    end
    if skinEnv.CurrentVisual then
        skinEnv.CurrentVisual:Destroy()
        skinEnv.CurrentVisual = nil
    end
    if not skinEnv.Active or not oldMorph or not oldMorph.Parent then return end
    if not skinEnv.SelectedSkin or not skinEnv.SelectedSkin.Id or skinEnv.SelectedSkin.Id == "" then
        skinClearVisual()
        return
    end
    local templateModel = skinGetModelTemplate(skinEnv.SelectedSkin.Id)
    if not templateModel then
        if Pride.Notify then
            Pride.Notify("Skin Changer", "No skin yet — add ID for: " .. tostring(skinEnv.SelectedSkin.Name), 4)
        end
        skinClearVisual()
        return
    end
    local newMorph = templateModel:Clone()
    newMorph.Name = "VisualStandShell"
    for _, desc in ipairs(newMorph:GetDescendants()) do
        if desc:IsA("Humanoid") or desc:IsA("Script") or desc:IsA("LocalScript") then
            desc:Destroy()
        elseif desc:IsA("BasePart") then
            desc.Anchored = false
            desc.CanCollide = false
            desc.CanTouch = false
            desc.CanQuery = false
            desc.Massless = true
        end
    end
    local animCtrl = newMorph:FindFirstChildWhichIsA("AnimationController") or Instance.new("AnimationController", newMorph)
    if not animCtrl:FindFirstChildWhichIsA("Animator") then Instance.new("Animator", animCtrl) end
    newMorph.Parent = workspace.CurrentCamera
    skinEnv.CurrentVisual = newMorph
    local oldRoot = oldMorph:FindFirstChild("HumanoidRootPart") or oldMorph:FindFirstChild("UpperTorso") or oldMorph:FindFirstChild("Torso") or oldMorph.PrimaryPart
    local newRoot = newMorph:FindFirstChild("HumanoidRootPart") or newMorph:FindFirstChild("UpperTorso") or newMorph:FindFirstChild("Torso") or newMorph.PrimaryPart
    if not (oldRoot and newRoot) then skinClearVisual() return end
    newRoot.Anchored = true
    newRoot.Transparency = 1
    local oldMotors = {}
    for _, m in ipairs(oldMorph:GetDescendants()) do
        if m:IsA("Motor6D") then oldMotors[m.Name] = m end
    end
    local motorPairs = {}
    for _, m in ipairs(newMorph:GetDescendants()) do
        if m:IsA("Motor6D") and oldMotors[m.Name] then
            table.insert(motorPairs, { old = oldMotors[m.Name], new = m })
        end
    end
    skinActiveRenderConn = skinRunService.RenderStepped:Connect(function()
        if not skinEnv.Active or not oldMorph.Parent or not newMorph.Parent or not skinEnv.SelectedSkin then
            if skinActiveRenderConn and skinActiveRenderConn.Connected then skinActiveRenderConn:Disconnect() end
            if skinEnv.CurrentVisual == newMorph then
                newMorph:Destroy()
                skinEnv.CurrentVisual = nil
            end
            return
        end
        for _, obj in ipairs(oldMorph:GetDescendants()) do
            if obj:IsA("BasePart") or obj:IsA("Decal") or obj:IsA("Texture") then
                if obj.Transparency ~= 1 then obj.Transparency = 1 end
            elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
                if obj.Enabled then obj.Enabled = false end
            end
        end
        newRoot.CFrame = oldRoot.CFrame
        for _, pair in ipairs(motorPairs) do pair.new.Transform = pair.old.Transform end
    end)
    table.insert(skinEnv.Connections, skinActiveRenderConn)
end

local function skinRefreshCurrentStand()
    local living = workspace:FindFirstChild("Living")
    local char = (living and living:FindFirstChild(skinLocalPlayer.Name)) or skinLocalPlayer.Character
    local oldMorph = char and char:FindFirstChild("StandMorph")
    if oldMorph then task.spawn(skinBindVisualStand, oldMorph) else skinClearVisual() end
end

local function skinParseStandName(skinName)
    local stand = skinName:match("%((.-)%)")
    if not stand then return nil end
    for _, s in ipairs(Pride.SkinChanger.SKIN_STAND_LIST) do
        if s:lower() == stand:lower() then return s end
    end
    return nil
end

local skinsByStand = {}
for _, skin in ipairs(Pride.SkinChanger.SKINS_CONFIG) do
    local stand = skinParseStandName(skin.Name)
    if stand then
        skinsByStand[stand] = skinsByStand[stand] or {}
        table.insert(skinsByStand[stand], skin)
    end
end

local standNames = {}
for stand, _ in pairs(skinsByStand) do table.insert(standNames, stand) end
table.sort(standNames)

function Pride.SkinChanger.Apply(skinName)
    for _, skin in ipairs(Pride.SkinChanger.SKINS_CONFIG) do
        if skin.Name == skinName or skin.Id == skinName then
            if not skin.Id or skin.Id == "" then
                if Pride.Notify then
                    Pride.Notify("Skin Changer", "No skin yet — add ID for: " .. tostring(skin.Name), 4)
                end
                return false
            end
            skinEnv.SelectedSkin = skin
            skinRefreshCurrentStand()
            if Pride.Notify then
                Pride.Notify("Skin Changer", "Applied: " .. tostring(skin.Name), 3)
            end
            return true
        end
    end
    return false
end

function Pride.SkinChanger.ApplyByStand(standName)
    local skins = skinsByStand[standName]
    if not skins or #skins == 0 then
        if Pride.Notify then
            Pride.Notify("Skin Changer", "No skin yet for: " .. tostring(standName), 4)
        end
        return false
    end
    for _, skin in ipairs(skins) do
        if not skin.Id or skin.Id == "" then
            if Pride.Notify then
                Pride.Notify("Skin Changer", "No skin yet — add ID for: " .. tostring(skin.Name), 4)
            end
        else
            skinEnv.SelectedSkin = skin
            skinRefreshCurrentStand()
            if Pride.Notify then
                Pride.Notify("Skin Changer", "Applied: " .. tostring(skin.Name), 3)
            end
            return true
        end
    end
    return false
end

function Pride.SkinChanger.Clear()
    skinEnv.SelectedSkin = nil
    skinRefreshCurrentStand()
    if Pride.Notify then
        Pride.Notify("Skin Changer", "Original stand restored", 3)
    end
end

function Pride.SkinChanger.SetActive(state)
    skinEnv.Active = state == true
    if not skinEnv.Active then
        skinClearVisual()
    end
end

function Pride.SkinChanger.GetSkinsByStand()
    return skinsByStand
end

function Pride.SkinChanger.GetStandNames()
    return standNames
end

function Pride.SkinChanger.GetEnv()
    return skinEnv
end

local function skinHookCharacter(char)
    if not char or not skinEnv.Active then return end
    local existing = char:FindFirstChild("StandMorph")
    if existing then
        task.spawn(function() task.wait(0.35) skinBindVisualStand(existing) end)
    end
    table.insert(skinEnv.Connections, char.ChildAdded:Connect(function(child)
        if not skinEnv.Active then return end
        if child.Name == "StandMorph" then
            task.wait(0.35)
            skinBindVisualStand(child)
        end
    end))
    table.insert(skinEnv.Connections, char.ChildRemoved:Connect(function(child)
        if not skinEnv.Active then return end
        if child.Name == "StandMorph" and skinEnv.CurrentVisual then
            skinEnv.CurrentVisual:Destroy()
            skinEnv.CurrentVisual = nil
        end
    end))
end

local skinLiving = workspace:FindFirstChild("Living")
local skinCurrentChar = (skinLiving and skinLiving:FindFirstChild(skinLocalPlayer.Name)) or skinLocalPlayer.Character
skinHookCharacter(skinCurrentChar)
table.insert(skinEnv.Connections, skinLocalPlayer.CharacterAdded:Connect(function(newChar)
    if not skinEnv.Active then return end
    task.wait(0.2)
    local targetChar = (skinLiving and skinLiving:FindFirstChild(skinLocalPlayer.Name)) or newChar
    skinHookCharacter(targetChar)
end))

table.insert(skinEnv.Connections, skinLocalPlayer.CharacterAdded:Connect(function()
    if skinEnv.SelectedSkin then task.wait(0.5) skinRefreshCurrentStand() end
end))

function Pride.SkinChanger.Cleanup()
    skinEnv.Active = false
    if skinActiveRenderConn and skinActiveRenderConn.Connected then
        skinActiveRenderConn:Disconnect()
        skinActiveRenderConn = nil
    end
    if skinEnv.CurrentVisual then
        skinEnv.CurrentVisual:Destroy()
        skinEnv.CurrentVisual = nil
    end
    for _, c in ipairs(skinEnv.Connections) do
        pcall(function() c:Disconnect() end)
    end
    skinEnv.Connections = {}
    skinEnv.SelectedSkin = nil
end

return Pride.SkinChanger
