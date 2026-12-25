-- InteractionController: renders VoxelHud.InteractionApi with the one template in StarterGui.Interaction.
-- Layout adapts to the data: unused sections hide and the window resizes (see InteractionApi for the data fields).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Folder = RS:WaitForChild("VoxelHud")
local Api = require(Folder:WaitForChild("InteractionApi"))
local Fx = require(Folder:WaitForChild("UiFx"))
local C = Api.Config

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Interaction")
local shade, win = gui:WaitForChild("Shade"), gui:WaitForChild("Window")
local Head, Body, Foot = win:WaitForChild("Header"), win:WaitForChild("Body"), win:WaitForChild("Footer")
local ArtPanel, Main = Body:WaitForChild("ArtPanel"), Body:WaitForChild("Main")
local Tabs, Well, Empty, Bubble, Message = Main.Tabs, Main.Well, Main.Empty, Main.Bubble, Main.Message
local List = Well.List
local TAB, OPTION, BUTTON = Tabs.Tab, List.Option, Foot.Button
local PINK = { img = "rbxassetid://0", rect = Rect.new(55, 55, 105, 55), m = 12 }
local DARK = { img = "rbxassetid://0", rect = Rect.new(55, 55, 105, 55), m = 10 }
local WHITE, SOFT = Color3.fromRGB(255, 244, 252), Color3.fromRGB(238, 214, 240)
local PLUM, PLUM2 = Color3.fromRGB(96, 22, 84), Color3.fromRGB(128, 44, 108)

