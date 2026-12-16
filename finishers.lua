Pride = Pride or {}
Pride.Finishers = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local ClientFX = ReplicatedStorage:WaitForChild("ClientFX")
local FinishersFolder = ReplicatedStorage:WaitForChild("Modules"):WaitForChild("VFX_Finishers")

Pride.Finishers.Enabled = true
Pride.Finishers.Selected = nil
Pride.Finishers.Cooldown = 4
Pride.Finishers.LastTime = 0
Pride.Finishers.FinisherNames = {}
Pride.Finishers.HookConn = nil

for _, item in ipairs(FinishersFolder:GetChildren()) do
    if item.Name ~= "None" then
        table.insert(Pride.Finishers.FinisherNames, item.Name)
    end
end
table.sort(Pride.Finishers.FinisherNames)

if #Pride.Finishers.FinisherNames > 0 then
    Pride.Finishers.Selected = "Finisher: " .. Pride.Finishers.FinisherNames[1]
end

local function hookFinisher()
    if Pride.Finishers.HookConn then
        Pride.Finishers.HookConn:Disconnect()
        Pride.Finishers.HookConn = nil
    end
    Pride.Finishers.HookConn = ClientFX.OnClientEvent:Connect(function(fxName, data)
        if not Pride.Finishers.Enabled then return end
        if fxName == "Finisher: None" and type(data) == "table" and data.User and data.User.Name == LocalPlayer.Name then
            local now = os.clock()
            if now - Pride.Finishers.LastTime >= Pride.Finishers.Cooldown then
                Pride.Finishers.LastTime = now
                if Pride.Finishers.Selected then
                    firesignal(ClientFX.OnClientEvent, Pride.Finishers.Selected, data)
                end
            end
        end
    end)
end

function Pride.Finishers.SetEnabled(v)
    Pride.Finishers.Enabled = v == true
end

function Pride.Finishers.SetCooldown(v)
    Pride.Finishers.Cooldown = tonumber(v) or 4
end

function Pride.Finishers.SetSelected(name)
    for _, n in ipairs(Pride.Finishers.FinisherNames) do
        if n == name then
            Pride.Finishers.Selected = "Finisher: " .. name
            return true
        end
    end
    return false
end

function Pride.Finishers.Test()
    local myChar = workspace:FindFirstChild("Living") and workspace.Living:FindFirstChild(LocalPlayer.Name)
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if myChar and myRoot and Pride.Finishers.Selected then
        firesignal(ClientFX.OnClientEvent, Pride.Finishers.Selected, {
            Duration = { RespawnTime = 7 },
            Origin = myRoot,
            User = myChar
        })
    end
end

function Pride.Finishers.Cleanup()
    if Pride.Finishers.HookConn then
        Pride.Finishers.HookConn:Disconnect()
        Pride.Finishers.HookConn = nil
    end
end

hookFinisher()

return Pride.Finishers
