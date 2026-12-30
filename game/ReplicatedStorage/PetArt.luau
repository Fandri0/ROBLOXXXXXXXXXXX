-- Shared by the shop, journal and follower. +Z is the front, with the
-- origin at the body. Details are placed on the flat faces of the solids.
local catalog = require(script.Parent.PetCatalog)
local shapes = require(script.Parent.PetShapes)
local F, A, V, C = CFrame.new, CFrame.Angles, Vector3.new, Color3.fromHex
local sin, cos, pi = math.sin, math.cos, math.pi
local ink, cream, white, gold = "16152E", "FFF1CE", "FFFDFA", "FFC441"
local sides = {-1, 1}
local Art = {}

local function part(parent, name, color, cf, x,y,z, die, glow)
	local p = if die then shapes[die]:Clone() else Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CastShadow = false
	p.Size, p.CFrame, p.Color = V(x,y,z), cf, C(color)
	p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- Keep the dark outer contour and the square reflection legible on a 60px tile.
local function eyes(m, face, spacing, size, iris, tilt)
	for _,s in sides do
		local at = face*F(spacing*s,0,0)*A(0,0,s*(tilt or 0))
		part(m,"Eye",ink,at,size*.8,size,.075,"Chunk")
		part(m,"Iris",iris,at*F(0,-size*.29,.039),size*.52,size*.19,.016,"Trim")
		part(m,"Catchlight",white,at*F(-size*.13,size*.2,.041),size*.29,size*.29,.02,nil,true)
	end
end

local function smile(m, face, w)
	for _,s in sides do
		part(m,"Smile",ink,face*F(s*w*.235,0,0)*A(0,0,s*.47),w*.59,.043,.039,"Trim")
	end
end

local function star(m, at, size, color)
	part(m,"Star",color or cream,at,size*.86,size,.065,"Star",true)
end

local function rig(root, name, cf, motion, side)
	local joint = Instance.new("Model")
	joint.Name, joint.WorldPivot, joint.Parent = name, cf, root.model
	local data = {model=joint, rest=cf, motion=motion}
	table.insert(root.joints,data)
	if side then root.mounts[side] = data end
	return joint
end

local build = {}

-- Long, independently hinged ears and a two-tone seedling.
function build.bun(root)
	local m, mint, green = root.model, "82EAB8", "28AD83"
	part(m,"Body",green,F(0,-.418,-.124),1.02,.918,.961,"Chunk")
	part(m,"Bib",cream,F(0,-.491,.299),.77,.684,.26,"Chunk")
	part(m,"Cotton",white,F(.228,-.483,-.637)*A(0,.3,.28),.469,.464,.465,"Chunk")
	part(m,"Head",mint,F(0,.104,.123),1.476,1.067,1.091,"Chunk")
	eyes(m,F(0,.117,.675),.309,.27,"489887")
	for _,s in sides do
		local base = F(.338*s,.466,-.031)
		local ear = rig(root,"Ear",base,function(t,run)
			return A(-.1*run + .14*sin(3*t+s),0,s*(.08*sin(t*4)+.24*math.max(0,cos(t*2+s))^9))
		end,s)
		local axis = base*A(-.11,0,-s*.303)
		part(ear,"Velvet",mint,axis*F(0,.49,0),.434,1.155,.31,"Bud")
		part(ear,"Lining","FC8C9B",axis*F(0,.557,.14),.254,.807,.102,"Bud")
		part(ear,"Fold","FFBEAD",axis*F(0,.343,.193),.133,.3,.026,"Bud")
		local foot = F(.316*s,-.79,.188)*A(.16,.19*s,0)
		part(m,"Foot",mint,foot,.405,.352,.558,"Chunk")
		part(m,"Pad","FFB7B6",foot*F(0,-.009,.276),.194,.153,.036,"Chunk")
		part(m,"Paw",cream,F(.474*s,-.407,.334)*A(.34,0,-s*.45),.299,.447,.352,"Chunk")
		local leaf = F(0,.613,.353)*A(-.23,0,-s*(s==1 and .71 or 1.16))
		part(m,"Leaf",s==1 and "A9EB35" or "51CA47",leaf*F(0,.225,0),.27,.55,.177,"Leaf")
		part(m,"Vein","E5FF8C",leaf*F(0,.204,.085),.058,.341,.036,"Jewel")
		part(m,"Blush","FF818D",F(s*.387,-.063,.67),.153,.068,.036,"Trim")
		part(m,"Muzzle",cream,F(.103*s,-.061,.688),.24,.185,.12,"Chunk")
	end
	part(m,"Nose","8B3F48",F(0,.015,.755)*A(0,0,pi),.133,.091,.065,"Spike")
	part(m,"Tooth",white,F(0,-.177,.696),.143,.136,.07,"Trim")
