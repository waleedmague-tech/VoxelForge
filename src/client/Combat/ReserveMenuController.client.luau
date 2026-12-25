-- ReserveMenuController: "Choose a Reserve" (opened by the battle Voxels command).
-- Reads VoxelHud.BattleApi state; reports through Battle.OnSwitch / OnReserveBack.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Folder = RS:WaitForChild("VoxelHud")
local Battle = require(Folder:WaitForChild("BattleApi"))
local HL = require(Folder:WaitForChild("HudLayout"))
local BL = require(Folder:WaitForChild("BattleLayout"))
local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("ReserveMenu")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local List, Card, Moves, Stage = win.List, win.Card, win.Moves, win.Stage
local S = Battle.State
local F = 1920 / 1672

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- ------------------------------------------------------------ data helpers
local PORTRAIT = { bunny = 1, dino = 2, panda = 3, fox = 4, frost = 5 }
local TYPE_NAME = { ember = "Ember", normal = "Normal", stone = "Rock", air = "Wind", leaf = "Leaf", tide = "Water" }
local CHIP = {
	ember = { Color3.fromRGB(246, 118, 112), Color3.fromRGB(206, 62, 84) }, normal = { Color3.fromRGB(206, 168, 186), Color3.fromRGB(150, 112, 140) },
	stone = { Color3.fromRGB(222, 190, 132), Color3.fromRGB(170, 130, 80) }, air = { Color3.fromRGB(196, 160, 246), Color3.fromRGB(140, 100, 220) },
	leaf = { Color3.fromRGB(150, 220, 120), Color3.fromRGB(70, 160, 80) }, tide = { Color3.fromRGB(130, 200, 250), Color3.fromRGB(60, 130, 220) },
}
local ROWART = { normal = "rs_mv_normal", ember = "rs_mv_ember", stone = "rs_mv_stone", air = "rs_mv_air" }
local ROWIMG = {}
for k, v in ROWART do ROWIMG[k] = win:GetAttribute(v) end

local function setPortrait(well, v)
	local pic, art = well.Pic, well:FindFirstChild("Art")
	if v and v.paint then
		pic.Visible = false
		if well:GetAttribute("Species") ~= v.species or not art then
			if art then art:Destroy() end
			art = Instance.new("Frame")
			art.Name = "Art"; art.BackgroundTransparency = 1; art.AnchorPoint = Vector2.new(0.5, 0.5)
			art.Position = UDim2.fromScale(0.5, 0.5); art.Size = UDim2.fromScale(0.6, 0.6); art.ZIndex = well.ZIndex
			art.Parent = well
			pcall(v.paint, art)
			well:SetAttribute("Species", v.species)
		end
		return
	end
	if art then art:Destroy() end
	well:SetAttribute("Species", nil)
	pic.Visible = v ~= nil
	if not v then return end
	if PORTRAIT[v.species] and not v.image then -- the party list's own art, zoomed past its ring
		pic.Image = HL.items["portrait_" .. PORTRAIT[v.species]].id
		pic.AnchorPoint, pic.Position, pic.Size = Vector2.new(0.5, 0.556), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.5, 1.5)
	else
		pic.Image = v.image or BL.demo_fox
		pic.AnchorPoint, pic.Position, pic.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.08, 1.08)
	end
end
local function setBar(b, frac, animate)
	frac = math.clamp(frac, 0, 1)
	b.Fill.Visible = frac > 0
	if animate and not reduced then tween(b.Fill, 0.35, { Size = UDim2.fromScale(frac, 1) }) else b.Fill.Size = UDim2.fromScale(frac, 1) end
end
local function hpColor(b, frac)
	b.Fill.UIGradient.Color = frac > 0.5 and ColorSequence.new(Color3.fromRGB(150, 246, 110), Color3.fromRGB(70, 200, 70))
		or frac > 0.2 and ColorSequence.new(Color3.fromRGB(255, 232, 130), Color3.fromRGB(236, 160, 40))
		or ColorSequence.new(Color3.fromRGB(255, 160, 140), Color3.fromRGB(220, 60, 70))
end

-- ------------------------------------------------------------ state
local selected = 1
local isOpen = false

