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
| Level | Lead | Register `res://levels/level_2/level_2.tscn` as Level 2, followed by `res://combat/arena/arena.tscn` for the Eclipse fight. The upper stair gate calls `GameFlow.advance()` and retries through `GameFlow.retry_current()`. | Pending |
| Level | Lead | Register `res://levels/level_3/level_3.tscn` as Level 3 in GameFlow. The left gate advances the current step and the void kills Ori immediately. | Pending |
