-- Local sound playback, voice budgeting, scheduling and cleanup.
-- Loading is explicit and silent. Only a local UI event or world marker starts a voice.
local SoundService=game:GetService("SoundService")
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Sounds={}
-- The cue sheet is cosmetic and optional. An unavailable sheet leaves the sound player silent.
local definition = game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("MeadowSoundCues",5)
local sheet = {}
if definition and definition:IsA("ModuleScript") then
 local ok, result = pcall(require, definition)
 if ok and type(result) == "table" then
  sheet = result
 else
  warn("Meadow sound cue sheet could not be loaded: "..tostring(result))
 end
end
local function rows(value)
 return type(value) == "table" and value or {}
end
local clips = {}
for key, row in rows(sheet.clips) do
 local valid = type(key) == "string" and type(row) == "table"
 if valid then
  for index = 1, 5 do
   local value = row[index]
   if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then valid = false; break end
  end
 end
 if valid and row[1] > 0 and row[1] % 1 == 0 and row[2] >= 0 and row[3] > 0 and row[4] > 0 and row[5] >= 0 then
  clips[key] = row
 else
  warn("Meadow sound cue has invalid clip data: "..tostring(key))
 end
end
local moves, actions, ui = rows(sheet.moves), rows(sheet.actions), rows(sheet.ui)
local notices, moveAccents = rows(sheet.notices), rows(sheet.moveAccents)
local bank,folder={},nil
local active={}
local sequence=0
local feedback={}
local function enabled()
 local p=Players.LocalPlayer
 return p and p:GetAttribute("VW_sound")~=false
end
local function range(position)
 local camera=workspace.CurrentCamera
 return not position or camera and (camera.CFrame.Position-position).Magnitude<=72
end
local function makeSeed(id)
 local sound=Instance.new("Sound")
 sound.Name="Buffer "..id;sound.Volume=0;sound.Looped=false
 sound.SoundId="rbxassetid://"..id;sound.RollOffMinDistance=8;sound.RollOffMaxDistance=76
 sound.RollOffMode=Enum.RollOffMode.InverseTapered;sound.Parent=folder
 return sound
end
local function endVoice(v)
 if not active[v] then return end
 active[v]=nil
 if v.loaded then v.loaded:Disconnect();v.loaded=nil end
 v.entry.uses-=1
 if v.sound then
  v.sound:Stop();v.sound.Volume=0
  if v.seed and v.sound.Parent then
   v.sound.Parent=folder;v.sound.Name="Buffer "..v.id;v.sound:SetAttribute("MeadowCue",nil);v.sound:SetAttribute("FromSuppliedPack",nil)
   v.sound.TimePosition=0;bank[v.id].busy=false
  else v.sound:Destroy() end
 end
 if v.host then v.host:Destroy() end
end
function Sounds.stop(scope)
 for v in active do if scope==nil or v.scope==scope then endVoice(v) end end
end
local function seedFor(id)
 local entry=bank[id]
 if entry then entry.lastUse=os.clock();return entry end
 local count,oldest=0,nil
 for _,candidate in bank do
  count+=1
  if candidate.uses==0 and (not oldest or candidate.lastUse<oldest.lastUse) then oldest=candidate end
 end
 if count>=96 and oldest then bank[oldest.id]=nil;oldest.seed:Destroy() end
 entry={seed=makeSeed(id),id=id,busy=false,uses=0,lastUse=os.clock()}
 bank[id]=entry
 return entry
end
function Sounds.warm()
 if folder or not enabled() or not next(clips) then return end
 folder=Instance.new("Folder");folder.Name="Meadow sound buffers";folder.Parent=SoundService
 Players.LocalPlayer:GetAttributeChangedSignal("VW_sound"):Connect(function()
  if enabled() then return end
  Sounds.stop()
  for _,entry in bank do entry.seed:Destroy() end
  table.clear(bank)
 end)
end
function Sounds.assetIds()
 local ids,seen={},{}
 for _,v in clips do if not seen[v[1]] then table.insert(ids,v[1]);seen[v[1]]=true end end
 table.sort(ids);return ids