end

-- Honeycomb wings, striped thorax and two bent feelers with amber tips.
function build.bee(root)
	local m, honey, dark = root.model, "FFB61E", "4A2938"
	part(m,"Body",dark,F(0,-.076,-.333),1.238,1.069,1.344,"Chunk")
	part(m,"Band",honey,F(0,-.076,-.424),1.259,1.091,.337,"Trim")
	part(m,"Band",honey,F(0,-.092,-.923),.958,.86,.297,"Chunk")
	part(m,"Sting",ink,F(0,-.093,-1.194)*A(-pi/2,0,0),.3,.437,.316,"Spike")
	part(m,"Head","FFD040",F(0,.002,.421),1.476,1.18,1.102,"Chunk")
	eyes(m,F(0,.009,.974),.321,.325,"CB7830")
	smile(m,F(0,-.144,.979),.23)
	for _,s in sides do
		local base = F(.407*s,.227,-.196)
		local wing = rig(root,"Wing",base,function(t,run)
			return A(.12*cos(16*t),0,s*(.33+.14*run)*sin(16*t))
		end,s)
		local axis = base*A(-.51,0,-.944*s)
		part(wing,"Wing","9CDBFF",axis*F(0,.566,0),.601,1.426,.107,"Bud")
		part(wing,"Cell","F3FFFF",axis*F(0,.673,0),.486,1.041,.124,"Bud")
		part(wing,"Hindwing","6ED6F6",base*A(-.82,0,-s*1.584)*F(0,.434,0),.437,1.156,.116,"Bud")
		local stem = F(.273*s,.498,.443)*A(-.33,0,-s*.574)
		part(m,"Antenna",dark,stem*F(0,.195,0),.078,.465,.081)
		part(m,"Pollen",dark,stem*F(0,.446,0),.244,.253,.207,"Hex")
		part(m,"Amber","FFA82F",stem*F(0,.451,.05),.19,.187,.178,"Hex")
		part(m,"Cheek","FF8457",F(s*.385,-.191,.979)*A(0,0,.1*s),.16,.082,.034,"Trim")
		for j=0,1 do
			part(m,"Boot",dark,F(.372*s,-.66,.36-.693*j)*A(0,0,.19*s),.241,.32,.296,"Chunk")
		end
	end
	part(m,"Comb","F59A1E",F(0,.342,.97),.214,.234,.046,"Hex")
	part(m,"Honey","FFEE84",F(0,.356,1),.115,.133,.035,"Hex")
end

