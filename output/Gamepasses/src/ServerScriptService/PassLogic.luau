--!strict
-- Модуль без зависимостей от движка. Его же используют тесты Luau CLI.
local Logic = {}
local validKeys: {[string]: boolean} = {Income = true, XP = true, ExtraSlots = true, VIP = true, Auto = true}

local function validId(n: any): boolean
    return type(n) == "number" and n > 0 and n < 2^53 and n % 1 == 0
end

type Catalog = {UniverseId: number, Items: {{Key: string, Id: number}}}
function Logic.ids(config: Catalog, universe: number): ({[string]: number}, {[number]: string})
    local ids: {[string]: number} = {}
    local byId: {[number]: string} = {}
    if not validId(universe) or universe ~= config.UniverseId then return ids, byId end
    for _, item in ipairs(config.Items) do
        if item.Id == 0 then continue end
        -- Не угадываем, кому принадлежит повторяющийся ID.
        if not validId(item.Id) or not validKeys[item.Key] or ids[item.Key] or byId[item.Id] then
            return {}, {}
        end
        ids[item.Key] = item.Id
        byId[item.Id] = item.Key
    end
    return ids, byId
end

export type State = {
    owned: {[string]: boolean},
    status: {[string]: string},
    versions: {[string]: number},
    autoEnabled: boolean,
}

function Logic.new(ids: {[string]: number}): State
    local result: State = {owned = {}, status = {}, versions = {}, autoEnabled = true}
    for key in pairs(ids) do
        result.status[key] = "Pending"
        result.versions[key] = 0
    end
    return result
end

function Logic.begin(state: State, key: string): number
    state.versions[key] += 1
    state.status[key] = "Pending"
    return state.versions[key]
end

-- Ответ запроса, начатого до новой покупки, больше не актуален.
-- При сбое не выдаём новых прав и не теряем уже подтверждённые за текущий вход.
function Logic.resolve(state: State, key: string, version: number, result: boolean?): boolean
    if version ~= state.versions[key] then return false end
    if result == nil then
        state.status[key] = "Retry"
    else
        state.owned[key] = result
        state.status[key] = if result then "Owned" else "Missing"
    end
    return true
end

function Logic.snapshot(state: State)
    local ready = true
    for _, status in pairs(state.status) do
        if status == "Pending" or status == "Retry" then ready = false end
    end
    local own = state.owned
    return {
        Income = if own.Income then 2 else 1,
        XP = if own.XP then 2 else 1,
        ExtraSlots = if own.ExtraSlots then 6 else 0,
        VIP = own.VIP == true,
        Auto = own.Auto == true and state.autoEnabled,
        Ready = ready,
    }
end

function Logic.capacity(base: number, extra: number): number
    assert(base >= 3 and base <= 30 and base % 1 == 0, "baseSlots outside 3..30")
    assert(extra == 0 or extra == 6, "invalid extension")
    return base + extra
end

export type Row = {uid: string, rate10: number, locked: boolean?}

function Logic.best(capacity: number, rows: {Row}, pinned: {string}?): {string}
    local picked, selected, index = {}, {}, {}
    local sorted = table.clone(rows)
    for _, row in ipairs(sorted) do
        assert(type(row.uid) == "string" and row.uid ~= "" and not index[row.uid], "invalid or duplicate uid")
        assert(row.rate10 >= 0 and row.rate10 % 1 == 0, "invalid rate10")
        index[row.uid] = true
    end
    local function pick(uid: string)
        if #picked < capacity and index[uid] and not selected[uid] then
            selected[uid] = true
            table.insert(picked, uid)
        end
    end
    for _, uid in ipairs(pinned or {}) do pick(uid) end
    -- locked защищает от продажи и не влияет на размещение.
    table.sort(sorted, function(a: Row, b: Row)
        if a.rate10 == b.rate10 then return a.uid < b.uid end
        return a.rate10 > b.rate10
    end)
    for _, row in ipairs(sorted) do
        if #picked >= capacity then break end
        pick(row.uid)
    end
    return picked
end

return table.freeze(Logic)
