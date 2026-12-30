-- Shop illustrations are authored in a 100 × 100 square. Signet samples these
-- contours at the final GUI resolution, so resizing a panel needs no new assets.
local draw=require(script.Parent.Signet)
local interface=require(script.Parent.InterfaceArt)
local Art={}
local navy,white="101032","FFFFFF"
local icons={}
local function shape(list,color,...)
	table.insert(list,{color,...})
end
local function oval(t,c,x,y,w,h,angle)
	local p={c}
	local a=math.rad(angle or 0)
	for i=0,23 do
		local dx,dy=w*math.cos(i*math.pi/12),h*math.sin(i*math.pi/12)
		table.insert(p,x+dx*math.cos(a)-dy*math.sin(a))
		table.insert(p,y+dy*math.cos(a)+dx*math.sin(a))
	end
	table.insert(t,p)
end
local function shine(t,x,y,r)
	shape(t,white,x,y-r,x+1,y-1,x+r*.84,y,x+1,y+1,x,y+r,x-1,y+1,x-r*.84,y,x-1,y-1)
end
local function stamp(t,parts,x,y,size,angle)
	local a=math.rad(angle or 0)
	local cs,sn=math.cos(a)*size,math.sin(a)*size
	local function point(p,px,py)
		local u,v=px-50,py-50
		table.insert(p,x+cs*u-sn*v)
		table.insert(p,y+sn*u+cs*v)
	end
	for _,part in parts do
		local p={part[1]}
		for j=2,#part,2 do
			local v=part[j]
			if type(v)=="table" then
				local curve={}
				for k=1,6,2 do point(curve,v[k],v[k+1]) end
				table.insert(p,curve)
				table.insert(p,false)
			else
				point(p,v,part[j+1])
			end
		end
		table.insert(t,p)
	end
end

-- A lacquered mystery mark and a perforated gold ticket.
local question={
	{navy,14,34,{13,11,33,1,53,2},false,{80,2,91,19,84,38},false,
		{80,51,68,53,65,66},false,38,66,{31,47,51,41,53,32},false,
		{53,26,43,26,42,38},false,20,41},
	{"C31B51",20,33,{20,15,37,8,50,8},false,{80,7,90,35,64,49},false,
		57,61,43,61,{41,49,60,44,59,32},false,{58,19,39,20,36,33},false,23,36},
	{"FF4165",25,29,{27,10,57,1,72,17},false,{85,32,63,46,53,49},false,
		66,35,{71,19,42,10,34,29},false,29,33},
	{white,23,30,26,22,32,17,28,25,30,30,33,32,27,32},
}
oval(question,navy,51,79,18,18)
oval(question,"CF1740",51,79,12.7,12.7)
oval(question,"FF4764",49,76,10.3,9.3)
oval(question,white,45,73,3,2,-30)
icons.packs=question
local ticket={
	{navy,2,25,8,19,60,19,65,22,70,19,90,19,98,26,98,74,90,81,69,81,65,78,60,81,9,81,2,74},
	{"E97C16",7,28,11,24,59,24,65,29,71,24,88,24,93,29,93,71,88,76,71,76,65,71,59,76,11,76,7,72},
	{"FFC62D",8,28,12,25,59,25,65,30,72,25,88,25,92,29,92,65,87,70,70,70,65,66,59,70,12,70,8,66},
	{"FFE75D",9,28,13,25,58,25,64,31,45,31,10,57},
	{"FF9A1D",16,37,56,37,56,48,16,48},
	{"E47A1B",16,53,48,53,48,58,16,58},
	{"E47A1B",16,61,39,61,39,65,16,65},
}
for y=34,60,11 do shape(ticket,"EA8815",63,y,67,y,67,y+6,63,y+6) end
shape(ticket,"FFEC7D",80,35,83,44,91,48,83,52,80,61,77,52,70,48,77,44)
shine(ticket,15,32,8)
shine(ticket,87,64,6)
icons.passes={}
stamp(icons.passes,ticket,50,50,.96,-14)

-- A softly folded, four-leaf clover. Stamping a single leaflet keeps all four
-- lobes symmetrical. Only the outside silhouette has the heavy keyline.
local clover={}
shape(clover,navy,45,51,60,48,{57,71,75,78,83,87},false,{76,103,50,100,49,78},false)
shape(clover,"237A45",49,54,55,53,{56,74,65,78,76,88},false,{67,96,55,90,52,76},false)
local function leaf(c,a,b,y,s)
	for i=0,3 do
		local x,y1=math.cos(i*math.pi/2),math.sin(i*math.pi/2)
		local function pt(u,v) return 50+x*u-y1*v,46+y1*u+x*v end
		local p={c}
		for _,k in {{0,6},{-a,b},{-a-2,-22},{-a,-30},{-a+7,y+3},{-10,y},{-4,y+1},{0,y+s},{4,y+1},{10,y},{a-7,y+3},{a,-30},{a+2,-22},{a,b}} do
			local px,py=pt(k[1],k[2])
			table.insert(p,px) table.insert(p,py)
		end
		table.insert(clover,p)
	end