-- Forked external gills and a continuous crest along the tail.
function build.axolotl(root)
	local m, pink, coral = root.model, "FFA2B9", "EB376C"
	part(m,"Body",pink,F(0,-.207,-.37),1.075,.811,1.425,"Chunk")
	local tail = rig(root,"Tail",F(0,-.219,-.824),function(t)
		return A(.12*sin(t*2),.53*sin(t*3),0)
	end)
	local axis = F(0,-.239,-.794)*A(.366,0,0)
	part(tail,"Fin",coral,axis*F(0,.14,-.452)*A(0,pi/2,0),1.381,.697,.156,"Leaf")
	part(tail,"Tail",pink,axis*F(0,0,-.429)*A(-pi/2,0,0),.548,1.374,.446,"Spike")
	part(m,"Head","FFD1D7",F(0,.104,.277),1.762,1.041,1.22,"Chunk")
	eyes(m,F(0,.088,.891),.408,.218,"9D6198")
	smile(m,F(0,-.022,.896),.367)
	for _,s in sides do
		local base = F(.688*s,.136,.256)
		local gills = rig(root,"Gills",base,function(t)
			return A(0,s*.17*cos(3*t),.091*sin(4*t+s))
		end)
		for j=-1,1 do
			local stem = base*A(-.08,s*.19,-s*(1.413+j*.775))
			part(gills,"Frond",coral,stem*F(0,.408,0),.278,.922,.209,"Leaf")
			part(gills,"Tip","FF7395",stem*F(0,.622,.018),.191,.341,.207,"Jewel")
			part(gills,"Barb","FF6184",stem*F(-s*.126,.42,0)*A(0,0,s*.62),.135,.338,.15,"Spike")
		end
		for j=0,1 do
			part(m,"Foot","FC7E9F",F(.473*s,-.486,.147-j*.865)*A(0,.375*s,.38*s),.33,.345,.45,"Chunk")
		end
		part(m,"Blush","FF85A0",F(s*.45,-.069,.893),.192,.076,.035,"Trim")
		part(m,"Freckle","FF99AD",F(s*.154,.291,.89),.079,.083,.022,"Jewel")
	end
	part(m,"Freckle","FA809F",F(0,.366,.89),.094,.109,.03,"Jewel")
end

-- Long, swept fins with a pale leading edge and a star on the whip tail.
function build.ray(root)
	local m, blue, cyan, sky = root.model, "167DD4", "47D9F9", "CAF6FF"
	part(m,"Body",sky,F(0,-.17,-.135),1.53,.624,1.874,"Chunk")
	part(m,"Head",blue,F(0,.086,.055),1.72,.846,1.833,"Chunk")
	eyes(m,F(0,.039,.979),.374,.237,"36D1F6")
	smile(m,F(0,-.044,.98),.247)
	local tail = rig(root,"Ribbon",F(0,-.09,-.703),function(t)
		return A(.236*sin(2*t),.36*cos(2*t),0)
	end)
	part(tail,"Ribbon",blue,F(0,.171,-1.401)*A(.36,0,0),.122,.127,1.688,"Trim")
	star(tail,F(0,.462,-2.16)*A(.413,0,0),.44)
	for _,s in sides do
		local base = F(.505*s,.039,-.202)
		local fin = rig(root,"Fin",base,function(t,run)
			return A(.12*cos(3*t),0,s*(.42+.1*run)*sin(3*t))
		end,s)
		local wing = base*A(0,.333*s,.165*s)
		local plane = A(0,0,-s*pi/2)*A(0,pi/2,0)
		part(fin,"Fin",blue,wing*F(.707*s,0,0)*plane,1.562,1.923,.36,"Spike")
		part(fin,"Underside",sky,wing*F(.586*s,-.081,0)*plane,1.384,1.81,.302,"Spike")
		local tip = wing*F(1.263*s,.144,0)*A(0,.125*s,.366*s)
		part(fin,"Tip",cyan,tip*plane,.866,1.14,.239,"Spike")
		for i=0,2 do
			local r = .186-.037*i
			part(fin,"Fleck","CCFFFF",wing*F(s*(.446+.203*i),.18,.098-.077*i)*plane,r,r,.045,"Jewel")
		end
		local prong = F(.554*s,-.254,.926)*A(-.23,-.27*s,0)
		part(m,"Horn",sky,prong,.29,.253,.697,"Chunk")
		part(m,"Gill",cyan,F(.847*s,.06,.36)*A(0,.19*s,-.18*s),.114,.219,.469,"Trim")
	end
	star(m,F(0,.361,.962)*A(-.421,0,0),.259)
	part(m,"Mantle",cyan,F(0,.505,.039)*A(pi/2,0,0),.794,1.316,.064,"Jewel")
