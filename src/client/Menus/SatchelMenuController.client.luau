-- SatchelMenuController: renders VoxelHud.SatchelApi into the Field Satchel window.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Folder = RS:WaitForChild("VoxelHud")
local Satchel = require(Folder:WaitForChild("SatchelApi"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Satchel, "open", "SatchelMenu")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local Tabs, Grid, Det = win.Tabs, win.Grid, win.Detail
local TEMPLATE = Grid:WaitForChild("Slot")
local S = Satchel.State
local F = 1920 / 1672
local SLOT_NORM, SLOT_SEL = TEMPLATE.Image, win:GetAttribute("SlotSel")

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function pop(o, k, t)
	local sc = o:FindFirstChildOfClass("UIScale")
	if not sc or reduced then return end
	task.spawn(function()
		tween(sc, 0.06, { Scale = k or 0.9 }).Completed:Wait()
		tween(sc, t or 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end
local function sweep(o)
	local s = o:FindFirstChild("ShineSweep")
	if not s or reduced then return end
	s.Visible = true
	local g = s.UIGradient
	g.Offset = Vector2.new(-1, 0)
	tween(g, 0.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine)
end

local TAB_CAT = { All = nil, Care = "care", Prisms = "prisms", Gear = "gear", Materials = "materials" }
local TAB_LABEL = { All = "All Items", Care = "Party Care", Prisms = "Capture Prisms", Gear = "Battle Gear", Materials = "Crafting" }
local tab, selectedId, targetIndex = "All", nil, 1
local isOpen = false
local slots = {}

local function visibleItems()
	local out = {}
	for _, it in S.items do
		if (TAB_CAT[tab] == nil or it.category == TAB_CAT[tab]) and (it.count or 0) > 0 then table.insert(out, it) end
	end
	return out
end
local function find(id) for _, it in S.items do if it.id == id then return it end end end

-- ------------------------------------------------------------ render
local function renderTabs(animate)
	for _, t in Tabs:GetChildren() do
		if t:IsA("TextButton") then
			local on = t.Name == tab
			tween(t.Sel, animate and 0.2 or 0, { ImageTransparency = on and 0 or 1 })
			tween(t.Base, animate and 0.2 or 0, { ImageTransparency = on and 1 or 0 })
			t.Content.ImageTransparency = on and 0 or 0.12
		end
	end
	win.Category.Text = TAB_LABEL[tab]
end

local function setIcon(lbl, it, fallback)
	local old = lbl:FindFirstChild("Painted") if old then old:Destroy() end
	if it and it.paint then
		lbl.Image = ""
		local host = Instance.new("Frame")
		host.Name = "Painted"; host.BackgroundTransparency = 1; host.Size = UDim2.fromScale(1, 1); host.Parent = lbl
		pcall(it.paint, host)
	else
		lbl.Image = it and it.icon or fallback or ""
	end
end

local function renderDetail(animate)
	local it = selectedId and find(selectedId)
	Det.Visible = it ~= nil
	if not it then return end
	setIcon(Det.Icon, it)
	Det.NameText.Text = it.name or "?"
	Det.Desc.Text = it.description or ""
	Det.Owned.Text = "Owned ×" .. tostring(it.count or 0)
	local tg = S.targets[targetIndex] or { name = "Your Party" }
	Det.Target.Label.Text = tg.name or "?"
	setIcon(Det.Target.Icon, tg, win:GetAttribute("PartyIcon"))
	local can = (it.count or 0) > 0 and it.usable ~= false
	win.Use.Glow.BackgroundColor3 = can and Color3.new(1, 1, 1) or Color3.fromRGB(16, 10, 28)
	win.Use.Glow.BackgroundTransparency = can and 1 or 0.45
	win:SetAttribute("CanUse", can)
	if animate and not reduced then
		Det.Icon.UIScale.Scale = 0.7
		tween(Det.Icon.UIScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

local function renderGrid(animate)
	local list = visibleItems()
	if selectedId and not table.find(list, find(selectedId)) then selectedId = nil end
	if not selectedId and list[1] then selectedId = list[1].id end
	for i, it in list do
		local s = slots[i]
		if not s then
			s = TEMPLATE:Clone(); s.Name = "Slot" .. i; s.Visible = true; s.Parent = Grid
			slots[i] = s
			s.MouseEnter:Connect(function()
				tween(s.UIScale, 0.15, { Scale = 1.05 }, Enum.EasingStyle.Back)
				tween(s.Icon, 0.15, { Position = UDim2.fromScale(0.5, 0.40) }, Enum.EasingStyle.Back)
			end)
			s.MouseLeave:Connect(function()
				tween(s.UIScale, 0.15, { Scale = 1 })
				tween(s.Icon, 0.15, { Position = UDim2.fromScale(0.5, 0.43) })
			end)
			s.Activated:Connect(function()
				local id = s:GetAttribute("ItemId")
				if id and id ~= selectedId then selectedId = id; renderGrid(false); renderDetail(true); pop(s, 0.9); sweep(s) end
			end)
			s.SelectionGained:Connect(function()
				local id = s:GetAttribute("ItemId")
				if id and id ~= selectedId then selectedId = id; renderGrid(false); renderDetail(true) end
			end)
		end
		local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
		s.Position = UDim2.fromOffset((10 + col * 162) * F, (10 + row * 186) * F)
		s.Visible = true
		s:SetAttribute("ItemId", it.id)
		setIcon(s.Icon, it)
		s.Badge.Count.Text = "×" .. tostring(it.count or 0)
		local on = it.id == selectedId
		s.Image = on and SLOT_SEL or SLOT_NORM
		s.ZIndex = on and 5 or 4
		if animate and not reduced then
			s.UIScale.Scale = 0.6
			task.delay(0.03 * i, function() if not s.Parent then return end; tween(s.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
	end
	for i = #list + 1, #slots do slots[i].Visible = false end
	local rows = math.ceil(#list / 4)
	Grid.CanvasSize = UDim2.fromOffset(0, (rows * 186 - 10) * F)
	Grid.ScrollBarThickness = rows > 2 and 4 or 0
	Grid.Empty.Visible = #list == 0
end

local function renderAll(animate) renderTabs(animate); renderGrid(animate); renderDetail(animate) end

-- ------------------------------------------------------------ open / close
local baseScale = 1
local function fit()
	local vs = gui.AbsoluteSize
	if vs.X < 2 then return end
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	baseScale = math.min(vs.X / 1920, vs.Y / 1080) * ((touch and vs.Y < 600) and 0.98 or 0.82)
	if isOpen then win.UIScale.Scale = baseScale end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
local function setOpen(open)
	if open == isOpen then return end
	isOpen = open
	if open then
		tab, targetIndex = "All", 1
		renderAll(false)
		win.Position = UDim2.fromScale(0.5, 0.5)
		gui.Enabled = true
		if reduced then win.UIScale.Scale = baseScale return end
		shade.BackgroundTransparency = 1
		tween(shade, 0.25, { BackgroundTransparency = 0.4 })
		-- enter: rises from below and springs up to size (the exit in reverse)
		win.UIScale.Scale = baseScale * 0.78
		win.Position = UDim2.fromScale(0.5, 0.5) + UDim2.fromOffset(0, 60)
		tween(win.UIScale, 0.42, { Scale = baseScale }, Enum.EasingStyle.Back)
		tween(win, 0.34, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
		task.delay(0.08, function() renderGrid(true); renderDetail(true) end)
		for i, t in Tabs:GetChildren() do
			if t:IsA("TextButton") then
				t.UIScale.Scale = 0.8
				task.delay(0.03 * t:GetAttribute("Index"), function() if not t.Parent then return end; tween(t.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
			end
		end
	else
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

-- ------------------------------------------------------------ input
local function setTab(name)
	if name == tab then return end
	tab = name
	local t = Tabs[name]
	pop(t, 0.92)
	renderTabs(true)
	selectedId = nil
	renderGrid(true)
	renderDetail(true)
	pop(win.Category, 0.85)
end
for _, t in Tabs:GetChildren() do
	if t:IsA("TextButton") then
		t.MouseEnter:Connect(function() if t.Name ~= tab then tween(t.UIScale, 0.15, { Scale = 1.04 }, Enum.EasingStyle.Back) end end)
		t.MouseLeave:Connect(function() if not t.Parent then return end; tween(t.UIScale, 0.15, { Scale = 1 }) end)
		t.Activated:Connect(function() setTab(t.Name) end)
	end
end
local function hover(b, on)
	if b.Name == "Use" and not win:GetAttribute("CanUse") then return end
	b.Glow.BackgroundColor3 = Color3.new(1, 1, 1)
	tween(b.UIScale, 0.15, { Scale = on and 1.04 or 1 }, Enum.EasingStyle.Back)
	tween(b.Glow, 0.15, { BackgroundTransparency = on and 0.86 or 1 })
end
for _, b in { win.Close, win.Prev, win.Next, win.Use } do
	b.MouseEnter:Connect(function() hover(b, true) end)
	b.MouseLeave:Connect(function() hover(b, false) end)
end
local function close() if isOpen then Satchel.Close(); Satchel.OnClose:Fire() end end
local function cycle(step)
	local n = #S.targets
	if n < 2 then return end
	targetIndex = (targetIndex - 1 + step) % n + 1
	local lbl = Det.Target.Label
	if not reduced then
		lbl.Position += UDim2.fromOffset(step * 24, 0)
		lbl.TextTransparency = 1
		tween(lbl, 0.2, { Position = UDim2.fromOffset(1268 * F, 616 * F), TextTransparency = 0 })
	end
	renderDetail(false)
end
local function use()
	if not isOpen or not win:GetAttribute("CanUse") then return end
	local it = find(selectedId)
	if not it then return end
	pop(win.Use, 0.93)
	pop(Det.Icon, 0.8, 0.4)
	local tg = S.targets[targetIndex]
	Satchel.OnUse:Fire(it.id, tg and tg.id)
end
win.Close.Activated:Connect(close)
win.Prev.Activated:Connect(function() cycle(-1) end)
win.Next.Activated:Connect(function() cycle(1) end)
win.Use.Activated:Connect(use)
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then close() end
end)
local ORDER = { "All", "Care", "Prisms", "Gear", "Materials" }
UIS.InputBegan:Connect(function(i)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	local k = i.KeyCode
	if k == Enum.KeyCode.Escape or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then close()
	elseif k == Enum.KeyCode.Return then use()
	elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonL1 or k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonR1 then
		local idx = table.find(ORDER, tab)
		setTab(ORDER[(idx - 1 + ((k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonR1) and 1 or -1)) % 5 + 1])
	elseif k == Enum.KeyCode.Left or k == Enum.KeyCode.Right or k == Enum.KeyCode.Up or k == Enum.KeyCode.Down then
		if GuiService.SelectedObject then return end
		local list = visibleItems()
		local idx = 1
		for n, it in list do if it.id == selectedId then idx = n end end
		local d = ({ [Enum.KeyCode.Left] = -1, [Enum.KeyCode.Right] = 1, [Enum.KeyCode.Up] = -4, [Enum.KeyCode.Down] = 4 })[k]
		local nx = math.clamp(idx + d, 1, #list)
		if list[nx] and nx ~= idx then selectedId = list[nx].id; renderGrid(false); renderDetail(true); sweep(slots[nx]) end
	end
end)

-- idle: icon float, sparkles twinkle, a shine across the selected slot now and then
local t0 = os.clock()
MenuMotion.bind(gui, script, reduced, function()
	if not isOpen or reduced then return end
	local t = os.clock() - t0
	Det.Icon.Position = UDim2.fromOffset(1112 * F, (352 + math.sin(t * 2) * 4) * F)
	Det.Sparkle1.ImageTransparency = 0.25 + (math.sin(t * 3) + 1) * 0.3
	Det.Sparkle2.ImageTransparency = 0.25 + (math.sin(t * 3 + 2) + 1) * 0.3
	Det.Sparkle1.Rotation, Det.Sparkle2.Rotation = t * 40, -t * 40
end)
MenuMotion.periodic(gui, script, 3.5, function()
	if isOpen and not reduced then
		for _, s in slots do
			if s.Visible and s:GetAttribute("ItemId") == selectedId then sweep(s) end
		end
	end
end)

Satchel.Changed:Connect(function(field)
	if field == "open" then setOpen(S.open)
	elseif isOpen and field == "items" then
		local before = selectedId and find(selectedId)
		renderGrid(false); renderDetail(false)
		if before then for _, s in slots do if s:GetAttribute("ItemId") == before.id then pop(s.Badge, 0.7) end end end
		pop(Det.Owned, 0.8)
	elseif isOpen and field == "targets" then targetIndex = 1; renderDetail(false) end
end)
if S.open then setOpen(true) end
