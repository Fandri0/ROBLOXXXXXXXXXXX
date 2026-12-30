-- Contour drawings based on the gameplay supplied by the player.
local draw=require(script.Parent.Signet)
local D="0B0E29"
local art={
[1]={
{D,2,49,54,6,59,5,96,21,99,25,98,38,95,42,98,46,98,53,44,97,39,98,24,91,15,98,5,95,7,85,2,81,1,65},
{"2442A8",6,58,12,54,86,28,94,30,92,42,94,50,41,93,10,79,6,78},
{"256FD3",9,70,47,81,91,45,90,48,41,89,9,76},
{"FBAE34",10,61,41,72,91,32,91,45,41,85,10,71},
{"FFF7A6",11,62,42,75,88,38,87,43,41,82,11,69},
{"FFFFFF",17,64,41,74,53,66,41,79},
{"4B9BFD",5,54,57,10,94,25,94,30,41,74,6,60},
{"2480F9",6,54,58,14,92,26,40,70},
{"3061D4",6,53,42,68,94,26,94,31,42,74,6,60},
{"7ACFFF",6,53,57,10,94,25,58,15,14,53,39,66},
{"558DFA",18,51,41,33,72,45,50,62},
{"1967DF",35,36,65,48,62,51,32,39},
{"216EE1",29,41,52,50,48,53,26,44},
{"225DD4",16,68,27,73,26,85,13,91},
{"6BBDFF",18,69,25,72,15,88},
{"FFFFFF",40,70,55,58,42,71,51,73,42,73,36,79,39,72,27,66},
},
[2]={
{D,4,22,16,20,19,10,25,4,34,2,44,4,50,9,56,4,66,2,76,4,82,11,85,20,96,24,94,48,89,51,86,77,53,99,47,99,13,77,10,51,6,48},
{"B90038",15,40,50,45,86,39,82,74,50,94,17,73},
{"FD2362",17,43,50,50,50,94,18,73},
{"ED0A48",10,26,50,30,92,26,90,45,50,61,11,45},
{"FF4A82",10,26,49,40,50,60,11,44},
{"FFC22C",26,47,39,52,39,87,27,79},
{"F5951C",61,51,75,46,73,80,61,87},
{"FFAC1E",21,23,22,15,26,9,34,7,40,9,50,17,61,8,70,7,77,11,81,20,79,30,69,35,32,35},
{"FFDE40",21,20,27,10,37,9,48,18,54,18,66,9,74,11,81,20,64,20,51,26,38,20},
{"FF8420",31,25,48,24,47,40,34,60,34,49,24,55,26,38,17,33},
{"EF5310",52,24,71,24,82,32,72,37,76,55,66,50,65,59,53,40},
{"FFBF19",15,33,30,22,48,22,44,30,32,37},
{"FFB218",52,21,72,22,84,33,68,38,55,30},
{"FFCE21",42,19,50,16,57,19,58,28,51,34,43,30},
{"FFF7B3",26,15,32,9,39,12,33,12},
{"FFFFFF",13,37,24,39,14,40},{"FFFFFF",50,75,53,91,59,91,51,95,47,91,49,90},
},
[6]={
{D,1,45,8,38,15,35,17,30,34,22,60,7,98,22,98,53,44,94,2,77},
{"037542",6,50,42,62,93,31,93,52,43,89,6,74},
{"0EB454",7,48,44,63,45,86,7,73},
{"69DC72",6,46,59,13,94,26,44,65},
{"26B453",13,46,58,18,85,27,43,60},
{"028548",19,46,30,40,42,44,52,55,43,58},
{"FF8C1C",18,38,40,24,78,37,78,63,56,81,55,55},
{"FFBC37",18,38,39,25,78,37,56,54},
{"FFE75E",20,38,55,49,74,38,58,53},
{"FFFFFF",47,51,56,51,64,47,59,55,58,68,55,55},
},
}
local white="FFFFFF"
local function poly(t,color,...)
	table.insert(t,{color,...})
end
local function oval(t,c,x,y,w,h)
	local p={c}
	for i=0,47 do
		local a=i*math.pi/24
		table.insert(p,x+w*math.cos(a))
		table.insert(p,y+h*math.sin(a))
	end
	table.insert(t,p)
end
local function rect(t,c,x,y,w,h,r)
	local p={c}
	for i,center in {{x+w-r,y+r},{x+w-r,y+h-r},{x+r,y+h-r},{x+r,y+r}} do
		for j=0,8 do
			local a=(i-2+j/8)*math.pi/2
			table.insert(p,center[1]+r*math.cos(a))
			table.insert(p,center[2]+r*math.sin(a))
		end
	end
	table.insert(t,p)
