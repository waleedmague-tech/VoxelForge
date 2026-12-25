-- AchievementsController: the Achievements window. Reads VoxelHud.AchievementsApi; reports through OnClaim / OnCategory / OnClose.
-- Opens from the Field Activities "Achievements" tab and returns there when closed.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local GuiService = game:GetService("GuiService")

local Folder = RS:WaitForChild("VoxelHud")
local Ach = require(Folder:WaitForChild("AchievementsApi"))
local Activities = require(Folder:WaitForChild("FieldActivitiesApi"))
local Fx = require(Folder:WaitForChild("UiFx"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Ach, "open", "Achievements")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local Cats, List = win:WaitForChild("Categories"), win:WaitForChild("List")
local CAT_T, ROW_T = Cats:WaitForChild("Category"), List:WaitForChild("Achievement")
local S = Ach.State
local GOLD, WHITE = Color3.fromRGB(255, 214, 92), Color3.fromRGB(248, 238, 255)

local reduced = Fx.Reduced()
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function press(o)
	task.spawn(function()
		tween(o.UIScale, 0.07, { Scale = 0.94 }).Completed:Wait()
		tween(o.UIScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end
local function asset(prefix, key)
	if type(key) ~= "string" then return "" end
	return win:GetAttribute(prefix .. key) or key
end

-- ------------------------------------------------------------ categories
local cats = {}
local function selectCat(id, animate)
	for cid, r in cats do
		local on = cid == id
		tween(r.Sel, animate and 0.2 or 0, { ImageTransparency = on and 0 or 1 })
		tween(r, animate and 0.2 or 0, { ImageTransparency = on and 1 or 0 })
		tween(r.Chevron, animate and 0.2 or 0, { ImageTransparency = on and 0 or 1 })
		r.ZIndex = on and 5 or 4
	end
	if cats[id] and animate then Fx.Sweep(cats[id].Shine.UIGradient, 0.6) end
end
local function renderCategories()
	for _, r in cats do r:Destroy() end
	cats = {}
	for i, c in S.categories do
		local r = CAT_T:Clone()
		r.Name = "Cat_" .. c.id
		r.LayoutOrder = i
		r.Visible = true
		r.Icon.Image = asset("Icon_", c.icon)
		r.Label.Text = c.name or c.id
		r.Parent = Cats
		cats[c.id] = r
		r.MouseEnter:Connect(function()
			Fx.Play("Hover")
			tween(r.UIScale, 0.15, { Scale = 1.04 }, Enum.EasingStyle.Back)
			tween(r.Icon.UIScale, 0.2, { Scale = 1.15 }, Enum.EasingStyle.Back)
			if c.id ~= S.category then tween(r.Chevron, 0.15, { ImageTransparency = 0.35 }) end
		end)
		r.MouseLeave:Connect(function()
			tween(r.UIScale, 0.15, { Scale = 1 })
			tween(r.Icon.UIScale, 0.15, { Scale = 1 })
			if c.id ~= S.category then tween(r.Chevron, 0.15, { ImageTransparency = 1 }) end
		end)
		r.Activated:Connect(function()
			if not S.open then return end
			press(r)
			Fx.Play("Click")
			if c.id ~= S.category then Ach.Select(c.id); Ach.OnCategory:Fire(c.id) end
		end)
	end
	selectCat(S.category, false)
end

-- ------------------------------------------------------------ rows
local rows = {} -- achievement id -> row
local function find(id) for _, a in S.achievements do if a.id == id then return a end end end
local function ready(a) return (a.progress or 0) >= (a.goal or 1) and not a.claimed end
local activeRewards = {}
local function paint(row, a, animate)
	local goal = math.max(a.goal or 1, 1)
	local p = math.clamp(a.progress or 0, 0, goal)
	local done = p >= goal
	row.Medal.Image = asset("Medal_", a.icon)
	row.Title.Text = a.title or a.id
	row.Desc.Text = a.description or ""
	row.Count.Text = done and "Complete!" or (p .. " / " .. goal)
	row.Count.TextColor3 = done and GOLD or WHITE
	local frac = UDim2.fromScale(p / goal, 1)
	row.Bar.Fill.Visible = p > 0
	if animate and not reduced then
		row.Bar.Fill.Size = UDim2.fromScale(0, 1)
		tween(row.Bar.Fill, 0.7, { Size = frac }, Enum.EasingStyle.Quint)
		task.delay(0.55, function() if row.Parent then Fx.Sweep(row.Bar.Fill.Shine.UIGradient, 0.6) end end)
	else
		tween(row.Bar.Fill, 0.35, { Size = frac })
	end
	row.Reward.Image = a.reward or win:GetAttribute("Gift")
	row.Reward.ImageColor3 = a.claimed and Color3.fromRGB(150, 140, 160) or Color3.new(1, 1, 1)
	row.Reward.ImageTransparency = a.claimed and 0.25 or 0
	row.Reward.Claimed.Visible = a.claimed == true
	local canClaim = ready(a)
	row.Reward.Active = canClaim
	if canClaim then
		activeRewards[row] = true
	else
		activeRewards[row] = nil
		row.Reward.Rotation = 0
		row.Reward.Position = UDim2.fromOffset(1164, 68)
	end
	row.Glow.UIStroke.Color = ready(a) and GOLD or Color3.fromRGB(255, 214, 120)
end
local function visible()
	local out = {}
	for _, a in S.achievements do
		if S.category == "all" or a.category == S.category then table.insert(out, a) end
	end
	return out
end
local function renderRows(animate)
	for _, r in rows do r:Destroy() end
	rows = {}
	table.clear(activeRewards)
	local list = visible()
	for i, a in list do
		local r = ROW_T:Clone()
		r.Name = "Ach_" .. a.id
		r.LayoutOrder = i
		r.Visible = true
		r.Parent = List
		rows[a.id] = r
		paint(r, a, animate)
		r.MouseEnter:Connect(function()
			Fx.Play("Hover")
			tween(r.UIScale, 0.15, { Scale = 1.015 }, Enum.EasingStyle.Back)
			tween(r.Glow.UIStroke, 0.15, { Transparency = 0.2 })
			tween(r.Medal.UIScale, 0.2, { Scale = 1.08 }, Enum.EasingStyle.Back)
			Fx.Sweep(r.Shine.UIGradient, 0.6)
		end)
		r.MouseLeave:Connect(function()
			tween(r.UIScale, 0.15, { Scale = 1 })
			tween(r.Glow.UIStroke, 0.15, { Transparency = ready(a) and 0.45 or 1 })
			tween(r.Medal.UIScale, 0.15, { Scale = 1 })
		end)
		local function claim()
			local cur = find(a.id)
			if not S.open or not cur or not ready(cur) then return end
			press(r.Reward)
			Fx.Play("Click"); Fx.Play("Chime")
			Ach.OnClaim:Fire(a.id)
		end
		r.Reward.Activated:Connect(claim)
		r.Activated:Connect(function() if ready(a) then claim() end end)
		r.Glow.UIStroke.Transparency = ready(a) and 0.45 or 1
		if animate and not reduced then
			r.UIScale.Scale = 0.85
			task.delay(0.06 * i, function() if r.Parent then tween(r.UIScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back) end end)
		end
	end
	win.Empty.Visible = #list == 0
	List.CanvasPosition = Vector2.zero
end

-- ------------------------------------------------------------ open / close
local baseScale, isOpen, stopFx = 1, false, nil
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
		renderCategories()
		renderRows(true)
		win.Position = UDim2.fromScale(0.5, 0.5)
		gui.Enabled = true
		Fx.Play("Open")
		if stopFx then stopFx() end
		stopFx = Fx.Particles(win.Fx, "Magic")
		if reduced then win.UIScale.Scale = baseScale return end
		shade.BackgroundTransparency = 1
		tween(shade, 0.25, { BackgroundTransparency = 0.4 })
		-- enter: rises from below and springs up to size (the exit in reverse)
		win.UIScale.Scale = baseScale * 0.78
		win.Position = UDim2.fromScale(0.5, 0.5) + UDim2.fromOffset(0, 60)
		tween(win.UIScale, 0.42, { Scale = baseScale }, Enum.EasingStyle.Back)
		tween(win, 0.34, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
		local i = 0
		for _, c in S.categories do
			local r = cats[c.id]
			if not r then continue end
			i += 1
			r.UIScale.Scale = 0.7
			task.delay(0.08 + 0.04 * i, function() if isOpen then tween(r.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end end)
		end
		task.delay(0.55, function() if isOpen and cats[S.category] then Fx.Sweep(cats[S.category].Shine.UIGradient, 0.6) end end)
	else
		if stopFx then stopFx(); stopFx = nil end
		Fx.Play("Close")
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

-- closing returns to Field Activities, where Achievements was opened from
local function close()
	if not isOpen then return end
	Ach.Close()
	Ach.OnClose:Fire()
	task.delay(0.3, function() Activities.Open() end)
end
local closeBtn = win.Close
closeBtn.MouseEnter:Connect(function() Fx.Play("Hover"); tween(closeBtn.UIScale, 0.15, { Scale = 1.1 }, Enum.EasingStyle.Back); tween(closeBtn.Glow, 0.15, { BackgroundTransparency = 0.85 }) end)
closeBtn.MouseLeave:Connect(function() if not closeBtn.Parent then return end; tween(closeBtn.UIScale, 0.15, { Scale = 1 }); tween(closeBtn.Glow, 0.15, { BackgroundTransparency = 1 }) end)
closeBtn.Activated:Connect(function() if isOpen then press(closeBtn); Fx.Play("Click"); close() end end)
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X + sz.X * 0.02 or p.Y < a.Y + sz.Y * 0.18 or p.X > a.X + sz.X * 0.98 or p.Y > a.Y + sz.Y * 0.82 then close() end
end)
UIS.InputBegan:Connect(function(i)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	local k = i.KeyCode
	if k == Enum.KeyCode.Escape or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then close()
	elseif (k == Enum.KeyCode.Up or k == Enum.KeyCode.Down or k == Enum.KeyCode.ButtonL1 or k == Enum.KeyCode.ButtonR1) and not GuiService.SelectedObject then
		local idx = 1
		for n, c in S.categories do if c.id == S.category then idx = n end end
		local step = (k == Enum.KeyCode.Down or k == Enum.KeyCode.ButtonR1) and 1 or -1
		local nx = math.clamp(idx + step, 1, #S.categories)
		if nx ~= idx then Fx.Play("Click"); Ach.Select(S.categories[nx].id); Ach.OnCategory:Fire(S.categories[nx].id) end
	end
end)

-- idle: ready rewards bounce, the selected pill catches a shine now and then
local t0 = os.clock()
MenuMotion.bind(gui, script, reduced, function()
	if not isOpen or reduced then return end
	if next(activeRewards) == nil then return end
	local t = os.clock() - t0
	local rotation = math.sin(t * 6) * 6
	local position = UDim2.fromOffset(1164, 68 - math.abs(math.sin(t * 3)) * 8)
	for row in activeRewards do
		row.Reward.Rotation = rotation
		row.Reward.Position = position
	end
end)
MenuMotion.periodic(gui, script, 3.5, function()
	if isOpen and cats[S.category] then Fx.Sweep(cats[S.category].Shine.UIGradient, 0.6) end
end)

Ach.Changed:Connect(function(field, id)
	if field == "open" then setOpen(S.open)
	elseif not isOpen then return
	elseif field == "categories" then renderCategories()
	elseif field == "category" then selectCat(S.category, true); renderRows(true)
	elseif field == "achievements" then renderRows(false)
	elseif field == "achievement" then
		local r, a = rows[id], find(id)
		if r and a then
			paint(r, a, false)
			r.Glow.UIStroke.Transparency = ready(a) and 0.45 or 1
			if a.claimed then press(r.Reward) end
		end
	end
end)
if S.open then setOpen(true) end
