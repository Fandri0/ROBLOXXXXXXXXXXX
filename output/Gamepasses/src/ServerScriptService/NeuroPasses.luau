-- Серверный API. Признаки на Player предназначены только для отображения.
local Players = game:GetService("Players")
local Store = game:GetService("MarketplaceService")
local RS = game:GetService("ReplicatedStorage")
local Logic = require(script.Parent:WaitForChild("PassLogic"))
local catalog = require(RS:WaitForChild("NeuroPassCatalog"))
local ids, byId = Logic.ids(catalog, game.GameId)
local configured = next(ids) ~= nil
local states, lastAction = {}, {}
local changed = Instance.new("BindableEvent")
local Passes = {Changed = changed.Event}

local function decorate(player, character)
    local head = character:FindFirstChild("Head") or character:WaitForChild("Head", 8)
    if not head or player.Character ~= character then return end
    local old = head:FindFirstChild("NeuroVIP")
    local state = states[player]
    if not state or not state.owned.VIP then
        if old then old:Destroy() end
        return
    end
    if old then return end
    local badge = Instance.new("BillboardGui")
    badge.Name = "NeuroVIP"
    badge.Size = UDim2.fromOffset(104, 25)
    badge.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
    badge.MaxDistance = 60
    badge.AlwaysOnTop = false
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.Text = "✦ VIP ✦"
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeColor3 = Color3.fromRGB(40, 12, 80)
    label.TextStrokeTransparency = 0.1
    label.TextSize = 20
    label.Parent = badge
    local color = Instance.new("UIGradient")
    color.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 255, 245)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 227, 137)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 138, 240)),
    })
    color.Parent = label
    badge.Parent = head
end

local function sync(player, state, key, version, result)
    if states[player] ~= state then return end
    local had = state.owned[key] == true
    if not Logic.resolve(state, key, version, result) then return end
    local has = state.owned[key] == true
    player:SetAttribute("NGP_" .. key, if has then "Owned" else state.status[key])
    if had == has then return end
    if key == "VIP" and player.Character then
        task.spawn(decorate, player, player.Character)
    end
    if key == "Auto" then
        player:SetAttribute("NGP_AutoEnabled", has and state.autoEnabled)
    end
    changed:Fire(player, key, has)
end

local function refresh(player, key, purchased)
    local state, id = states[player], ids[key]
    if not state or not id then return end
    local version = Logic.begin(state, key)
    if not state.owned[key] then player:SetAttribute("NGP_" .. key, "Pending") end
    task.spawn(function()
        for _, seconds in ipairs({0, 1, 3, 8}) do
            if seconds > 0 then task.wait(seconds) end
            if states[player] ~= state or state.versions[key] ~= version then return end
            local ok, owns = pcall(Store.UserOwnsGamePassAsync, Store, player.UserId, id)
            if ok and type(owns) == "boolean" and (not purchased or owns) then
                sync(player, state, key, version, owns)
                return
            end
        end
        sync(player, state, key, version, nil)
    end)
end

local function attach(player)
    if states[player] or player.Parent ~= Players then return end
    local state = Logic.new(ids)
    states[player] = state
    if not configured then return end
    if ids.VIP then
        player.CharacterAdded:Connect(function(character)
            if state.owned.VIP then task.spawn(decorate, player, character) end
        end)
    end
    for key in pairs(ids) do refresh(player, key, false) end
    -- Локально меняется только состояние отображения. Права проверяет сервер.
    task.spawn(function()
        while states[player] == state do
            task.wait(120 + math.random(0, 30))
            if states[player] ~= state then break end
            for key, status in pairs(state.status) do
                if status == "Missing" or status == "Retry" then refresh(player, key, false) end
            end
        end
    end)
end

function Passes.Get(player)
    local state = states[player]
    return Logic.snapshot(state or Logic.new(ids))
end

function Passes.Await(player, timeout)
    local untilTime = os.clock() + (timeout or 8)
    local snapshot = Passes.Get(player)
    while player.Parent == Players and not snapshot.Ready and os.clock() < untilTime do
        task.wait(0.1)
        snapshot = Passes.Get(player)
    end
    return snapshot
end

function Passes.Capacity(player, baseSlots)
    return Logic.capacity(baseSlots, Passes.Get(player).ExtraSlots)
end

function Passes.Best(player, baseSlots, rows, pinnedUids)
    return Logic.best(Passes.Capacity(player, baseSlots), rows, pinnedUids)
end

function Passes.AfterDrop(player, baseSlots, rows, pinnedUids)
    if not Passes.Get(player).Auto then return nil end
    return Passes.Best(player, baseSlots, rows, pinnedUids)
end

if configured then
    Store.PromptGamePassPurchaseFinished:Connect(function(player, id, purchased)
        local key = byId[id]
        if not key or not states[player] then return end
        if purchased then refresh(player, key, true) end
        player:SetAttribute("NGP_PromptEnd", (player:GetAttribute("NGP_PromptEnd") or 0) + 1)
    end)

    local action = Instance.new("RemoteEvent")
    action.Name = "NeuroPassSettings"
    action.OnServerEvent:Connect(function(player, request)
        if type(request) ~= "boolean" and request ~= "Retry" then return end
        local state = states[player]
        local now = os.clock()
        if not state or now < (lastAction[player] or 0) then return end
        if request == "Retry" then
            lastAction[player] = now + 8
            for key, status in pairs(state.status) do
                if status == "Retry" then refresh(player, key, false) end
            end
        elseif state.owned.Auto then
            lastAction[player] = now + 0.5
            state.autoEnabled = request
            player:SetAttribute("NGP_AutoEnabled", request)
        end
    end)
    action.Parent = RS
elseif catalog.UniverseId ~= 0 or catalog.OfferSales then
    warn("NeuroPasses: проверьте UniverseId, ID пропусков и отсутствие дублей.")
end

Players.PlayerAdded:Connect(attach)
Players.PlayerRemoving:Connect(function(player)
    states[player] = nil
    lastAction[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do attach(player) end
RS:SetAttribute("NGP_Configured", configured)
return table.freeze(Passes)
