-- ShopMenuController: the Field Outfitter. Builds every card / row / chip from VoxelHud.ShopApi data
-- (any number of items and categories), animates it, and reports through Shop.OnBuy / OnSell / OnClose.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")

local Folder = RS:WaitForChild("VoxelHud")
local Shop = require(Folder:WaitForChild("ShopApi"))
local A = require(Folder:WaitForChild("ShopArt"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Shop, "open", "ShopMenu")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local Buy, Cat, Sell = win.Buy, win.Cat, win.Sell
local S = Shop.State
local F = 1920 / 1672
local MERRI = "rbxasset://fonts/families/Merriweather.json"
local SERIF = Font.new(MERRI, Enum.FontWeight.Bold)
local SERIF_H = Font.new(MERRI, Enum.FontWeight.Heavy)
local INK = Color3.fromRGB(20, 10, 34)
local PEARL = Color3.fromRGB(255, 246, 236)
local RED = Color3.fromRGB(255, 120, 120)
local RARITIES = { "common", "uncommon", "rare", "epic", "legendary", "bright" }
local RARITY_NAME = { all = "All Rarities", common = "Common", uncommon = "Uncommon", rare = "Rare", epic = "Epic", legendary = "Legendary", bright = "Bright" }

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function new(class, parent, props)
	local o = Instance.new(class)
	for k, v in props or {} do o[k] = v end
	o.Parent = parent
	return o
end
local function px(x, y) return UDim2.fromOffset(x * F, y * F) end
local function label(parent, name, str, size, font, color, align)
	local t = new("TextLabel", parent, { Name = name, BackgroundTransparency = 1, Text = str, TextSize = size * F, FontFace = font or SERIF,
		TextColor3 = color or PEARL, TextXAlignment = align or Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 8 })
	new("UIStroke", t, { Color = INK, Thickness = 1.6, Transparency = 0.3 })
	return t
end
local function fitText(t, max) -- long names shrink instead of overflowing
	t.TextScaled = true
	new("UITextSizeConstraint", t, { MaxTextSize = math.floor(max * F), MinTextSize = 10 })
end
local function commas(n)
	local s = tostring(math.floor(n))
	repeat local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return s
end

-- ------------------------------------------------------------ shared fx
local function shine(parent, mask)
	local s = new("ImageLabel", parent, { Name = "Shine", BackgroundTransparency = 1, Image = mask, Size = UDim2.fromScale(1, 1), ZIndex = parent.ZIndex + 1 })
	new("UIGradient", s, { Rotation = 22, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) })
	return s
end
local function sweep(o)
	local s = o:FindFirstChild("Shine")
	if not s or reduced then return end
	s.UIGradient.Offset = Vector2.new(-1, 0)
	tween(s.UIGradient, 0.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end
local function pop(o, from)
	local sc = o:FindFirstChildOfClass("UIScale") or new("UIScale", o)
	if reduced then sc.Scale = 1 return end
	sc.Scale = from or 0.85
	tween(sc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
end
local function burst(parent, center, color)
	if reduced then return end
	for k = 1, 8 do
		local a = (k / 8) * math.pi * 2 + math.random() * 0.4
		local s = new("ImageLabel", parent, { BackgroundTransparency = 1, Image = A.fx_sparkle, ImageColor3 = color or Color3.fromRGB(255, 236, 170),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(26 * F, 26 * F), ZIndex = 40 })
		local d = (80 + math.random() * 60) * F
		tween(s, 0.55, { Position = center + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d), ImageTransparency = 1, Size = UDim2.fromOffset(8 * F, 8 * F) }, Enum.EasingStyle.Quint)
		task.delay(0.6, function() s:Destroy() end)
	end
end
local function shake(o)
	if reduced then return end
	local home = o.Position
	task.spawn(function()
		for _, dx in { 10, -8, 6, -4, 2, 0 } do o.Position = home + UDim2.fromOffset(dx * F, 0); task.wait(0.035) end
		o.Position = home
	end)
end
local function hoverable(b, scale, onEnter)
	local sc = b:FindFirstChildOfClass("UIScale") or new("UIScale", b)
	b.MouseEnter:Connect(function()
		tween(sc, 0.15, { Scale = scale or 1.05 }, Enum.EasingStyle.Back)
		local g = b:FindFirstChild("Glow"); if g then tween(g, 0.15, { BackgroundTransparency = 0.88 }) end
		sweep(b); 		if onEnter then onEnter() end
	end)
	b.MouseLeave:Connect(function()
		tween(sc, 0.15, { Scale = 1 })
		local g = b:FindFirstChild("Glow"); if g then tween(g, 0.15, { BackgroundTransparency = 1 }) end
	end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.94 }) end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.18, { Scale = scale or 1.05 }, Enum.EasingStyle.Back) end)
end
-- an item's art: an image id (icon), or paint(host) for art the game draws itself
local function setIcon(lbl, it)
	local old = lbl:FindFirstChild("Painted")
	if old then old:Destroy() end
	if it and it.paint then
		lbl.Image = ""
		local host = new("Frame", lbl, { Name = "Painted", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = lbl.ZIndex })
		pcall(it.paint, host)
		for _, d in host:GetDescendants() do if d:IsA("GuiObject") then d.ZIndex = lbl.ZIndex end end
	else
		lbl.Image = it and it.icon or ""
	end
end
local function enabled(b, on) b.Dim.BackgroundTransparency = on and 1 or 0.45; b.Active = on end

-- ------------------------------------------------------------ view state
local V = {
	cat = "all", search = "", sort = 1, view = "grid", selected = nil, qty = 1,
	catSearch = "", catSort = 1, rarity = "all", catPage = 1,
	sellCat = "all", sellSearch = "", sellSel = {} :: { [string]: number },
}
local SORTS = { { "Name", "name" }, { "Price", "price" }, { "Owned", "owned" } }
local CAT_SORTS = { { "Default", nil }, { "Name", "name" }, { "Price", "price" } }
local RARITY_CYCLE = { "all", "common", "uncommon", "rare", "epic", "legendary", "bright" }
local PAGE_SIZE = 6

