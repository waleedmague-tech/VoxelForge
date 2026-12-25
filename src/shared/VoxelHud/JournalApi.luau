--!strict
-- JournalApi: FRONTEND-ONLY interface for the Journal (opened from Field Activities). No remotes here.
-- Categories and entries are plain data, so new ones need no UI change.
--
--   local Journal = require(game.ReplicatedStorage.VoxelHud.JournalApi)
--   Journal.SetCategories({ { id = "entries", name = "Entries", icon = "entries" }, ... })
--        -- icon: "entries" | "regions" | "voxels" | "places" | "characters" | "lore" | any rbxassetid
--   Journal.SetEntries("entries", {
--        { id = "world", title = "The World of Voxel World", text = "A vibrant land ...", image = "rbxassetid://...",
--          discovered = true },                      -- discovered = false shows the entry as "???"
--   })
--   Journal.AddEntry("voxels", entry)                -- appends (or replaces the entry with the same id)
--   Journal.Open("entries")                          -- category optional; Field Activities' Journal tab does this
--   Journal.OnCategory:Connect(function(categoryId) end)
--   Journal.OnEntry:Connect(function(categoryId, entryId) end)   -- an entry was shown
--   Journal.OnClose:Connect(function() end)

local Journal = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Journal.OnCategory = signal()
Journal.OnEntry = signal()
Journal.OnClose = signal()
Journal.Changed = signal()

Journal.State = { open = false, categories = {} :: { any }, entries = {} :: { [string]: { any } }, category = nil :: string?, page = 1 }
local S = Journal.State
local function set(k: string, v: any) (S :: any)[k] = v; Journal.Changed:Fire(k) end

function Journal.SetCategories(list: { any })
	set("categories", list)
	if not S.category and list[1] then S.category = list[1].id end
end
function Journal.SetEntries(categoryId: string, list: { any }) S.entries[categoryId] = list; Journal.Changed:Fire("entries") end
function Journal.AddEntry(categoryId: string, entry: any)
	local l = S.entries[categoryId] or {}
	for i, e in l do if e.id == entry.id then l[i] = entry; S.entries[categoryId] = l; Journal.Changed:Fire("entries") return end end
	table.insert(l, entry)
	S.entries[categoryId] = l
	Journal.Changed:Fire("entries")
end
function Journal.Select(categoryId: string) S.page = 1; set("category", categoryId) end
function Journal.Open(categoryId: string?)
	if categoryId then S.category = categoryId; S.page = 1 end
	set("open", true)
end
function Journal.Close() set("open", false) end

return Journal
