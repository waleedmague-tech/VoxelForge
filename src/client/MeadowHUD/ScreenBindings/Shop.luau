local RS=game:GetService("ReplicatedStorage")
local function connect(context)
local content,itemPaint,itemText=context.content,context.itemPaint,context.itemText
-- Field Outfitter window: the game's catalogue (content.shops / content.items) in, the game's own Buy / Sell commands out
local Shop=require(RS:WaitForChild("VoxelHud"):WaitForChild("ShopApi"))
local ShopArt=require(RS:WaitForChild("VoxelHud"):WaitForChild("ShopArt"))
-- shop shelves group the game's item kinds (display only; prices and rules stay the server's)
local shelfOf={capture="prisms",heal="sprouts",plant="sprouts",revive="revives",cure="revives",held="specials",evolution="specials",furniture="supplies",material="supplies",key="supplies"}
local SHELVES={
 {id="prisms",name="Prisms",icon=ShopArt.cat_prisms,title="Prisms",subtitle="Catch wild Voxels with sparkling prisms!",banner=ShopArt.sh_banner_prisms},
 {id="sprouts",name="Sprouts",icon=ShopArt.cat_sprouts,title="Sprouts",subtitle="Snacks and seeds for your Voxels and garden."},
 {id="revives",name="Revives",icon=ShopArt.cat_revives,title="Revives",subtitle="Get a tired Voxel back on its feet."},
 {id="supplies",name="Supplies",icon=ShopArt.cat_supplies,title="Supplies",subtitle="Everything an explorer needs."},
 {id="specials",name="Specials",icon=ShopArt.cat_specials,title="Specials",subtitle="Rare finds for special Voxels."},
}
local SELL_SHELVES={
 {id="crops",name="Crops",icon=ShopArt.chip_crops},{id="materials",name="Materials",icon=ShopArt.chip_materials},
 {id="resources",name="Resources",icon=ShopArt.chip_resources},{id="other",name="Other",icon=ShopArt.chip_other},
}
local sellShelfOf={heal="crops",plant="crops",material="materials",furniture="materials",capture="resources",evolution="resources"}
local rarityOf={Prism="common",BrightPrism="bright"}
local function itemName(id) return (id:gsub("(%l)(%u)","%1 %2")) end
local function pushShop()
 local state=context.getState()
 if not state then return end
 local p=state.p
 Shop.SetCoins(p.coins or 0)
 Shop.SetLocked(not context.near("Shop") and "Visit the Outfitter in Meadow village to buy and sell." or nil)
 local cats,used,items={}, {}, {}
 for _,id in content.shops do
  local meta=content.items[id]
  if meta then
   local shelf=shelfOf[meta[2]] or "supplies";used[shelf]=true
   local owned=p.bag[id] or 0
   table.insert(items,{id=id,name=itemName(id),paint=itemPaint(id),category=shelf,price=meta[1],owned=owned,
    rarity=rarityOf[id] or "common",description=itemText[id] or "",available=owned<content.stackLimit,maxQty=math.max(1,content.stackLimit-owned)})
  end
 end
 for _,s in SHELVES do if used[s.id] then table.insert(cats,s) end end
 Shop.SetCategories(cats);Shop.SetItems(items)
 local inv={}
 for id,n in p.bag do
  local meta=content.items[id]
  if n>0 and meta and meta[1]>0 then
   table.insert(inv,{id=id,name=itemName(id),paint=itemPaint(id),category=sellShelfOf[meta[2]] or "other",sellPrice=math.floor(meta[1]/2),count=n})
  end
 end
 Shop.SetSellCategories(SELL_SHELVES);Shop.SetInventory(inv)
end
local function open(page)
 if not context.prepareOpen() then return end
 pushShop()
 Shop.Open(page or "buy")
end
-- the server takes one item per command, so a quantity runs as a chain
local function chain(cmd,lines)
 local k,left=1,lines[1] and lines[1].qty or 0
 local function step()
  if not context.getState() or not lines[k] then pushShop();return end
  if left<=0 then k+=1;left=lines[k] and lines[k].qty or 0;return step() end
  left-=1
  context.request(cmd,{id=lines[k].id},function() step() end)
 end
 step()
end
Shop.OnBuy:Connect(function(id,qty) chain("Buy",{{id=id,qty=qty}}) end)
Shop.OnSell:Connect(function(lines) chain("Sell",lines) end)
Shop.OnLocked:Connect(function(note) context.notify(note,"warning") end)
local generation=0
Shop.Changed:Connect(function(field)
 if field~="open" then return end
 generation+=1
 if not Shop.State.open then return end
 local current=generation
 task.spawn(function()
  while current==generation and Shop.State.open do
   task.wait(.5)
   if current~=generation or not Shop.State.open then return end
   if context.getState() then
    Shop.SetLocked(not context.near("Shop") and "Visit the Outfitter in Meadow village to buy and sell." or nil)
   end
  end
 end)
end)
return {open=open, refresh=function() if Shop.State.open then pushShop() end end}
end
return connect 
