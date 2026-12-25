local RS=game:GetService("ReplicatedStorage")
local W=require(RS:WaitForChild("MeadowWidgets"))
local C=W.C
local Pages={}
local middle=Enum.TextXAlignment.Center
local right=Enum.TextXAlignment.Right
local hex=Color3.fromHex
local navy=hex("2C1D30")
local ice=hex("FFF8E9")
local lemon=hex("F5C275")
local mint=hex("327C59")
local apricot=hex("CE6478")
local slate=hex("A18079")
local dusk=hex("655064")
local shadeInk=hex("352238")
local warm=hex("F6E8D6")
local alt=hex("EAD7DF")
local headerArt={Party="Voxels",Dex="Dex",Map="Map",Activities="Activities",Social="Trade",Log="Journal",Settings="Settings"}
local accents={Party="D07F8C",Dex="BB98CF",Map="8EB483",Activities="DCA769",Social="D082A8",Log="C99879",Settings="B9A0CE"}
local icons={
 Rush="Plain",Ember="Ember",Flare="Ember",Brace="Stone",Gust="Gale",Root="Leaf",Mend="Heal",Ripple="Tide",Arc="Spark",
 Rime="Ice",Boulder="Stone",Quake="Stone",Mirage="Mind",Wisp="Shadow",Spore="Leaf",Struggle="Fight",
 AtlasCompass="Map",AtlasHeal="Heal",AtlasCamp="Camp",AtlasLock="Storage",AtlasStore="Store",AtlasNursery="Egg",
 AtlasBadge="Badge",AtlasSound="Bell",AtlasStar="Badge",Voxels="Summon",Recall="Summon",CandyNavSocial="Trade",
}
local titles={Party="Your Voxels",Dex="Voxel Dex",Map="Travel map",Activities="Field activities",Social="Nearby trainers",Log="Battle log",Settings="Settings"}
local surfaces={
 Party={hero={.292,.174,.378,.444},readout={.292,.630,.378,.317},rows={.030,.199,.248,.744}},
 Dex={hero={.035,.197,.418,.644},readout={.035,.850,.418,.092},tiles={.476,.216,.493,.625},found={.476,.848,.493,.094}},
 Map={meadow={.070,.677,.188,.134},ridge={.436,.318,.160,.134},travel={.669,.784,.281,.153}},
 Activities={cards={.035,.331,.930,.604}},
 Social={cards={.037,.245,.926,.664}},
 Log={entries={.040,.246,.920,.679}},
 Settings={rows={.370,.239,.592,.688}},
}
local elementNames={plain="Plain",ember="Ember",leaf="Leaf",stone="Stone",air="Air",tide="Tide",electric="Spark",ice="Ice",psychic="Mind",ghost="Spirit"}
local elementArt={plain="Rush",ember="Flare",leaf="Root",stone="Boulder",air="Gust",tide="Ripple",electric="Arc",ice="Rime",psychic="Mirage",ghost="Wisp"}

local function region(box,x,y,w,h)
 return {box[1]+box[3]*x,box[2]+box[4]*y,box[3]*w,box[4]*h}
end
local function cells(box,n,columns,rows,gapX,gapY)
 local w=(1-gapX*(columns-1))/columns;local h=(1-gapY*(rows-1))/rows
 return region(box,(n-1)%columns*(w+gapX),math.floor((n-1)/columns)*(h+gapY),w,h)
end
local function shell(ctx,key)
 local l=ctx.l;local layout=surfaces[key]
 local footer=l.compact and 44 or 48;local gap=l.compact and 5 or 8
 local aspect=l.w<520 and 1.19 or 1.75
 local x,y,width,height=W.modalBounds(l,aspect,footer+gap)
 local shade=W.frame(ctx.root,"Shade",0,0,l.w,l.h,hex("231925"));shade.BackgroundTransparency=.53;shade.Active=true
 local groupH=height+gap+footer
 local group=W.frame(shade,"PageGroup",x+width/2,y+groupH/2,width,groupH,shadeInk);group.AnchorPoint=Vector2.new(.5,.5)
 W.round(group,17);W.gradient(group,hex("433045"),hex("291D2C"));W.edge(group,hex(accents[key]),1.5)
 local panel=W.frame(group,"Candy"..key,0,0,width,height)
 local o={root=panel,ctx=ctx,layout=layout,width=width,height=height,scale=math.min(width/592,height/368),footer=footer,
  ui=W.frame(group,"PageTools",0,height+gap,width,footer)}
 function o.rect(box) return box[1]*width,box[2]*height,box[3]*width,box[4]*height end
 if key=="Party" then
  local rx,ry,rw,rh=o.rect(layout.rows)
  local gutter=math.max(2,math.floor(math.min(width*.007,height*.013)))
  local rail=W.frame(panel,"RosterBacking",rx-gutter,ry-gutter,rw+2*gutter,rh+2*gutter,hex("352A3C"))
  W.round(rail,10);W.edge(rail,hex("9A717E"),1)
 end
 local headerH=math.round(height*.174)
 local top=W.frame(panel,"HeaderBand",width*.029,headerH*.068,width*.942,headerH*.81,dusk)
 W.round(top,11);W.gradient(top,dusk,shadeInk);W.edge(top,hex(accents[key]),1)
 local emblem=headerH*.74
 local emblemHost=W.art(panel,"Preview"..headerArt[key],width*.045,headerH*.105,emblem,emblem)
 if #emblemHost:GetChildren()==0 then W.art(emblemHost,"WildIcon"..key,0,0,emblem,emblem)end
 local titleX=width*.057+emblem
 local caption=key=="Party" and ctx.battle() and "Choose a reserve" or titles[key]
 local title=W.label(panel,"PageTitle",caption,titleX,headerH*.095,width*.90-emblem,headerH*.75,34,ice)
 W.fit(title,math.clamp(headerH*.57,18,39))
 local destinationImage={
  Map={.024,.182,.613,.705},Party=layout.hero,Dex=layout.hero,
  Social={.034,.205,.932,.726},Log={.035,.200,.930,.741},Settings={.035,.234,.303,.685}
 }
 local bx,by,bw,bh=o.rect(destinationImage[key])
 local tint=hex(accents[key])
 local imageHost=W.frame(panel,"Artwork",bx,by,bw,bh,shadeInk)
 W.round(imageHost,11);imageHost.ClipsDescendants=true
 W.gradient(imageHost,tint:Lerp(shadeInk,.73),shadeInk)
 W.edge(imageHost,tint:Lerp(shadeInk,.22),1)
 if key=="Map" then
  local paint=W.skin(imageHost,"PrismRegionMap",0,0,bw,bh,true)
  local image=paint:FindFirstChild("Art_PrismRegionMap")
  if image then image.ScaleType=Enum.ScaleType.Crop;W.round(image,11) end
 elseif key=="Settings" then
  local icon=math.min(bw*.80,bh*.80)
  local hero=W.art(imageHost,"PreviewArtSettings",(bw-icon)/2,(bh-icon)/2,icon,icon)
  if #hero:GetChildren()==0 then W.art(imageHost,"WildIconSettings",(bw-icon)/2,(bh-icon)/2,icon,icon)end
 end
 o.skin=imageHost
 W.pop(group,"FieldMenu/"..key)
 return o
