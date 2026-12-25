-- Routes BattleApi and SatchelApi intents to the current session.
return function(context)
 local Battle,Satchel=context.battleApi,context.satchelApi
 local battle,isPlaying,getState=context.battle,context.isPlaying,context.getState
 local node,open,back,close=context.node,context.open,context.back,context.close
 local round,request,notify=context.round,context.request,context.notify
 local units,battleSubmitMove,battleOpenSatchel=context.units,context.submitMove,context.openSatchel
 -- New Battle HUD -> the game's existing battle commands
 Battle.OnCommand:Connect(function(cmd)
  local b=battle();if not b or isPlaying() or getState().submitted then return end
  if cmd=="Fight" then if not node() then open("Moves") end
  elseif cmd=="Bag" then
   if getState().match then notify("Items are unavailable in multiplayer battles") else battleOpenSatchel() end
  elseif cmd=="Voxels" then Battle.ShowReserve()
  elseif cmd=="Run" then
   if getState().match then
    open("Confirm",nil,{title="Leave battle?",description="Forfeit this match and return to the field.",doIt=function() round("Flee",{},close) end})
   elseif b.mode=="Wild" then round("Flee",{},close)
   else notify("Finish this trainer battle to leave") end
  end
 end)
 Battle.OnMove:Connect(function(_,move)
  if not battle() or isPlaying() or getState().submitted then return end
  if move and move.id then battleSubmitMove(move.id) end
 end)
 Battle.OnBack:Connect(function() if node() and node().name=="Moves" then back() end end)
 Battle.OnSwitch:Connect(function(index,v)
  if not battle() or isPlaying() or getState().submitted then Battle.HideReserve();return end
  local party=units()
  local target=party[index]
  if target and (target.hp or 0)<=0 then notify("That Voxel has fainted","warning");return end
  Battle.HideReserve()
  round("Switch",{n=index},close)
 end)
 Battle.OnReserveBack:Connect(function() Battle.HideReserve() end)
 Satchel.OnUse:Connect(function(id,target)
  local b=battle()
  local n=tonumber(tostring(target):match("%d+")) or 1
  if not b then -- field satchel: the same commands the old bag page sent
   local v=context.getSatchelTarget(n)
   if not getState() or not v then Satchel.Close();return end
   Satchel.Close()
   if id=="Charm" then request("Equip",{id=v.id})
   elseif id=="Shard" then request("Evolve",{id=v.id})
   else request("Use",{id=v.id,item=id}) end
   return
  end
  if isPlaying() or getState().submitted then Satchel.Close();return end
  Satchel.Close()
  if id=="Prism" or id=="BrightPrism" then
   if b.mode~="Wild" then notify("Prisms only work on wild Voxels","warning");return end
   round("Capture",{id=id},close)
  else
   round("BattleItem",{id=id,n=n},close)
  end
 end)
 
 
end
