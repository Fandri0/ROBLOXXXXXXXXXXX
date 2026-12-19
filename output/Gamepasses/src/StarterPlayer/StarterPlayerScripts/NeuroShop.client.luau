--!nonstrict
-- Встроенный магазин. Без настроенных ID не создаёт даже кнопку.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Store = game:GetService("MarketplaceService")
local player = Players.LocalPlayer
local catalog = require(RS:WaitForChild("NeuroPassCatalog"))
if catalog.UniverseId ~= game.GameId or game.GameId == 0 then return end
if RS:GetAttribute("NGP_Configured") == nil then
    RS:GetAttributeChangedSignal("NGP_Configured"):Wait()
end
if not RS:GetAttribute("NGP_Configured") then return end
local settings = RS:WaitForChild("NeuroPassSettings")
local dark, panel, ink = Color3.fromRGB(11, 20, 46), Color3.fromRGB(26, 44, 82), Color3.fromRGB(242, 248, 255)
local mint = Color3.fromRGB(97, 247, 188)

local function make(class, parent, properties)
    local object = Instance.new(class)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end
local function round(object, radius)
    make("UICorner", object, {CornerRadius = UDim.new(0, radius)})
    return object
end
local function text(parent, name, value, position, size, fontSize, isButton)
    local object = make(if isButton then "TextButton" else "TextLabel", parent, {
        Name = name, Position = position, Size = size, Text = value,
        Font = Enum.Font.GothamBold, TextSize = fontSize, TextColor3 = ink,
        TextWrapped = true, TextXAlignment = if isButton then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
        BackgroundColor3 = panel, BackgroundTransparency = if isButton then 0 else 1, BorderSizePixel = 0,
    })
    if isButton then round(object, 11) end
    return object
