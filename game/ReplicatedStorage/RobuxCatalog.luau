-- Prices here are for Studio preview only. Live buttons read the player's price
-- from Roblox. Off-sale IDs remain registered for existing owners and receipts.
local preview=game:GetService("RunService"):IsStudio()
	and game:GetService("ReplicatedStorage"):GetAttribute("RobuxPreview")~=false
local home=game.GameId==10790550006

local passes={
	{key="luck",name="2x Luck",detail="2x luck on every throw",price=249,random=true,id=0},
	{key="double",name="2x Money",detail="2x garden income, offline too",price=199,id=0},
	{key="vip",name="VIP",detail="+25% income, gold VIP tag",price=99,id=0},
	{key="xp",name="Strong Arms",detail="2x XP from PC training",price=149,id=0},
	{key="garden",name="Big Garden",detail="+10 garden slots",price=79,id=0},
	{key="rainbow",name="Rainbow GPU",detail="1.5x your best GPU luck (at least 15x)",price=799,random=true,id=0},
	{key="auto",name="Auto Arrange",detail="Keeps pairs and personal perks",price=99,id=0},
}
local products={
	{key="potion",section="Boosts",name="Luck Potion",detail="2x luck for 15 min",price=39,random=true,id=0},
	{key="mega",section="Boosts",name="Mega Luck Potion",detail="5x luck for 15 min",price=99,random=true,id=0},
	{key="server",section="Boosts",name="Server Luck",detail="2x luck for eligible players, 30 min",price=99,random=true,id=0},
	{key="throw1",section="Packs",name="Lucky Throw",detail="Your next throw gets 50x luck",price=19,random=true,id=0},
	{key="throw5",section="Packs",name="5 Lucky Throws",detail="50x luck on 5 throws",price=79,random=true,id=0},
	{key="throw20",section="Packs",name="20 Lucky Throws",detail="50x luck on 20 throws",price=249,random=true,id=0},
	{key="money",section="Boosts",name="Money Boost",detail="2x income for 30 min",price=49,id=0},
	{key="training",section="Boosts",name="Training Boost",detail="2x training XP for 30 min",price=49,id=0},
	{key="small",section="Cash",name="Small",detail="30 min of income",price=29,id=0},
	{key="medium",section="Cash",name="Medium",detail="3 hours of income",price=99,id=0},
	{key="large",section="Cash",name="Large",detail="12 hours of income",price=299,id=0},
	{key="huge",section="Cash",name="Huge",detail="48 hours of income",price=799,id=0},
	{key="tip10",section="Support",name="Green Heart",detail="Optional tip",price=10,id=0},
	{key="tip50",section="Support",name="Pink Heart",detail="Optional tip",price=50,id=0},
	{key="tip100",section="Support",name="Gold Heart",detail="Optional tip",price=100,id=0},
}
local byKey={}
for group,offers in {passes,products} do
	local seen={}
	for i,item in offers do
		item.section=item.section or "Passes"
		assert(not byKey[item.key],"Duplicate catalog key")
		byKey[item.key]=item
		if preview then
			item.id=group*100+i
			item.enabled=true
		elseif not home or item.id<=0 or seen[item.id] then
			item.id=0
			item.enabled=false
		else
			item.enabled=item.enabled==true
		end
		seen[item.id]=true
		table.freeze(item)
	end
	table.freeze(offers)
end
return table.freeze({passes=passes,products=products,byKey=table.freeze(byKey),preview=preview})
