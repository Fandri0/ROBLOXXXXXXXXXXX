-- Use Garden Drift in fresh places. Set SoundService.MusicId to override it,
-- or set the attribute to an empty string to disable music.
local DEFAULT_MUSIC_ID="101403974541043"
local Players=game:GetService("Players")
local SoundService=game:GetService("SoundService")
local TweenService=game:GetService("TweenService")
local NORMAL,QUIET=.12,.055

local hud=Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HUD")
local button=hud:WaitForChild("Inspect"):WaitForChild("Music")
local reveal=hud:WaitForChild("Discover")
local muted=false
local output,player

local function mix(seconds)
	if not player or not player.IsReady then return end
	local volume=if muted then 0 elseif reveal.Visible then QUIET else NORMAL
	TweenService:Create(player,TweenInfo.new(seconds,Enum.EasingStyle.Sine),{Volume=volume}):Play()
end
button.Activated:Connect(function()
	muted=not muted
	button.Caption.Text=if muted then "Music Off" else "Music On"
	mix(.2)
end)
reveal:GetPropertyChangedSignal("Visible"):Connect(function()
	mix(if reveal.Visible then .35 else .85)
end)

local function clear()
	button:SetAttribute("Available",false)
	if output then output:Destroy() end
	output,player=nil,nil
end
local function loadMusic()
	clear()
	local id=tostring(SoundService:GetAttribute("MusicId") or DEFAULT_MUSIC_ID)
	id=id:match("^%s*rbxassetid://(%d+)%s*$") or id:match("^%s*(%d+)%s*$")
	if not id or not id:find("[1-9]") then return end

	output=Instance.new("AudioDeviceOutput")
	output.Name="GardenMusic"
	output.Parent=SoundService
	local track=Instance.new("AudioPlayer")
	track.Name="GardenDrift"
	track.Volume=0
	track.Looping=true
	track.Asset="rbxassetid://"..id
	track.Parent=output
	local wire=Instance.new("Wire")
	wire.SourceInstance=track
	wire.TargetInstance=output
	wire.Parent=track
	player=track

	local function ready()
		if track~=player then return end
		button:SetAttribute("Available",track.IsReady)
		if not track.IsReady then return end
		if not track.IsPlaying then
			track.Volume=0
			track:Play()
		end
		mix(1.6)
	end
	track:GetPropertyChangedSignal("IsReady"):Connect(ready)
	ready()
end
SoundService:GetAttributeChangedSignal("MusicId"):Connect(loadMusic)
script.Destroying:Connect(clear)
loadMusic()
