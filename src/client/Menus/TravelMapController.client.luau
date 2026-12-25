-- TravelMapController: the Travel Map. Builds world cards, map markers, filter chips and location rows from
-- VoxelHud.MapApi data (any number of worlds / locations / categories), handles pan + zoom + pinch, clusters
-- overlapping markers, and reports through Map.OnTravel / OnFavorite / OnSelect / OnClose.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Folder = RS:WaitForChild("VoxelHud")
local Map = require(Folder:WaitForChild("MapApi"))
local A = require(Folder:WaitForChild("MapArt"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Map, "open", "TravelMap")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local View, Frame, Info = win.MapView, win.MapFrame, win.Info
local Canvas = View.Canvas
local S = Map.State
local F = 1920 / 1672
local NUN = "rbxasset://fonts/families/Nunito.json"
local BOLD = Font.new(NUN, Enum.FontWeight.Heavy)
local BODY = Font.new(NUN, Enum.FontWeight.SemiBold)
local INK = Color3.fromRGB(20, 10, 34)
local PEARL = Color3.fromRGB(255, 246, 236)
local LAV = Color3.fromRGB(196, 184, 214)
local OTHER = { id = "other", name = "Other", icon = A.cat_other }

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
	local t = new("TextLabel", parent, { Name = name, BackgroundTransparency = 1, Text = str, TextSize = size * F, FontFace = font or BOLD,
		TextColor3 = color or PEARL, TextXAlignment = align or Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 8 })
	new("UIStroke", t, { Color = INK, Thickness = 1.6, Transparency = 0.3 })
	return t
end
local function pop(o, from)
	local sc = o:FindFirstChildOfClass("UIScale") or new("UIScale", o)
	if reduced then sc.Scale = 1 return end
	sc.Scale = from or 0.85
	tween(sc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
end
local function burst(parent, center, color)
	if reduced then return end
	for k = 1, 9 do
		local a = (k / 9) * math.pi * 2 + math.random() * 0.4
		local s = new("ImageLabel", parent, { BackgroundTransparency = 1, Image = A.fx_sparkle, ImageColor3 = color or Color3.fromRGB(255, 236, 170),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(26 * F, 26 * F), ZIndex = 40 })
		local d = (80 + math.random() * 70) * F
		tween(s, 0.6, { Position = center + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d), ImageTransparency = 1, Size = UDim2.fromOffset(8 * F, 8 * F) }, Enum.EasingStyle.Quint)
		task.delay(0.65, function() s:Destroy() end)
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
local function shine(parent)
	local s = new("Frame", parent, { Name = "Shine", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = parent.ZIndex + 3 })
	new("UICorner", s, { CornerRadius = UDim.new(0, 18 * F) })
	new("UIGradient", s, { Rotation = 22, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.6),
		NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) })
	return s
end
local function sweep(o)
	local s = o:FindFirstChild("Shine")
	if not s or reduced then return end
	s.UIGradient.Offset = Vector2.new(-1, 0)
	tween(s.UIGradient, 0.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end
local function hoverable(b, scale, onEnter, onLeave)
	local sc = b:FindFirstChildOfClass("UIScale") or new("UIScale", b)
	b.MouseEnter:Connect(function()
		tween(sc, 0.15, { Scale = scale or 1.05 }, Enum.EasingStyle.Back)
		local g = b:FindFirstChild("Glow"); if g then tween(g, 0.15, { BackgroundTransparency = 0.88 }) end
		sweep(b)
		if onEnter then onEnter() end
	end)
	b.MouseLeave:Connect(function()
		tween(sc, 0.15, { Scale = 1 })
		local g = b:FindFirstChild("Glow"); if g then tween(g, 0.15, { BackgroundTransparency = 1 }) end
		if onLeave then onLeave() end
	end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.94 }) end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.18, { Scale = scale or 1.05 }, Enum.EasingStyle.Back) end)
end
local function paint(lbl, src) -- an image id, or paint(host) for art the game draws itself
	for _, c in lbl:GetChildren() do if c.Name == "Painted" then c:Destroy() end end
	if type(src) == "function" then
		lbl.Image = ""
		pcall(src, new("Frame", lbl, { Name = "Painted", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = lbl.ZIndex }))
	else lbl.Image = src or "" end
end

