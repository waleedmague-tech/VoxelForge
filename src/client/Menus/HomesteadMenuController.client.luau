-- HomesteadMenuController: the Homestead (Camp) window. Reads VoxelHud.HomesteadApi; reports through Home.OnRow / OnTab / OnClose.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Home = require(RS:WaitForChild("VoxelHud"):WaitForChild("HomesteadApi"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Home, "open", "HomesteadMenu")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local Rows, Stage = win.Rows, win.Stage
local S = Home.State
local F = 1920 / 1536
local TABS = { "Home", "Plants", "Helpers", "Stools" }
local LAV, WHITE = Color3.fromRGB(176, 160, 196), Color3.new(1, 1, 1)

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function sweep(shineImg, t)
	if reduced then return end
	local g = shineImg.UIGradient
	g.Offset = Vector2.new(-1, 0)
	tween(g, t or 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end
local function press(o)
	task.spawn(function()
		tween(o.UIScale, 0.07, { Scale = 0.95 }).Completed:Wait()
		tween(o.UIScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end

-- ------------------------------------------------------------ render
local function render(animate)
	for i = 1, 4 do
		local row, r = Rows["Row" .. i], (S.rows or {})[i]
		row.Visible = r ~= nil
		if r then
			local live = r.enabled ~= false
			row.Title.Text, row.Note.Text = r.title or "", r.note or ""
			row.ImageTransparency = live and 0 or 0.25
			row.Title.TextTransparency, row.Note.TextTransparency = live and 0 or 0.3, live and 0 or 0.3
			row.Active = live
			if animate and not reduced then
				local home = row:GetAttribute("Home")
				row.Position = home + UDim2.fromOffset(90, 0)
				row.ImageTransparency = 1
				task.delay(0.06 * i, function()
					tween(row, 0.38, { Position = home }, Enum.EasingStyle.Back)
					tween(row, 0.25, { ImageTransparency = live and 0 or 0.25 })
					task.delay(0.25, function() sweep(row.Plate.Shine) end)
				end)
			end
		end
	end
	win.Status.Text = S.status or ""
end

-- ------------------------------------------------------------ highlight: the glow follows the mouse (rows and tabs)
local hotRow, hotTab = 0, "Home"
local function highlightRow(i)
	if i == hotRow then return end
	hotRow = i
	for k = 1, 4 do
		local row = Rows["Row" .. k]
		tween(row.Ring, 0.2, { ImageTransparency = k == i and 0 or 1 })
		tween(row.UIScale, 0.18, { Scale = k == i and 1.025 or 1 }, Enum.EasingStyle.Back)
	end
	if i > 0 then sweep(Rows["Row" .. i].Plate.Shine) end
end
local function highlightTab(name, animate)
	local moved = name ~= hotTab
	hotTab = name
	for _, n in TABS do
		local tab = win["Tab_" .. n]
		tween(tab.Glow, 0.2, { ImageTransparency = n == name and 0 or 1 })
		tween(tab.Label, 0.2, { TextColor3 = n == name and WHITE or LAV })
	end
	if animate and moved then sweep(win["Tab_" .. name].Glow.Shine, 0.6) end
end

-- ------------------------------------------------------------ open / close
local baseScale, isOpen = 1, false
local function fit()
	local vs = gui.AbsoluteSize
	if vs.X < 2 then return end
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	baseScale = math.min(vs.X / 1920, vs.Y / 1280) * ((touch and vs.Y < 600) and 1.0 or 0.86)
	if isOpen then win.UIScale.Scale = baseScale end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local function setOpen(open)
	if open == isOpen then return end
	isOpen = open
	if open then
		render(false)
		hotRow = -1; highlightRow(0)
		hotTab = ""; highlightTab("Home", false)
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
		task.delay(0.08, function() render(true) end)
		for k, n in TABS do
			local tab = win["Tab_" .. n]
			tab.UIScale.Scale = 0.6
			task.delay(0.1 + 0.05 * k, function() if not tab.Parent then return end; tween(tab.UIScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
		task.delay(0.5, function() if isOpen then sweep(win.Tab_Home.Glow.Shine, 0.6) end end)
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
local function close()
	if not isOpen then return end
	Home.Close()
	Home.OnClose:Fire()
end
for i = 1, 4 do
	local row = Rows["Row" .. i]
	row.MouseEnter:Connect(function() highlightRow(i) end)
	row.MouseLeave:Connect(function() if hotRow == i then highlightRow(0) end end)
	row.SelectionGained:Connect(function() highlightRow(i) end)
	row.Activated:Connect(function()
		local r = (S.rows or {})[i]
		if not isOpen or not r or r.enabled == false then return end
		press(row)
		Home.OnRow:Fire(r.id)
	end)
end
for _, n in TABS do
	local tab = win["Tab_" .. n]
	tab.MouseEnter:Connect(function()
		highlightTab(n, true)
		tween(tab.UIScale, 0.15, { Scale = 1.06 }, Enum.EasingStyle.Back)
		tween(tab.Icon.UIScale, 0.2, { Scale = 1.18 }, Enum.EasingStyle.Back)
	end)
	tab.MouseLeave:Connect(function()
		tween(tab.UIScale, 0.15, { Scale = 1 })
		tween(tab.Icon.UIScale, 0.15, { Scale = 1 })
	end)
	tab.SelectionGained:Connect(function() highlightTab(n, true) end)
	tab.Activated:Connect(function() if isOpen then press(tab); Home.OnTab:Fire(n) end end)
end
local cb = win.Close
cb.MouseEnter:Connect(function() if not cb.Parent then return end; tween(cb.UIScale, 0.15, { Scale = 1.06 }, Enum.EasingStyle.Back); tween(cb.Glow, 0.15, { BackgroundTransparency = 0.88 }) end)
cb.MouseLeave:Connect(function() if not cb.Parent then return end; tween(cb.UIScale, 0.15, { Scale = 1 }); tween(cb.Glow, 0.15, { BackgroundTransparency = 1 }) end)
cb.Activated:Connect(function() if isOpen then press(cb); close() end end)
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then close() end
end)
UIS.InputBegan:Connect(function(i)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	if i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.ButtonB then close() end
end)

-- ------------------------------------------------------------ idle life
local motes = {}
for k = 1, 12 do
	motes[k] = { img = Stage["Mote" .. k], x = math.random(), y = math.random(), sp = 0.03 + math.random() * 0.05, ph = math.random() * 6.28 }
end
local t0 = os.clock()
MenuMotion.bind(gui, script, reduced, function(dt)
	if not isOpen or reduced then return end
	local t = os.clock() - t0
	Stage.Lantern.ImageTransparency = 0.5 + math.sin(t * 2.2) * 0.15 + math.sin(t * 7.3) * 0.04 -- slow breath plus a little flicker
	for _, m in motes do
		m.y -= m.sp * dt
		if m.y < -0.05 then m.y, m.x = 1.02, math.random() end
		m.img.Position = UDim2.fromScale(m.x + math.sin(t * 1.3 + m.ph) * 0.02, m.y)
		m.img.ImageTransparency = 0.35 + (math.sin(t * 3 + m.ph) + 1) * 0.3
	end
	for _, n in TABS do
		win["Tab_" .. n].Icon.Rotation = n == hotTab and math.sin(t * 2.6) * 6 or 0
	end
end)
MenuMotion.periodic(gui, script, 4, function()
	if isOpen then
		for i = 1, 4 do
			if Rows["Row" .. i].Visible then sweep(Rows["Row" .. i].Plate.Shine) end
			task.wait(0.12)
		end
	end
end)

Home.Changed:Connect(function(field)
	if field == "open" then setOpen(S.open)
	elseif isOpen then render(false) end
end)
if S.open then setOpen(true) end
