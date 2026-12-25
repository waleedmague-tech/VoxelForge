local RS=game:GetService("ReplicatedStorage")
local Tween=game:GetService("TweenService")
local Players=game:GetService("Players")
local Art=require(RS:WaitForChild("MeadowArt"))
local Actors=require(RS:WaitForChild("MeadowActors"))
local Sounds=require(RS:WaitForChild("MeadowSounds"))
local W={}
local live,spares,scrolls,positions={},{},{},{}
local currentPage,entranceKey
local healthMemory={}
W.buttons={}
function W.begin(root,page)
 W.pageChanged=currentPage~=page
 if W.pageChanged then entranceKey=nil end
 table.clear(W.buttons)
 table.clear(positions)
 for _,s in scrolls do if s.Parent and currentPage==page then positions[s.Name]=s.CanvasPosition end end
 table.clear(scrolls);currentPage=page
 for v,key in live do
  if v.Parent then v.Parent=nil;spares[key]=spares[key] or {};table.insert(spares[key],v) end
 end
 table.clear(live)
 W.clear(root)
end
function W.finish()
 for _,list in spares do for _,v in list do v:Destroy() end end
 table.clear(spares)
end
local rgb=Color3.fromHex
W.C={
 ink=rgb("251A29"), deep=rgb("241A26"), teal=rgb("402D42"), tealLight=rgb("625065"),
 paper=rgb("FFF1D8"), light=rgb("FFF9EB"), cream=rgb("FFE9C4"), gold=rgb("F5C275"),
 brass=rgb("C9A57E"), leaf=rgb("A6D65E"), mint=rgb("A3DDBB"), coral=rgb("F17A86"),
 ocean=rgb("99D7D5"), violet=rgb("CAADF0"), muted=rgb("D7C6B5"), slate=rgb("67556C"),
 plum=rgb("442B43"), dark=rgb("231925"), jade=rgb("419974"), raspberry=rgb("D25467"),
 amber=rgb("F5C275"), lavender=rgb("C29BF2"), edge=rgb("806151"),
}
W.offset=UDim2.fromOffset
W.scale=UDim2.fromScale
function W.new(class,parent,name,properties)
 local v=Instance.new(class)
 v.Name=name
 for k,value in properties or {} do v[k]=value end
 v.Parent=parent
 return v
end
function W.place(v,x,y,w,h)
 v.Position=UDim2.fromOffset(math.round(x),math.round(y))
 v.Size=UDim2.fromOffset(math.max(1,math.round(w)),math.max(1,math.round(h)))
 return v
end
function W.clear(v) for _,child in v:GetChildren() do child:Destroy() end end
function W.frame(p,name,x,y,w,h,color)
 return W.place(W.new("Frame",p,name,{BorderSizePixel=0,BackgroundColor3=color or W.C.deep,BackgroundTransparency=color and 0 or 1}),x,y,w,h)
end
function W.round(v,r) return W.new("UICorner",v,"Corners",{CornerRadius=UDim.new(0,r or 12)}) end
function W.edge(v,color,n)
 return W.new("UIStroke",v,"Edge",{Color=color or W.C.cream,Thickness=n or 2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round})
end
function W.gradient(v,top,bottom)
 v.BackgroundColor3=Color3.new(1,1,1)
 return W.new("UIGradient",v,"Color",{Color=ColorSequence.new(top,bottom),Rotation=90})
end
function W.panel(p,name,x,y,w,h,base,r)
 local v=W.frame(p,name,x,y,w,h,base or W.C.deep)
 W.round(v,r or 15);W.edge(v,W.C.cream,2)
 return v