end

-- Two brushes in the first form. The inner tails fan out as the fox grows.
local function brush(root, side, index, angle, reach, color, tip)
	local base = F(.241*side,-.453,-.651)
	local tail = rig(root,"Brush",base,function(t)
		return A(.099*sin(t*3+side+index),.16*side*sin(t*2.4+index),.1*sin(t*2.4+index))
	end)
	local axis = base*A(-.53,0,-side*angle)
	part(tail,"Brush",color,axis*F(0,reach*.43,0),.614,reach*1.03,.638,"Bud")
	part(tail,"Tip",tip,axis*F(0,reach*1.102,0)*A(.064,0,side*.146),.537,reach*.51,.571,"Spike")
end

function build.fox(root)
	local m, fur, dusk = root.model, "FF7930", "54283B"
	part(m,"Body","D84A23",F(0,-.311,-.161),1.115,1.015,1.242,"Chunk")
	part(m,"Bib",cream,F(0,-.416,.344)*A(0,0,pi),.883,.88,.519,"Leaf")
	part(m,"Head",fur,F(0,.176,.266),1.603,1.029,1.147,"Chunk")
	eyes(m,F(0,.213,.844),.35,.258,"FFA032",.178)
	for _,s in sides do
		brush(root,s,1,1.03,1.236,fur,cream)
		local ear = F(.477*s,.546,.118)*A(-.078,0,-s*.397)
		part(m,"Ear",dusk,ear*F(0,.289,0),.688,.967,.396,"Spike")
		part(m,"Fur",fur,ear*F(0,.184,.023),.691,.841,.411,"Spike")
		part(m,"Lining","FFAEA1",ear*F(0,.244,.193),.362,.547,.138,"Spike")
		for j=0,1 do
			part(m,"Boot",dusk,F(.346*s,-.756,.241-.749*j),.338,.427,.43,"Trim")
		end
		local whisker = F(.516*s,-.044,.686)*A(0,.292*s,-1.226*s)
		part(m,"Ruff",cream,whisker,.422,1.076,.37,"Spike")
		part(m,"Tuft",cream,whisker*F(.089*s,-.123,-.012)*A(0,0,-s*.363),.255,.849,.29,"Spike")
		part(m,"Brow",cream,F(.362*s,.431,.843)*A(0,0,s*.276),.194,.07,.057,"Trim")
	end
	part(m,"Snout",cream,F(0,-.033,.864),.591,.296,.384,"Chunk")
	part(m,"Nose",ink,F(0,.031,1.064)*A(0,0,pi),.202,.134,.109,"Spike")
end