local function itemById(id) for _, it in S.items do if it.id == id then return it end end end
local function invById(id) for _, it in S.inventory do if it.id == id then return it end end end
local function catById(id) for _, c in S.categories do if c.id == id then return c end end end
local function matches(it, q) return q == "" or (it.name or ""):lower():find(q:lower(), 1, true) ~= nil end
local function sorted(list, key)
	if not key then return list end
	table.sort(list, function(a, b)
		local x, y = a[key] or 0, b[key] or 0
		if key == "name" then x, y = (a.name or ""):lower(), (b.name or ""):lower() end
		if x == y then return (a.name or "") < (b.name or "") end
		return x < y
	end)
	return list
end
local function buyList()
	local out = {}
	for _, it in S.items do
		if (V.cat == "all" or it.category == V.cat) and matches(it, V.search) then table.insert(out, it) end
	end
	return sorted(out, SORTS[V.sort][2])
end
local function catList()
	local out = {}
	for _, it in S.items do
		local r = it.rarity or "common"
		if it.category == V.cat and matches(it, V.catSearch) and (V.rarity == "all" or r == V.rarity) then table.insert(out, it) end
	end
	return sorted(out, CAT_SORTS[V.catSort][2])
end
local function sellList()
	local out = {}
	for _, it in S.inventory do
		if (it.count or 0) > 0 and (V.sellCat == "all" or it.category == V.sellCat) and matches(it, V.sellSearch) then table.insert(out, it) end
	end
	return sorted(out, "name")
end
local function maxQty(it) return math.max(1, it.maxQty or 99) end

