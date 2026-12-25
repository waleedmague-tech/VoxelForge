-- DossierMenuController: Partner Dossier for the voxel selected in Your Voxels (VoxelsApi.State.dossier).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MenuMotion = require(RS:WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Voxels = require(RS:WaitForChild("VoxelHud"):WaitForChild("VoxelsApi"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Voxels, "dossier", "DossierMenu")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local Card, Moves, Hero = win.Card, win.Moves, win.Hero
local S = Voxels.State
local TYPE_NAME = { ember = "Ember", normal = "Normal", stone = "Rock", air = "Wind", leaf = "Leaf", tide = "Water" }
local function icon(t) return win:GetAttribute("Type_" .. (t or "normal")) or win:GetAttribute("Type_normal") end

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function setBar(b, frac, animate)
	frac = math.clamp(frac, 0, 1)
	b.Fill.Visible = frac > 0
	if animate and not reduced then tween(b.Fill, 0.4, { Size = UDim2.fromScale(frac, 1) }) else b.Fill.Size = UDim2.fromScale(frac, 1) end
end

local function render(animate)
	local i = S.selected or 1
	local v = (S.party or {})[i]
	if not v then return end
	local art = Hero.Art
	local key = (v.species or v.name or "") .. ":model"
	if art:GetAttribute("Painted") ~= key then
		art:ClearAllChildren(); art:SetAttribute("Painted", key)
		local fn = v.model or v.paint
		if fn then pcall(fn, art) else
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency = 1; im.Size = UDim2.fromScale(1, 1); im.ScaleType = Enum.ScaleType.Fit
			im.Image = v.modelImage or v.image or win:GetAttribute("DemoFox"); im.ZIndex = 3; im.Parent = art
		end
	end
	Card.NameText.Text = v.name or v.species or "?"
	Card.Level.Text = "Lv. " .. (v.level or 1)
	Card.TypeChip.Type.Text = TYPE_NAME[v.type or "normal"] or v.type
	Card.TypeChip.Icon.Image = icon(v.type)
	local hp, mx = math.max(0, math.floor(v.hp or 0)), v.maxHp or 1
	Card.HPValue.Text = hp .. " / " .. mx
	setBar(Card.HpBar, hp / math.max(mx, 1), animate)
	Card.XPValue.Text = v.xpCur and (v.xpCur .. " / " .. (v.xpMax or 1)) or "—"
	setBar(Card.XpBar, v.xpCur and v.xpCur / math.max(v.xpMax or 1, 1) or 0, animate)
	local fr = math.clamp(v.friendship or 0, 0, 3)
	Card.FriendshipValue.Text = tostring(v.friendship or 0)
	for h = 1, 3 do
		Card["Heart" .. h].ImageColor3 = h <= fr and Color3.fromRGB(240, 96, 150) or Color3.fromRGB(196, 184, 200)
	end
	local bits = {}
	if v.nature then table.insert(bits, "<i>" .. v.nature .. "</i>") end
	if v.skill then table.insert(bits, v.skill .. " Skill") end
	table.insert(bits, (v.friendship or 0) .. " Friendship")
	win.Traits.Text = table.concat(bits, "      •      ")
	for m = 1, 4 do
		local row, mv = Moves["Move" .. m], (v.moves or {})[m]
		row.Visible = mv ~= nil
		if mv then
			row.MoveName.Text = mv.name or "—"
			row.Icon.Image = icon(mv.type)
			row.Pp.Text = tostring(mv.pp or "-") .. "/" .. tostring(mv.maxPp or "-") .. " PP"
			if animate and not reduced then
				row.UIScale.Scale = 0.88
				task.delay(0.04 * m, function() if not row.Parent then return end; tween(row.UIScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back) end)
			end
		end
	end
	win.EvolveNote.Text = v.evolveNote or ""
end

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
		Hero.UIScale.Scale = 0.8
		tween(Hero.UIScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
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

local function back() if isOpen then Voxels.CloseDossier() end end
for _, b in win:GetChildren() do
	if b:IsA("TextButton") then
		b.MouseEnter:Connect(function()
			tween(b.UIScale, 0.15, { Scale = 1.04 }, Enum.EasingStyle.Back)
			tween(b.Glow, 0.15, { BackgroundTransparency = 0.88 })
		end)
		b.MouseLeave:Connect(function()
			tween(b.UIScale, 0.15, { Scale = 1 })
			tween(b.Glow, 0.15, { BackgroundTransparency = 1 })
		end)
		b.Activated:Connect(function()
			if not isOpen then return end
			task.spawn(function()
				tween(b.UIScale, 0.07, { Scale = 0.94 }).Completed:Wait()
				tween(b.UIScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
			if b.Name == "Back" then back() return end
			Voxels.OnAction:Fire(b.Name, S.selected, (S.party or {})[S.selected])
		end)
	end
end
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then back() end
end)
UIS.InputBegan:Connect(function(i)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	if i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.ButtonB then back() end
end)

local t0, heroHome = os.clock(), Hero.Position
MenuMotion.bind(gui, script, reduced, function()
	if not isOpen or reduced then return end
	Hero.Position = heroHome + UDim2.fromOffset(0, math.sin((os.clock() - t0) * 2) * 4)
end)

Voxels.Changed:Connect(function(field)
	if field == "dossier" then setOpen(S.dossier == true)
	elseif isOpen and (field == "party" or field == "selected") then render(true) end
end)

if S.dossier then setOpen(true) end