-- Midnight borders surround two panes of silk on each hinged wing.
function build.moth(root)
	local m, plum, lavender = root.model, "422775", "D6ABF7"
	part(m,"Body",plum,F(0,-.314,-.061)*A(0,0,pi),.708,1.331,.649,"Bud")
	part(m,"Head","E3C5FF",F(0,.314,.154),1.169,.951,.962,"Chunk")
	eyes(m,F(0,.317,.639),.248,.286,"B080FF")
	smile(m,F(0,.206,.641),.187)
	for _,s in sides do
		local base = F(s*.18,0,-.204)
		local pair = rig(root,"Wings",base,function(t,run)
			return A(0,s*(.167+(.467+.12*run)*sin(6*t)),s*.073*cos(6*t))
		end)
		local upper = base*A(0,0,-.901*s)
		part(pair,"Upper",plum,upper*F(0,.956,0),1.134,2.218,.192,"Leaf")
		part(pair,"Silk","AF72F3",upper*F(0,.963,0),.964,1.83,.214,"Leaf")
		part(pair,"EyeSpot","5C39BC",upper*F(0,1.229,0),.654,.79,.238,"Hex")
		star(pair,upper*F(0,1.221,.133),.456,"FFEC99")
		local lower = base*A(0,0,-s*2.124)
		part(pair,"Lower","593195",lower*F(0,.759,0),.915,1.77,.184,"Bud")
		part(pair,"Silk","F08ACF",lower*F(0,.835,0),.724,1.333,.21,"Bud")
		part(pair,"Drop",cream,lower*F(0,1.072,.111),.272,.553,.063,"Jewel",true)
		local feeler = F(.192*s,.695,.201)*A(-.25,0,-s*.583)
		part(m,"Antenna",plum,feeler*F(0,.176,0),.084,.438,.084)
		part(m,"Feather",gold,feeler*F(0,.433,0),.196,.402,.163,"Leaf")
		part(m,"Fluff",cream,F(.235*s,-.197,.173)*A(0,0,s*.319),.514,.435,.514,"Chunk")
		part(m,"Paw",lavender,F(.244*s,-.51,.224),.238,.338,.263,"Chunk")
		part(m,"Lash",ink,F(.364*s,.391,.654)*A(0,0,.52*s),.124,.059,.03,"Trim")
	end
	star(m,F(0,.597,.625),.176)
	part(m,"Pendant",gold,F(0,-.314,.444),.229,.321,.14,"Jewel")
end

