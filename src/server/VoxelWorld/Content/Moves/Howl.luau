-- Howl (2026-12-01): shared support move. A terrifying howl frightens the foe: its Accuracy drops 1 stage (it misses more).
return {
 DisplayName = "Howl",
 Element = "plain",
 Class = "self", -- no damage; the effect below targets the foe
 Power = 0,
 Accuracy = 100,
 Priority = 0,
 Uses = 15,
 BehaviorId = "direct",
 Tier = "support",
 Effects = { {kind = "stat", stat = "acc", stages = -1, target = "foe"}, {kind = "stat", stat = "atk", stages = 1, target = "self"} },
}
