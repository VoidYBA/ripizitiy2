Pride = Pride or {}
Pride.StandPilot = {}

local StandPilot = _G.PrideStandPilotRuntime or {}
_G.PrideStandPilotRuntime = StandPilot

StandPilot.Enabled = false
StandPilot.Connections = {}
StandPilot.Collision = {}
StandPilot.CollisionGroups = {}
StandPilot.AlignStates = {}
StandPilot.InfiniteRangeEnabled = false
StandPilot.InfiniteRangeConnection = nil
StandPilot.Character = nil
StandPilot.Stand = nil
StandPilot.Controller = nil
StandPilot.FocusCam = nil
StandPilot.AnimationTracks = {}
StandPilot.AnimationObjects = {}
StandPilot.Animator = nil
StandPilot.ActiveMovementAnimation = nil
StandPilot.WalkSpeed = 16
StandPilot.RunSpeed = 44
StandPilot.OriginalWalkSpeed = nil
StandPilot.OriginalHipHeight = nil
StandPilot.ActiveSpeedMode = nil

local STAND_PILOT_GROUND_LIFT = 0.55
local STAND_PILOT_ANIMATION_IDS = {
    {Name = "Idle", Id = "rbxassetid://4628343401", Priority = Enum.AnimationPriority.Movement},
    {Name = "IdleSecondary", Id = "rbxassetid://4653736266", Priority = Enum.AnimationPriority.Movement},
    {Name = "SlowWalk", Id = "rbxassetid://4773319528", Priority = Enum.AnimationPriority.Movement},
    {Name = "Walk", Id = "rbxassetid://4653548217", Priority = Enum.AnimationPriority.Movement},
    {Name = "Run", Id = "rbxassetid://5191325822", Priority = Enum.AnimationPriority.Action},
}

local LP = Pride.Player
local UserInputService = Pride.UserInputService
local RunService = Pride.RunService
local ReplicatedStorage = Pride.ReplicatedStorage
local PhysicsService = game:GetService("PhysicsService")

local function getStandMorph()
    local character = LP.Character
    return character and character:FindFirstChild("StandMorph")
end

local function getCharacterRemoteFunction(character)
    character = character or LP.Character
    if not character then return nil end
    local remoteFunction = character:FindFirstChild("RemoteFunction")
    if not remoteFunction then
        local ok, result = pcall(function() return character:WaitForChild("RemoteFunction", 5) end)
        if ok then remoteFunction = result end
    end
    return remoteFunction
end

local function resolveStandController(standMorph)
    if not standMorph then return nil end
    local humanoid = standMorph:FindFirstChildOfClass("Humanoid")
    if humanoid then return humanoid end
    return standMorph:FindFirstChildOfClass("AnimationController") or standMorph:FindFirstChild("AnimationController")
end

local function prepareStandPilotController(controller)
    if not controller then return end
    StandPilot.OriginalWalkSpeed = nil
    StandPilot.OriginalHipHeight = nil
    StandPilot.ActiveSpeedMode = nil
    pcall(function()
        local currentSpeed = controller.WalkSpeed
        if type(currentSpeed) == "number" then
            StandPilot.OriginalWalkSpeed = currentSpeed
        end
    end)
    if controller:IsA("Humanoid") then
        pcall(function()
            StandPilot.OriginalHipHeight = controller.HipHeight
            controller.HipHeight = StandPilot.OriginalHipHeight + STAND_PILOT_GROUND_LIFT
        end)
    end
end

local function applyStandPilotSpeed(modeName)
    local controller = StandPilot.Controller
    if not controller or not controller.Parent then return end
    local desiredSpeed
    if modeName == "Run" then
        desiredSpeed = StandPilot.RunSpeed
    elseif modeName == "SlowWalk" then
        desiredSpeed = math.min(StandPilot.WalkSpeed, 8)
    else
        desiredSpeed = StandPilot.WalkSpeed
    end
    pcall(function()
        controller.WalkSpeed = desiredSpeed
    end)
    StandPilot.ActiveSpeedMode = modeName
end