-- Split gold horns, a short jaw with two teeth and a pair of notched sails.
function build.drake(root)
	local m, jade, scale, mint = root.model, "139C97", "192950", "7CF0CB"
	part(m,"Body",scale,F(0,-.415,-.16),1.1,1.08,1.09,"Chunk")
	for i=0,2 do
		part(m,"Scute",({"229DA4","38C7B4",mint})[i+1],
			F(0,-.73+.178*i,.377+.031*i)*A(.14,0,0),.66+i*.09,.255,.24,"Bud")
	end
	local tail = rig(root,"Tail",F(0,-.61,-.58),function(t)
		return A(.14*cos(t*2),.24*sin(t*2),.12*sin(t*3))
	end)
	part(tail,"Tail",jade,F(-.42,-.64,-.91)*A(0,.93,0),.39,.38,1.19,"Chunk")
	part(tail,"Taper",scale,F(-1.059,-.473,-1.204)*A(0,-.39,.98),.36,1.02,.37,"Spike")
	part(tail,"Comet",gold,F(-1.396,-.226,-1.351)*A(0,-.39,.81),.39,.61,.29,"Jewel")
	part(tail,"Core",cream,F(-1.45,-.226,-1.22)*A(0,-.39,.81),.17,.315,.063,"Jewel",true)

	part(m,"Head",jade,F(0,.275,.205),1.63,1.15,1.16,"Chunk")
	eyes(m,F(0,.324,.793),.366,.318,"41E7DD",.105)
	part(m,"Chin","24767D",F(0,-.082,.854),.76,.233,.42,"Trim")
	part(m,"Mouth",scale,F(0,-.038,.929),.773,.081,.376,"Trim")
	part(m,"Snout",mint,F(0,.052,.886),.791,.242,.538,"Chunk")
	part(m,"Crown setting",scale,F(0,.618,.769),.296,.391,.113,"Jewel")
	part(m,"Crown gem",gold,F(0,.632,.822),.227,.312,.072,"Jewel")
	part(m,"Crown glint","FFF4BA",F(0,.653,.86),.083,.128,.03,"Jewel",true)
	for _,s in sides do
		part(m,"Nostril",scale,F(s*.19,.088,1.157)*A(0,0,-s*.2),.088,.055,.032,"Trim")
		part(m,"Fang",cream,F(s*.264,-.06,1.104)*A(0,0,pi),.106,.151,.088,"Spike")
		part(m,"Brow","52D8B9",F(.366*s,.525,.798)*A(0,0,s*.22),.303,.086,.093,"Bud")
		part(m,"Frill",scale,F(.862*s,.347,.07)*A(0,s*.38,-s*1.1),.406,.75,.283,"Spike")
		part(m,"Fin","24C5B0",F(.879*s,.359,.175)*A(0,s*.38,-s*1.1),.24,.551,.128,"Spike")

		local horn = F(.506*s,.739,.126)*A(-.39,0,-s*.48)
		part(m,"Horn root",scale,horn,.419,.223,.431,"Trim")
		part(m,"Horn","F59B25",horn*F(0,.181,0),.357,.237,.372,"Trim")
		part(m,"Tine","FFDC61",horn*F(-s*.072,.439,-.038)*A(-.17,0,s*.406),.317,.56,.297,"Spike")

		local arm = F(s*.546,-.438,.267)*A(-.392,0,-s*.454)
		part(m,"Foreleg","14797F",arm,.28,.45,.309,"Chunk")
		part(m,"Paw",jade,arm*F(0,-.139,.088),.313,.239,.278,"Trim")
		local foot = F(s*.434,-.813,.127)*A(.1,s*.12,0)
		part(m,"Foot",jade,foot,.432,.414,.637,"Chunk")
		for _,x in sides do
			part(m,"Claw",gold,foot*F(x*.097,-.077,.343)*A(pi/2,0,0),.157,.217,.151,"Spike")
		end
		local base = F(.419*s,-.202,-.429)
		local wing = rig(root,"Wing",base,function(t)
			return A(0,s*.19*cos(4*t),s*.231*sin(4*t))
		end)
		local sail = base*A(0,s*.219,.143*s)*F(.801*s,.415,0)
		local flip = A(0,s<0 and pi or 0,0)
		part(wing,"Spar",scale,sail*flip,1.709,1.459,.182,"Sail")
		part(wing,"Membrane","22C9C4",sail*F(-.069*s,.044,0)*flip,1.357,1.11,.206,"Sail")
		part(wing,"Vein","92FFE1",sail*F(.084*s,.321,.104)*A(0,0,s*.739),.105,.513,.047,"Jewel")
		part(wing,"Wing spur",gold,sail*F(.16*s,.627,.047)*A(0,0,-.363*s),.246,.464,.214,"Spike")
		part(wing,"Stud","FFEA87",sail*F(.149*s,.604,.14),.116,.153,.064,"Jewel")
	end
end