end
local function motion() return Players.LocalPlayer:GetAttribute("VW_motion")~=false end
-- The native selection renderer copies this template. Gamepad focus is painted
-- inside the selected widget so transparent artwork keeps its silhouette.
local clearSelection=W.new("ImageLabel",nil,"ClearSelection",{Image="",BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.fromScale(1,1)})
function W.bind(button,callback,edge,back)
 local hover,selected,pressed=false,false,false
 local original=edge and edge.Color
 button.AutoButtonColor=false;button.SelectionImageObject=clearSelection
 local pointer=button:FindFirstChild("FocusPin")
 if not pointer then
  pointer=W.frame(button,"FocusPin",0,0,16,18)
  pointer.Position=UDim2.new(0,2,.5,0);pointer.AnchorPoint=Vector2.new(0,.5);pointer.ZIndex=button.ZIndex+8;pointer.Visible=false
  for i,angle in {39,-39} do
   local mark=W.frame(pointer,"Mark"..i,1,i==1 and 4 or 11,13,5,W.C.gold)
   mark.Rotation=angle;mark.ZIndex=pointer.ZIndex;W.round(mark,3);W.edge(mark,W.C.deep,1.4)
  end
 end
 local running,tilt
 local function level(angle)
  local face=button:FindFirstChild("Face")
  if not face then return end
  if tilt then tilt:Cancel();tilt=nil end
  if not motion() then face.Rotation=0;return end
  if angle==0 and face.Rotation==0 then return end
  tilt=Tween:Create(face,TweenInfo.new(.12,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Rotation=angle})
  tilt:Play()
 end
 local function stop()
  if running then running:Cancel();running=nil end
 end
 local function animate(release)
  stop()
  local face=button:FindFirstChild("Face")
  local lift=face and face:FindFirstChild("Lift")
  pointer.Visible=selected or (hover and (not lift or not motion()))
  if edge then edge.Color=(hover or selected) and W.C.amber or original end
  if not lift then return end
  if not motion() then lift.Scale=1;return end
  local factor=pressed and .93 or (selected or hover) and 1.048 or 1
  running=Tween:Create(lift,TweenInfo.new(pressed and .07 or release and .27 or .17,release and Enum.EasingStyle.Back or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=factor})
  running:Play()
 end
 button.MouseEnter:Connect(function() hover=true;animate() end)
 button.MouseLeave:Connect(function() hover=false;pressed=false;level(0);animate() end)
 button.MouseMoved:Connect(function(x)
  if not hover or not motion() or button.AbsoluteSize.Y<72 or button.AbsoluteSize.X<72 then return end
  local t=(x-button.AbsolutePosition.X)/math.max(1,button.AbsoluteSize.X)
  level(math.clamp((t-.5)*5,-2.5,2.5))
 end)
 button.SelectionGained:Connect(function() selected=true;animate();Sounds.ui("focus") end)
 button.SelectionLost:Connect(function() selected=false;pressed=false;animate() end)
 button.InputBegan:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 or input.KeyCode==Enum.KeyCode.ButtonA then pressed=true;animate() end
 end)
 button.InputEnded:Connect(function() if pressed then pressed=false;animate(true) end end)
 button.Destroying:Connect(function()stop();if tilt then tilt:Cancel() end end)
 button.Activated:Connect(function() if not button.Active then return end;Sounds.ui(back and "back" or "confirm");callback() end)
end
function W.button(p,name,x,y,w,h,color,fn,r,back)
 local b=W.place(W.new("TextButton",p,name,{AutoButtonColor=false,Text="",BackgroundColor3=color or W.C.paper,BorderSizePixel=0,Selectable=fn~=nil,Active=fn~=nil}),x,y,w,h)
 W.round(b,r or 12);local edge=W.edge(b,W.C.cream,2)
 if fn then table.insert(W.buttons,b);W.bind(b,fn,edge,back) end
 return b
end
function W.label(p,name,value,x,y,w,h,px,tone,align,heavy)
 local t=W.place(W.new("TextLabel",p,name,{BackgroundTransparency=1,Text=tostring(value or ""),TextSize=px,TextColor3=tone or W.C.ink,Font=heavy==false and Enum.Font.BuilderSansMedium or Enum.Font.BuilderSansBold,TextXAlignment=align or Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd}),x,y,w,h)
 return t
end
function W.outline(t)
 t.TextStrokeTransparency=.15;t.TextStrokeColor3=W.C.deep
 return t
end
function W.fit(t,limit)
 t.TextScaled=true;t.TextTruncate=Enum.TextTruncate.None
 W.new("UITextSizeConstraint",t,"ReadableRange",{MinTextSize=10,MaxTextSize=math.max(10,math.floor(limit))})
 return t
end
function W.wrap(p,name,text,x,y,w,h,px,tone)
 local t=W.label(p,name,text,x,y,w,h,px,tone,nil,false);t.TextWrapped=true;t.TextTruncate=Enum.TextTruncate.None
 return t
