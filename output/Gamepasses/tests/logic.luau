local Logic = providedLogic
local function disabled(items, universe)
    local ids, byId = Logic.ids({UniverseId = 17, Items = items}, universe or 17)
    assert(next(ids) == nil and next(byId) == nil)
end
disabled({{Key = "Income", Id = 0}})
disabled({{Key = "Income", Id = 1}}, 18)
disabled({{Key = "Income", Id = 1}}, 0)
disabled({{Key = "Income", Id = 1}, {Key = "XP", Id = 1}})
disabled({{Key = "VIP", Id = 1}, {Key = "VIP", Id = 2}})
disabled({{Key = "secret", Id = 2}})
for _, invalid in ipairs({-1, 0.5, 2^53, math.huge, 0/0, "1"}) do
    disabled({{Key = "Auto", Id = invalid}})
end
local ids, byId = Logic.ids({UniverseId = 17, Items = {
    {Key = "Income", Id = 5}, {Key = "XP", Id = 6}, {Key = "ExtraSlots", Id = 0},
}}, 17)
assert(ids.Income == 5 and byId[6] == "XP" and not ids.ExtraSlots)
local state = Logic.new(ids)
local base = Logic.snapshot(state)
assert(not base.Ready and base.Income == 1 and base.XP == 1 and base.ExtraSlots == 0)
local old = Logic.begin(state, "Income")
local current = Logic.begin(state, "Income")
assert(Logic.resolve(state, "Income", current, true))
assert(not Logic.resolve(state, "Income", old, false))
assert(Logic.snapshot(state).Income == 2)
local function apply(key, value)
    assert(Logic.resolve(state, key, Logic.begin(state, key), value))
end
apply("XP", nil)
assert(state.status.XP == "Retry" and not Logic.snapshot(state).Ready and Logic.snapshot(state).XP == 1)
apply("XP", false)
assert(Logic.snapshot(state).Ready)
apply("Income", nil)
assert(Logic.snapshot(state).Income == 2 and not Logic.snapshot(state).Ready)
apply("Income", false)
assert(Logic.snapshot(state).Income == 1)
assert(Logic.capacity(3, 0) == 3 and Logic.capacity(3, 6) == 9 and Logic.capacity(30, 6) == 36)
assert(not pcall(Logic.capacity, 2, 0) and not pcall(Logic.capacity, 31, 0))
assert(not pcall(Logic.capacity, 3.5, 0) and not pcall(Logic.capacity, 3, 12))
local rows = {
    {uid = "d", rate10 = 10}, {uid = "a", rate10 = 30},
    {uid = "c", rate10 = 30}, {uid = "b", rate10 = 40, locked = true},
}
assert(table.concat(Logic.best(3, rows)) == "bac")
assert(table.concat(Logic.best(3, rows, {"d", "gone", "d"})) == "dba")
assert(table.concat(Logic.best(3, rows, {"d", "a", "c", "b"})) == "dac")
assert(rows[1].uid == "d" and #Logic.best(36, {}) == 0)
assert(not pcall(Logic.best, 3, {rows[1], rows[1]}))
assert(not pcall(Logic.best, 3, {{uid = "", rate10 = 1}}))
assert(not pcall(Logic.best, 3, {{uid = "x", rate10 = -1}}))
print("PASS configuration, snapshots, stale reads, safety, caps, pins and ranking")
