# Eclipse combat playtest

Open `combat/arena/arena.tscn` in Godot 4.7.2 and press F6. Move with the arrows or A/D, jump with Space, strike with J, and dash with Shift. Press R after a win or loss to restart.

The arena defaults to the 1920×1080 challenge layout. Eclipse has 24 HP, most major attacks deal 3 HP, and punish windows are shorter. The rooted body’s marked lower sides deal 1 HP on contact. Approach the exposed crown from the upper islands to keep clear of those sides. The inner gap beside either upper island leaves room to drop or retreat.

In Rift Rain the casting tentacle summons three spectral tentacles that strike the marked columns in sequence. In Crosslash both tentacles whip across two height bands, starting with the one you occupy. When it starts low, jump early enough to land below the second sweep. To use the original practice tuning, disable **Challenge Mode** and set **Boss Health** to 12.

Its amber tentacle tracks briefly, then commits to a straight line before the thrust. Jump or dash out of the line. During the 1.2-second challenge recovery, strike the glowing crown from the upper islands. The cyan tentacle launches a cinder orb. Face the orb and strike it to return it to Eclipse for 3 damage (4 with the spear override) and a 1.45-second challenge stagger. The orb can hit terrain on the way out, so the low right flank gives you a clear angle to try the return.

After the opening jab and cast, Eclipse varies its attacks with your position and avoids repeating the same attack family. On the ground, watch for a red fault line that tracks briefly and locks before the burrowing tentacle erupts. Clear the marked area or jump over it before it fires. At half health, a violet double arrow warns that a second thrust will re-aim after the first. A violet orb with a shrinking ring hangs in place before firing at your current position. You can strike it during the countdown or on approach.

Enable **Practice Enemy** on the arena root to add an Ash Crawler on the right. It patrols, marks its lunge direction, and recovers after each lunge. It takes two practice sword hits to defeat. The enemy prefab is at `combat/enemy/ash_crawler.tscn`.

## Handoff

The arena uses combat-owned placeholder terrain, HUD, and a practice avatar. The `player_scene` export accepts a Player-contract scene. A player attack needs a monitorable Area2D on physics layer 4 for orb reflection. The arena owns `has_spear` and `boss_health` until the lead connects flow and choice data. The shared StateMachine and Health/Hitbox/Hurtbox components are pending.

## Headless verification

```powershell
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://combat/tests/combat_test.tscn
```