end
local function star(t,c,x,y,r)
	local p={c}
	for j=0,9 do
		local a=(j/5-.5)*math.pi
		local len=j%2==0 and r or r*.48
		table.insert(p,x+len*math.cos(a))
		table.insert(p,y+len*math.sin(a))
	end
	table.insert(t,p)
end
-- Network platform
local pad={}
art[3]=pad
poly(pad,D,2,58,50,35,98,58,98,76,50,99,2,76)
poly(pad,"3056BA",7,63,50,81,93,63,93,73,50,93,7,73)
poly(pad,"51B1FF",7,63,50,81,50,93,7,73)
poly(pad,"8FFFF4",7,60,50,41,93,60,50,80)
poly(pad,"168BBC",18,60,50,46,82,60,50,74)
for i=34,66,16 do
	rect(pad,D,i-4,3,8,63,3)
	rect(pad,D,18,i-4-15,64,8,3)
end
rect(pad,D,23,8,54,53,8)
rect(pad,"1BBB87",28,13,44,43,4)
rect(pad,"94FF6A",28,13,44,35,4)
rect(pad,D,35,20,30,29,4)
poly(pad,"65FFF5",50,22,54,30,63,34,54,38,50,47,46,38,37,34,46,30)
-- AI assistant
local bot={}
art[4]=bot
rect(bot,D,46,11,8,23,3)
oval(bot,D,50,12,11,11)
oval(bot,"FF557F",50,12,6,6)
rect(bot,D,2,42,96,34,11)
rect(bot,"AA75FD",6,47,88,24,7)
rect(bot,D,10,22,80,69,21)
rect(bot,"77ACF3",15,27,70,59,16)
rect(bot,"F5FBFF",15,27,70,52,16)
rect(bot,D,21,37,58,36,14)
for _,x in {37,63} do
	rect(bot,"28ECFF",x-5,45,10,19,5)
	oval(bot,white,x,49,3,3)
end
rect(bot,"3B61B6",43,77,14,4,2)
-- Dual-fan GPU with PCI contacts. Tilt the whole silhouette, including the bracket.
local gpu={}
art[5]=gpu
rect(gpu,D,15,65,62,13,2)
rect(gpu,"FFBE27",19,67,54,7,1)
for x=23,70,6 do rect(gpu,"B56A24",x,69,2,5,0) end
rect(gpu,D,5,17,8,64,2)
rect(gpu,D,1,17,15,8,2)
rect(gpu,D,8,22,89,49,6)
rect(gpu,"5F85EC",13,27,79,39,3)
poly(gpu,"95FAFF",13,27,90,27,80,34,25,34,13,49)
poly(gpu,"5241AB",15,66,91,43,91,66)
for _,x in {33,73} do
	oval(gpu,D,x,46,19,19)
	oval(gpu,"2462C5",x,46,15,15)
	for i=0,5 do
		local a=i*math.pi/3
		local function blade(u,v) return x+u*math.cos(a)-v*math.sin(a),46+v*math.cos(a)+u*math.sin(a) end
		local p={ "67F9FF" }
		for _,pt in {{3,-2},{12,-7},{15,-2},{9,-2},{4,2}} do
			local px,py=blade(pt[1],pt[2])
			table.insert(p,px) table.insert(p,py)
		end
		table.insert(gpu,p)
	end
	oval(gpu,D,x,46,7,7)
	oval(gpu,white,x,46,3.8,3.8)
end
for _,p in gpu do
	for j=2,#p,2 do
		local x,y=p[j]-50,p[j+1]-49
		p[j],p[j+1]=51+.88*x+.33*y,49-.33*x+.88*y
	end
