-- SurveyMenuController: the Survey Board. Reads VoxelHud.SurveyApi; reports through Survey.OnTask / OnTab / OnClose.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local GuiService = game:GetService("GuiService")

local Survey = require(RS:WaitForChild("VoxelHud"):WaitForChild("SurveyApi"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Survey, "open", "SurveyMenu")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local List = win.Tasks
local S = Survey.State

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function rowsFor() return S.tab ~= "Tasks" and S.pages[S.tab] or S.tasks or {} end
local function render(animate)
	for i = 1, 3 do
		local row, t = List["Task" .. i], rowsFor()[i]
		row.Visible = t ~= nil
		if t then
			local live = t.enabled ~= false or t.done
			row.Icon.Image = win:GetAttribute("Icon_" .. (t.icon or "notes")) or ""
			row.Title.Text = t.title or ""
			row.Note.Text = t.note or ""
			row.ImageTransparency = live and 0 or 0.15 -- not available yet: only lightly dimmed, the art stays readable
			row.Icon.ImageTransparency = live and 0 or 0.2
			row.Title.TextTransparency, row.Note.TextTransparency = live and 0 or 0.2, live and 0 or 0.2
			row.Active = t.enabled ~= false and not t.done
			if animate and not reduced then
				local home = row:GetAttribute("Home")
				row.Position = home + UDim2.fromOffset(70, 0)
				task.delay(0.05 * i, function() tween(row, 0.34, { Position = home }, Enum.EasingStyle.Back) end)
			end
		end
	end
	win.Progress.Text = (S.count or 0) .. " / " .. (S.goal or 2) .. " wild species documented"
	local frac = math.clamp((S.count or 0) / math.max(S.goal or 1, 1), 0, 1)
	if animate and not reduced then tween(win.ProgressBar.Fill, 0.45, { Size = UDim2.fromScale(frac, 1) }) else win.ProgressBar.Fill.Size = UDim2.fromScale(frac, 1) end
end

-- the gold glow sits on whichever row the mouse (or gamepad) is on; it stays there when the mouse leaves
local hot = 1
local function sweep(row)
	if reduced then return end
	local g = row.Glow.Shine.UIGradient
	g.Offset = Vector2.new(-1, 0)
	tween(g, 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end
local function highlight(i, animate)
	if not List["Task" .. i].Visible then return end
	local moved = i ~= hot
	hot = i
	for k = 1, 3 do tween(List["Task" .. k].Glow, 0.2, { ImageTransparency = k == i and 0 or 1 }) end
	if animate and moved then sweep(List["Task" .. i]) end
end
-- tabs: same idea as the rows
local hotTab = "Tasks"
local function sweepTab(name)
	if reduced then return end
	local g = win["Tab_" .. name].Glow.Shine.UIGradient
	g.Offset = Vector2.new(-1, 0)
	tween(g, 0.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end
local function highlightTab(name, animate)
	local moved = name ~= hotTab
	hotTab = name
	for _, n in { "Tasks", "Notes", "Rewards" } do tween(win["Tab_" .. n].Glow, 0.2, { ImageTransparency = n == name and 0 or 1 }) end
	if animate and moved then sweepTab(name) end
end
local baseScale, isOpen = 1, false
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
		S.tab = "Tasks"
		render(false)
		hot = 0; highlight(1, false)
		hotTab = ""; highlightTab("Tasks", false)
		task.delay(0.45, function() if isOpen then sweep(List["Task" .. hot]) end end)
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
		task.delay(0.08, function() render(true) end)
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

local function close()
	if not isOpen then return end
	Survey.Close()
	Survey.OnClose:Fire()
end
local function press(o)
	task.spawn(function()
		tween(o.UIScale, 0.07, { Scale = 0.94 }).Completed:Wait()
		tween(o.UIScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end
for i = 1, 3 do
	local row = List["Task" .. i]
	row.SelectionGained:Connect(function() highlight(i, true) end)
	row.MouseEnter:Connect(function()
		highlight(i, true)
		if not row.Active then return end
		tween(row.UIScale, 0.15, { Scale = 1.02 }, Enum.EasingStyle.Back)
		tween(row.Icon.UIScale, 0.2, { Scale = 1.12 }, Enum.EasingStyle.Back)
	end)
	row.MouseLeave:Connect(function()
		tween(row.UIScale, 0.15, { Scale = 1 })
		tween(row.Icon.UIScale, 0.15, { Scale = 1 })
	end)
	row.Activated:Connect(function()
		local t = rowsFor()[i]
		if not isOpen or not t or t.enabled == false or t.done then return end
		press(row)
		Survey.OnTask:Fire(t.id)
	end)
end
for _, n in { "Tasks", "Notes", "Rewards" } do
	local tab = win["Tab_" .. n]
	tab.MouseEnter:Connect(function()
		highlightTab(n, true)
		tween(tab.UIScale, 0.15, { Scale = 1.05 }, Enum.EasingStyle.Back)
		tween(tab.Icon.UIScale, 0.2, { Scale = 1.15 }, Enum.EasingStyle.Back)
	end)
	tab.MouseLeave:Connect(function()
		tween(tab.UIScale, 0.15, { Scale = 1 })
		tween(tab.Icon.UIScale, 0.15, { Scale = 1 })
	end)
	tab.SelectionGained:Connect(function() highlightTab(n, true) end)
	tab.Activated:Connect(function() if isOpen then press(tab); Survey.SelectTab(n); Survey.OnTab:Fire(n) end end)
end
for _, b in win:GetChildren() do
	if b:IsA("TextButton") and not b.Name:match("^Tab_") then
		b.MouseEnter:Connect(function() if not b.Parent then return end; tween(b.UIScale, 0.15, { Scale = 1.05 }, Enum.EasingStyle.Back); tween(b.Glow, 0.15, { BackgroundTransparency = 0.88 }) end)
		b.MouseLeave:Connect(function() if not b.Parent then return end; tween(b.UIScale, 0.15, { Scale = 1 }); tween(b.Glow, 0.15, { BackgroundTransparency = 1 }) end)
		b.Activated:Connect(function()
			if not isOpen then return end
			press(b)
			close()
		end)
	end
end
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then close() end
end)
UIS.InputBegan:Connect(function(i)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	if i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.ButtonB then close() end
end)

-- idle: the highlighted icon bobs, and its row catches a shine every few seconds
local t0 = os.clock()
MenuMotion.bind(gui, script, reduced, function()
	if not isOpen or reduced then return end
	for k = 1, 3 do
		local ic = List["Task" .. k].Icon
		ic.Rotation = k == hot and math.sin((os.clock() - t0) * 2.4) * 5 or 0
	end
	for _, n in { "Tasks", "Notes", "Rewards" } do
		win["Tab_" .. n].Icon.Position = UDim2.new(0.5, 0, 0.5, -18 * 1920 / 1672 + (n == hotTab and math.sin((os.clock() - t0) * 3) * 3 or 0))
	end
end)
MenuMotion.periodic(gui, script, 3.5, function()
	if isOpen then sweep(List["Task" .. hot]) end
	task.wait(1.75)
	if isOpen and hotTab ~= "" then sweepTab(hotTab) end
end)

Survey.Changed:Connect(function(field)
	if field == "open" then setOpen(S.open)
	elseif field == "tab" and isOpen then render(true); hot = 0; highlight(1, true); highlightTab(S.tab, true)
	elseif isOpen then render(false) end
end)
if S.open then setOpen(true) end
