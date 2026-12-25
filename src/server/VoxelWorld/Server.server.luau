local ProfileSnapshot = require(script.Parent.ProfileSnapshot)
local updateStoredValue = require(script.Parent.UpdateStoredValue)
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Text=game:GetService("TextService")
local root=script.Parent
local P=require(root.Profiles)
local S=require(root.Sessions)
local C=require(root.Content)
local R=require(root.Rules)
local W=require(root.World)
local M=require(root.Social)
local Stage=require(root.FieldStage)
local Scenes=require(root.MeadowScenes)
local CommandRequest=require(root.CommandRequest)
local previews=RS:WaitForChild("VoxelStarterPreviews")
local CreatureModels=require(root.CreatureModels)
CreatureModels.initialize(previews)
C.validate()
W.testCamp=function(pl) return S.entries[pl] and S.entries[pl].sandbox==true end
W.init()
local api=Instance.new("Folder");api.Name="VoxelAdventure"
CreatureModels.bind(api)
local changed=Instance.new("RemoteEvent");changed.Name="StateChanged";changed.Parent=api
local dirtyPlayers={}
local refreshQueued=false
M.onChanged=function(player)
 dirtyPlayers[player]=true
 if refreshQueued then return end
 refreshQueued=true
 task.defer(function()
  refreshQueued=false
  for recipient in dirtyPlayers do
   dirtyPlayers[recipient]=nil
   if recipient.Parent==Players then changed:FireClient(recipient) end
  end
 end)
end
local content=root.Content:Clone();content.Parent=api
Scenes.init(api)
M.onStart=function(match,host)
 for player in match.members do Stage.removeFollower(player) end
 local target
 if match.battle.mode=="Duel" then
  for player in match.members do if player~=host and W.root(player) then target=W.root(player).Position end end
 end
 Scenes.start(match.battle,host,match.members,target)
end
M.onRound=function(match) Scenes.round(match.battle,match.battle.events) end
M.onFinish=function(match) Scenes.finish(match.battle.id,match.battle.outcome) end
M.onMemberLeft=function(match,player) Scenes.memberLeft(match.battle.id,player) end
local function reconcileFollower(pl)
 local e=S.entries[pl];local id=pl:GetAttribute("FieldCompanion")
 if e and e.revoked then
  if W.mounts[pl] then W.stopRide(pl) end
  if id then Stage.removeFollower(pl) end
  Scenes.leave(pl)
  return
 end
 if not id or not e or not e.p then return end
 local p=e.p;local voxel=p.voxels[id]
 if p.mount or p.battle or M.matches[pl] or not voxel or not table.find(p.party,id) or voxel.hp<=0 then Stage.removeFollower(pl) end
end
M.onExchange=function(participants)
 for _,player in participants do reconcileFollower(player) end
end
local command=Instance.new("RemoteFunction");command.Name="Command";command.Parent=api
local steer=Instance.new("RemoteEvent");steer.Name="Steer";steer.Parent=api
local lastStep={}
local closing={}
M.isOccupied=function(pl) return closing[pl]==true or W.traveling[pl]==true end
local rideDirections={Forward=true,Back=true,Left=true,Right=true,Up=true,Down=true}
local function requestRideStep(pl,dir,heading)
 if closing[pl] then return false,"Session is closing" end
 if type(dir)~="string" or not rideDirections[dir] then return false,"Invalid direction" end
 if heading~=nil and (typeof(heading)~="Vector3" or heading.Magnitude~=heading.Magnitude or heading.Magnitude>1.05 or math.abs(heading.Y)>.01) then return false,"Invalid heading" end
 local entry=S.entries[pl]
 if not entry or not entry.p or entry.revoked or not entry.p.mount or not W.mounts[pl] or entry.p.battle or M.matches[pl] then
  return false,"Mount first"
 end
 local now=os.clock()
 if now<(lastStep[pl] or 0) then return false,"Please wait" end
 lastStep[pl]=now+.17
 return pcall(W.stepRide,pl,dir,heading)
