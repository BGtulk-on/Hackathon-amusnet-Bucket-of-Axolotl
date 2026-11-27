# Eclipse combat playtest

Open `combat/arena/arena.tscn` in Godot 4.7.2 and press F6. Move with the arrows or A/D, jump with Space, strike with J, and dash with Shift. Press R after a win or loss to restart.

Eclipse has 12 HP by default. Its amber tentacle tracks briefly, then commits to a straight line before the thrust. Jump or dash out of the line. During the 1.95-second recovery, strike the glowing crown from the upper islands. The cyan tentacle launches a cinder orb. Face the orb and strike it to return it to Eclipse for 3 damage (4 with the spear override) and a 2.25-second stagger. The orb can hit terrain on the way out, so the low right flank gives you a clear angle to try the return.

After the opening jab and cast, Eclipse varies its attacks with your position and avoids repeating the same attack family. On the ground, watch for a red fault line that tracks briefly, locks, and erupts. Clear the marked area or jump over it before it fires. At half health, a violet double arrow warns that a second thrust will re-aim after the first. A violet orb with a shrinking ring hangs in place before firing at your current position. You can strike it during the countdown or on approach.

Enable **Practice Enemy** on the arena root to add an Ash Crawler on the right. It patrols, marks its lunge direction, and recovers after each lunge. It takes two practice sword hits to defeat. The enemy prefab is at `combat/enemy/ash_crawler.tscn`.

## Handoff

The arena uses combat-owned placeholder terrain, HUD, and a practice avatar. The `player_scene` export accepts a Player-contract scene. A player attack needs a monitorable Area2D on physics layer 4 for orb reflection. The arena owns `has_spear` and `boss_health` until the lead connects flow and choice data. The shared StateMachine and Health/Hitbox/Hurtbox components are pending.

## Headless verification

```powershell
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://combat/tests/combat_test.tscn
```
