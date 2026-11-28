# Requests

Ask another role for a change here: who, what, why.

| From | To | Request | Status |
| --- | --- | --- | --- |
| Level & Environment | Lead | Add Hollow Knight wall-slide & wall-jump, stopping inertia, ground/platform pogo, and player light to `core/player/` (`Player`) | Done |
| Combat | Lead | Share `State` / `StateMachine`, `Health` / `Hitbox` / `Hurtbox`, and Player implementations when ready so Eclipse and Ash Crawler can adopt the shared components. The integration contract has the player and boss signatures. Orb reflection detects the player's monitorable layer-4 attack area. | Pending |
| Combat | Lead | Confirm the arena FlowStep data and wire the Chronospike flag to the spear override in `combat/arena/arena.gd`. F6 uses the arena's exported defaults. | Pending |
| Combat | Level & Environment | Preserve routes to Eclipse's crown from both flanks and an island above the rooted body. The practice layout is in `combat/arena/arena.tscn`. | Pending |
| Combat | Art, UI, Audio & VFX | Provide Eclipse and Ash Crawler art direction and asset names in the asset guide. Preserve distinct jab/cast silhouettes and visible crown states. | Pending |
| Combat | Lead | The practice avatar now uses left mouse attack, buffered jump/attack input, a three-strike combo, and Echo charge from dodging an attack. Move the approved player behavior into core/player when integrating. Optional take_contact_damage(amount) preserves dash immunity without granting Echo from body contact. | Pending |
| Level | Lead | Register the requested order in GameFlow: the one-attempt Eclipse prologue, Room 1, Level 2, Level 3, Cataclysm. The prologue's `opening_trial_ended(won)` signal advances either outcome and adds the Room 1 blessing altar on a win. The sequence is available in `res://levels/play_full_game.gd`. | Pending |
| Lead | Combat & Boss | FYI, done on `feature/boss-animations`: Eclipse and the cinder orbs now use the painted boss art (idle, cast, armless body with sprite arms, floor claw, orb loops). Telegraphs, hitboxes, and AI are unchanged except Fault, which is now a tall column matching the floor claw (step out instead of jumping over; test and status text updated). Follow-up: every limb attack now starts at the painted shoulders, Crosslash is a single middle-band sweep, and Pincer is removed. See the combat README. | Done |
| Lead | Combat & Boss | FYI, also on `feature/boss-animations`: the arena is now editable nodes in `combat/arena/arena.tscn` (`Layout`: `FloorSection`, `ArenaLedge` with `modes`/`breakable`, `ChamberLift` with `floor_section`, `RitualBell`, `BossShrine`, spawn markers). Cataclysm collapse is driven by the `breakable` flags. The duplicate wall art is gone (the backdrop is the only wall art). Eclipse's left arm is the painted whip spike. Same jump routes; all combat tests pass. | Done |
