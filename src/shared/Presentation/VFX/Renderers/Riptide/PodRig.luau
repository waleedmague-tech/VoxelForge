--!nonstrict
-- PodRig: drives an imported Blender voxel rig (MeshParts + Motor6D data) by hand, fully anchored, with per-frame scale.
-- Template parts must be anchored, in a Model with a RootPart. Motor6Ds are read once and destroyed.
local Pod = {}
Pod.__index = Pod
local function sc(cf, k) return CFrame.new(cf.Position * k) * (cf - cf.Position) end

function Pod.new(template, parent, base, glow)
	local m = template:Clone()
	local root = m:FindFirstChild("RootPart"); root.Transparency = 1
	local self = setmetatable({model = m, root = root, base = base, f = 1, lastK = -1, nodes = {}, order = {}, T = {}, jo = {}, world = {}, folder = parent, shown = false, alpha = 0, rest = {}}, Pod)
	local size = {}
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") then
			self.rest[d.Name] = root.CFrame:ToObjectSpace(d.CFrame); size[d.Name] = d.Size
			d.Color = Color3.new(1, 1, 1); d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false; d.CastShadow = false
		end
	end
	local motors = {}
	for _, d in m:GetDescendants() do if d:IsA("Motor6D") then motors[#motors + 1] = d end end
	local n = 0
	for _, mo in motors do
		local part = mo.Part1
		local node = {name = part.Name, part = part, size = size[part.Name], C0 = mo.C0, C1 = mo.C1, parent = mo.Part0.Name}
		local bone = part.Name:match("^(.*)_glow%d+$")
		if bone and m:FindFirstChild(bone) then node.parent = bone; node.rigid = self.rest[bone]:ToObjectSpace(self.rest[part.Name]); part.Color = glow or Color3.fromHex('a8f4ff'); part.Material = Enum.Material.Neon end
		self.nodes[node.name] = node; n += 1
		mo:Destroy()
	end
	local placed, list, guard = {RootPart = true}, {}, 0
	while #list < n and guard < 200 do
		guard += 1
		for name, node in self.nodes do
			if not placed[name] and placed[node.parent] then placed[name] = true; list[#list + 1] = node end
		end
	end
	self.order = list
	m.Parent = nil
	return self
end

function Pod:restJoint(name) local nd = self.nodes[name]; return (self.rest[name] * nd.C1).Position end   -- unscaled, in root space
function Pod:restPos(name) return self.rest[name].Position end
function Pod:setT(name, cf) self.T[name] = cf end
function Pod:setJoint(name, cf) self.jo[name] = cf end
function Pod:tint(c) for _, nd in self.order do if not nd.rigid then nd.part.Color = c end end end
function Pod:show() if not self.shown then self.shown = true; self.model.Parent = self.folder end end
function Pod:hide() if self.shown then self.shown = false; self.model.Parent = nil end end
function Pod:fade(a)
	if math.abs(a - self.alpha) < .004 then return end
	self.alpha = a
	for _, nd in self.order do nd.part.Transparency = a end
end
function Pod:update(rootCF)
	local K = self.base * self.f
	local w = self.world
	w.RootPart = rootCF
	local resize = math.abs(K - self.lastK) > 1e-4
	self.lastK = K
	for _, nd in self.order do
		local cf
		if nd.rigid then cf = w[nd.parent] * sc(nd.rigid, K)
		else
			local jo = self.jo[nd.name]
			if jo then cf = jo * sc(nd.C1, K):Inverse()
			else cf = w[nd.parent] * sc(nd.C0, K) * (self.T[nd.name] or CFrame.identity) * sc(nd.C1, K):Inverse() end
		end
		w[nd.name] = cf
		nd.part.CFrame = cf
		if resize then nd.part.Size = nd.size * K end
	end
end
return Pod