local function standPilotAnimationRate(modeName)
    local rate = 1
    if modeName == "Walk" then
        rate = StandPilot.WalkSpeed / 18
    elseif modeName == "SlowWalk" then
        rate = math.min(StandPilot.WalkSpeed, 8) / 10
    elseif modeName == "Run" then
        rate = StandPilot.RunSpeed / 52
    end
    return math.clamp(rate, 0.55, 1.35)
end

local function clearStandPilotAnimations()
    for _, track in pairs(StandPilot.AnimationTracks or {}) do
        if track then pcall(function() track:Stop(0.12) end) end
    end
    for _, animation in pairs(StandPilot.AnimationObjects or {}) do
        if animation then pcall(function() animation:Destroy() end) end
    end
    StandPilot.AnimationTracks = {}
    StandPilot.AnimationObjects = {}
    StandPilot.Animator = nil
    StandPilot.ActiveMovementAnimation = nil
end

local function bindStandPilotAnimations(stand, controller)
    clearStandPilotAnimations()
    if not stand or not controller then return end
    local animator = controller:FindFirstChildOfClass("Animator")
    if not animator and (controller:IsA("Humanoid") or controller:IsA("AnimationController")) then
        local ok, created = pcall(function()
            local newAnimator = Instance.new("Animator")
            newAnimator.Parent = controller
            return newAnimator
        end)
        if ok then animator = created end
    end
    if not animator then return end
    StandPilot.Animator = animator
    for _, definition in ipairs(STAND_PILOT_ANIMATION_IDS) do
        local animation = Instance.new("Animation")
        animation.Name = "PridePilot_" .. definition.Name
        animation.AnimationId = definition.Id
        local ok, track = pcall(function() return animator:LoadAnimation(animation) end)
        if ok and track then
            track.Looped = true
            track.Priority = definition.Priority
            StandPilot.AnimationTracks[definition.Name] = track
            StandPilot.AnimationObjects[definition.Name] = animation
        else
            pcall(function() animation:Destroy() end)
        end
    end
end

local function updateStandPilotMovementAnimation()
    if not StandPilot.Enabled then return end
    local character = StandPilot.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local movement = humanoid and humanoid.MoveDirection or Vector3.zero
    local characterIsMoving = movement.Magnitude > 0.05
    local sprinting = character and character:GetAttribute("Sprinting") == true
    local shiftDown = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
        or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
    local slowWalkDown = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
        or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
    local stateName = "Idle"
    if characterIsMoving then
        if sprinting or shiftDown then
            stateName = "Run"
        elseif slowWalkDown or StandPilot.WalkSpeed <= 8 then
            stateName = "SlowWalk"
        else
            stateName = "Walk"
        end
    end
    applyStandPilotSpeed(stateName)
    if stateName == "Idle" then
        for name, track in pairs(StandPilot.AnimationTracks or {}) do
            if track and name ~= "Idle" and name ~= "IdleSecondary" then
                pcall(function() track:Stop(0.15) end)
            end
        end
        for _, name in ipairs({"Idle", "IdleSecondary"}) do
            local idleTrack = StandPilot.AnimationTracks[name]
            if idleTrack then
                pcall(function()
                    idleTrack:AdjustSpeed(1)
                    if not idleTrack.IsPlaying then
                        idleTrack:Play(0.18, 1, 1)
                    end
                end)
            end
        end
        StandPilot.ActiveMovementAnimation = "Idle"
        return
    end
    local selected = StandPilot.AnimationTracks[stateName]
    local playbackRate = standPilotAnimationRate(stateName)
    if StandPilot.ActiveMovementAnimation == stateName then
        if selected then pcall(function() selected:AdjustSpeed(playbackRate) end) end
        return
    end
    for _, track in pairs(StandPilot.AnimationTracks or {}) do
        if track then pcall(function() track:Stop(0.15) end) end
    end
    if selected then
        pcall(function()
            selected:Play(0.15, 1, playbackRate)
        end)
        StandPilot.ActiveMovementAnimation = stateName
    else
        StandPilot.ActiveMovementAnimation = nil
    end