end
leaf(navy,22,-13,-45,3)
leaf("248E3F",18,-13,-40,4)
leaf("34C043",15,-15,-36,5)
for i=0,3 do
	local a=math.pi*i/2
	local function pt(u,v) return 50+u*math.cos(a)-v*math.sin(a),46+v*math.cos(a)+u*math.sin(a) end
	local p={"66E94A"}
	for _,v in {{0,-3},{-12,-19},{-14,-27},{-9,-34},{-2,-31},{2,-23}} do
		local x,y=pt(v[1],v[2])
		table.insert(p,x) table.insert(p,y)
	end
	table.insert(clover,p)
	local x,y=pt(0,-9)
	oval(clover,"8BF369",x,y,5.8,5.8)
end
oval(clover,"BBFF80",50,46,5.6,5.6)
shine(clover,34,21,10)
shine(clover,78,62,7)
icons.luck=clover

-- Bars and notes share an isometric projection. A visible fold runs around
-- the banknotes, while the bullion has inset stamps and a chamfered rim.
local function notes(gold)
	local t={
		{navy,2,51,20,36,20,32,41,15,47,15,55,8,94,18,99,48,81,63,79,69,59,85,54,85,47,92,6,81},
		{gold and "DB5E0F" or "04633A",7,52,57,13,90,22,94,46,46,86,10,77},
		{gold and "FF9418" or "139944",7,52,45,63,46,86,10,77},
		{gold and "FFDC45" or "75ED64",7,52,56,13,90,22,45,63},
		{gold and "FFB622" or "26BB50",15,50,56,17,83,23,44,57},
		{gold and "FFCF32" or "1A934A",23,48,56,21,76,25,44,53},
		{"EA7213",55,54,78,36,80,62,56,81},
		{"FF9B1A",55,54,76,38,75,60,59,75},
		{"FFB71E",21,37,43,19,78,36,56,55},
		{"FFDB32",21,37,43,19,78,36,57,45},
		{"FFF785",21,37,57,45,75,37,56,52},
	}
	if gold then
		shape(t,"FFA218",30,34,41,25,66,34,55,42)
		shape(t,"FFDE45",39,34,44,30,57,34,53,37)
		shape(t,"FFBE21",12,59,41,68,42,77,14,71)
	end
	shine(t,56,51,11)
	return t
end
icons.double=notes(true)
icons.cash=notes(false)
icons.small={}
stamp(icons.small,icons.cash,50,51,.76)
for key,positions in {
	medium={{59,33},{67,63},{33,54}},
	large={{34,32},{65,38},{32,60},{62,69}},
	huge={{40,26},{69,33},{27,73},{51,69},{74,62},{32,43}},
} do
	local t={}
	local scale=if key=="huge" then .52 else .63
	for _,v in positions do stamp(t,icons.cash,v[1],v[2],scale) end
	icons[key]=t
end

-- Crown with gold band, three studs and a faceted ruby.
local crown={
	{navy,3,28,30,43,50,12,70,43,97,28,84,86,50,93,16,86},
	{"F47817",10,37,32,50,50,22,68,50,90,37,80,81,50,88,20,81},
	{"FFCD25",10,37,32,50,50,22,68,50,90,37,78,67,50,73,22,67},
	{"FFEA63",10,37,32,50,50,22,50,67,26,63},
	{"FFF493",10,37,32,50,50,22,68,50,90,37,68,55,50,30,32,55},
	{"B23E18",17,62,50,69,83,62,80,70,50,77,20,70},
	{"FFE947",19,68,50,74,81,68,80,75,50,82,20,75},
	{"932042",50,39,65,57,50,75,35,57},
	{"FF2D64",50,44,61,57,50,70,39,57},
	{"FFB3B7",50,44,50,57,39,57},
	{"C31452",50,70,50,57,61,57},
}
for _,p in {{9,29},{50,13},{91,29}} do
	oval(crown,navy,p[1],p[2],9,9)
	oval(crown,"FFB21F",p[1],p[2],5.3,5.3)
	oval(crown,"FFF7A2",p[1]-1,p[2]-1,3.8,3.8)