-- ------------------------------------------------------------ view state
local V = {
	world = nil :: string?, loc = nil :: string?, tab = "worlds", filter = "all", listMode = 1, compact = false,
	search = "", info = "overview", collapsed = false, zoom = 1, pan = Vector2.new(0.5, 0.5), expanded = false,
}
local LIST_MODES = { { "All Worlds", nil }, { "Unlocked", function(w) return not w.locked end }, { "Locked", function(w) return w.locked end } }
local catMeta = {} -- id -> {id, name, icon}
local function worldById(id) for _, w in S.worlds do if w.id == id then return w end end end
local function world() return V.world and worldById(V.world) end
local function locById(w, id) for _, l in (w and w.locations) or {} do if l.id == id then return l end end end
local function catOf(l) return catMeta[l.category] and l.category or "other" end
local function q() return V.search:lower() end
local function hit(s) return q() == "" or (s or ""):lower():find(q(), 1, true) ~= nil end
local function worldMatches(w)
	if hit(w.name) then return true end
	for _, l in w.locations or {} do if l.state ~= "undiscovered" and hit(l.name) then return true end end
	return false
end

-- ============================================================ MAP: pan / zoom / markers / clustering
local MIN_Z, MAX_Z = 1, 3.2
-- map maths runs in the window's design units; screen px are divided by k (the window's on-screen scale)
local function viewSize() return Vector2.new(View.Size.X.Offset, View.Size.Y.Offset) end
local function k() return View.AbsoluteSize.X / math.max(View.Size.X.Offset, 1) end
local function baseSize() -- the map art fitted to cover the viewport at zoom 1, keeping its own aspect
	local w = world(); local aspect = (w and w.map and w.map.aspect) or 1.27
	local vs = viewSize()
	if vs.X / math.max(vs.Y, 1) > aspect then return Vector2.new(vs.X, vs.X / aspect) end
	return Vector2.new(vs.Y * aspect, vs.Y)
end
local function clampPan()
	local vs, sz = viewSize(), baseSize() * V.zoom
	local hx, hy = vs.X / 2 / sz.X, vs.Y / 2 / sz.Y -- half the viewport, in map units
	V.pan = Vector2.new(hx >= 0.5 and 0.5 or math.clamp(V.pan.X, hx, 1 - hx), hy >= 0.5 and 0.5 or math.clamp(V.pan.Y, hy, 1 - hy))
end
local markers = {} -- id -> button
local cluster -- forward
local function layoutMap(animate)
	clampPan()
	local vs, sz = viewSize(), baseSize() * V.zoom
	local size = UDim2.fromOffset(sz.X, sz.Y)
	local pos = UDim2.fromOffset(vs.X / 2 - V.pan.X * sz.X, vs.Y / 2 - V.pan.Y * sz.Y)
	if animate and not reduced then
		tween(Canvas, 0.35, { Size = size, Position = pos }, Enum.EasingStyle.Quint)
		task.delay(0.36, function() cluster() end)
	else Canvas.Size, Canvas.Position = size, pos end
	cluster()
end
local function zoomAt(newZ, screenPoint, animate)
	newZ = math.clamp(newZ, MIN_Z, MAX_Z)
	if screenPoint then -- keep the map point under the cursor / pinch centre still
		local vs, sz = viewSize(), baseSize() * V.zoom
		local rel = (screenPoint - View.AbsolutePosition) / k() - vs / 2
		local under = V.pan + Vector2.new(rel.X / sz.X, rel.Y / sz.Y)
		local nsz = baseSize() * newZ
		V.pan = under - Vector2.new(rel.X / nsz.X, rel.Y / nsz.Y)
	end
	V.zoom = newZ
	layoutMap(animate)
end
local function focus(x, y, z)
	V.pan = Vector2.new(x, y)
	if z then V.zoom = math.clamp(z, MIN_Z, MAX_Z) end
	layoutMap(true)
end

-- markers: speech-bubble pins at normalized map positions; overlapping ones fold into the nearest kept pin
cluster = function()
	local sz = Canvas.AbsoluteSize
	if sz.X < 2 then return end
	local list = {}
	for id, m in markers do if m:GetAttribute("Show") then table.insert(list, m) end end
	table.sort(list, function(a, b) -- selected first, then the map's own order
		local sa, sb = a:GetAttribute("Id") == V.loc, b:GetAttribute("Id") == V.loc
		if sa ~= sb then return sa end
		return a.LayoutOrder < b.LayoutOrder
	end)
	local kw, kh = 84 * F * k(), 100 * F * k() -- a bubble's footprint in screen px: two pins overlap when their boxes touch
	local kept = {}
	for _, m in list do
		local p = Vector2.new(m.Position.X.Scale * sz.X, m.Position.Y.Scale * sz.Y)
		local near
		for _, kp in kept do if math.abs(kp.p.X - p.X) < kw and math.abs(kp.p.Y - p.Y) < kh then near = kp; break end end
		if near then near.n += 1; m.Visible = false else table.insert(kept, { m = m, p = p, n = 0 }); m.Visible = true end
	end
	for _, kp in kept do
		kp.m.Count.Visible = kp.n > 0
		kp.m.Count.Text.Text = "+" .. kp.n
	end
	for _, m in markers do if not m:GetAttribute("Show") then m.Visible = false end end
