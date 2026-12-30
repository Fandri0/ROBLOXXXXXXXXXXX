-- Local to the throw. Limit the view of later districts and blend the
-- horizon across boundaries instead of cutting on each HUD change.
local Lighting=game:GetService("Lighting")
local Run=game:GetService("RunService")
local protocol=require(script.Parent.Protocol)
local colors={
	"A0D6F8","83D7EA","ABACEF","FFC592","EDA28F","A1CEF9","FFDC9D",
	"BC9FEA","EC926B","6684BF","36357B","3C558C","F5B794","352666",
	"95AAEF","55BFD6","A2D8F7","B5E4D7","8BCBF8","C4B4FC",
}
local haze={}
for i,hex in colors do haze[i]=Color3.fromHex(hex) end
local cover={[10]=.52,[11]=1,[12]=.94,[14]=1,[16]=.35}
local current

local function sample(stages,d)
	local i=protocol.stageAt(stages,d)
	local start=stages[i][1]
	local nextStage=stages[i+1]
	local a,b,t=i,i,0
	if i>1 and d<start+40 then
		a,t=i-1,.5+(d-start)/80
	elseif nextStage and d>nextStage[1]-40 then
		b,t=i+1,.5+(d-nextStage[1])/80
	end
	t=t*t*(3-2*t)
	local strength=cover[a] or 0
	return haze[a]:Lerp(haze[b],t),strength+((cover[b] or 0)-strength)*t
end

local function begin(owner,stages)
	if not Run:IsClient() or owner.Parent~=workspace then return function() end end
	if current then current() end
	local atmosphere=Lighting:FindFirstChildOfClass("Atmosphere")
	local color,near,far=Lighting.FogColor,Lighting.FogStart,Lighting.FogEnd
	-- A distant backcloth keeps the daylight sky out of the stellar zones.
	-- It stays beyond the visible geometry, independent of streaming.
	local sky=Instance.new("Part")
	sky.Name="Horizon"
	sky.Size=Vector3.new(2048,2048,1)
	sky.Anchored,sky.CanCollide,sky.CanTouch,sky.CanQuery=true,false,false,false
	sky.CastShadow,sky.Transparency=false,1
	sky.Parent=owner
	local function close()
		if current~=close then return end
		current=nil
		Lighting.FogColor,Lighting.FogStart,Lighting.FogEnd=color,near,far
		if atmosphere then atmosphere.Parent=Lighting end
		sky:Destroy()
	end
	current=close
	owner.Destroying:Once(close)
	if atmosphere then atmosphere.Parent=nil end
	Lighting.FogStart,Lighting.FogEnd=101,395
	return function(d)
		if current~=close then return end
		local tint,opacity=sample(stages,d)
		Lighting.FogColor=tint
		sky.Transparency=1-opacity
		if opacity>0 then sky.Position=Vector3.new(0,0,-d-416) end
	end
end

return begin