end
-- env (optional, move renderers): fadeIn, release (seconds), hold (play this long, looping if the clip is shorter, then release)
local function schedule(key,priority,position,scope,delayTime,gain,age,env)
 local row=clips[key];if not row or not enabled() or not range(position) then return end
 Sounds.warm()
 local now=os.clock();local start=now+(delayTime or 0)-(age or 0)
 if start+.14<now then return end
 local total=0;local weakest
 for v in active do
  total+=1
  if not weakest or v.priority<weakest.priority or v.priority==weakest.priority and v.seq<weakest.seq then weakest=v end
 end
 if total>=14 then
  if weakest.priority>=priority then return end
  endVoice(weakest)
 end
 sequence+=1
 local entry=seedFor(row[1]);entry.uses+=1
 local voice={id=row[1],entry=entry,scope=scope,priority=priority,seq=sequence}
 active[voice]=true
 local loadGrace = scope and .3 or 1.2
 local function begin()
  if not active[voice] or not enabled() or not range(position) then endVoice(voice);return end
  if not entry.seed.IsLoaded then
   if os.clock()>=start+loadGrace then endVoice(voice);return end
   if not voice.loaded then
    voice.loaded=entry.seed.Loaded:Once(begin)
    task.delay(math.max(0,start+loadGrace-os.clock()),function()
     if active[voice] and not voice.sound then endVoice(voice) end
    end)
   end
   return
  end
  if os.clock()>start+loadGrace then endVoice(voice);return end
  local sound=not entry.busy and entry.seed or entry.seed:Clone()
  voice.seed=sound==entry.seed;if voice.seed then entry.busy=true end
  voice.sound=sound
  if position then
   local attachment=Instance.new("Attachment");attachment.Name="Meadow sound point";attachment.Parent=workspace.Terrain;attachment.WorldPosition=position
   voice.host=attachment;sound.Parent=attachment
  else sound.Parent=SoundService end
  local len=sound.TimeLength
  if len<=row[2]+.006 then endVoice(voice);return end
  local pitch=row[4]
  if env then pitch*=1+(math.random()-.5)*.05 end -- small variation so repeats never sound identical
  local fadeIn,release,length
  if env then
   fadeIn=env.fadeIn or (row[2]>0 and .03 or .008)
   release=env.release or .15
   length=env.hold and (env.hold+release) or math.min(row[3],len-row[2])/pitch
   sound.Looped=env.hold~=nil and row[2]+length*pitch>len
  else
   sound.Looped=false;fadeIn=0;length=math.min(row[3],len-row[2])/row[4];release=math.min(.045,length*.36)
  end
  release=math.min(release,length*.8)
  sound.Name="Meadow "..key;sound:SetAttribute("MeadowCue",key);sound:SetAttribute("FromSuppliedPack",sheet.fromSuppliedPack == true or nil)
  local volume=row[5]*(gain or 1)
  sound.PlaybackSpeed=pitch;sound.Volume=fadeIn>0 and 0 or volume;sound.TimePosition=row[2];sound:Play()
  -- envelope: smooth (sine) fade-in, hold, equal-power (cosine) release; never a hard cut
  local stamp=os.clock()
  task.spawn(function()
   while active[voice] do
    local t=os.clock()-stamp
    if t>=length then break end
    local v=volume
    if fadeIn>0 and t<fadeIn then v*=math.sin(t/fadeIn*math.pi/2) end
    if t>length-release then v*=math.cos(math.clamp((t-(length-release))/release,0,1)*math.pi/2) end
    sound.Volume=v
    Run.Heartbeat:Wait()
   end
   if active[voice] then sound.Looped=false;endVoice(voice) end
  end)
 end
 local delay=math.max(0,start-now)
 if delay==0 then begin() else task.delay(delay,begin) end
end
function Sounds.ui(action)
 local key=ui[action];if not key or not enabled() then return end
 local now=os.clock();local gate=action=="focus" and .12 or .075
 if now-(feedback[action] or -1)<gate then return end
 feedback[action]=now;schedule(key,2,nil,nil,0,1,0)
end
function Sounds.notify(kind)
 local row=notices[kind]
 if type(row)~="table" then row=notices.info end
 if type(row)~="table" or not enabled() then return end
 local key="notice/"..tostring(kind);local now=os.clock()
 if now-(feedback[key] or -1)<.28 then return end
 feedback[key]=now;schedule(row[1],3,nil,nil,0,.84,0)
 if row[2] then schedule(row[2],2,nil,nil,.105,.59,0) end
end
function Sounds.move(name,phase,point,opts,scope)
 local row=moves[name];if type(row)~="table" then return end
 opts=opts or {};local age=opts.age or 0
 if phase=="miss" then schedule(moveAccents.miss,2,point,scope,0,.64,age);return end
 if phase=="contact" and opts.immune then schedule(moveAccents.immune,3,point,scope,0,.85,age);return end
 local slot=({charge=1,windup=1,release=2,contact=3})[phase];if not slot then return end
 schedule(row[slot],slot==3 and 4 or 2,point,scope,0,slot==1 and .72 or 1,age)
 if slot==3 then
  if row[4] then schedule(row[4],1,point,scope,.072,.46,age) end
  if opts.critical then schedule(moveAccents.critical,2,point,scope,.12,.58,age) end
 end
end
-- Play one named clip at a point. Used by move renderers that time their own sounds (Ember, Flare).
-- create (and start loading) the buffers for these clip keys ahead of time, so first plays are never dropped
function Sounds.prime(keys)
 if not enabled() then return end
 Sounds.warm()
 for _,key in keys do local row=clips[key];if row then seedFor(row[1]) end end
end
function Sounds.cue(key,point,gain,env,priority)
 schedule(key,priority or 3,point,nil,0,gain or 1,0,env or {})
end
function Sounds.action(name,point,opts,scope)
 local row=actions[name];if type(row)~="table" then return end
 local age=opts and opts.age or 0
 schedule(row[1],3,point,scope,0,1,age)
 if row[2] then schedule(row[2],2,point,scope,name=="catch" and .12 or .10,.68,age) end
end
return Sounds