end
shine(crown,39,54,10)
shine(crown,73,71,7)
icons.vip={}
stamp(icons.vip,crown,50,50,.94,-9)

local shovel={
	{navy,25,7,30,3,70,3,75,7,75,18,70,22,68,32,60,39,60,53,73,54,75,74,70,85,58,95,50,98,42,95,30,85,25,74,27,54,40,53,40,39,32,32,30,22,25,18},
	{"548FCF",32,59,68,59,69,72,65,82,50,93,35,82,31,72},
	{"A6DEEC",32,59,64,59,65,72,61,81,50,89,35,82,31,72},
	{"E2FFFF",34,62,37,75,42,83,50,89,39,83,33,74},
	{"D35116",44,32,56,32,56,61,50,72,44,61},
	{"7ED8E6",44,40,56,40,56,54,44,54},
	{"2E79A5",52,40,56,40,56,54,52,54},
	{"7BD9F7",35,16,65,16,{64,43,36,43,35,16},false},
	{navy,42,17,58,17,{58,33,42,33,42,17},false},
	{"ED751D",30,8,70,8,70,17,30,17},
	{"FFB443",31,8,69,8,69,11,31,11},
}
shine(shovel,37,13,6)
icons.garden={}
stamp(icons.garden,shovel,50,50,.98,-30)

local rainbow={"FF4D85","FF9E23","FFEB3D","62E860","23EAFF","5975FF","C54FFF"}
local gpu={
	{navy,2,18,15,18,16,23,98,23,98,73,87,73,87,81,22,81,22,73,8,73,8,27,2,27},
	{"FFB21D",26,70,83,70,83,77,26,77},
	{"A997FF",9,21,13,21,13,69,9,69},
}
for i,c in rainbow do
	local x=14+(i-1)*11.3
	shape(gpu,c,x,27,x+11.5,27,x+11.5,69,x,69)
end
shape(gpu,"FFFDD8",14,27,92,27,86,30,14,30)
for x=31,83,6 do shape(gpu,"B66720",x,73,x+2,73,x+2,77,x,77) end
for _,x in {34,74} do
	oval(gpu,navy,x,48,18,18)
	oval(gpu,"39498B",x,48,14,14)
	for i=0,5 do
		stamp(gpu,{{"8EF7FF",51,49,60,41,63,45,56,50}},x,48,1,i*60)
	end
	oval(gpu,navy,x,48,6,6)
	oval(gpu,white,x,48,3,3)
end
shine(gpu,56,32,8)
icons.rainbow={}
stamp(icons.rainbow,gpu,50,50,.94,-22)

-- Glass flask. The cork, liquid surface and prism are separate facets.
local function flask(front,side,top)
	local t={
		{navy,26,4,68,4,65,19,76,19,76,31,70,35,70,41,80,46,90,84,50,98,10,84,20,46,30,41,30,35,24,31,24,19,31,19},
		{"AFE4FF",35,30,65,30,65,44,76,50,84,80,50,93,16,80,24,50,35,44},
		{"DCFBFF",50,31,65,31,65,44,76,50,84,80,50,93},
		{"7EBBEE",35,32,65,32,65,39,50,43,35,39},
		{front,23,76,27,57,51,50,73,57,78,76,50,87},
		{side,23,76,27,57,50,65,50,87},
		{top,27,57,51,50,73,57,50,66},
		{"58BAFF",29,23,71,23,71,29,50,35,29,29},
		{"CCF7FF",30,23,70,23,70,27,50,32,30,27},
		{"D96D18",32,9,62,9,59,24,50,27,37,24},
		{"FFB81E",33,9,62,9,59,24,46,26,40,16},
		{"FFE469",32,9,61,9,54,13,35,13},
	}
	shine(t,40,15,7)
	shine(t,45,65,11)
	oval(t,white,30,51,3.1,2.1,-28)
	local out={}
	stamp(out,t,50,50,.94,-12)
	return out
end
icons.potion=flask("16A544","12612D","64DB3A")
icons.mega=flask("703DE6","391D9D","AD80FF")
icons.boosts=icons.mega
icons.money=flask("FFAA13","EF740E","FFDE1F")
icons.training=flask("EF214C","A51034","FF6178")

