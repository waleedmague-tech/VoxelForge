-- MOVE LAB (2026-12-01): admin-only picker beside the battle buttons, shown only in the practice fight.
-- Pick a CREATURE (restarts the practice fight as that species) and press any MOVE to use it right away,
-- so every move can be checked on every species (e.g. the shared neutral Rush on a non-Fox).
-- Server side: ServerScriptService.FoxVFXLabServer (MoveLab remote, Studio + admin only).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local lab = RS:WaitForChild("MoveLab", 30)
if not lab then return end
local remote = RS:WaitForChild("VoxelAdventure"):WaitForChild("Command")

local PURPLE, DEEP, PINK, CREAM = Color3.fromHex("5b2a86"), Color3.fromHex("2c1442"), Color3.fromHex("ff8fd0"), Color3.fromHex("fff4e6")
local FONT = Font.fromName("FredokaOne")

local function invoke(cmd, args, rev)
	local ok, r = pcall(function() return remote:InvokeServer(cmd, args, rev) end)
	return ok and type(r) == "table" and r or nil
end
local function snap()
	for _ = 1, 10 do
		local r = invoke("Snapshot", {}, 0)
		if r and r.state and r.state.p then return r.state end
		task.wait(.3)
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "MoveLabPicker"; gui.ResetOnSpawn = false; gui.DisplayOrder = 50; gui.IgnoreGuiInset = true; gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = p end
local function stroke(p, col, t) local s = Instance.new("UIStroke"); s.Color = col; s.Thickness = t or 2; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = p end
local function label(parent, text, size)
	local l = Instance.new("TextLabel"); l.BackgroundTransparency = 1; l.Text = text; l.FontFace = FONT; l.TextColor3 = CREAM
	l.TextScaled = true; l.Size = size or UDim2.new(1, 0, 0, 22); l.Parent = parent
	return l
end
local function button(parent, text, col)
	local b = Instance.new("TextButton"); b.AutoButtonColor = true; b.Text = text; b.FontFace = FONT; b.TextColor3 = CREAM; b.TextScaled = true
	b.BackgroundColor3 = col or PURPLE; b.Size = UDim2.new(0, 104, 0, 30); b.Parent = parent
	corner(b, 9); stroke(b, PINK, 1.5)
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 6); pad.PaddingRight = UDim.new(0, 6); pad.PaddingTop = UDim.new(0, 4); pad.PaddingBottom = UDim.new(0, 4); pad.Parent = b
	return b
end

-- toggle button, sits just left of the FIGHT / BAG panel
local toggle = button(gui, "MOVE LAB", Color3.fromHex("c2479a"))
toggle.AnchorPoint = Vector2.new(1, 1); toggle.Position = UDim2.new(1, -505, 1, -62); toggle.Size = UDim2.new(0, 130, 0, 42)

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(1, 1); panel.Position = UDim2.new(1, -505, 1, -114); panel.Size = UDim2.new(0, 460, 0, 372)
panel.BackgroundColor3 = DEEP; panel.BackgroundTransparency = .08; panel.Visible = false; panel.Parent = gui
corner(panel, 16); stroke(panel, PINK, 2.5)
local pp = Instance.new("UIPadding"); pp.PaddingLeft = UDim.new(0, 12); pp.PaddingRight = UDim.new(0, 12); pp.PaddingTop = UDim.new(0, 10); pp.PaddingBottom = UDim.new(0, 10); pp.Parent = panel
local list = Instance.new("UIListLayout"); list.Padding = UDim.new(0, 6); list.SortOrder = Enum.SortOrder.LayoutOrder; list.Parent = panel

