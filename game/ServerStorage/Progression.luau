-- XP at the entrance of each zone. Entry 21 caps training inside zone 20.
-- See tests/SimulateProgression.luau for the timing assumptions.
return table.freeze({
	xp = table.freeze({
		0, 39, 390, 2400, 8800, 39000, 84000,
		190000, 510000, 1000000, 2000000, 4400000, 9100000, 20000000,
		41000000, 87000000, 170000000, 310000000, 570000000, 1050000000, 1550000000,
	}),
	speed = table.freeze({
		1, 2, 3, 5, 8, 12, 20, 32, 55, 90, 150,
		250, 400, 675, 1100, 1800, 3000, 5000, 8200, 13500, 22500, 37000,
	}),
})
