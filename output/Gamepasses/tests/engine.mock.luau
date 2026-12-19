-- Подставляются только сервисы и планировщик. Каталог, сервер и клиент берутся из src.
local now = 100
local os = {clock = function() return now end}
local function signal()
    local handlers = {}
    return {
        Connect = function(_, f) table.insert(handlers, f) end,
        Fire = function(_, ...) for _, f in ipairs(handlers) do f(...) end end,
    }
end
local polls, delayed = {}, {}
local function resume(thread, ...)
    local ok, err = coroutine.resume(thread, ...)
    assert(ok, tostring(err))
end
local task = {
    spawn = function(f, ...) resume(coroutine.create(f), ...) end,
    wait = function(dt)
        if dt >= 100 then
            table.insert(polls, coroutine.running())
            coroutine.yield()
        else
            now += dt
        end
    end,
    delay = function(_, f) table.insert(delayed, f) end,
}
local function vec(x, y) return {X = x, Y = y} end
local Color3 = {new = vec, fromRGB = vec}
local ColorSequence, ColorSequenceKeypoint = {new = vec}, {new = vec}
local Vector2, Vector3 = {new = vec}, {new = vec}
local UDim, UDim2 = {new = vec}, {new = vec, fromOffset = vec, fromScale = vec}
local Enum = setmetatable({}, {__index = function() return {} end})
Enum.InfoType = {GamePass = "GamePass"}
local function object(kind)
    local attrs, signals = {}, {}
    local obj = {
        Name = kind, Event = signal(), Activated = signal(), OnServerEvent = signal(),
        AbsoluteSize = vec(320, 800), CharacterAdded = signal(),
    }
    function obj:Fire(...) self.Event:Fire(...) end
    function obj:GetAttributeChangedSignal(key)
        if not signals[key] then signals[key] = signal() end
        return signals[key]
    end
    function obj:GetPropertyChangedSignal(key) return self:GetAttributeChangedSignal(key) end
    function obj:SetAttribute(key, value)
        if attrs[key] == value then return end
        attrs[key] = value
        self:GetAttributeChangedSignal(key):Fire()
    end
    function obj:GetAttribute(key) return attrs[key] end
    function obj:WaitForChild(key) return assert(self[key], key) end
    function obj:FindFirstChild(key) return self[key] end
    return setmetatable(obj, {
        __newindex = function(t, k, v)
            rawset(t, k, v)
            if k == "Parent" and v then v[t.Name] = t end
        end,
    })
end
local Instance = {new = object}
local ps, rs, market = object("Players"), object("ReplicatedStorage"), object("MarketplaceService")
ps.PlayerAdded, ps.PlayerRemoving = signal(), signal()
market.PromptGamePassPurchaseFinished = signal()
local function createPlayer(id)
    local p = object("player" .. id)
    p.UserId, p.Parent, p.PlayerGui = id, ps, object("PlayerGui")
    p.Character = {Head = object("Head"), FindFirstChild = function(self, k) return self[k] end}
    return p
end
local first, second = createPlayer(1), createPlayer(2)
ps.LocalPlayer = first
function ps:GetPlayers() return {first} end
local game = {GameId = 444, Players = ps, ReplicatedStorage = rs, MarketplaceService = market}
function game:GetService(name) return assert(self[name], name) end
local script = {Parent = {WaitForChild = function(_, name)
    assert(name == "PassLogic")
    return providedLogic
end}}
local require = function(value) return value end
local owned = {[1] = {[101] = true, [104] = true}, [2] = {}}
local prompts, info, reads = {}, {}, {}
function market:UserOwnsGamePassAsync(user, id)
    reads[id] = (reads[id] or 0) + 1
    local item = owned[user][id]
    if item == "fail" then error("Temporary store error") end
    return item == true
end
function market:GetProductInfoAsync(id, kind)
    assert(kind == "GamePass")
    if info[id] == "fail" then error("No price") end
    return info[id] or {IsForSale = true, PriceInRobux = id + 1000}
end
function market:PromptGamePassPurchase(player, id)
    assert(player == first)
    table.insert(prompts, id)
end
