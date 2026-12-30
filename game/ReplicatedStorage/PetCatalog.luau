local Money=if script then require(script.Parent.Money) else require("./Money")
-- Array positions are permanent save IDs. Prices are in whole garden coins.
local catalog = {
	{name="Sprout Bun",    price=Money.from(1.5e6),       bonus=2, tone="4FF5AA"},
	{name="Honey Buzz",    price=Money.from(150e6),      bonus=3, tone="FFD357"},
	{name="Reef Axolotl",  price=Money.from(15e9),      bonus=4, tone="FF85AA"},
	{name="Cloud Ray",     price=Money.from(22e12),     bonus=5, tone="50DEFF"},
	{name="Ember Fox",     price=Money.from(12e15),    bonus=6, tone="FF8557"},
	{name="Moon Moth",     price=Money.from(100e18),  bonus=7, tone="CF94FF"},
	{name="Nova Drake",    price=Money.from(30e21), bonus=8, tone="52F4E9"},
}
for _, pet in ipairs(catalog) do table.freeze(pet) end
return table.freeze(catalog)
