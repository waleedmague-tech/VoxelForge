local C=require(script.Parent.Content)
local P=require(script.Parent.Profiles)
local B=require(script.Parent.Battle)
local R={}
function R.free(p,id)
 local v=assert(p.voxels[id],"Unknown Voxel")
 assert(p.helper~=id and p.mount~=id,"Voxel is busy")
 return v
end
function R.remove(p,id)
 local v=R.free(p,id)
 assert(not v.favorite and not v.held and id~=p.starterId,"Protected Voxel")
 local slot=table.find(p.party,id)
 if slot then
  local healthy=false
  for _,other in p.party do if other~=id and p.voxels[other].hp>0 then healthy=true end end
  assert(healthy,"Keep a healthy companion");table.remove(p.party,slot)
 end
 p.voxels[id]=nil
 return v
end
function R.evolve(p,v,trade)
 local e=assert(C.evolution[v.species],"No evolution")
 if e[1]=="level" then assert(v.level>=e[2],"Level too low")
 elseif e[1]=="friendship" then assert(v.friendship>=e[2],"Needs friendship")
 elseif e[1]=="trade" then assert(trade or v.traded,"Needs trade")
 else P.item(p,e[2],-1) end
 table.insert(v.history,v.species);v.species=e[3];v.ability=C.species[v.species][8];P.record(p,v);P.heal(v)
 return "Evolved into "..v.species
end
local function day(now) return math.floor(now/86400) end
function R.research(p,now)
 local record=p.fieldNotes
 if not record or record.day~=day(now) then return {day=day(now),count=0,goal=2,claimed=false} end
 return {day=record.day,count=math.min(2,P.count(record.species)),goal=2,claimed=record.claimed==true}
end
function R.observe(p,species,now)
 if not p.fieldNotes or p.fieldNotes.day~=day(now) then p.fieldNotes={day=day(now),species={}} end
 if not p.fieldNotes.claimed and C.species[species] then p.fieldNotes.species[species]=true end
end
function R.finish(p,b)
 B.sync(p,b.teams[1])
 local win=b.outcome=="Side1"
 if win then
  local trainer=C.trainers[b.key];local first=trainer and not p.badges[trainer.badge]
  local cash=trainer and (first and trainer.reward or 6) or 6
  p.coins+=cash
  for _,id in p.party do local v=p.voxels[id];local before=v.level;P.xp(v,trainer and 22 or 14)
   if v.level>before then table.insert(b.events,{kind="level",species=v.species,level=v.level,id=v.id,text=v.species.." reached level "..v.level}) end
  end
  table.insert(b.events,{kind="reward",text="Earned "..cash.." coins"})
  if trainer then p.badges[trainer.badge]=true end
  if b.key=="Scout" then p.travel.Ridge=true end
  if b.key=="Warden" then p.puzzle=nil end
  if b.key=="Champion" then
   if first then P.item(p,"Crest",1) else p.titleDefenses=(p.titleDefenses or 0)+1;p.coins+=math.min(60,p.titleDefenses*5);table.insert(b.events,{kind="reward",text="Title defense "..p.titleDefenses.." complete"}) end
  end
  if b.mode=="Wild" then R.observe(p,b.teams[2].units[1].species,os.time());for k,n in C.loot[b.zone or "Meadow"] do p.bag[k]=math.min(C.stackLimit,(p.bag[k] or 0)+n) end end
 else for _,id in p.party do P.heal(p.voxels[id]) end;if b.key=="Warden" then p.puzzle=nil end end
 p.battle=nil
 return win and "Victory! XP and coins awarded." or "Recovered at camp."
