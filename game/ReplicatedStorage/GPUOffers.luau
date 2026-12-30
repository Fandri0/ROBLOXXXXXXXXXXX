-- Derive display state from one server snapshot. The server alone authorizes purchases.
local Money=require(script.Parent.Money)
return function(p)
	local owned={}
	local best=p.gpus[1]
	for _,id in p.ownedGpuIds do
		owned[id]=true
		local card=p.gpus[id]
		if card.luck and card.luck>best.luck then best=card end
	end

	local offers={}
	local upgrade,free
	for id,card in p.gpus do
		local reward=card.unlock=="all_12_rarities"
		local offer={
			active=id==p.equippedGpu,
			owned=owned[id]==true,
			reward=reward,
			luck=card.luck or best.luck*card.bestStandardMultiplier,
			rareChance=card.rareChance or best.rewardRareChance,
			progress=1,
		}
		if offer.owned then
			if not offer.active then offer.action="EquipGpu" end
		elseif reward then
			offer.progress=math.clamp((p.rarityCount or 0)/12,0,1)
			if offer.progress==1 then offer.action="BuyGpu" end
		elseif card.unlock=="shop" then
			-- A purchase also raises the stored Rainbow GPU's base. The
			-- purchased card equips first; Rainbow still needs a second tap.
			if owned[15] and card.luck>best.luck then
				offer.rainbowLuck=card.luck*p.gpus[15].bestStandardMultiplier
				offer.rainbowRareChance=card.rewardRareChance
			end
			local cost=card.price
			if Money.compare(p.coins,cost)>=0 then
				offer.missing=Money.zero
				offer.action="BuyGpu"
			else
				offer.missing=Money.sub(cost,p.coins)
				-- Only the fill fraction and ETA are ordinary numbers.
				offer.progress=Money.toNumber(p.coins)/Money.toNumber(cost)
				if Money.compare(p.rate,Money.zero)>0 then
					offer.seconds=math.ceil(Money.toNumber(offer.missing)/Money.toNumber(p.rate))
				end
			end
		end
		offers[id]=offer
		-- Prefer a stronger owned/free card, then the least expensive upgrade.
		-- An equal or weaker card may still upgrade the active Rainbow.
		if (offer.rainbowLuck or offer.luck)>p.luck then
			if offer.owned or (reward and offer.action) then
				if not free or offer.luck>offers[free].luck then free=id end
			elseif card.unlock=="shop" and (not upgrade or Money.compare(card.price,p.gpus[upgrade].price)<0) then
				upgrade=id
			end
		end
	end
	return offers,free or upgrade or p.equippedGpu
end
