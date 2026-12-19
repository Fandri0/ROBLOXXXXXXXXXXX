-- ModuleScript, server only. Inject NeuroPasses, Economy and Balance once in your Bootstrap.
-- Use only inside your server's serialized profile operations. Never pass a client profile.
return function(Passes, Economy, Balance)
    local api = {}
    local function indexRows(profile)
        local index = {}
        for _, row in ipairs(profile.rows) do
            assert(type(row.uid) == "string" and row.uid ~= "" and not index[row.uid], "duplicate uid")
            row.rate10 = Economy.Rate10(row.id, row.skin)
            index[row.uid] = row
        end
        return index
    end
    -- equippedUids is a dense array in ascending slot order. Keep sparse placement separately.
    function api.BaseRate10(player, profile)
        local limit = Passes.Capacity(player, profile.baseSlots)
        local rows = indexRows(profile)
        local total, seen = 0, {}
        for i, uid in ipairs(profile.equippedUids) do
            assert(rows[uid] and not seen[uid], "unknown or repeated active uid")
            seen[uid] = true
            if i <= limit then total += rows[uid].rate10 end
        end
        return total
    end
    -- elapsed is a whole number of server seconds at the same rate. Close the prior interval on edits.
    function api.Accrue(player, profile, elapsed, ownSeat)
        assert(type(elapsed) == "number" and elapsed >= 0 and elapsed <= 28800 and elapsed%1 == 0)
        local active = api.BaseRate10(player,profile)
        local perks = Passes.Get(player)
        local speed = if ownSeat == true then Balance.computers[profile.pcId].xpPerSecond else 0
        profile.coins10 = Economy.Deposit10(profile.coins10, active * perks.Income * elapsed)
        profile.xp = math.min(Economy.MaxXP, profile.xp + speed * perks.XP * elapsed)
        return active * perks.Income
    end
    -- Remove the period atomically with the credit in persistent storage.
    function api.SettleOffline(player, profile)
        local item = profile.pendingOffline
        if not item then return true end
        local perks = Passes.Get(player)
        if not perks.Ready then return false end
        local award = Economy.Offline10(item.rate10 * perks.Income, item.seconds)
        profile.coins10 = Economy.Deposit10(profile.coins10, award)
        profile.pendingOffline = nil
        return true
    end
    -- Run after insertion or when the manual 'best' action is validated. Returns a new order or nil.
    function api.Arrange(player, profile, manual)
        local perks = Passes.Get(player)
        if not perks.Ready then return nil, "pending" end
        if not manual and not perks.Auto then return nil, "manual" end
        indexRows(profile)
        local order = Passes.Best(player, profile.baseSlots, profile.rows, profile.pinnedUids)
        profile.equippedUids = order
        return order
    end
    return table.freeze(api)
end