end

local selectLoc -- forward
local function makeMarker(w, l, i)
	local cat = catMeta[catOf(l)] or OTHER
	local m = new("ImageButton", Canvas.Markers, { Name = "Pin_" .. l.id, BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i,
		Image = A.tm_bubble, AnchorPoint = Vector2.new(0.5, 0.92), Position = UDim2.fromScale(l.x or 0.5, l.y or 0.5), Size = px(96, 112), ZIndex = 6 })
	m:SetAttribute("Id", l.id)
	new("UIScale", m)
	local ic = new("ImageLabel", m, { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Position = px(22, 18), Size = px(52, 50), ZIndex = 7 })
	if l.state == "undiscovered" then
		ic.Image = ""
		local qm = label(ic, "Q", "?", 34, BOLD, Color3.fromRGB(150, 120, 170)); qm.Size = UDim2.fromScale(1, 1); qm.ZIndex = 8
	else paint(ic, cat.icon) end
	if l.state == "locked" then ic.ImageColor3 = Color3.fromRGB(120, 112, 130); m.ImageColor3 = Color3.fromRGB(170, 162, 180) end
	local c = new("Frame", m, { Name = "Count", BackgroundColor3 = Color3.fromRGB(230, 90, 150), Position = px(68, 0), Size = px(36, 26), ZIndex = 9, Visible = false })
	new("UICorner", c, { CornerRadius = UDim.new(1, 0) }); new("UIStroke", c, { Color = Color3.new(1, 1, 1), Thickness = 2 })
	local ct = label(c, "Text", "", 17, BOLD); ct.Size = UDim2.fromScale(1, 1); ct.ZIndex = 10
	local tip = new("Frame", m, { Name = "Tip", BackgroundColor3 = Color3.fromRGB(34, 20, 50), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -4 * F),
		Size = px(160, 34), ZIndex = 9, Visible = false })
	new("UICorner", tip, { CornerRadius = UDim.new(1, 0) }); new("UIStroke", tip, { Color = Color3.fromRGB(255, 210, 160), Thickness = 2, Transparency = 0.2 })
	local tt = label(tip, "Text", l.state == "undiscovered" and "???" or (l.name or "?"), 20, BOLD); tt.Size = UDim2.fromScale(1, 1); tt.ZIndex = 10
	hoverable(m, 1.15, function() tip.Visible = true end, function() tip.Visible = false end)
	m.Activated:Connect(function()
		if m.Count.Visible then -- a cluster: zoom in towards it so its pins separate
			focus(m.Position.X.Scale, m.Position.Y.Scale, V.zoom * 1.7)
			return
		end
		selectLoc(l.id, true)
	end)
	markers[l.id] = m
end
local function placePlayer()
	local pin = Canvas.Markers:FindFirstChild("Player")
	local here = S.currentWorld == V.world and S.currentX
	if not here then if pin then pin.Visible = false end return end
	if not pin then
		pin = new("ImageLabel", Canvas.Markers, { Name = "Player", BackgroundTransparency = 1, Image = A.tm_player, AnchorPoint = Vector2.new(0.5, 0.9),
			Size = px(84, 106), ZIndex = 8 })
	end
	pin.Visible = true
	pin.Position = UDim2.fromScale(S.currentX, S.currentY or 0.5)
end
local function styleMarkers(animate)
	for id, m in markers do
		local on = id == V.loc
		m.Image = on and A.tm_bubble_sel or A.tm_bubble
		m.ZIndex = on and 7 or 6
		if on and animate then pop(m, 0.6) end
	end
end
local function applyFilter()
	local w = world()
	for _, l in (w and w.locations) or {} do
		local m = markers[l.id]
		if m then m:SetAttribute("Show", V.filter == "all" or catOf(l) == V.filter) end
	end
	cluster()
