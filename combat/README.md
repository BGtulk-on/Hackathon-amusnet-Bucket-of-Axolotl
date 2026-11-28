# Eclipse combat playtest

Open `combat/arena/arena.tscn` in Godot 4.7.2 and press F6. Move with the arrows or A/D, jump with Space, strike with the left mouse button, and dash with Shift. Press R after a win or loss to restart. Both difficulties play a four-second cinematic flashback on entry and retry. The fight and the Cataclysm collapse timer start after the reveal.

Choose **II · Cataclysm** in the top-right corner of the practice arena, or open `combat/arena/cataclysm.tscn` and press F6. Use **I · Eclipse** to switch back. Both modes use the 1920×1080 arena.

**II · Cataclysm** doubles Eclipse's health to 48. Tentacle strikes deal 6 HP, and damage openings and pauses are shorter. The arena marks and destroys six islands and four floor sections in a random order. Falling into an open pit is lethal. The narrow ledges on either flank give you a way back to the crown after the last collapse.

**I · Eclipse** is the original challenge fight. Eclipse has 24 HP and most major attacks deal 3 HP. The rooted body’s marked lower sides deal 1 HP on contact. The upper islands give you a route to the crown and flanks above the contact zone. The inner gap beside either upper island leaves room to drop or retreat.

In Rift Rain the casting tentacle summons three spectral tentacles that strike the marked columns in sequence. In Crosslash both tentacles whip across two height bands, starting with the one you occupy. When it starts low, jump early enough to land below the second sweep. To use the original practice tuning, disable **Challenge Mode** and set **Boss Health** to 12.

Its amber tentacle tracks briefly, then commits to a straight line before the thrust. Jump or dash out of the line. Use the recovery to reach the glowing weak point. The cyan tentacle launches a cinder orb. Face the orb and strike it to return it to Eclipse for 3 damage (4 with the spear override) and a stagger that opens the marked weak point. The orb can hit terrain on the way out, so the low right flank gives you a clear angle to try the return.

In Challenge Mode, Eclipse can open with several different attacks. It varies the attack choice and timing, and Rift Rain can change direction and reorder its follow-up columns. In standard practice, Eclipse opens with a jab and cast. On the ground, watch for a red fault line that tracks briefly and locks before the burrowing tentacle erupts. Clear the marked area or jump over it before it fires. At half health, a violet double arrow warns that a second thrust will re-aim after the first. A violet orb with a shrinking ring hangs in place before firing at your current position. You can strike it during the countdown or on approach.

A violet feint can turn into a real jab aimed at your new position. React when the real line locks. Pincer sends both tentacles along curved paths toward your position, then locks the paths before striking. Clear either side of the convergence point. Injuring a tentacle blocks Pincer for the next attack.

Enable **Practice Enemy** on the arena root to add an Ash Crawler on the right. It patrols, marks its lunge direction, and recovers after each lunge. It takes two practice sword hits to defeat. The enemy prefab is at `combat/enemy/ash_crawler.tscn`.

## The Echo duelist

Left click strikes toward the cursor's side. Three consecutive clicks form a sword sequence, with +1 damage on its final strike. Early clicks and jumps are buffered briefly, and a short grace period lets you jump just after leaving a ledge. Shift dashes through attacks, with one dash per jump and a short cooldown on the ground.

Dash through an enemy hit or reflect an orb at the start of a normal swing to charge Echo. A blue ring and HUD show the stored charge. Ordinary strikes save it. Taking damage clears it, and body contact cannot grant it.

Hold **S or Down** and click to spend Echo for +2 damage. In Eclipse and Cataclysm, a successful Echo strike ruptures a nearby weak point for one extra opening. Plan the second hit before the new ring runs out. Hold **W or Up** and press **Shift** to spend Echo on an upward dash, even if the normal dash is on cooldown. It can dodge an attack or save your route over a pit. This dash cannot refund its charge.

A clean hit to a flank weak point lengthens the next windup by 0.32 seconds. A hit to either tentacle's weak point strains that limb for Eclipse's next decision. The jab tentacle injury forces a magic attack. The magic tentacle injury forces a jab or fault. Crosslash is unavailable during that response because it needs both limbs. Watch the scar and the HUD to anticipate the response.

The character now has a trailing scarf, a visible blade, and a glowing Echo ring. These are combat-owned placeholder visuals for the practice avatar.

## Moving weak points

In Challenge Mode, a broken ring previews the next weak point during windup. Choose your route before the ring turns solid gold. Eclipse picks from seven spots based on your side and height, with no immediate repeats. Tentacle roots and tips are reachable from the floor with a jump or a slash, flanks from a higher jump or island, and the crown from the upper islands.

A point seals after one clean hit. An Echo rupture can open a different point for a follow-up. With the first practice sword strike, a tip hit deals 1 HP, a root or flank hit deals 2 HP, and a crown hit deals 3 HP. The outer ring shows the time left, and farther openings give you extra time to reach them. A reflected orb still deals direct damage and opens the marked point for a follow-up.

## Chamber interactions

Stand on either bronze-trimmed stone lift and press **R** when the prompt appears. The lift carries you between two stops. Cataclysm warns you before a lift falls with its floor section.

Reach the bridge above the crown and press **R** at the ritual bell. You can ring it once per fight to add 0.85 seconds to the next weak-point opening.

## Collision and visuals

Crosslash, Rift Rain, Fault, and Pincer use collision capsules along the same sampled curves as their tentacle drawings. A warning band shows the upcoming attack region. Damage requires touching the active tentacle. The sword uses a convex shape matching its visible fan, and the body contact zone follows the tapered lower silhouette.

Both difficulties use the imported painted terrain for the enclosed masonry chamber, its floor and ceiling, and the floating stone ledges. The ceiling and side walls are solid. The ledges still support jumping up through them. Eclipse, the practice character, the HUD, and the combat effects still use test graphics. Match the final visuals to the active hitboxes, weak-point locations, and walkable surfaces. Keep the windup, active hit, exposed weak point, and terrain-collapse warning visually distinct.

## Handoff

The arena uses combat-owned placeholder terrain, HUD, and a practice avatar. The `player_scene` export accepts a Player-contract scene. A player attack needs a monitorable Area2D on physics layer 4 for orb reflection. The arena owns `has_spear` and `boss_health` until the lead connects flow and choice data. The shared StateMachine and Health/Hitbox/Hurtbox components are pending.

## Headless verification

```powershell
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://combat/tests/combat_test.tscn
```