-- ============================================================ detail panels (buy + category)
local function renderDetail(animate)
	local it = V.selected and itemById(V.selected)
	local cost = it and (it.price or 0) * V.qty or 0
	local canAfford = it ~= nil and cost <= (S.coins or 0)
	local can = it ~= nil and it.available ~= false and canAfford and not S.locked
	for _, p in { Buy, Cat } do
		p.Big.Visible, p.ItemName.Visible = it ~= nil, it ~= nil
		p.Qty.Text = it and tostring(V.qty) or ""
		if it then
			setIcon(p.Big, it)
			p.ItemName.Text = it.name or "?"
			if animate then pop(p.Big, 0.55); burst(p, p.Big.Position + UDim2.fromOffset(p.Big.Size.X.Offset / 2, p.Big.Size.Y.Offset / 2)) end
		end
		enabled(p.BuyBtn, can)
	end
	Buy.Total.Text = it and commas(cost) or ""
	Buy.Total.TextColor3 = (it and not canAfford) and RED or PEARL
	Cat.Price.Text = it and commas(cost) or ""
	Cat.Price.TextColor3 = (it and not canAfford) and RED or PEARL
	Cat.Desc.Text = it and (it.available == false and "Sold out for now." or it.description or "") or ""
	local fx = it and it.effects
	Cat.EffectsTitle.Text = (fx and #fx > 0) and (it.effectsTitle or "Effects") or ""
	Cat.Effects.Text = fx and ("•  " .. table.concat(fx, "\n•  ")) or ""
end

-- ============================================================ BUY page
local catRows, cards = {}, {}
local function styleBuySelection()
	for id, c in cards do
		local on = id == V.selected
		tween(c.Sel, 0.18, { ImageTransparency = on and 0 or 1 })
	end
end
local function select(id, animate)
	if V.selected ~= id then V.qty = 1 end
	V.selected = id
	styleBuySelection()
	renderDetail(animate)
end

local function makeCard(it, i, animate)
	local list = V.view == "list"
	local c = new("ImageButton", Buy.Grid, { Name = "Item_" .. it.id, BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i,
		Image = list and A.sh_cat or A.sh_card, ZIndex = 5, Selectable = true })
	if list then c.ScaleType = Enum.ScaleType.Slice; c.SliceCenter = Rect.new(70, 70, 316, 72); c.SliceScale = 66 * F / 142 end
	new("UIScale", c)
	c:SetAttribute("ItemId", it.id)
	local sel = new("ImageLabel", c, { Name = "Sel", BackgroundTransparency = 1, Image = list and A.sh_cat_sel or A.sh_card_sel, ImageTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = list and UDim2.new(1, 8 * F, 1, 10 * F) or UDim2.fromScale(156 / 144, 160 / 150), ZIndex = 5 })
	if list then sel.ScaleType = Enum.ScaleType.Slice; sel.SliceCenter = Rect.new(76, 76, 319, 89); sel.SliceScale = 76 * F / 165 end
	shine(c, list and A.mask_sh_cat or A.mask_sh_card).ZIndex = 9
	local soldOut = it.available == false
	local ic = new("ImageLabel", c, { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 7,
		ImageTransparency = soldOut and 0.55 or 0 })
	setIcon(ic, it)
	new("UIScale", ic)
	if list then
		ic.Position, ic.Size = px(14, 7), px(52, 52)
		local n = label(c, "NameText", it.name or "?", 26, SERIF, PEARL, Enum.TextXAlignment.Left)
		n.Position, n.Size = px(80, 10), UDim2.new(1, -230 * F, 0, 46 * F)
		new("ImageLabel", c, { Name = "Coin", BackgroundTransparency = 1, Image = A.coin, Position = UDim2.new(1, -130 * F, 0, 19 * F), Size = px(28, 28), ZIndex = 8 })
		local p = label(c, "Price", commas(it.price or 0), 26, SERIF_H, PEARL, Enum.TextXAlignment.Left)
		p.Position, p.Size = UDim2.new(1, -96 * F, 0, 12 * F), px(80, 42)
	else
		ic.Position, ic.Size = px(14, 2), px(116, 104)
		local p = label(c, "Price", commas(it.price or 0), 30, SERIF_H, PEARL, Enum.TextXAlignment.Left)
		p.Position, p.Size = px(76, 106), px(64, 36)
		if (it.owned or 0) > 0 then
			local b = new("Frame", c, { Name = "Owned", BackgroundColor3 = Color3.fromRGB(28, 16, 40), BackgroundTransparency = 0.15, AnchorPoint = Vector2.new(1, 0),
				Position = px(138, 6), Size = px(50, 26), ZIndex = 8 })
			new("UICorner", b, { CornerRadius = UDim.new(1, 0) }); new("UIStroke", b, { Color = Color3.fromRGB(220, 190, 240), Transparency = 0.4, Thickness = 1.5 })
			local t = label(b, "Text", "×" .. it.owned, 20, SERIF_H); t.Size = UDim2.fromScale(1, 1); t.ZIndex = 9
		end
	end
	if soldOut then
		local t = label(c, "SoldOut", "Sold out", 22, SERIF_H, Color3.fromRGB(255, 190, 190))
		t.Position, t.Size = list and UDim2.new(1, -240 * F, 0, 12 * F) or px(0, 40), list and px(100, 40) or UDim2.new(1, 0, 0, 30 * F)
		t.ZIndex = 9
	end
	hoverable(c, 1.06, function() if not list then tween(ic.UIScale, 0.2, { Scale = 1.12 }, Enum.EasingStyle.Back) end end)
	c.MouseLeave:Connect(function() if not ic.Parent then return end; tween(ic.UIScale, 0.15, { Scale = 1 }) end)
	c.Activated:Connect(function()
		
		select(it.id, true); pop(c, 0.9)
	end)
	if animate and i <= 20 and not reduced then
		c.UIScale.Scale = 0.6
		task.delay(0.02 * i, function() if not c.Parent then return end; tween(c.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
	end
	cards[it.id] = c
	c.Sel.ImageTransparency = it.id == V.selected and 0 or 1
	return c
end

local function renderGrid(animate)
	for _, c in Buy.Grid:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	table.clear(cards)
	local layout = Buy.Grid:FindFirstChildOfClass("UIGridLayout")
	if V.view == "list" then layout.CellSize, layout.CellPadding = px(606, 66), px(0, 8)
	else layout.CellSize, layout.CellPadding = px(144, 150), px(10, 2) end
	local list = buyList()
	for i, it in list do makeCard(it, i, animate) end
	Buy.Empty.Visible = #list == 0
	Buy.Empty.Text = V.search ~= "" and "No items match your search." or "Nothing for sale here yet."
	Buy.ViewHi.Position = V.view == "grid" and px(1174, 324) or px(1220, 324)
	Buy.SortLabel.Text = SORTS[V.sort][1]
	if animate then Buy.Grid.CanvasPosition = Vector2.zero end
end

local function makeCatRow(parent, c, i, big)
	local w, h = big and 244 or 168, big and 88 or 62
	local r = new("ImageButton", parent, { Name = "Cat_" .. c.id, BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i,
		Image = big and A.sh_cat2 or A.sh_cat, Size = px(w, h), ZIndex = 5, Selectable = true })
	new("UIScale", r)
	new("ImageLabel", r, { Name = "Sel", BackgroundTransparency = 1, Image = big and A.sh_cat2_sel or A.sh_cat_sel, ImageTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(big and 252 / 244 or 172 / 168, big and 96 / 88 or 72 / 62), ZIndex = 5 })
	shine(r, big and A.mask_sh_cat2 or A.mask_sh_cat).ZIndex = 9
	local ic = new("ImageLabel", r, { Name = "Icon", BackgroundTransparency = 1, Image = c.icon or "", ScaleType = Enum.ScaleType.Fit,
		Position = big and px(14, 12) or px(14, 10), Size = big and px(66, 64) or px(44, 42), ZIndex = 7 })
	new("UIScale", ic)
	local t = label(r, "Label", c.name or c.id, big and 36 or 27, SERIF, PEARL, Enum.TextXAlignment.Left)
	t.Position, t.Size = big and px(96, 14) or px(66, 10), big and px(144, 60) or px(98, 42)
	fitText(t, big and 36 or 27)
	hoverable(r, 1.04, function() if not ic.Parent then return end; tween(ic.UIScale, 0.2, { Scale = 1.15 }, Enum.EasingStyle.Back) end)
	r.MouseLeave:Connect(function() if not ic.Parent then return end; tween(ic.UIScale, 0.15, { Scale = 1 }) end)
	return r
end

local setPage -- forward
local function renderBuyCats()
	for _, c in Buy.Cats:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	table.clear(catRows)
	local all = { { id = "all", name = "All", icon = A.cat_all } }
	for _, c in S.categories do table.insert(all, c) end
	for i, c in all do
		local r = makeCatRow(Buy.Cats, c, i, false)
		r.Sel.ImageTransparency = c.id == "all" and 0 or 1
		r.Activated:Connect(function()
						if c.id == "all" then return end
			V.cat = c.id; V.catPage = 1; V.rarity = "all"; V.catSearch = ""; Cat.Search.Text = ""
			setPage("cat")
		end)
		catRows[c.id] = r
	end
end

-- ============================================================ CATEGORY page
local slots, catRows2 = {}, {}
local SLOT_BOX = { { 340, 326 }, { 632, 326 }, { 914, 326 }, { 340, 558 }, { 632, 558 }, { 914, 558 } }
for k, p in SLOT_BOX do
	local s = new("ImageButton", Cat.Slots, { Name = "Slot" .. k, BackgroundTransparency = 1, AutoButtonColor = false, Position = px(p[1], p[2]),
		Size = px(274, 214), ZIndex = 5, Selectable = true })
	new("UIScale", s)
	shine(s, A.mask_sh_rar).ZIndex = 9
	local ring = new("Frame", s, { Name = "Ring", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9 })
	new("UICorner", ring, { CornerRadius = UDim.new(0, 28 * F) })
	new("UIStroke", ring, { Name = "Stroke", Color = Color3.fromRGB(255, 214, 120), Thickness = 4, Transparency = 1 })
	local ic = new("ImageLabel", s, { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Position = px(72, 12), Size = px(130, 112), ZIndex = 7 })
	new("UIScale", ic)
	local n = label(s, "NameText", "", 29, SERIF); n.Position, n.Size = px(16, 122), px(242, 38); fitText(n, 29)
	local c = label(s, "Count", "", 27, SERIF_H); c.Position, c.Size = px(206, 14), px(56, 34)
	local pr = label(s, "Price", "", 31, SERIF_H, PEARL, Enum.TextXAlignment.Left); pr.Position, pr.Size = px(144, 162), px(84, 36)
	local so = label(s, "SoldOut", "Sold out", 22, SERIF_H, Color3.fromRGB(255, 190, 190)); so.Position, so.Size = px(0, 54), UDim2.new(1, 0, 0, 30 * F); so.ZIndex = 9
	hoverable(s, 1.04, function() if not ic.Parent then return end; tween(ic.UIScale, 0.22, { Scale = 1.12 }, Enum.EasingStyle.Back) end)
	s.MouseLeave:Connect(function() if not ic.Parent then return end; tween(ic.UIScale, 0.15, { Scale = 1 }) end)
	s.Activated:Connect(function()
		local id = s:GetAttribute("ItemId"); if not id then return end
		
		select(id, true); pop(s, 0.9)
		for _, o in slots do tween(o.Ring.Stroke, 0.18, { Transparency = o:GetAttribute("ItemId") == V.selected and 0 or 1 }) end
	end)
	slots[k] = s
end

local function renderSlots(animate)
	local list = catList()
	local pages = math.max(1, math.ceil(#list / PAGE_SIZE))
	V.catPage = math.clamp(V.catPage, 1, pages)
	for k, s in slots do
		local it = list[(V.catPage - 1) * PAGE_SIZE + k]
		s.Visible = it ~= nil
		s:SetAttribute("ItemId", it and it.id)
		if it then
			local r = it.rarity or "common"
			s.Image = A["sh_rar_" .. r] or A.sh_rar_common
			setIcon(s.Icon, it)
			s.Icon.ImageTransparency = it.available == false and 0.55 or 0
			s.NameText.Text = it.name or "?"
			s.Count.Text = "×" .. (it.owned or 0)
			s.Price.Text = commas(it.price or 0)
			s.SoldOut.Visible = it.available == false
			s.Ring.Stroke.Transparency = it.id == V.selected and 0 or 1
			if animate and not reduced then
				s.UIScale.Scale = 0.6
				task.delay(0.04 * k, function() if not s.Parent then return end; tween(s.UIScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back) end)
			end
		end
	end
	Cat.Empty.Visible = #list == 0
	Cat.Empty.Text = (V.catSearch ~= "" or V.rarity ~= "all") and "No items match these filters." or "Nothing in this category yet."
	Cat.PageLabel.Text = V.catPage .. " / " .. pages
	enabled(Cat.Prev, V.catPage > 1); enabled(Cat.Next, V.catPage < pages)
	Cat.RarityLabel.Text = RARITY_NAME[V.rarity]
	Cat.SortLabel.Text = CAT_SORTS[V.catSort][1]
end

local function renderCatPage(animate)
	for _, c in Cat.Cats:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	table.clear(catRows2)
	for i, c in S.categories do
		local r = makeCatRow(Cat.Cats, c, i, true)
		r.Sel.ImageTransparency = c.id == V.cat and 0 or 1
		r.Activated:Connect(function()
						if c.id == V.cat then V.cat = "all"; setPage("buy") return end -- clicking the open category goes back to the full shop
			V.cat = c.id; V.catPage = 1; V.rarity = "all"
			renderCatPage(true)
		end)
		catRows2[c.id] = r
	end
	local c = catById(V.cat) or {}
	Cat.BannerIcon.Image = c.icon or ""
	Cat.BannerTitle.Text = c.title or c.name or ""
	Cat.BannerSub.Text = c.subtitle or ""
	Cat.BannerArt.Image = c.banner or ""
	if animate and not reduced then
		for _, o in { Cat.BannerTitle, Cat.BannerSub } do
			local home = o.Position
			o.Position = home - UDim2.fromOffset(40 * F, 0); o.TextTransparency = 1
			tween(o, 0.35, { Position = home, TextTransparency = 0 }, Enum.EasingStyle.Quint)
		end
		pop(Cat.BannerIcon, 0.5)
	end
	-- pick the first item of the category if the current pick isn't in it
	local list = catList()
	local cur = V.selected and itemById(V.selected)
	if not cur or cur.category ~= V.cat then if list[1] then V.selected = list[1].id; V.qty = 1 else V.selected = nil end end
	renderSlots(animate)
	renderDetail(animate)
end

-- ============================================================ SELL page
local chips, scards = {}, {}
local function receive()
	local total, n = 0, 0
	for id, q in V.sellSel do
		local it = invById(id)
		if it and q > 0 then total += q * (it.sellPrice or 0); n += 1 end
	end
	return total, n
end
local function renderSellFooter()
	local total, n = receive()
	Sell.Receive.Text = commas(total)
	Sell.SelectLabel.Text = "Select All (" .. n .. ")"
	local list = sellList()
	local all = #list > 0
	for _, it in list do if not V.sellSel[it.id] then all = false end end
	Sell.AllCheck.Visible = all
	enabled(Sell.SellBtn, n > 0 and not S.locked)
end
local function styleSellCard(c, it, animate)
	local q = V.sellSel[it.id]
	local on = q ~= nil
	c.Image = on and A.sh_scard_sel or A.sh_scard
	c.Badge.Visible = not on
	c.Stepper.Visible = on
	if on then c.Stepper.Qty.Text = tostring(q) end
	if animate then pop(c, 0.92) end
end
local function makeStepBtn(parent, name, txt, x)
	local b = new("TextButton", parent, { Name = name, Text = txt, FontFace = SERIF_H, TextSize = 24 * F, TextColor3 = PEARL, AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(92, 60, 128), Position = px(x, 0), Size = px(34, 30), ZIndex = 11 })
	new("UICorner", b, { CornerRadius = UDim.new(1, 0) }); new("UIStroke", b, { Color = Color3.fromRGB(255, 220, 160), Transparency = 0.35, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	new("UIScale", b)
	return b
end
local function makeSellCard(it, i, animate)
	local c = new("ImageButton", Sell.Grid, { Name = "Inv_" .. it.id, BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i,
		Image = A.sh_scard, ZIndex = 5, Selectable = true })
	new("UIScale", c)
	shine(c, A.mask_sh_scard).ZIndex = 9
	local ic = new("ImageLabel", c, { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
		Position = px(50, 10), Size = px(100, 92), ZIndex = 7 })
	setIcon(ic, it)
	new("UIScale", ic)
	local badge = new("Frame", c, { Name = "Badge", BackgroundColor3 = Color3.fromRGB(26, 16, 38), BackgroundTransparency = 0.1, Position = px(114, 76),
		Size = px(70, 30), ZIndex = 8 })
	new("UICorner", badge, { CornerRadius = UDim.new(1, 0) }); new("UIStroke", badge, { Color = Color3.fromRGB(200, 180, 220), Transparency = 0.5, Thickness = 1.5 })
	local bt = label(badge, "Text", "×" .. (it.count or 0), 24, SERIF_H); bt.Size = UDim2.fromScale(1, 1); bt.ZIndex = 9
	local st = new("Frame", c, { Name = "Stepper", BackgroundColor3 = Color3.fromRGB(26, 16, 38), BackgroundTransparency = 0.1, Position = px(12, 74),
		Size = px(178, 30), ZIndex = 10, Visible = false })
	new("UICorner", st, { CornerRadius = UDim.new(1, 0) })
	local minus, plus = makeStepBtn(st, "Minus", "−", 0), makeStepBtn(st, "Plus", "+", 96)
	local maxb = makeStepBtn(st, "Max", "Max", 134); maxb.Size = px(44, 30); maxb.TextSize = 17 * F -- sell the whole stack
	local qt = label(st, "Qty", "", 20, SERIF_H); qt.Position, qt.Size = px(34, 0), px(62, 30); qt.ZIndex = 11
	local nm = label(c, "NameText", it.name or "?", 27, SERIF); nm.Position, nm.Size = px(8, 106), px(186, 34); fitText(nm, 27)
	local pr = label(c, "Price", commas(it.sellPrice or 0), 28, SERIF_H, PEARL, Enum.TextXAlignment.Left); pr.Position, pr.Size = px(106, 140), px(76, 34)
	local function step(d)
		local q = math.clamp((V.sellSel[it.id] or 0) + d, 1, it.count or 1)
		V.sellSel[it.id] = q; 		styleSellCard(c, it, false); renderSellFooter()
	end
	minus.Activated:Connect(function() step(-1) end); plus.Activated:Connect(function() step(1) end)
	maxb.Activated:Connect(function() step(it.count or 1) end)
	for _, b in { minus, plus, maxb } do hoverable(b, 1.12) end
	hoverable(c, 1.05, function() if not ic.Parent then return end; tween(ic.UIScale, 0.2, { Scale = 1.12 }, Enum.EasingStyle.Back) end)
	c.MouseLeave:Connect(function() if not ic.Parent then return end; tween(ic.UIScale, 0.15, { Scale = 1 }) end)
	c.Activated:Connect(function()
		V.sellSel[it.id] = (not V.sellSel[it.id]) and (it.count or 1) or nil -- a new pick sells the whole stack; the stepper trims it
		styleSellCard(c, it, true); renderSellFooter()
	end)
	if animate and i <= 20 and not reduced then
		c.UIScale.Scale = 0.6
		task.delay(0.02 * i, function() if not c.Parent then return end; tween(c.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
	end
	styleSellCard(c, it, false)
	scards[it.id] = c
end
local function renderSellGrid(animate)
	for _, c in Sell.Grid:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	table.clear(scards)
	for id, q in V.sellSel do local it = invById(id); if not it or (it.count or 0) <= 0 then V.sellSel[id] = nil elseif q > it.count then V.sellSel[id] = it.count end end
	local list = sellList()
	for i, it in list do makeSellCard(it, i, animate) end
	Sell.Empty.Visible = #list == 0
	Sell.Empty.Text = V.sellSearch ~= "" and "No items match your search." or "You have nothing to sell here."
	if animate then Sell.Grid.CanvasPosition = Vector2.zero end
	renderSellFooter()
end
local function chipWidth(name) return 84 + TextService:GetTextSize(name, 26, Enum.Font.Merriweather, Vector2.new(600, 60)).X * 1.12 end -- bold label runs wider than the regular-weight measure
local function renderChips()
	for _, c in Sell.Chips:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	table.clear(chips)
	local all = { { id = "all", name = "All", icon = A.cat_all } }
	for _, c in S.sellCategories do table.insert(all, c) end
	for i, c in all do
		local w = math.max(chipWidth(c.name or c.id), 140)
		local b = new("ImageButton", Sell.Chips, { Name = "Chip_" .. c.id, BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i,
			Image = A.sh_chip, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(76, 76, 324, 77), SliceScale = 62 * F / 152,
			Size = px(w, 62), ZIndex = 5, Selectable = true })
		new("UIScale", b)
		shine(b, A.mask_sh_chip).ZIndex = 9
		b.Shine.ScaleType = Enum.ScaleType.Slice; b.Shine.SliceCenter = Rect.new(76, 76, 324, 77); b.Shine.SliceScale = 62 * F / 152
		new("ImageLabel", b, { Name = "Icon", BackgroundTransparency = 1, Image = c.icon or "", ScaleType = Enum.ScaleType.Fit, Position = px(18, 13), Size = px(36, 36), ZIndex = 7 })
		local t = label(b, "Label", c.name or c.id, 26, SERIF, PEARL, Enum.TextXAlignment.Left); t.Position, t.Size = px(62, 10), UDim2.new(1, -66 * F, 0, 42 * F)
		hoverable(b, 1.05)
		b.Activated:Connect(function()
			if V.sellCat == c.id then return end
			V.sellCat = c.id; 			for id, o in chips do o.Image = id == c.id and A.sh_chip_sel or A.sh_chip; o.SliceCenter = id == c.id and Rect.new(78, 78, 280, 79) or Rect.new(76, 76, 324, 77) end
			pop(b, 0.9); renderSellGrid(true)
		end)
		chips[c.id] = b
	end
	for id, o in chips do o.Image = id == V.sellCat and A.sh_chip_sel or A.sh_chip; o.SliceCenter = id == V.sellCat and Rect.new(78, 78, 280, 79) or Rect.new(76, 76, 324, 77) end
end

-- ============================================================ pages, open / close
local PAGES = { buy = Buy, cat = Cat, sell = Sell }
local current = "buy"
local function coins()
	for _, p in { Buy, Cat, Sell } do p.Coins.Text = commas(S.coins or 0) end
	renderDetail(false)
end
setPage = function(name, instant)
	local from = PAGES[current]
	current = name
	local to = PAGES[name]
	if name == "buy" then
		for id, r in catRows do tween(r.Sel, 0.18, { ImageTransparency = id == V.cat and 0 or 1 }) end
		if V.selected and not itemById(V.selected) then V.selected = nil end
		renderGrid(not instant); renderDetail(false)
	elseif name == "cat" then renderCatPage(not instant)
	else renderChips(); renderSellGrid(not instant) end
	for _, p in PAGES do p.Visible = p == to or (not instant and p == from) end
	local home = UDim2.new()
	if instant or reduced or from == to then
		for _, p in PAGES do p.Visible = p == to; p.Position = home; p.GroupTransparency = 0; p.GroupColor3 = Color3.new(1, 1, 1) end
		return
	end
	-- direction: Buy -> Sell slides left, Sell -> Buy slides right; entering a category zooms in, leaving zooms out
	local ORDER = { buy = 1, cat = 1, sell = 2 }
	local fromName = from.Name == "Cat" and "cat" or from.Name:lower()
	local dir = ORDER[name] > ORDER[fromName] and 1 or ORDER[name] < ORDER[fromName] and -1 or 0
	local zoomIn = name == "cat"
	local fs = from:FindFirstChildOfClass("UIScale") or new("UIScale", from)
	local ts = to:FindFirstChildOfClass("UIScale") or new("UIScale", to)
	from.ZIndex, to.ZIndex = 1, 2
	from.Position, from.GroupTransparency, fs.Scale = home, 0, 1
	to.GroupTransparency, to.GroupColor3 = 1, Color3.fromRGB(255, 232, 190)
	to.Position = home + UDim2.fromOffset(dir * 90 * F, 0)
	ts.Scale = dir ~= 0 and 0.96 or (zoomIn and 0.9 or 1.08)
	-- outgoing: drift the other way, dim and fade
	local out = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	TweenService:Create(from, out, { Position = home - UDim2.fromOffset(dir * 70 * F, 0), GroupTransparency = 1,
		GroupColor3 = Color3.fromRGB(150, 130, 190) }):Play()
	TweenService:Create(fs, out, { Scale = dir ~= 0 and 0.96 or (zoomIn and 1.08 or 0.92) }):Play()
	-- incoming: glide in with a soft overshoot, warm flash that settles to normal colour
	task.delay(0.1, function()
		if current ~= name then return end
		tween(to, 0.42, { Position = home }, Enum.EasingStyle.Quint)
		tween(to, 0.3, { GroupTransparency = 0 })
		tween(ts, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(to, 0.6, { GroupColor3 = Color3.new(1, 1, 1) }, Enum.EasingStyle.Sine)
	end)
	-- a sweep of light across the window and a soft whoosh
		local band = win:FindFirstChild("SwitchSweep")
	if band then
		band.Visible = true
		band.UIGradient.Offset = Vector2.new(dir >= 0 and -1 or 1, 0)
		tween(band.UIGradient, 0.55, { Offset = Vector2.new(dir >= 0 and 1 or -1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			.Completed:Once(function() band.Visible = false end)
	end
	task.delay(0.3, function()
		if current ~= fromName then from.Visible = false; from.Position = home; fs.Scale = 1; from.GroupColor3 = Color3.new(1, 1, 1) end
	end)
end

local baseScale, isOpen = 1, false
local function fit()
	local vs = gui.AbsoluteSize
	if vs.X < 2 then return end
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	baseScale = math.min(vs.X / 1920, vs.Y / 1080) * ((touch and vs.Y < 600) and 0.98 or 0.86)
	if isOpen then win.UIScale.Scale = baseScale end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local function setOpen(open)
	if open == isOpen then return end
	isOpen = open
	if open then
		V.cat = "all"; V.sellSel = {}; V.search, V.sellSearch = "", ""
		Buy.Search.Text, Sell.Search.Text = "", ""
		renderBuyCats()
		if not (V.selected and itemById(V.selected)) then V.selected = S.items[1] and S.items[1].id; V.qty = 1 end
		coins()
		setPage(S.page == "sell" and "sell" or "buy", true)
		win.Position = UDim2.fromScale(0.5, 0.5)
		gui.Enabled = true
				if reduced then win.UIScale.Scale = baseScale return end
		shade.BackgroundTransparency = 1
		tween(shade, 0.25, { BackgroundTransparency = 0.4 })
		-- enter: rises from below and springs up to size
		win.UIScale.Scale = baseScale * 0.78
		win.Position = UDim2.fromScale(0.5, 0.5) + UDim2.fromOffset(0, 60)
		tween(win.UIScale, 0.42, { Scale = baseScale }, Enum.EasingStyle.Back)
		tween(win, 0.34, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
		task.delay(0.08, function()
			if current == "buy" then renderGrid(true) elseif current == "sell" then renderSellGrid(true) end
			for i, r in (current == "sell" and chips or catRows) do
				pop(r, 0.6)
			end
		end)
	else
		Sell.Confirm.Visible = false
		if reduced then gui.Enabled = false return end
		-- exit: a quick pop, then the window drops and shrinks away while the backdrop fades
		local home = UDim2.fromScale(0.5, 0.5)
		tween(win.UIScale, 0.08, { Scale = baseScale * 1.03 }, Enum.EasingStyle.Quad).Completed:Once(function()
			if isOpen then return end
			tween(win.UIScale, 0.24, { Scale = baseScale * 0.78 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			tween(win, 0.24, { Position = home + UDim2.fromOffset(0, 60) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		tween(shade, 0.3, { BackgroundTransparency = 1 })
		task.delay(0.33, function()
			if isOpen then return end
			gui.Enabled = false
			win.Position = home
		end)
	end
end

-- ============================================================ input
local function close() if isOpen then Shop.Close(); Shop.OnClose:Fire() end end
local function wire(b, fn)
	hoverable(b, 1.05)
	b.Activated:Connect(function() if isOpen then fn() end end)
end
for _, p in { Buy, Cat, Sell } do wire(p.Close, close) end
wire(Buy.TabSell, function() setPage("sell") end)
wire(Sell.TabBuy, function() setPage("buy") end)
for _, p in { Buy, Cat } do
	wire(p.Minus, function() if V.selected then V.qty = math.max(1, V.qty - 1); renderDetail(false); pop(p.Qty, 0.8) end end)
	wire(p.Plus, function()
		local it = V.selected and itemById(V.selected)
		if it then V.qty = math.min(maxQty(it), V.qty + 1); renderDetail(false); pop(p.Qty, 0.8) end
	end)
	wire(p.BuyBtn, function()
		local it = V.selected and itemById(V.selected)
		if not it then return end
		if S.locked then shake(p.BuyBtn); Shop.OnLocked:Fire(S.locked) return end
		local cost = (it.price or 0) * V.qty
		if it.available == false or cost > (S.coins or 0) then
			shake(p.BuyBtn); shake(p == Buy and Buy.Total or Cat.Price)
			return
		end
		pop(p.Big, 0.7)
		burst(p, p.Big.Position + UDim2.fromOffset(p.Big.Size.X.Offset / 2, p.Big.Size.Y.Offset / 2), Color3.fromRGB(255, 220, 120))
		Shop.OnBuy:Fire(it.id, V.qty, cost)
		V.qty = 1; renderDetail(false)
	end)
end
wire(Buy.Max, function()
	local it = V.selected and itemById(V.selected)
	if not it then return end
	V.qty = math.clamp(math.floor((S.coins or 0) / math.max(it.price or 1, 1)), 1, maxQty(it))
	renderDetail(false); pop(Buy.Qty, 0.8)
end)
wire(Buy.Sort, function() V.sort = V.sort % #SORTS + 1; renderGrid(true) end)
wire(Buy.ViewGrid, function() if V.view ~= "grid" then V.view = "grid"; renderGrid(true) end end)
wire(Buy.ViewList, function() if V.view ~= "list" then V.view = "list"; renderGrid(true) end end)
wire(Cat.Sort, function() V.catSort = V.catSort % #CAT_SORTS + 1; V.catPage = 1; renderSlots(true) end)
wire(Cat.Rarity, function() V.rarity = RARITY_CYCLE[table.find(RARITY_CYCLE, V.rarity) % #RARITY_CYCLE + 1]; V.catPage = 1; renderSlots(true) end)
wire(Cat.Prev, function() if V.catPage > 1 then V.catPage -= 1; renderSlots(true) end end)
wire(Cat.Next, function() V.catPage += 1; renderSlots(true) end)
wire(Sell.SelectAll, function()
	local list = sellList()
	local all = #list > 0
	for _, it in list do if not V.sellSel[it.id] then all = false end end
	for _, it in list do V.sellSel[it.id] = (not all) and it.count or nil end
		for _, it in list do local c = scards[it.id]; if c then styleSellCard(c, it, true) end end
	renderSellFooter(); pop(Sell.AllCheck, 0.5)
end)
wire(Sell.SellBtn, function()
	local total, n = receive()
	if S.locked and n > 0 then shake(Sell.SellBtn); Shop.OnLocked:Fire(S.locked) return end
	if n == 0 then shake(Sell.SellBtn) return end
	local items = 0
	for _, q in V.sellSel do items += q end
	Sell.Confirm.Question.Text = "Sell " .. items .. " item" .. (items == 1 and "" or "s") .. " for " .. commas(total) .. " coins?"
	Sell.Confirm.Visible = true; pop(Sell.Confirm, 0.7)
end)
local function confirmBtn(b, fn)
	hoverable(b, 1.06)
	b.Activated:Connect(fn)
end
confirmBtn(Sell.Confirm.No, function() Sell.Confirm.Visible = false end)
confirmBtn(Sell.Confirm.Yes, function()
	local total = receive()
	local lines = {}
	for id, q in V.sellSel do table.insert(lines, { id = id, qty = q }) end
	Sell.Confirm.Visible = false
	burst(Sell, Sell.Receive.Position + UDim2.fromOffset(40 * F, 28 * F), Color3.fromRGB(255, 220, 110))
	V.sellSel = {}
	for _, c in scards do pop(c, 0.9) end
	Shop.OnSell:Fire(lines, total)
	renderSellGrid(false)
end)
Buy.Search:GetPropertyChangedSignal("Text"):Connect(function() V.search = Buy.Search.Text; if isOpen then renderGrid(false) end end)
Cat.Search:GetPropertyChangedSignal("Text"):Connect(function() V.catSearch = Cat.Search.Text; V.catPage = 1; if isOpen then renderSlots(false) end end)
Sell.Search:GetPropertyChangedSignal("Text"):Connect(function() V.sellSearch = Sell.Search.Text; if isOpen then renderSellGrid(false) end end)
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then close() end
end)
UIS.InputBegan:Connect(function(i)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	if i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.ButtonB then
		if Sell.Confirm.Visible then Sell.Confirm.Visible = false
		elseif current == "cat" then V.cat = "all"; setPage("buy")
		else close() end
	end
end)

do
	local band = new("Frame", win, { Name = "SwitchSweep", BackgroundColor3 = Color3.fromRGB(255, 236, 200), BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), ZIndex = 50, Visible = false, Active = false })
	new("UICorner", band, { CornerRadius = UDim.new(0, 60 * F) })
	new("UIGradient", band, { Rotation = 15, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.82),
		NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) })
end
-- layouts for the generated lists
new("UIListLayout", Buy.Cats, { Padding = UDim.new(0, 6 * F), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
new("UIPadding", Buy.Cats, { PaddingTop = UDim.new(0, 8 * F), PaddingBottom = UDim.new(0, 8 * F) })
new("UIListLayout", Cat.Cats, { Padding = UDim.new(0, 10 * F), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
new("UIPadding", Cat.Cats, { PaddingTop = UDim.new(0, 8 * F), PaddingBottom = UDim.new(0, 8 * F) })
new("UIGridLayout", Buy.Grid, { CellSize = px(144, 150), CellPadding = px(10, 2), SortOrder = Enum.SortOrder.LayoutOrder })
new("UIPadding", Buy.Grid, { PaddingLeft = UDim.new(0, 4 * F), PaddingTop = UDim.new(0, 4 * F), PaddingBottom = UDim.new(0, 8 * F) })
new("UIListLayout", Sell.Chips, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8 * F), SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Center })
new("UIPadding", Sell.Chips, { PaddingLeft = UDim.new(0, 4 * F), PaddingRight = UDim.new(0, 8 * F) })
new("UIGridLayout", Sell.Grid, { CellSize = px(202, 182), CellPadding = px(12, 12), SortOrder = Enum.SortOrder.LayoutOrder })
new("UIPadding", Sell.Grid, { PaddingLeft = UDim.new(0, 8 * F), PaddingTop = UDim.new(0, 8 * F), PaddingBottom = UDim.new(0, 8 * F) })

-- ============================================================ idle life
local sparks = {}
for k, img in win.Sparkles:GetChildren() do
	sparks[k] = { img = img, x = math.random(), y = math.random(), sp = 0.015 + math.random() * 0.025, ph = math.random() * 6.28 }
end
local t0 = os.clock()
MenuMotion.bind(gui, script, reduced, function(dt)
	if not isOpen or reduced then return end
	local t = os.clock() - t0
	local p = PAGES[current]
	for _, n in { "Lantern", "Lantern2" } do
		local g = p:FindFirstChild(n)
		if g then g.ImageTransparency = 0.45 + math.sin(t * 2.1 + #n) * 0.14 + math.sin(t * 7.7) * 0.04 end
	end
	if p:FindFirstChild("Pedestal") then p.Pedestal.ImageTransparency = 0.4 + math.sin(t * 1.8) * 0.12 end
	if p:FindFirstChild("Big") then p.Big.Rotation = math.sin(t * 1.4) * 3 end
	for _, s in sparks do
		s.y -= s.sp * dt
		if s.y < -0.03 then s.y, s.x = 1.03, math.random() end
		s.img.Position = UDim2.fromScale(s.x + math.sin(t * 1.1 + s.ph) * 0.015, s.y)
		s.img.ImageTransparency = 0.25 + (math.sin(t * 2.6 + s.ph) + 1) * 0.37
		s.img.Rotation = t * 40 + s.ph * 50
	end
end)
MenuMotion.periodic(gui, script, 3.2, function()
	if isOpen then
		local id = V.selected
		if current == "buy" and id and cards[id] then sweep(cards[id])
		elseif current == "cat" then for _, s in slots do if s:GetAttribute("ItemId") == id then sweep(s) end end end
	end
end)

-- ============================================================ data changes
Shop.Changed:Connect(function(field)
	if field == "open" then setOpen(S.open) return end
	if not isOpen then return end
	if field == "coins" or field == "locked" then
		coins(); renderSellFooter()
	elseif field == "categories" then
		renderBuyCats(); if current == "cat" then renderCatPage(false) end
	elseif field == "items" then
		if current == "buy" then renderGrid(false) elseif current == "cat" then renderSlots(false) end
		renderDetail(false)
	elseif field == "sellCategories" then
		if current == "sell" then renderChips() end
	elseif field == "inventory" then
		if current == "sell" then renderSellGrid(false) end
	end
end)
if S.open then setOpen(true) end