end
steer.OnServerEvent:Connect(function(pl,dir,heading)
 requestRideStep(pl,dir,heading)
end)
local busy,throttle,lastSnapshot={},{},{}
local function snapshot(pl,knownView,knownRevision)
 local e=assert(S.entries[pl]);local p=e.p;local peers={};local invites={};local group={}
 for _,q in Players:GetPlayers() do if q~=pl then table.insert(peers,{name=q.DisplayName,id=q.UserId}) end end
 for q,iv in M.inbox[pl] or {} do if iv.expires>=os.time() then table.insert(invites,{name=q.DisplayName,id=q.UserId,kind=iv.kind}) end end
 for _,q in M.groups[pl] or {} do table.insert(group,{name=q.DisplayName,id=q.UserId}) end
 local trade=M.trades[pl];local offers={}
 if trade then for i,q in trade.players do local o=trade.offers[i];local record=S.entries[q];local v=o and record and record.p and not record.revoked and record.p.voxels[o.id]
  table.insert(offers,{player=q.DisplayName,id=q.UserId,voxel=v and ((v.nickname or v.species).." Lv."..v.level.." • "..v.trait.." • "..string.sub(v.id,1,8)),item=o and o.item,confirmed=trade.confirmed[i] or false}) end end
 local m=M.matches[pl]
 local card=M.rematches[pl];if card and (card.expires<=os.time() or not Players:GetPlayerByUserId(card.id)) then M.rematches[pl]=nil;card=nil end
 if not e.profileView then e.profileView=P.guid() end
 local unchanged=knownView==e.profileView and knownRevision==p.rev
 local view
 if not unchanged then
  view=ProfileSnapshot.profile(p)
 end
 return {p=view,profileSchemaVersion=ProfileSnapshot.version,profileView=e.profileView,profileRevision=p.rev,profileUnchanged=unchanged or nil,saving=e.pending~=nil,research=R.research(p,os.time()),rematch=card,peers=peers,invites=invites,group=group,offers=offers,tradeId=trade and trade.id,tradeRev=trade and trade.rev,match=m and Scenes.viewFor(m.battle,m.members[pl]),slot=m and m.members[pl],submitted=m and m.actions[m.members[pl]]~=nil,studio=Run:IsStudio(),sandbox=e.sandbox or false}
end
local stations={Heal="Heal",Buy="Shop",Sell="Shop",Craft="Craft",Gather="Gather",Quest="Quest",ResearchClaim="Quest",Puzzle="Puzzle",Breed="Breed",Hatch="Breed",Deposit="Storage",Withdraw="Storage",Raid="Warden"}
local social={Invite=true,Respond=true,LeaveParty=true,Transfer=true,Raid=true,Offer=true,ConfirmTrade=true,CancelTrade=true,MatchMove=true,Forfeit=true}
local function sandbox(pl)
 assert(Run:IsStudio());M.free(pl)
 local orig=S.entries[pl];assert(not orig.sandbox)
 local key="sandbox_"..pl.UserId
 updateStoredValue(S.store,key,function(old)return old or {version=1,starterId="sandbox-starter",party={"sandbox-starter"},voxels={["sandbox-starter"]={species="Fox",level=1,xp=0,moves={}}}} end)
 S.entries[pl]=nil
 local ok,err=pcall(S.open,pl,true);if not ok then S.entries[pl]=orig;error(err) end
 W.ensureCamp()
