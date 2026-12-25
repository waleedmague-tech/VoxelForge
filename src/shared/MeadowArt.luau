-- Picture assets uploaded for the approved Meadow interface. Server-owned palette
-- pages are requested only when the uploaded original is still unavailable.
local AssetService=game:GetService("AssetService")
local Encoding=game:GetService("EncodingService")
local Art={}
local ids={Pins="rbxassetid://0",Glade="rbxassetid://0",Satchel="rbxassetid://0",Moves="rbxassetid://0"}
local skins={}
local manifest=script:FindFirstChild("AtlasManifest")
if manifest then
	for name,sheet in game:GetService("HttpService"):JSONDecode(manifest.Value) do
		ids[name]="rbxassetid://"..sheet.id
		for key,cell in sheet.rects do
			skins[key]={name=name,cell=cell,stretch=name=="MenuSkins" or key=="NoticeRibbon"}
		end
	end
end
local refreshed={CBNavy="CandyPlateIndigo",CandyBlue="CandyPlateBlue",CandyGreen="CandyPlateMint",CandyRow="CandyPlatePearl",CBAction="CandyPlateMint",CBNext="CandyPlateBlue"}
for _,destination in {"Party","Bag","Dex","Map","Activities","Social","Log","Settings"} do
 refreshed["CandyNav"..destination]="PrismIcon"..destination
 refreshed["WildIcon"..destination]="PrismIcon"..destination
end
for _,species in {"Fox","Stag","Cairnback","Brookfin","Kitelet","Groveheart","Sunflare","Craglord","Rivercrest"} do
 refreshed["CandyHead"..species]="PrismHead"..species
 refreshed["Bust"..species]="PrismHead"..species
end
local aliases={
 Party="Voxels",Bag="Bag",Dex="Dex",Map="Map",Activities="Activities",Social="Trade",Log="Journal",Settings="Settings",
}
for route,key in aliases do
 local glyph="Preview"..key
 if skins[glyph] then
  refreshed["CandyNav"..route]=glyph
  refreshed["WildIcon"..route]=glyph
  refreshed["PrismIcon"..route]=glyph
 end
end
local markers={
 AtlasStar="Badge",AtlasSound="Bell",AtlasCamp="Camp",AtlasMap="Map",AtlasDex="Dex",AtlasStore="Store",
 AtlasCraft="Craft",AtlasNursery="Egg",AtlasQuest="Quests",AtlasSocial="Trade",AtlasLog="Journal",
 AtlasBag="Bag",AtlasBoon="Badge",AtlasGear="Settings",AtlasSettings="Settings",AtlasHeal="Heal",AtlasStorage="Storage",
}
for old,key in markers do
 if skins["Preview"..key] then refreshed[old]="Preview"..key end
end
local slots={}
local preload
-- Warm the visible HUD art first and retain the decoded atlas images for this play session.
if game:GetService("RunService"):IsClient() and manifest then
 local provider=game:GetService("ContentProvider")
 local warm=setmetatable({}, {__mode="v"})
 preload=function(name)
  if warm[name] then return warm[name] end
  local image=Instance.new("ImageLabel");image.Image=ids[name];warm[name]=image
  task.spawn(function()pcall(function()provider:PreloadAsync({image})end)end)
  return image
 end
 for _,name in {"CandyPrismNextClarityGlyphs","CandyPrismNextCreatures","CandyPrismNextEmblems"} do if ids[name] then preload(name) end end
 Art.buffers=warm
