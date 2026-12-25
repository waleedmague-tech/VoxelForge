local MenuMotion = require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
-- JournalController: the Journal window. Reads VoxelHud.JournalApi; reports through OnCategory / OnEntry / OnClose.
-- Opens from the Field Activities "Journal" tab and returns there when closed.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Folder = RS:WaitForChild("VoxelHud")
local Journal = require(Folder:WaitForChild("JournalApi"))
local Activities = require(Folder:WaitForChild("FieldActivitiesApi"))
local Fx = require(Folder:WaitForChild("UiFx"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Journal, "open", "Journal")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local List = win:WaitForChild("Categories")
local TEMPLATE = List:WaitForChild("Category")
local Book = win:WaitForChild("Book")
local Photo, Page = Book.Photo, Book.Page
local S = Journal.State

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
local function iconFor(key)
	if type(key) ~= "string" then return "" end
	return win:GetAttribute("Icon_" .. key) or key
end

-- ------------------------------------------------------------ categories
local rows = {}
local function select(id, animate)
	for cid, row in rows do
		local on = cid == id
		tween(row.Sel, animate and 0.2 or 0, { ImageTransparency = on and 0 or 1 })
		tween(row, animate and 0.2 or 0, { ImageTransparency = on and 1 or 0 })
		tween(row.Chevron, animate and 0.2 or 0, { ImageTransparency = on and 0 or 1 })
		row.ZIndex = on and 5 or 4
	end
	local row = rows[id]
	if row and animate then Fx.Sweep(row.Shine.UIGradient, 0.6) end
end

local renderPage
local function renderCategories()
	for _, r in rows do r:Destroy() end
	rows = {}
	for i, c in S.categories do
		local row = TEMPLATE:Clone()
		row.Name = "Cat_" .. c.id
		row.LayoutOrder = i
		row.Visible = true
		row.Icon.Image = iconFor(c.icon)
		row.Label.Text = c.name or c.id
		row.Parent = List
		rows[c.id] = row
		row.MouseEnter:Connect(function()
			Fx.Play("Hover")
			tween(row.UIScale, 0.15, { Scale = 1.04 }, Enum.EasingStyle.Back)
			tween(row.Icon.UIScale, 0.2, { Scale = 1.15 }, Enum.EasingStyle.Back)
			if c.id ~= S.category then tween(row.Chevron, 0.15, { ImageTransparency = 0.35 }) end
		end)
		row.MouseLeave:Connect(function()
			tween(row.UIScale, 0.15, { Scale = 1 })
			tween(row.Icon.UIScale, 0.15, { Scale = 1 })
			if c.id ~= S.category then tween(row.Chevron, 0.15, { ImageTransparency = 1 }) end
		end)
		row.Activated:Connect(function()
			if not S.open then return end
			press(row)
			Fx.Play("Click")
			if c.id ~= S.category then Journal.Select(c.id); Journal.OnCategory:Fire(c.id) end
		end)
	end
	select(S.category, false)
end

-- ------------------------------------------------------------ pages
local function entries() return S.category and S.entries[S.category] or {} end
local UNKNOWN_TITLE, UNKNOWN_TEXT = "???", "Not discovered yet.\nKeep exploring Voxel World to fill in this page!"
renderPage = function(dir)
	local list = entries()
	local n = #list
	S.page = math.clamp(S.page, 1, math.max(n, 1))
	local e = list[S.page]
	local known = e and e.discovered ~= false
	local function apply()
		if not e then
			Photo.Image = ""; Photo.Unknown.Visible = false
			Page.Title.Text = "Nothing here yet"
			Page.Text.Text = "Entries will appear here as you discover them."
		else
			Photo.Image = e.image or ""
			Photo.ImageColor3 = known and Color3.new(1, 1, 1) or Color3.fromRGB(46, 30, 58)
			Photo.Unknown.Visible = not known
			Page.Title.Text = known and (e.title or "") or UNKNOWN_TITLE
			Page.Text.Text = known and (e.text or "") or UNKNOWN_TEXT
		end
		Book.PageNum.Text = n > 0 and (S.page .. " / " .. n) or ""
		Book.Prev.Visible, Book.Next.Visible = n > 1, n > 1
		Book.Prev.ImageTransparency = S.page > 1 and 0 or 0.55
		Book.Next.ImageTransparency = S.page < n and 0 or 0.55
		Book.Prev.Arrow.ImageTransparency, Book.Next.Arrow.ImageTransparency = Book.Prev.ImageTransparency, Book.Next.ImageTransparency
	end
	if not dir or reduced then apply() else
		-- page turn: the old page slides out, the new one slides in from the other side
		local off = dir * 30
		local ph, pg = Photo:GetAttribute("Home"), Page:GetAttribute("Home")
		tween(Photo, 0.12, { Position = ph - UDim2.fromOffset(off, 0), ImageTransparency = 1 })
		tween(Page.Title, 0.12, { TextTransparency = 1 }); tween(Page.Text, 0.12, { TextTransparency = 1 })
		tween(Page, 0.12, { Position = pg - UDim2.fromOffset(off, 0) }).Completed:Once(function()
			apply()
			Photo.Position = ph + UDim2.fromOffset(off, 0); Page.Position = pg + UDim2.fromOffset(off, 0)
			tween(Photo, 0.25, { Position = ph, ImageTransparency = 0 }, Enum.EasingStyle.Quint)
			tween(Page, 0.25, { Position = pg }, Enum.EasingStyle.Quint)
			tween(Page.Title, 0.25, { TextTransparency = 0 }); tween(Page.Text, 0.25, { TextTransparency = 0 })
		end)
	end
	if e then Journal.OnEntry:Fire(S.category, e.id) end
end
local function turn(step)
	local n = #entries()
	local p = math.clamp(S.page + step, 1, math.max(n, 1))
	if p == S.page then return end
	S.page = p
	Fx.Play("Click")
	renderPage(step)
end
for _, n in { "Prev", "Next" } do
	local b = Book[n]
	b.MouseEnter:Connect(function() Fx.Play("Hover"); tween(b.UIScale, 0.15, { Scale = 1.1 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() if not b.Parent then return end; tween(b.UIScale, 0.15, { Scale = 1 }) end)
	b.Activated:Connect(function() if S.open then press(b); turn(n == "Next" and 1 or -1) end end)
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
		renderPage(nil)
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
		-- the category pills pop in one by one, then the selected one catches a shine
		local i = 0
		for _, c in S.categories do
			local row = rows[c.id]
			if not row then continue end
			i += 1
			row.UIScale.Scale = 0.7
			task.delay(0.08 + 0.04 * i, function() if isOpen then tween(row.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end end)
		end
		task.delay(0.55, function() if isOpen and rows[S.category] then Fx.Sweep(rows[S.category].Shine.UIGradient, 0.6) end end)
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

-- closing returns to Field Activities, where the Journal was opened from
local function close()
	if not isOpen then return end
	Journal.Close()
	Journal.OnClose:Fire()
	task.delay(0.3, function() Activities.Open() end)
end
local closeBtn = win.Close
closeBtn.MouseEnter:Connect(function() Fx.Play("Hover"); tween(closeBtn.UIScale, 0.15, { Scale = 1.1 }, Enum.EasingStyle.Back); tween(closeBtn.Glow, 0.15, { BackgroundTransparency = 0.85 }) end)
closeBtn.MouseLeave:Connect(function() if not closeBtn.Parent then return end; tween(closeBtn.UIScale, 0.15, { Scale = 1 }); tween(closeBtn.Glow, 0.15, { BackgroundTransparency = 1 }) end)
closeBtn.Activated:Connect(function() if isOpen then press(closeBtn); Fx.Play("Click"); close() end end)
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	-- outside the frame art (the window box is larger than the art, so use its middle 80%)
	if p.X < a.X + sz.X * 0.02 or p.Y < a.Y + sz.Y * 0.18 or p.X > a.X + sz.X * 0.98 or p.Y > a.Y + sz.Y * 0.82 then close() end
end)
UIS.InputBegan:Connect(function(i)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	local k = i.KeyCode
	if k == Enum.KeyCode.Escape or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then close()
	elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 then turn(1)
	elseif k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then turn(-1)
	elseif k == Enum.KeyCode.Up or k == Enum.KeyCode.Down then
		if GuiService and GuiService.SelectedObject then return end
		local idx = 1
		for i, c in S.categories do if c.id == S.category then idx = i end end
		local nx = math.clamp(idx + (k == Enum.KeyCode.Down and 1 or -1), 1, #S.categories)
		if nx ~= idx then Fx.Play("Click"); Journal.Select(S.categories[nx].id); Journal.OnCategory:Fire(S.categories[nx].id) end
	end
end)

-- idle: the selected pill catches a shine every few seconds
MenuMotion.periodic(gui, script, 3.5, function()
	if isOpen and rows[S.category] then Fx.Sweep(rows[S.category].Shine.UIGradient, 0.6) end
end)

Journal.Changed:Connect(function(field)
	if field == "open" then setOpen(S.open)
	elseif not isOpen then return
	elseif field == "categories" then renderCategories(); renderPage(nil)
	elseif field == "category" then select(S.category, true); renderPage(1)
	elseif field == "entries" then renderPage(nil) end
end)
if S.open then setOpen(true) end