local title = label(panel, "MOVE LAB  (admin)", UDim2.new(1, 0, 0, 24)); title.LayoutOrder = 1; title.TextColor3 = PINK
local status = label(panel, "", UDim2.new(1, 0, 0, 18)); status.LayoutOrder = 2; status.TextColor3 = Color3.fromHex("d9c6ff")
local sp = label(panel, "1. Creature", UDim2.new(1, 0, 0, 20)); sp.LayoutOrder = 3; sp.TextXAlignment = Enum.TextXAlignment.Left
local speciesGrid = Instance.new("Frame"); speciesGrid.BackgroundTransparency = 1; speciesGrid.Size = UDim2.new(1, 0, 0, 104); speciesGrid.LayoutOrder = 4; speciesGrid.Parent = panel
local g1 = Instance.new("UIGridLayout"); g1.CellSize = UDim2.new(0, 104, 0, 30); g1.CellPadding = UDim2.new(0, 6, 0, 6); g1.SortOrder = Enum.SortOrder.Name; g1.Parent = speciesGrid
local mv = label(panel, "2. Move (press to use it now)", UDim2.new(1, 0, 0, 20)); mv.LayoutOrder = 5; mv.TextXAlignment = Enum.TextXAlignment.Left
local moveGrid = Instance.new("Frame"); moveGrid.BackgroundTransparency = 1; moveGrid.Size = UDim2.new(1, 0, 0, 144); moveGrid.LayoutOrder = 6; moveGrid.Parent = panel
local g2 = Instance.new("UIGridLayout"); g2.CellSize = UDim2.new(0, 104, 0, 30); g2.CellPadding = UDim2.new(0, 6, 0, 6); g2.SortOrder = Enum.SortOrder.Name; g2.Parent = moveGrid

local busy = false
local current = "Fox"
local speciesButtons = {}
local function say(t) status.Text = t end
local function refreshSpecies()
	for name, b in speciesButtons do b.BackgroundColor3 = (name == current) and Color3.fromHex("c2479a") or PURPLE end
end

local function useMove(move)
	if busy then return end
	busy = true; say("Using " .. move .. "...")
	local r = lab:InvokeServer({ action = "move", move = move })
	if not r or r.error then say("Error: " .. tostring(r and r.error)); busy = false; return end
	task.wait(.25)
	local st = snap()
	local b = st and st.p.battle
	if not b then say("No practice fight"); busy = false; return end
	local res = invoke("Move", { id = move, target = 2, battle = b.id, turn = b.turn }, st.p.rev)
	say(res and res.error and ("Error: " .. tostring(res.error)) or (current .. " used " .. move .. "!"))
	busy = false
end
local function pickSpecies(name)
	if busy then return end
	busy = true; say("Restarting the fight as " .. name .. "...")
	local r = lab:InvokeServer({ action = "species", species = name })
	if r and not r.error then current = name; refreshSpecies(); say("You are " .. name .. " now. Pick a move.")
	else say("Error: " .. tostring(r and r.error)) end
	busy = false
end

local built = false
local function build()
	if built then return end
	local data = lab:InvokeServer({ action = "list" })
	if not data or data.error then say("Error: " .. tostring(data and data.error)); return end
	built = true
	current = data.current or "Fox"
	for _, name in data.species do
		local b = button(speciesGrid, name); b.Name = name
		speciesButtons[name] = b
		b.Activated:Connect(function() pickSpecies(name) end)
	end
	for _, name in data.moves do
		local b = button(moveGrid, name, Color3.fromHex("3e2a8c")); b.Name = name
		b.Activated:Connect(function() useMove(name) end)
	end
	refreshSpecies()
	say("You are " .. current .. ". Pick a creature or a move.")
end

toggle.Activated:Connect(function()
	build()
	panel.Visible = not panel.Visible
	if panel.Visible then
		panel.Size = UDim2.new(0, 460, 0, 0)
		TweenService:Create(panel, TweenInfo.new(.18, Enum.EasingStyle.Back), { Size = UDim2.new(0, 460, 0, 372) }):Play()
	end
end)

local function update()
	gui.Enabled = player:GetAttribute("VW_admin") == true and player:GetAttribute("VW_practice") == true
	if not gui.Enabled then panel.Visible = false else task.spawn(build) end
end
player:GetAttributeChangedSignal("VW_admin"):Connect(update)
player:GetAttributeChangedSignal("VW_practice"):Connect(update)
update()
