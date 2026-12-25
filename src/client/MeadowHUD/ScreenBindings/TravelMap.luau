local RS=game:GetService("ReplicatedStorage")
local function connect(context)
local content,HudArt=context.content,context.art
local hudPainters,hudPaint=context.hudPainters,context.hudPaint
-- Travel Map window: the game's destinations (content.zones + p.travel) in, the game's own Travel command out.
-- Home / Return are deliberately not offered here (the old Homestead / Return to field buttons are gone).
local MapUi=require(RS:WaitForChild("VoxelHud"):WaitForChild("MapApi"))
local MapArt=require(RS:WaitForChild("VoxelHud"):WaitForChild("MapArt"))
-- the game's one region map holds both destinations; waypoint positions are the old map page's own
local WAYPOINT={Meadow={.223,.707},Ridge={.796,.207}}
local SERVICES={Meadow={{"clinic","Clinic",-.07,-.05},{"shop","Shop",.05,-.08},{"nursery","Nursery",.09,.04}},
 Ridge={{"vault","Vault",-.07,.06},{"trial","Trial",.07,.07}}}
local INFO={Meadow={thumb=MapArt.mock_thumb_meadow,banner=MapArt.mock_banner_meadow,accent=Color3.fromRGB(150,230,110),text="Meadow village and its open fields."},
 Ridge={thumb=MapArt.mock_thumb_frostpeak,accent=Color3.fromRGB(150,200,255),text="The ridge ruins up in the high country."}}
local mapImage,mapAspect
local function regionMap()
 if mapImage then return end
 local host=Instance.new("Frame");HudArt.paint(host,"PrismRegionMap")
 local im=host:FindFirstChildWhichIsA("ImageLabel")
 if im then
  mapAspect=im.ImageRectSize.X>0 and im.ImageRectSize.X/im.ImageRectSize.Y or 1
  local id,off,size=im.Image,im.ImageRectOffset,im.ImageRectSize
  mapImage=function(canvas) -- paints the sheet crop into the map canvas
   local l=Instance.new("ImageLabel");l.BackgroundTransparency=1;l.Size=UDim2.fromScale(1,1);l.Image=id;l.ZIndex=canvas.ZIndex
   if size.X>0 then l.ImageRectOffset,l.ImageRectSize=off,size end
   l.Parent=canvas
  end
 end
 host:Destroy()
end
local function pushMap()
 local state=context.getState()
 if not state then return end
 regionMap()
 local p=state.p;local worlds={}
 for _,dest in {"Meadow","Ridge"} do
  local enc,lo,hi={},math.huge,0
  for _,e in content.zones[dest] or {} do
   lo,hi=math.min(lo,e[3]),math.max(hi,e[4])
   hudPainters[e[1]]=hudPainters[e[1]] or hudPaint(e[1])
   table.insert(enc,{name=e[1],detail="Lv. "..e[3].." - "..e[4],paint=hudPainters[e[1]]})
  end
  local w0=WAYPOINT[dest];local locs={}
  for _,s in SERVICES[dest] do table.insert(locs,{id=s[1],name=s[2],category=s[1],x=w0[1]+s[3],y=w0[2]+s[4]}) end
  local i=INFO[dest];local open=p.travel and p.travel[dest]
  table.insert(worlds,{id=dest,name=dest,thumb=i.thumb,banner=i.banner,accent=i.accent,description=i.text,
   levelText=#enc>0 and ("Wild Lv. "..lo.." - "..hi) or nil,locked=not open,lockNote="Trail badge needed",
   map=mapImage and {image=mapImage,aspect=mapAspect} or nil,locations=locs,encounters=enc})
 end
 MapUi.SetCategories({{id="clinic",name="Clinics",icon=MapArt.cat_clinic},{id="shop",name="Shops",icon=MapArt.cat_shop},
  {id="nursery",name="Nursery",icon=MapArt.cat_nursery},{id="vault",name="Vaults",icon=MapArt.cat_vault},{id="trial",name="Trials",icon=MapArt.cat_camp}})
 MapUi.SetWorlds(worlds)
 local here=p.lastWaypoint
 if WAYPOINT[here] then MapUi.SetCurrent(here,WAYPOINT[here][1],WAYPOINT[here][2]) else MapUi.SetCurrent(nil) end
end
local function open()
 if not context.prepareOpen() then return end
 pushMap()
 MapUi.Open()
end
MapUi.OnTravel:Connect(function(dest)
 local state=context.getState()
 if not state or context.battle() then return end
 if state.p.mount then context.notify("Dismount to travel","warning");return end
 MapUi.Close();context.request("Travel",{to=dest})
end)

return {open=open}
end
return connect 
