-- Ordered weighted spawns, regional loot and trainer progression.
return {
 zones={Meadow={{"Fox",4,1,2},{"Stag",3,1,2},{"Brookfin",2,1,2},{"Kitelet",1,1,2}},Ridge={{"Cairnback",4,2,4},{"Kitelet",2,2,4},{"Brookfin",1,3,4}}},
 loot={Meadow={Reed=1},Ridge={Reed=2}},
 trainers={Scout={team={"Fox"},level=2,reward=24,badge="Trail",talk="Show me how you fight together."},Warden={team={"Cairnback","Brookfin"},level=3,reward=40,badge="Vault",needs="Trail",talk="Open the vault, then face its keeper."},Champion={team={"Groveheart","Sunflare","Craglord"},level=4,reward=75,badge="Champion",needs="Vault",talk="The last trial belongs to your whole team."}},
}
