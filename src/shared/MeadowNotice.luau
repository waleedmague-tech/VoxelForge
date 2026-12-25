-- Transient field notices. The HUD can redraw without restarting a message.
local RS=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local Art=require(RS:WaitForChild("MeadowArt"))
local Sounds=require(RS:WaitForChild("MeadowSounds"))
local Notice={}
local active
local menuOpen=false
local styles={
 info={"Field notes","PreviewJournal","AtlasLog",1},success={"Complete","PreviewHeal","AtlasCheck",2},
 warning={"Heads up","PreviewBell","AtlasAlert",3},error={"Try again","PreviewBell","AtlasAlert",5},
 capture={"Voxel caught","PreviewCrystals","Prism",4},reward={"Reward","PreviewRewards","AtlasStar",3},
 discovery={"Discovery","PreviewDex","AtlasCompass",3},level={"Level up","PreviewBadge","AtlasBadge",4},
 quest={"Quest journal","PreviewQuests","AtlasQuest",3},
}
local function classify(text)
 local t=string.lower(text)
 if t:find("caught") or t:find("captured") then return "capture" end
 if t:find("level up") or t:find("grew to") then return "level" end
 if t:find("discovered") or t:find("first visit") then return "discovery" end
 if t:find("quest") or t:find("survey complete") then return "quest" end
 if t:find("earned") or t:find("reward") or t:find("badge") then return "reward" end
 if t:find("cannot") or t:find("couldn") or t:find("interrupted") then return "error" end
 if t:find("wait") or t:find("unavailable") or t:find("need ") or t:find("no uses") then return "warning" end
 if t:find("restored") or t:find("healed") or t:find("purchased") then return "success" end
 return "info"
end
local function create(class,parent,name,props)
 local n=Instance.new(class);n.Name=name
 for k,v in props do n[k]=v end
 n.Parent=parent;return n
end
local function slide(row,goal,secs,animate)
 if row.tween then row.tween:Cancel();row.tween=nil end
 if animate then
  row.tween=TweenService:Create(row.view,TweenInfo.new(secs,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),goal);row.tween:Play()
 else for k,v in goal do row.view[k]=v end end
end
local function label(parent,name,text,tone,limit)
 local node=create("TextLabel",parent,name,{BackgroundTransparency=1,Text=text,TextColor3=tone,Font=Enum.Font.BuilderSansBold,
 TextScaled=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextWrapped=true,ZIndex=3})
 create("UITextSizeConstraint",node,"TextSize",{MinTextSize=11,MaxTextSize=limit})
 return node
end
local function portraitMode(s) return s.root.AbsoluteSize.X<560 end
local arrange
local function startTimer(s,row)
 if row.started then return end
 row.started=os.clock()
 row.ticket+=1
 local ticket=row.ticket
 if not row.heard and not row.quiet then
  row.heard=true
  if Sounds.notify then Sounds.notify(row.kind) else Sounds.ui(row.kind=="error" and "error" or "confirm") end
 end
 task.delay(row.remaining,function()
  if not row.view.Parent or ticket~=row.ticket then return end
  local n=table.find(s.rows,row);if not n then return end
  table.remove(s.rows,n)
  local animate=s.player:GetAttribute("VW_motion")~=false
  slide(row,{Position=row.view.Position+UDim2.fromOffset(row.view.AbsoluteSize.X,0)},.19,animate)
  local function finish()
   row.view:Destroy()
   if s.gui.Parent then arrange(s)end
  end
  if animate then task.delay(.2,finish)else finish()end
 end)
