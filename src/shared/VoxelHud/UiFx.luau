-- UiFx: shared sounds, particles and shine sweeps for the Voxel World menus (frontend only).
--
--   local Fx = require(game.ReplicatedStorage.VoxelHud.UiFx)
--   Fx.Play("Hover" | "Click" | "Open" | "Close")
--   local stop = Fx.Particles(frame, "Cooking")     -- themed particles inside `frame` (clipped); call stop() to end
--   Fx.Sweep(gradient, 0.7)                         -- slide a shine UIGradient across once
--   Fx.Reduced()                                     -- true when the player asked for reduced motion
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Fx = {}

local SOUNDS = {
	Hover = { id = "rbxassetid://0", volume = 0.25 },
	Click = { id = "rbxassetid://0", volume = 0.45 },
	Open = { id = "rbxassetid://0", volume = 0.35 },
	Close = { id = "rbxassetid://0", volume = 0.22, speed = 1.25 },
	Chime = { id = "rbxassetid://0", volume = 0.3 },
}
local folder
local lastHover = 0
function Fx.Play(name)
	local def = SOUNDS[name]
	if not def then return end
	if name == "Hover" then
		if os.clock() - lastHover < 0.06 then return end -- no machine-gun ticks when sweeping across buttons
		lastHover = os.clock()
	end
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "UiFxSounds"
		folder.Parent = SoundService
	end
	local s = folder:FindFirstChild(name)
	if not s then
		s = Instance.new("Sound")
		s.Name = name
		s.SoundId = def.id
		s.Volume = def.volume
		s.PlaybackSpeed = def.speed or 1
		s.Parent = folder
	end
	SoundService:PlayLocalSound(s)
end
function Fx.SoundIds()
	local ids = {}
	for _, d in SOUNDS do table.insert(ids, d.id) end
	return ids
end

function Fx.Reduced()
	local r = false
	pcall(function() r = GuiService.ReducedMotionEnabled end)
	return r
end

function Fx.Sweep(g, t)
	if not g or Fx.Reduced() then return end
	g.Offset = Vector2.new(-1, 0)
	TweenService:Create(g, TweenInfo.new(t or 0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(1, 0) }):Play()
end

-- particle art already used by the HUD and loading screen
local SPARKLE = "rbxassetid://0"
local PETAL = "rbxassetid://0"
local GLOW = "rbxassetid://0"

-- motion: "rise" (drifts up), "fall" (drifts down, sways), "twinkle" (appears in place and fades)
Fx.Themes = {
	Cooking = { { img = SPARKLE, color = Color3.fromRGB(255, 190, 110), motion = "rise", rate = 5, size = { 10, 20 } },
		{ img = PETAL, color = Color3.fromRGB(255, 190, 215), motion = "fall", rate = 2, size = { 16, 26 } } },
	Farming = { { img = PETAL, color = Color3.fromRGB(170, 230, 120), motion = "fall", rate = 3, size = { 16, 26 } },
		{ img = SPARKLE, color = Color3.fromRGB(255, 245, 170), motion = "twinkle", rate = 3, size = { 12, 22 } } },
	Mining = { { img = SPARKLE, color = Color3.fromRGB(150, 220, 255), motion = "twinkle", rate = 6, size = { 14, 28 } },
		{ img = GLOW, color = Color3.fromRGB(120, 170, 255), motion = "rise", rate = 2, size = { 8, 14 } } },
	Lumbering = { { img = PETAL, color = Color3.fromRGB(150, 210, 100), motion = "fall", rate = 3, size = { 16, 26 } },
		{ img = PETAL, color = Color3.fromRGB(255, 185, 210), motion = "fall", rate = 1.5, size = { 14, 22 } } },
	Fishing = { { img = GLOW, color = Color3.fromRGB(170, 235, 255), motion = "rise", rate = 5, size = { 8, 16 } },
		{ img = SPARKLE, color = Color3.fromRGB(200, 245, 255), motion = "twinkle", rate = 3, size = { 12, 22 } } },
	Building = { { img = SPARKLE, color = Color3.fromRGB(255, 220, 140), motion = "twinkle", rate = 4, size = { 12, 24 } },
		{ img = PETAL, color = Color3.fromRGB(255, 190, 215), motion = "fall", rate = 1.5, size = { 14, 22 } } },
	Breeding = { { img = PETAL, color = Color3.fromRGB(255, 175, 210), motion = "fall", rate = 3, size = { 16, 26 } },
		{ img = GLOW, color = Color3.fromRGB(255, 150, 200), motion = "rise", rate = 2, size = { 10, 18 } } },
	Special = { { img = SPARKLE, color = Color3.fromRGB(255, 225, 120), motion = "twinkle", rate = 5, size = { 14, 28 } },
		{ img = SPARKLE, color = Color3.fromRGB(200, 170, 255), motion = "rise", rate = 2, size = { 10, 18 } } },
	Magic = { { img = SPARKLE, color = Color3.fromRGB(255, 235, 200), motion = "twinkle", rate = 3, size = { 12, 22 } } },
}

