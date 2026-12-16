Pride = Pride or {}
Pride.Emotes = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Client = ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Client")

local ReplicaManager = require(Client:WaitForChild("Data"):WaitForChild("ReplicaManager"))
local NetworkClient = require(Client:WaitForChild("Core"):WaitForChild("NetworkClient"))
local EmoteClass = require(Client:WaitForChild("Classes"):WaitForChild("Emote"))
local EmotesFolder = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Emotes")

local PlayerDataReplica = ReplicaManager:GetPlayerDataReplica()
local EmotesData = PlayerDataReplica.Data.Emotes

if not getgenv().OriginallyOwnedEmotes then
    local orig = {}
    for _, item in ipairs(EmotesData.Owned) do
        orig[item.Name] = true
    end
    getgenv().OriginallyOwnedEmotes = orig
end
local originallyOwned = getgenv().OriginallyOwnedEmotes

local function forceRefreshEmoteGui()
    if PlayerDataReplica.SetValue then
        pcall(function()
            PlayerDataReplica:SetValue({ "Emotes", "Owned" }, EmotesData.Owned)
        end)
    end
    if getgc then
        for _, fn in ipairs(getgc()) do
            if type(fn) == "function" and islclosure(fn) then
                local info = debug.getinfo(fn)
                if info and info.name == "Refresh" and info.source and info.source:find("EmoteGui") then
                    pcall(fn)
                end
            end
        end
    end
end

local function playLocalEmote(emoteName)
    local char = LocalPlayer.Character
    if not char or not EmotesFolder:FindFirstChild(emoteName) then return end
    if getgenv().CurrentLocalEmote then
        pcall(function()
            getgenv().CurrentLocalEmote:Stop()
        end)
    end
    local emoteInstance = EmoteClass.new(char, emoteName)
    emoteInstance.Finish = function(self)
        self:Stop()
    end
    getgenv().CurrentLocalEmote = emoteInstance
    emoteInstance:Play()
end

local function hookNetwork()
    if getgenv().AllEmotesHooked then return false end
    getgenv().AllEmotesHooked = true
    local oldFire = NetworkClient.Fire
    hookfunction(oldFire, function(remoteName, action, arg1, arg2, ...)
        if remoteName == "EmoteRemote" then
            if action == "Equip" then
                local slotIndex = tostring(arg1)
                local newEmote = arg2
                local prevEmote = EmotesData.Equipped[slotIndex]
                if (newEmote and not originallyOwned[newEmote]) or (prevEmote and not originallyOwned[prevEmote]) then
                    EmotesData.Equipped[slotIndex] = newEmote
                    forceRefreshEmoteGui()
                    return
                end
            end
            if action == "Play" and arg1 and not originallyOwned[arg1] then
                playLocalEmote(arg1)
                return
            end
        end
        return oldFire(remoteName, action, arg1, arg2, ...)
    end)
    return true
end

function Pride.Emotes.UnlockAll()
    local currentOwnedMap = {}
    for _, item in ipairs(EmotesData.Owned) do
        currentOwnedMap[item.Name] = true
    end
    local addedCount = 0
    for _, folder in ipairs(EmotesFolder:GetChildren()) do
        if folder:GetAttribute("Rarity") ~= nil and not currentOwnedMap[folder.Name] then
            table.insert(EmotesData.Owned, { Name = folder.Name })
            currentOwnedMap[folder.Name] = true
            addedCount = addedCount + 1
        end
    end
    forceRefreshEmoteGui()
    local hooked = hookNetwork()
    print("[Готово!] Добавлено новых эмоций: " .. addedCount .. ". Всего доступно: " .. #EmotesData.Owned)
    if Pride.Notify then
        Pride.Notify("Emotes", "Added: " .. addedCount .. " | Total: " .. #EmotesData.Owned, 4)
    end
    return addedCount
end

function Pride.Emotes.HookNetwork()
    local hooked = hookNetwork()
    if Pride.Notify then
        Pride.Notify("Emotes", hooked and "Network hooked!" or "Already hooked", 3)
    end
    return hooked
end

function Pride.Emotes.ForceRefresh()
    forceRefreshEmoteGui()
end

function Pride.Emotes.Cleanup()
end

return Pride.Emotes