end
function R.start(p,mode,key,enc)
 assert(not p.battle,"Already battling")
 local enemy
 if mode=="Wild" then assert(C.zones[key]);enemy=B.enemy({enc.species},enc.level);enemy.units[1].rare=enc.rare or nil
 else
  local tr=assert(C.trainers[key]);assert(not tr.needs or p.badges[tr.needs],"Milestone locked")
  if key=="Warden" then assert(p.puzzle,"Solve the vault first") end
  local tier=key=="Champion" and p.badges.Champion and math.min(12,(p.titleDefenses or 0)+1) or 0
  enemy=B.enemy(tr.team,tr.level+2*tier)
 end
 p.mount=nil
 local b=B.new(mode,{B.team("self",p.party,p.voxels,1),enemy},key)
 for _,v in enemy.units do p.seen[v.species]=true end
 b.zone=mode=="Wild" and key or nil;p.battle=b
 return "Encounter: "..enemy.units[1].species
end
function R.battle(p,cmd,a)
 local b=assert(p.battle,"No battle")
 assert(b.id==a.battle and b.turn==a.turn,"Turn expired")
 local action,itemHeal
 if cmd=="Move" then action={kind="move",move=a.id,target=2}
 elseif cmd=="Switch" then action={kind="switch",index=a.n}
 elseif cmd=="Flee" then assert(b.mode=="Wild","Cannot flee");B.sync(p,b.teams[1]);p.battle=nil;return "Escaped",{{kind="end",text="Escaped"}}
 elseif cmd=="Capture" then
  assert(b.mode=="Wild","Wild targets only");assert(a.id=="Prism" or a.id=="BrightPrism","Choose a prism")
  assert(P.count(p.voxels)<C.collectionLimit,"Storage full");P.item(p,a.id,-1)
  local u=B.active(b,2)
  local odds=.30+.48*(1-u.hp/P.stats(u).hp)+(u.status and .15 or 0)+(a.id=="BrightPrism" and .24 or 0)
  if math.random()<odds then
   B.sync(p,b.teams[1]);u.stage=0;u.prism=a.id;P.give(p,u);R.observe(p,u.species,os.time());p.battle=nil
   return u.species..(table.find(p.party,u.id) and " joined your party" or " went to storage"),{{kind="capture",from=1,to=2,item=a.id,text="Captured "..u.species}}
  end
  action={kind="pass"}
 elseif cmd=="BattleItem" then
  local u=assert(b.teams[1].units[a.n],"Invalid ally");R.use(p,u,a.id);action={kind="pass"}
  itemHeal={kind="heal",from=1,to=1,unit=u.id,hp=u.hp,item=a.id,text=a.id.." used on "..(u.nickname or u.species)}
 else error("Invalid battle command") end
 B.round(b,{action})
 if itemHeal then table.insert(b.events,1,itemHeal) end
 if cmd=="Capture" then table.insert(b.events,1,{kind="breakout",from=1,to=2,item=a.id,text="Broke free!"}) end
 if b.outcome then return R.finish(p,b),b.events end
 B.sync(p,b.teams[1])
 return "Turn "..b.turn,b.events
end
function R.use(p,v,item)
 if item=="Sprout" then assert(v.hp>0 and v.hp<P.stats(v).hp,"Already healthy or fainted");v.hp=math.min(P.stats(v).hp,v.hp+18)
 elseif item=="Revive" then assert(v.hp==0,"Requires fainted Voxel");v.hp=math.ceil(P.stats(v).hp/2)
 elseif item=="Salts" then assert(v.status,"No status to cure");v.status=nil
 else error("Cannot use item") end
 P.item(p,item,-1)
