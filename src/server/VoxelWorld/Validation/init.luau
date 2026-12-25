-- Import alongside the backend modules. Run only against an isolated module
-- tree to avoid replacing a running server's data-store adapters.
return function(root)
 assert(game:GetService("RunService"):IsStudio(),"Studio QA only")
 local copy=Instance.new("Folder");copy.Name="VoxelValidation_"..game.HttpService:GenerateGUID(false)
 for _,m in root:GetChildren() do if m:IsA("ModuleScript") and m~=script then m:Clone().Parent=copy end end
 copy.Parent=game.ServerStorage
 local P=require(copy.Profiles);local C=require(copy.Content);local R=require(copy.Rules)
 local B=require(copy.Battle);local M=require(copy.Social);local S=require(copy.Sessions)
 local Request=require(copy.CommandRequest)
 local function db()
  local d={data={}}
  function d:GetAsync(k)return P.copy(self.data[k])end
  function d:UpdateAsync(k,f)
   if self.fail then self.fail=false;error("Injected write failure") end
   local v=f(P.copy(self.data[k]));if v~=nil then self.data[k]=P.copy(v) end
   if self.after then self.after=false;error("Injected lost acknowledgement") end
   return P.copy(v)
  end
  return d
 end
 S.store=db();S.ledger=db()
 local function old(species) return {version=1,starterId="first",party={"first"},voxels={first={species=species or "Stag",level=1,xp=4,moves={}}}} end
 local function profile()return P.migrate(old())end
 local function fails(fn) assert(not pcall(fn),"Expected rejection") end
 local results={}
 local function test(name,fn)local ok,err=pcall(fn);results[name]=ok and "PASS" or tostring(err) end
 test("registered presentation assets and authoring diagnostics",function()
  local rs=game.ReplicatedStorage
  local validate=require(script.PresentationContracts)
  local issues=validate(C,rs.Presentation,rs)
  assert(#issues==0,table.concat(issues,"\n"))
  local fixture=table.clone(C)
  fixture.moves=table.clone(C.moves);fixture.moves.UnregisteredPresentationFixture={}
  local negative=validate(fixture,rs.Presentation,rs)
  assert(#negative==2 and negative[1]:find("UnregisteredPresentationFixture",1,true) and negative[2]:find("UnregisteredPresentationFixture",1,true))
 end)
 test("migration and three starter choices",function()
  for _,sp in {"Stag","Fox","Cairnback"} do local p=P.migrate(old(sp));assert(p.voxels.first.species==sp and p.voxels.first.xp==4 and p.party[1]=="first" and p.origin==sp) end
  fails(function()P.migrate({version=99})end)
 end)
 test("four legal moves and resumed battle migration",function()
  for species in C.species do
   local b=B.new("Test",{B.enemy({species},1,1),B.enemy({"Fox"},1,2)},"QA")
   local v=B.active(b,1);assert(#v.moves==4)
   local seen={}
   for _,move in v.moves do
    assert(not seen[move] and v.pp[move]==C.moves[move][6]);seen[move]=true
    B.legal(b,1,{kind="move",move=move,target=2})
   end
  end
  local p=P.migrate(old("Fox"));local v=p.voxels.first
  v.moves={"Mend","Rush"};v.pp={Mend=0,Rush=3}
  p.battle=B.new("Wild",{B.team("self",p.party,p.voxels,1),B.enemy({"Fox"},1,2)},"QA")
  B.active(p.battle,1).pp.Rush=1
  for _=1,2 do P.migrate(p) end
  assert(table.concat(v.moves,",")=="Mend,Rush,Ember,Flare" and v.pp.Mend==0 and v.pp.Rush==3)
  assert(B.active(p.battle,1).pp.Rush==1 and #B.active(p.battle,1).moves==4)
 end)
 test("command contract accepts client arguments and rejects invalid shapes",function()
  assert(not Request.validate("Snapshot",{},nil))
  assert(not Request.validate("Move",{id="Rush",battle="battle",turn=1,target=2},7))
  assert(Request.validate("",{},0)=="Invalid request")
  assert(Request.validate("UnknownAction",{},0)=="Unknown command")
  assert(Request.validate("Move",{turn={}},0)=="Invalid argument")
  assert(Request.validate("Move",{turn=math.huge},0)=="Invalid argument")
  assert(Request.validate("Move",{},0.5)=="Invalid revision")
  assert(Request.validate("Move",{},0/0)=="Invalid revision")
 end)
 test("stale server and lost acknowledgement",function()
  local d=db();d.data.k=old();local first=P.open(d,"k","a");local second=P.open(d,"k","b")
  fails(function()P.commit(d,"k",first,P.copy(first),"obsolete")end)
  local changed=P.copy(second);changed.coins+=9;d.after=true
  fails(function()P.commit(d,"k",second,changed,"retry")end)
  local saved=P.commit(d,"k",second,changed,"retry");assert(saved.coins==59 and saved.rev==1)
 end)
 test("session flush preserves uncertain writes and releases fenced writes",function()
  local original=S.store
  local d=db();local player={UserId=991};local key="player_991";d.data[key]=old()
  S.store=d
  local ok,err=pcall(function()
   S.open(player,false)
   local entry=S.entries[player]
   d.after=true
   fails(function() S.change(player,function(p) p.coins+=9 end) end)
   assert(entry.pending and not entry.revoked)
   S.flush(player)
   assert(not entry.pending and entry.p.coins==59 and entry.p.rev==1)
   d.fail=true
   fails(function() S.change(player,function(p) p.coins+=7 end) end)
   assert(entry.pending)
   P.open(d,key,"replacement-session")
   S.flush(player)
   assert(entry.revoked and not entry.pending and not entry.busy)
   fails(function() S.change(player,function() error("must not mutate") end) end)
   assert(d.data[key].coins==59 and d.data[key].session=="replacement-session")
  end)
  S.store=original;S.entries[player]=nil
  assert(ok,err)
 end)
 test("economy capacity and failed craft",function()
  local p=profile();local d=db();d.data.k=p
  p.bag.Reed=2;local nextP=P.copy(p);R.apply(nextP,"Craft",{id="Prism"},0)
  d.fail=true;fails(function()P.commit(d,"k",p,nextP,"craft")end);assert(p.bag.Reed==2 and p.bag.Prism==8)
  p.bag.Sprout=99;fails(function()R.apply(P.copy(p),"Buy",{id="Sprout"},0)end)
  assert(p.coins==50);R.apply(p,"Sell",{id="Sprout"},0);assert(p.coins==52 and p.bag.Sprout==98)
 end)
 test("capture validation, storage overflow and duplicate",function()
  local p=profile();for i=1,5 do P.give(p,P.voxel("Fox",1)) end
  p.bag.BrightPrism=3;R.start(p,"Wild","Meadow",{species="Brookfin",level=1})
  local b=p.battle;local u=B.active(b,2);u.hp=1;u.status="sleep"
  local args={battle=b.id,turn=b.turn,id="BrightPrism"}
  local before=P.count(p.voxels);R.battle(p,"Capture",args)
  assert(P.count(p.voxels)==before+1 and #p.party==6 and p.bag.BrightPrism==2 and p.caught.Brookfin)
  fails(function()R.apply(p,"Capture",args,0)end)
  R.start(p,"Trainer","Scout");b=p.battle;fails(function()R.battle(p,"Capture",{battle=b.id,turn=1,id="Prism"})end)
  assert(p.bag.Prism==8)
 end)
 test("full storage rejects before spending",function()
  local p=profile();for i=2,C.collectionLimit do P.give(p,P.voxel("Fox",1)) end
  R.start(p,"Wild","Meadow",{species="Fox",level=1})
  fails(function()R.battle(p,"Capture",{battle=p.battle.id,turn=1,id="Prism"})end);assert(p.bag.Prism==8)
 end)
 test("party, favorites, held items and evolution",function()
  local p=profile();local v=P.voxel("Fox",3);P.give(p,v);R.apply(p,"Favorite",{id=v.id},0)
  fails(function()R.remove(p,v.id)end);R.apply(p,"Favorite",{id=v.id},0)
  R.apply(p,"Deposit",{id=v.id},0);assert(#p.party==1);R.apply(p,"Withdraw",{id=v.id},0);R.apply(p,"Lead",{id=v.id},0);assert(p.party[1]==v.id)
  p.bag.Shard=1;R.evolve(p,v);assert(v.species=="Sunflare" and v.history[1]=="Fox")
  for _,d in {{"Stag","Groveheart"},{"Cairnback","Craglord"},{"Brookfin","Rivercrest"}} do local a=P.voxel(d[1],3);a.friendship=4;a.traded=true;R.evolve(p,a);assert(a.species==d[2]) end
 end)
 test("battle legality, immunity, exhaustion and draw",function()
  local b=B.new("Test",{B.enemy({"Cairnback"},3,1),B.enemy({"Kitelet"},3,2)},"")
  local a=B.active(b,1);local foe=B.active(b,2);local hp=foe.hp
  B.round(b,{{kind="move",move="Boulder",target=2},{kind="pass"}});assert(foe.hp==hp)
  fails(function()B.legal(b,1,{kind="move",move="Boulder",target=1})end)
  for _,k in a.moves do a.pp[k]=0 end;B.legal(b,1,{kind="move",move="Struggle",target=2})
  a.hp=1;foe.hp=1;a.status="burn";foe.status="burn";B.round(b,{{kind="pass"},{kind="pass"}});assert(b.outcome=="Draw")
 end)
 test("solo story from fresh profile to championship",function()
  math.randomseed(1703)
  local p=profile();local rounds=0
  R.start(p,"Wild","Meadow",{species="Brookfin",level=1})
  local u=B.active(p.battle,2);u.hp=1;u.status="sleep";p.bag.BrightPrism=1;R.battle(p,"Capture",{id="BrightPrism",battle=p.battle.id,turn=1})
  local function fight(mode,key)
   R.apply(p,"Heal",{},os.time());R.start(p,mode,key,mode=="Wild" and {species="Fox",level=1} or nil)
   for i=1,80 do local b=p.battle;if not b then return end
    local a=B.ai(b,1);R.battle(p,a.kind=="switch" and "Switch" or "Move",{battle=b.id,turn=b.turn,n=a.index,id=a.move});rounds+=1
   end;error("Unfinished battle")
  end
  for i=1,24 do fight("Wild","Meadow") end
  for _,id in {"Scout","Warden","Champion"} do
   for i=1,15 do if id=="Warden" then R.apply(p,"Puzzle",{id="Vines"},0) end;fight("Trainer",id);if p.badges[C.trainers[id].badge] then break end end
   assert(p.badges[C.trainers[id].badge],id)
  end
  R.apply(p,"Quest",{},0);assert(p.travel.Ridge and p.bag.Crest==1 and p.quests.survey and rounds>20)
 end)
 test("field economy garden housing and breeding",function()
  local p=profile();local v=P.voxel("Fox",2);P.give(p,v);p.voxels.first.level=2
  R.apply(p,"Breed",{id="first",mate=v.id},100);fails(function()R.apply(p,"Hatch",{},101)end);R.apply(p,"Hatch",{},200);assert(P.count(p.voxels)==3)
  R.apply(p,"Helper",{id=v.id},200);R.apply(p,"Plant",{},200);fails(function()R.apply(p,"Harvest",{},202)end);R.apply(p,"Harvest",{},221);assert(p.bag.Sprout==8)
  p.bag.Stool=1;R.apply(p,"Place",{n=3},0);assert(p.furniture["3"]);R.apply(p,"Lift",{n=3},0);assert(p.bag.Stool==1)
  R.apply(p,"Gather",{},1);fails(function()R.apply(p,"Gather",{},2)end);R.apply(p,"Craft",{id="Prism"},1);assert(p.bag.Prism==9)
 end)
 local ids=10
 local function actor()
  ids+=1;local pl={UserId=ids,Name="QA"..ids,DisplayName="QA"..ids}
  local k="player_"..ids;S.store.data[k]=old("Fox");local p=S.open(pl,false)
  local v=P.voxel("Brookfin",3);S.change(pl,function(t)P.give(t,v);t.badges.Trail=true end)
  return pl,v.id
 end
 test("raid roster is stable when a member leaves during preparation",function()
  local a,b=actor(),actor()
  M.command(a,"Invite",{kind="Party"},b);M.command(b,"Respond",{accept=true},a)
  local write=S.ledger.UpdateAsync
  local receipt
  S.ledger.UpdateAsync=function(self,key,transform)
   local saved=write(self,key,transform)
   if saved and saved.state=="playing" and not receipt then
    receipt=key
    M.leave(b)
   end
   return saved
  end
  local ok=pcall(M.command,a,"Raid",{})
  S.ledger.UpdateAsync=write
  assert(receipt and not ok,"Interrupted raid must abort")
  assert(not M.matches[a] and not M.matches[b] and not M.preparing[a] and not M.preparing[b])
  assert(S.ledger.data[receipt].state=="closed" and not next(S.ledger.data[receipt].winners))
  assert(not S.entries[a].p.raidTicket and not S.entries[b].p.raidTicket)
 end)
 test("raid disconnect closes match when ticket save acknowledgement is lost",function()
  local a=actor()
  M.command(a,"Raid",{})
  local match=M.matches[a]
  local id=match.battle.id
  local coins=S.entries[a].p.coins
  S.store.after=true
  fails(function() M.leave(a) end)
  assert(match.done and not M.matches[a] and not M.results[a])
  assert(S.ledger.data[id].state=="closed" and not next(S.ledger.data[id].winners))
  assert(S.entries[a].pending)
  S.flush(a)
  assert(not S.entries[a].pending and not S.entries[a].p.raidTicket and S.entries[a].p.coins==coins)
 end)
 test("raid ends if the last conscious raider leaves while a fainted ally stays",function()
  local a,b=actor(),actor()
  M.command(a,"Invite",{kind="Party"},b)
  M.command(b,"Respond",{accept=true},a)
  M.command(a,"Raid",{})
  local m=M.matches[a]
  for _,unit in m.battle.teams[m.members[b]].units do unit.hp=0 end
  M.leave(a)
  assert(m.done and m.battle.outcome=="Side2" and not M.matches[b])
  assert(S.ledger.data[m.battle.id].state=="closed")
  assert(not m.participated[a] and not m.departed[a])
  M.collect(b)
  assert(not S.entries[b].p.raidTicket)
 end)
 test("overlapping raid departures resolve the pending turn once",function()
  local leader,leftFirst,leftSecond=actor(),actor(),actor()
  for _,member in {leftFirst,leftSecond} do
   M.command(leader,"Invite",{kind="Party"},member)
   M.command(member,"Respond",{accept=true},leader)
  end
  S.change(leader,function(profile)
   local unit=profile.voxels[profile.starterId]
   unit.level=80
   P.heal(unit)
  end)
  M.command(leader,"Raid",{})
  local match=assert(M.matches[leader])
  local startingTurn=match.battle.turn
  local rounds=0
  local previousRoundHook=M.onRound
  M.onRound=function() rounds+=1 end
  local write=S.store.UpdateAsync
  local interleaved=false
  S.store.UpdateAsync=function(self,key,transform)
   if key==S.entries[leftFirst].key and not interleaved then
    interleaved=true
    M.leave(leftSecond)
   end
   return write(self,key,transform)
  end
  local ok,err=pcall(M.leave,leftFirst)
  S.store.UpdateAsync=write
  M.onRound=previousRoundHook
  assert(ok,err)
  assert(interleaved and rounds==1 and match.battle.turn==startingTurn+1)
  assert(M.matches[leader]==match and not M.matches[leftFirst] and not M.matches[leftSecond])
  assert(not S.entries[leftFirst].p.raidTicket and not S.entries[leftSecond].p.raidTicket)
  M.leave(leader)
 end)
 test("two-owner trade, offer edits and reconnect recovery",function()
  local a,x=actor();local b,y=actor()
  M.command(a,"Invite",{kind="Trade"},b);M.command(b,"Respond",{accept=true},a)
  local trade=M.trades[a].id
  M.command(a,"Offer",{rev=0,trade=trade,id=x,item="Sprout"});M.command(b,"Offer",{rev=1,trade=trade,id=y})
  M.command(a,"ConfirmTrade",{rev=2,trade=trade});M.command(b,"Offer",{rev=2,trade=trade,id=y,item="Prism"})
  assert(not next(M.trades[a].confirmed))
  fails(function()M.command(a,"ConfirmTrade",{rev=3,trade="older-room"})end)
  M.command(a,"ConfirmTrade",{rev=3,trade=trade});M.command(b,"ConfirmTrade",{rev=3,trade=trade})
  local p=S.entries[a].p;assert(not p.voxels[x] and p.voxels[y].traded and p.bag.Sprout==3 and p.bag.Prism==9)
  local q=S.entries[b].p;assert(q.voxels[x] and not q.voxels[y]);fails(function()M.command(a,"ConfirmTrade",{rev=3})end)
  local k=S.entries[b].key;S.entries[b]=nil;assert(S.open(b,false).voxels[x] and S.entries[b].key==k)
 end)
 test("committed trade survives lost final ledger acknowledgement",function()
  local a,x=actor();local b,y=actor()
  M.command(a,"Invite",{kind="Trade"},b);M.command(b,"Respond",{accept=true},a)
  local trade=M.trades[a].id
  M.command(a,"Offer",{rev=0,trade=trade,id=x});M.command(b,"Offer",{rev=1,trade=trade,id=y})
  M.command(a,"ConfirmTrade",{rev=2,trade=trade})
  local write=S.ledger.UpdateAsync
  local writes,cancelled=0,0
  S.ledger.UpdateAsync=function(self,key,callback)
   local result=write(self,key,callback)
   if result then writes+=1 else cancelled+=1 end
   if writes==2 and result and result.state=="commit" then error("Injected lost commit acknowledgement") end
   return result
  end
  local ok,err=pcall(M.command,b,"ConfirmTrade",{rev=2,trade=trade})
  S.ledger.UpdateAsync=write
  assert(ok,tostring(err))
  assert(writes==2 and cancelled==1,"Unexpected ledger writes during reconciliation")
  assert(S.entries[a].p.voxels[y] and not S.entries[a].p.voxels[x] and not S.entries[a].p.tx)
  assert(S.entries[b].p.voxels[x] and not S.entries[b].p.voxels[y] and not S.entries[b].p.tx)
 end)
 test("interrupted trade after one side settles",function()
  local a,x=actor();local b,y=actor();local tx=P.guid()
  local va=P.copy(S.entries[a].p.voxels[x]);local vb=P.copy(S.entries[b].p.voxels[y])
  S.change(a,function(p)p.tx={id=tx,send={id=x},receive={voxel=vb}} end)
  S.change(b,function(p)p.tx={id=tx,send={id=y},receive={voxel=va}} end)
  S.ledger.data[tx]={state="commit"};M.recover(a);S.entries[b]=nil;S.open(b,false);M.recover(b);M.recover(b)
  assert(S.entries[a].p.voxels[y] and S.entries[b].p.voxels[x] and not S.entries[b].p.tx)
 end)
 test("abandoned trade reservation",function()
  local a,x=actor();local k=P.guid();S.change(a,function(p)p.tx={id=k}end);S.ledger.data[k]={state="open",expires=0};M.recover(a);assert(not S.entries[a].p.tx and S.entries[a].p.voxels[x])
 end)
 test("raid rewards settle once after reconnect",function()
  local a=actor();local id=P.guid()
  S.change(a,function(p)p.raidTicket=id end);S.ledger.data[id]={state="closed",winners={[tostring(a.UserId)]=true}}
  local coins=S.entries[a].p.coins;S.entries[a]=nil;S.open(a,false);M.recoverRaid(a);M.recoverRaid(a)
  assert(S.entries[a].p.coins==coins+20 and S.entries[a].p.raidTicket==nil)
 end)
 test("uncertain capture and battle payout acknowledgement",function()
  local d=db();d.data.k=old();local p=P.open(d,"k","one");local n=P.copy(p)
  R.start(n,"Wild","Meadow",{species="Brookfin",level=1});n.bag.BrightPrism=2;B.active(n.battle,2).status="sleep";B.active(n.battle,2).hp=1
  R.battle(n,"Capture",{id="BrightPrism",battle=n.battle.id,turn=1});d.after=true
  fails(function()P.commit(d,"k",p,n,"capture")end);local saved=P.commit(d,"k",p,n,"capture");assert(P.count(saved.voxels)==2 and saved.bag.BrightPrism==1)
  local reward=P.copy(saved);R.start(reward,"Trainer","Scout");reward.battle.outcome="Side1";R.finish(reward,reward.battle)
  d.after=true;fails(function()P.commit(d,"k",saved,reward,"reward")end);local done=P.commit(d,"k",saved,reward,"reward");assert(done.coins==saved.coins+C.trainers.Scout.reward)
 end)
 test("isolated duels, target checks and disconnect",function()
  local a=actor();local b=actor();local spectator=actor()
  M.command(a,"Invite",{kind="Duel"},b);M.command(b,"Respond",{accept=true},a)
  local m=M.matches[a];local bat=m.battle;local req={battle=bat.id,turn=1,kind="move",move="Rush",target=2}
  fails(function()M.command(spectator,"MatchMove",req)end);M.command(a,"MatchMove",req);fails(function()M.command(a,"MatchMove",req)end)
  M.command(b,"MatchMove",{battle=bat.id,turn=1,kind="move",move="Flare",target=1});assert(bat.turn==2);M.leave(b);assert(not M.matches[a] and M.results[a].reward==false)
 end)
 test("co-op participation, idle turns and leader transfer",function()
  local a=actor();local b=actor();M.command(a,"Invite",{kind="Party"},b);M.command(b,"Respond",{accept=true},a)
  M.command(a,"Transfer",{},b);M.command(b,"Raid",{});local m=M.matches[b];assert(#m.battle.teams==4)
  local i=m.members[a];local ac=B.ai(m.battle,i);ac.turn=1;ac.battle=m.battle.id;M.command(a,"MatchMove",ac);m.battle.deadline=0;M.tick();assert(m.battle.turn==2)
  M.leave(b);assert(not M.matches[b] and not M.groups[a]);M.leave(a)
 end)
 test("rare capture keeps its identity through save and evolution",function()
  local p=profile();local store=db();store.data.k=P.copy(p)
  R.start(p,"Wild","Meadow",{species="Fox",level=3,rare=true})
  local u=B.active(p.battle,2);local id=u.id;u.hp=1;u.status="sleep";p.bag.BrightPrism=1
  R.battle(p,"Capture",{battle=p.battle.id,turn=1,id="BrightPrism"})
  p.bag.Shard=1;R.evolve(p,p.voxels[id]);assert(p.voxels[id].rare and p.voxels[id].species=="Sunflare")
  local initial=store.data.k;P.commit(store,"k",initial,p,"capture_evolve");assert(P.open(store,"k","rejoin").voxels[id].rare)
 end)
 test("four field signatures learn, spend PP and publish visible move events",function()
  for move,sp in {Arc="Kitelet",Rime="Brookfin",Mirage="Groveheart",Wisp="Sunflare"} do
   local p=profile();local v=P.voxel(sp,4);P.give(p,v)
   local slot=assert(table.find(v.moves,move))
   local alternate=C.species[sp][9][5]
   R.apply(p,"Learn",{id=v.id,move=alternate,n=slot},0)
   R.apply(p,"Learn",{id=v.id,move=move,n=slot},0)
   local b=B.new("Test",{B.team("self",{v.id},p.voxels,1),B.enemy({"Fox"},5,2)},"QA")
   local before=v.pp[move];B.round(b,{{kind="move",move=move,target=2},{kind="pass"}});assert(B.active(b,1).pp[move]==before-1)
   local found=false;for _,event in b.events do if event.kind=="ranged" and event.text==move then found=true end end;assert(found,move)
  end
 end)
 test("move contact reports actual HP, immunity and self targeting",function()
  local function run(move,attacker,target)
   local b=B.new("Test",{B.enemy({attacker},6,1),B.enemy({target},6,2)},"markers")
   local a=B.active(b,1);a.moves={move};a.pp[move]=10;a.hp=math.max(1,a.hp-8)
   local foe=B.active(b,2);local before=foe.hp
   B.round(b,{{kind="move",move=move,target=2},{kind="pass"}})
   local cues={};for _,e in b.events do cues[e.kind]=e end
   return cues,before
  end
  local hit,before=run("Rush","Fox","Fox");assert(hit.impact.move=="Rush" and hit.impact.hp==hit.damage.hp and hit.impact.amount==before-hit.impact.hp and not hit.impact.immune)
  local immune
  for _=1,20 do immune=run("Boulder","Cairnback","Kitelet");if immune.impact then break end end
  assert(immune.impact and immune.impact.immune and immune.impact.amount==0 and not immune.impact.critical)
  local mend=run("Mend","Stag","Fox");assert(mend.windup.to==1 and mend.heal.move=="Mend" and mend.heal.hp)
  local brace=run("Brace","Cairnback","Fox");assert(brace.windup.to==1 and brace.heal.move=="Brace" and brace.heal.hp==nil)
 end)
 test("recovery treats the active party and preserves stored injuries",function()
  local p=profile();local v=P.voxel("Fox",3);P.give(p,v);R.apply(p,"Deposit",{id=v.id},0)
  p.voxels.first.hp=1;p.voxels.first.status="chilled";p.voxels[v.id].hp=2
  R.apply(p,"Heal",{},0);assert(p.voxels.first.hp==P.stats(p.voxels.first).hp and not p.voxels.first.status and p.voxels[v.id].hp==2)
 end)
 test("duel rematch is consensual and disconnect clears a rematch",function()
  local a=actor();local b=actor();M.command(a,"Invite",{kind="Duel"},b);M.command(b,"Respond",{accept=true},a)
  M.command(a,"Forfeit",{});M.collect(a);M.collect(b);assert(M.rematches[b].id==a.UserId and not M.matches[b])
  M.command(b,"Invite",{kind="Duel"},a);M.command(a,"Respond",{accept=false},b);assert(not M.matches[a] and not M.matches[b])
  M.leave(a);assert(not M.rematches[b])
 end)
 test("saved party presets restore owned healthy companions",function()
  local p=profile()
  local reserve=P.voxel("Fox",4)
  P.give(p,reserve)
  local second=reserve.id
  R.apply(p,"SaveTeam",{n=1},100)
  R.apply(p,"Lead",{id=second},100)
  R.apply(p,"SaveTeam",{n=2},100)
  R.apply(p,"ApplyTeam",{n=1},100)
  assert(p.party[1]==p.starterId)
  R.apply(p,"ApplyTeam",{n=2},100)
  assert(p.party[1]==second and p.teamPresets["1"][1]==p.starterId)
  p.voxels[second]=nil
  p.party={p.starterId}
  fails(function()R.apply(p,"ApplyTeam",{n=2},100)end)
  assert(p.party[1]==p.starterId and #p.party==1)
  fails(function()R.apply(p,"SaveTeam",{n=4},100)end)
 end)
 test("standard and rare collection milestone claims persist independently",function()
  local p=profile()
  local start=p.coins
  R.apply(p,"CollectionClaim",{n=1},100)
  assert(p.collectionClaims.standard1 and p.coins==start+15)
  fails(function()R.apply(p,"CollectionClaim",{n=1},100)end)
  fails(function()R.apply(p,"CollectionClaim",{n=1,rare=true},100)end)
  local rare=P.voxel("Fox",3);rare.rare=true;P.give(p,rare)
  assert(p.rareCaught.Fox)
  R.apply(p,"CollectionClaim",{n=1,rare=true},100)
  assert(p.collectionClaims.rare1 and p.coins==start+30)
  fails(function()R.apply(p,"CollectionClaim",{n=4,rare=true},100)end)
 end)
 test("daily field notes reset by UTC date and pay once",function()
  local p=profile();local today=172800;local before=p.coins
  R.observe(p,"Fox",today);R.observe(p,"Fox",today+50);assert(R.research(p,today).count==1)
  fails(function()R.apply(p,"ResearchClaim",{},today)end)
  R.observe(p,"Stag",today+60);R.apply(p,"ResearchClaim",{},today+61)
  assert(p.coins==before+12 and p.bag.BrightPrism==1);fails(function()R.apply(p,"ResearchClaim",{},today+70)end)
  assert(not R.research(p,today+86400).claimed and R.research(p,today+86400).count==0)
 end)
 test("profile commits preserve key metadata on writes and replay",function()
  local d={value=old("Fox"),writes=0}
  local info={GetUserIds=function()return {31,47}end,GetMetadata=function()return {tag="legacy"}end}
  function d:UpdateAsync(key,transform)
   local value,ids,metadata=transform(P.copy(self.value),info)
   if value==nil then return nil end
   assert(ids[1]==31 and ids[2]==47 and metadata.tag=="legacy")
   self.writes+=1;self.value=P.copy(value);return value
  end
  local first=P.open(d,"fixture","one")
  local nextProfile=P.copy(first);nextProfile.coins+=11
  local saved=P.commit(d,"fixture",first,nextProfile,"op")
  local retry=P.commit(d,"fixture",first,nextProfile,"op")
  assert(saved.coins==retry.coins and saved.rev==retry.rev)
  assert(P.open(d,"fixture","two").coins==61)
  fails(function()P.commit(d,"fixture",first,nextProfile,"other")end)
  assert(d.writes==4)
 end)
 test("departed results release the player while raid receipt remains recoverable",function()
  local who={UserId=31}
  local ledger=S.ledger
  S.entries[who]={p={raidTicket="fixture"}}
  S.ledger={GetAsync=function()error("Injected ledger outage")end}
  M.results[who]={text="Raid",events={}}
  local online=pcall(M.collect,who)
  local retained=M.results[who]~=nil
  local offline=pcall(M.collect,who,true)
  local released=M.results[who]==nil
  local ticket=S.entries[who].p.raidTicket
  S.ledger=ledger;S.entries[who]=nil;M.results[who]=nil
  assert(not online and retained and not offline and released and ticket=="fixture")
 end)
 test("owner snapshot keeps legacy and battle data and rejects unknown nested fields",function()
  local serialize=require(copy.ProfileSnapshot).profile
  local p=profile()
  local function equal(a,b,path)
   if type(a)~="table" then assert(a==b,path);return end
   assert(type(b)=="table",path)
   for key,v in a do equal(v,b[key],path.."."..tostring(key)) end
   for key in b do assert(a[key]~=nil,path.."."..tostring(key)) end
  end
  p.egg={parents={"first","second"},species="Fox",genes=0,trait="Bright",ready=123}
  p.fieldNotes={day=1,claimed=false,species={Fox=true}}
  p.farm.ready=234;p.furniture["1"]="Stool";p.settings.sound=false
  p.teamPresets={["1"]={"first"}};p.collectionClaims={standard1=true}
  R.start(p,"Wild","Meadow",{species="Fox",level=1})
  B.round(p.battle,{})
  local expected=P.copy(p)
  p.session="secret";p.tx={secret=true};p.raidTicket="receipt";p.lastRaid="receipt";p.lastOp="op"
  p.futureServerField=true;p.voxels.first.futureServerField=true
  p.battle.teams[1].units[1].futureServerField=true
  p.battle.events[1].futureServerField=true;p.egg.futureServerField=true
  p.bag.nestedServerRecord={private=true}
  local visible=serialize(p)
  equal(expected,visible,"profile")
  visible.egg.parents[1]="changed"
  assert(p.egg.parents[1]=="first")
  local minimal=serialize({version=1,starterId="first",party={"first"},voxels={first={species="Fox"}}})
  assert(minimal.version==1 and minimal.voxels.first.species=="Fox" and minimal.battle==nil)
 end)
 test("survey requirements and payout follow authored trainer, threshold and coins",function()
  local p=profile()
  local original=C.quest
  C.quest={species=1,trainer="Warden",reward=31}
  local ok,err=pcall(function()
   p.badges.Trail=true
   fails(function() R.apply(p,"Quest",{},0) end)
   p.badges.Vault=true
   local coins=p.coins
   assert(C.canCompleteSurvey(1,p.badges))
   assert(R.apply(p,"Quest",{},0)=="Survey complete · 31 coins")
   assert(p.coins==coins+31 and p.quests.survey)
  end)
  C.quest=original
  assert(ok,err)
 end)
 test("social invalidations focus invitation, expiry and membership changes",function()
  local a,b,c=actor(),actor(),actor()
  local old=M.onChanged
  local seen={}
  M.onChanged=function(player) seen[player]=true end
  local ok,err=pcall(function()
   M.command(a,"Invite",{kind="Party"},b)
   assert(seen[b] and not seen[c])
   seen={}
   M.inbox[b][a].expires=os.time()-1
   M.tick()
   assert(seen[b] and not M.inbox[b] and not seen[c])
   M.command(a,"Invite",{kind="Party"},b)
   seen={}
   M.command(b,"Respond",{accept=true},a)
   assert(seen[a] and not seen[c])
   seen={}
   M.command(b,"LeaveParty",{})
   assert(seen[a] and not M.groups[a] and not seen[c])
  end)
  M.onChanged=old
  assert(ok,err)
 end)
 test("participant team projection retains own moves and conceals opponent reserves",function()
  local scenes=require(copy.MeadowScenes)
  local b=B.new("Duel",{B.enemy({"Fox","Stag"},2,1),B.enemy({"Cairnback","Fox"},2,2)},"Duel")
  b.teams[1].units[1].futureServerField="private";b.teams[1].futureServerField=true
  local packet=scenes.viewFor(b,1)
  assert(packet.teams[1].units[2].moves[1] and packet.teams[1].units[1].futureServerField==nil)
  assert(packet.teams[1].futureServerField==nil and packet.teams[2].units[1].moves==nil)
  assert(next(packet.teams[2].units[2])==nil)
 end)
 copy:Destroy();return results
end
