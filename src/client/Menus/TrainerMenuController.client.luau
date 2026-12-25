local MenuMotion = require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
-- TrainerMenuController: renders HudApi trainer/party state into the Trainer Menu,
-- animates it and turns clicks into HudApi.Requests.MenuNavigate / MenuClose.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local Folder = RS:WaitForChild("VoxelHud")
local Hud = require(Folder:WaitForChild("HudApi"))
local HL = require(Folder:WaitForChild("HudLayout"))
local gui = require(game:GetService("ReplicatedStorage").VoxelHud:WaitForChild("AcquireScreen"))(Hud, "menuOpen", "TrainerMenu")
local win, shade = gui:WaitForChild("Window"), gui:WaitForChild("Shade")
local ORDER = { "Voxels", "Satchel", "Dex", "Map", "Activities", "Social", "Log", "Settings" }

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- fit the window: desktop scales with the screen, phones get a readable minimum
local baseScale = 1
local function fit()
	local vs = gui.AbsoluteSize
	if vs.X < 2 then return end
	local s = math.min(vs.X / (win.Size.X.Offset + 40), vs.Y / (win.Size.Y.Offset + 40))
	baseScale = math.clamp(s, 0.3, 1.2) * (vs.Y < 600 and 0.95 or 0.75) -- 25% smaller than full-screen; phones stay readable
	if gui.Enabled then win.UIScale.Scale = baseScale end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

-- ------------------------------------------------------------ data
local PORTRAIT = { bunny = 1, dino = 2, panda = 3, fox = 4, frost = 5 }
local function render()
	local t = Hud.State.trainer
	local party = t.party or Hud.State.party
	win.PlayerName.Text = (t.name ~= "" and t.name) or Players.LocalPlayer.Name
	local max = t.partyMax or 6
	win.StatParty.Text = #party .. "/" .. max .. " Party"
	win.StatCoins.Text = tostring(t.coins or Hud.State.coins or 0) .. " Coins"
	win.StatLocation.Text = (t.location ~= "" and t.location) or Hud.State.location
	for i = 1, 6 do
		local slot, v = win["Party" .. i], party[i]
		local por = slot.Portrait
		slot.Visible = i <= max
		por.Visible = v ~= nil
		slot.BackgroundTransparency = v and 1 or 0
		slot.UIStroke.Transparency = v and 1 or 0.55
		local art = por:FindFirstChild("Art")
		if v and v.paint then
			por.Image = ""
			if not art or por:GetAttribute("Species") ~= v.species then
				if art then art:Destroy() end
				art = Instance.new("Frame")
				art.Name = "Art"
				art.BackgroundTransparency = 1
				art.Size = UDim2.fromScale(1, 1)
				art.ZIndex = 6
				art.Parent = por
				pcall(v.paint, art)
				for _, d in art:GetDescendants() do if d:IsA("GuiObject") then d.ZIndex = 6 end end
				por:SetAttribute("Species", v.species)
			end
		elseif v then
			if art then art:Destroy() end
			por:SetAttribute("Species", nil)
			por.Image = HL.items["portrait_" .. (PORTRAIT[v.species] or 1)].id
		end
	end
end