end
local px = UDim2.fromOffset
local screen = make("ScreenGui", player:WaitForChild("PlayerGui"), {
    Name = "NeuroPassShop", ResetOnSpawn = false, DisplayOrder = 20,
    ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
})
local open = text(screen, "Open", "Пропуски", UDim2.new(1, -120, 0, 16), px(110, 45), 15, true)
open.Visible = false
open.TextColor3 = mint
local window = round(make("Frame", screen, {
    Name = "Window", Size = UDim2.new(1, -18, 1, -18), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = dark, BorderSizePixel = 0, Visible = false,
}), 17)
make("UISizeConstraint", window, {MaxSize = Vector2.new(512, 644)})
text(window, "Title", "ПРОПУСКИ", px(14, 7), UDim2.new(1, -76, 0, 38), 21)
local close = text(window, "Close", "×", UDim2.new(1, -52, 0, 6), px(44, 44), 26, true)
local notice = text(window, "Notice", "Разовая покупка за Robux", px(15, 48), UDim2.new(1, -30, 0, 32), 13)
notice.TextColor3 = Color3.fromRGB(182, 210, 255)
local list = make("ScrollingFrame", window, {
    Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = px(9, 86),
    Size = UDim2.new(1, -18, 1, -96), CanvasSize = px(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollBarThickness = 5, ScrollBarImageColor3 = mint, ScrollingDirection = Enum.ScrollingDirection.Y,
})
make("UIListLayout", list, {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder})
local items = {}
local busy = nil
local function sale(item)
    return catalog.OfferSales and item.Sell
end
local function status(item)
    return player:GetAttribute("NGP_" .. item.Key)
end
local function paint()
    local visible = false
    for _, row in ipairs(items) do
        local item, button = row.item, row.buy
        local owned = status(item) == "Owned"
        row.card.Visible = sale(item) or (owned and item.Key == "Auto")
        visible = visible or row.card.Visible
        local action, enabled = "Проверяем", false
        if owned then
            action = "Куплено"
            if item.Key == "Auto" then
                action, enabled = if player:GetAttribute("NGP_AutoEnabled") then "Отключить" else "Включить", true
            end
        elseif status(item) == "Retry" or row.failed then
            action, enabled = "Повторить", true
        elseif row.unsold then
            action = "Снято"
        elseif status(item) == "Missing" and row.price and not row.loading then
            action, enabled = tostring(row.price) .. " R$", true
        end
        if busy then
            if busy == row then action = "Ожидание" end
            enabled = false
        end
        button.Text = action
        button.Active, button.AutoButtonColor, button.Selectable = enabled, enabled, enabled
        button.BackgroundColor3 = if enabled then item.Color else dark
        button.TextColor3 = if enabled then dark else ink
        row.enabled = enabled
    end
    open.Visible = visible and not window.Visible
end
local function loadPrice(row)
    if not sale(row.item) or row.loading or status(row.item) == "Owned" then return end
    row.loading, row.failed, row.unsold, row.price = true, false, false, nil
    task.spawn(function()
        local ok, data = pcall(Store.GetProductInfoAsync, Store, row.item.Id, Enum.InfoType.GamePass)
        row.loading = false
        if not ok or type(data) ~= "table" then
            row.failed = true
        elseif data.IsForSale == false then
            row.unsold = true
        elseif data.IsForSale == true and type(data.PriceInRobux) == "number" and data.PriceInRobux > 0 then
            row.price = data.PriceInRobux
        else
            row.failed = true
        end
        paint()
    end)
end
local function activate(row)
    if not row.enabled or busy then return end
    local item = row.item
    if status(item) == "Owned" then
        if item.Key == "Auto" then
            settings:FireServer(not player:GetAttribute("NGP_AutoEnabled"))
        end
        return
    end
    if status(item) == "Retry" or row.failed then
        if status(item) == "Retry" then settings:FireServer("Retry") end
        if row.failed then loadPrice(row) end
        paint()
        return
    end
    if not sale(item) or not row.price or status(item) ~= "Missing" then return end
    busy = row
    paint()
    local stamp = os.clock()
    row.stamp = stamp
    task.delay(45, function()
        if busy == row and stamp == row.stamp then
            busy = nil
            notice.Text = "Проверьте статус покупки в Roblox."
            paint()
        end
    end)
    local ok = pcall(Store.PromptGamePassPurchase, Store, player, item.Id)
    if not ok and busy == row then
        busy = nil
        notice.Text = "Окно покупки недоступно. Повторите позже."
        paint()
    end
end
for order, item in ipairs(catalog.Items) do
    if item.Id == 0 then continue end
    local card = round(make("Frame", list, {
        Name = item.Key, LayoutOrder = order, BackgroundColor3 = panel,
        Size = UDim2.new(1, -7, 0, 104), BorderSizePixel = 0,
    }), 12)
    local mark = text(card, "Mark", item.Mark, px(11, 5), px(39, 30), 16)
    mark.TextColor3 = item.Color
    local title = text(card, "Title", item.Name, px(53, 5), UDim2.new(1, -57, 0, 30), 16)
    title.TextScaled = true
    make("UITextSizeConstraint", title, {MinTextSize = 12, MaxTextSize = 17})
    local desc = text(card, "Description", item.Detail, px(11, 36), UDim2.new(1, -128, 1, -42), 14)
    desc.Font = Enum.Font.Gotham
    desc.TextColor3 = Color3.fromRGB(218, 233, 255)
    local buy = text(card, "Action", "Проверяем", UDim2.new(1, -108, 0, 41), px(100, 48), 14, true)
    local row = {item = item, buy = buy, card = card}
    table.insert(items, row)
    buy.Activated:Connect(function() activate(row) end)
    player:GetAttributeChangedSignal("NGP_" .. item.Key):Connect(paint)
end
local function resize()
    for _, row in ipairs(items) do
        row.card.Size = UDim2.new(1, -7, 0, if list.AbsoluteSize.X < 380 then 141 else 104)
    end
end
list:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
player:GetAttributeChangedSignal("NGP_AutoEnabled"):Connect(paint)
player:GetAttributeChangedSignal("NGP_PromptEnd"):Connect(function()
    busy = nil
    paint()
end)
open.Activated:Connect(function()
    window.Visible = true
    notice.Text = "Разовая покупка за Robux"
    resize()
    for _, row in ipairs(items) do loadPrice(row) end
    paint()
end)
close.Activated:Connect(function() window.Visible = false; paint() end)
paint()
