-- Hasten (2026-12-02): shared support move (air). Raises the user's Speed 1 stage.
return {
 DisplayName = "Hasten",
 Element = "air",
 Class = "self",
 Power = 0,
 Accuracy = 100,
 Priority = 0,
 Uses = 15,
 BehaviorId = "direct",
 Tier = "support",
 Effects = { {kind = "stat", stat = "speed", stages = 1, target = "self"} },
}