-- Attach accessories to the same ear, wing or fin so they follow its motion.
local function grow(root,id,stage)
	if stage==1 then return end
	local m, final = root.model, stage==3
	local light = final and "FFF39B" or white
	if id==1 then
		local ear = root.mounts[-1].model
		local flower = F(-.474,.735,.276)*A(.036,-.152,-.116)
		for j=0,4 do
			local at = flower*A(0,0,j*2*pi/5)*F(0,.172,0)
			part(ear,"Petal",final and "FF629B" or "FFEE91",at,.231,.358,.135,"Bud")
		end
		part(ear,"Pollen",gold,flower*F(0,0,.086),.261,.268,.147,"Hex")
		for _,s in sides do
			local stem = F(.315*s,-.135,-.273)
			local leaf = rig(root,"Leaf cape",stem,function(t)
				return A(.13*sin(3*t),0,s*.14*cos(3*t))
			end)
			for i=0,(final and 2 or 0) do
				local at = stem*A(-.616,0,-s*(1.275+i*.557))*F(0,.519,-.101*i)
				part(leaf,"Leaf",i==1 and "15BF85" or "A5E955",at,.505,1.235,.162,"Leaf")
				part(leaf,"Vein",light,at*F(0,-.021,.08),.078,.839,.058,"Jewel")
			end
		end
	elseif id==2 then
		part(m,"Coronet","E78724",F(0,.606,.548),.921,.173,.485,"Trim")
		for i=-1,1 do
			local at = F(.312*i,.747,.548)*A(0,0,-.271*i)
			local h = i==0 and .594 or .426
			part(m,"Royal comb",gold,at,.358,h,.315,"Spike")
			part(m,"Amber",i==0 and "EE613C" or light,at*F(0,-.026,.144),.151,.179,.093,"Hex")
		end
		if final then
			for _,s in sides do
				local wing = root.mounts[s].model
				local base = root.mounts[s].rest*A(-.51,0,-.944*s)
				for k=0,2 do
					local cell = base*F((k%2==1 and .338 or -.043)*s,.731+k*.253,-.11)
					part(wing,"Comb",gold,cell,.492,.564,.113,"Hex")
					part(wing,"Nectar","FFEE98",cell,.378,.428,.14,"Hex")
				end
				part(wing,"Royal wing",gold,base*F(0,.818,.131),.353,.562,.076,"Hex")
				part(wing,"Wax",light,base*F(0,.818,.161),.256,.427,.052,"Hex")
			end
		end
	elseif id==3 then
		for i=-2,2 do
			local at = F(i*.161,.692-.025*math.abs(i),.572)*A(0,0,-i*.137)
			part(m,"Pearl",i==0 and "76F5FF" or light,at,.188,i==0 and .453 or .277,.131,"Jewel")
		end
		for _,s in sides do
			local stem = F(.773*s,.214,-.155)
			local coral = rig(root,"Reef fronds",stem,function(t)
				return A(.1*sin(3*t),0,.1*s*cos(4*t))
			end)
			for i=1,(final and 4 or 2) do
				local at = stem*A(-.23,0,-s*(i*.538-.243))
				part(coral,"Coral",i%2==0 and "A963E4" or "FF66AF",at*F(0,.473,0),.267,1.215,.214,"Leaf")
				part(coral,"Droplet",light,at*F(0,.938,.023),.161,.297,.181,"Jewel")
			end
		end
	elseif id==4 then
		for _,s in sides do
			local fin = root.mounts[s]
			local base = fin.rest*A(0,.333*s,.165*s)
			for k=1,(final and 3 or 1) do
				local plume = base*F(.763*s,0,-.23)*A(0,s*k*.393,.143*s)*A(0,0,-s*pi/2)*A(0,pi/2,0)
				part(fin.model,"Breaker",k==2 and "4088F1" or "70EAFF",plume*F(0,.489,0),.731,1.506,.178,"Leaf")
				part(fin.model,"Foam",light,plume*F(0,.957,0),.306,.649,.201,"Jewel")
			end
			local crest = F(.254*s,.516,.44)*A(-.69,0,-s*.55)
			part(m,"Crest","6BEAFF",crest,.24,.591,.194,"Spike")
		end
	elseif id==5 then
		for _,s in sides do
			brush(root,s,2,.536,1.462,"F2442B","FFD469")
			if final then brush(root,s,3,1.606,1.287,"EF6121",light) end
		end
		for i=-1,1 do
			local mark = F(.137*i,.537,.833)*A(-.168,0,-i*.396)
			part(m,"Flame",light,mark,i==0 and .144 or .095,i==0 and .372 or .202,.067,"Jewel")
		end
	elseif id==6 then
		for _,s in sides do
			local hinge = F(.173*s,-.302,-.239)
			local veil = rig(root,"Silk veil",hinge,function(t)
				return A(0,s*.42*sin(4*t),s*.09*sin(2*t))
			end)
			for i=1,(final and 3 or 1) do
				local axis = hinge*A(-.115,0,-s*(1.944+i*.306))
				local at = axis*F(0,.808,-.115*i)
				part(veil,"Silk",i==2 and "8849CD" or "D299FC",at,.444,1.759-.156*i,.125,"Leaf")
				part(veil,"Moon eye",light,at*F(0,.339-.033*i,0),.207,.462,.153,"Jewel",true)
			end
		end
		for i=-2,2 do
			local a = i*.541
			part(m,"Crescent",light,F(.31*sin(a),1.283-.334*cos(a),.267)*A(0,0,a),.19,.114,.125,"Trim",true)
		end
	elseif id==7 then
		for _,s in sides do
			local plate = F(.313*s,-.494,.48)*A(0,0,s*.393)
			part(m,"Gorget",gold,plate,.583,.174,.198,"Trim")
			for i=1,(final and 3 or 2) do
				local crest = F(.355*s,-.064,-.744)*A(-.234,0,-s*(.147+i*.329))
				part(m,"Spine",i==2 and "24CFBD" or "2456A1",crest*F(0,.858,0),.472,1.711,.262,"Spike")
				part(m,"Inlay",light,crest*F(0,1.335,0),.158,.514,.264,"Jewel")
			end
		end
		part(m,"Setting",gold,F(0,-.574,.55),.406,.487,.168,"Jewel")
		part(m,"Heart stone","72FFF5",F(0,-.573,.599),.294,.345,.194,"Jewel",true)
	end
	if final then
		local base = F(0,({1.82,1.37,1.55,1.13,1.577,1.663,1.739})[id],-.108)
		local crest = rig(root,"Radiant stars",base,function(t)
			return F(0,.063*sin(t*3),0)*A(.11,.84*t,.12)
		end)
		for i=1,6 do
			local angle = i*pi/3
			local at = base*F(.546*cos(angle),.061*sin(angle*2),.546*sin(angle))*A(0,-angle,0)
			part(crest,"Orbit",i%2==0 and catalog[id].tone or gold,at,.138,.212,.133,"Jewel",true)
		end
		star(m,F(0,base.Y+.017,.069),.413)
	end
