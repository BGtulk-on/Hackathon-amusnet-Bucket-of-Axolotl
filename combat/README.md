# Eclipse combat playtest

Open `combat/arena/arena.tscn` in Godot 4.7.2 and press F6. The arena uses Ori from the main project. Move with the arrows or A/D, jump with Space, strike with E, use R for an aerial down slash, and dash with F. Press G to interact or restart after a win or loss. Both difficulties play a four-second cinematic flashback on entry and retry. The fight and the Cataclysm collapse timer start after the reveal.

Choose **II · Cataclysm** in the top-right corner of the practice arena, or open `combat/arena/cataclysm.tscn` and press F6. Use **I · Eclipse** to switch back. Both modes use the 1920×1080 arena.

**II · Cataclysm** doubles Eclipse's health to 48. Tentacle strikes deal 6 HP, and damage openings and pauses are shorter. The arena marks and destroys six islands and four floor sections in a random order. Falling into an open pit is lethal. The narrow ledges on either flank give you a way back to the crown after the last collapse.

**I · Eclipse** is the original challenge fight. Eclipse has 24 HP and most major attacks deal 3 HP. The rooted body’s marked lower sides deal 1 HP on contact. The upper islands give you a route to the crown and flanks above the contact zone. The inner gap beside either upper island leaves room to drop or retreat.

In Rift Rain the casting tentacle summons three spectral tentacles that strike the marked columns in sequence. In Crosslash both arms whip out from the shoulders through the middle height band. Stay on the floor to pass under the sweep, and don't jump into it. To use the original practice tuning, disable **Challenge Mode** and set **Boss Health** to 12.

Its amber tentacle tracks briefly, then commits to a straight line before the thrust. Jump or dash out of the line. Use the recovery to reach the glowing weak point. The cyan tentacle launches a cinder orb. Face the orb and strike it to return it to Eclipse for 3 damage (4 with the spear override) and a stagger that opens the marked weak point. The orb can hit terrain on the way out, so the low right flank gives you a clear angle to try the return.

In Challenge Mode, Eclipse can open with several different attacks. It varies the attack choice and timing, and Rift Rain can change direction and reorder its follow-up columns. In standard practice, Eclipse opens with a jab and cast. On the ground, watch for a red fault line that tracks briefly and locks before a tall claw erupts from the floor. The ground starts to glow when the line locks. Step or dash out of the marked column before it fires, because the claw is too tall to jump over. At half health, a violet double arrow warns that a second thrust will re-aim after the first. A violet orb with a shrinking ring hangs in place before firing at your current position. You can strike it during the countdown or on approach.

A violet feint can turn into a real jab aimed at your new position. React when the real line locks.

Enable **Practice Enemy** on the arena root to add an Ash Crawler on the right. It patrols, marks its lunge direction, and recovers after each lunge. It takes two practice sword hits to defeat. The enemy prefab is at `combat/enemy/ash_crawler.tscn`.

## The Echo duelist

Ori brings the painted animations and wind slashes from the main project, including the aerial down slash and pogo. In this arena, Ori can dash through attacks to charge Echo. Setting the arena's Player Scene to empty loads the test avatar with click aiming and its three-strike combo.

Dash through an enemy hit or reflect an orb at the start of a normal swing to charge Echo. A blue ring and HUD show the stored charge. Ordinary strikes save it. Taking damage clears it, and body contact cannot grant it.

Hold **S or Down** and press **E** (or use the down slash) to spend Echo for +2 damage. In Eclipse and Cataclysm, a successful Echo strike ruptures a nearby weak point for one extra opening. Plan the second hit before the new ring runs out. Hold **W or Up** and press **F** to spend Echo on an upward dash, even if the normal dash is on cooldown. It can dodge an attack or save your route over a pit. This dash cannot refund its charge.

A clean hit to a flank weak point lengthens the next windup by 0.32 seconds. A hit to either tentacle's weak point strains that limb for Eclipse's next decision. The jab tentacle injury forces a magic attack. The magic tentacle injury forces a jab or fault. Crosslash is unavailable during that response because it needs both limbs. Watch the scar and the HUD to anticipate the response.

The character now has a trailing scarf, a visible blade, and a glowing Echo ring. These are combat-owned placeholder visuals for the practice avatar.

## Moving weak points

In Challenge Mode, a broken ring previews the next weak point during windup. Choose your route before the ring turns solid gold. Eclipse picks from seven spots based on your side and height, with no immediate repeats. Tentacle roots and tips are reachable from the floor with a jump or a slash, flanks from a higher jump or island, and the crown from the upper islands.

A point seals after one clean hit. An Echo rupture can open a different point for a follow-up. With the first practice sword strike, a tip hit deals 1 HP, a root or flank hit deals 2 HP, and a crown hit deals 3 HP. The outer ring shows the time left, and farther openings give you extra time to reach them. A reflected orb still deals direct damage and opens the marked point for a follow-up.

