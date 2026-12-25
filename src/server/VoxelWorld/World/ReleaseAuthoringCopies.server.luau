-- ServerStorage still instantiates its contents on each server. Keep editable
-- source in the place, then release explicitly marked authoring folders in Play.
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
if not RunService:IsRunning() or (RunService:IsStudio() and script:GetAttribute("KeepForStudioQA")) then return end

local stack = {}
for _, folder in ServerStorage:GetChildren() do
	if folder:IsA("Folder") and folder:GetAttribute("EditorOnlyWorldSource") == true then
		table.insert(stack, {node=folder})
	end
end
local removed = 0
while #stack > 0 do
	RunService.Heartbeat:Wait()
	local deadline = os.clock() + .001
	repeat
		local top = stack[#stack]
		if not top.children then
			top.children = top.node:GetChildren()
			top.index = #top.children
		end
		local child = top.children[top.index]
		if child then
			top.children[top.index] = nil
			top.index -= 1
			table.insert(stack, {node=child})
		else
			top.node:Destroy()
			stack[#stack] = nil
			removed += 1
		end
	until #stack == 0 or os.clock() >= deadline
end
script:SetAttribute("ReleasedInstances", removed)