-- Themed particles inside `frame` (its ClipsDescendants should be on). Returns a stop function.
function Fx.Particles(frame, theme)
	local layers = type(theme) == "table" and theme or Fx.Themes[theme] or Fx.Themes.Magic
	local live = {}
	local acc = {}
	local stopped = false
	local function spawn(l)
		local sz = frame.AbsoluteSize
		if sz.X < 2 then return end
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Image = l.img
		img.ImageColor3 = l.color
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.ZIndex = frame.ZIndex + 1
		local s = math.random(l.size[1], l.size[2])
		img.Size = UDim2.fromOffset(s, s)
		local p = { gui = img, l = l, t = 0, base = s, life = l.motion == "twinkle" and math.random(10, 18) / 10 or math.random(30, 55) / 10,
			x = math.random(), y = l.motion == "rise" and 1.05 or (l.motion == "fall" and -0.05 or math.random()),
			spin = math.random(-60, 60), phase = math.random() * 6.28, speed = math.random(6, 12) / 100 }
		if l.motion == "twinkle" then p.y = 0.08 + math.random() * 0.84 end
		img.Position = UDim2.fromScale(p.x, p.y)
		img.ImageTransparency = 1
		img.Parent = frame
		table.insert(live, p)
	end
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not frame.Parent then return end
		if Fx.Reduced() then return end
		dt = math.min(dt, 1 / 20)
		for i, l in layers do
			acc[i] = (acc[i] or 0) + dt * l.rate
			while acc[i] >= 1 do acc[i] -= 1; spawn(l) end
		end
		for i = #live, 1, -1 do
			local p = live[i]
			p.t += dt
			local k = p.t / p.life
			if k >= 1 then
				p.gui:Destroy(); table.remove(live, i)
			else
				local m = p.l.motion
				if m == "rise" then p.y -= p.speed * dt; p.x += math.sin(p.t * 1.6 + p.phase) * 0.0006
				elseif m == "fall" then p.y += p.speed * dt; p.x += math.sin(p.t * 1.3 + p.phase) * 0.0012 end
				p.gui.Position = UDim2.fromScale(p.x, p.y)
				p.gui.Rotation += p.spin * dt
				-- fade in, hold, fade out
				local a = math.min(k / 0.2, 1, (1 - k) / 0.3)
				p.gui.ImageTransparency = 1 - a * (m == "twinkle" and 0.9 or 0.75)
				if m == "twinkle" then
					local sc = p.base * (0.4 + 0.6 * math.sin(k * math.pi))
					p.gui.Size = UDim2.fromOffset(sc, sc)
				end
			end
		end
	end)
	local destroyed
	local function stop()
		if stopped then return end
		stopped = true
		if destroyed then destroyed:Disconnect() end
		if conn then conn:Disconnect() end
		for _, p in live do p.gui:Destroy() end
		table.clear(live)
	end
	destroyed = frame.Destroying:Connect(stop)
	return stop
end

return Fx
