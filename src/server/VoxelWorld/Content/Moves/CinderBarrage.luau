return {
 DisplayName = "Cinder Barrage",
 Element = "ember",
 Class = "special",
 Power = 22,
 Accuracy = 90,
 Priority = 0,
 Uses = 8,
 BehaviorId = "direct",
 Tier = 3, -- ember tier 3: five fireballs and a big finisher; 30% burn (MoveBudget: 22 - 2 + 3.6 = 23.6 of 26)
 Effects = { {kind = "status", status = "burn", chance = 30} },
}