end
local function plate(o,name,box,fill,border,r)
 local x,y,w,h=o.rect(box)
 local color=fill==shadeInk and shadeInk or fill==mint and mint or border==mint and hex("FFE1A7") or fill==slate and alt or warm
 local edge=border==mint and lemon or color==mint and hex("A5D7AB") or slate
 local f=W.frame(o.root,name,x,y,w,h,color)
 W.round(f,r or math.clamp(h*.24,5,13));W.edge(f,edge,border==mint and 1.75 or 1)
 W.gradient(f,color:Lerp(ice,.17),color:Lerp(shadeInk,.10))
 return f
end
local function text(o,name,value,box,px,color,align,wrap)
 local ax,ay,aw,ah=o.rect(box)
 local t=W.label(o.root,name,value,ax,ay,aw,ah,math.max(10,px*o.scale),color or navy,align or middle)
 t.TextWrapped=wrap==true;t.TextScaled=true;t.TextTruncate=Enum.TextTruncate.None
 W.new("UITextSizeConstraint",t,"Fit",{MinTextSize=8,MaxTextSize=math.max(10,math.floor(px*o.scale))})
 return t
end
local function art(o,key,box,stretch)
 local ax,ay,aw,ah=o.rect(box)
 local preferred=icons[key]
 if preferred and not stretch then
  local host=W.skin(o.root,"Preview"..preferred,ax,ay,aw,ah)
  if #host:GetChildren()>0 then return host end
  host:Destroy()
 end
 return W.skin(o.root,key,ax,ay,aw,ah,stretch)
end
local function face(o,v,box,large,hidden)
 local s=type(v)=="table" and v.species or v
 if not large or hidden then
  local key="CandyHead"..s;local pic=art(o,key,box)
  local img=pic:FindFirstChild("Art_"..key)
  if img then if hidden then img.ImageColor3=navy end;return end
  pic:Destroy()
 end
 local ax,ay,aw,ah=o.rect(box)
 if hidden then return text(o,"Unknown","?",box,46,ice) end
 return W.portrait(o.root,s,ax,ay,aw,ah,false,false)
end
local function hotspot(o,key,label,box,fn,options)
 local ax,ay,aw,ah=o.rect(box)
 local hw,hh=math.max(44,aw),math.max(44,ah)
 local bx,by=math.round(ax-(hw-aw)/2),math.round(ay-(hh-ah)/2)
 local b=W.new("TextButton",o.root,key,{Text="",BackgroundTransparency=1,BorderSizePixel=0,AutoButtonColor=false,Selectable=fn~=nil,Active=fn~=nil})
 W.place(b,bx,by,hw,hh);b:SetAttribute("ActionLabel",label)
 if not fn then return b end
 -- Each interaction owns its printed art and text. Lifting those layers leaves
 -- the actual hit target, adjacent controls and the illustrated page stationary.
 local face=W.frame(b,"Face",ax+aw/2-bx,ay+ah/2-by,aw,ah);face.AnchorPoint=Vector2.new(.5,.5)
 W.new("UIScale",face,"Lift",{Scale=1})
 for _,layer in o.root:GetChildren() do
  if layer~=b and layer~=o.skin and (layer:IsA("Frame") or layer:IsA("TextLabel") or layer:IsA("ImageLabel") or layer:IsA("ViewportFrame")) then
   local x,y=layer.Position.X.Offset,layer.Position.Y.Offset;local w,h=layer.Size.X.Offset,layer.Size.Y.Offset
   if x>=ax-1 and y>=ay-1 and x+w<=ax+aw+1 and y+h<=ay+ah+1 then
    layer.Parent=face;layer.Position=UDim2.fromOffset(math.round(x-ax),math.round(y-ay))
   end
  end
 end
 if options and options.picked then
  local tick=W.frame(face,"Picked",math.max(0,aw-18),3,15,15,navy)
  tick.ZIndex=b.ZIndex+3;W.round(tick,8);W.edge(tick,lemon,1)
  for i,q in {{2,8,5,38},{5,6,9,-49}} do
   local stamp=W.frame(tick,"Tick"..i,q[1],q[2],q[3],2,lemon);stamp.Rotation=q[4];stamp.ZIndex=tick.ZIndex+1
  end
 end
 table.insert(W.buttons,b);W.bind(b,fn,nil,options and options.back)
 return b
