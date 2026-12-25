return function(l, context)
 local W,C,Menus,wild,center=context.W,context.C,context.Menus,context.wild,context.center
 local Input,Gui,surface=context.Input,context.Gui,context.surface
 local glass,pill,glassButton=context.glass,context.pill,context.glassButton
 local content,starterNames,bootStarter=context.content,context.starterNames,context.bootStarter
 local starterState=context.starterState
 local selection=context.selection
 local w,h=l.w,l.h
 local base=W.frame(surface,"StarterGlade",0,0,w,h);base.Active=true
 if starterState~="choose" then
  if Menus.loading then
   Menus.loading({root=base,l=l},starterState=="retry" and "Reconnect to your field journal" or "Opening your field journal…",starterState=="retry" and function() bootStarter(nil) end or nil);return
  end
  pill(base,"Loading",starterState=="retry" and "Reconnect to your field journal" or "Opening your field journal…",w*.5-math.min(180,w*.44),h*.43,math.min(360,w*.88),46)
  if starterState=="retry" then W.action(base,"Retry","Try again",w*.5-65,h*.43+58,130,46,function() bootStarter(nil) end,C.gold) end
  return
 end
 local headW=math.min(w*.36,math.clamp(238*l.k,148,290))
 local banner=glass(base,"StarterTitle",l.pad,l.pad,headW,headW*.24,wild.foam)
 W.art(banner,"PreviewArtBadge",8,4,headW*.19,headW*.19)
 W.fit(W.label(banner,"Title","Choose a partner",headW*.23,0,headW*.73,headW*.24,23,wild.cloud),25)
 local cardW=math.min(w-117,l.compact and 241 or math.clamp(w*.32,244,410))
 local cardH=math.min(cardW*.254,l.compact and 55 or h*.173)
 local ch=l.compact and 44 or math.max(48,cardH*.59)
 local trayH=cardH+ch+math.max(8,h*.012)
 local heroBottom=h-trayH+2
 local heroH=math.min(heroBottom*.96,w*.74);local heroW=math.min(w*.48,heroH*1.28)
 local sideH=heroH*.68;local sideW=math.min(w*.28,sideH*1.22)
 local cycle=context.cycle
 local function shadow(x,bottom,width,height)
  W.skin(base,"StudioShadow",x-width*.57,bottom-height*.85,width*1.14,height*1.7,true)
 end
 for _,offset in {-1,1} do
  local i=(selection.index-1+offset)%3+1;local x=(offset<0 and .21 or .79)*w-sideW/2
  shadow(x+sideW*.5,heroBottom-heroH*.12-sideH*.13,sideW*.49,math.max(5,sideH*.05))
  W.portrait(base,starterNames[i],x,heroBottom-sideH-heroH*.12,sideW,sideH,true,false)
  local hit=W.new("TextButton",base,"Choose_"..starterNames[i],{Text="",BackgroundTransparency=1,AutoButtonColor=false,Active=true,Selectable=true})
  W.place(hit,x,heroBottom-sideH-heroH*.12,sideW,sideH);table.insert(W.buttons,hit);W.bind(hit,function() cycle(offset) end)
 end
 shadow(w*.5,heroBottom-heroH*.10,heroW*.53,math.max(8,heroH*.052))
 local id=starterNames[selection.index];local hero=W.portrait(base,id,(w-heroW)/2,heroBottom-heroH,heroW,heroH,true,true)
 local y=heroBottom;local x=(w-cardW)/2
 local card=glass(base,"StarterName",x,y,cardW,cardH,wild.foam)
 local element=content.species[id][2]:upper()
 local mark=id=="Fox" and "PreviewEmber" or id=="Stag" and "PreviewLeaf" or "PreviewStone"
 local icon=cardH*.72;W.art(card,mark,cardW*.185,(cardH-icon)*.44,icon,icon)
 local sx=cardW*.39
 W.fit((W.label(card,"Species",id:upper(),sx,cardH*.025,cardW*.44,cardH*.64,44,wild.cloud,center)),cardH*.78)
 W.fit(W.label(card,"Element",element,sx,cardH*.61,cardW*.44,cardH*.26,22,wild.night,center),cardH*.32)
 local arrowW=l.compact and 44 or math.max(45,cardH*.72)
 local _,prev=glassButton(base,"Previous","Previous starter",x-arrowW-7,y,arrowW,math.max(44,cardH),function() cycle(-1) end,wild.foam,true)
 W.label(prev,"Arrow","‹",0,0,arrowW,math.max(44,cardH),32,wild.cloud,center)
 local _,nextFace=glassButton(base,"Next","Next starter",x+cardW+7,y,arrowW,math.max(44,cardH),function() cycle(1) end,wild.foam)
 W.label(nextFace,"Arrow","›",0,0,arrowW,math.max(44,cardH),32,wild.cloud,center)
 local cw=cardW*.76
 local _,face=glassButton(base,"Choose","Choose "..id,(w-cw)/2,y+cardH+2,cw,ch,function() bootStarter(id) end,wild.apricot,false,true)
 W.fit((W.label(face,"Label","CHOOSE "..id:upper(),cw*.08,ch*.12,cw*.84,ch*.74,32,wild.cloud,center)),ch*.75)
 if not selection.ready then
  selection.warmAt=selection.warmAt or os.clock()
  local cover=W.frame(base,"StarterLoadingCover",0,0,w,h,wild.night);cover.Active=true;cover.ZIndex=10
  local busyPanel=Menus.loading({root=cover,l=l},"Meeting your starter companions…")
  if busyPanel then busyPanel.ZIndex=11 end
  local waitingButtons={}
  for _,button in W.buttons do if button:IsDescendantOf(base) then button.Visible=false;table.insert(waitingButtons,button) end end
  task.spawn(function()
   while cover.Parent and context.isChoosing() do
    local image=banner:FindFirstChildWhichIsA("ImageLabel",true)
    local world=hero:FindFirstChildWhichIsA("WorldModel")
    local ready=image and image.IsLoaded and world and world:FindFirstChildWhichIsA("BasePart",true) and hero.CurrentCamera
    if ready or os.clock()-selection.warmAt>=5 then
     selection.ready=true
     for _,button in waitingButtons do if button.Parent then button.Visible=true end end
     cover:Destroy()
     if Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=base.Choose end
     break
    end
    task.wait(.08)
   end
  end)
 end
end
