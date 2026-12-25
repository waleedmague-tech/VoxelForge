-- Transport for VoxelAdventure.Command. UI supplies state and response handlers.
local CommandClient = {}
CommandClient.__index = CommandClient

function CommandClient.new(remote, getState)
	return setmetatable({remote = remote, getState = getState}, CommandClient)
end

function CommandClient:isBusy()
	return self.active ~= nil
end

function CommandClient:send(name, args, prepare)
	if self.active then
		if name == "Snapshot" then return true end
		if self.active ~= "Snapshot" or self.queued then return false end
		self.queued = function() self:send(name, args, prepare) end
		return true
	end
	local receive = prepare()
	self.active = name
	task.spawn(function()
		local current, revision, view
		local ok, reply = pcall(function()
			current = self.getState()
			revision = current and current.p.rev or 0
			view = name == "Snapshot" and current and current.profileView
			local payload = args or {}
			if view then
				payload = table.clone(payload)
				payload.profileView = view
			end
			return self.remote:InvokeServer(name, payload, revision)
		end)
		self.active = nil
		local queued = self.queued
		self.queued = nil
		if queued then task.defer(queued) end
		if not ok or type(reply) ~= "table" then
			receive(nil)
			return
		end
		local nextState = reply.state
		if nextState and nextState.profileUnchanged then
			local latest = self.getState()
			if latest ~= current or not view or nextState.profileView ~= view or nextState.profileRevision ~= revision then
				if latest then latest.profileView = nil end
				return
			end
			nextState.p = current.p
		end
		receive(reply)
	end)
	return true
end

return CommandClient
