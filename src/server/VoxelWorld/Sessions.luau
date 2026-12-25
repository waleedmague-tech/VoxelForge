local P=require(script.Parent.Profiles)
local DSS=game:GetService("DataStoreService")
local run=game:GetService("RunService")
local S={entries={},closingKeys={}}
local prefix=run:IsStudio() and ("VoxelPlayerProfiles_Studio_v1"..(game.ServerStorage:GetAttribute("QAProfileScope") or "")) or "VoxelPlayerProfiles_v1"
S.store=DSS:GetDataStore(prefix)
S.ledger=DSS:GetDataStore(prefix.."_trades")
function S.open(player,sandbox)
 assert(not S.entries[player],"Already loading")
 local key=(sandbox and "sandbox_" or "player_")..player.UserId
 assert(not S.closingKeys[key],"Previous session is finishing its save; retry shortly")
 local slot={key=key,busy=true,sandbox=sandbox};S.entries[player]=slot
 local ok,p=pcall(P.open,S.store,key,P.guid())
 slot.busy=false
 if not ok then S.entries[player]=nil;error("Save unavailable; retry") end
 slot.p=p;return p
end
local function commitPending(entry)
 local pending=entry.pending
 local ok,saved=pcall(P.commit,S.store,entry.key,entry.p,pending.p,pending.id)
 if ok then
  entry.p=saved;entry.pending=nil;entry.lastSaveWarning=nil
 elseif saved=="Session changed; rejoin" then
  entry.pending=nil;entry.revoked=true
  warn("Voxel profile session fenced out for "..entry.key)
 end
 return ok,saved
end
-- Deferred saves (battle turns). e.p is always the live profile; e.base is the last profile the store holds when
-- live changes are not saved yet. A deferred change never waits on the DataStore; the background flush commits the
-- live profile against e.base with the same revision-checked transaction as every other save.
local function flushDeferred(e)
 local base=e.base
 if not base then return true end
 local target=e.p
 local ok,saved=pcall(P.commit,S.store,e.key,base,P.copy(target),P.guid())
 if ok then
  if e.p==target then e.p=saved;e.base=nil else e.base=saved end -- changes made during the write stay deferred
  e.lastSaveWarning=nil
 elseif saved=="Session changed; rejoin" then
  e.base=nil;e.revoked=true
  warn("Voxel profile session fenced out for "..e.key)
 end
 return ok,saved
end
local function settleDeferred(e)
 while e.flushing do task.wait() end
 if not e.base then return end
 e.flushing=true
 local ok,err=flushDeferred(e)
 e.flushing=false
 if not ok then error(err,0) end
end
function S.change(player,fn,expect,deferred)
 local e=assert(S.entries[player],"Loading profile")
 assert(not e.revoked,"Session changed; rejoin")
 if deferred then
  -- battle turns: apply now, save in the background (a lost turn on a server crash is acceptable; items and trades are not)
  assert(not e.busy and not e.pending and e.p,"Saving; retry")
  if expect~=nil then assert(expect==e.p.rev,"State changed; refresh") end
  local p=P.copy(e.p);local m,ev=fn(p)
  p.rev=e.p.rev+1
  e.base=e.base or e.p
  e.p=p;e.dirtyAt=os.clock()
  return m,ev
 end
 assert(not e.busy and e.p,"Saving; retry")
 e.busy=true
 local ok,msg,events=pcall(function()
  settleDeferred(e) -- strict saves always land after every deferred turn
  if e.pending then
   local saved,err=commitPending(e)
   if not saved then error(err,0) end
  end
  if expect~=nil then assert(expect==e.p.rev,"State changed; refresh") end
  local p=P.copy(e.p);local m,ev=fn(p)
  e.pending={p=p,id=P.guid()}
  local saved,err=commitPending(e)
  if not saved then error(err,0) end
  return m,ev
 end)
 e.busy=false
 if not ok then error(msg,0) end
 return msg,events
end
function S.flush(player)
 local e=S.entries[player]
 if e and e.base and not e.busy and not e.flushing then
  e.flushing=true
  local ok,err=flushDeferred(e)
  e.flushing=false
  if not ok and not e.revoked and os.clock()>=(e.lastSaveWarning or 0) then
   e.lastSaveWarning=os.clock()+30
   warn("Voxel profile save will retry for "..e.key..": "..tostring(err))
  end
 end
 if e and e.pending and not e.busy then
  e.busy=true
  local ok,err=commitPending(e)
  e.busy=false
  if not ok and not e.revoked and os.clock()>=(e.lastSaveWarning or 0) then
   e.lastSaveWarning=os.clock()+30
   warn("Voxel profile save will retry for "..e.key..": "..tostring(err))
  end
 end
end
-- background writer for deferred turns: at most one DataStore write per player every ~2 s, however fast they play
task.spawn(function()
 while task.wait(1) do
  for player,e in S.entries do
   if e.base and not e.busy and not e.flushing and os.clock()-(e.dirtyAt or 0)>=1.5 then task.spawn(S.flush,player) end
  end
 end
end)
return S