end
local function panelTools(o,entries)
 local count=#entries;if count==0 then return end
 local gap=o.ctx.l.compact and 5 or 8
 local cap=math.floor((o.width-(count-1)*gap)/count)
 local longest=0;for _,entry in entries do longest=math.max(longest,utf8.len(entry[1])) end
 local w=math.min(cap,math.max(98,math.min(174,longest*9+24)))
 local x=math.floor((o.width-count*w-(count-1)*gap)*.5)
 for _,entry in entries do
  local label,callback,key=entry[1],entry[2],entry[3]
  local b=W.new("TextButton",o.ui,key or "Tool_"..label,{Text="",BackgroundTransparency=1,BorderSizePixel=0,AutoButtonColor=false,Active=callback~=nil,Selectable=callback~=nil})
  W.place(b,x,0,w,o.footer);b:SetAttribute("ActionLabel",label)
  local face=W.frame(b,"Face",w/2,o.footer/2,w,o.footer);face.AnchorPoint=Vector2.new(.5,.5)
  local strong=callback and (entry[4] or key=="Back")
  local base=strong and (key=="Back" and dusk or mint) or callback and warm or hex("654E61")
  face.BackgroundColor3=base;face.BackgroundTransparency=0
  W.round(face,10);W.edge(face,strong and lemon or slate,1);W.gradient(face,base:Lerp(ice,.13),base:Lerp(shadeInk,.18))
  W.new("UIScale",face,"Lift",{Scale=1})
  local title=W.label(face,"Label",label,6,1,w-12,o.footer-2,19,(strong or not callback) and ice or navy,middle)
  W.fit(title,o.ctx.l.compact and 16 or 20)
  if callback then table.insert(W.buttons,b);W.bind(b,callback,nil,key=="Back") end
  x+=w+gap
 end
end
local function hp(o,v,max,box)
 local a,b,c,d=o.rect(box);W.hp(o.root,"Health",a,b,c,math.max(7,d),math.clamp(v.hp or 0,0,max),max)
end
local function clampPage(node,key,count)
 node[key]=math.clamp(node[key] or 1,1,math.max(1,count));return node[key]
end
local function pager(node,key,i,ctx)
 return function() node[key]=i;ctx.redraw() end
end
local function optionsTable(list)
 local keys={};for key in list or {} do table.insert(keys,key) end;table.sort(keys);return keys
end

local function platform(o,hero)
 local foot=region(hero,.06,.800,.88,.185)
 local function oval(name,box,top,bottom)
  local x,y,w,h=o.rect(box);local layer=W.frame(o.root,name,x,y,w,h,top)
  W.new("UICorner",layer,"Curve",{CornerRadius=UDim.new(.5,0)})
  W.gradient(layer,top,bottom);return layer
 end
 oval("PodiumBase",foot,hex("9E6582"),shadeInk)
 oval("PodiumRim",region(foot,.0,-.20,1,.93),hex("D39B86"),hex("B07472"))
 oval("PodiumLight",region(foot,.045,-.14,.91,.75),lemon,hex("BD7D5D"))
 oval("PodiumTop",region(foot,.071,-.09,.858,.60),hex("BE869D"),hex("78506C"))

end
local function progress(o,name,box,value,limit,tint)
 local x,y,w,h=o.rect(box);h=math.max(4,h)
 local holder=W.frame(o.root,name,x,y,w,h,shadeInk);W.round(holder,h)
 local ratio=math.clamp(value/math.max(1,limit),0,1)
 if ratio>0 then local fill=W.frame(holder,"Fill",1,1,math.max(1,(w-2)*ratio),math.max(2,h-2),tint);W.round(fill,h);W.gradient(fill,tint:Lerp(ice,.24),tint) end
end