end
local homeCommands={Plant=true,Harvest=true,Helper=true,Place=true,Lift=true}
local serviceKinds={Heal=true,Breed=true,Hatch=true,Deposit=true,Withdraw=true}
local function useService(pl,entry,cmd,a,rev,station)
 local humanoid=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
 assert(humanoid and humanoid.Health>0,"Character unavailable")
 assert(not entry.p.battle and not entry.p.mount,"Finish your current activity")
 assert(not station:GetAttribute("ServiceOwner"),"Station in use")
 station:SetAttribute("ServiceOwner",pl.UserId)
 local ok,message,events=pcall(S.change,pl,function(p)
  return R.apply(p,cmd,a,os.time())
 end,rev)
 if station.Parent and station:GetAttribute("ServiceOwner")==pl.UserId then
  station:SetAttribute("ServiceOwner",nil)
 end
 if not ok then
  if entry.pending then return "Saving your team…" end
  error(message,0)
 end
 reconcileFollower(pl)
 if cmd=="Heal" or cmd=="Hatch" then Scenes.care(pl,cmd=="Heal" and "heal" or "hatch",station,{partyCount=#entry.p.party}) end
 return message,events
end
-- Commands that only change preferences or arrangement inside one profile (no items created, spent or traded):
-- they apply at once and save in the background (Sessions deferred saves). Everything else commits before replying.
local deferredCommands={Setting=true,Effects=true,Favorite=true,Lead=true,SaveTeam=true,ApplyTeam=true,Equip=true,Unequip=true,Place=true,Lift=true}
local function run(pl,cmd,a,rev)
 assert(pl:GetAttribute("StarterVoxelId"),"Choose a starter first")
 if not S.entries[pl] then S.open(pl,false) end
 local entry=S.entries[pl]
 assert(not entry.revoked,"Session changed; rejoin")
 if entry.p and not entry.arrived and W.root(pl) then
  local r=W.root(pl)
  local oldShowcase=workspace:FindFirstChildWhichIsA("SpawnLocation") or workspace:FindFirstChildWhichIsA("SpawnLocation",true)
  local atKitSpawn=W.arrivals and oldShowcase and (oldShowcase.Position-Vector3.new(949,7,2030)).Magnitude<24 and (r.Position-oldShowcase.Position).Magnitude<55
  if W.fallbackSpawn or atKitSpawn then W.travel(pl,entry.p.travel[entry.p.lastWaypoint or false] and entry.p.lastWaypoint or "Meadow") end
  entry.arrived=true
 end
 if entry.pending then
  S.flush(pl)
  assert(not entry.revoked,"Session changed; rejoin")
  assert(not entry.pending,"Waiting for save")
 end
 Scenes.reconcile(pl,entry.p.battle)
 if entry.p.tx then M.recover(pl);assert(not entry.p.tx,"Settling trade; retry shortly") end
 reconcileFollower(pl)
 if entry.p.raidTicket and not M.matches[pl] and os.clock()>(entry.nextRaidCheck or 0) then
  entry.nextRaidCheck=os.clock()+5;M.recoverRaid(pl)
 end
 local reward,events=M.collect(pl)
 if cmd=="Snapshot" then return reward,events end
 assert(not M.preparing[pl],"Starting raid")
 if social[cmd] then
  if stations[cmd] then W.nearest(pl,stations[cmd],a.station) end
  local target=type(a.user)=="number" and Players:GetPlayerByUserId(a.user)
  local inviteKind=cmd=="Invite" and a.kind or cmd=="Respond" and a.accept and target and M.inbox[pl] and M.inbox[pl][target] and M.inbox[pl][target].kind
  if inviteKind=="Duel" or inviteKind=="Trade" then
   assert(target and W.root(target) and W.root(pl) and (W.root(pl).Position-W.root(target).Position).Magnitude<90,"Meet your opponent nearby first")
  end
  if cmd=="ConfirmTrade" and a.station then W.nearest(pl,"Trade",a.station) end
  if cmd=="ConfirmTrade" and M.trades[pl] then local participants=M.trades[pl].players;local x,y=W.root(participants[1]),W.root(participants[2]);assert(x and y and (x.Position-y.Position).Magnitude<=90,"Meet your trading partner nearby") end
  if cmd=="Raid" then for _,q in M.groups[pl] or {pl} do W.nearest(q,"Warden") end end
  local message=M.command(pl,cmd,a,target)
  local finish,events=M.collect(pl)
  return finish or message,events
 end
 assert(rev==entry.p.rev,"Refresh your journal")
 if cmd=="Setting" or cmd=="Effects" then return S.change(pl,function(p)return R.apply(p,cmd,a,os.time()) end,rev,true) end
 assert(not M.matches[pl] and not M.trades[pl],"Finish your match or trade")
 if cmd=="Deploy" then return Stage.deploy(pl,entry.p,a.id) end
 if cmd=="Sandbox" then Stage.removeFollower(pl); sandbox(pl);return "Isolated QA save enabled" end
 if cmd=="RideStep" then
  local ok,err=requestRideStep(pl,a.dir)
  assert(ok,err)
  return "Riding"
 end
 if cmd=="Travel" then
  assert(not entry.p.battle and not entry.p.mount and (a.to=="Home" or a.to=="Return" or entry.p.travel[a.to]),"Travel unavailable");W.travel(pl,a.to);if (a.to=="Meadow" or a.to=="Ridge") and (entry.p.lastWaypoint~=a.to or not entry.p.visitedCamp) then S.change(pl,function(p)p.visitedCamp=true;p.lastWaypoint=a.to end,rev) end;if a.to=="Home" then W.showPlot(pl,entry.p) end;return "Arrived"
 end
 if cmd=="Wild" or cmd=="Trainer" then
  local tag=a.id
  if cmd=="Wild" then assert(entry.p.travel[tag] and C.zones[tag],"Zone locked") else assert(C.trainers[tag]) end
  local m=W.nearest(pl,tag,cmd=="Wild" and a.marker or a.station);local encounter,prompt
  if cmd=="Wild" then
   encounter=assert(W.wild[m],"Waiting for respawn")
   assert(not W.claims[m],"Someone else is battling this Voxel")
   W.claims[m]=pl
   prompt=encounter.model and encounter.model:FindFirstChildWhichIsA("ProximityPrompt",true)
   if prompt then prompt.Enabled=false end
  end
  local focus=encounter and encounter.model and encounter.model:GetPivot().Position or m.Position
  local encounterId=encounter and encounter.id
  local ok,res=pcall(S.change,pl,function(p)
   return R.start(p,cmd,tag,encounter)
  end,rev,true) -- starting a battle saves in the background like its turns (Sessions deferred saves)
  if not ok then
   if encounter and W.claims[m]==pl and not entry.pending then
    W.claims[m]=nil
    if prompt and prompt.Parent then prompt.Enabled=true end
   end
   error(res,0)
  end
  if W.mounts[pl] then W.stopRide(pl) end
  Stage.removeFollower(pl)
  Scenes.start(entry.p.battle,pl,{[pl]=1},focus,encounterId)
  return res,{{kind="encounter",text=tag}}
 end
 if stations[cmd] then
  local station=W.nearest(pl,stations[cmd],a.station)
  if serviceKinds[cmd] then return useService(pl,entry,cmd,a,rev,station) end
 end
 if cmd=="Mount" then
  local r=assert(W.root(pl),"Character unavailable")
  local v=assert(entry.p.voxels[a.id],"Unknown Voxel")
  local species=C.species[v.species]
  assert(v.hp>0,"Heal this Voxel first")
  assert(CreatureModels.resolve(v.species),"Mount model unavailable")
  if species[10]=="Water" then assert(W.waterAt(pl,r.Position),"Enter water to ride this Voxel") end
 end
 if homeCommands[cmd] then
  local plot=assert(W.plots[pl],"Travel home first")
  assert((assert(W.root(pl)).Position-plot.base.Position).Magnitude<16,"Travel home first")
 end
 if cmd=="Rename" then
  assert(type(a.name)=="string" and #a.name>=1 and #a.name<=40,"Use 1–40 bytes")
  a.filtered=Text:FilterStringAsync(a.name,pl.UserId):GetNonChatStringForBroadcastAsync()
 end
 local mountCharacter=cmd=="Mount" and pl.Character
 local hadBattle=entry.p.battle
 local resolvedBattle
 local msg,events=S.change(pl,function(p)
  resolvedBattle=p.battle
  if cmd=="QA" then
   assert(Run:IsStudio() and entry.sandbox,"Use isolated QA save")
   if a.id=="Reset" then local fresh=P.migrate({version=1,starterId="sandbox-starter",party={"sandbox-starter"},voxels={["sandbox-starter"]={species="Fox",level=1,moves={}}}})
    local token,revision=p.session,p.rev;table.clear(p);for k,v in fresh do p[k]=v end;p.session=token;p.rev=revision
   elseif a.id=="Seed" then p.coins=500;for k in C.items do p.bag[k]=10 end;for _,n in {"Stag","Cairnback","Brookfin","Kitelet","Fox"} do if #p.party<C.partyLimit then P.give(p,P.voxel(n,5)) end end
   elseif a.id=="Unlock" then p.badges.Trail=true;p.badges.Vault=true;p.travel.Ridge=true;p.puzzle=true
   elseif a.id=="Advance" then if p.egg then p.egg.ready=0 end;if p.farm.ready then p.farm.ready=0 end
   elseif a.id=="Encounter" then return R.start(p,"Wild","Meadow",{species="Kitelet",level=1})
   else error("Unknown QA action") end;return "QA "..a.id
  end
  return R.apply(p,cmd,a,os.time())
 end,rev,(hadBattle~=nil and (cmd=="Move" or cmd=="Switch")) or deferredCommands[cmd]==true) -- battle turns and preference changes save in the background (Sessions)
 local p=entry.p
 if cmd=="Use" or cmd=="Evolve" then Scenes.care(pl,cmd=="Use" and "heal" or "evolve") end
 if hadBattle and events and resolvedBattle then
  Scenes.round(resolvedBattle,events,msg)
  if not p.battle then Scenes.finish(hadBattle.id,msg) end
 elseif not hadBattle and p.battle then Scenes.start(p.battle,pl,{[pl]=1}) end
 if cmd=="Evolve" and pl:GetAttribute("FieldCompanion")==a.id then Stage.removeFollower(pl) else reconcileFollower(pl) end
 if cmd=="Puzzle" then W.enterVault(pl) end
 if hadBattle and hadBattle.key=="Warden" and not p.battle then W.travel(pl,"Meadow");W.resetVault(pl) end
 if hadBattle and not p.battle then for k,owner in W.claims do if owner==pl then W.closeWild(k) end end;if msg=="Recovered at camp." then W.travel(pl,"Meadow") end end
 if cmd=="Mount" then
  if mountCharacter==pl.Character and W.root(pl) then
   local mounted,reason=pcall(W.ride,pl,p)
   if not mounted then entry.checkDismount=true;error(reason,0) end
  else entry.checkDismount=true end
 elseif cmd=="Dismount" or cmd=="QA" and a.id=="Reset" then W.stopRide(pl) end
 if W.plots[pl] and table.find({"Plant","Harvest","Place","Lift","QA"},cmd) then W.showPlot(pl,p) end
 return msg,events
end
command.OnServerInvoke=function(pl,cmd,a,rev)
 if closing[pl] or not pl.Parent then return {error="Session is closing"} end
 local bucket=cmd=="Snapshot" and lastSnapshot or throttle
 local now=os.clock()
 if busy[pl] or now<(bucket[pl] or 0) then return {error="Please wait"} end
 bucket[pl]=now+.15
 local requestError=CommandRequest.validate(cmd,a,rev)
 if requestError then return {error=requestError} end
 busy[pl]=true
 local ok,msg,ev=pcall(run,pl,cmd,a,rev);busy[pl]=nil
 local e=S.entries[pl]
 if e and e.revoked then reconcileFollower(pl) end
 local knownView=cmd=="Snapshot" and a.profileView or nil
 local state=e and e.p and not e.revoked and snapshot(pl,knownView,rev)
 return {state=state,message=ok and msg or nil,events=ok and ev or nil,error=not ok and tostring(msg):match("([^:]+)$") or nil}
end
api.Parent=RS
local characterWatches={}
local function leave(pl)
 if closing[pl] then return end
 closing[pl]=true
 local connections=characterWatches[pl]
 if connections then
  for _,connection in connections do connection:Disconnect() end
  characterWatches[pl]=nil
 end
 local entry=S.entries[pl]
 if entry then S.closingKeys[entry.key]=pl end
 lastStep[pl]=nil
 M.preparing[pl]=nil
 while busy[pl] or (S.entries[pl] and S.entries[pl].busy) do task.wait(.15) end
 if entry and S.closingKeys[entry.key]==pl then S.closingKeys[entry.key]=nil end
 entry=S.entries[pl]
 if entry then S.closingKeys[entry.key]=pl end
 Stage.removeFollower(pl)
 Scenes.leave(pl)
 W.cleanup(pl)
 local backoff=.35
 repeat
  local clean=pcall(M.leave,pl)
  pcall(M.collect,pl,true);S.flush(pl)
  if clean and (not entry or (not entry.pending and not entry.busy and not entry.base and not entry.flushing)) then break end
  task.wait(backoff);backoff=math.min(5,backoff*1.6)
 until false
 if entry and S.closingKeys[entry.key]==pl then S.closingKeys[entry.key]=nil end
 S.entries[pl]=nil;closing[pl]=nil;busy[pl]=nil;throttle[pl]=nil;lastSnapshot[pl]=nil
end
local function watch(pl)
 if characterWatches[pl] or pl.Parent~=Players then return end
 local connections={}
 characterWatches[pl]=connections
 local function attach(char)
  local anchor=char:WaitForChild("HumanoidRootPart",8)
  if not anchor or char~=pl.Character or characterWatches[pl]~=connections then return end
  if connections.died then connections.died:Disconnect();connections.died=nil end
  local h=char:FindFirstChildOfClass("Humanoid")
  if h then connections.died=h.Died:Once(function()if pl.Character==char then Stage.removeFollower(pl) end end) end
  local prompt=Instance.new("ProximityPrompt");prompt.Name="VoxelChallenge";prompt.Style=Enum.ProximityPromptStyle.Custom;prompt.ObjectText=pl.DisplayName
  game:GetService("CollectionService"):AddTag(prompt,"MeadowInteract")
  prompt.ActionText="Challenge trainer";prompt.MaxActivationDistance=9;prompt.HoldDuration=.35
  prompt.RequiresLineOfSight=true;prompt:SetAttribute("ChallengeTarget",pl.UserId);prompt.Parent=anchor
 end
 connections.added=pl.CharacterAdded:Connect(attach)
 connections.removing=pl.CharacterRemoving:Connect(function()
  if connections.died then connections.died:Disconnect();connections.died=nil end
  Stage.removeFollower(pl)
  local entry=S.entries[pl]
  if W.mounts[pl] then W.stopRide(pl) end
  if entry then entry.checkDismount=true end
 end)
 if pl.Character then task.spawn(attach,pl.Character) end
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(leave)
for _,pl in Players:GetPlayers() do watch(pl) end
game:BindToClose(function()
 for pl in S.entries do task.spawn(leave,pl) end
 local deadline=os.clock()+26
 while next(S.entries) and os.clock()<deadline do task.wait(.15) end
end)
task.spawn(function()
 while task.wait(2) do
  local ok,err=pcall(M.tick)
  if not ok then warn("Voxel social maintenance failed: "..tostring(err)) end
 end
end)
task.spawn(function() while task.wait(2) do
 Scenes.updateAudience()
 for pl,e in S.entries do
  if closing[pl] then continue end
  if not W.campReady then W.prepareNearbyCamp(pl) end
  if e.checkDismount and not busy[pl] and not e.busy and not e.pending then
   e.checkDismount=nil
   if e.p and e.p.mount and not e.revoked and not W.mounts[pl] then
    task.spawn(function()
     local ok=pcall(S.change,pl,function(p) p.mount=nil end)
     if ok then M.onChanged(pl) elseif not e.revoked then e.checkDismount=true end
    end)
   end
  end
  if e.pending and not busy[pl] then task.spawn(function()S.flush(pl);if not e.pending and pl.Parent then reconcileFollower(pl);M.onChanged(pl) end end) end
 end
 for marker,owner in W.claims do
  local e=S.entries[owner]
  if e and e.p and not closing[owner] and not busy[owner] and not e.busy and not e.pending
   and (e.revoked or not e.p.battle) then W.closeWild(marker) end
 end
end end)