end
function W.action(p,name,label,x,y,w,h,fn,color,back)
 local b=W.button(p,name,x,y,w,h,color or W.C.paper,fn,math.min(18,h/2),back)
 W.label(b,"Label",label,4,0,w-8,h,math.clamp(h*.43,15,24),W.C.ink,Enum.TextXAlignment.Center)
 return b
end
function W.art(p,key,x,y,w,h)
 local host=W.frame(p,key.."Art",x,y,w,h)
 Art.paint(host,key)
 return host
end
function W.skin(p,key,x,y,w,h,stretch)
 local host=W.frame(p,key.."Skin",x,y,w,h);local image=Art.paint(host,key)
 if image and stretch then image.ScaleType=Enum.ScaleType.Stretch end
 return host
end
-- Responsive enamel uses the colors of the PhotoCraft masters. Native corners and
-- strokes are rasterized at final screen size, including on narrow command chips.
local prismColors={
 PrismPanel={"211725","A48068","4B344A","281E2A"},
 PrismPaper={"9E795A","FFFCF0","FFF7E8","EFDCC1"},
 PrismAction={"6D2239","F9C39C","DB6679","AE3E58"},
 PrismTab={"2F604C","B9E9CF","70C29A","4D9D76"},
 PrismNavy={"281B2C","A88166","695068","39283D"},
}
function W.prism(parent,key,x,y,w,h)
 local tones=prismColors[key]
 if not tones then return W.skin(parent,key,x,y,w,h,true) end
 local host=W.frame(parent,key.."Skin",x,y,w,h)
 local shortest=math.min(w,h)
 local inset=shortest<40 and 2 or 3
 local radius=math.clamp(math.round(shortest*.2),4,16)
 local body=W.frame(host,"EnamelRim",1,1,w-2,h-2,rgb(tones[1]))
 W.round(body,radius)
 local face=W.frame(body,"EnamelFace",inset-1,inset-1,w-inset*2,h-inset*2,rgb(tones[3]))
 W.round(face,math.max(2,radius-inset+1));W.gradient(face,rgb(tones[3]),rgb(tones[4]))
 W.edge(face,rgb(tones[2]),1)
 return host
end
function W.illustrated(p,name,key,label,x,y,w,h,fn,stretch,back)
 local hitW,hitH=fn and math.max(44,w) or w,fn and math.max(44,h) or h
 local b=W.place(W.new("TextButton",p,name,{Text="",AutoButtonColor=false,BackgroundTransparency=1,BorderSizePixel=0,Selectable=fn~=nil,Active=fn~=nil}),x+(w-hitW)*.5,y+(h-hitH)*.5,hitW,hitH)
 b:SetAttribute("ActionLabel",label)
 local face=W.frame(b,"Face",hitW*.5,hitH*.5,w,h);face.AnchorPoint=Vector2.new(.5,.5)
 W.new("UIScale",face,"Lift",{Scale=1});W.skin(face,key,0,0,w,h,stretch)
 if fn then table.insert(W.buttons,b);W.bind(b,fn,nil,back) end
 return b,face
end
function W.enter(v,dx,dy,delay,duration)
 if not motion() then return end
 local target=v.Position
 v.Position=target+UDim2.fromOffset(dx,dy)
 local function reveal()
  if not v.Parent then return end
  local tween=Tween:Create(v,TweenInfo.new(duration or .32,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=target})
  v.Destroying:Connect(function()tween:Cancel()end)
  tween:Play()
 end
 if delay and delay>0 then task.delay(delay,reveal) else reveal() end
end
function W.pop(v,key)
 if key then
  if key==entranceKey then return end
  entranceKey=key
 elseif not W.pageChanged then return end
 if not motion() then return end
 local scale=W.new("UIScale",v,"Entrance",{Scale=.91})
 local reveal=Tween:Create(scale,TweenInfo.new(.33,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1})
 v.Destroying:Connect(function() reveal:Cancel() end);reveal:Play()
 return scale