end
local function buildMap(animate)
	Canvas.Markers:ClearAllChildren()
	table.clear(markers)
	local w = world()
	paint(Canvas, w and w.map and w.map.image or "") -- no map art: a plain backdrop (a small thumbnail stretched over the map would blur)
	for i, l in (w and w.locations) or {} do makeMarker(w, l, i) end
	placePlayer()
	V.zoom, V.pan = 1, Vector2.new(0.5, 0.5)
	View.Locked.Visible = w ~= nil and w.locked == true
	View.Locked.Label.Text = w and w.locked and ((w.name or "This world") .. " is locked" .. (w.lockNote and (string.char(10) .. w.lockNote) or "")) or ""
	paint(View.Locked.Thumb, w and w.thumb)
	View.Locked.Thumb.Visible = w ~= nil and w.thumb ~= nil
	styleMarkers(false); applyFilter(); layoutMap(false)
	if animate and not reduced then
		View.GroupTransparency = 1
		local sc = Canvas:FindFirstChildOfClass("UIScale") or new("UIScale", Canvas)
		sc.Scale = 1.08
		tween(View, 0.35, { GroupTransparency = 0 }); tween(sc, 0.6, { Scale = 1 }, Enum.EasingStyle.Quint)
		for _, m in markers do
			if m.Visible then
				m.UIScale.Scale = 0.2
				task.delay(0.15 + math.random() * 0.25, function() if not m.Parent then return end; tween(m.UIScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end)
			end
		end
	end
end

-- drag (mouse + touch) and wheel / pinch zoom
local dragging, last
View.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging, last = true, Vector2.new(i.Position.X, i.Position.Y)
	end
end)
UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)
UIS.InputChanged:Connect(function(i)
	if not gui.Enabled then return end
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local p = Vector2.new(i.Position.X, i.Position.Y)
		local d = (p - last) / k(); last = p
		local sz = baseSize() * V.zoom
		V.pan -= Vector2.new(d.X / sz.X, d.Y / sz.Y)
		layoutMap(false)
	elseif i.UserInputType == Enum.UserInputType.MouseWheel then
		local m = UIS:GetMouseLocation() - Vector2.new(0, GuiService:GetGuiInset().Y)
		local a, s = View.AbsolutePosition, View.AbsoluteSize
		if m.X >= a.X and m.Y >= a.Y and m.X <= a.X + s.X and m.Y <= a.Y + s.Y then
			zoomAt(V.zoom * (i.Position.Z > 0 and 1.2 or 1 / 1.2), m, true)
		end
	end
end)
local pinch0
View.TouchPinch:Connect(function(points, scale, _, state)
	if state == Enum.UserInputState.Begin then pinch0 = V.zoom; dragging = false end
	if pinch0 and #points >= 2 then zoomAt(pinch0 * scale, (points[1] + points[2]) / 2, false) end
	if state == Enum.UserInputState.End then pinch0 = nil end
end)
View:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() layoutMap(false) end)