local function renderRows(animate)
	local party = S.party or {}
	for i = 1, 6 do
		local row, v = List["Row" .. i], party[i]
		local isSel = i == selected
		local ink = isSel and Color3.fromRGB(44, 26, 58) or Color3.fromRGB(255, 244, 252)
		for _, n in { "NameText", "Level", "HpText" } do
			row[n].TextColor3 = ink
			row[n].UIStroke.Transparency = isSel and 1 or 0.35
		end
		row.Portrait.Visible, row.NameText.Visible, row.Level.Visible = v ~= nil, v ~= nil, v ~= nil
		row.Hp.Visible, row.HpText.Visible, row.TypeIcon.Visible = v ~= nil, v ~= nil, v and v.type ~= nil
		row.Empty.Visible = v == nil
		row.ImageTransparency = isSel and 1 or (v and ((v.hp or 1) <= 0 and 0.45 or 0) or 0.3) -- the gold highlight replaces the selected row's art
		row.Active = v ~= nil
		if v then
			row.NameText.Text = v.name or v.species or "?"
			row.Level.Text = "Lv." .. (v.level or 1)
			row.HpText.Text = math.max(0, math.floor(v.hp or 0)) .. "/" .. (v.maxHp or 1)
			if v.type then row.TypeIcon.Image = BL.types[v.type] or BL.types.normal end
			local frac = (v.hp or 0) / math.max(v.maxHp or 1, 1)
			hpColor(row.Hp, frac); setBar(row.Hp, frac, animate)
			setPortrait(row.Portrait, v)
		end
	end
	local y = List["Row" .. selected]:GetAttribute("Y")
	local target = UDim2.fromOffset(96 * F, (y - 16) * F)
	if animate and not reduced then tween(List.Selected, 0.25, { Position = target }, Enum.EasingStyle.Back) else List.Selected.Position = target end
end