-- ------------------------------------------------------------ open / close
local blur = Lighting:FindFirstChild("TrainerMenuBlur") or Instance.new("BlurEffect")
blur.Name = "TrainerMenuBlur"
blur.Size = 0
blur.Parent = Lighting
local isOpen = false
local function setOpen(open)
	if open == isOpen then return end
	isOpen = open
	if open then
		render()
		gui.Enabled = true
		shade.BackgroundTransparency = 1
		win.UIScale.Scale = baseScale * 0.9
		tween(shade, 0.25, { BackgroundTransparency = 0.45 })
		tween(blur, 0.3, { Size = 14 })
		tween(win.UIScale, 0.32, { Scale = baseScale }, Enum.EasingStyle.Back)
		for n, name in ORDER do -- tiles pop in one after another
			local face = win["Tile_" .. name].Face
			face.UIScale.Scale = 0.6
			task.delay(0.04 * n, function() if not face.Parent then return end; tween(face.UIScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
		task.delay(0.45, function()
			for n, name in ORDER do
				local g = win["Tile_" .. name].Face.ShineSweep.UIGradient
				task.delay(0.06 * n, function()
					g.Offset = Vector2.new(-1, 0)
					tween(g, 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				end)
			end
		end)
	else
		tween(shade, 0.2, { BackgroundTransparency = 1 })
		tween(blur, 0.2, { Size = 0 })
		tween(win.UIScale, 0.18, { Scale = baseScale * 0.92 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
		if not isOpen then gui.Enabled = false end
	end
end

-- ------------------------------------------------------------ interaction
for _, name in ORDER do
	local face = win["Tile_" .. name].Face
	local g = face.ShineSweep.UIGradient
	face.MouseEnter:Connect(function()
		tween(face.UIScale, 0.18, { Scale = 1.05 }, Enum.EasingStyle.Back)
		tween(face, 0.18, { Position = UDim2.new(0.5, 0, 0.5, -6) }, Enum.EasingStyle.Back)
		g.Offset = Vector2.new(-1, 0)
		tween(g, 0.55, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine)
	end)
	face.MouseLeave:Connect(function()
		tween(face.UIScale, 0.18, { Scale = 1 })
		tween(face, 0.18, { Position = UDim2.fromScale(0.5, 0.5) })
	end)
	face.MouseButton1Down:Connect(function() if not face.Parent then return end; tween(face.UIScale, 0.07, { Scale = 0.95 }) end)
	face.Activated:Connect(function()
		tween(face.UIScale, 0.22, { Scale = 1.05 }, Enum.EasingStyle.Back)
		Hud.Requests.MenuNavigate:Fire(name)
	end)
end
local close = win.Close
close.MouseEnter:Connect(function()
	tween(close, 0.2, { Rotation = 90 }, Enum.EasingStyle.Back)
	tween(close.UIScale, 0.2, { Scale = 1.1 }, Enum.EasingStyle.Back)
end)
close.MouseLeave:Connect(function()
	tween(close, 0.2, { Rotation = 0 })
	tween(close.UIScale, 0.2, { Scale = 1 })
end)
local function requestClose() Hud.Requests.MenuClose:Fire() end
close.Activated:Connect(requestClose)
shade.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p, a, sz = i.Position, win.AbsolutePosition, win.AbsoluteSize
	if p.X < a.X or p.Y < a.Y or p.X > a.X + sz.X or p.Y > a.Y + sz.Y then requestClose() end -- outside the window only
end)
-- keyboard close (unless the game owns input, as in VOXEL WORLD)
UIS.InputBegan:Connect(function(i, processed)
	if not isOpen or UIS:GetFocusedTextBox() then return end
	local hud = gui.Parent:FindFirstChild("ExplorationHUD")
	if hud and hud:GetAttribute("HostHandlesInput") then return end
	if i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.M or i.KeyCode == Enum.KeyCode.ButtonB then requestClose() end -- Tab toggles via the HUD
end)

-- idle: a shine cascade across the tiles while the menu is open
MenuMotion.periodic(gui, script, 5, function()
	if isOpen and not reduced then
		for n, name in ORDER do
			local g = win["Tile_" .. name].Face.ShineSweep.UIGradient
			task.delay(0.07 * n, function()
				if not isOpen or not g:IsDescendantOf(gui) then return end
				g.Offset = Vector2.new(-1, 0)
				tween(g, 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			end)
		end
	end
end)

Hud.Changed:Connect(function(field)
	if field == "menuOpen" then
		task.spawn(setOpen, Hud.State.menuOpen)
	elseif isOpen and (field == "trainer" or field == "party" or field == "currency" or field == "location") then
		render()
	end
end)
if Hud.State.menuOpen then task.spawn(setOpen, true) end
