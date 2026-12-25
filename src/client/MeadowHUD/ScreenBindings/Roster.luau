local RS=game:GetService("ReplicatedStorage")
local function connect(context)
local content,HudActors,cap,voxelEntry=context.content,context.actors,context.cap,context.voxelEntry
local request,notify,open=context.request,context.notify,context.open
-- Your Voxels + Partner Dossier windows: real party in, the game's own party commands out
local Voxels=require(RS:WaitForChild("VoxelHud"):WaitForChild("VoxelsApi"))
local voxelModels={}
local function voxelModel(species)
 voxelModels[species]=voxelModels[species] or function(host)
  local vf=Instance.new("ViewportFrame");vf.Name="Model";vf.BackgroundTransparency=1;vf.Size=UDim2.fromScale(1,1);vf.ZIndex=host.ZIndex
  vf.Ambient=Color3.fromRGB(200,196,214);vf.LightColor=Color3.fromRGB(255,244,226);vf.LightDirection=Vector3.new(-.6,-.9,-.75);vf.Parent=host
  HudActors.preview(vf,species,{pose="portrait"})
 end
 return voxelModels[species]
end
local function evolveNote(v)
 local e=content.evolution[v.species];if not e then return nil end
 local rule,need,p=e[1],e[2],context.getState().p
 return rule=="level" and v.level<need and ("At level "..need)
  or rule=="friendship" and (v.friendship or 0)<need and (need.." friendship")
  or rule=="item" and (p.bag[need] or 0)==0 and ("Needs "..need)
  or rule=="trade" and not v.traded and "After trading" or nil
end
local function pushVoxels()
 local state=context.getState()
 if not state or context.battle() then return end
 local list={}
 for i,id in state.p.party do
  local v=state.p.voxels[id]
  if v and i<=5 then
   local info=content.species[v.species]
   local e=voxelEntry(v)
   e.model=voxelModel(v.species)
   e.nature=v.trait and cap(v.trait) or nil
   e.skill=info and info[11] or nil
   e.evolveNote=evolveNote(v)
   table.insert(list,e)
  end
 end
 Voxels.SetParty(list,1)
end
local function openVoxels(id)
 if not context.prepareOpen() then return end
 local state=context.getState()
 pushVoxels()
 if id then for i,pid in state.p.party do if pid==id then Voxels.State.selected=i end end end
 Voxels.Open()
end
local function closeVoxels() Voxels.CloseDossier();Voxels.Close() end
Voxels.OnAction:Connect(function(action,_,v)
 local state=context.getState()
 if not state or context.battle() or context.isPlaying() or not v then return end
 local id=v.id;local u=state.p.voxels[id];if not u then return end
 if action=="SendOut" then closeVoxels();request("Deploy",{id=id})
 elseif action=="PartyLeader" then request("Lead",{id=id})
 elseif action=="Favorite" then request("Favorite",{id=id})
 elseif action=="Ride" then closeVoxels();if state.p.mount==id then request("Dismount") else request("Mount",{id=id}) end
 elseif action=="Evolve" then local why=evolveNote(u);if why then notify(why,"warning") else request("Evolve",{id=id}) end
 elseif action=="LearnMove" then closeVoxels();open("Learn",nil,{id=id})
 elseif action=="Rename" then closeVoxels();open("Rename",nil,{id=id,draft=u.nickname or u.species})
 elseif action=="TeamOrder" then notify("Team order is coming soon")
 end
end)


return {open=openVoxels,refresh=pushVoxels,api=Voxels}
end
return connect 
