local config = readCatalog()
rs.NeuroPassCatalog = config
assert(config.UniverseId == 0 and not config.OfferSales)
for _, it in ipairs(config.Items) do assert(it.Id == 0 and not it.Sell) end
local disabled = startServer()
assert(disabled.Get(first).Ready and disabled.Get(first).Income == 1)
assert(not rs:GetAttribute("NGP_Configured") and next(reads) == nil)
startClient()
assert(not first.PlayerGui.NeuroPassShop)

config.UniverseId = 444
for i, it in ipairs(config.Items) do it.Id = 100 + i end
local Passes = startServer()
assert(rs:GetAttribute("NGP_Configured"))
assert(Passes.Get(first).Income == 2 and Passes.Get(first).VIP)
assert(Passes.Await(first, 0).Ready and first.Character.Head.NeuroVIP)
assert(Passes.Capacity(first, 3) == 3)
assert(Passes.AfterDrop(first, 3, {}) == nil)
local order = Passes.Best(first, 3, {{uid = "x", rate10 = 1}})
assert(order[1] == "x")
local changed = {}
Passes.Changed:Connect(function(player, key, active)
    table.insert(changed, {player, key, active})
end)
local remote = rs.NeuroPassSettings
function remote:FireServer(value) self.OnServerEvent:Fire(first, value) end
ps.PlayerAdded:Fire(second)
ps.PlayerAdded:Fire(second)
assert(Passes.Get(second).Income == 1 and Passes.Get(second).XP == 1)
second:SetAttribute("NGP_Auto", "Owned")
remote.OnServerEvent:Fire(second, true)
remote.OnServerEvent:Fire(second, {XP = 2})
assert(not Passes.Get(second).Auto and Passes.Get(second).XP == 1)
local function result(p, id, ok) market.PromptGamePassPurchaseFinished:Fire(p, id, ok) end
result(second, 999, true)
result(second, 102, false)
assert(not reads[999] and Passes.Get(second).XP == 1 and #changed == 0)
result(second, 102, true)
assert(second:GetAttribute("NGP_XP") == "Retry" and Passes.Get(second).XP == 1)
owned[2][102] = "fail"
remote.OnServerEvent:Fire(second, "Retry")
assert(not Passes.Get(second).Ready and Passes.Get(second).XP == 1)
owned[2][102] = true
now += 9
remote.OnServerEvent:Fire(second, "Retry")
assert(Passes.Get(second).Ready and Passes.Get(second).XP == 2)
result(second, 102, true)
assert(#changed == 1 and changed[1][1] == second and changed[1][2] == "XP" and changed[1][3])
owned[2][103] = true
resume(polls[2])
assert(Passes.Capacity(second, 30) == 36)
ps.PlayerRemoving:Fire(second)
result(second, 103, true)
assert(Passes.Capacity(second, 30) == 30)
print("PASS disabled setup, join, VIP, free action, untrusted remote, cancelled, unknown and duplicate prompts, retry, background refresh and removal")

config.OfferSales = true
for _, it in ipairs(config.Items) do it.Sell = true end
info[103] = "fail"
info[105] = {IsForSale = false}
startClient()
local screen = first.PlayerGui.NeuroPassShop
local window = screen.Window
assert(screen.Open.Visible and not window.Visible)
screen.Open.Activated:Fire()
local cards = window.List
assert(cards.Income.Action.Text == "Куплено")
assert(cards.XP.Action.Text == "1102 R$")
assert(cards.ExtraSlots.Action.Text == "Повторить")
assert(cards.Auto.Action.Text == "Снято")
cards.Income.Action.Activated:Fire()
cards.Auto.Action.Activated:Fire()
assert(#prompts == 0)
info[103] = {IsForSale = true, PriceInRobux = 42}
cards.ExtraSlots.Action.Activated:Fire()
assert(cards.ExtraSlots.Action.Text == "42 R$")
cards.XP.Action.Activated:Fire()
cards.ExtraSlots.Action.Activated:Fire()
assert(#prompts == 1 and prompts[1] == 102)
result(first, 102, false)
assert(Passes.Get(first).XP == 1 and cards.XP.Action.Text == "1102 R$")
cards.XP.Action.Activated:Fire()
owned[1][102] = true
result(first, 102, true)
assert(Passes.Get(first).XP == 2 and cards.XP.Action.Text == "Куплено")
owned[1][105] = true
result(first, 105, true)
assert(Passes.Get(first).Auto and cards.Auto.Action.Text == "Отключить")
assert(Passes.AfterDrop(first, 3, {{uid = "a", rate10 = 2}})[1] == "a")
cards.Auto.Action.Activated:Fire()
assert(not Passes.Get(first).Auto and Passes.AfterDrop(first, 3, {}) == nil)
now += 1
cards.Auto.Action.Activated:Fire()
assert(Passes.Get(first).Auto and #prompts == 2)
window.Close.Activated:Fire()
assert(screen.Open.Visible and not window.Visible)
print("PASS shop, real-time prices, off-sale and price outage, serial prompts, pass activation and auto toggle")
