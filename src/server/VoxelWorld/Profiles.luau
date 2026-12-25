local updateStoredValue = require(script.Parent.UpdateStoredValue)
local C=require(script.Parent.Content)
local H=game:GetService("HttpService")
local P={}
function P.copy(t)
 if type(t)~="table" then return t end
 local n={} for k,v in t do n[k]=P.copy(v) end return n
end
function P.count(t) local n=0 for _ in t do n+=1 end return n end
function P.guid() return H:GenerateGUID(false) end
function P.stats(v)
 local s=C.species[v.species]
 return {hp=s[3]+3*v.level+v.genes,atk=s[4]+v.level+v.genes+(v.trait=="Bold" and 1 or 0),def=s[5]+v.level+(v.trait=="Patient" and 1 or 0),sp=s[6]+v.level+v.genes+(v.trait=="Bright" and 1 or 0),speed=s[7]+v.level}
end
function P.heal(v)
 v.hp=P.stats(v).hp;v.status=nil;v.stage=0;v.pp={}
 for _,id in v.moves do v.pp[id]=C.moves[id][6] end
end
-- Preserve learned move order and spent PP when expanding older two-move decks.
local function completeMoves(v)
 v.moves=v.moves or {}
 v.pp=v.pp or {}
 for _,move in C.species[v.species][9] do
  if #v.moves>=4 then break end
  if not table.find(v.moves,move) then
   table.insert(v.moves,move)
   v.pp[move]=C.moves[move][6]
  end
 end
end
function P.voxel(species,level,genes)
 local s=assert(C.species[species])
 local v={id=P.guid(),species=species,level=level,xp=0,genes=genes or math.random(0,3),trait=({"Bold","Patient","Bright"})[math.random(3)],ability=s[8],moves={},history={},friendship=0}
 if C.secondaryAbility[species] and math.random(3)==1 then v.ability=C.secondaryAbility[species] end
 completeMoves(v);P.heal(v);return v
end
function P.record(p,v)
 p.seen[v.species]=true
 p.caught[v.species]=true
 if v.rare then
  p.rareCaught=p.rareCaught or {}
  p.rareCaught[v.species]=true
 end
end
function P.give(p,v)
 assert(P.count(p.voxels)<C.collectionLimit,"Collection full")
 p.voxels[v.id]=v;P.record(p,v)
 if #p.party<C.partyLimit then table.insert(p.party,v.id) end
end
function P.item(p,id,amount)
 assert(C.items[id],"Unknown item")
 local after=(p.bag[id] or 0)+amount
 assert(after>=0,"Missing "..id);assert(after<=C.stackLimit,"Stack full: "..id)
 p.bag[id]=after
end
function P.xp(v,amount)
 v.xp+=amount;v.friendship+=1
 while v.xp>=v.level*12 and v.level<100 do
  v.xp-=v.level*12;v.level+=1;v.hp=math.min(P.stats(v).hp,v.hp+4)
  local m=C.species[v.species][9][v.level+1]
  if m and #v.moves<4 and not table.find(v.moves,m) then table.insert(v.moves,m);v.pp[m]=C.moves[m][6] end
 end
end
function P.migrate(old)
 assert(type(old)=="table","Choose a starter first")
 if old.version==2 then
  assert(type(old.rev)=="number" and old.voxels[old.starterId],"Invalid profile")
  old.rareCaught=old.rareCaught or {}
  for _,v in old.voxels do
   completeMoves(v)
   if v.rare then old.rareCaught[v.species]=true end
  end
  if old.battle then
   for _,team in old.battle.teams do for _,v in team.units do completeMoves(v) end end
  end
  return old
 end
 assert(old.version==1 and old.voxels[old.starterId] and #old.party>0,"Unsupported profile")
 local p=P.copy(old)
 p.version=2;p.rev=0;p.coins=50;p.bag={Prism=8,Sprout=4,Seed=2};p.seen={};p.caught={};p.badges={};p.travel={Meadow=true};p.settings={effects=true};p.farm={};p.furniture={};p.quests={};p.origin=p.voxels[p.starterId].species
 for id,legacy in p.voxels do
  local v=P.voxel(legacy.species,legacy.level or 1)
  for k,value in legacy do if k~="moves" or #value>0 then v[k]=value end end
  v.id=id;completeMoves(v);P.heal(v);p.voxels[id]=v;P.record(p,v)
 end
 return p
end
function P.open(store,key,token)
 local result=updateStoredValue(store,key,function(old)
  if not old then return nil end
  local p=P.migrate(old);p.session=token;p.mount=nil
  if p.battle then p.battle.deadline=os.time()+60 end
  return p
 end)
 assert(result and result.session==token,"Profile unavailable");return result
end
-- A precomputed next revision is retried verbatim, including random rewards.
function P.commit(store,key,old,nextProfile,op)
 -- deferred saves carry a live revision ahead of the stored one; never move it backwards
 nextProfile.rev=math.max(nextProfile.rev or 0,old.rev+1);nextProfile.lastOp=op
 local saved=updateStoredValue(store,key,function(current)
  if not current or current.session~=old.session then return nil end
  if current.lastOp==op then return current end
  if current.rev~=old.rev then return nil end
  return nextProfile
 end)
 if not saved or saved.lastOp~=op then error("Session changed; rejoin",0) end
 return saved
end
return P