-- ============================================================ FILTER chips (generated from the world's categories)
local function buildFilters(animate)
	local box = win.Filters
	for _, c in box:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	local w = world()
	local present, order = {}, { { id = "all", name = "All", icon = A.cat_all } }
	for _, l in (w and w.locations) or {} do
		local id = catOf(l)
		if not present[id] then present[id] = true end
	end
	for _, c in S.categories do if present[c.id] then table.insert(order, c) end end
	if present.other then table.insert(order, OTHER) end
	if not present[V.filter] and V.filter ~= "all" then V.filter = "all" end
	for i, c in order do
		local b = new("ImageButton", box, { Name = "Chip_" .. c.id, BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i,
			Image = c.id == V.filter and A.tm_chip_sel or A.tm_chip, Size = px(102, 84), ZIndex = 5, Selectable = true })
		new("UIScale", b)
		shine(b).ZIndex = 9
		new("ImageLabel", b, { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = c.icon or "", Position = px(31, 10), Size = px(40, 38), ZIndex = 7 })
		local t = label(b, "Label", c.name or c.id, 20, BOLD); t.Position, t.Size = px(4, 48), px(94, 28)
		t.TextScaled = true; new("UITextSizeConstraint", t, { MaxTextSize = math.floor(20 * F) })
		hoverable(b, 1.06)
		b.Activated:Connect(function()
			if V.filter == c.id then return end
			V.filter = c.id
			for _, o in box:GetChildren() do if o:IsA("ImageButton") then o.Image = o == b and A.tm_chip_sel or A.tm_chip end end
			pop(b, 0.85); applyFilter()
			for _, m in markers do if m.Visible then pop(m, 0.5) end end
		end)
		if animate and not reduced then b.UIScale.Scale = 0.6; task.delay(0.03 * i, function() if not b.Parent then return end; tween(b.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end) end
	end
end

-- ============================================================ RIGHT panel
local function travelState()
	local w = world()
	if not w then return false, "" end
	if w.locked then return false, w.lockNote or "Locked" end
	local l = V.loc and locById(w, V.loc)
	if l and l.state == "locked" then return false, "Locked" end
	if l and l.state == "undiscovered" then return false, "Undiscovered" end
	return true, nil
end
local function renderInfo(animate)
	local w = world()
	Info.Visible = w ~= nil
	if not w then return end
	local l = V.loc and locById(w, V.loc)
	paint(Info.Banner, w.banner or w.thumb)
	Info.WorldName.Text = (l and l.state ~= "undiscovered" and l.name) or w.name or "?"
	Info.Level.Text = w.locked and "Locked" or (w.levelText or "")
	Info.Pill.Visible = Info.Level.Text ~= ""
	local ov = Info.Overview
	ov.Desc.Text = (l and l.description) or w.description or ""
	-- locations list
	local box = ov.Locations
	for _, c in box:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	local n = 0
	for i, loc in w.locations or {} do
		local show = (V.filter == "all" or catOf(loc) == V.filter) and (loc.state == "undiscovered" or hit(loc.name) or hit(w.name))
		if show and not V.collapsed then
			n += 1
			local cat = catMeta[catOf(loc)] or OTHER
			local r = new("ImageButton", box, { Name = "Row_" .. loc.id, BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i,
				Image = A.tm_row, Size = px(364, 40), ZIndex = 5, Selectable = true })
			new("UIScale", r)
			local sel = new("Frame", r, { Name = "Sel", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 })
			new("UICorner", sel, { CornerRadius = UDim.new(1, 0) })
			new("UIStroke", sel, { Color = Color3.fromRGB(255, 210, 120), Thickness = 2.5, Transparency = loc.id == V.loc and 0 or 1 })
			local ic = new("ImageLabel", r, { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Position = px(26, 4), Size = px(34, 32), ZIndex = 7 })
			if loc.state == "undiscovered" then ic.Image = "" else paint(ic, cat.icon) end
			local name = loc.state == "undiscovered" and "???" or (loc.name or "?")
			local t = label(r, "Label", name, 23, BOLD, loc.state == "locked" and LAV or PEARL, Enum.TextXAlignment.Left)
			t.Position, t.Size = px(84, 4), px(240, 32)
			local ch = label(r, "Chev", loc.state == "locked" and "Locked" or "›", loc.state == "locked" and 17 or 30, BOLD, loc.state == "locked" and LAV or PEARL)
			ch.Position, ch.Size = px(300, 2), px(56, 34)
			hoverable(r, 1.03)
			r.Activated:Connect(function() selectLoc(loc.id, true) end)
			if animate and not reduced and i <= 12 then r.UIScale.Scale = 0.85; task.delay(0.03 * i, function() if not r.Parent then return end; tween(r.UIScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back) end) end
		elseif show then n += 1 end
	end
	ov.LocHead.Label.Text = "Locations <font color=\"#F5C275\">(" .. n .. ")</font>"
	-- encounters
	local list = Info.Encounters.List
	for _, c in list:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	for i, e in w.encounters or {} do
		local r = new("ImageLabel", list, { Name = "Enc" .. i, BackgroundTransparency = 1, Image = A.tm_row, LayoutOrder = i, Size = px(380, 60), ZIndex = 5 })
		local ic = new("ImageLabel", r, { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Position = px(18, 4), Size = px(52, 52), ZIndex = 7 })
		paint(ic, e.paint or e.image)
		local t = label(r, "Name", e.name or "?", 25, BOLD, PEARL, Enum.TextXAlignment.Left); t.Position, t.Size = px(86, 6), px(180, 48)
		local d = label(r, "Detail", e.detail or "", 20, BODY, Color3.fromRGB(245, 194, 117), Enum.TextXAlignment.Right); d.Position, d.Size = px(250, 6), px(110, 48)
	end
	if #(w.encounters or {}) == 0 then
		local t = label(list, "None", w.locked and "Unlock this world to see its Voxels." or "No wild Voxels here.", 22, BODY, LAV); t.Size = px(380, 60)
	end
	Info.Overview.Visible, Info.Encounters.Visible = V.info == "overview", V.info == "encounters"
	Info.RTab_Overview.Plate.Image = V.info == "overview" and A.tm_rtab_sel or A.tm_rtab
	Info.RTab_Encounters.Plate.Image = V.info == "encounters" and A.tm_rtab_sel or A.tm_rtab
	local can, why = travelState()
	-- locked / undiscovered: the separate greyed button (no baked word) with the reason on it; otherwise the green Travel art
	Info.Travel.Art.Image = can and A.tm_travel or A.tm_travel_locked
	Info.Travel.Dim.BackgroundTransparency = 1
	Info.Travel.Label.Visible = why ~= nil
	Info.Travel.Label.Text = why or ""
	if animate and not reduced then
		local sc = Info:FindFirstChildOfClass("UIScale") or new("UIScale", Info)
		Info.GroupTransparency = 0.6; sc.Scale = 0.98
		tween(Info, 0.25, { GroupTransparency = 0 }); tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		pop(Info.Banner, 0.92)
	end
end

selectLoc = function(id, animate)
	local w = world()
	V.loc = (V.loc ~= id) and id or nil -- clicking the selected location again goes back to the whole world
	styleMarkers(animate)
	renderInfo(false)
	local l = V.loc and locById(w, V.loc)
	if l and animate then
		focus(l.x or 0.5, l.y or 0.5, math.max(V.zoom, 1.6))
		local m = markers[l.id]
		if m then
			local abs = m.AbsolutePosition + m.AbsoluteSize / 2 - win.AbsolutePosition
			burst(win, UDim2.fromOffset(abs.X / win.UIScale.Scale, abs.Y / win.UIScale.Scale))
		end
	end
	Map.OnSelect:Fire(V.world, V.loc)
end

-- ============================================================ LEFT world list
local cards = {}
local function styleCards()
	for id, c in cards do
		local on = id == V.world
		tween(c.Ring, 0.2, { Thickness = on and 4.5 or 2.5 })
		c.Ring.Color = on and Color3.fromRGB(255, 214, 120) or c:GetAttribute("Accent")
		c.Halo.Visible = on
	end
end
local selectWorld -- forward
local function makeCard(w, i, animate)
	local h = V.compact and 58 or 84
	local c = new("ImageButton", win.Worlds, { Name = "World_" .. w.id, BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i,
		Size = px(300, h), ZIndex = 5, Selectable = true })
	c:SetAttribute("Accent", w.accent or Color3.fromRGB(190, 160, 240))
	new("UIScale", c)
	local halo = new("ImageLabel", c, { Name = "Halo", BackgroundTransparency = 1, Image = A.fx_glow, ImageColor3 = Color3.fromRGB(255, 200, 100),
		ImageTransparency = 0.35, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.25, 1.9), ZIndex = 4, Visible = false })
	local art = new("ImageLabel", c, { Name = "Art", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	new("UICorner", art, { CornerRadius = UDim.new(0, 18 * F) })
	paint(art, w.thumb)
	local fade = new("Frame", art, { Name = "Fade", BackgroundColor3 = Color3.fromRGB(10, 6, 20), Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	new("UICorner", fade, { CornerRadius = UDim.new(0, 18 * F) })
	new("UIGradient", fade, { Rotation = 0, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.55, 0.8), NumberSequenceKeypoint.new(1, 1) }) })
	new("UIStroke", c, { Name = "Ring", Color = c:GetAttribute("Accent"), Thickness = 2.5, Transparency = 0.05, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	new("UICorner", c, { CornerRadius = UDim.new(0, 18 * F) })
	shine(c).ZIndex = 9
	local ic = new("ImageLabel", c, { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Position = px(14, h - 44), Size = px(36, 36), ZIndex = 8 })
	paint(ic, w.icon)
	local t = label(c, "Name", w.name or "?", 28, BOLD, PEARL, Enum.TextXAlignment.Left)
	t.Position, t.Size = px(w.icon and 58 or 16, h - 46), px(200, 40); t.ZIndex = 8
	t.TextScaled = true; new("UITextSizeConstraint", t, { MaxTextSize = math.floor(28 * F) })
	if w.locked then
		art.ImageColor3 = Color3.fromRGB(110, 100, 130); ic.ImageColor3 = Color3.fromRGB(150, 140, 160); t.TextColor3 = LAV
		local lk = label(c, "Lock", "Locked", 18, BOLD, LAV); lk.Position, lk.Size = px(214, 8), px(74, 24); lk.ZIndex = 8
	end
	local fav = new("ImageButton", c, { Name = "Fav", BackgroundTransparency = 1, AutoButtonColor = false, Image = A.ic_star, Position = px(262, h - 40),
		Size = px(30, 30), ZIndex = 10, ImageColor3 = w.favorite and Color3.fromRGB(255, 214, 90) or Color3.fromRGB(120, 110, 140),
		ImageTransparency = w.favorite and 0 or 0.35 })
	new("UIScale", fav)
	fav.Activated:Connect(function()
		w.favorite = not w.favorite
		fav.ImageColor3 = w.favorite and Color3.fromRGB(255, 214, 90) or Color3.fromRGB(120, 110, 140)
		fav.ImageTransparency = w.favorite and 0 or 0.35
		pop(fav, 0.4)
		if w.favorite then burst(c, UDim2.fromOffset(fav.Position.X.Offset + 15 * F, fav.Position.Y.Offset + 15 * F), Color3.fromRGB(255, 220, 110)) end
		Map.OnFavorite:Fire(w.id, w.favorite)
	end)
	hoverable(c, 1.04)
	c.Activated:Connect(function() selectWorld(w.id, true) end)
	if animate and not reduced and i <= 14 then
		c.UIScale.Scale = 0.8
		task.delay(0.03 * i, function() if not c.Parent then return end; tween(c.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
	end
	cards[w.id] = c
end
local function renderWorlds(animate)
	local box = win.Worlds
	for _, c in box:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	table.clear(cards)
	local mode = LIST_MODES[V.listMode][2]
	local n, shown = 0, 0
	for i, w in S.worlds do
		local ok = (V.tab ~= "favorites" or w.favorite) and (not mode or mode(w))
		if not mode or mode(w) then n += 1 end
		if ok and worldMatches(w) then shown += 1; makeCard(w, i, animate) end
	end
	if shown == 0 then
		local t = label(box, "Empty", V.tab == "favorites" and "Tap a star to add favorites." or "No worlds match.", 22, BODY, LAV)
		t.Size = px(300, 80); t.TextWrapped = true
	end
	win.Dropdown.Label.Text = LIST_MODES[V.listMode][1] .. " (" .. n .. ")"
	for _, t in { "Worlds", "Favorites" } do
		win["Tab_" .. t].Plate.Image = (V.tab == t:lower()) and A.tm_tab_sel or A.tm_tab
	end
	styleCards()
	box.UIListLayout.Padding = UDim.new(0, (V.compact and 8 or 10) * F)
end
selectWorld = function(id, animate)
	if V.world == id and not animate then return end
	local changed = V.world ~= id
	V.world, V.loc = id, nil
	styleCards()
	if changed then V.filter = "all" end
	buildFilters(animate); buildMap(animate and changed); renderInfo(animate)
	if animate and cards[id] then pop(cards[id], 0.9) end
	Map.OnSelect:Fire(V.world, nil)
end

-- ============================================================ open / close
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
local function refreshCats() table.clear(catMeta); for _, c in S.categories do catMeta[c.id] = c end end

local function setOpen(open)
	if open == isOpen then return end
	isOpen = open
	if open then
		refreshCats()
		V.search = ""; win.Search.Text = ""
		local start = (S.currentWorld and worldById(S.currentWorld) and S.currentWorld) or (S.worlds[1] and S.worlds[1].id)
		V.world = nil
		renderWorlds(false)
		if start then selectWorld(start, false) end
		win.Position = UDim2.fromScale(0.5, 0.5)
		gui.Enabled = true
		if reduced then win.UIScale.Scale = baseScale return end
		shade.BackgroundTransparency = 1
		tween(shade, 0.25, { BackgroundTransparency = 0.4 })
		win.UIScale.Scale = baseScale * 0.78
		win.Position = UDim2.fromScale(0.5, 0.5) + UDim2.fromOffset(0, 60)
		tween(win.UIScale, 0.42, { Scale = baseScale }, Enum.EasingStyle.Back)
		tween(win, 0.34, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
		task.delay(0.1, function()
			renderWorlds(true)
			if V.world then buildMap(true); buildFilters(true) end
			-- unroll: the map starts zoomed out a touch and settles onto the player
			if S.currentWorld == V.world and S.currentX then task.delay(0.35, function() focus(S.currentX, S.currentY or 0.5, 1.35) end) end
		end)
	else
		if reduced then gui.Enabled = false return end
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

-- ============================================================ input wiring
local function close() if isOpen then Map.Close(); Map.OnClose:Fire() end end
local function wire(b, fn, scale)
	hoverable(b, scale or 1.05)
	b.Activated:Connect(function() if isOpen then fn() end end)
end
wire(win.Close, close)
wire(win.Tab_Worlds, function() if V.tab ~= "worlds" then V.tab = "worlds"; renderWorlds(true) end end)
wire(win.Tab_Favorites, function() if V.tab ~= "favorites" then V.tab = "favorites"; renderWorlds(true) end end)
wire(win.StarBtn, function() V.tab = V.tab == "favorites" and "worlds" or "favorites"; renderWorlds(true) end)
local function cycleList() V.listMode = V.listMode % #LIST_MODES + 1; renderWorlds(true); pop(win.Dropdown, 0.9) end
wire(win.Dropdown, cycleList, 1.03)
wire(win.FilterBtn, cycleList)
wire(win.GridBtn, function() V.compact = not V.compact; renderWorlds(true) end)
wire(Info.RTab_Overview, function() if V.info ~= "overview" then V.info = "overview"; renderInfo(true) end end)
wire(Info.RTab_Encounters, function() if V.info ~= "encounters" then V.info = "encounters"; renderInfo(true) end end)
wire(Info.Overview.LocHead, function() V.collapsed = not V.collapsed; renderInfo(false) end, 1.02)
wire(Frame.Zoom.In, function() zoomAt(V.zoom * 1.35, nil, true) end, 1.1)
wire(Frame.Zoom.Out, function() zoomAt(V.zoom / 1.35, nil, true) end, 1.1)
wire(Frame.Center, function()
	if S.currentWorld == V.world and S.currentX then focus(S.currentX, S.currentY or 0.5, 1.6) else V.zoom = 1; focus(0.5, 0.5) end
end, 1.1)
wire(Frame.Full, function() -- expand the map over the info panel and back
	V.expanded = not V.expanded
	local hp, hs = View:GetAttribute("Home"), View:GetAttribute("HomeSize")
	local size = V.expanded and UDim2.fromOffset((1630 - 404) * F, hs.Y.Offset) or hs
	for _, o in { View, Frame } do tween(o, 0.4, { Position = hp, Size = size }, Enum.EasingStyle.Quint) end
	tween(Info, 0.25, { GroupTransparency = V.expanded and 1 or 0 })
	Info.Visible = true
	task.delay(0.42, function() Info.Visible = not V.expanded; layoutMap(false) end)
end, 1.1)
wire(Info.Travel, function()
	local can = travelState()
	if not can then shake(Info.Travel); return end
	pop(Info.Travel, 0.85)
	local c = Info.Travel.Position + UDim2.fromOffset(Info.Travel.Size.X.Offset / 2, Info.Travel.Size.Y.Offset / 2)
	burst(Info, c, Color3.fromRGB(170, 255, 140))
	-- a pulse runs from the player's pin to the destination so the trip reads at a glance
	local m = V.loc and markers[V.loc]
	if m and not reduced then
		local ring = new("ImageLabel", m, { BackgroundTransparency = 1, Image = A.fx_glow, ImageColor3 = Color3.fromRGB(170, 255, 140), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.5, 0.5), ZIndex = 5 })
		tween(ring, 0.6, { Size = UDim2.fromScale(3, 3), ImageTransparency = 1 }, Enum.EasingStyle.Quint)
		task.delay(0.65, function() ring:Destroy() end)
	end
	Map.OnTravel:Fire(V.world, V.loc)
end, 1.04)
win.Search:GetPropertyChangedSignal("Text"):Connect(function()
	V.search = win.Search.Text
	if not isOpen then return end
	renderWorlds(false); renderInfo(false)
end)
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then close() end
end)
UIS.InputBegan:Connect(function(i)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	if i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.ButtonB then
		if V.loc then selectLoc(V.loc, false) else close() end
	end
end)

-- generated-list layouts
new("UIListLayout", win.Worlds, { Padding = UDim.new(0, 10 * F), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
new("UIPadding", win.Worlds, { PaddingTop = UDim.new(0, 10 * F), PaddingBottom = UDim.new(0, 10 * F), PaddingRight = UDim.new(0, 12 * F) })
new("UIListLayout", win.Filters, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6 * F), SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Center })
new("UIPadding", win.Filters, { PaddingLeft = UDim.new(0, 4 * F), PaddingRight = UDim.new(0, 4 * F) })
new("UIListLayout", Info.Overview.Locations, { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
new("UIListLayout", Info.Encounters.List, { Padding = UDim.new(0, 6 * F), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })

-- ============================================================ idle life
local sparks = {}
for k, img in win.Sparkles:GetChildren() do sparks[k] = { img = img, x = math.random(), y = math.random(), sp = 0.015 + math.random() * 0.025, ph = math.random() * 6.28 } end
local t0 = os.clock()
MenuMotion.bind(gui, script, reduced, function(dt)
	if not isOpen or reduced then return end
	local t = os.clock() - t0
	for _, s in sparks do
		s.y -= s.sp * dt
		if s.y < -0.03 then s.y, s.x = 1.03, math.random() end
		s.img.Position = UDim2.fromScale(s.x + math.sin(t * 1.1 + s.ph) * 0.015, s.y)
		s.img.ImageTransparency = 0.25 + (math.sin(t * 2.6 + s.ph) + 1) * 0.37
		s.img.Rotation = t * 40 + s.ph * 50
	end
	local pin = Canvas.Markers:FindFirstChild("Player")
	if pin and pin.Visible then pin.Rotation = math.sin(t * 2.4) * 4 end
	local m = V.loc and markers[V.loc]
	if m and m.Visible then m.Rotation = math.sin(t * 3) * 5 end
end)
MenuMotion.periodic(gui, script, 3.4, function()
	if isOpen and V.world and cards[V.world] then sweep(cards[V.world]) end
end)

-- ============================================================ data changes
Map.Changed:Connect(function(field)
	if field == "open" then setOpen(S.open) return end
	if not isOpen then return end
	if field == "categories" then refreshCats(); buildFilters(false); buildMap(false); renderInfo(false)
	elseif field == "worlds" then
		renderWorlds(false)
		if not (V.world and worldById(V.world)) then V.world = nil; if S.worlds[1] then selectWorld(S.worlds[1].id, false) end
		else buildFilters(false); buildMap(false); renderInfo(false) end
	elseif field == "current" then placePlayer() end
end)
if S.open then setOpen(true) end