end
-- PC with upgrade arrow
local pc={}
art[8]=pc
rect(pc,D,36,69,28,20,2)
rect(pc,D,21,84,58,10,4)
rect(pc,D,2,10,96,68,8)
rect(pc,"6386DC",7,15,86,58,4)
rect(pc,D,8,15,84,51,3)
rect(pc,"207ED5",12,19,76,42,2)
poly(pc,"55D8FF",12,19,52,19,20,61,12,61)
rect(pc,"85FFE0",44,68,12,3,1)
poly(pc,D,23,44,50,18,77,44,62,44,62,61,38,61,38,44)
poly(pc,"9AFF36",34,39,50,23,66,39,57,39,57,56,43,56,43,39)
poly(pc,"E4FF93",34,39,50,23,50,56,43,56,43,39)
-- Flexed arm, closed fist, thumb and elbow
art[9]={
{D,3,75,11,29,20,10,30,5,53,7,65,23,60,36,46,41,37,35,34,52,{44,42,57,40,66,45},false,{84,33,101,49,98,69},false,{95,88,72,96,52,92},false,30,96,10,89},
{"F07924",9,74,17,31,24,15,31,11,50,13,59,24,55,32,47,35,34,27,27,65,{37,52,51,44,67,52},false,{79,40,95,51,92,68},false,{89,82,71,90,52,86},false,31,90,14,84},
{"FFB334",11,70,18,31,24,15,32,11,50,13,58,24,54,30,46,33,34,26,25,71,{42,52,57,39,73,59},false,69,54,{87,37,104,75,68,78},false,48,76,30,83,14,79},
{"FFDE77",17,58,21,31,28,16,45,15,29,21,23,36},
{"FFEB88",39,63,{46,52,59,49,65,56},false,54,56},
{"B74D1B",33,27,40,19,52,22,42,23,47,33},
{"C2521E",46,74,{57,77,68,73,74,63},false,{71,76,57,81,46,74},false},
}
local cup={}
art[10]=cup
rect(cup,D,3,16,94,44,15)
rect(cup,"FFAE21",8,21,84,34,11)
rect(cup,D,14,27,72,22,6)
rect(cup,D,40,55,20,29,2)
rect(cup,"FFBD28",45,58,10,24,1)
rect(cup,D,21,76,58,20,4)
rect(cup,"6541AC",26,81,48,10,2)
rect(cup,"FFDB44",36,82,28,8,1)
poly(cup,D,17,6,83,6,78,44,{74,78,26,78,22,44},false)
poly(cup,"FF9829",23,11,77,11,73,43,{70,70,30,70,27,43},false)
poly(cup,"FFDA32",23,11,69,11,65,43,{64,61,31,64,27,43},false)
rect(cup,"FFF7AD",23,11,54,7,2)
star(cup,D,50,36,19)
star(cup,"FCFF94",50,36,11)
-- The club mascot. Keep a wide smile and solid shapes even on a phone.
local line="342D49"
local champ={}
art[20]=champ
for _,x in {2,59} do
	rect(champ,line,x,16,39,39,15)
	rect(champ,"FFB331",x+3.5,19.5,32,32,12)
	rect(champ,line,x+9,25,21,21,8)
	rect(champ,"FFF1BE",x+12,28,15,15,5)
end
rect(champ,line,39,55,22,27,6)
rect(champ,"F99A29",43,58,14,24,3)
rect(champ,"FFE052",44,68,6,9,2)
rect(champ,line,22,74,56,22,7)
rect(champ,"7362D9",25.5,77.5,49,15,4)
rect(champ,"B8A0FF",26,78,48,5,2)
rect(champ,line,39,78,22,14,4)
rect(champ,"FFD44B",41.5,80.5,17,9,2)
poly(champ,line,15,10,85,10,81,39,{78,77,22,77,19,39},false)
poly(champ,"FF9D29",19,12,81,12,77,39,{74,72,26,72,23,39},false)
poly(champ,"FFD842",19,12,76,12,72,38,{69,66,26,68,23,39},false)
rect(champ,line,11,4,78,17,8)
rect(champ,"FFBD33",14.5,7.5,71,10,5)
rect(champ,"FFF38B",15,7.5,65,6,3)
rect(champ,white,20,8,17,4,2)
oval(champ,"FFF89B",27,27,2,4)
for _,x in {37,63} do
	oval(champ,line,x,35,4,5.5)
	oval(champ,white,x-1,33,1.35,1.55)
	oval(champ,"FF8F68",x==37 and 31 or 69,43,5,3)
end
poly(champ,line,42,40,{42,38,58,38,58,40},false,{57,55,43,55,42,40},false)
poly(champ,"FF818A",46,46,{47,43,53,43,54,46},false,{52,50,48,50,46,46},false)

local sprout={}
art[21]=sprout
poly(sprout,line,44,55,{13,54,4,40,4,11},false,{27,10,41,15,49,27},false,{55,11,71,3,96,3},false,
	{96,35,84,49,56,51},false,56,70,44,70)
poly(sprout,"71E59B",46,49,{24,49,12,36,10,17},false,{30,17,44,26,46,49},false)
poly(sprout,"27C588",54,44,{55,23,67,11,90,9},false,{88,33,77,43,54,44},false)
poly(sprout,line,15,56,85,56,77,88,{75,99,25,99,23,88},false)
poly(sprout,"FF966A",22,59,78,59,71,86,{69,91,31,91,29,86},false)
rect(sprout,line,10,52,80,20,8)
rect(sprout,"FFBE83",16,58,68,8,4)
local coin={}
art[22]=coin
oval(coin,"CC7223",50,50,47,47)
oval(coin,"FFBE36",50,50,41,41)
oval(coin,"FFE66D",50,45,39,36)
star(coin,"E58C1F",50,48,30)
star(coin,"FFFAAF",50,46,21)
-- Sprout Bun
local pet={}
art[11]=pet
for _,x in {31,69} do
	oval(pet,D,x,28,13,26)
	oval(pet,"84FBD4",x,28,8,21)
	oval(pet,"FF83AE",x,28,4,15)
