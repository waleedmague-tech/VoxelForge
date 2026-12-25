return function(context,b,menu)
 local Battle=context.api
 local voxelEntry,moveList=context.voxelEntry,context.moveList
 local state=context.state
 local own=context.slot;local team=b.teams[own]
 if not team then Battle.Hide();return false end
 local rival
 for j,t in b.teams do
  if t.side~=team.side and (not rival or t.units[t.active].hp>0) then rival=j;if t.units[t.active].hp>0 then break end end
 end
 Battle.SetTurn(b.turn)
 local av=team.units[team.active]
 if av and av.species then Battle.SetAlly(voxelEntry(av)) end
 if rival then
  local rv=b.teams[rival].units[b.teams[rival].active]
  if rv and rv.species then Battle.SetEnemy(voxelEntry(rv,{tag=b.mode=="Wild" and "Wild" or "Trainer"})) end
 end
 local party,active=context.units()
 local list={}
 for i,v in party do if i>5 then break end table.insert(list,voxelEntry(v)) end
 Battle.SetParty(list,active)
 Battle.SetMoves(moveList(av))
 local playing=context.playing
 Battle.SetCanAct(not playing and not state.submitted)
 if menu and menu.name=="Moves" then Battle.ShowMoves() else Battle.ShowCommands() end
 Battle.Show()
 if playing or state.submitted then
  local label=context.caption
  if not label or label=="" then label=state.submitted and "Waiting for the other trainer…" or "Resolving the turn…" end
  context.showCaption(label)
 end
 return true
end
