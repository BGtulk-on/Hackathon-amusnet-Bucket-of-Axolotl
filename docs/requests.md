# Requests

Ask another role for a change here: who, what, why.

| From | To | Request | Status |
| --- | --- | --- | --- |
| Combat | Lead | Share `State` / `StateMachine`, `Health` / `Hitbox` / `Hurtbox`, and Player implementations when ready so Eclipse and Ash Crawler can adopt the shared components. The integration contract has the player and boss signatures. Orb reflection detects the player's monitorable layer-4 attack area. | Pending |
| Combat | Lead | Confirm the arena FlowStep data and wire the Chronospike flag to the spear override in `combat/arena/arena.gd`. F6 uses the arena's exported defaults. | Pending |
| Combat | Level & Environment | Preserve routes to Eclipse's crown from both flanks and an island above the rooted body. The practice layout is in `combat/arena/arena.tscn`. | Pending |
| Combat | Art, UI, Audio & VFX | Provide Eclipse and Ash Crawler art direction and asset names in the asset guide. Preserve distinct jab/cast silhouettes and visible crown states. | Pending |
| Combat | Lead | The practice avatar now uses left mouse attack, buffered jump/attack input, a three-strike combo, and Echo charge from dodging an attack. Move the approved player behavior into core/player when integrating. Optional take_contact_damage(amount) preserves dash immunity without granting Echo from body contact. | Pending |
| Level | Lead | Register `res://levels/first_level/first_level.tscn` as the first playable step, followed immediately by `res://combat/arena/arena.tscn` as the Eclipse fight. Set a cut to black on entry to the arena so its existing cinematic can open the fight. The stair gate calls `GameFlow.advance()` and retries through `GameFlow.retry_current()`. The arena starts with its own full-health Ori. | Pending |
