local Score=require(script.Parent.MeadowChoreography)
local Timeline={}
function Timeline.build(events)
 local marks,used={},{}
 local cursor=0;local lastHP={}
 local function add(at,kind,e,move,duration,result)
  table.insert(marks,{at=at,kind=kind,e=e,move=move,duration=duration or 0,result=result})
 end
 for i,e in events or {} do
  if used[i]then continue end
  local kind=e.kind
  if kind=="windup" and type(e.text)=="string" and e.text~="" then
   local move=e.text;local b=Score.beat(move,e.species);local j=i+1
   local nextEvent=events[j]
   if nextEvent and (nextEvent.kind=="ranged" or nextEvent.kind=="strike")then used[j]=true;j+=1 end
   local result=events[j]
   if result and (result.kind=="impact" or result.kind=="heal" or result.kind=="miss") and result.from==e.from then used[j]=true
   else result=nil end
   local contact=cursor+b[1]+b[2]
   local cues=Score.markers(move,e.species)
   local function extra(phase,at)
    for _,cue in (cues and cues[phase]) or {} do
     local anchor=cue[4]=="release" and cursor+b[1] or at
     add(anchor+cue[2],cue[1],e,move,cue[3])
    end
   end
   add(cursor,"windup",e,move,b[1]+b[2]+b[3],result)
   extra("start",cursor)
   add(cursor+b[1],"release",e,move,b[2],result)
   extra("release",cursor+b[1])
   if result then
    add(contact,"contact",result,move,b[3]);lastHP[result.to or 1]=result.hp
    if result.kind=="miss" and cues then
     for _,cue in cues.miss or {} do add(contact+cue[2],cue[1],result,move,cue[3]) end
    end
   end
   cursor=contact+b[3]+.045
  elseif kind=="damage"then
   local to=e.to or 1
   if e.hp~=nil and e.hp~=lastHP[to] then add(cursor,"damage",e,nil,.32);cursor+=.33;lastHP[to]=e.hp end
  elseif kind=="switch"then
   add(cursor,"recall",e,nil,.38);add(cursor+.38,"switch",e,nil,.56);cursor+=.99;lastHP[e.to or 1]=nil
  elseif kind=="faint"then add(cursor,"faint",e,nil,.73);cursor+=.76
  elseif kind=="capture" or kind=="breakout" then
   add(cursor,"throw",e,nil,1.39);add(cursor+.29,"capture",e,nil,1.04);add(cursor+.91,kind=="capture" and "catch" or "breakout",e,nil,.39);cursor+=1.42
  elseif kind=="impact" or kind=="miss" or kind=="heal" then
   local move=e.move or (Score.beats[e.text] and e.text);add(cursor,move and "contact" or "help",e,move,.42);cursor+=.46
   if e.hp and not e.unit then lastHP[e.to or 1]=e.hp end
  elseif kind=="status" or kind=="affinity" or kind=="end" or kind=="reward" or kind=="level" or kind=="evolve" then
   add(cursor,"note",e,nil,.36);cursor+=kind=="reward" and .5 or .34
  end
 end
 -- An authored auxiliary cue can cross another cue or the release boundary.
 for i=2,#marks do
  if marks[i].at<marks[i-1].at then
   local order={}
   for index,mark in marks do order[mark]=index end
   table.sort(marks,function(a,b)
    if a.at==b.at then return order[a]<order[b] end
    return a.at<b.at
   end)
   break
  end
 end
 return marks,math.max(cursor,.1)
end
return Timeline