end

-- Width, height and vertical center in local studs for each form. Include
-- the animated wings, ears and orbit, but don't shrink portraits for long tails.
local framing = {
	{{2,2.83,0.21}, {3.1,2.84,0.21}, {3.12,3.32,0.47}},
	{{3.64,2.4,0.15}, {3.64,2.4,0.15}, {4,2.73,0.33}},
	{{3.38,1.96,0.04}, {3.62,2.28,0.22}, {4,2.75,0.48}},
	{{4.94,2.64,0.2}, {5.06,2.64,0.2}, {5.06,2.64,0.2}},
	{{4.15,2.61,0.1}, {4.18,2.61,0.1}, {4.32,3.15,0.31}},
	{{4.1,3.04,0.01}, {4.05,3.13,-0.09}, {4.05,3.7,0.12}},
	{{4.47,2.81,0.15}, {4.47,2.81,0.15}, {4.47,3.26,0.42}},
}
local scales = {.9,1,1.12}

function Art.portrait(id, stage, aspect)
	local frame = framing[id][stage]
	local scale = scales[stage]
	return math.max(frame[1]/aspect,frame[2])*scale*2.1, frame[3]*scale
end

local species = {build.bun, build.bee, build.axolotl, build.ray, build.fox, build.moth, build.drake}
function Art.build(id,stage)
	local m = Instance.new("Model")
	m.Name, m.WorldPivot = catalog[id].name, CFrame.identity
	local rigData = {model=m, joints={}, mounts={}}
	species[id](rigData)
	stage=stage or 1
	grow(rigData,id,stage)
	m:SetAttribute("PetStage",stage)
	local scale=scales[stage]
	if scale~=1 then
		m:ScaleTo(scale)
		for _,joint in rigData.joints do
			joint.rest=CFrame.new(joint.rest.Position*scale)*joint.rest.Rotation
		end
	end
	local function pose(origin, t, run)
		m:PivotTo(origin)
		for _,joint in rigData.joints do
			joint.model:PivotTo(origin * joint.rest * joint.motion(t, run or 0))
		end
	end
	return m, pose
end

return table.freeze(Art)
