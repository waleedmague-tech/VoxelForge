local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
if not Run:IsStudio() then local lab=workspace:FindFirstChild("FoxVFXLab");if lab then lab:Destroy() end;return end
local root=game:GetService("ServerScriptService"):WaitForChild("VoxelWorld")
local Sessions=require(root.Sessions)
local Profiles=require(root.Profiles)
local Content=require(root.Content)
local Battle=require(root.Battle)
local Rules=require(root.Rules)
local Scenes=require(root.MeadowScenes)
local originalBattle=Rules.battle
local function restorePractice(battle,profile)
 for _,team in battle.teams do
  for _,unit in team.units do
   unit.hp=Profiles.stats(unit).hp
   unit.status=nil
   -- keep unit.stage: Brace's defense level (max +3) must survive the refill so the HUD chip can be tested
   -- practice Fox knows every Fox move (Mend, Gust too) so each move's VFX can be tested
   if unit.species=="Fox" and team==battle.teams[1] then
    for _,extra in {"Gust","Mend"} do if not table.find(unit.moves,extra) then table.insert(unit.moves,extra) end end
   end
   for _,move in unit.moves do
    if Content.moves[move] then unit.pp[move]=Content.moves[move][6] end
   end
  end
 end
 Battle.sync(profile,battle.teams[1])
end
Rules.battle=function(profile,cmd,args)
 local battle=profile.battle
 if not battle or battle.key~="VFXTest" then return originalBattle(profile,cmd,args) end
 restorePractice(battle,profile)
 local result=table.pack(pcall(originalBattle,profile,cmd,args))
 if profile.battle==battle then restorePractice(battle,profile) end
 if not result[1] then error(result[2],0) end
 return table.unpack(result,2,result.n)