end
rect(pet,D,9,33,82,61,20)
rect(pet,"26CBAA",14,38,72,51,15)
rect(pet,"88FFE0",14,38,72,42,15)
oval(pet,"FFF5CF",50,75,21,11)
for _,x in {32,68} do
	oval(pet,D,x,60,6,8)
	oval(pet,white,x-1,57,2.6,2.6)
	oval(pet,"FF80A0",x==32 and 24 or 76,71,6,3)
end
poly(pet,D,43,68,57,68,50,76)
local gem={}
art[12]=gem
poly(gem,D,50,2,98,50,50,98,2,50)
poly(gem,"FFDA43",50,10,90,50,50,90,10,50)
poly(gem,"5536AE",50,20,80,50,50,80,20,50)
star(gem,white,50,49,22)
-- Club rewards and activities
local chest={}
art[13]=chest
rect(chest,D,5,19,90,73,11)
rect(chest,"A83823",11,25,78,61,5)
rect(chest,"FF7641",11,25,78,23,5)
rect(chest,"FFCB34",11,25,78,7,3)
rect(chest,D,5,46,90,11,3)
for _,x in {15,73} do
	rect(chest,"FFAB18",x,25,12,61,3)
	rect(chest,"FFEC75",x,25,7,24,2)
	oval(chest,D,x+6,72,3,3)
end
rect(chest,"FFBF18",10,50,80,5,2)
rect(chest,"FFBB24",11,80,78,6,2)
rect(chest,D,34,39,32,31,6)
rect(chest,"FFDF41",39,44,22,21,3)
oval(chest,D,50,52,4,4)
rect(chest,D,48,52,4,9,1)
star(chest,"FFFBA7",77,19,15)
star(chest,white,32,14,10)
local aim={}
art[14]=aim
for i,c in {D,"FF355A",white,"F52B43",white} do oval(aim,c,44,55,43-(i-1)*9,43-(i-1)*9) end
poly(aim,D,39,54,70,23,72,10,89,1,89,12,99,12,88,30,77,31,46,61)
poly(aim,"FFDB41",44,54,76,22,77,13,84,9,84,17,92,17,86,25,77,26)
local wing={}
art[15]=wing
poly(wing,D,3,36,97,4,71,97,43,69,25,85,25,53)
poly(wing,"85EFFF",15,37,88,12,32,50)
poly(wing,"3687FC",32,54,78,24,41,62,32,73)
poly(wing,"E5FFFF",45,62,88,14,68,85)
local medal={}
art[16]=medal
poly(medal,D,22,51,78,51,90,99,65,91,53,99,49,74,41,99,29,90,10,97)
poly(medal,"FF3263",27,58,47,61,37,90,30,83,18,89)
poly(medal,"D91B57",54,58,74,58,83,90,64,83,57,91)
oval(medal,D,50,38,37,37)
oval(medal,"FFAD1F",50,38,32,32)
oval(medal,"FFF56B",50,35,30,29)
oval(medal,"F68A1A",50,37,24,24)
star(medal,"FFFDD0",50,36,22)
local heart={}
art[17]=heart
poly(heart,D,50,95,7,52,{ -10,20,22,-6,50,19},false,{78,-6,110,20,93,52},false)
poly(heart,"F93065",50,86,13,48,{0,22,24,4,50,28},false,{76,4,100,22,87,48},false)
oval(heart,"FFB7BC",27,31,8,9)
local sun={}
art[18]=sun
star(sun,D,50,53,51)
star(sun,"FFBD16",50,53,41)
star(sun,"FFFF93",50,51,27)
local chip={}
art[19]=chip
for j=22,78,14 do
	rect(chip,D,j-4,3,8,94,3)
	rect(chip,D,3,j-4,94,8,3)
end
rect(chip,D,11,11,78,78,8)
rect(chip,"58EDD9",16,16,68,68,5)
rect(chip,D,24,24,52,52,5)
poly(chip,"FFDC3F",51,28,67,28,55,46,69,46,41,73,47,54,32,54)
local gear={}; art[7]=gear
for _,spec in {{D,49,41},{"4686BA",44,36},{"7ABBE0",41,34},{"9BDBEF",39,32},{D,22,22},{"457FA1",18,18},{"80BDDF",15,15}} do
	local path={spec[1]}
	for i=0,59 do
		local a=i*math.pi/30
		local r=i%6<3 and spec[2] or spec[3]
		table.insert(path,50+r*math.cos(a)) table.insert(path,50+r*math.sin(a))
	end
	table.insert(gear,path)
end
return function(parent,id,x,y,w,h)
	return draw(parent,art[id],x,y,w,h)
end