end
for i,key in {"Fight","Bag","Voxels","Run","Recall","Flare","Rush","Prism","BrightPrism","Sprout","Salts","Revive","Shard","Reed","Seed","Charm"} do slots[key]=i-1 end
local moveSlots={}
for i,key in {"Root","Boulder","Ripple","Brace","Mend","Spore","Gust","Quake","Arc","Rime","Mirage","Wisp","Struggle"} do moveSlots[key]=i-1 end
slots.Ember=slots.Flare
local cache=setmetatable({}, {__mode="v"})
local loading, retryAfter = {}, {}
local function page(key, original, label)
 if cache[key] then return cache[key] end
 if (retryAfter[key] or 0)>os.clock() or not game:GetService("RunService"):IsClient() then return end
 local job=loading[key]
 if job then job.labels[label]=true;return job.done.Event:Wait() end
 local done=Instance.new("BindableEvent")
 job={done=done,labels=setmetatable({[label]=true},{__mode="k"})}
 loading[key]=job
 local deadline=os.clock()+24
 local function needed()
  if os.clock()>deadline or (original and original.IsLoaded) then return false end
  for image in job.labels do if image.Parent and not image.IsLoaded then return true end end
  return false
 end
 local ok,result=pcall(function()
  local endpoint=script:WaitForChild("ReadAtlasWindow",5)
  if not endpoint then return end
  local parts,first,width,height={},1,0,0
  repeat
   if not needed() then return end
   local bytes,nextIndex,w,h=endpoint:InvokeServer(key,first)
   if bytes==false then task.wait(math.max(.05,nextIndex));continue end
   if type(bytes)~="string" then return end
   table.insert(parts,bytes)
   first,width,height=nextIndex,w,h
  until first==0
  if not needed() then return end
  local raw=Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(table.concat(parts))),Enum.CompressionAlgorithm.Zstd)
  local size=Vector2.new(width,height)
  local count=size.X*size.Y
  local pixels=raw
  if buffer.len(raw)~=count*4 then
   assert(buffer.len(raw)==1024+count,"Unexpected atlas payload length")
   pixels=buffer.create(count*4)
   for start=0,count-1,16384 do
    if start>0 then task.wait();if not needed() then return end end
    for i=start,math.min(count-1,start+16383) do
     buffer.writeu32(pixels,4*i,buffer.readu32(raw,4*buffer.readu8(raw,1024+i)))
    end
   end
  end
  local image=AssetService:CreateEditableImage({Size=size})
  if image then image:WritePixelsBuffer(Vector2.zero,size,pixels) end
  return image
 end)
 if ok and result then cache[key]=result else retryAfter[key]=os.clock()+5 end
 loading[key]=nil
 done:Fire(cache[key])
 task.defer(done.Destroy,done)
 return cache[key]
end
local function resolve(key)
	local i=moveSlots[key] or slots[key]
	local skin=skins[refreshed[key]] or skins[key]
	local sheet=skin and skin.name or moveSlots[key]~=nil and "Moves" or i~=nil and "Pins" or key
 return sheet,i,skin
end
function Art.prepare(key)
 local sheet=resolve(key)
 if preload and ids[sheet] then preload(sheet) end
end
function Art.paint(parent,key)
 local sheet,i,skin=resolve(key)
	if not ids[sheet] then return nil end
	local l=Instance.new("ImageLabel")
	l.Name="Art_"..key;l.BackgroundTransparency=1;l.BorderSizePixel=0;l.Size=UDim2.fromScale(1,1)
	l.ScaleType=sheet=="Glade" and Enum.ScaleType.Crop or sheet=="Satchel" and Enum.ScaleType.Stretch or Enum.ScaleType.Fit
	if i~=nil then l.ImageRectOffset=Vector2.new(i%4*192,math.floor(i/4)*192);l.ImageRectSize=Vector2.new(192,192) end
	if skin then
		local c=skin.cell
		l.ImageRectOffset=Vector2.new(c[1],c[2]);l.ImageRectSize=Vector2.new(c[3],c[4])
		if skin.stretch then l.ScaleType=Enum.ScaleType.Stretch end
	end
	l.ResampleMode=Enum.ResamplerMode.Default
	l.ZIndex=parent.ZIndex
 -- Keep the remote original eligible after an offline fallback. A slow first
 -- request must not force every later sprite to use the palette copy.
 local original=preload and preload(sheet)
 local function preferOriginal()
  if original and original.IsLoaded and l.Parent then l.Image=ids[sheet];return true end
  return false
 end
 local function fallback(im)
  if not im or not l.Parent or preferOriginal() then return end
  l.ImageContent=Content.fromObject(im)
  if original then
   local ready
   ready=original:GetPropertyChangedSignal("IsLoaded"):Connect(function()
    if preferOriginal() then ready:Disconnect() end
   end)
   l.Destroying:Once(function()ready:Disconnect()end)
  end
 end
 l.Image=ids[sheet];l.Parent=parent
 if cache[sheet] and not (original and original.IsLoaded) and not l.IsLoaded then
  fallback(cache[sheet])
 else
  task.delay(1.5,function()
   if not l.Parent or l.IsLoaded then return end
   local image=page(sheet,original,l)
   if image then fallback(image)
   elseif l.Parent and not l.IsLoaded and not preferOriginal() then
    task.delay(5.2,function()
     if l.Parent and not l.IsLoaded and not preferOriginal() then fallback(page(sheet,original,l)) end
    end)
   end
  end)
 end
	return l
end

return Art