end

local function setPilotCollisionGroup(object)
    if not object or not object.Parent then return end
    if object:IsA("BasePart") or object:IsA("UnionOperation") then
        pcall(function()
            if StandPilot.CollisionGroups[object] == nil then
                StandPilot.CollisionGroups[object] = object.CollisionGroup
            end
            PhysicsService:SetPartCollisionGroup(object, "Players")
        end)
    end
end

local function stopStandPilot()
    local wasActive = StandPilot.Enabled
    StandPilot.Enabled = false
    local controllerToRestore = StandPilot.Controller
    if controllerToRestore and controllerToRestore.Parent then
        if StandPilot.OriginalWalkSpeed ~= nil then
            pcall(function() controllerToRestore.WalkSpeed = StandPilot.OriginalWalkSpeed end)
        end
        if controllerToRestore:IsA("Humanoid") and StandPilot.OriginalHipHeight ~= nil then
            pcall(function() controllerToRestore.HipHeight = StandPilot.OriginalHipHeight end)
        end
    end
    clearStandPilotAnimations()
    for _, connection in pairs(StandPilot.Connections or {}) do
        if connection then pcall(function() connection:Disconnect() end) end
    end
    StandPilot.Connections = {}
    for part, canCollide in pairs(StandPilot.Collision or {}) do
        if part and part.Parent then pcall(function() part.CanCollide = canCollide end) end
    end
    StandPilot.Collision = {}
    for part, collisionGroup in pairs(StandPilot.CollisionGroups or {}) do
        if part and part.Parent and type(collisionGroup) == "string" then
            pcall(function() part.CollisionGroup = collisionGroup end)
        end
    end
    StandPilot.CollisionGroups = {}
    for constraint, wasEnabled in pairs(StandPilot.AlignStates or {}) do
        if constraint and constraint.Parent then pcall(function() constraint.Enabled = wasEnabled end) end
    end
    StandPilot.AlignStates = {}
    local character = StandPilot.Character
    local stand = StandPilot.Stand
    local characterRoot = character and character:FindFirstChild("HumanoidRootPart")
    local standRoot = stand and stand:FindFirstChild("HumanoidRootPart")
    if characterRoot and standRoot then
        pcall(function()
            characterRoot.CFrame = standRoot.CFrame
            characterRoot.AssemblyLinearVelocity = Vector3.zero
            characterRoot.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    if StandPilot.FocusCam then pcall(function() StandPilot.FocusCam:Destroy() end) end
    StandPilot.FocusCam = nil
    local locations = workspace:FindFirstChild("Locations")
    local storage = ReplicatedStorage:FindFirstChild("TempStoragePilot")
    if storage then
        if locations then
            for _, object in ipairs(storage:GetChildren()) do
                if object.Name == "Naples' Sewers" then pcall(function() object.Parent = locations end) end
            end
        end
        pcall(function() storage:Destroy() end)
    end
    if stand and stand.Parent and character then
        local remoteFunction = getCharacterRemoteFunction(character)
        if remoteFunction then pcall(function() remoteFunction:InvokeServer("ToggleStand", "Toggle") end) end
    end
    StandPilot.Character = nil
    StandPilot.Stand = nil
    StandPilot.Controller = nil
    StandPilot.OriginalWalkSpeed = nil
    StandPilot.OriginalHipHeight = nil
    StandPilot.ActiveSpeedMode = nil
    if wasActive and Pride.Notify then Pride.Notify("Stand Pilot", "Stand Pilot disabled.", 3) end
end

StandPilot.Cleanup = stopStandPilot

local function setStandPilot(enabled)
    if not enabled then
        stopStandPilot()
        return
    end
    if StandPilot.Enabled then return end
    local character = LP.Character or LP.CharacterAdded:Wait()
    local characterRoot = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local remoteFunction = getCharacterRemoteFunction(character)
    if not characterRoot or not humanoid or not remoteFunction then
        if Pride.Notify then Pride.Notify("Stand Pilot", "Character is not ready yet.", 3) end
        return
    end
    local stand = character:FindFirstChild("StandMorph")
    if not stand then
        pcall(function() remoteFunction:InvokeServer("ToggleStand", "Toggle") end)
        local deadline = tick() + 5
        repeat
            task.wait(0.1)
            stand = character:FindFirstChild("StandMorph")
        until stand or tick() >= deadline or LP.Character ~= character
    end
    if not stand then
        if Pride.Notify then Pride.Notify("Stand Pilot", "Could not summon your stand.", 3) end
        return
    end
    local controller = resolveStandController(stand)
    local standRoot = stand:FindFirstChild("HumanoidRootPart") or stand:WaitForChild("HumanoidRootPart", 3)
    if not controller or not standRoot then
        if Pride.Notify then Pride.Notify("Stand Pilot", "Stand is not fully loaded.", 3) end
        return
    end
    StandPilot.Character = character
    StandPilot.Stand = stand
    StandPilot.Controller = controller
    StandPilot.Connections = {}
    StandPilot.Collision = {}
    StandPilot.CollisionGroups = {}
    StandPilot.AlignStates = {}
    prepareStandPilotController(controller)
    bindStandPilotAnimations(stand, controller)
    pcall(function()
        local oldFocus = character:FindFirstChild("FocusCam")
        if oldFocus then oldFocus:Destroy() end
        local focus = Instance.new("ObjectValue")
        focus.Name = "FocusCam"
        focus.Value = controller
        focus.Parent = stand.Parent or character
        StandPilot.FocusCam = focus
    end)
    pcall(function()
        local oldStorage = ReplicatedStorage:FindFirstChild("TempStoragePilot")
        if oldStorage then oldStorage:Destroy() end
        local storage = Instance.new("Folder")
        storage.Name = "TempStoragePilot"
        storage.Parent = ReplicatedStorage
        local locations = workspace:FindFirstChild("Locations")
        local sewers = locations and locations:FindFirstChild("Naples' Sewers")
        if sewers then sewers.Parent = storage end
    end)
    local primary = stand.PrimaryPart or standRoot
    local standAttach = primary and primary:FindFirstChild("StandAttach")
    if standAttach then
        for _, name in ipairs({"AlignOrientation", "AlignPosition"}) do
            local constraint = standAttach:FindFirstChild(name)
            if constraint then
                StandPilot.AlignStates[constraint] = constraint.Enabled
                pcall(function() constraint.Enabled = false end)
            end
        end
    end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            StandPilot.Collision[part] = part.CanCollide
            pcall(function() part.CanCollide = false end)
        end
    end
    StandPilot.Enabled = true
    table.insert(StandPilot.Connections, UserInputService.JumpRequest:Connect(function()
        if not StandPilot.Enabled or not StandPilot.Controller then return end
        pcall(function() StandPilot.Controller.Jump = true end)
    end))
    table.insert(StandPilot.Connections, character.DescendantAdded:Connect(function(object)
        if not StandPilot.Enabled or not object:IsA("BasePart") then return end
        if StandPilot.Collision[object] == nil then StandPilot.Collision[object] = object.CanCollide end
        pcall(function() object.CanCollide = false end)
        setPilotCollisionGroup(object)
    end))
    local nextSummonAttempt = 0
    table.insert(StandPilot.Connections, RunService.Heartbeat:Connect(function()
        if not StandPilot.Enabled then return end
        if LP.Character ~= character or not character.Parent then
            stopStandPilot()
            return
        end
        if not stand or not stand.Parent then
            local currentStand = getStandMorph()
            if currentStand then
                stand = currentStand
                StandPilot.Stand = currentStand
                standRoot = currentStand:FindFirstChild("HumanoidRootPart")
                controller = resolveStandController(currentStand)
                StandPilot.Controller = controller
                prepareStandPilotController(controller)
                bindStandPilotAnimations(currentStand, controller)
            else
                if tick() >= nextSummonAttempt then
                    nextSummonAttempt = tick() + 1
                    pcall(function() remoteFunction:InvokeServer("ToggleStand", "Toggle") end)
                end
                return
            end
        end
        local camera = workspace.CurrentCamera
        if camera and controller and type(controller.Move) == "function" then
            local moveDirection = camera.CFrame:VectorToObjectSpace(humanoid.MoveDirection)
            pcall(function() controller:Move(moveDirection, true) end)
        end
        updateStandPilotMovementAnimation()
        if standRoot and standRoot.Parent and characterRoot and characterRoot.Parent then
            pcall(function()
                characterRoot.CFrame = standRoot.CFrame - Vector3.new(0, 35, 0)
                characterRoot.AssemblyLinearVelocity = Vector3.zero
                characterRoot.AssemblyAngularVelocity = Vector3.zero
            end)
        end
    end))
    pcall(function()
        for _, object in ipairs((stand.Parent or stand):GetDescendants()) do setPilotCollisionGroup(object) end
    end)
    if Pride.Notify then Pride.Notify("Stand Pilot", "Stand Pilot enabled.", 3) end
end

function Pride.StandPilot.ToggleStand()
    task.spawn(function()
        local ok, err = pcall(function()
            local character = LP.Character or LP.CharacterAdded:Wait()
            local remoteFunction = getCharacterRemoteFunction(character)
            if not remoteFunction then error("RemoteFunction is not ready") end
            remoteFunction:InvokeServer("ToggleStand", "Toggle")
        end)
        if ok then
            if Pride.Notify then Pride.Notify("Toggle Stand", "Stand toggle requested.", 3) end
        else
            if Pride.Notify then Pride.Notify("Toggle Stand", tostring(err), 3) end
        end
    end)
end

function Pride.StandPilot.SetEnabled(enabled)
    task.spawn(function()
        local ok, err = pcall(function() setStandPilot(enabled) end)
        if not ok then
            pcall(stopStandPilot)
            if Pride.Notify then Pride.Notify("Stand Pilot", "Could not change Stand Pilot: " .. tostring(err), 3) end
        end
    end)
end

function Pride.StandPilot.SetWalkSpeed(v)
    StandPilot.WalkSpeed = math.clamp(tonumber(v) or 16, 1, 100)
end

function Pride.StandPilot.SetRunSpeed(v)
    StandPilot.RunSpeed = math.clamp(tonumber(v) or 44, 1, 150)
end

function Pride.StandPilot.SetInfiniteRange(enabled)
    StandPilot.InfiniteRangeEnabled = enabled == true
    if StandPilot.InfiniteRangeConnection then
        pcall(function() StandPilot.InfiniteRangeConnection:Disconnect() end)
        StandPilot.InfiniteRangeConnection = nil
    end
    if StandPilot.InfiniteRangeEnabled then
        StandPilot.InfiniteRangeConnection = RunService.Heartbeat:Connect(function()
            pcall(function()
                local stand = getStandMorph()
                local isPiloting = stand and stand:FindFirstChild("IsPiloting")
                if isPiloting then isPiloting.Value = 999999 end
            end)
        end)
        if Pride.Notify then Pride.Notify("Pilot", "Infinite Pilot Range enabled.", 3) end
    else
        if Pride.Notify then Pride.Notify("Pilot", "Infinite Pilot Range disabled.", 3) end
    end
end

function Pride.StandPilot.Cleanup()
    stopStandPilot()
    if StandPilot.InfiniteRangeConnection then
        pcall(function() StandPilot.InfiniteRangeConnection:Disconnect() end)
        StandPilot.InfiniteRangeConnection = nil
    end
    if _G.PrideMiscCharacterAddedConnection then
        pcall(function() _G.PrideMiscCharacterAddedConnection:Disconnect() end)
        _G.PrideMiscCharacterAddedConnection = nil
    end
end

if _G.PrideMiscCharacterAddedConnection then
    pcall(function() _G.PrideMiscCharacterAddedConnection:Disconnect() end)
end
_G.PrideMiscCharacterAddedConnection = LP.CharacterAdded:Connect(function()
    task.delay(1, function()
        if StandPilot.Enabled then stopStandPilot() end
    end)
end)

return Pride.StandPilot