end
arrange=function(s)
 local px=s.root.AbsoluteSize;local narrow=portraitMode(s);local short=px.Y<460;local inBattle=s.player:GetAttribute("MeadowBattleId")~=nil
 local gutter=math.clamp(math.round(px.X*.015),8,22)
 local w=math.clamp(math.floor(px.X*(narrow and .67 or .275)),176,320)
 local y=menuOpen and gutter or inBattle and (short and 68 or 90) or (short and 49 or 58)+gutter
 local hud=s.gui.Parent:FindFirstChild("MeadowHUD")
 local plaque=inBattle and hud and hud:FindFirstChild("RivalStatus",true)
 if plaque and plaque.AbsoluteSize.Y>0 then y=math.max(y,plaque.AbsolutePosition.Y+plaque.AbsoluteSize.Y-s.root.AbsolutePosition.Y+9) end
 local h=short and 49 or 58
 local animate=s.player:GetAttribute("VW_motion")~=false
 local admitted=0
 for _,row in s.rows do
  local deferred=(menuOpen or inBattle) and (row.coins or row.species)
  local visible=not deferred and admitted<((menuOpen or inBattle or short or narrow) and 1 or 2)
  row.view.Visible=visible
  if not visible then
   if row.started then row.remaining=math.max(.7,row.remaining-os.clock()+row.started);row.started=nil;row.ticket+=1 end
   row.goal=nil;continue
  end
  admitted+=1
  startTimer(s,row)
  local rw=w
  local rh=math.max(h,math.floor(w*.235))
  local iconSize=math.floor(rh*.78);local left=iconSize+17
  row.icon.Position=UDim2.fromOffset(8,(rh-iconSize)/2);row.icon.Size=UDim2.fromOffset(iconSize,iconSize)
  row.title.Position=UDim2.fromOffset(left,3);row.title.Size=UDim2.fromOffset(rw-left-10,math.floor(rh*.34))
  row.body.Position=UDim2.fromOffset(left,math.floor(rh*.37));row.body.Size=UDim2.fromOffset(rw-left-10,math.floor(rh*.56))
  if row.coins then
   rh=math.max(38,math.floor(rh*.75));rw=math.max(126,math.floor(rw*.72))
   row.icon.Position=UDim2.fromOffset(5,3);row.icon.Size=UDim2.fromOffset(rh-6,rh-6)
   row.title.Visible=false;row.body.Position=UDim2.fromOffset(rh+1,2);row.body.Size=UDim2.fromOffset(rw-rh-6,rh-4)
  end
  row.view.Size=UDim2.fromOffset(rw,rh)
  local goal=row.coins and UDim2.new(.5,-rw/2,0,y) or UDim2.new(1,-rw-gutter,0,y)
  y+=rh+5
  if row.new then
   row.new=nil
   row.view.Position=goal+UDim2.fromOffset(48,-8)
   if animate then
    row.scale.Scale=.87
    TweenService:Create(row.scale,TweenInfo.new(.34,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
   end
  end
  if row.goal~=goal then row.goal=goal;slide(row,{Position=goal},.27,animate)end
 end
end
function Notice.setMenu(open)
 if menuOpen==open then return end
 menuOpen=open
 if active and active.gui.Parent then arrange(active) end
end
local function stack(player)
 if active and active.gui.Parent then return active end
 local gui=create("ScreenGui",player:WaitForChild("PlayerGui"),"MeadowNotices",{DisplayOrder=19,ResetOnSpawn=false,
 ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
 local root=create("Frame",gui,"Messages",{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Active=false})
 local s={gui=gui,root=root,player=player,rows={}};active=s
 root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()arrange(s)end)
 local battle=player:GetAttributeChangedSignal("MeadowBattleId"):Connect(function()
  arrange(s);task.delay(.12,function() if gui.Parent then arrange(s)end end)
 end)
 gui.Destroying:Connect(function()battle:Disconnect();if active==s then active=nil end end)
 return s
end
-- Field notices now render through the universal notifications (VoxelHud.NotifyApi).
-- Set USE_NEW_NOTIFY=false to bring back the old cards below.
local USE_NEW_NOTIFY=true
local NotifyApi
local KIND_TO_TYPE={error="error",warning="error",success="heal",level="levelup",quest="quest",reward="purchase",capture="item",discovery="quest"}
function Notice.push(player,message,kind,quiet)
 if type(message)~="string" or message=="" then return end
 if USE_NEW_NOTIFY then
  NotifyApi=NotifyApi or require(RS:WaitForChild("VoxelHud"):WaitForChild("NotifyApi"))
  local k=styles[kind] and kind or classify(message)
  local low=message:lower()
  local ty=KIND_TO_TYPE[k] or (low:find("sent out") and "summon") or (low:find("recall") and "recall") or nil
  local data={text=message,type=ty}
  if quiet then data.sound=false end
  NotifyApi.Show(data)
  return
 end
 local s=stack(player);kind=styles[kind] and kind or classify(message);local st=styles[kind]
 for _,r in s.rows do if r.text==message then return end end
 local row={kind=kind,text=message,priority=st[4],new=true,ticket=0,quiet=quiet,remaining=(st[4]>=3 and 4 or 2.6)+math.min(2,#message/56)}
 local view=create("Frame",s.root,"FieldNotice",{BackgroundTransparency=1,Visible=false,Active=false});row.view=view
 row.scale=create("UIScale",view,"Entrance",{Scale=1})
 row.coins=kind=="reward" and (message:lower():match("(%d+)%s+coins?") or message:match("^%+(%d+)$"))
 row.species=kind=="discovery" and message:match("^[Dd]iscovered%s+([%w]+)$")
 local hex=Color3.fromHex
 local tone=hex(({error="F7A4AC",warning="F3BE7F",level="DFC0F5",quest="C6DA98",success="9FDAAF",discovery="F6C0A0",reward="FFDA84",capture="F5AAC9"})[kind] or "EAC8A7")
 local base=create("Frame",view,"Body",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0})
 create("UICorner",base,"Corners",{CornerRadius=UDim.new(0,14)})
 create("UIStroke",base,"Rim",{Color=tone,Thickness=1.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 create("UIGradient",base,"Finish",{Color=ColorSequence.new(hex("584151"),hex("2F2231")),Rotation=90})
 local glint=create("Frame",base,"Accent",{Position=UDim2.fromOffset(12,5),Size=UDim2.fromOffset(15,2),BackgroundColor3=tone,BorderSizePixel=0})
 create("UICorner",glint,"Corners",{CornerRadius=UDim.new(0,1)})
 local icon=create("Frame",view,"Symbol",{BackgroundTransparency=1,ZIndex=2})
 row.icon=icon
 local art=row.species and "PreviewArt"..row.species or row.coins and "PreviewCoins" or st[2]
 if not Art.paint(icon,art) then Art.paint(icon,row.species and "CandyHead"..row.species or st[3])end
 row.title=label(view,"Type",st[1],tone,16)
 row.body=label(view,"Message",row.coins and "+"..row.coins.." coins" or row.species or message,hex("FFF8EB"),22)
 local index=#s.rows+1;for i,r in s.rows do if row.priority>r.priority then index=i;break end end
 table.insert(s.rows,index,row)
 if #s.rows>16 then table.remove(s.rows).view:Destroy() end
 arrange(s)
end
return Notice
