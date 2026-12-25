-- Harden (2026-12-02): shared support move (stone). Raises the user's Defense 1 stage.
return {
 DisplayName = "Harden",
 Element = "stone",
 Class = "self",
 Power = 0,
 Accuracy = 100,
 Priority = 0,
 Uses = 15,
 BehaviorId = "direct",
 Tier = "support",
 Effects = { {kind = "stat", stat = "def", stages = 1, target = "self"} },
}
