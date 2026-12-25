local updateStoredValue = require(script.Parent.UpdateStoredValue)
local P=require(script.Parent.Profiles)
local C=require(script.Parent.Content)
local B=require(script.Parent.Battle)
local R=require(script.Parent.Rules)
local S=require(script.Parent.Sessions)
local M={groups={},inbox={},trades={},matches={},results={},settlements={},preparing={},rematches={}}
local function online(pl)
 local entry=S.entries[pl]
 assert(entry and entry.p and not entry.busy and not entry.pending and not entry.revoked,"Player unavailable")
 return entry.p
end
local function present(hook,...)
 local callback=M[hook]
 if callback then
  local ok,err=pcall(callback,...)
  if not ok then warn("Voxel social presentation "..hook..": "..tostring(err)) end
 end
end
function M.free(pl)
 local p=online(pl)
 assert(not (M.isOccupied and M.isOccupied(pl)) and not p.battle and not p.tx and not M.trades[pl] and not M.matches[pl] and not M.results[pl] and not M.preparing[pl],"Finish current activity");return p
end
local function removeGroup(pl)
 local g=M.groups[pl];if not g then return end
 table.remove(g,table.find(g,pl));M.groups[pl]=nil
 if #g==1 then M.groups[g[1]]=nil end
 for _,other in g do present("onChanged",other) end
