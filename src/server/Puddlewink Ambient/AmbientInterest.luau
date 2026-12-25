-- Server-owned spatial lookup for cosmetic wildlife. Active ranges use true 3D
-- distance; the horizontal lookup cheaply discards unrelated regions first.
local Interest = {}
Interest.__index = Interest
local CELL = 96
local EXIT_MARGIN = 16

function Interest.new()
	return setmetatable({cells={}, active={}, spare={}, maxRange=0}, Interest)
end

function Interest:setRange(actor, near, outer)
	actor.near2 = near*near
	outer = math.max(near, outer or near*2)
	if actor.exit2 and actor.exit2 == self.maxRange^2 and outer+EXIT_MARGIN < self.maxRange then self.rangeDirty = true end
	actor.outer2, actor.exit2 = outer*outer, (outer+EXIT_MARGIN)^2
	self.maxRange = math.max(self.maxRange, outer+EXIT_MARGIN)
end

function Interest:move(actor, position)
	local key = Vector3.new(math.floor(position.X/CELL),0,math.floor(position.Z/CELL))
	actor.interestPosition = position
	if actor.interestKey == key then return end
	if actor.interestKey then
		local old = self.cells[actor.interestKey]
		old[actor] = nil
		if not next(old) then self.cells[actor.interestKey] = nil end
	end
	local cell = self.cells[key]
	if not cell then cell = {} self.cells[key] = cell end
	cell[actor], actor.interestKey = true, key
end

function Interest:remove(actor)
	local key = actor.interestKey
	if actor.exit2 == self.maxRange^2 then self.rangeDirty = true end
	if key then
		local cell = self.cells[key]
		cell[actor] = nil
		if not next(cell) then self.cells[key] = nil end
	end
	self.active[actor], self.spare[actor], actor.interestKey = nil, nil, nil
end

function Interest:visit(position, radius, visitor)
	local r2 = radius*radius
	for x=math.floor((position.X-radius)/CELL),math.floor((position.X+radius)/CELL) do
		for z=math.floor((position.Z-radius)/CELL),math.floor((position.Z+radius)/CELL) do
			local cell = self.cells[Vector3.new(x,0,z)]
			if cell then
				for actor in cell do
					local delta = actor.interestPosition-position
					local d2 = delta:Dot(delta)
					if d2 <= r2 and visitor(actor,d2) then return actor end
				end
			end
		end
	end
end

function Interest:refresh(positions, now, onSleep)
	if self.rangeDirty then
		local maximum = 0
		for _, cell in self.cells do
			for actor in cell do maximum = math.max(maximum, actor.exit2) end
		end
		self.maxRange, self.rangeDirty = math.sqrt(maximum), false
	end
	local previous, current = self.active, self.spare
	table.clear(current)
	local function include(actor, d2)
		local limit = previous[actor] ~= nil and actor.exit2 or actor.outer2
		if d2 <= limit then current[actor] = current[actor] == true or d2 <= actor.near2 end
	end
	for _,position in positions do self:visit(position,self.maxRange,include) end
	for actor in previous do
		if current[actor] == nil and onSleep then onSleep(actor) end
	end
	for actor in current do
		if previous[actor] == nil then
			actor.last, actor.next = now, now + (actor.wakeOffset or 0)
		end
	end
	self.active, self.spare = current, previous
	table.clear(previous)
end

return Interest
