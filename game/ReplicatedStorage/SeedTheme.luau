-- Build the two matching columns of shortcuts and the responsive wallet.
local W=require(script.Parent.ClubWidgets)
local U=UDim2.fromOffset
local shortcuts={
	{"Index","D9ECFF"}, {"Shop","FFE0E7"},
	{"Garden","D6F8E8"}, {"AIs","EAE2FF"}, {"Throw","FFE49B"},
}
return function(ui)
	local left=W.box(ui,"Equipment",10,0,80,264)
	local right=W.box(ui,"Garden",-10,0,80,264)
	local buttons={}
	for i,spec in shortcuts do
		local parent=i<=2 and left or right
		local name=i==5 and "Launch" or "Tab"..i
		buttons[i]=W.launcher(parent,name,0,92*(i<=2 and i-1 or i-3),i,spec[1],spec[2])
	end
	local wallet=W.box(ui,"Wallet",11,-10,216,92,W.paper,20)
	W.edge(wallet,W.white,3)
	W.icon(wallet,9,10,7,33,33)
	W.icon(wallet,22,10,51,33,33)
	local gear=W.box(wallet,"PC",157,5,38,38,"D8E9FC",14,true)
	W.icon(gear,7,4,4,30,30)
	local reach=W.label(wallet,"Reach",51,3,103,42,"",W.ink,26,"left")
	local coins=W.label(wallet,"Coins",51,46,155,42,"",W.ink,27,"left")
	local scale=W.new("UIScale",wallet,{})
	local function fit()
		local zoom=math.max(.01,scale.Scale)
		local x=59+math.min(103,math.ceil(reach.TextBounds.X/zoom))
		gear.Position=U(x,5)
		wallet.Size=U(math.max(142,x+47,61+math.min(155,math.ceil(coins.TextBounds.X/zoom))),92)
	end
	reach:GetPropertyChangedSignal("TextBounds"):Connect(fit)
	coins:GetPropertyChangedSignal("TextBounds"):Connect(fit)
	scale:GetPropertyChangedSignal("Scale"):Connect(fit)
	fit()
	return buttons,left,right,wallet
end