local reduced = Fx.Reduced()
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.05) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function press(o)
	local s = o:FindFirstChildOfClass("UIScale")
	if not s then return end
	task.spawn(function()
		tween(s, 0.07, { Scale = 0.94 }).Completed:Wait()
		tween(s, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end
local function shake(o)
	local home = o.Position
	task.spawn(function()
		for _, dx in { -7, 6, -4, 2, 0 } do tween(o, 0.04, { Position = home + UDim2.fromOffset(dx, 0) }).Completed:Wait() end
		o.Position = home
	end)
end
local function image(v, tbl)
	if type(v) ~= "string" or v == "" then return "" end
	return (tbl and tbl[v]) or Api.Icons[v] or Api.Art[v] or v
end
-- an image value can be an id / key, or a sprite { image = id, offset = Vector2, size = Vector2 } (atlas art)
local function setImage(lbl, v, tbl)
	if type(v) == "table" then
		lbl.Image = v.image or ""
		lbl.ImageRectOffset, lbl.ImageRectSize = v.offset or Vector2.zero, v.size or Vector2.zero
		return (v.image or "") ~= ""
	end
	local id = image(v, tbl)
	lbl.Image = id
	lbl.ImageRectOffset, lbl.ImageRectSize = Vector2.zero, Vector2.zero
	return id ~= ""
end
local function setSlice(i, s)
	i.Image, i.SliceCenter = s.img, s.rect
	i.Position, i.Size = UDim2.fromOffset(-s.m, -s.m), UDim2.new(1, 2 * s.m, 1, 2 * s.m)
end
local function sweep(o) local g = o:FindFirstChild("Shine") if g then Fx.Sweep(g.Glint.UIGradient, 0.55) end end
local function textHeight(label, text, width)
	local p = Instance.new("GetTextBoundsParams")
	p.Text, p.Font, p.Size, p.Width, p.RichText = text, label.FontFace, label.TextSize, width, true
	local ok, v = pcall(function() return TextService:GetTextBoundsAsync(p) end)
	return ok and v.Y or label.TextSize * 2
end
local function call(fn, ...) if type(fn) == "function" then task.spawn(fn, ...) end end

local S = { d = nil, rows = {}, tabs = {}, buttons = {}, W = 900, H = 700, open = false, closing = false, stopFx = nil, selected = nil }

-- ------------------------------------------------------------ scale (desktop + landscape phones)
local function fitScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
	local s = vp.Y / 1080
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then s *= C.PhoneBoost end
	return math.min(s, (vp.X - 30) / S.W, (vp.Y - 24) / S.H)
end

-- ------------------------------------------------------------ options
local renderList
local function styleRow(row, o, on)
	local blocked = o.disabled or o.locked
	tween(row.Sel, 0.18, { ImageTransparency = on and 0 or 1 })
	tween(row.Bg, 0.18, { ImageTransparency = on and 1 or (blocked and 0.35 or 0) })
	row.Title.TextColor3 = on and PLUM or (blocked and Color3.fromRGB(190, 160, 196) or WHITE)
	row.Title.UIStroke.Enabled = not on
	row.Desc.TextColor3 = on and PLUM2 or (blocked and Color3.fromRGB(176, 146, 182) or SOFT)
	row.Right.TextColor3 = on and PLUM or Color3.fromRGB(255, 226, 140)
	row.Chevron.ImageColor3 = on and Color3.fromRGB(150, 40, 120) or Color3.new(1, 1, 1)
end
local function selectRow(id)
	S.selected = id
	for rid, r in S.rows do styleRow(r.gui, r.o, rid == id) end
end
local function clear(t)
	for _, g in t do (if typeof(g) == "Instance" then g else g.gui):Destroy() end
	table.clear(t)
end

local function rowHeight(d)
	for _, o in d.options or {} do if o.progress then return 88 end end
	return 80
end

renderList = function(d, animate)
	clear(S.rows)
	local opts = d.options or {}
	local rh = rowHeight(d)
	for i, o in opts do
		local row = OPTION:Clone()
		row.Name = "Option_" .. tostring(o.id or i)
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -4, 0, rh)
		local icon = setImage(row.IconWell.Icon, o.icon) and "1" or ""
		row.IconWell.Visible = icon ~= ""
		row.IconWell.Icon.ImageColor3 = o.locked and Color3.fromRGB(120, 96, 130) or (o.iconColor or Color3.new(1, 1, 1))
		row.IconWell.Icon.ImageTransparency = o.disabled and 0.45 or 0
		row.IconWell.Lock.Visible = o.locked ~= nil and o.locked ~= false
		local x = icon ~= "" and 86 or 22
		local reason = (type(o.locked) == "string" and o.locked) or (type(o.disabled) == "string" and o.disabled) or nil
		local sub = reason or o.text
		row.Title.Text = o.title or tostring(o.id or "")
		row.Desc.Text = sub or ""
		row.Desc.Visible = sub ~= nil
		row.Right.Visible = o.right ~= nil
		row.Right.Text = o.right or ""
		local rightW = o.right and 150 or 0
		row.Chevron.Visible = not (o.disabled or o.locked) and o.chevron ~= false
		local tailW = (row.Chevron.Visible and 56 or 20) + rightW
		row.Right.Position = UDim2.new(1, row.Chevron.Visible and -58 or -18, 0.5, 0)
		local hasBar = o.progress ~= nil
		row.Bar.Visible = hasBar
		if hasBar then
			local p = o.progress
			local k = math.clamp((p.value or 0) / math.max(p.max or 1, 1), 0, 1)
			row.Bar.Fill.Size = UDim2.fromScale(k, 1)
			row.Bar.Fill.Visible = k > 0
			row.Bar.Fill.BackgroundColor3 = p.color or (k > 0.5 and Color3.fromRGB(120, 235, 120) or k > 0.2 and Color3.fromRGB(255, 205, 90) or Color3.fromRGB(255, 110, 120))
			row.Bar.Position = UDim2.new(0, x, 1, -20)
			row.Bar.Size = UDim2.new(1, -x - tailW + (o.right and 120 or 0), 0, 9)
		end
		-- vertical rhythm: title + subtitle (+ bar), or the title alone centred
		local top = hasBar and 6 or (sub and 9 or (rh - 32) / 2)
		row.Title.Position = UDim2.fromOffset(x, top)
		row.Title.Size = UDim2.new(1, -x - tailW, 0, 32)
		row.Desc.Position = UDim2.fromOffset(x, top + 31)
		row.Desc.Size = UDim2.new(1, -x - tailW, 0, 26)
		row.Visible = true
		row.Parent = List
		S.rows[o.id or i] = { gui = row, o = o }
		styleRow(row, o, false)
		local blocked = o.disabled or o.locked
		row.MouseEnter:Connect(function()
			if not S.open then return end
			Fx.Play("Hover")
			tween(row.UIScale, 0.16, { Scale = blocked and 1 or 1.025 }, Enum.EasingStyle.Back)
			if not blocked then
				tween(row.IconWell.Icon.UIScale, 0.2, { Scale = 1.14 }, Enum.EasingStyle.Back)
				tween(row.Chevron, 0.16, { Position = UDim2.new(1, -10, 0.5, 0) })
				if S.selected ~= (o.id or i) then tween(row.Bg, 0.16, { ImageColor3 = Color3.fromRGB(255, 225, 250) }) end
				sweep(row)
			end
		end)
		row.MouseLeave:Connect(function()
			tween(row.UIScale, 0.16, { Scale = 1 })
			tween(row.IconWell.Icon.UIScale, 0.16, { Scale = 1 })
			tween(row.Chevron, 0.16, { Position = UDim2.new(1, -16, 0.5, 0) })
			tween(row.Bg, 0.16, { ImageColor3 = Color3.new(1, 1, 1) })
		end)
		row.Activated:Connect(function()
			if not S.open or S.closing then return end
			if blocked then
				shake(row)
				Fx.Play("Close")
				Api.OnBlocked:Fire(d.id, o.id, o)
				return
			end
			press(row)
			Fx.Play("Click")
			selectRow(o.id or i)
			sweep(row)
			Api.OnOption:Fire(d.id, o.id, o)
			call(d.onOption, d.id, o.id, o)
		end)
		if o.selected then S.selected = o.id or i end
		if animate and not reduced then
			row.UIScale.Scale = 0.9
			for _, n in { "Bg", "Sel" } do row[n]:SetAttribute("T", row[n].ImageTransparency) end
			task.delay(0.05 + 0.045 * (i - 1), function()
				if row.Parent then tween(row.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end
			end)
		end
	end
	if S.selected and S.rows[S.selected] then selectRow(S.selected) end
	Empty.Visible = #opts == 0 and d.options ~= nil
	Empty.Text = d.empty or "Nothing here yet."
	List.CanvasPosition = Vector2.zero
end

-- ------------------------------------------------------------ tabs
local layout
local function renderTabs(d)
	clear(S.tabs)
	local tabs = d.tabs or {}
	if #tabs == 0 then return end
	d.tab = d.tab or tabs[1].id
	for i, t in tabs do
		local b = TAB:Clone()
		b.Name = "Tab_" .. tostring(t.id)
		b.LayoutOrder = i
		b.Icon.Visible = setImage(b.Icon, t.icon)
		-- no icon: the label uses the whole pill so it stays centred
		b.Label.Position = UDim2.fromOffset(b.Icon.Visible and 56 or 10, 0)
		b.Label.Size = UDim2.new(1, b.Icon.Visible and -70 or -20, 1, 0)
		b.Label.Text = t.text or tostring(t.id)
		b.Visible = true
		b.Parent = Tabs
		S.tabs[t.id] = b
		local function paint()
			local on = d.tab == t.id
			tween(b.Sel, 0.18, { ImageTransparency = on and 0 or 1 })
			b.Label.TextColor3 = on and WHITE or Color3.fromRGB(228, 198, 232)
		end
		b:SetAttribute("Id", t.id)
		paint()
		b.MouseEnter:Connect(function() Fx.Play("Hover"); tween(b.UIScale, 0.15, { Scale = 1.05 }, Enum.EasingStyle.Back) end)
		b.MouseLeave:Connect(function() tween(b.UIScale, 0.15, { Scale = 1 }) end)
		b.Activated:Connect(function()
			if not S.open or S.closing or d.tab == t.id then return end
			press(b); Fx.Play("Click")
			d.tab = t.id
			for _, other in S.tabs do
				local on = other:GetAttribute("Id") == t.id
				tween(other.Sel, 0.18, { ImageTransparency = on and 0 or 1 })
				other.Label.TextColor3 = on and WHITE or Color3.fromRGB(228, 198, 232)
			end
			if t.options then d.options = t.options; S.selected = nil; renderList(d, true); layout(d, true) end
			Api.OnTab:Fire(d.id, t.id)
			call(d.onTab, d.id, t.id)
		end)
	end
	local current
	for _, t in tabs do if t.id == d.tab then current = t end end
	if current and current.options then d.options = current.options end
end

-- ------------------------------------------------------------ buttons
local close
local function renderButtons(d)
	clear(S.buttons)
	for i, bd in d.buttons or {} do
		local b = BUTTON:Clone()
		b.Name = "Button_" .. tostring(bd.id or i)
		b.LayoutOrder = i
		setSlice(b.Bg, bd.primary and PINK or DARK)
		local ct = b.Content
		ct.Icon.Visible = setImage(ct.Icon, bd.icon)
		ct.Label.Text = bd.text or tostring(bd.id)
		ct.Label.UIStroke.Color = bd.primary and Color3.fromRGB(170, 30, 110) or Color3.fromRGB(60, 14, 60)
		b.Bg.ImageTransparency = bd.disabled and 0.45 or 0
		ct.Label.TextTransparency = bd.disabled and 0.45 or 0
		ct.Icon.ImageTransparency = bd.disabled and 0.45 or 0
		b.Shine.Visible = bd.primary == true
		b.Visible = true
		b.Parent = Foot
		table.insert(S.buttons, b)
		b.MouseEnter:Connect(function()
			if bd.disabled then return end
			Fx.Play("Hover"); tween(b.UIScale, 0.16, { Scale = 1.05 }, Enum.EasingStyle.Back)
			if bd.primary then sweep(b) end
		end)
		b.MouseLeave:Connect(function() tween(b.UIScale, 0.16, { Scale = 1 }) end)
		b.Activated:Connect(function()
			if not S.open or S.closing then return end
			if bd.disabled then shake(b); Fx.Play("Close"); return end
			press(b); Fx.Play(bd.primary and "Chime" or "Click")
			Api.OnButton:Fire(d.id, bd.id, bd)
			call(d.onButton, d.id, bd.id, bd)
			if bd.close then close("button") end
		end)
	end
end

-- ------------------------------------------------------------ layout
layout = function(d, animate)
	local mode = d.mode or (d.message and "confirmation") or (d.dialogue and "dialogue") or "service"
	local art = d.art
	if type(art) == "string" then art = { image = art } end
	local hasArt = art ~= nil and art.image ~= nil
	local W = (hasArt and C.Width or C.WidthNoArt)[mode] or 900
	local innerW = W - 60

	-- header
	local icon = setImage(Head.Badge.Icon, d.icon) and "1" or ""
	Head.Badge.Visible = icon ~= ""
	local tx = icon ~= "" and 138 or 14
	Head.Title.Text = d.title or ""
	Head.Subtitle.Text = d.subtitle or ""
	Head.Subtitle.Visible = d.subtitle ~= nil
	Head.Back.Visible = d.back ~= false
	Head.Back.Label.Text = type(d.back) == "string" and d.back or "Back"
	local tw = innerW - tx - (Head.Back.Visible and 170 or 10)
	Head.Title.Position = UDim2.fromOffset(tx, d.subtitle and 10 or 26)
	Head.Title.Size = UDim2.fromOffset(tw, 48)
	Head.Subtitle.Position = UDim2.fromOffset(tx, 58)
	Head.Subtitle.Size = UDim2.fromOffset(tw, 30)

	local bodyY = 150
	local artW = hasArt and mode ~= "confirmation" and C.ArtWidth[mode] or 0
	local mainX = artW > 0 and artW + 18 or 0
	local mainW = innerW - mainX
	local hasTabs = d.tabs ~= nil and #d.tabs > 0
	local opts = d.options
	local n = opts and #opts or 0
	local rh = rowHeight(d)
	local listH = opts and (n == 0 and 150 or math.min(n, C.MaxRows) * (rh + 10) + 14) or 0
	local tabsH = hasTabs and 64 or 0

	-- art panel (service / selection: framed with caption; dialogue: portrait on the glass)
	ArtPanel.Visible = artW > 0
	local artH = 0
	if artW > 0 then
		ArtPanel.Bg.Visible = mode ~= "dialogue"
		ArtPanel.Halo.Visible = mode ~= "dialogue"
		setImage(ArtPanel.Art, art.image, Api.Art)
		local imgH = math.floor(artW * (mode == "dialogue" and 0.9 or 0.74))
		local y = mode == "dialogue" and 0 or 18
		ArtPanel.Art.Size = UDim2.fromOffset(artW - (mode == "dialogue" and 0 or 30), imgH)
		ArtPanel.Art.UIScale.Scale = art.scale or 1
		ArtPanel.Art.Position = UDim2.fromOffset(artW / 2, y + imgH / 2)
		ArtPanel.Halo.Position = ArtPanel.Art.Position
		ArtPanel.Halo.Size = UDim2.fromOffset(imgH * 1.2, imgH * 1.2)
		ArtPanel.Art:SetAttribute("Home", ArtPanel.Art.Position)
		y += imgH + 6
		local st, sx = ArtPanel.SectionTitle, ArtPanel.SectionText
		st.Visible = art.title ~= nil and mode ~= "dialogue"
		ArtPanel.FlourishL.Visible, ArtPanel.FlourishR.Visible = st.Visible, st.Visible
		if st.Visible then
			st.Text = art.title
			st.Position = UDim2.new(0.5, 0, 0, y)
			local p = Instance.new("GetTextBoundsParams")
			p.Text, p.Font, p.Size, p.Width = art.title, st.FontFace, st.TextSize, 2000
			local ok, b = pcall(function() return TextService:GetTextBoundsAsync(p) end)
			local tw = ok and b.X or 160
			-- long captions shrink to fit and drop the flourishes
			local room = artW - 104
			st.TextSize = tw > room and math.max(18, math.floor(30 * (artW - 56) / tw)) or 30
			local fits = tw <= room
			ArtPanel.FlourishL.Visible, ArtPanel.FlourishR.Visible = fits, fits
			st.Size = UDim2.new(1, fits and -90 or -40, 0, 40)
			local half = math.min(tw, room) / 2
			-- flourishes shorten so they never run past the panel edge
			local fl = math.clamp(artW / 2 - half - 30, 14, 40)
			ArtPanel.FlourishL.Size, ArtPanel.FlourishR.Size = UDim2.fromOffset(fl, 16), UDim2.fromOffset(fl, 16)
			ArtPanel.FlourishL.Position = UDim2.new(0.5, -half - 18, 0, y + 20)
			ArtPanel.FlourishR.Position = UDim2.new(0.5, half + 18, 0, y + 20)
			y += 46
		end
		sx.Visible = art.text ~= nil and mode ~= "dialogue"
		if sx.Visible then
			sx.Text = art.text
			local h = textHeight(sx, art.text, artW - 40)
			sx.Position = UDim2.new(0.5, 0, 0, y)
			sx.Size = UDim2.new(1, -40, 0, h + 4)
			y += h + 8
		end
		artH = y + 18
		ArtPanel:SetAttribute("Caption", st.Visible or sx.Visible)
	end

	-- main column
	Main.Position = UDim2.fromOffset(mainX, 0)
	Main.Size = UDim2.new(1, -mainX, 1, 0)
	Tabs.Visible = hasTabs
	local mainH = 0
	Bubble.Visible = mode == "dialogue" and d.dialogue ~= nil
	Message.Visible = mode == "confirmation"
	if Bubble.Visible then
		Bubble.Text.Text = d.dialogue
		local h = math.max(textHeight(Bubble.Text, d.dialogue, mainW - 52) + 40, 100)
		Bubble.Size = UDim2.new(1, -16, 0, h)
		Bubble.Position = UDim2.fromOffset(16, 0)
		Bubble.Tail.Visible = artW > 0
		mainH = h
	end
	if Message.Visible then
		local m = d.message or {}
		local ma = hasArt and setImage(Message.Art, art.image, Api.Art) and "1" or ""
		Message.Art.Visible = ma ~= ""
		local x = ma ~= "" and 170 or 24
		Message.Title.Visible = m.title ~= nil
		Message.Title.Text = m.title or ""
		Message.Text.Text = m.text or ""
		local th = m.text and textHeight(Message.Text, m.text, mainW - x - 24) or 0
		local titleH = m.title and 44 or 0
		local h = math.max(titleH + th + 52, ma ~= "" and 170 or 110)
		local y0 = (h - titleH - th) / 2
		Message.Title.Position = UDim2.fromOffset(x, y0 - 4)
		Message.Title.Size = UDim2.new(1, -x - 24, 0, 40)
		Message.Text.Position = UDim2.fromOffset(x, y0 + titleH)
		Message.Text.Size = UDim2.new(1, -x - 24, 0, th + 6)
		Message.Size = UDim2.new(1, 0, 0, h)
		mainH = h
	end
	local listY = mainH > 0 and mainH + 16 or tabsH
	Well.Visible = opts ~= nil
	if Well.Visible then mainH = listY + listH end
	local bodyH = math.max(mainH, artH, mode == "dialogue" and artW > 0 and 190 or 0)
	if Well.Visible then
		-- the list stretches to the art panel's height so both columns end together
		local wh = bodyH - listY
		Well.Position = UDim2.fromOffset(0, listY)
		Well.Size = UDim2.new(1, 0, 0, wh)
		Empty.Position = Well.Position
		Empty.Size = Well.Size
	end
	if Bubble.Visible and not Well.Visible then Bubble.Position = UDim2.fromOffset(16, (bodyH - Bubble.Size.Y.Offset) / 2) end
	if hasTabs then
		local tn = #d.tabs
		local w = math.min(tn <= 2 and 280 or 220, (mainW - 12 * (tn - 1)) / tn)
		for _, b in S.tabs do b.Size = UDim2.fromOffset(w, 50) end
	end
	ArtPanel.Size = UDim2.fromOffset(artW, bodyH)
	if artW > 0 and mode ~= "dialogue" and not ArtPanel:GetAttribute("Caption") then
		-- artwork alone: centre it in the panel
		ArtPanel.Art.Position = UDim2.fromOffset(artW / 2, bodyH / 2)
		ArtPanel.Art:SetAttribute("Home", ArtPanel.Art.Position)
		ArtPanel.Halo.Position = ArtPanel.Art.Position
	end
	if mode == "dialogue" and artW > 0 then
		local ih = ArtPanel.Art.Size.Y.Offset
		ArtPanel.Art.Position = UDim2.fromOffset(artW / 2, bodyH / 2)
		ArtPanel.Art:SetAttribute("Home", ArtPanel.Art.Position)
		ArtPanel.Art.Size = UDim2.fromOffset(artW, math.min(ih, bodyH + 10))
	end
	Body.Position = UDim2.fromOffset(30, bodyY)
	Body.Size = UDim2.new(1, -60, 0, bodyH)

	-- footer
	local nb = d.buttons and #d.buttons or 0
	Foot.Visible = nb > 0
	local H = bodyY + bodyH + 34
	if nb > 0 then
		local gap = nb > 2 and 20 or 40
		Foot.UIListLayout.Padding = UDim.new(0, gap)
		local bw = math.clamp((innerW - 60 - gap * (nb - 1)) / nb, 150, nb == 1 and 320 or 300)
		for _, b in S.buttons do b.Size = UDim2.fromOffset(bw, 66) end
		Foot.Position = UDim2.fromOffset(30, bodyY + bodyH + 22)
		H += 22 + 66 + 12
	end
	-- decorations
	win.FlowerBL.Visible = H > 560
	S.W, S.H = W, H
	local size = UDim2.fromOffset(W, H)
	if animate and S.open and not reduced then tween(win, 0.28, { Size = size }, Enum.EasingStyle.Quart) else win.Size = size end
	win.UIScale.Scale = S.open and fitScale() or win.UIScale.Scale
end

-- ------------------------------------------------------------ open / close
local idle
local function startIdle()
	if idle then idle:Disconnect() end
	local t0 = os.clock()
	idle = RunService.RenderStepped:Connect(function()
		if reduced then return end
		local t = os.clock() - t0
		local a = ArtPanel.Art
		local home = a:GetAttribute("Home")
		if home then a.Position = home + UDim2.fromOffset(0, math.sin(t * 1.6) * 5) end
		ArtPanel.Halo.ImageTransparency = 0.55 + math.sin(t * 2.1) * 0.12
		ArtPanel.Halo.Rotation = t * 8
		Message.Art.Rotation = math.sin(t * 1.3) * 4
	end)
end

local function render(d, animate)
	S.selected = nil
	for _, o in d.options or {} do if o.selected then S.selected = o.id end end
	renderTabs(d)
	renderList(d, animate)
	renderButtons(d)
	layout(d, false)
end

local function popDecor()
	for i, n in { "FlowerTL", "FlowerBR", "FlowerBL" } do
		local f = win[n]
		f.UIScale.Scale = 0.3
		f.Rotation = -20
		task.delay(0.12 + i * 0.06, function()
			tween(f.UIScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(f, 0.6, { Rotation = 0 }, Enum.EasingStyle.Back)
		end)
	end
	Head.Badge.UIScale.Scale = 0.4
	task.delay(0.1, function() tween(Head.Badge.UIScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back) end)
	ArtPanel.Art.UIScale.Scale = 0.6
	task.delay(0.14, function()
		local a = S.d and type(S.d.art) == "table" and S.d.art.scale or 1
		tween(ArtPanel.Art.UIScale, 0.5, { Scale = a }, Enum.EasingStyle.Back)
	end)
end

local function open(d)
	if S.open and not S.closing and S.d == d then return end
	S.d = d
	S.closing = false
	local wasOpen = S.open
	render(d, true)
	S.open = true
	Api.State.open = true
	gui.Enabled = true
	shade.Visible, win.Visible = true, true
	local s = fitScale()
	win.UIScale.Scale = s
	if not wasOpen then
		Fx.Play("Open")
		shade.BackgroundTransparency = 1
		tween(shade, 0.25, { BackgroundTransparency = 0.5 })
		if not reduced then
			win.Position = UDim2.new(0.5, 0, 0.5, 60)
			win.UIScale.Scale = s * 0.78
			tween(win, 0.42, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
			tween(win.UIScale, 0.42, { Scale = s }, Enum.EasingStyle.Back)
			popDecor()
		end
		if S.stopFx then S.stopFx() end
		S.stopFx = Fx.Particles(win.Fx, d.fx or "Breeding")
	else
		Fx.Play("Click")
		if not reduced then
			win.UIScale.Scale = s * 0.96
			tween(win.UIScale, 0.25, { Scale = s }, Enum.EasingStyle.Back)
		end
	end
	startIdle()
	Api.Opened:Fire(d.id)
end

close = function(reason)
	if not S.open or S.closing then return end
	S.closing = true
	local d = S.d
	Fx.Play("Close")
	if S.stopFx then S.stopFx(); S.stopFx = nil end
	tween(shade, 0.2, { BackgroundTransparency = 1 })
	local s = win.UIScale.Scale
	tween(win, 0.2, { Position = UDim2.new(0.5, 0, 0.5, 40) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(win.UIScale, 0.2, { Scale = s * 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
	if not S.closing then return end -- reopened meanwhile
	win.Visible, shade.Visible = false, false
	win.Position = UDim2.fromScale(0.5, 0.5)
	S.open, S.closing = false, false
	Api.State.open = false
	Api.State.wantsOpen = false
	if idle then idle:Disconnect(); idle = nil end
	Api.Closed:Fire(d and d.id, reason or "api")
	if d then call(d.onClose, d.id, reason or "api") end
end

Head.Back.MouseEnter:Connect(function() Fx.Play("Hover"); tween(Head.Back.UIScale, 0.15, { Scale = 1.06 }, Enum.EasingStyle.Back); tween(Head.Back.Arrow, 0.15, { Position = UDim2.fromOffset(16, 17) }) end)
Head.Back.MouseLeave:Connect(function() tween(Head.Back.UIScale, 0.15, { Scale = 1 }); tween(Head.Back.Arrow, 0.15, { Position = UDim2.fromOffset(22, 17) }) end)
Head.Back.Activated:Connect(function()
	if not S.open or S.closing then return end
	press(Head.Back)
	local d = S.d
	Api.OnBack:Fire(d.id)
	call(d.onBack, d.id)
	-- stayOnBack: the caller navigates (e.g. back to a previous page) and closes the window itself if needed
	if not d.stayOnBack then close("back") end
end)
UIS.InputBegan:Connect(function(input, processed)
	if not S.open then return end
	if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then close("escape") end
end)
local function onViewport() if S.open and not S.closing then win.UIScale.Scale = fitScale() end end
-- ScreenGui size follows both the current viewport and camera replacements.
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(onViewport)

Api.Requested:Connect(function(action, d)
	if action == "open" then open(d)
	elseif action == "update" and S.open then
		if S.d and d.page ~= S.d.page then S.selected = nil end -- moved to another page: drop the old highlight
		S.d = d
		for _, o in d.options or {} do if o.selected then S.selected = o.id end end
		renderTabs(d); renderList(d, false); renderButtons(d); layout(d, true)
	elseif action == "close" then close("api") end
end)

-- Reconcile an Open or Close requested while the authored ScreenGui was arriving.
win.Visible, shade.Visible = false, false
if Api.State.wantsOpen and Api.State.data then open(Api.State.data) end
