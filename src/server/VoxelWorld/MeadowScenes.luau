local ProfileSnapshot = require(script.Parent.ProfileSnapshot)
-- Replicate the public, visible portion of a server-resolved battle to nearby clients.
local Players = game:GetService("Players")
local Profiles = require(script.Parent.Profiles)
local CreatureModels = require(script.Parent.CreatureModels)
local Scenes = {}
local active, solo, snapshotTimes = {}, {}, {}
local broadcast,care
local RANGE = 170

local function body(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

local function visibleBattle(source,privateSlot)
	local out = {id=source.id, mode=source.mode, key=source.key, turn=source.turn, outcome=source.outcome, teams={}}
	for index, original in source.teams do
		if index==privateSlot then out.teams[index]=ProfileSnapshot.team(original);continue end
		local team = {side=original.side, active=original.active, units={}}
		for i, unit in original.units do
			if i == original.active then
				team.units[i] = {id=unit.id, species=unit.species, nickname=unit.nickname, level=unit.level,
					hp=unit.hp, maxHP=Profiles.stats(unit).hp, genes=unit.genes, rare=unit.rare, status=unit.status}
			else
				team.units[i] = {}
			end
		end
		out.teams[index] = team
	end
	return out
end

function Scenes.viewFor(battle,slot)
	local out=visibleBattle(battle,slot)
	out.deadline=battle.deadline;out.weather=battle.weather;out.field=battle.field
	return out
end

local function location(player, mark)
	local root = body(player)
	if not root then return end
	local look = root.CFrame.LookVector
	look = Vector3.new(look.X,0,look.Z)
	if look.Magnitude < .1 then look=Vector3.zAxis else look=look.Unit end
	local start = root.Position
	local destination = mark or (start+look*9)
	local d = Vector3.new(destination.X-start.X,0,destination.Z-start.Z)
	local forward = d.Magnitude>.5 and d.Unit or look
	local side = forward:Cross(Vector3.yAxis)
	local ray = RaycastParams.new()
	ray.RespectCanCollide = true
	local omit, positions = {}, {}
	for _,p in Players:GetPlayers() do
		if p.Character then table.insert(omit,p.Character) end
		local part=body(p)
		if part then table.insert(positions,part.Position) end
	end
	ray.FilterDescendantsInstances = omit
	local function floorAt(v)
		local h=workspace:Raycast(v+Vector3.yAxis*5,-Vector3.yAxis*19,ray)
		return h and h.Position.Y
	end
	local axis,center,lowest
	for _,sign in {1,-1} do
		local trial=(forward*.46+side*(sign*.89)).Unit
		local rival=destination+side*(sign*3.35)
		local middle=rival-trial*4.5
		local ally=middle-trial*4.5
		local nearY,midY,farY=floorAt(ally),floorAt(middle),floorAt(rival)
		local score=nearY and midY and farY and (math.abs(nearY-midY)+math.abs(farY-midY)) or 100
		for _,position in positions do
			local gap=Vector2.new(ally.X-position.X,ally.Z-position.Z).Magnitude
			score+=math.max(0,5-gap)*5
		end
		if not lowest or score<lowest then lowest,axis,center=score,trial,middle end
	end
	local hit = workspace:Raycast(center+Vector3.yAxis*4, -Vector3.yAxis*16, ray)
	return hit and hit.Position or Vector3.new(center.X,start.Y-3,center.Z),axis
end

local function visibleAt(scene, key, position)
	return scene.slots[key]~=nil or (position and (position-scene.origin).Magnitude < RANGE)
end
local function near(scene, player)
	local part=body(player)
	return visibleAt(scene,tostring(player.UserId),part and part.Position)
end

local function packet(scene, kind, before, events, message)
	return {kind=kind, id=scene.battle.id, origin=scene.origin, axis=scene.axis, battle=scene.battle,
		before=before, events=events or {}, result=message, owners=scene.owners, participantSlots=scene.slots,
		encounterId=scene.encounter, seq=scene.seq, at=workspace:GetServerTimeNow()}
end

local function prepareTeams(scene, player, before)
 for i,team in scene.battle.teams do
  local unit = team.units[team.active]
  local prior = before and before.teams[i]
  local oldUnit = prior and prior.units[prior.active]
  if unit and (not oldUnit or oldUnit.species ~= unit.species) then
   CreatureModels.provide(player, unit.species)
  end
 end
end

local function send(scene, kind, before, events, message)
	scene.seq+=1
	local data=packet(scene,kind,before,events,message)
	for _,viewer in Players:GetPlayers() do
		if near(scene,viewer) or (kind=="end" and scene.viewers[viewer]) then
			if kind~="end" then prepareTeams(scene,viewer,scene.viewers[viewer] and before or nil) end
			if not scene.viewers[viewer] and kind=="round" then
				local intro=table.clone(data)
				intro.kind="stage";intro.seq-=1;intro.battle=before;intro.before=nil;intro.events={}
				broadcast:FireClient(viewer,intro)
			end
			scene.viewers[viewer]=true
			broadcast:FireClient(viewer,data)
		end
	end
end

function Scenes.snapshotFor(player, version)
	local now = os.clock()
	local retryAfter = (snapshotTimes[player] or 0) - now
	if retryAfter > 0 then
		if version == 2 then return {retryAfter = retryAfter} end
		return {}
	end
	snapshotTimes[player] = now + .5
	local list={}
	for _,s in active do
		if near(s,player) then prepareTeams(s,player);table.insert(list,packet(s,"stage"));s.viewers[player]=true end
	end
	return list
end

function Scenes.init(api)
	broadcast=Instance.new("RemoteEvent");broadcast.Name="Presentation";broadcast.Parent=api
	care=Instance.new("RemoteEvent");care.Name="FieldCare";care.Parent=api
	local request=Instance.new("RemoteFunction");request.Name="SceneSnapshot";request.Parent=api
	request.OnServerInvoke=function(player, version)
		return Scenes.snapshotFor(player, version)
	end
end

function Scenes.care(player,action,mark,details)
	local root=body(player)
	if not root then return end
	local companion=player.Character:FindFirstChild("FieldCompanion")
	local point=mark and (mark.Position+Vector3.yAxis*1.3) or (companion and companion:FindFirstChildWhichIsA("BasePart",true) and companion:GetPivot().Position) or root.Position
	if mark and action=="hatch" then
		for _,v in mark:GetDescendants() do
			if v:GetAttribute("ServiceRole")=="EggSeat" and (v:IsA("BasePart") or v:IsA("Attachment")) then
				point=(v:IsA("Attachment") and v.WorldPosition or v.Position)+Vector3.yAxis*.46
				break
			end
		end
	end
	local service=mark and action=="heal"
	local hand=player.Character:FindFirstChild("RightHand") or player.Character:FindFirstChild("Right Arm") or root
	local data={userId=player.UserId,at=workspace:GetServerTimeNow(),hand=hand.Position,
		stationId=mark and mark:GetAttribute("StationId"),station=mark,count=math.clamp(tonumber(details and details.partyCount) or 1,1,6)}
	for _,viewer in Players:GetPlayers() do
		local other=body(viewer)
		if viewer==player or (other and (other.Position-point).Magnitude<82) then care:FireClient(viewer,service and "infirmary" or action,point,data) end
	end
end

function Scenes.start(battle, player, members, target, encounter)
	if not battle or active[battle.id] then return end
	local origin,axis=location(player,target)
	if not origin then return end
	local s={battle=visibleBattle(battle),origin=origin,axis=axis,encounter=encounter,slots={},owners={},seq=0,viewers={}}
	for p,slot in members do
		s.slots[tostring(p.UserId)]=slot
		s.owners[slot]=p.UserId
	end
	active[battle.id]=s
	if battle.mode=="Trainer" or battle.mode=="Wild" then solo[player]=battle.id;s.soloOwner=player end
	send(s,"stage")
end

function Scenes.round(battle, events, message)
	local s=active[battle.id]
	if not s then return end
	local before=s.battle
	s.battle=visibleBattle(battle)
	send(s,"round",before,events,message)
end

function Scenes.finish(id, message)
	local s=active[id]
	if not s then return end
	send(s,"end",nil,nil,message)
	active[id]=nil
	if s.soloOwner and solo[s.soloOwner]==id then solo[s.soloOwner]=nil end
end

function Scenes.reconcile(player,battle)
	local id=solo[player]
	if id and (not battle or id~=battle.id) then Scenes.finish(id) end
	if battle then
		local s=active[battle.id]
		if not s then Scenes.start(battle,player,{[player]=1})
		elseif battle.turn>s.battle.turn then Scenes.round(battle,battle.events) end
	end
end

function Scenes.updateAudience()
	if not next(active) then return end
	for _,p in Players:GetPlayers() do
		local part=body(p)
		local position=part and part.Position
		local key=tostring(p.UserId)
		for _,s in active do
			if visibleAt(s,key,position) then
				if not s.viewers[p] then
					prepareTeams(s,p)
					s.viewers[p]=true
					s.seq+=1
					broadcast:FireClient(p,packet(s,"stage"))
				end
			elseif s.viewers[p] then
				s.viewers[p]=nil
				s.seq+=1
				local left=packet(s,"end")
				left.outOfRange=true
				broadcast:FireClient(p,left)
			end
		end
	end
end

function Scenes.memberLeft(id,player)
	local s=active[id]
	if not s then return end
	local key=tostring(player.UserId)
	local slot=s.slots[key]
	s.slots[key]=nil
	if slot then s.owners[slot]=0 end
	s.seq+=1
	s.viewers[player]=nil
	if player.Parent==Players then broadcast:FireClient(player,packet(s,"end")) end
end

function Scenes.leave(player)
	local id=solo[player]
	if id then Scenes.finish(id) end
	snapshotTimes[player]=nil
	for _,s in active do s.viewers[player]=nil end
end

return Scenes
