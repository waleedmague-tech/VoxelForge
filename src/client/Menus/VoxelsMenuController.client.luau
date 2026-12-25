-- VoxelsMenuController: the "Your Voxels" window. Reads VoxelHud.VoxelsApi state; reports through Voxels.OnAction.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Folder = RS:WaitForChild("VoxelHud")
local Voxels = require(Folder:WaitForChild("VoxelsApi"))
local BL = require(Folder:WaitForChild("BattleLayout"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Voxels, "open", "VoxelsMenu")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local List, Card, Moves, Hero = win.List, win.Card, win.Moves, win.Hero
local S = Voxels.State
local F = 1920 / 1672
local ROW_ART, EMPTY_ART, DEMO_FOX = win:GetAttribute("RowArt"), win:GetAttribute("EmptyArt"), win:GetAttribute("DemoFox")
local TYPE_NAME = { ember = "Ember", normal = "Normal", stone = "Rock", air = "Wind", leaf = "Leaf", tide = "Water" }
local function icon(t) return win:GetAttribute("Type_" .. (t or "normal")) or BL.types[t or "normal"] or BL.types.normal end
local SEL_INK, ROW_INK = Color3.fromRGB(38, 22, 52), Color3.fromRGB(255, 244, 252)

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- ------------------------------------------------------------ helpers
local function paintInto(host, v, kind)
	local key = (v and (v.species or v.name) or "") .. ":" .. kind
	if host:GetAttribute("Painted") == key then return end
	host:ClearAllChildren()
	host:SetAttribute("Painted", key)
	if not v then return end
	local fn = kind == "model" and (v.model or v.paint) or v.paint
	if fn then pcall(fn, host) return end
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1; im.Size = UDim2.fromScale(1, 1); im.ScaleType = Enum.ScaleType.Fit
	im.Image = (kind == "model" and v.modelImage) or v.image or DEMO_FOX
	im.ZIndex = host.ZIndex
	im.Parent = host
end
local function setBar(b, frac, animate)
	frac = math.clamp(frac, 0, 1)
	b.Fill.Visible = frac > 0
	if animate and not reduced then tween(b.Fill, 0.35, { Size = UDim2.fromScale(frac, 1) }) else b.Fill.Size = UDim2.fromScale(frac, 1) end
end
local GREEN = ColorSequence.new(Color3.fromRGB(176, 248, 92), Color3.fromRGB(96, 206, 40))
local PINK = ColorSequence.new(Color3.fromRGB(255, 160, 186), Color3.fromRGB(232, 96, 136))

-- ------------------------------------------------------------ render
local selected, isOpen = 1, false

local function renderRows(animate)
	local party = S.party or {}
	for i = 1, 5 do
		local row, v = List["Row" .. i], party[i]
		local isSel = v ~= nil and i == selected
		row.Image = v and ROW_ART or EMPTY_ART
		row.ImageTransparency = isSel and 1 or (v and (v.hp or 1) <= 0 and 0.45 or 0) -- the highlight replaces the selected row's art
		for _, n in { "NameText", "Level", "HpText" } do
			row[n].Visible = v ~= nil
			row[n].TextColor3 = isSel and SEL_INK or ROW_INK
			row[n].UIStroke.Transparency = isSel and 1 or 0.35
		end
		row.Hp.Visible, row.TypeIcon.Visible, row.Portrait.Visible = v ~= nil, v ~= nil and v.type ~= nil, v ~= nil
		if v then
			row.NameText.Text = v.name or v.species or "?"
			row.Level.Text = "Lv." .. (v.level or 1)
			row.HpText.Text = math.max(0, math.floor(v.hp or 0)) .. "/" .. (v.maxHp or 1)
			row.TypeIcon.Image = icon(v.type)
			local frac = (v.hp or 0) / math.max(v.maxHp or 1, 1)
			row.Hp.Fill.UIGradient.Color = isSel and PINK or GREEN; setBar(row.Hp, frac, animate)
			paintInto(row.Portrait, v, "row")
		end
	end
	local y = List["Row" .. selected]:GetAttribute("Y")
	local target = UDim2.fromOffset(110 * F, (y - 14) * F)
	List.Selected.Visible = party[selected] ~= nil
	if animate and not reduced then tween(List.Selected, 0.25, { Position = target }, Enum.EasingStyle.Back) else List.Selected.Position = target end
end

local function renderDetail(animate)
	local v = (S.party or {})[selected]
	Card.Visible, Hero.Visible, Moves.Visible = v ~= nil, v ~= nil, v ~= nil
	if not v then return end
	Card.NameText.Text = v.name or v.species or "?"
	Card.Level.Text = "Lv." .. (v.level or 1)
	local t = v.type or "normal"
	Card.TypeText.Text = TYPE_NAME[t] or t
	Card.TypeIcon.Image = icon(t)
	local hp, mx = math.max(0, math.floor(v.hp or 0)), v.maxHp or 1
	Card.HPValue.Text = hp .. " / " .. mx
	Card.HpBar.Fill.UIGradient.Color = GREEN; setBar(Card.HpBar, hp / math.max(mx, 1), animate)
	local xc, xm = v.xpCur, v.xpMax
	Card.XPValue.Text = xc and (xc .. " / " .. xm) or "—"
	setBar(Card.XpBar, xc and xc / math.max(xm or 1, 1) or 0, animate)
	local fr = math.clamp(v.friendship or 0, 0, 3)
	Card.FriendshipValue.Text = tostring(v.friendship or 0)
	for h = 1, 3 do
		local heart, on = Card["Heart" .. h], h <= fr
		heart.ImageColor3 = on and Color3.fromRGB(240, 96, 150) or Color3.fromRGB(196, 184, 200)
		if animate and on and not reduced then
			heart.UIScale.Scale = 0.6
			task.delay(0.05 * h, function() if not heart.Parent then return end; tween(heart.UIScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
	end
	paintInto(Hero.Art, v, "model")
	if animate and not reduced then
		Hero.UIScale.Scale = 0.8
		tween(Hero.UIScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	local ml = v.moves or {}
	for i = 1, 4 do
		local row, m = Moves["Move" .. i], ml[i]
		row.Visible = m ~= nil
		if m then
			row.MoveName.Text = m.name or "—"
			row.Icon.Image = icon(m.type)
			row.Pp.Text = tostring(m.pp or "-") .. "/" .. tostring(m.maxPp or "-") .. " PP"
			if animate and not reduced then
				row.UIScale.Scale = 0.88
				task.delay(0.04 * i, function() if not row.Parent then return end; tween(row.UIScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back) end)
			end
		end
	end
end

local function select(i, animate)
	local v = (S.party or {})[i]
	if not v then return end
	selected = i
	S.selected = i -- the Partner Dossier reads this
	renderRows(animate)
	renderDetail(animate)
	Voxels.OnSelect:Fire(i, v)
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
		selected = math.clamp(S.selected or 1, 1, 5)
		if not (S.party or {})[selected] then selected = 1 end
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
		for i = 1, 5 do
			local row = List["Row" .. i]
			local home = UDim2.fromOffset(128 * F, row:GetAttribute("Y") * F)
			row.Position = home - UDim2.fromOffset(60, 0)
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
local function close()
	if not isOpen then return end
	Voxels.CloseDossier()
	Voxels.Close()
	Voxels.OnClose:Fire()
end
for i = 1, 5 do
	local row = List["Row" .. i]
	row.MouseEnter:Connect(function() if not row.Parent then return end; tween(row.UIScale, 0.15, { Scale = 1.03 }, Enum.EasingStyle.Back) end)
	row.MouseLeave:Connect(function() if not row.Parent then return end; tween(row.UIScale, 0.15, { Scale = 1 }) end)
	row.Activated:Connect(function()
		if not isOpen then return end
		if (S.party or {})[i] then select(i, true) else Voxels.OnAction:Fire("AddSlot", i, nil) end
	end)
	row.SelectionGained:Connect(function() if isOpen then select(i, true) end end)
end
for _, b in win:GetChildren() do
	if b:IsA("TextButton") then
		b.MouseEnter:Connect(function()
			tween(b.UIScale, 0.15, { Scale = 1.05 }, Enum.EasingStyle.Back)
			tween(b.Glow, 0.15, { BackgroundTransparency = 0.88 })
		end)
		b.MouseLeave:Connect(function()
			tween(b.UIScale, 0.15, { Scale = 1 })
			tween(b.Glow, 0.15, { BackgroundTransparency = 1 })
		end)
		b.Activated:Connect(function()
			if not isOpen then return end
			task.spawn(function()
				tween(b.UIScale, 0.07, { Scale = 0.93 }).Completed:Wait()
				tween(b.UIScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
			if b.Name == "Back" then close() return end
			if b.Name == "Details" then Voxels.OpenDossier() end
			Voxels.OnAction:Fire(b.Name, selected, (S.party or {})[selected])
		end)
	end
end
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then close() end
end)
UIS.InputBegan:Connect(function(i)
	if not isOpen or S.dossier or UIS:GetFocusedTextBox() then return end
	local k = i.KeyCode
	if k == Enum.KeyCode.Escape or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then close()
	elseif k == Enum.KeyCode.Up or k == Enum.KeyCode.Down then
		local n = #(S.party or {})
		if n > 0 then select((selected - 1 + (k == Enum.KeyCode.Down and 1 or -1)) % n + 1, true) end
	end
end)

-- idle: the stage figure floats a little
local t0 = os.clock()
local heroHome = Hero.Position
MenuMotion.bind(gui, script, reduced, function()
	if not isOpen or reduced then return end
	Hero.Position = heroHome + UDim2.fromOffset(0, math.sin((os.clock() - t0) * 2) * 4)
end)

Voxels.Changed:Connect(function(field)
	if field == "open" then setOpen(S.open)
	elseif field == "selected" and isOpen then select(S.selected, true)
	elseif field == "party" and isOpen then renderRows(true); renderDetail(false) end
end)
if S.open then setOpen(true) end