local function die(mystery)
	local t={
		{navy,5,21,47,3,93,14,97,67,56,97,10,71},
		{mystery and "FFA31B" or "A68DEB",10,24,49,32,55,91,15,68},
		{mystery and "F9780D" or "C897FA",49,32,88,17,92,65,55,91},
		{mystery and "FFDA41" or "EAD1FF",10,24,47,8,88,17,49,34},
		{mystery and "FFF2A0" or "FBEDFF",10,24,49,34,88,17,49,37},
	}
	if mystery then
		stamp(t,question,32,53,.37,-17)
		stamp(t,question,71,49,.36,16)
		for j=6,#t do if t[j][1]==navy then t[j][1]="FFD46F" else t[j][1]=white end end
		shine(t,45,19,11)
	else
		oval(t,"453580",48,21,9,3.8,-7)
		for _,p in {{21,40},{40,45},{32,54},{24,63},{43,72}} do oval(t,"413682",p[1],p[2],4.6,6.6,-32) end
		for i=0,2 do oval(t,"48328D",61+10*i,44+6*i,4.7,6.9,26) end
	end
	shine(t,49,35,7)
	return t
end
icons.server=die(true)
icons.throw1=die(false)
icons.throw5=icons.throw1
icons.throw20=icons.throw1

local function heart(face,shade,light)
	local t={
		{navy,50,94,{42,93,3,59,3,35},false,{3,11,30,-4,50,16},false,{70,-4,97,11,97,35},false,{97,59,58,93,50,94},false},
		{shade,50,88,{42,84,9,54,9,35},false,{9,14,32,1,50,25},false,{68,1,91,14,91,35},false,{91,54,58,84,50,88},false},
		{face,50,80,{15,58,4,36,14,23},false,{23,11,37,11,50,28},false,{70,4,88,16,87,36},false,{86,55,61,73,50,80},false},
		{light,13,43,{1,21,30,-4,50,28},false,{66,5,85,17,87,31},false,{57,23,48,53,13,43},false},
	}
	oval(t,white,23,26,8,4,-42)
	shine(t,72,37,10)
	return t
end
icons.tip10=heart("0EE188","039867","9DFF79")
icons.tip50=heart("FA4189","BD1654","FF97D3")
icons.tip100=heart("FFC21A","F17412","FFF675")
icons.support=icons.tip50

local coin={}
for _,ring in {{navy,49},{"147C37",43},{"74E355",38},{"2DB553",32},{"0C7737",27},{"63DB58",22}} do
	local p={ring[1]}
	for i=0,5 do
		table.insert(p,50+ring[2]*math.sin(i*math.pi/3))
		table.insert(p,50-ring[2]*math.cos(i*math.pi/3))
	end
	table.insert(coin,p)
end
shape(coin,navy,44,40,59,44,55,60,40,56)
shine(coin,30,27,8)
icons.robux=coin

-- The header and repeated gift controls share the existing in-game silhouettes.
local shared={gift=2,auto=4,xp=9}
function Art.icon(parent,key,x,y,size)
	key=string.lower(key)
	local frame
	if shared[key] then
		frame=interface(parent,shared[key],x,y,size,size)
	else
		frame=draw(parent,icons[key] or icons.packs,x,y,size,size)
	end
	frame.Name="Icon_"..key
	return frame
end

-- Rays are gradients on full-size unrotated rectangles, so clipping is exact
-- inside both rounded cards and scrolling ancestors. No render loop or masks.
local function layer(parent,name,corner)
	local f=Instance.new("Frame")
	f.Name=name
	f.Size=UDim2.fromScale(1,1)
	f.BackgroundColor3=Color3.new(1,1,1)
	f.BorderSizePixel=0
	if corner then corner:Clone().Parent=f end
	f.Parent=parent
	return f
end
local function color(hex)
	return if typeof(hex)=="Color3" then hex else Color3.fromHex(hex)
end
local rays=NumberSequence.new({
	NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.456,1),
	NumberSequenceKeypoint.new(.484,.89),NumberSequenceKeypoint.new(.5,.75),
	NumberSequenceKeypoint.new(.516,.89),NumberSequenceKeypoint.new(.544,1),
	NumberSequenceKeypoint.new(1,1),
})
function Art.burst(parent,hex1,hex2)
	local corner=parent:FindFirstChildOfClass("UICorner")
	local base=layer(parent,"Burst",corner)
	local gradient=Instance.new("UIGradient")
	if hex1=="rainbow" then
		local keys={}
		for i,c in rainbow do table.insert(keys,ColorSequenceKeypoint.new((i-1)/(#rainbow-1),color(c))) end
		gradient.Color=ColorSequence.new(keys)
		gradient.Rotation=35
	else
		gradient.Color=ColorSequence.new(color(hex1),color(hex2 or hex1))
		gradient.Rotation=90
	end
	gradient.Parent=base
	for i=0,9 do
		local beam=layer(base,"Ray",corner)
		local fade=Instance.new("UIGradient")
		fade.Rotation=5+i*18
		fade.Transparency=rays
		fade.Parent=beam
	end
	return base
end
return table.freeze(Art)
