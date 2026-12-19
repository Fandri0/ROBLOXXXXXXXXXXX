--!strict
-- Используйте Copy Asset ID на карточке пропуска этой игры. ID иконки и ProductId не подходят.
-- Обе настройки продаж по умолчанию выключены.
return {
    UniverseId = 0, -- game.GameId, НЕ game.PlaceId
    OfferSales = false,
    Items = {
        {
            Key = "Income", Id = 0, Sell = false,
            Name = "Вторая смена",
            Detail = "×2 к доходу установленных нейросетей, в том числе в офлайне.",
            Color = Color3.fromRGB(100, 244, 183), Mark = "×2",
        },
        {
            Key = "XP", Id = 0, Sell = false,
            Name = "Турборазгон",
            Detail = "×2 к опыту разгона, пока ты сидишь за компьютером.",
            Color = Color3.fromRGB(88, 207, 255), Mark = "XP",
        },
        {
            Key = "ExtraSlots", Id = 0, Sell = false,
            Name = "Дополнительная плата",
            Detail = "Ещё 6 мест в Нейросаду на любой ступени развития.",
            Color = Color3.fromRGB(255, 212, 94), Mark = "+6",
        },
        {
            Key = "VIP", Id = 0, Sell = false,
            Name = "VIP-сигнал",
            Detail = "Светящаяся метка VIP над персонажем. Только внешний вид.",
            Color = Color3.fromRGB(255, 141, 221), Mark = "VIP",
        },
        {
            Key = "Auto", Id = 0, Sell = false,
            Name = "Автосборка",
            Detail = "После новой находки ставит лучших. Вручную это бесплатно.",
            Color = Color3.fromRGB(185, 165, 255), Mark = "A",
        },
    },
}