end
---------------------------------------------------------------- MOVE LAB (2026-12-01): admin-only picker to test every move on every species
-- Studio + admin only. "species" restarts the practice fight with your creature turned into that species;
-- "move" teaches the active creature any move (full PP) so the client can use it right away.
local ADMINS={[0]=true} -- add admin UserIds here (the game's group owner/officers rank 250+ also count)
local function isAdmin(player)
 if not Run:IsStudio() then return false end
 if ADMINS[player.UserId] or player.UserId==game.CreatorId then return true end
 if game.CreatorType==Enum.CreatorType.Group then
  local ok,rank=pcall(function() return player:GetRankInGroup(game.CreatorId) end)
  if ok and rank>=250 then return true end
 end
 return game.CreatorId==0 -- unpublished local place
end
local labSpecies={} -- [player] = species chosen in the Move Lab
local function setSpecies(battle,species)
 local unit=battle.teams[1].units[battle.teams[1].active or 1] or battle.teams[1].units[1]
 if not unit or not species then return end
 unit.species=species
 local def=Content.creatureDefinitions[species]
 local moves={}
 for _,entry in (def and def.Learnset or {}) do
  local m=type(entry)=="table" and (entry.Move or entry.move or entry[2] or entry[1]) or entry
  if type(m)=="string" and Content.moves[m] and not table.find(moves,m) then table.insert(moves,m) end
 end
 if not table.find(moves,"Rush") then table.insert(moves,1,"Rush") end
 unit.moves=moves;unit.pp={}
 for _,m in moves do unit.pp[m]=Content.moves[m][6] end
end
local priorLab=RS:FindFirstChild("MoveLab");if priorLab then priorLab:Destroy() end
local lab=Instance.new("RemoteFunction");lab.Name="MoveLab";lab.Parent=RS
local Players=game:GetService("Players")
local function flag(player) player:SetAttribute("VW_admin",isAdmin(player) or nil) end
Players.PlayerAdded:Connect(flag);for _,p in Players:GetPlayers() do flag(p) end
local startFight -- set below
lab.OnServerInvoke=function(player,args)
 if not isAdmin(player) then return {error="Admins only"} end
 args=type(args)=="table" and args or {}
 if args.action=="list" then
  local species,moves={},{}
  for k in Content.creatureDefinitions do table.insert(species,k) end
  for k in Content.moves do if k~="Struggle" then table.insert(moves,k) end end
  table.sort(species);table.sort(moves)
  return {species=species,moves=moves,current=labSpecies[player] or "Fox"}
 end
 local entry=Sessions.entries[player]
 if not entry or not entry.p then return {error="No profile"} end
 if args.action=="species" then
  if type(args.species)~="string" or not Content.creatureDefinitions[args.species] then return {error="Unknown species"} end
  labSpecies[player]=args.species
  local b=entry.p.battle
  if b and b.key=="VFXTest" then
   local id=b.id
   local ok,err=pcall(function() Sessions.change(player,function(profile) profile.battle=nil;return "Lab reset" end,entry.p.rev) end)
   if not ok then return {error="Could not end the fight: "..tostring(err)} end
   pcall(Scenes.finish,id,"")
   task.wait(.4)
  end
  return startFight(player)
 elseif args.action=="move" then
  local m=args.move
  if type(m)~="string" or not Content.moves[m] or m=="Struggle" then return {error="Unknown move"} end
  local b=entry.p.battle
  if not b or b.key~="VFXTest" then return {error="Start a practice fight first"} end
  local ok,err=pcall(function()
   Sessions.change(player,function(profile)
    local battle=profile.battle
    local team=battle.teams[1]
    local unit=team.units[team.active or 1] or team.units[1]
    if not table.find(unit.moves,m) then table.insert(unit.moves,1,m) end
    unit.pp[m]=Content.moves[m][6]
    return "Lab move "..m
   end,entry.p.rev)
  end)
  if not ok then return {error=tostring(err)} end
  return {ok=true}
 end
 return {error="Unknown action"}
end
local prior=RS:FindFirstChild("FoxVFXLabStart")
if prior then prior:Destroy() end
local start=Instance.new("RemoteFunction");start.Name="FoxVFXLabStart";start.Parent=RS
local prompt=workspace:WaitForChild("FoxVFXLab"):WaitForChild("PracticePad"):WaitForChild("PracticePrompt")
startFight=function(player)
 local entry=Sessions.entries[player]
 if not Run:IsStudio() then return {error="Studio only"} end
 if not entry or not entry.p or not entry.sandbox then return {error="Enter the isolated QA profile first"} end
 if entry.busy then return {error="Please wait for the profile"} end
 if entry.p.battle then return {error="Finish the current battle first"} end
 local ok,message=pcall(function()
  return Sessions.change(player,function(profile)
   assert(not profile.battle,"Already battling")
   local text=Rules.start(profile,"Wild","Meadow",{species="Brookfin",level=1})
   profile.battle.key="VFXTest"
   if labSpecies[player] and labSpecies[player]~="Fox" then setSpecies(profile.battle,labSpecies[player]) end -- Move Lab species
   restorePractice(profile.battle,profile) -- all Fox moves (Gust, Mend too) pickable from turn 1
   return text
  end,entry.p.rev)
 end)
 if not ok then warn("[Fox VFX Lab] Could not start test fight: "..tostring(message));return {error=tostring(message)} end
 entry=Sessions.entries[player]
 if entry and entry.p and entry.p.battle then Scenes.start(entry.p.battle,player,{[player]=1},prompt.Parent.Position) end
 -- practice arena flag: the client hides captions and notices while it is set; cleared when the fight ends (win, flee)
 player:SetAttribute("VW_practice",true)
 task.spawn(function()
  while player.Parent do
   local e=Sessions.entries[player]
   local b=e and e.p and e.p.battle
   if not b or b.key~="VFXTest" then break end
   task.wait(.5)
  end
  player:SetAttribute("VW_practice",nil)
 end)
 return {message=message}
end
start.OnServerInvoke=function(player) return startFight(player) end
---------------------------------------------------------------- SPEED BOOTS (2026-12-01): Studio + admin only dev tool
do
 local boots = game:GetService("ServerStorage"):FindFirstChild("DevTools") and game:GetService("ServerStorage").DevTools:FindFirstChild("Speed Boots")
 local function give(player)
  if not boots or not isAdmin(player) then return end
  local function toBackpack()
   local bp = player:WaitForChild("Backpack", 10)
   if bp and not bp:FindFirstChild(boots.Name) and not (player.Character and player.Character:FindFirstChild(boots.Name)) then boots:Clone().Parent = bp end
  end
  player.CharacterAdded:Connect(function() task.wait(.5); toBackpack() end)
  if player.Character then toBackpack() end
 end
 Players.PlayerAdded:Connect(give); for _, p in Players:GetPlayers() do task.spawn(give, p) end
end
