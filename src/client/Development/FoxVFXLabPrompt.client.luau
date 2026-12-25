local RunService=game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local ProximityPromptService=game:GetService("ProximityPromptService")
local remote=RS:WaitForChild("VoxelAdventure"):WaitForChild("Command")
local startPractice=RS:WaitForChild("FoxVFXLabStart")
local busy=false
local originalAction="Start Practice Battle"
local function isPracticePrompt(prompt)
 local pad=prompt.Parent
 local lab=pad and pad.Parent
 return prompt.Name=="PracticePrompt" and pad and pad.Name=="PracticePad"
  and lab and lab.Name=="FoxVFXLab" and lab.Parent==workspace
end
local function update(prompt,action)
 if isPracticePrompt(prompt) then
  prompt.Enabled=not busy
  prompt.ActionText=action or originalAction
 end
end
local function invoke(cmd,args,rev)
 local ok,result=pcall(function()return remote:InvokeServer(cmd,args,rev)end)
 if not ok then return nil,tostring(result) end
 if type(result)~="table" then return nil,"No response from battle service" end
 if result.error then return nil,result.error end
 return result
end
ProximityPromptService.PromptTriggered:Connect(function(prompt,triggeringPlayer)
 if triggeringPlayer~=player or busy or not isPracticePrompt(prompt) then return end
 busy=true
 update(prompt,"Preparing practice...")
 task.spawn(function()
  local state
  for attempt=1,5 do
   local r=invoke("Snapshot",{},0)
   if r and r.state and r.state.p then state=r.state;break end
   task.wait(.35)
  end
  if not state then warn("[Fox VFX Lab] Could not load profile");busy=false;update();return end
  if state.sandbox and state.p.battle and state.p.battle.key=="VFXTest" then
   warn("[Fox VFX Lab] Practice battle is already active");busy=false;prompt.Enabled=true;prompt.ActionText="Practice battle active";return
  end
  if not state.sandbox then
   local r,err=invoke("Sandbox",{},state.p.rev)
   if not r or not r.state or not r.state.p then warn("[Fox VFX Lab] Sandbox failed: "..tostring(err));busy=false;update();return end
   state=r.state;task.wait(.25)
  end
  local reset,resetErr=invoke("QA",{id="Reset"},state.p.rev)
  if not reset or not reset.state or not reset.state.p then warn("[Fox VFX Lab] QA reset failed: "..tostring(resetErr));busy=false;update();return end
  state=reset.state
  local unlocked,unlockErr=invoke("QA",{id="Unlock"},state.p.rev)
  if not unlocked or not unlocked.state or not unlocked.state.p then warn("[Fox VFX Lab] QA unlock failed: "..tostring(unlockErr));busy=false;update();return end
  state=unlocked.state
  task.wait(.25)
  local ok,result=pcall(function()return startPractice:InvokeServer()end)
  if not ok or type(result)~="table" or result.error then
   warn("[Fox VFX Lab] Start failed: "..tostring(ok and result and result.error or result))
   busy=false;update();return
  end
  task.wait(.65)
  local current=invoke("Snapshot",{},0)
  if not (current and current.state and current.state.p and current.state.p.battle and current.state.p.battle.key=="VFXTest") then
   warn("[Fox VFX Lab] Battle did not reach the client");busy=false;update();return
  end
  busy=false;prompt.Enabled=true;prompt.ActionText="Practice battle active"
 end)
end)