end
function W.portrait(p,species,x,y,w,h,starter,selected)
 local badge=starter=="badge"
 if badge and (species=="Fox" or species=="Stag" or species=="Cairnback" or species=="Brookfin" or species=="Kitelet") then
  local v=W.skin(p,"Bust"..species,x,y,w,h)
  if #v:GetChildren()>0 then return v end
  v:Destroy()
 end
 local key=species..(badge and ":head" or starter and (selected and ":hero" or ":side") or ":portrait")
 local saved=spares[key] and table.remove(spares[key])
 if saved then saved.Parent=p;W.place(saved,x,y,w,h);live[saved]=key;return saved end
 local v=W.place(W.new("ViewportFrame",p,"Portrait_"..species,{BackgroundTransparency=1,Ambient=Color3.fromRGB(194,201,193),LightColor=Color3.fromRGB(255,242,211),LightDirection=Vector3.new(-.6,-.9,-.75)}),x,y,w,h)
 Actors.preview(v,species,{pose=badge and "badge" or starter and "starter" or "portrait",selected=selected==true})
 live[v]=key
 return v
end
function W.hp(p,name,x,y,w,h,hp,max,track,unit)
 local v=W.frame(p,name,x,y,w,h,W.C.deep);W.round(v,h)
 local ratio=math.clamp(hp/math.max(max,1),0,1)
 local prev=track and healthMemory[track];local from=ratio
 if prev and prev.unit==unit and motion() then
  local elapsed=math.clamp((os.clock()-prev.at)/.24,0,1);from=prev.from+(prev.to-prev.from)*elapsed
 end
 if track and (not prev or prev.to~=ratio or prev.unit~=unit) then healthMemory[track]={from=from,to=ratio,at=os.clock(),unit=unit} end
 local tint=ratio>.5 and W.C.leaf or ratio>.2 and W.C.gold or W.C.coral
 local fill=W.frame(v,"Fill",2,2,math.max(1,(w-4)*from),math.max(2,h-4),tint)
 fill.Visible=from>0 or ratio>0;W.round(fill,h);W.gradient(fill,tint:Lerp(W.C.light,.27),tint)
 if math.abs(from-ratio)>.001 then Tween:Create(fill,TweenInfo.new(.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(math.max(0,(w-4)*ratio),math.max(2,h-4))}):Play() end
 return v
end
function W.scroll(p,name,x,y,w,h)
 local s=W.place(W.new("ScrollingFrame",p,name,{BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=4,ScrollBarImageColor3=W.C.brass,ScrollingDirection=Enum.ScrollingDirection.Y,ElasticBehavior=Enum.ElasticBehavior.WhenScrollable,Active=true}),x,y,w,h)
 table.insert(scrolls,s)
 local prev=positions[name]
 if prev then task.defer(function() if s.Parent then s.CanvasPosition=prev end end) end
 return s
end
-- l is the usable (already inset) GUI viewport. The footer includes its gap.
function W.modalBounds(l,aspect,footer)
 local w,h=l.w,l.h
 local tail=math.max(0,footer or 0)
 local narrow=w<540
 local maxW=narrow and w-16 or math.min(810,w*.72)
 local groupH=h<445 and math.min(h-18,math.max(250,h*.87)) or narrow and h-32 or math.min(612,h*.77)
 local height=math.max(1,math.floor(math.min(584,groupH-tail,maxW/aspect)))
 local width=math.max(1,math.round(height*aspect))
 return math.floor((w-width)*.5),math.floor((h-height-tail)*.5),width,height
end
function W.layout(w,h,touch)
 local compact=w<830 or h<515
 local phone=touch and compact
 local k=math.clamp(math.min(w/1370,h/800),.75,1.32)
 local pad=compact and 8 or math.round(15*k)
 local dockX=phone and math.clamp(math.round(w*.16),64,122) or pad
 local cellW=compact and math.clamp(math.floor((w-dockX-24)/2),76,101) or math.clamp(math.round(137*k),120,160)
 local cellH=compact and 58 or math.clamp(math.round(81*k),72,92)
 local gap=compact and 4 or math.clamp(math.round(7*k),6,8)
 local railW=compact and 52 or math.round(71*k)
 return {w=w,h=h,compact=compact,phone=phone,k=k,pad=pad,dockX=dockX,cellW=cellW,cellH=cellH,gap=gap,railW=railW,
  statusW=math.min(math.floor((w-(compact and 69 or 130)-pad*2)/2),compact and 252 or math.clamp(math.round(336*k),280,385)),statusH=compact and 55 or math.clamp(math.round(78*k),60,91)}
end
return W
