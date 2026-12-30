-- The server owns the roll. These are visual palettes and cues, with no
-- weights, awards, inventory operations or random number calls.
local display=require(script.Parent.DisplayNames)
local compact=require(script.Parent.Protocol).compact
local C=Color3.fromHex
local White=C("FFFFFF")
local looks={
	-- rarity, form, light, secondary, horizon, intensity
	{"Common",    "Pulse",    "45DFFF","5D8AFF","0D326F",1},
	{"Uncommon",  "Bloom",    "57FF9A","BDFF48","09514F",1},
	{"Rare",      "Storm",    "4389FF","54F9FF","15227C",2},
	{"Epic",      "Prism",    "BE72FF","FF63D8","401180",2},
	{"Legendary", "Crown",    "FFC539","FF7525","7C310E",3},
	{"Mythic",    "Phoenix",  "FF2C56","FFB733","741231",3},
	{"Divine",    "Seraph",   "FFE6A5","FFF8F3","87451F",3},
	{"Cosmic",    "Nebula",   "9763FF","41DBFF","261272",3},
	{"Celestial", "Aurora",   "56F2FF","A995FF","13488F",3},
	{"Eternal",   "Clock",    "37FFB5","FFE271","0A564E",3},
	{"Infinite",  "Infinity", "FFF493","91F3FF","3450A2",3},
	{"Secret",    "Eclipse",  "FF3CE7","3CFAFF","520D76",4},
}
local finishes={"FFFFFF","FFD437","36F4FF","22FFA5","FF5FBF"}
local byName={}
for i,v in looks do byName[v[1]]=i end
local Palette={release=1.2,choices=2,count=#looks}
local titles={"LUCK","LUCKY","VERY LUCKY","INCREDIBLE","JACKPOT","SUPER JACKPOT"}
local colors={White,C("67FF94"),C("83EDFF"),C("DC9AFF"),C("FFE573"),White}
local key=ColorSequenceKeypoint.new
local spectrum=ColorSequence.new({
	key(0,C("FF70C4")),key(.23,C("FFDE62")),key(.43,C("89FF8F")),
	key(.62,C("6DE9FF")),key(.8,C("CD9AFF")),key(1,C("FF70C4")),
})

-- Flight HUD, reveal and the static result share the same number and color.
function Palette.luckLabel(label)
	local glow=Instance.new("UIShadow")
	glow.Mode=Enum.ApplyShadowMode.Text
	glow.BlurRadius=UDim.new(0,7)
	glow.Offset=UDim2.fromOffset(0,0)
	glow.Transparency=.14
	glow.Parent=label
	local rainbow=Instance.new("UIGradient")
	rainbow.Color=spectrum
	rainbow.Enabled=false
	rainbow.Parent=label
	local glowRainbow=rainbow:Clone()
	glowRainbow.Parent=glow
	local last
	return function(category,value)
		category=category or 1
		if category~=last then
			last=category
			label.TextColor3=colors[category]
			glow.Color=colors[category]
			glow.Enabled=category>=3
			rainbow.Enabled=category==6
			glowRainbow.Enabled=category==6
		end
		label.Text=if value then "×"..compact(value) else "PREVIEW"
		return titles[category]
	end
end

-- Show the joint probability, retaining significant digits even for a
-- giant rainbow. Compact currency formatting would round those to zero.
function Palette.percent(chance)
	local percent=chance*100
	if percent<=0 then return "0%" end
	local places=math.clamp(2-math.floor(math.log10(percent)),2,10)
	return string.format("%."..places.."f",percent):gsub("0+$",""):gsub("%.$","").."%"
end
function Palette.name(index)
	return looks[index][1]
end
function Palette.make(data,fresh)
	local row=data.row
	local index=byName[display(data.rarity)] or 1
	local look=looks[index]
	local skin=row.skin or 1
	local tint=C(look[3])
	local accent=C(look[4])
	local finish=if skin==1 then tint else C(finishes[skin])
	local odds=data.first and 1 or 1/math.max(1e-12,row.pExact or 1)
	local boost=if row.giant or skin>=3 or odds>=1000 then 3
		elseif data.first or skin==2 or odds>=12 then 2 else 1
	local jackpot=data.category==5
	local superJackpot=data.category==6
	local tier=math.max(look[6],boost,superJackpot and 4 or jackpot and 3 or 1)
	-- A special finish accents the field. The header always identifies the real rarity.
	if skin>1 and skin<5 then accent=finish end
	return {
		rarity=look[1],form=look[2],index=index,tier=tier,level=math.min(3,tier),odds=odds,
		tint=tint,ice=tint:Lerp(White,.59),accent=accent,ink=C(look[5]),
		beam=if jackpot then colors[5] else tint:Lerp(finish,skin==1 and 0 or .68),
		skin=skin,superJackpot=superJackpot,
		scale=row.giant and 1.43 or 1,fresh=fresh or data.first or false,
	}
end
function Palette.spectrum(p,index,count)
	if p.skin==5 or p.superJackpot then return Color3.fromHSV((index/count+.08)%1,.76,1) end
	return if index%5==1 then p.ice elseif index%3==0 then p.accent else p.beam
end
return table.freeze(Palette)
