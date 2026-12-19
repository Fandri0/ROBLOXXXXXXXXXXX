-- Tag pairs sharing an outward plane and overlapping in both tangent axes.
local root=workspace.NeuroGarden
local bins={}
local hits={}
local counts=0
local function tag(part)
	local owner=part.Parent.Name
	return owner:gsub("_?%d+$","").."."..part.Name
end
for _,p in root:GetDescendants() do
	if not p:IsA("BasePart") or p.Transparency>=1 or p.Shape~=Enum.PartType.Block then continue end
	local x,y,z=p.CFrame.XVector,p.CFrame.YVector,p.CFrame.ZVector
	local function aligned(v) return math.max(math.abs(v.X),math.abs(v.Y),math.abs(v.Z))>.999999 end
	if not (aligned(x) and aligned(y) and aligned(z)) then continue end
	local s=p.Size
	local h=(x:Abs()*s.X+y:Abs()*s.Y+z:Abs()*s.Z)*.5
	local o=p.Position
	for a,axis in {"X","Y","Z"} do
		local i=({"Y","X","X"})[a]
		local j=({"Z","Z","Y"})[a]
		for _,d in {-1,1} do
			local at=o[axis]+h[axis]*d
			local key=axis..d.."/"..math.round(at*100)
			local bin=bins[key] or {}
			bins[key]=bin
			local low,high,bot,top=o[i]-h[i],o[i]+h[i],o[j]-h[j],o[j]+h[j]
			for _,q in bin do
				local dx=math.min(high,q[2])-math.max(low,q[1])
				if dx<.007 then continue end
				local dy=math.min(top,q[4])-math.max(bot,q[3])
				if dy<.007 then continue end
				local n1,n2=tag(p),tag(q[5])
				local k=if n1<n2 then n1.."/"..n2 else n2.."/"..n1
				local r=hits[k] or {0,0,""}
				r[1]+=1 r[2]+=dx*dy r[3]=axis
				hits[k]=r
			end
			table.insert(bin,{low,high,bot,top,p})
		end
	end
	counts+=1
	if counts%350==0 then task.wait() end
end
local list={} for k,v in hits do table.insert(list,{k,v[1],v[2],v[3]}) end
table.sort(list,function(a,b) return a[3]>b[3] end)
local out={}
for j,v in list do table.insert(out,string.format("%s %s %d %.2f",v[1],v[4],v[2],v[3])) end
return table.concat(out,"\n")