function Pages.party(ctx,allowed,useOn)
 local o=shell(ctx,"Party");local node=ctx.node;local party,active=ctx.units();local battle=ctx.battle()
 local order={};for i in party do table.insert(order,i) end
 local sort=node.sort or 1
 if not battle and not node.item and sort>1 then
  table.sort(order,function(i,j)
   local a,b=party[i],party[j]
   if sort==2 and a.level~=b.level then return a.level>b.level end
   if sort==3 and (a.nickname or a.species)~=(b.nickname or b.species) then return (a.nickname or a.species)<(b.nickname or b.species) end
   return i<j
  end)
 end
 local selected=active
 for n,v in party do if v.id==node.selectedId then selected=n;break end end
 local show=party[selected]
 local per=math.clamp(math.floor(o.height*o.layout.rows[4]/49),1,4)
 local pages=math.max(1,math.ceil(#order/per));local page=clampPage(node,"partyPage",pages)
 for i=1,math.min(per,#order-(page-1)*per) do
  local n=order[(page-1)*per+i];local v=party[n];local name=v.nickname or v.species
  local box=cells(o.layout.rows,i,1,per,0,.025)
  plate(o,"RosterCard",box,dusk,n==selected and mint or slate)
  face(o,v,region(box,.024,.08,.33,.83))
  text(o,"Name",name,region(box,.37,.065,.56,.27),24,navy,Enum.TextXAlignment.Left)
  local kind=ctx.content.species[v.species][2]
  art(o,elementArt[kind] or "Rush",region(box,.366,.325,.170,.23))
  text(o,"Level","Lv."..v.level,region(box,.555,.32,.37,.24),18,shadeInk,right)
  local maximum=v.maxHP or ctx.max(v)
  text(o,"HP",v.hp.."/"..maximum,region(box,.37,.51,.53,.20),15,navy,right)
  hp(o,v,maximum,region(box,.37,.73,.54,.13))
  local can=true
  if node.item then can=allowed(ctx,node.item,v) elseif battle then can=n~=active and v.hp>0 end
  hotspot(o,"Row_"..name,name,box,can and function()
   if node.item then useOn(ctx,node.item,v,n)
   elseif battle then ctx.round("Switch",{n=n},ctx.close)
   else node.selectedId=v.id;ctx.redraw() end
  end or nil)
 end
 if show then
  platform(o,o.layout.hero)
  face(o,show,region(o.layout.hero,.025,-.015,.950,.93),true)
  local body=o.layout.readout;plate(o,"PartnerBadge",body,dusk,slate)
  local kind=ctx.content.species[show.species][2]
  local kindName=elementNames[kind] or kind
  text(o,"FeaturedName",show.nickname or show.species,region(body,.050,.033,.42,.240),25,navy,Enum.TextXAlignment.Left)
  art(o,elementArt[kind] or "Rush",region(body,.462,.049,.095,.192))
  text(o,"CreatureType",kindName,region(body,.560,.049,.205,.192),17,shadeInk,Enum.TextXAlignment.Left)
  text(o,"FeaturedLevel","Lv."..show.level,region(body,.766,.052,.192,.185),18,navy,right)
  local maxHP=show.maxHP or ctx.max(show)
  text(o,"HPTitle","HP",region(body,.052,.280,.12,.185),16,navy,Enum.TextXAlignment.Left)
  progress(o,"FeaturedHealth",region(body,.190,.339,.460,.078),show.hp,maxHP,Color3.fromHex("63D82B"))
  text(o,"FeaturedHP",show.hp.."/"..maxHP,region(body,.664,.285,.285,.175),17,navy,right)
  text(o,"ExperienceTitle","XP",region(body,.052,.500,.12,.184),16,navy,Enum.TextXAlignment.Left)
  progress(o,"ExperienceTrack",region(body,.190,.561,.460,.078),show.xp or 0,show.level*12,hex("BD98D0"))
  text(o,"Experience",(show.xp or 0).."/"..(show.level*12),region(body,.664,.505,.285,.175),16,navy,right)
  local bond=show.friendship or 0
  text(o,"BondLabel","Friendship",region(body,.052,.732,.45,.195),16,navy,Enum.TextXAlignment.Left)
  for i=1,3 do
   local heart=text(o,"BondHeart","♥",region(body,.515+(i-1)*.088,.716,.088,.23),20,i<=math.min(bond,3) and apricot or hex("B18C9F"))
   heart:SetAttribute("Filled",i<=bond)
  end
  text(o,"Bond",tostring(bond),region(body,.815,.734,.135,.195),16,navy,right)

  local actionH=math.max(.122,44/o.height)
  local actionGap=math.max(.017,4/o.height)
  local secondY=.944-actionH;local firstY=secondY-actionGap-actionH
  local moves={.686,.202,.282,firstY-.214}
  plate(o,"MoveBook",moves,dusk,slate)
  text(o,"MovesTitle","Moves",region(moves,.07,.035,.86,.17),22,shadeInk,Enum.TextXAlignment.Left)
  for i,id in show.moves or {} do
   local m=ctx.content.moves[id]
   if m and i<=4 then
    local line=region(moves,.055,.217+(i-1)*.183,.89,.174)
    local cx,cy,cw,ch=o.rect(line);local chip=W.frame(o.root,"MoveChip",cx,cy,cw,ch,alt);W.round(chip,math.max(4,ch*.38))
    W.gradient(chip,ice,alt);W.edge(chip,slate,1)
    art(o,id,region(line,.012,.04,.15,.92))
    text(o,"Move",id,region(line,.18,0,.48,1),18,navy,Enum.TextXAlignment.Left)
    text(o,"MovePP",((show.pp or {})[id] or 0).."/"..m[6],region(line,.66,0,.33,1),16,shadeInk,right)
   end
  end
  if not battle and not node.item then
   local out=ctx.player:GetAttribute("FieldCompanion")==show.id
   local go={.686,firstY,.282,actionH};local lead={.686,secondY,.282,actionH}
   plate(o,"DeployPlate",go,mint)
   local gx,gy,gw,gh=o.rect(region(go,.032,.10,.936,.78))
   local green=W.frame(o.root,"DeployEnamel",gx,gy,gw,gh,mint);W.round(green,gh*.38)
   W.gradient(green,hex("4D9B75"),mint);W.edge(green,hex("7BC194"),1)
   art(o,out and "Recall" or "Voxels",region(go,.068,.158,.16,.65))
   text(o,"DeployLabel",out and "Recall" or "Send out",region(go,.255,.06,.675,.86),22,ice)
   hotspot(o,"Deploy",out and "Recall" or "Send out",go,function()ctx.send("Deploy",{id=show.id},ctx.close)end)
   plate(o,"LeaderPlate",lead,dusk);text(o,"LeadLabel",selected==1 and "Party leader" or "Make lead",lead,20,navy)
   hotspot(o,"Lead","Make party leader",lead,selected~=1 and function()ctx.send("Lead",{id=show.id})end or nil)
  end
 end
 local tools={{"‹ Back",ctx.back,"Back"}}
 if not battle and not node.item then
  local names={"Team order","By level","By name"};table.insert(tools,{names[sort],function()node.sort=sort%3+1;node.partyPage=1;ctx.redraw()end,"Sort"})
  if show then table.insert(tools,{"Details",function()ctx.open("Partner",nil,{id=show.id})end,"Details"}) end
 end
 if pages>1 then table.insert(tools,{page.."/"..pages.."  ›",pager(node,"partyPage",page%pages+1,ctx),"MoreParty"}) end
 panelTools(o,tools)
end
local function dex(ctx)
 local o=shell(ctx,"Dex");local p=ctx.snapshot().p;local node=ctx.node
 local seen,caught=p.seen or {},p.caught or {};local names=optionsTable(ctx.content.species)
 local preferred={"Fox","Stag","Cairnback","Brookfin","Kitelet"};local order={}
 for _,s in preferred do if ctx.content.species[s] then table.insert(order,s) end end
 for _,s in names do if not table.find(order,s) then table.insert(order,s) end end
 local tiles=o.layout.tiles
 local countAcross=4
 local pages=math.ceil(#order/countAcross);local page=clampPage(node,"dexPage",pages)
 local selected=node.species
 if not selected then
  for _,s in order do if seen[s] or caught[s] then selected=s;break end end
  selected=selected or order[1]
 end
 local unlocked=seen[selected] or caught[selected]
 face(o,selected,o.layout.hero,true,not unlocked)
 local owned
 for _,id in p.party or {} do local v=p.voxels[id];if v and v.species==selected then owned=v;break end end
 if not owned then for _,id in optionsTable(p.voxels) do local v=p.voxels[id];if v.species==selected then owned=v;break end end end
 local card=o.layout.readout;plate(o,"SpecimenLabel",card,dusk,slate)
 if unlocked then
  art(o,elementArt[ctx.content.species[selected][2]] or "Rush",region(card,.025,.13,.12,.74))
 end
 text(o,"Species",unlocked and selected or "Unknown",region(card,.171,.01,.51,.94),23,navy,Enum.TextXAlignment.Left)
 if owned then
  text(o,"Level","Lv."..owned.level,region(card,.68,.02,.29,.90),24,navy,right)
  local chip=region(o.layout.hero,.045,.838,.91,.151);plate(o,"HealthPlate",chip,shadeInk,slate)
  local limit=owned.maxHP or ctx.max(owned);hp(o,owned,limit,region(chip,.084,.37,.46,.31))
  text(o,"HP",owned.hp.."/"..limit,region(chip,.56,.08,.35,.81),22,ice,right)
 end
 local px,py,pw,ph=o.rect(tiles)
 local rail=W.frame(o.root,"RecordsBacking",px-3,py-3,pw+6,ph+6,shadeInk)
 W.round(rail,11);W.edge(rail,hex("93728B"),1)
 local list=W.scroll(o.root,"SpeciesRecords",px,py,pw,ph)
 list.ScrollBarThickness=4;list.ScrollBarImageColor3=lemon
 local rowGap=4
 local rowH=math.max(44,math.floor((ph-(countAcross-1)*rowGap)/countAcross))
 list.CanvasSize=UDim2.fromOffset(0,countAcross*(rowH+rowGap)-rowGap)
 local ro={root=list,ctx=o.ctx,skin=nil,width=pw-8,height=rowH,scale=o.scale}
 function ro.rect(box) return box[1]*(pw-8),box[2]*rowH,box[3]*(pw-8),box[4]*rowH end
 for k=1,countAcross do
  local i=(page-1)*countAcross+k;local species=order[i]
  if species then
   local known=seen[species] or caught[species]
   local tile={0,(k-1)*(rowH+rowGap)/rowH,1,1};local active=species==selected
   plate(ro,"RecordTile",tile,dusk,active and mint or slate)
   local portraitW=math.min(.30,rowH/(pw-8))
   face(ro,species,region(tile,.025,.04,portraitW,.91),false,not known)
   local labelX=.047+portraitW
   text(ro,known and "SpeciesName" or "Hidden",known and species or "Unknown",region(tile,labelX,.065,.94-labelX,.51),21,navy,Enum.TextXAlignment.Left)
   local code=("#%03d"):format(i).."  ·  "..(caught[species] and "Caught" or known and "Seen" or "Undiscovered")
   text(ro,"RecordIndex",code,region(tile,labelX,.545,.94-labelX,.32),14,shadeInk,Enum.TextXAlignment.Left)
   hotspot(ro,"Dex_"..i,known and species or "Unknown field record",tile,function()node.species=species;ctx.redraw()end,{picked=active})
  end
 end
 local found=0;for _,species in order do if caught[species] then found+=1 end end
 plate(o,"Records",o.layout.found,dusk);text(o,"Count","Caught "..found.."/"..#order,o.layout.found,23,navy)
 local function nextPage()
  node.dexPage=page%math.max(1,pages)+1;node.species=order[(node.dexPage-1)*countAcross+1];ctx.redraw()
 end
 panelTools(o,{{"‹ Back",ctx.back,"Back"},{"Details",function()ctx.open("Species",nil,{species=selected})end,"Details"},{"Search",function()ctx.open("DexCatalog")end,"SearchCatalog"},{page.."/"..pages.."  ›",nextPage,"NextPage"}})
end
local function map(ctx)
 local o=shell(ctx,"Map");local p=ctx.snapshot().p;local node=ctx.node
 local destination=node.destination or (p.lastWaypoint=="Ridge" and "Ridge" or "Meadow")
 local trail={{.147,.737},{.202,.655},{.279,.623},{.315,.546},{.396,.521},{.457,.430},{.510,.380}}
 for i=2,#trail do
  local a,b=trail[i-1],trail[i]
  local length=math.sqrt(((b[1]-a[1])*o.width)^2+((b[2]-a[2])*o.height)^2)
  local dots=math.max(1,math.floor(length/math.max(7,o.width*.014)))
  for j=0,dots-1 do
   local t=j/dots;local r=math.max(3,math.round(o.width*.007))
   local x=(a[1]+(b[1]-a[1])*t)*o.width;local y=(a[2]+(b[2]-a[2])*t)*o.height
   local dot=W.frame(o.root,"TrailDot",x-r/2,y-r/2,r,r,apricot);W.round(dot,r);W.edge(dot,ice,1)
  end
 end
 local markers={
  {"Clinic","AtlasHeal",{.067,.399,.104,.087}},
  {"Camp","AtlasCamp",{.488,.681,.103,.087}},
  {"Vault","AtlasLock",{.323,.216,.104,.087}}
 }
 for _,point in markers do
  local box=point[3];plate(o,"Landmark_"..point[1],box,dusk,slate)
  art(o,point[2],region(box,.03,.08,.34,.84))
  text(o,"Place",point[1],region(box,.36,.04,.61,.9),12,navy)
 end
 local legend={.028,.892,.607,.065};plate(o,"MapLegend",legend,dusk,slate)
 for i,entry in {{"AtlasCompass","Route"},{"AtlasHeal","Clinic"},{"AtlasCamp","Camp"},{"AtlasLock","Vault"}} do
  local part=cells(legend,i,4,1,.018,0)
  art(o,entry[1],region(part,.04,.09,.27,.81))
  text(o,"LegendItem",entry[2],region(part,.35,.025,.61,.91),13,shadeInk,Enum.TextXAlignment.Left)
 end
 for _,pin in {{"Meadow","Meadow village",o.layout.meadow},{"Ridge","Ridge ruins",o.layout.ridge}} do
  local box=pin[3];plate(o,"Waypoint",box,pin[1]==destination and mint or dusk)
  art(o,"AtlasCompass",region(box,.040,.14,.225,.71))
  text(o,"Destination",pin[1],region(box,.27,.10,.675,.76),22,pin[1]==destination and ice or navy)
  hotspot(o,"Row_"..pin[2],pin[2],box,function()node.destination=pin[1];ctx.redraw()end)
 end
 local card={.643,.196,.326,.754};plate(o,"RegionGuide",card,dusk)
 text(o,"RegionName",destination,region(card,.06,.028,.88,.115),31,navy)
 local sceneBox=region(card,.06,.156,.88,.153)
 local crop=art(o,"PrismRegionMap",sceneBox,true)
 local img=crop:FindFirstChild("Art_PrismRegionMap")
 if img and img.ImageRectSize and img.ImageRectSize.X>0 then
  local source=img.ImageRectSize
  local x,y=destination=="Meadow" and .223 or .796,destination=="Meadow" and .707 or .207
  local _,_,viewportW,viewportH=o.rect(sceneBox)
  local cropW=math.max(1,math.round(source.X*.38))
  local cropH=math.clamp(math.round(cropW*viewportH/viewportW),1,source.Y)
  local offsetX=math.clamp(math.round(x*source.X-cropW/2),0,source.X-cropW)
  local offsetY=math.clamp(math.round(y*source.Y-cropH/2),0,source.Y-cropH)
  img.ImageRectOffset+=Vector2.new(offsetX,offsetY)
  img.ImageRectSize=Vector2.new(cropW,cropH)
  W.round(img,math.max(3,math.floor(viewportH*.12)))
 end
 local encounters=ctx.content.zones[destination] or {};local lo,hi=math.huge,0
 for _,entry in encounters do lo=math.min(lo,entry[3]);hi=math.max(hi,entry[4]) end
 if #encounters>0 then text(o,"Levels","Wild Lv. "..lo.."–"..hi,region(card,.04,.314,.92,.08),18,shadeInk) end
 text(o,"Encounters","Encounters",region(card,.065,.403,.85,.082),19,navy,Enum.TextXAlignment.Left)
 for i=1,math.min(4,#encounters) do
  face(o,encounters[i][1],cells(region(card,.063,.493,.874,.144),i,math.min(4,#encounters),1,.024,0))
 end
 local services=destination=="Meadow" and {{"AtlasHeal","Clinic"},{"AtlasStore","Shop"},{"AtlasNursery","Nursery"}} or {{"AtlasLock","Vault"},{"AtlasBadge","Trial"}}
 for n,entry in services do
  local cell=cells(region(card,.044,.650,.912,.131),n,#services,1,.025,0)
  art(o,entry[1],region(cell,.23,0,.54,.56))
  text(o,"Services",entry[2],region(cell,0,.53,1,.46),13,shadeInk)
 end
 local can=p.travel and p.travel[destination]
 plate(o,"TravelButton",o.layout.travel,can and mint or shadeInk)
 text(o,can and "TravelLabel" or "Locked",can and "Travel" or "Trail badge needed",region(o.layout.travel,.055,.08,.89,.80),can and 28 or 18,ice)
 hotspot(o,"Travel","Travel to "..destination,o.layout.travel,can and function()ctx.send("Travel",{to=destination},ctx.close)end or nil)
 panelTools(o,{{"‹ Back",ctx.back,"Back"},{"Homestead",function()ctx.send("Travel",{to="Home"},ctx.close)end,"Row_Your homestead"},{"Return to field",function()ctx.send("Travel",{to="Return"},ctx.close)end,"Row_Return to the field"}})
end
local function activities(ctx)
 local l=ctx.l
 local footer=l.compact and 48 or 58
 local x,y,w,h=W.modalBounds(l,l.w<520 and 1.19 or 1.72,footer)
 local pad=math.clamp(math.round(w*.023),7,20)
 local gap=math.clamp(math.round(w*.014),5,12)
 local header=math.clamp(math.round(h*.17),46,68)
 local plum=Color3.fromHex("392538")
 local cream=Color3.fromHex("FFF3D9")
 local shade=W.frame(ctx.root,"Shade",0,0,l.w,l.h,Color3.fromHex("211522"));shade.BackgroundTransparency=.52;shade.Active=true
 local group=W.frame(shade,"PageGroup",x+w/2,y+(h+footer)/2,w,h+footer,plum)
 group.AnchorPoint=Vector2.new(.5,.5);W.round(group,18);W.edge(group,Color3.fromHex("CAAA85"),2)
 local panel=W.frame(group,"CandyActivities",0,0,w,h)
 local tools=W.frame(group,"PageTools",0,h,w,footer)
 local function route(id)return function()ctx.open(id,ctx.node.marker)end end
 local function control(host,key,label,bx,by,bw,bh,color,fn)
  local button=W.new("TextButton",host,key,{Text="",Active=true,Selectable=true,AutoButtonColor=false,BackgroundColor3=color,BorderSizePixel=0})
  W.place(button,bx,by,bw,bh);W.round(button,12);button:SetAttribute("ActionLabel",label)
  local face=W.frame(button,"Face",bw/2,bh/2,bw,bh);face.AnchorPoint=Vector2.new(.5,.5)
  W.new("UIScale",face,"Lift",{Scale=1});table.insert(W.buttons,button);W.bind(button,fn,nil,key=="Back")
  return face
 end
 local emblem=header*.72
 W.art(panel,"PreviewActivities",pad,(header-emblem)/2,emblem,emblem)
 W.fit(W.label(panel,"PageTitle","Field activities",pad+emblem+6,0,w-pad*2-emblem-75,header,34,cream),37)
 local backW=math.min(92,math.max(53,w*.115))
 local back=control(panel,"Back","Back",w-pad-backW,(header-44)/2,backW,44,Color3.fromHex("584153"),ctx.back)
 W.fit(W.label(back,"Caption","‹ Back",3,0,backW-6,44,17,cream,middle),18)
 local profile=ctx.snapshot().p
 local crop=profile.farm and profile.farm.ready
 local egg=profile.egg
 local cards={
  {"Harvest","Home","PreviewArtSeed","FieldGardenArt","257357",crop and (os.time()>=crop and "Crop ready" or "Crop growing") or "Plant a seed"},
  {"Craft","Craft","PreviewArtCraft","FieldForgeArt","984C28",tostring((profile.bag or {}).Reed or 0).." reeds owned"},
  {"Hatch","Breed","PreviewArtEgg","FieldNestArt","794878",egg and (os.time()>=(egg.ready or 0) and "Ready to hatch" or "Incubating") or "Choose parents"},
 }
 local cw=(w-pad*2-gap*2)/3;local ch=h-header-4
 for i,q in cards do
  local tone=Color3.fromHex(q[5])
  local face=control(panel,q[1],q[1],pad+(i-1)*(cw+gap),header,cw,ch,tone,route(q[2]))
  local info=math.clamp(math.round(ch*.29),47,78);local sceneH=ch-info
  local host=W.frame(face,"Illustration",2,2,cw-4,sceneH,tone);host.ClipsDescendants=true;W.round(host,11)
  local pic=W.skin(host,q[3],0,0,cw-4,sceneH,true)
  local img=pic:FindFirstChild("Art_"..q[3])
  if not img then pic:Destroy();pic=W.skin(host,q[4],0,0,cw-4,sceneH,true);img=pic:FindFirstChild("Art_"..q[4]) end
  if img then img.ScaleType=Enum.ScaleType.Fit;W.round(img,11) end
  local inner=math.max(5,cw*.055)
  W.fit(W.label(face,"Activity",q[1],inner,sceneH+2,cw-2*inner-17,info*.53,28,cream),30)
  W.fit(W.label(face,"Arrow","›",cw-inner-17,sceneH+2,17,info*.55,27,cream,middle),28)
  W.fit(W.label(face,"Status",q[6],inner,sceneH+info*.53,cw-inner*2,info*.42,16,Color3.fromHex("FFF1DB")),17)
 end
 local fw=(w-pad*2-2*gap)/3
 for i,q in {{"FieldJournal","Journal","JournalExtras","PreviewJournal"},{"Survey","Survey","Quest","PreviewMap"},{"Gather","Gather","Gather","PreviewGather"}} do
  local bh=math.max(44,footer-10)
  local face=control(tools,q[1],q[2],pad+(i-1)*(fw+gap),(footer-bh)/2,fw,bh,Color3.fromHex("F8E7C9"),route(q[3]))
  local sz=math.min(bh*.72,fw*.28);local inset=math.min(12,fw*.05)
  W.art(face,q[4],inset,(bh-sz)/2,sz,sz)
  W.fit(W.label(face,"Caption",q[2],inset+sz+2,0,fw-sz-inset*2-2,bh,19,plum,middle),20)
 end
 W.pop(group,"FieldActivities")
end
local function settings(ctx)
 local o=shell(ctx,"Settings");local p=ctx.snapshot().p
 local rowRegion=o.layout.rows
 for i,q in {{"sound","Game sound","AtlasSound"},{"effects","Battle effects","AtlasStar"},{"motion","Creature and interface motion","PreviewGale"}} do
  local key,label=q[1],q[2];local enabled=(p.settings or {})[key]~=false
  local row=cells(rowRegion,i,1,3,0,.045)
  plate(o,"Preference",row,dusk,slate)
  art(o,q[3],region(row,.02,.16,.15,.68))
  text(o,"Option",({"Sound","Effects","Motion"})[i],region(row,.19,.10,.44,.80),28,navy,Enum.TextXAlignment.Left)
  local toggle=region(row,.67,.22,.29,.56)
  plate(o,"SwitchTrack",toggle,enabled and mint or slate)
  text(o,"SwitchState",enabled and "On" or "Off",toggle,20,enabled and ice or navy)
  local b=hotspot(o,"Row_"..label,label..(enabled and " on" or " off"),row,function()ctx.send(key=="effects" and "Effects" or "Setting",{id=key})end)
  b:SetAttribute("State",enabled)
 end
 panelTools(o,{{"‹ Back",ctx.back,"Back"}})
end
local function social(ctx)
 local o=shell(ctx,"Social");local s=ctx.snapshot();local node=ctx.node;local peers=s.peers or {}
 local pages=math.max(1,math.ceil(#peers/2));local page=clampPage(node,"trainerPage",pages)
 if #peers==0 then
  local panel={.076,.640,.848,.235}
  plate(o,"QuietField",panel,shadeInk,slate)
  text(o,"Waiting","No trainers nearby",region(panel,.045,.075,.91,.45),28,ice,Enum.TextXAlignment.Left)
  text(o,"MultiplayerHint","Trainers in this server appear here.",region(panel,.045,.55,.91,.32),18,ice,Enum.TextXAlignment.Left)
 end
 for i=1,math.min(2,#peers) do
  local p=peers[(page-1)*2+i];local card=cells(o.layout.cards,i,2,1,.042,0)
  local portrait=region(card,.04,.015,.92,.59);local nameTag=region(card,.055,.60,.89,.14)
  plate(o,"TrainerCard",card,dusk,slate);plate(o,"TrainerName",nameTag,dusk)
  if p then
   local x,y,w,h=o.rect(portrait)
   W.place(W.new("ImageLabel",o.root,"Avatar_"..p.id,{BackgroundTransparency=1,BorderSizePixel=0,ScaleType=Enum.ScaleType.Fit,Image="rbxthumb://type=AvatarBust&id="..p.id.."&w=180&h=180"}),x,y,w,h)
   text(o,"Trainer",p.name,nameTag,29,navy)
   hotspot(o,"Row_"..p.name,p.name,region(card,.04,.005,.92,o.height<300 and .60 or .69),function()ctx.open("InvitePeer",node.marker,{peerName=p.name,user=p.id})end)
  else
   local empty=region(portrait,.25,.12,.50,.74)
   art(o,"CandyNavSocial",empty)
   text(o,"Waiting","Open slot",nameTag,24,C.muted)
  end
  for j,kind in {"Duel","Trade"} do
   local btn=cells(region(card,.015,.754,.97,.241),j,2,1,.022,0)
   local go=p and function()ctx.send("Invite",{kind=kind,user=p.id})end or nil
   plate(o,"Invitation",btn,p and (kind=="Duel" and shadeInk or mint) or dusk,slate)
   art(o,kind=="Duel" and "PreviewFight" or "PreviewTrade",region(btn,.059,.16,.24,.68))
   text(o,"InvitationLabel",kind,region(btn,.29,0,.69,1),18,p and ice or slate)
   local button=hotspot(o,kind.."_"..(p and p.id or i),kind,btn,go)
   if not p then button.BackgroundColor3=navy;button.BackgroundTransparency=.46;W.round(button,math.max(5,button.Size.Y.Offset*.28)) end
  end
 end
 local n=#(s.invites or {});local tools={{"‹ Back",ctx.back,"Back"},{n>0 and "Invites ("..n..")" or "Party & trade",function()ctx.open("SocialHub",node.marker)end,"SocialControls"}}
 if pages>1 then table.insert(tools,{page.."/"..pages.."  ›",pager(node,"trainerPage",page%pages+1,ctx),"MoreTrainers"}) end
 if #(s.group or {})>0 then table.insert(tools,{"Your group",function()ctx.open("SocialHub",node.marker)end,"Group"}) end
 panelTools(o,tools)
end
local function damageBadge(o,box,amount)
 local x,y,w,h=o.rect(box);local holder=W.frame(o.root,"DamageBadge",x,y,w,h)
 local red=Color3.fromHex("B62149");local rim=math.clamp(math.round(h*.065),1,4)
 for i,rotation in {-13,13,0} do
  local plate=W.frame(holder,"Burst"..i,w*.07,h*.13,w*.86,h*.72,red)
  plate.Rotation=rotation;W.round(plate,h*.14);W.edge(plate,navy,rim)
 end
 local core=W.frame(holder,"Face",w*.11,h*.17,w*.78,h*.63,red);W.round(core,h*.15)
 local t=W.label(holder,"Amount","-"..tostring(amount),w*.06,0,w*.88,h,27,ice,middle)
 W.fit(t,h*.71)
end
local function battleLog(ctx)
 local log=ctx.log or {};local pages=math.max(1,math.ceil(#log/2));local node=ctx.node
 if node.transcript then
  local list=ctx.page("Battle transcript")
  ctx.row(list,"Comic view",nil,function()node.transcript=nil;ctx.redraw()end)
  for i=#log,1,-1 do ctx.row(list,log[i],nil,nil,"AtlasLog") end
  return
 end
 local o=shell(ctx,"Log")
 if #log==0 then
  local panel={.085,.622,.83,.251}
  plate(o,"EmptyJournal",panel,shadeInk,slate)
  text(o,"Entry","No battles yet",region(panel,.045,.09,.91,.44),28,ice,Enum.TextXAlignment.Left)
  text(o,"FieldHint","Battle a wild Voxel to record your first turn.",region(panel,.045,.55,.91,.34),18,ice,Enum.TextXAlignment.Left)
  panelTools(o,{{"‹ Back",ctx.back,"Back"}})
  return
 end
 local page=clampPage(node,"journalPage",pages);local last=#log-(page-1)*2
 local first=math.max(1,last-1)
 for row=1,math.min(2,last-first+1) do
  local i=first+row-1;local message=i<=last and log[i] or nil
  local meta=ctx.logDetails and ctx.logDetails[i];local species=meta and meta.species
  if not species and message then for _,s in optionsTable(ctx.content.species) do if message:find(s,1,true) then species=s;break end end end
  local strip=cells(o.layout.entries,row,1,2,0,.042)
  plate(o,"TurnCard",strip,dusk,slate)
  local picture=region(strip,row==1 and .025 or .63,.04,.33,.93)
  local move=meta and meta.move or message and ctx.content.moves[message] and message
  if message then
   if species then face(o,species,picture,false) else
    local tile=region(picture,.19,.12,.62,.75);plate(o,"MoveTile",tile,slate,dusk)
    art(o,move or "PreviewJournal",region(tile,.14,.12,.72,.76))
   end
  end
  local caption=message or (row==1 and "No battles yet" or "Explore to find wild Voxels.")
  if not message and #log>0 then caption="" end
  local amount=meta and meta.kind=="damage" and type(meta.amount)=="number" and meta.amount>0 and math.floor(meta.amount)
  local attack=meta and (meta.kind=="windup" or meta.kind=="attack") and move and ctx.content.moves[move]
  if amount and species then
   caption=species.." lost "..amount.." HP!"
  elseif attack and message and not message:match("[!?.]$") then caption=message.."!" end
  if amount then damageBadge(o,region(picture,.53,.005,.51,.43),amount) end
  local speech=region(strip,row==1 and .39 or .10,.14,.505,.72)
  plate(o,"Caption",speech,navy)
  local words=region(speech,.055,.06,.89,.87)
  if attack and o.width*speech[3]>=155 then
   art(o,move,region(speech,.04,.19,.21,.62));words=region(speech,.27,.07,.66,.85)
  end
  local entry=text(o,"Entry",caption,words,amount and 32 or 27,navy,middle,true)
  entry:SetAttribute("PlainText",message)
  local marker=message and (meta and meta.turn and "T"..meta.turn or "#"..i) or "•"
  local badge=region(strip,.00,.01,.14,.36)
  plate(o,"TurnLabel",badge,shadeInk,slate);text(o,"Mark",marker,region(badge,.09,.10,.82,.76),18,ice)
 end
 local tools={{"‹ Back",ctx.back,"Back"}}
 if pages>1 then
  table.insert(tools,{"‹ Newer",page>1 and pager(node,"journalPage",page-1,ctx) or nil,"Newer"})
  table.insert(tools,{"Older "..page.."/"..pages.." ›",page<pages and pager(node,"journalPage",page+1,ctx) or nil,"Older"})
 end
 if #log>0 then table.insert(tools,{"Transcript",function()node.transcript=true;ctx.redraw()end,"Transcript"}) end
 panelTools(o,tools)
end
local screens={Dex=dex,Map=map,Activities=activities,Social=social,Settings=settings,Log=battleLog}
function Pages.open(ctx,page)
 local render=screens[page]
 if not render then return false end
 render(ctx);return true
end
return Pages