## Chamber interactions

Stand on either bronze-trimmed stone lift and press **G** when the prompt appears. The lift carries you between two stops. Cataclysm warns you before a lift falls with its floor section.

Reach the bridge above the crown and press **G** at the ritual bell. You can ring it once per fight to add 0.85 seconds to the next weak-point opening.

## Collision and visuals

Crosslash and Rift Rain use collision capsules along the same sampled curves as their tentacle drawings. Fault uses a rectangle that matches the painted floor claw's shaft (`FAULT_HALF_WIDTH`, `FAULT_HEIGHT`). A warning band shows the upcoming attack region. Damage requires touching the active tentacle. The sword uses a convex shape matching its visible fan, and the body contact zone follows the tapered lower silhouette.

The HUD and the combat effects still use test graphics. Match the final visuals to the active hitboxes, weak-point locations, and walkable surfaces.

## Editing the arena

Open `combat/arena/arena.tscn`. Everything under `Layout` is a node you can move or resize in the editor. `cataclysm.tscn` and `eclipse_prologue.tscn` inherit the same layout. The layout is authored in 1280×720. Eclipse and Cataclysm play it at 1.5× scale on a 1920×1080 canvas.

- **Backdrop:** the painted cave. It is the only wall art. The side walls and the ceiling in `Walls` are invisible colliders at the frame edges.
- **Floor:** seven `FloorSection` nodes. The position is the top-left corner, and `size` sets the span. Cataclysm can collapse the sections marked `breakable`.
- **Ledges:** one-way `ArenaLedge` nodes, also placed by their top-left corner and `size`.
  - `modes` picks the modes a ledge appears in: Standard practice, Eclipse, or Cataclysm.
  - `breakable` lets Cataclysm collapse the ledge.
  - `mushroom` adds a glowing mushroom.
  - `revealed_by` hides a narrow survivor ledge until the ledge above it breaks.
- **LiftLeft and LiftRight:** `ChamberLift` nodes placed at their lower stop. `floor_section` links a lift to the section it falls with.
- **Other nodes:** `RitualBell` is placed where the player rings it. `SconceLeft` and `SconceRight` are wall lights. `BossShrine` draws the vault behind Eclipse and can be deleted. `PlayerSpawn` and `BossAnchor` set the starting positions.

Ledges, floor, lifts, the bell and the shrine draw themselves in the editor. Keep the jump routes in mind when moving ledges. The combat test checks the island route, the crown bridge, the lifts, and the Cataclysm remnants.

Eclipse and its orbs use the painted art from `assets/characters/boss/`, scaled to fit the existing hitboxes:

- **Idle and casting:** the idle phases play `boss_body_no_left_arm`, the idle body with only the raised right arm. The blue cast animation plays for normal orbs, and the purple one plays for delayed orbs and Rift Rain. Those paintings still include the old left arm, so the whip hides while they play.
- **Whip arm:** the left arm is the painted spike from `whip_arm/`, laid along the `WhipArm` `Line2D` in stretch mode. It grows out of the shoulder stub (`LEFT_SHOULDER`) and bends along the same curves the hits use: rest, the cocked wind-up, the 618 px jab (the spike grows with the hitbox), the Fault dive, the sweep, and the weak-point poses.
- **Right arm:** when the right arm acts too, during Crosslash and on the right weak points, Eclipse switches to the fully armless body. The right arm is then drawn as a `Line2D` textured with `arm_shaft.png`, with the claw tip, from `RIGHT_SHOULDER`.
- **Orb throw:** at the end of a cast, the painted ball is thrown from the hand to the orb's launch point (`CastBall`), so orb gameplay is unchanged.
- **Fault:** the floor claw (`FloorArm`) glows during the lock, rises while the column hits, and retracts in the recovery.
- **Frames and tuning:** the frames are in `combat/boss/eclipse_frames.tres`, `combat/boss/floor_arm_frames.tres`, and `combat/attacks/cinder_orb_frames.tres`. The sprite fits (scale and offset) are set on the scene nodes and in the constants at the top of `eclipse.gd` and `cinder_orb.gd`. The procedural telegraphs draw on top of the art. Keep the windup, active hit, exposed weak point, and terrain-collapse warning visually distinct.

## Handoff

The arena uses the core Ori scene with a combat adapter. The adapter tunes the room's jump distances, preserves Echo, and lets orbs detect Ori's active hitboxes. Eclipse and Ash Crawler use the shared Hurtbox interface. The arena owns `has_spear` and `boss_health` until flow and choice data are connected.

## Headless verification

```powershell
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://combat/tests/combat_test.tscn
```
