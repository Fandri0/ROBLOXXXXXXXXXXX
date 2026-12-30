-- Nonnegative decimal amounts in dollars, also the wire / DataStore format.
-- m is an exact 14-digit integer, e the order of magnitude (1 = 10^13 * 10^-13).
-- No metatables: RemoteEvents and JSON preserve both integers verbatim.
local Money = {}
local UNIT = 1e13
local ZERO = table.freeze({m=0,e=0})
Money.zero = ZERO

local function finite(n)
	return type(n)=="number" and n>=0 and n<math.huge
end

function Money.valid(a)
	return type(a)=="table" and finite(a.m) and a.m%1==0 and type(a.e)=="number"
		and a.e%1==0 and math.abs(a.e)<=10000
		and ((a.m==0 and a.e==0) or (a.m>=UNIT and a.m<10*UNIT))
end

local function normalize(m,e)
	if m==0 then return ZERO end
	assert(finite(m),"Invalid amount")
	if m<UNIT or m>=10*UNIT then
		-- Keep the rescaling factor representable even for a subnormal input.
		if m<1e-290 then m*=1e100 e-=100 end
		local shift=math.floor(math.log10(m))-13
		m=if shift<0 then m*10^(-shift) else m/10^shift
		e+=shift
		-- log10 may round up to an integer just below a power of ten.
		if m<UNIT then m*=10 e-=1 end
	end
	m=math.round(m)
	if m>=10*UNIT then m=UNIT e+=1 end
	assert(math.abs(e)<=10000,"Money exponent overflow")
	return table.freeze({m=m,e=e})
end

function Money.from(n)
	return normalize(n,13)
end

function Money.serialize(a)
	assert(Money.valid(a),"Invalid money record")
	return {m=a.m,e=a.e}
end

function Money.deserialize(a)
	return table.freeze(Money.serialize(a))
end

-- Only for dimensionless ratios, fractional carry and measurements.
function Money.toNumber(a)
	return if a.e<13 then a.m/10^(13-a.e) else a.m*10^(a.e-13)
end

function Money.compare(a,b)
	if a.m==0 or b.m==0 or a.e==b.e then
		return math.sign(a.m-b.m)
	end
	return math.sign(a.e-b.e)
end

function Money.max(a,b)
	return if Money.compare(a,b)>=0 then a else b
end

function Money.add(a,b)
	if a.m==0 then return b end
	if b.m==0 then return a end
	if a.e<b.e then a,b=b,a end
	if a.e-b.e>14 then return a end
	return normalize(a.m+b.m/10^(a.e-b.e),a.e)
end

function Money.sub(a,b)
	assert(Money.compare(a,b)>=0,"Insufficient funds")
	if b.m==0 or a.e-b.e>15 then return a end
	-- Keep the low digits during cancellation across a power of ten.
	if a.e-b.e==1 then return normalize(a.m*10-b.m,b.e) end
	return normalize(a.m-b.m/10^(a.e-b.e),a.e)
end

function Money.mul(a,n)
	assert(finite(n),"Invalid multiplier")
	return normalize(a.m*n,a.e)
end

function Money.div(a,n)
	assert(finite(n) and n>0,"Invalid divisor")
	return normalize(a.m/n,a.e)
end

local function integral(a,round)
	if a.e>=13 then return a end
	if a.e< -1 then return ZERO end
	return Money.from(round(a.m/10^(13-a.e)))
end

function Money.floor(a) return integral(a,math.floor) end
function Money.round(a) return integral(a,math.round) end

local suffix={"","K","M","B","T","Qa","Qi","Sx","Sp","Oc","No","Dc"}
function Money.format(a)
	local group=math.max(0,math.floor(a.e/3))
	local e=3*group
	if group>=#suffix then e=a.e end
	local cents=math.round(a.m/10^(11+e-a.e))
	if cents==100000 and group<#suffix then
		group+=1
		e=3*group
		cents=100
	end
	local s=string.format("%.2f",cents/100):gsub("0+$",""):gsub("%.$","")
	return s..(suffix[group+1] or "e"..e)
end
return table.freeze(Money)
