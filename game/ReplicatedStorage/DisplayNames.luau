-- Display strings only. Profile IDs, balance and unlocks stay unchanged.
local names={
	["Стеклянный кэш"]="Glass Cache",["Турбинный зал"]="Turbine Hall",
	["Сигнал"]="Signal",["Тик"]="Tick",["Узел"]="Knot",["Пиксель"]="Pixel",
	["Азимут"]="Azimuth",["Эскиз"]="Sketch",["Пульсар"]="Pulsar",["Люмис"]="Lumis",
	["Медная кузница"]="Copper Forge",["Луч"]="Ray",["Штрих"]="Stroke",["Кварц"]="Quartz",["Виток"]="Coil",
	["Фотон"]="Photon",["Неон"]="Neon",["Солитон"]="Soliton",["Призмар"]="Prismar",
	["Лазерная шина"]="Laser Bus",["Бит"]="Bit",["Скол"]="Shard",["Канал"]="Channel",["Модуль"]="Module",
	["Вектор"]="Vector",["Спектр"]="Spectrum",["Гобелен"]="Tapestry",["Калейдоскоп"]="Kaleidoscope",
	["Блик"]="Glint",["Ток"]="Current",["Ритм"]="Rhythm",["Дифракс"]="Diffrax",["Хрусталь"]="Crystal",
	["Курсор"]="Cursor",["Циклон"]="Cyclone",["Фрактал"]="Fractal",
	["Импульс"]="Pulse",["Отлив"]="Ebb",["Каскад"]="Cascade",["Прелом"]="Refraction",["Сдвиг"]="Shift",
	["Квенсар"]="Quensar",["Мистраль"]="Mistral",["Сунар"]="Sunar",["Клодис"]="Clodis",["Миджар"]="Midjar",
	["Джиплекс"]="G-Plex",["Сорайз"]="Sorise",["Джеминар"]="Geminar",["Дипсинк"]="DeepSync",["Грокот"]="Grokot",
	["Базовый"]="Basic",["Золотой"]="Gold",["Алмазный"]="Diamond",["Изумрудный"]="Emerald",["Радужный"]="Rainbow",
	["Обычный"]="Common",["Необычный"]="Uncommon",["Редкий"]="Rare",["Эпический"]="Epic",
	["Легендарный"]="Legendary",["Мифический"]="Mythic",["Секретный"]="Secret",
	["Картошка"]="Potato PC",["ПЫХ 01"]="PUFF 01",["Затычка"]="Starter GPU",
	["Долина компьютеров"]="Computer Valley",["Водяное охлаждение"]="Water Cooling",["Системная ошибка"]="System Error",
	["Модель не найдена"]="AI not found",["Уже в запасе"]="Already stored",["В запасе"]="Stored",
	["Сад полон. Купи место или убери модель"]="Garden full! Add a slot or store an AI",
	["Мало свободного места. Нажми «Лучшие»"]="Not enough room. Try Best",
	["Неверная позиция"]="Invalid position",["Выбери свободный участок травы"]="Pick an empty spot",
	["Цена изменилась"]="Price changed",["Сад полностью расширен"]="All slots unlocked",
	["Лучшие модели в саду"]="Best AIs placed",["Сначала брось карту"]="Throw a GPU first",
}
return function(s)
	if not s or names[s] then return names[s] end
	local amount=s:match("^Не хватает (%d+)")
	if amount then return "You need $"..amount.." more" end
	local slots=s:match("^Теперь в саду (%d+)")
	if slots then return "Garden upgraded to "..slots.." slots!" end
	local name,rate=s:match("^(.-)  %+(.*) %$/с$")
	if name then return (names[name] or name).."   +$"..rate.."/s" end
	return s
end