local function renderDetail(animate)
	local v = (S.party or {})[selected]
	Card.Visible, Stage.Hero.Visible = v ~= nil, v ~= nil
	if not v then return end
	Card.NameText.Text = v.name or v.species or "?"
	Card.Level.Text = "Lv." .. (v.level or 1)
	local t = v.type or "normal"
	Card.TypeBadge.Type.Text = TYPE_NAME[t] or t
	Card.TypeBadge.Icon.Image = BL.types[t] or BL.types.normal
	local c = CHIP[t] or CHIP.normal
	Card.TypeBadge.UIGradient.Color = ColorSequence.new(c[1], c[2])
	local hp, mx = math.max(0, math.floor(v.hp or 0)), v.maxHp or 1
	Card.HPValue.Text = hp .. "/" .. mx
	hpColor(Card.HpBar, hp / math.max(mx, 1)); setBar(Card.HpBar, hp / math.max(mx, 1), animate)
	local xc, xm = v.xpCur, v.xpMax
	if not xc and v.xp then xm = 24; xc = math.floor(v.xp * xm) end
	Card.XPValue.Text = xc and (xc .. "/" .. xm) or "—"
	setBar(Card.XpBar, xc and xc / math.max(xm, 1) or 0, animate)
	local fr = math.clamp(v.friendship or 1, 0, 3)
	Card.FriendshipValue.Text = tostring(v.friendship or 1)
	for h = 1, 3 do
		local heart = Card["Heart" .. h]
		local on = h <= fr
		heart.ImageColor3 = on and Color3.fromRGB(255, 90, 150) or Color3.fromRGB(176, 166, 186)
		if animate and on and not reduced then
			heart.UIScale.Scale = 0.6
			task.delay(0.05 * h, function() tween(heart.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
	end
	setPortrait(Stage.Hero.Portrait, v)
	if animate and not reduced then
		Stage.Hero.UIScale.Scale = 0.75
		tween(Stage.Hero.UIScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	-- moves: this voxel's own list, or the battle move list for the active voxel
	local ml = v.moves or (selected == S.active and S.moves) or {}
	for i = 1, 4 do
		local row, m = Moves["Move" .. i], ml[i]
		row.Visible = m ~= nil
		if m then
			local mt = m.type or "normal"
			row.Image = ROWIMG[mt] or ROWIMG.normal
			row.MoveName.Text = m.name or "—"
			row.IconBg.Icon.Image = BL.types[mt] or BL.types.normal
			row.Chip.Type.Text = TYPE_NAME[mt] or mt
			local cc = CHIP[mt] or CHIP.normal
			row.Chip.UIGradient.Color = ColorSequence.new(cc[1], cc[2])
			row.Pp.Text = tostring(m.pp or "-") .. "/" .. tostring(m.maxPp or "-") .. " PP"
			if animate and not reduced then
				row.UIScale.Scale = 0.85
				task.delay(0.04 * i, function() tween(row.UIScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back) end)
			end
		end
	end
	local can = (v.hp or 0) > 0 and selected ~= S.active
	win.Confirm.Active = can
	win.Confirm.Glow.BackgroundColor3 = can and Color3.new(1, 1, 1) or Color3.fromRGB(16, 10, 28)
	win.Confirm.Glow.BackgroundTransparency = can and 1 or 0.45 -- greyed out: fainted, or already in battle
	win:SetAttribute("CanConfirm", can)
end

local function select(i, animate)
	local party = S.party or {}
	if not party[i] then return end
	selected = i
	renderRows(animate)
	renderDetail(animate)
	if animate and not reduced then
		local g = List.Selected.ShineSweep.UIGradient
		g.Offset = Vector2.new(-1, 0)
		tween(g, 0.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine)
	end
end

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
		selected = S.active or 1
		renderRows(false); renderDetail(false)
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
		for i = 1, 6 do
			local row = List["Row" .. i]
			local home = row.Position
			row.Position = home - UDim2.fromOffset(60, 0)
			row.ImageTransparency += 0
			task.delay(0.04 * i, function() tween(row, 0.32, { Position = home }, Enum.EasingStyle.Back) end)
		end
		task.delay(0.1, function() renderDetail(true) end)
		if UIS:GetLastInputType().Name:match("^Gamepad") then GuiService.SelectedObject = List["Row" .. selected] end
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
for i = 1, 6 do
	local row = List["Row" .. i]
	row.MouseEnter:Connect(function() if row.Active then tween(row.UIScale, 0.15, { Scale = 1.03 }, Enum.EasingStyle.Back) end end)
	row.MouseLeave:Connect(function() tween(row.UIScale, 0.15, { Scale = 1 }) end)
	row.Activated:Connect(function() if isOpen then select(i, true) end end)
	row.SelectionGained:Connect(function() if isOpen then select(i, true) end end)
end
local function hover(b, on)
	if b.Name == "Confirm" and not win:GetAttribute("CanConfirm") then return end
	tween(b.UIScale, 0.15, { Scale = on and 1.05 or 1 }, Enum.EasingStyle.Back)
	b.Glow.BackgroundColor3 = Color3.new(1, 1, 1)
	tween(b.Glow, 0.15, { BackgroundTransparency = on and 0.85 or 1 })
end
local function confirm()
	if not isOpen or not win:GetAttribute("CanConfirm") then return end
	local v = S.party[selected]
	task.spawn(function()
		tween(win.Confirm.UIScale, 0.07, { Scale = 0.93 }).Completed:Wait()
		tween(win.Confirm.UIScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	Battle.HideReserve()
	Battle.OnSwitch:Fire(selected, v)
end
local function back()
	if not isOpen then return end
	Battle.HideReserve()
	Battle.OnReserveBack:Fire()
end
for _, b in { win.Back, win.Confirm } do
	b.MouseEnter:Connect(function() hover(b, true) end)
	b.MouseLeave:Connect(function() hover(b, false) end)
end
win.Confirm.Activated:Connect(confirm)
win.Back.Activated:Connect(back)
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then back() end
end)
UIS.InputBegan:Connect(function(i, gp)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	local k = i.KeyCode
	if k == Enum.KeyCode.Escape or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then back()
	elseif k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA and not GuiService.SelectedObject then confirm()
	elseif k == Enum.KeyCode.Up or k == Enum.KeyCode.Down then
		local n = #(S.party or {})
		if n > 0 then select((selected - 1 + (k == Enum.KeyCode.Down and 1 or -1)) % n + 1, true) end
	end
end)

-- idle: gentle hero float + occasional shine on the selected row
local t0 = os.clock()
MenuMotion.bind(gui, script, reduced, function()
	if not isOpen or reduced then return end
	local t = os.clock() - t0
	Stage.Hero.Position = UDim2.new(0.5, 0, 0.45, math.sin(t * 2) * 5)
	Stage.Hero.Glow.ImageTransparency = 0.45 + math.sin(t * 2) * 0.12
end)
MenuMotion.periodic(gui, script, 4, function()
	if isOpen and not reduced then
		local g = List.Selected.ShineSweep.UIGradient
		g.Offset = Vector2.new(-1, 0)
		tween(g, 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end
end)

Battle.Changed:Connect(function(field)
	if field == "reserveOpen" then setOpen(S.reserveOpen)
	elseif isOpen and (field == "party" or field == "moves") then renderRows(true); renderDetail(false) end
end)
if S.reserveOpen then setOpen(true) end
