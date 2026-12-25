local RS=game:GetService("ReplicatedStorage")
local function connect(context)
local request,open=context.request,context.open
local content=context.content
-- Survey Board + Homestead windows: game state in, the game's own commands out (logic mirrors MeadowActivities)
local Survey=require(RS:WaitForChild("VoxelHud"):WaitForChild("SurveyApi"))
local Home=require(RS:WaitForChild("VoxelHud"):WaitForChild("HomesteadApi"))
local function nCount(t) local n=0;for _,v in t or {} do if v then n+=1 end end;return n end
local function canTravel(home) local p=context.getState().p;return not p.mount and not context.battle() and (home or (p.travel and p.travel.Meadow)) end
local function pushSurvey()
 local state=context.getState()
 if not state then return end
 local p,r=state.p,state.research or {count=0,goal=2}
 local at=context.near("Quest");local rows={};local caught=nCount(p.caught)
 local quest=content.quest
 local badge=content.trainers[quest.trainer].badge
 local condition=content.surveyDescription().."."
 local eligible=at and content.canCompleteSurvey(caught,p.badges)
 if not at then table.insert(rows,{id="travel",icon="map",title="Travel to Meadow",note="In Meadow village, interact with the survey board to use it."..(p.mount and " Dismount to travel." or ""),enabled=canTravel(false)}) end
 if not r.claimed then table.insert(rows,{id="notes",icon="notes",title="File Notes",note="Earn 12 coins and a Bright Prism.",enabled=at and r.count>=r.goal})
 else table.insert(rows,{id="notes",icon="notes",title="Notes Filed",note="Your daily reward has been collected.",done=true}) end
 if not p.quests.survey then table.insert(rows,{id="survey",icon="badge",title="Complete the Survey",note=condition,enabled=eligible})
 else table.insert(rows,{id="survey",icon="badge",title="Survey Completed",note="Your field survey is recorded.",done=true}) end
 Survey.SetProgress(r.count,r.goal);Survey.SetTasks(rows)
 -- Notes: today's documented species and catches so far
 local notes={}
 for sp in (p.fieldNotes and p.fieldNotes.species) or {} do
  if #notes<r.count then table.insert(notes,{id="note",icon="notes",title=sp.." documented",note="Logged in today's field notes.",done=true}) end
 end
 for k=#notes+1,r.goal do table.insert(notes,{id="note",icon="notes",title="Undocumented",note="Meet a new wild species to log it.",enabled=false}) end
 table.insert(notes,{id="caught",icon="badge",title="Species caught: "..math.min(caught,quest.species).." / "..quest.species,note="Catch "..content.surveySpeciesText().." different species for the survey.",done=caught>=quest.species,enabled=false})
 Survey.SetPage("Notes",notes)
 -- Rewards: what each task pays, and whether it can be claimed now
 Survey.SetPage("Rewards",{
  r.claimed and {id="notes",icon="notes",title="Daily Notes: Collected",note="12 coins and a Bright Prism. Back tomorrow!",done=true}
   or {id="notes",icon="notes",title="Daily Notes Reward",note="12 coins + Bright Prism. "..(r.count>=r.goal and (at and "Ready! Click to claim." or "Claim it at the survey board.") or (r.count.." / "..r.goal.." species documented today.")),enabled=at and r.count>=r.goal},
  p.quests.survey and {id="survey",icon="badge",title="Survey: Collected",note=quest.reward.." coins earned.",done=true}
   or {id="survey",icon="badge",title="Survey Reward: "..quest.reward.." coins",note=condition,enabled=eligible},
  {id="badge",icon="map",title=badge.." Badge"..(p.badges[badge] and ": Earned" or ""),note=p.badges[badge] and "You defeated "..quest.trainer.."." or "Defeat "..quest.trainer.." to earn it.",done=p.badges[badge]==true,enabled=false},
 })
end
local function pushHome()
 local state=context.getState()
 if not state then return end
 local p=state.p;local at=context.near("Home")
 local left=p.farm.ready and p.farm.ready-os.time()
 Home.SetStatus(not left and "Your garden bed is empty.\nStart planting to grow your first crops!" or left<=0 and "Your crop is ready to harvest!" or ("Your crop is growing.\nReady in "..left.." seconds."))
 local rows={}
 rows[1]=at and {id="none",title="You're Home",note="Plant, harvest and manage helpers here.",enabled=false} or {id="travel",title="Travel Home",note="Return to your homestead and manage your garden."..(p.mount and " Dismount to travel." or ""),enabled=canTravel(true)}
 if left then rows[2]={id="harvest",title="Harvest",note=left<=0 and "Collect the sprout from your garden." or "Growing at your plot.",enabled=at and left<=0}
 else rows[2]={id="plant",title="Plant a Seed",note=(p.bag.Seed or 0).." seed"..((p.bag.Seed or 0)==1 and "" or "s").." in your bag. Plant one to start growing.",enabled=at and (p.bag.Seed or 0)>0} end
 rows[3]={id="helper",title="Choose a Helper",note=p.helper and "Select your current helper to return it." or "Assign a Voxel to help with your garden."}
 rows[4]={id="stools",title="Arrange Stools",note="Place stools in your garden ("..(p.bag.Stool or 0).." available)."}
 Home.SetRows(rows)
end
local function closeBoards() if Survey.State.open then Survey.Close() end;if Home.State.open then Home.Close() end end
local function openSurvey() if context.prepareOpen() then pushSurvey();Survey.Open() end end
local function openHome() if context.prepareOpen() then pushHome();Home.Open() end end
local function refreshBoards() if Survey.State.open then pushSurvey() end;if Home.State.open then pushHome() end end
local checking=false
local function syncTimer(field)
 if field~="open" or checking or not (Survey.State.open or Home.State.open) then return end
 checking=true
 task.spawn(function()
  while Survey.State.open or Home.State.open do
   task.wait(1)
   refreshBoards()
  end
  checking=false
 end)
end
Survey.Changed:Connect(syncTimer)
Home.Changed:Connect(syncTimer)
Survey.OnTask:Connect(function(id)
 if id=="travel" then closeBoards();request("Travel",{to="Meadow"})
 elseif id=="notes" then request("ResearchClaim")
 elseif id=="survey" then request("Quest") end
end)
Home.OnRow:Connect(function(id)
 if id=="travel" then request("Travel",{to="Home"})
 elseif id=="plant" then request("Plant")
 elseif id=="harvest" then request("Harvest")
 elseif id=="helper" then closeBoards();open("FarmHelper")
 elseif id=="stools" then closeBoards();open("Furniture") end
end)
Home.OnTab:Connect(function(t) if t=="Helpers" then closeBoards();open("FarmHelper") elseif t=="Stools" then closeBoards();open("Furniture") end end)


return {openSurvey=openSurvey,openHome=openHome,refresh=refreshBoards}
end
return connect 
