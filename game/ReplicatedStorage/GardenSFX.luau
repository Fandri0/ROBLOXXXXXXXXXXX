-- Garden-Foley.wav has one effect per second, including a silent guard
-- between cuts. Each client loads the same file once for three voices.
local Run=game:GetService("RunService")
local SoundService=game:GetService("SoundService")
local Foley={}
local voices={}
local enabled=true
local random=Random.new()

-- Start in seconds, gain, voice, minimum interval. Keep repeated actions
-- below the weight of an impact or a new find.
local cues={
	Menu={0,.095,"UI",.32},
	Equip={1,.17,"Action",.27},
	Place={2,.22,"Action",.27},
	Store={3,.15,"Action",.27},
	Purchase={4,.22,"Reward",.34},
	Income={5,.24,"Reward",.4},
	Pair={6,.23,"Reward",.45},
	Throw={7,.28,"Action",.4},
	Perfect={8,.32,"Action",.4},
	Land={9,.29,"Action",.36},
	Heavy={10,.32,"Action",.36},
	Power={11,.13,"Reward",2.5},
	Overclock={12,.21,"Reward",.8},
	OnTarget={13,.16,"Reward",.35},
	Discovery={14,.23,"Reward",.5},
	TargetDiscovery={14,.25,"Reward",.5},
	Rare={15,.25,"Reward",.6},
	Duplicate={16,.085,"Reward",.45},
}

if Run:IsClient() and Run:IsRunning() then
	local output=Instance.new("AudioDeviceOutput")
	output.Name="GardenSFX"
	output.Parent=SoundService
	for _,name in {"UI","Action","Reward"} do
		local player=Instance.new("AudioPlayer")
		player.Name=name
		player.Asset="rbxassetid://72645109507529"
		player.Volume=0
		player.Parent=output
		local wire=Instance.new("Wire")
		wire.SourceInstance,wire.TargetInstance=player,output
		wire.Parent=player
		voices[name]=player
	end
	script.Destroying:Connect(function() output:Destroy() end)
end

local last={}
function Foley.play(name)
	local cue=cues[name]
	local player=voices[cue[3]]
	-- Never defer a cue until a slow download completes after its event.
	if not enabled or not player or not player.IsReady then return end
	local now=time()
	if last[name] and now-last[name]<cue[4] then return end
	if name=="Power" and last.Overclock and now-last.Overclock<2.5 then return end
	if player.IsPlaying then
		if name=="Menu" or name=="Power" then return end
		player:Stop()
	end
	last[name]=now
	local start=cue[1]
	player.PlaybackRegion=NumberRange.new(start,start+.96)
	player.TimePosition=start
	player.Volume=cue[2]
	player.PlaybackSpeed=if name=="TargetDiscovery" then 1.09 else random:NextNumber(.975,1.025)
	player:Play()
end

function Foley.enabled()
	return enabled
end

function Foley.toggle()
	enabled=not enabled
	if enabled then
		Foley.play("Menu")
	else
		for _,player in voices do player:Stop() end
	end
	return enabled
end

return table.freeze(Foley)
