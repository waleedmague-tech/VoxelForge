-- FieldActivitiesController: the Field Activities window. Reads VoxelHud.FieldActivitiesApi;
-- reports through Activities.OnActivity / OnTab / OnClose.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local GuiService = game:GetService("GuiService")

local Activities = require(RS:WaitForChild("VoxelHud"):WaitForChild("FieldActivitiesApi"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Activities, "open", "FieldActivities")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local Cards, Tabs = win:WaitForChild("Cards"), win:WaitForChild("Tabs")
local S = Activities.State

local ORDER = { "Cooking", "Farming", "Mining", "Lumbering", "Fishing", "Building", "Breeding", "Special" }
local TABS = { "All", "Journal", "Survey", "Quests", "Achievements" }

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function sweep(o, t)
	if reduced then return end
	local g = o.Shine.UIGradient
	g.Offset = Vector2.new(-1, 0)
	tween(g, t or 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end
local function press(o)
	task.spawn(function()
		tween(o.UIScale, 0.07, { Scale = 0.94 }).Completed:Wait()
		tween(o.UIScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end

-- ------------------------------------------------------------ render
local function render()
	for _, id in ORDER do
		local card, locked = Cards[id], S.locked[id] == true
		card.ImageTransparency = locked and 0.15 or 0 -- not available yet: only lightly dimmed, the art stays readable
		card.Active = not locked
	end
end

-- the gold glow sits on whichever card the mouse (or gamepad) is on; it stays there when the mouse leaves
local hot = ""
local function highlight(id, animate)
	local moved = id ~= hot
	hot = id
	for _, k in ORDER do tween(Cards[k].Glow, 0.2, { ImageTransparency = k == id and 0 or 1 }) end
	if animate and moved then sweep(Cards[id]) end
end
local hotTab = ""
local function highlightTab(name, animate)
	local moved = name ~= hotTab
	hotTab = name
	for _, n in TABS do tween(Tabs["Tab_" .. n].Glow, 0.2, { ImageTransparency = (n == name and n ~= "All") and 0 or 1 }) end
	if animate and moved then sweep(Tabs["Tab_" .. name], 0.6) end
end

-- ------------------------------------------------------------ open / close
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

local function popIn()
	-- cards pop in one by one (row by row), then the tab bar follows left to right
	for i, id in ORDER do
		local card = Cards[id]
		card.UIScale.Scale = 0.6
		task.delay(0.08 + 0.035 * i, function() if isOpen then tween(card.UIScale, 0.34, { Scale = 1 }, Enum.EasingStyle.Back) end end)
	end
	for i, n in TABS do
		local tab = Tabs["Tab_" .. n]
		tab.UIScale.Scale = 0.8
		task.delay(0.3 + 0.04 * i, function() if isOpen then tween(tab.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end end)
	end
end

local function setOpen(open)
	if open == isOpen then return end
	isOpen = open
	if open then
		render()
		hot = ""; highlight(ORDER[1], false)
		hotTab = ""; highlightTab("All", false)
		task.delay(0.6, function() if isOpen then sweep(Cards[hot]) end end)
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
		popIn()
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
	Activities.Close()
	Activities.OnClose:Fire()
end

-- ------------------------------------------------------------ input
for _, id in ORDER do
	local card = Cards[id]
	card.SelectionGained:Connect(function() highlight(id, true) end)
	card.MouseEnter:Connect(function()
		highlight(id, true)
		if not card.Active then return end
		tween(card.UIScale, 0.15, { Scale = 1.04 }, Enum.EasingStyle.Back)
	end)
	card.MouseLeave:Connect(function() if not card.Parent then return end; tween(card.UIScale, 0.15, { Scale = 1 }) end)
	card.Activated:Connect(function()
		if not isOpen or S.locked[id] then return end
		press(card)
		sweep(card, 0.5)
		Activities.OnActivity:Fire(id)
	end)
end
for _, n in TABS do
	local tab = Tabs["Tab_" .. n]
	tab.MouseEnter:Connect(function()
		highlightTab(n, true)
		tween(tab.UIScale, 0.15, { Scale = 1.05 }, Enum.EasingStyle.Back)
	end)
	tab.MouseLeave:Connect(function()
		tween(tab.UIScale, 0.15, { Scale = 1 })
		highlightTab("All", false)
	end)
	tab.SelectionGained:Connect(function() highlightTab(n, true) end)
	tab.Activated:Connect(function()
		if not isOpen then return end
		press(tab)
		if n ~= "All" then Activities.OnTab:Fire(n) end
	end)
end
local closeBtn = win.Close
closeBtn.MouseEnter:Connect(function() if not closeBtn.Parent then return end; tween(closeBtn.UIScale, 0.15, { Scale = 1.05 }, Enum.EasingStyle.Back); tween(closeBtn.Glow, 0.15, { BackgroundTransparency = 0.88 }) end)
closeBtn.MouseLeave:Connect(function() if not closeBtn.Parent then return end; tween(closeBtn.UIScale, 0.15, { Scale = 1 }); tween(closeBtn.Glow, 0.15, { BackgroundTransparency = 1 }) end)
closeBtn.Activated:Connect(function()
	if not isOpen then return end
	press(closeBtn)
	close()
end)
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then close() end
end)
UIS.InputBegan:Connect(function(i)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	if i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.ButtonB then close() end
end)

-- idle: the highlighted card floats gently, and catches a shine every few seconds
local t0 = os.clock()
MenuMotion.bind(gui, script, reduced, function()
	if not isOpen or reduced then return end
	local t = os.clock() - t0
	for _, id in ORDER do
		local card = Cards[id]
		local home = card:GetAttribute("Home")
		card.Position = id == hot and home + UDim2.fromOffset(0, math.sin(t * 2.4) * 3) or home
	end
end)
MenuMotion.periodic(gui, script, 3.5, function()
	if isOpen and Cards:FindFirstChild(hot) then sweep(Cards[hot]) end
	task.wait(1.75)
	if isOpen then sweep(Tabs.Tab_All, 0.6) end
end)

Activities.Changed:Connect(function(field)
	if field == "open" then setOpen(S.open)
	elseif isOpen then render() end
end)
if S.open then setOpen(true) end