end
local messages={Heal="Your team is fully restored",Gather="Gathered 2 reeds",Breed="An egg is growing in the nursery",Hatch="Your egg hatched",Harvest="Harvest added to your bag",Plant="Seed planted",Equip="Charm equipped",Unequip="Charm returned to your bag",Mount="Mounted",Dismount="Dismounted",Learn="Move learned"}
function R.apply(p,cmd,a,now)
 if p.battle and cmd~="Setting" and cmd~="Effects" then return R.battle(p,cmd,a) end
 local id=a.id;local v=p.voxels[id or false]
 if cmd=="Heal" then for _,member in p.party do P.heal(p.voxels[member]) end
 elseif cmd=="Use" then R.use(p,assert(v),a.item)
 elseif cmd=="Equip" then assert(v and not v.held);P.item(p,"Charm",-1);v.held="Charm"
 elseif cmd=="Unequip" then assert(v and v.held);P.item(p,v.held,1);v.held=nil
 elseif cmd=="Favorite" then assert(v);v.favorite=not v.favorite
 elseif cmd=="Rename" then assert(v and a.filtered);v.nickname=a.filtered
 elseif cmd=="Release" then assert(a.confirm==id,"Confirm release");R.remove(p,id)
 elseif cmd=="Deposit" then local n=assert(table.find(p.party,id));assert(#p.party>1,"Last party member");assert(R.free(p,id));local healthy=false for _,u in p.party do if u~=id and p.voxels[u].hp>0 then healthy=true end end;assert(healthy,"Keep a healthy companion");table.remove(p.party,n)
 elseif cmd=="Withdraw" then assert(v and not table.find(p.party,id) and #p.party<C.partyLimit,"Party full or already present");table.insert(p.party,id)
 elseif cmd=="Lead" then local n=assert(table.find(p.party,id));table.remove(p.party,n);table.insert(p.party,1,id)
 elseif cmd=="SaveTeam" or cmd=="ApplyTeam" then
  assert(type(a.n)=="number" and a.n%1==0 and a.n>=1 and a.n<=3,"Choose a team slot")
  p.teamPresets=p.teamPresets or {}
  local key=tostring(a.n)
  if cmd=="SaveTeam" then
   p.teamPresets[key]=table.clone(p.party)
   return "Saved team "..key
  end
  assert(not p.mount,"Dismount to switch teams")
  local members=assert(p.teamPresets[key],"This team is empty")
  assert(#members>=1 and #members<=C.partyLimit,"Invalid team")
  local healthy=false
  for _,member in members do
   local candidate=assert(p.voxels[member],"A member left your collection. Save a new team in this slot.")
   healthy=healthy or candidate.hp>0
  end
  assert(healthy,"Choose a team with a healthy Voxel")
  p.party=table.clone(members)
  return "Team "..key.." is active"
 elseif cmd=="CollectionClaim" then
  local tier=a.n
  local variant=a.rare==true and "rare" or "standard"
  local levels=C.collectionRewards[variant]
  local target=type(tier)=="number" and levels[tier]
  assert(target,"Choose a collection milestone")
  local tracked=variant=="rare" and (p.rareCaught or {}) or p.caught
  assert(P.count(tracked)>=target,"Collection milestone not reached")
  p.collectionClaims=p.collectionClaims or {}
  local key=variant..tostring(tier)
  assert(not p.collectionClaims[key],"Already claimed")
  local coins=C.collectionRewards.coins[tier]
  p.collectionClaims[key]=true
  p.coins+=coins
  return "Collection milestone · "..coins.." coins"
 elseif cmd=="Learn" then
  assert(v);local index=table.find(C.species[v.species][9],a.move);assert(index and index<=v.level+1 and not table.find(v.moves,a.move),"Move unavailable")
  local slot=#v.moves<4 and #v.moves+1 or a.n;assert(type(slot)=="number" and slot>=1 and slot<=4 and slot%1==0,"Choose move to replace")
  if v.moves[slot] then v.pp[v.moves[slot]]=nil end
  v.moves[slot]=a.move;v.pp[a.move]=C.moves[a.move][6]
 elseif cmd=="Evolve" then local msg=R.evolve(p,assert(v));return msg,{{kind="evolve",text=v.species}}
 elseif cmd=="Buy" or cmd=="Sell" then
  local price=assert(C.items[id])[1];assert(price>0 and table.find(C.shops,id) or cmd=="Sell" and price>0,"Unavailable")
  if cmd=="Buy" then assert(p.coins>=price,"Insufficient coins");P.item(p,id,1);p.coins-=price else P.item(p,id,-1);p.coins+=math.floor(price/2) end
 elseif cmd=="Craft" then for k,n in assert(C.recipes[id]) do P.item(p,k,-n) end;P.item(p,id,1)
 elseif cmd=="Gather" then assert(now>=(p.gatherAt or 0),"Regrowing");P.item(p,"Reed",2);p.gatherAt=now+10
 elseif cmd=="ResearchClaim" then
  local report=R.research(p,now);assert(not report.claimed and report.count>=report.goal,"Document two different wild species today")
  p.fieldNotes.claimed=true;p.coins+=12
  if (p.bag.BrightPrism or 0)<C.stackLimit then P.item(p,"BrightPrism",1);return "Field notes filed · 12 coins and a bright prism" end
  return "Field notes filed · 12 coins"
 elseif cmd=="Quest" then
  assert(not p.quests.survey and C.canCompleteSurvey(P.count(p.caught),p.badges),C.surveyDescription())
  p.coins+=C.quest.reward;p.quests.survey=true
  return "Survey complete · "..C.quest.reward.." coins"
 elseif cmd=="Puzzle" then assert(p.badges.Trail,"Earn Trail badge");local lead=p.voxels[p.party[1]];assert(id==C.species[lead.species][11],"Match the lead companion's field skill");p.puzzle=true
 elseif cmd=="Breed" then
  local u=R.free(p,id);local mate=R.free(p,a.mate);assert(id~=a.mate and not p.egg and u.level>=2 and mate.level>=2,"Two distinct level 2+ parents required")
  p.egg={parents={id,a.mate},species=u.species,genes=math.max(u.genes,mate.genes),trait=mate.trait,ready=now+90}
 elseif cmd=="Hatch" then local e=assert(p.egg,"No egg");assert(now>=e.ready,"Egg is growing");local baby=P.voxel(e.species,1,e.genes);baby.trait=e.trait;P.give(p,baby);p.egg=nil
 elseif cmd=="Mount" then R.free(p,id);assert(p.travel.Ridge or C.species[v.species][10]=="Ground","Earn Trail badge");p.mount=id
 elseif cmd=="Dismount" then p.mount=nil
 elseif cmd=="Plant" then assert(not p.farm.ready,"Plot occupied");P.item(p,"Seed",-1);p.farm.ready=now+(p.helper and 20 or 50)
 elseif cmd=="Harvest" then assert(p.farm.ready and now>=p.farm.ready,"Crop is growing");P.item(p,"Sprout",p.helper and 4 or 2);P.item(p,"Seed",1);p.farm.ready=nil
 elseif cmd=="Helper" then if p.helper==id then p.helper=nil else R.free(p,id);p.helper=id end
 elseif cmd=="Place" then assert(type(a.n)=="number" and a.n%1==0 and a.n>=1 and a.n<=9 and not p.furniture[tostring(a.n)],"Choose empty tile");P.item(p,"Stool",-1);p.furniture[tostring(a.n)]="Stool"
 elseif cmd=="Lift" then local k=tostring(a.n);assert(p.furniture[k],"Empty tile");P.item(p,"Stool",1);p.furniture[k]=nil
 elseif cmd=="Setting" then
  assert(table.find({"sound","motion"},a.id),"Unknown preference")
  p.settings[a.id]=p.settings[a.id]==false
 elseif cmd=="Effects" then p.settings.effects=not p.settings.effects
 else error("Unknown command") end
 if cmd=="Craft" then return "Crafted "..id end
 if cmd=="Buy" then return "Added "..id.." to your bag" end
 if cmd=="Sell" then return "Sold "..id end
 return messages[cmd] or cmd.." complete"
end
return R