end
local function startMatch(list,mode)
 local roster=table.clone(list)
 local teams={};local members={};for i,pl in roster do local p=M.free(pl);assert(not p.mount,"Dismount before starting a match");teams[i]=B.team(tostring(pl.UserId),p.party,p.voxels,(mode=="Duel" and i==2) and 2 or 1);members[pl]=i
 if mode=="Raid" then assert(p.badges.Trail,"Each raider needs Trail badge") end end
 if mode=="Raid" then
  for i=1,math.min(2,#roster) do table.insert(teams,B.enemy({i==1 and "Craglord" or "Brookfin"},2+#roster)) end
 end
 local m={battle=B.new(mode,teams,mode),members=members,actions={},participated={},departed={}}
 if mode=="Raid" then
  local token=m.battle.id;local expires=os.time()+1800
  local prepared={}
  for _,q in roster do M.preparing[q]=true end
  local ok,err=pcall(function()
   updateStoredValue(S.ledger,token,function(d)return d or {state="playing",expires=expires} end)
   for _,pl in roster do
    assert(M.preparing[pl],"Member left")
    S.change(pl,function(p)assert(not p.raidTicket,"Previous raid settlement pending");p.raidTicket=token end)
    table.insert(prepared,pl)
   end
   for _,q in roster do assert(M.preparing[q],"Member left") end
  end)
  for _,q in roster do M.preparing[q]=nil end
  if not ok then
   pcall(function() updateStoredValue(S.ledger,token,function(d) if d and d.state=="playing" then d.state="closed";d.winners={} end;return d end) end)
   for _,q in prepared do pcall(M.recoverRaid,q) end
   error(err,0)
  end
 end
 for pl in members do M.matches[pl]=m;M.rematches[pl]=nil;present("onChanged",pl) end
 present("onStart",m,roster[1])
end
local function finish(m)
 if m.writing or m.done then return end;m.finishing=true;m.writing=true
 if m.battle.mode=="Raid" then
  local winners={}
  for q,i in m.members do if m.participated[q] and m.battle.outcome=="Side"..m.battle.teams[i].side then winners[tostring(q.UserId)]=true end end
  M.settlements[m.battle.id]=winners
  M.flushSettlements()
  if M.settlements[m.battle.id] then m.writing=false;return end
 end
 m.done=true;m.writing=false
 for pl,i in m.members do
  M.matches[pl]=nil
  if m.departed[pl] then continue end
  present("onChanged",pl)
  if m.battle.mode=="Duel" then
   for other in m.members do
    if other~=pl and not m.departed[other] then
     M.rematches[pl]={id=other.UserId,name=other.DisplayName,expires=os.time()+120}
    end
   end
  end
  local win=m.battle.outcome=="Side"..m.battle.teams[i].side
  M.results[pl]={text=m.battle.mode.." • "..(m.battle.outcome=="Draw" and "draw" or win and "victory" or "defeat"),id=m.battle.id,reward=win and m.battle.mode=="Raid" and m.participated[pl],events=m.battle.events}
 end
 present("onFinish",m)
end
function M.collect(pl,departing)
 local r=M.results[pl];if not r then return end
 -- A disconnected player's durable raid ticket recovers on rejoin even if the ledger is unavailable.
 if departing then M.results[pl]=nil end
 if S.entries[pl] and S.entries[pl].p.raidTicket then M.recoverRaid(pl) end
 M.results[pl]=nil;return r.text,r.events
end
function M.flushSettlements()
 for id,winners in M.settlements do
  local ok=pcall(function()updateStoredValue(S.ledger,id,function(d)
   assert(d);if d.state=="playing" then d.state="closed";d.winners=winners end;return d
  end)end)
  if ok then M.settlements[id]=nil end
 end
end
function M.recoverRaid(pl)
 local e=S.entries[pl];local id=e and e.p.raidTicket;if not id or M.matches[pl] then return end
 local d=S.ledger:GetAsync(id);assert(d,"Raid receipt unavailable")
 if d.state=="playing" and os.time()>=d.expires then
  d=updateStoredValue(S.ledger,id,function(old)if old.state=="playing" then old.state="closed";old.winners={} end;return old end)
 end
 if d.state~="closed" then return end
 S.change(pl,function(p)
  if p.raidTicket~=id then return end
  if d.winners[tostring(pl.UserId)] then p.coins+=20;p.lastRaid=id;P.xp(p.voxels[p.party[1]],16) end
  p.raidTicket=nil
 end)
end
local function advance(m,timeout)
 for pl,i in m.members do if B.active(m.battle,i).hp>0 and not m.actions[i] and not timeout then return end end
 B.round(m.battle,m.actions);m.actions={}
 present("onRound",m)
 for pl in m.members do present("onChanged",pl) end
 if m.battle.outcome then finish(m) end
end
local function validateOffer(p,offer)
 local v=R.free(p,offer.id)
 assert(offer.id~=p.starterId and not v.favorite and not v.held,"Protected Voxel")
 if table.find(p.party,offer.id) then assert(#p.party>1,"Keep a companion") end
 if offer.item then assert(C.items[offer.item] and C.items[offer.item][1]>0 and (p.bag[offer.item] or 0)>0,"Item unavailable") end
 return P.copy(v)
end
local function applySwap(p,t)
 R.remove(p,t.send.id)
 if t.send.item then P.item(p,t.send.item,-1) end
 if t.receive.item then P.item(p,t.receive.item,1) end
 local u=t.receive.voxel;assert(not p.voxels[u.id],"Duplicate Voxel");u.traded=true;P.give(p,u)
end
-- UpdateAsync reads an authoritative receipt. Cancel the write when its decision is unchanged.
local function inspectTrade(id, abortOpen)
 local observed
 updateStoredValue(S.ledger,id,function(receipt)
  observed=receipt
  if receipt and receipt.state=="open" and (abortOpen or os.time()>=receipt.expires) then
   receipt.state="abort"
   return receipt
  end
  return nil
 end)
 return observed
end

local function settleTrade(pl,id,decision)
 local entry=S.entries[pl]
 local tx=entry and entry.p and entry.p.tx
 if not tx or tx.id~=id or decision.state=="open" then return end
 assert(decision.state=="commit" or decision.state=="abort","Invalid trade receipt")
 S.change(pl,function(p)
  if not p.tx or p.tx.id~=id then return end
  if decision.state=="commit" then applySwap(p,p.tx) end
  p.tx=nil
 end)
end

function M.recover(pl)
 local e=S.entries[pl];local tx=e and e.p and e.p.tx
 if tx then settleTrade(pl,tx.id,assert(inspectTrade(tx.id,false),"Missing trade record")) end
end
local function execute(t)
 t.busy=true
 local key=P.guid()
 local decision
 local entries={}
 local ok,err=pcall(function()
  for i,pl in t.players do
   local p=online(pl);local o=assert(t.offers[i]);local packet=P.copy(o);packet.voxel=validateOffer(p,o);entries[i]=packet
  end
  updateStoredValue(S.ledger,key,function(old)return old or {state="open",expires=os.time()+90} end)
  for i,pl in t.players do
   S.change(pl,function(p)
    assert(not p.tx and not p.battle);validateOffer(p,t.offers[i])
    local tx={id=key,send=t.offers[i],receive=entries[3-i]}
    applySwap(P.copy(p),P.copy(tx));p.tx=tx
   end)
  end
  decision=updateStoredValue(S.ledger,key,function(o) assert(o);if o.state=="open" then o.state=os.time()<o.expires and "commit" or "abort" end;return o end)
  assert(decision.state=="commit","Trade expired")
 end)
 if not ok then
  local found,receipt=pcall(inspectTrade,key,true)
  if found then
   decision=receipt
   ok=receipt~=nil and receipt.state=="commit"
  end
 end
 for _,pl in t.players do
  if decision then pcall(settleTrade,pl,key,decision) else pcall(M.recover,pl) end
 end
 for _,pl in t.players do M.trades[pl]=nil;present("onChanged",pl) end
 if not ok then error(err,0) end
 if M.onExchange then local fired,reason=pcall(M.onExchange,t.players);if not fired then warn("Exchange companion reconciliation",reason) end end
end
function M.command(pl,cmd,a,target)
 if cmd=="Invite" then
  M.free(pl);assert(target and target~=pl);M.free(target);assert(S.entries[pl].sandbox==S.entries[target].sandbox,"Both players must use the same profile mode")
  assert(a.kind=="Party" or a.kind=="Trade" or a.kind=="Duel")
  if a.kind=="Party" then local g=M.groups[pl];assert(not g or (g[1]==pl and #g<4));assert(not M.groups[target]) end
  local box=M.inbox[target] or {};M.inbox[target]=box
  local previous=box[pl];assert(not previous or previous.kind~=a.kind or previous.expires<=os.time(),"Invitation already sent")
  box[pl]={kind=a.kind,expires=os.time()+45};present("onChanged",target);return "Invitation sent"
 elseif cmd=="Respond" then
  local box=assert(M.inbox[pl]);local invite=assert(box[target],"Invitation expired");box[target]=nil
  if not a.accept then return "Declined" end
  assert(os.time()<=invite.expires);M.free(pl);M.free(target);assert(S.entries[pl].sandbox==S.entries[target].sandbox,"Profile mode changed")
  if invite.kind=="Party" then
   local g=M.groups[target] or {target};assert(not M.groups[pl] and g[1]==target and #g<4);table.insert(g,pl);M.groups[pl]=g;M.groups[target]=g
   for _,member in g do if member~=pl then present("onChanged",member) end end
  elseif invite.kind=="Duel" then startMatch({target,pl},"Duel")
  else local t={id=P.guid(),players={target,pl},offers={},confirmed={},rev=0};M.trades[pl]=t;M.trades[target]=t;present("onChanged",target) end
 elseif cmd=="LeaveParty" then removeGroup(pl)
 elseif cmd=="Transfer" then local g=assert(M.groups[pl]);assert(g[1]==pl);local n=assert(table.find(g,target));g[1],g[n]=g[n],g[1]
  for _,member in g do if member~=pl then present("onChanged",member) end end
 elseif cmd=="Raid" then local g=M.groups[pl] or {pl};assert(g[1]==pl,"Leader starts");startMatch(g,"Raid")
 elseif cmd=="Offer" or cmd=="ConfirmTrade" or cmd=="CancelTrade" then
  local t=assert(M.trades[pl],"No trade");assert(not t.busy and a.trade==t.id and a.rev==t.rev,"Offer changed; review again")
  local i=table.find(t.players,pl)
  if cmd=="CancelTrade" then for _,u in t.players do M.trades[u]=nil end
  elseif cmd=="Offer" then local o={id=a.id,item=a.item};validateOffer(online(pl),o);t.offers[i]=o;t.confirmed={};t.rev+=1
  else assert(t.offers[1] and t.offers[2],"Both players must offer");t.confirmed[i]=true;if t.confirmed[1] and t.confirmed[2] then execute(t) end end
  present("onChanged",t.players[3-i])
 elseif cmd=="MatchMove" then
  local m=assert(M.matches[pl]);assert(not m.finishing,"Settling rewards");local i=m.members[pl]
  assert(a.battle==m.battle.id and a.turn==m.battle.turn and not m.actions[i],"Turn expired or submitted")
  B.legal(m.battle,i,a);m.actions[i]=a;m.participated[pl]=true;advance(m,false)
 elseif cmd=="Forfeit" then
  local m=assert(M.matches[pl]);assert(not m.finishing,"Settling rewards");local i=m.members[pl]
  if m.battle.mode=="Duel" then m.battle.outcome="Side"..(3-m.battle.teams[i].side);finish(m)
  else
   local departureTurn=m.battle.turn
   for _,v in m.battle.teams[i].units do v.hp=0 end
   m.members[pl]=nil
   m.departed[pl]=nil
   m.participated[pl]=nil
   m.actions[i]=nil
   M.matches[pl]=nil
   present("onMemberLeft",m,pl)
   local entry=S.entries[pl]
   local cleared,err=true,nil
   if entry and not entry.revoked then
    cleared,err=pcall(S.change,pl,function(p)
     if p.raidTicket==m.battle.id then p.raidTicket=nil end
    end)
   end
   if not m.finishing and not m.done then
    local standing=false
    for _,slot in m.members do
     if B.active(m.battle,slot).hp>0 then standing=true;break end
    end
    if not standing then
     m.battle.outcome="Side2"
     finish(m)
    elseif m.battle.turn==departureTurn then
     -- The ticket write yields. A concurrent departure or action can already resolve this turn.
     advance(m,true)
    end
   end
   if not cleared then error(err,0) end
  end
 else error("Unknown social action") end
 return "Updated"
end
function M.tick()
 M.flushSettlements()
 local now=os.time()
 for player,box in M.inbox do
  local expired=false
  for sender,invite in box do if invite.expires<now then box[sender]=nil;expired=true end end
  if not next(box) then M.inbox[player]=nil end
  if expired then present("onChanged",player) end
 end
 for player,card in M.rematches do
  if card.expires<=now then M.rematches[player]=nil;present("onChanged",player) end
 end
 local seen={}
 for _,m in M.matches do if not seen[m] then seen[m]=true;if m.finishing then finish(m) elseif now>=m.battle.deadline then advance(m,true) end end end
end
function M.leave(pl)
 M.preparing[pl]=nil;M.rematches[pl]=nil
 for other,card in M.rematches do if card.id==pl.UserId then M.rematches[other]=nil;present("onChanged",other) end end
 removeGroup(pl);M.inbox[pl]=nil
 for recipient,box in M.inbox do
  if box[pl] then box[pl]=nil;present("onChanged",recipient) end
  if not next(box) then M.inbox[recipient]=nil end
 end
 local match=M.matches[pl]
 if match then
  match.departed[pl]=true
  if not match.finishing then M.command(pl,"Forfeit",{}) end
 end
 local t=M.trades[pl];if t and not t.busy then for _,q in t.players do M.trades[q]=nil;if q~=pl then present("onChanged",q) end end end
end
return M
