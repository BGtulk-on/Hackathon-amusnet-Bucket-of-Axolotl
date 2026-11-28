# Eclipse combat playtest

Open `combat/arena/arena.tscn` in Godot 4.7.2 and press F6. The arena uses Ori from the main project. Move with the arrows or A/D and jump with Space. Strike with Z or E, down-slash in the air with C or R, and dash with X or F. Press G to interact, or to restart after a win or loss. Both difficulties play a four-second cinematic flashback on entry and on retry. The fight and the Cataclysm collapse timer start after the reveal.

Choose **II · Cataclysm** in the top-right corner of the arena, or open `combat/arena/cataclysm.tscn` and press F6. Use **I · Eclipse** to switch back. Both modes use a 1920×1080 canvas.

**I · Eclipse** is the challenge fight. Eclipse has 24 HP, and most major attacks deal 3 HP. The rooted body's lower sides deal 1 HP on contact.

**II · Cataclysm** doubles Eclipse's health to 48. Strikes deal 6 HP, and openings and pauses are shorter. The arena collapses any ledges and floor sections marked `breakable`, in random order. Falling into an open pit is lethal.

To use the original practice tuning, disable **Challenge Mode** and set **Boss Health** to 12.

## Reading Eclipse

Eclipse shows no warning markers or hint text. The painted animation is the only cue:

- **Jab:** the whip cocks up beside the head, tracks you briefly, then commits to a straight line and thrusts.
- **Feint:** the same wind-up, which can turn into a real jab aimed at your new position.
- **Fault:** a floor claw bursts up under your position. It is too tall to jump over, so keep moving.
- **Rift Rain:** the purple cast summons three spectral tentacles that strike columns in sequence.
- **Crosslash:** both arms whip out from the shoulders through the middle height band. Stay on the floor to pass under it.
- **Orbs:** a ball forms in the raised hand and is thrown. The blue orb homes briefly, then flies straight. The purple orb homes until you strike it back, hit it, or it breaks on terrain, and it turns harder the longer it chases. Striking either orb back deals 3 damage (4 with the spear override) and staggers Eclipse.
- **Tile Steal:** a bleeding hand rises out of the floor where you stand, grips, and tears that stretch of floor out, all the way down (`tile_steal` art). The gap stays for the rest of the fight, and entering it kills instantly. It never takes the side walls or the ground under Eclipse, and Eclipse only uses it on a grounded player clear of its own ground. The arena re-tiles the gap's edges with `TerrainTiles` (the terrain pack's neighbour masks).

In Challenge Mode, Eclipse varies its attack choice and timing. In standard practice it opens with a jab and a cast. At half health it adds a double thrust and the delayed orb.

## Hitting Eclipse

After each attack (the recovery) and after a returned orb (the stagger), Eclipse is open for one hit:

- **Where:** its whole body counts: trunk, head, whip arm and right arm.
- **How much:** every hit deals the same damage (`hit_damage` on Eclipse, default 2), whatever strikes it.
- **How often:** the first hit closes the opening. Hits outside an opening do nothing.

The hurtbox is a polygon covering the trunk and head (`Hurtbox/Body`), plus capsules laid along both arms' drawn curves each frame.

## Echo

Ori can charge Echo by dashing through an enemy hit, or by reflecting an orb at the start of a swing. Ordinary strikes keep the charge. Taking damage clears it, and body contact cannot grant it.

Hold **W or Up** and dash to spend Echo on an upward dash, even when the normal dash is on cooldown. Echo no longer adds damage, because all hits are equal for now.

Enable **Practice Enemy** on the arena root to add an Ash Crawler on the right. It patrols, marks its lunge direction, and recovers after each lunge. Two practice sword hits defeat it. The enemy prefab is at `combat/enemy/ash_crawler.tscn`.

## Editing the arena

Open `combat/arena/arena.tscn`. `cataclysm.tscn` and `eclipse_prologue.tscn` inherit it. Everything sits under `Layout`, which is authored at 1920×1080 (`layout_size` on the arena). Eclipse and Cataclysm play it 1:1 on the 1920×1080 canvas, and standard practice scales it to 1280×720.

- **Backdrop:** the painted cave, stretched to the full 1920×1080 frame. It gets the tinted cave shader at runtime.
- **TerrainLayer:** the solid stone (ceiling, side walls, a three-row floor with its top at y 930), using the 47-tile terrain atlas.
  - The grid is 60 px (256 px art at 0.234375 scale), shifted up 30 px so 32×18 cells cover the screen exactly.
  - Pick tiles by their solid neighbours (see `assets/Flash_a_Back_Terrain_Expansion/asset_manifest.json`).
- **PlatformLayer:** the floating jumps. They use the same blocks with one-way collision, so Ori jumps up through them and lands on top.
  - Each step is 180 px or less up, and 180 px or less across. That keeps them inside Ori's arena jump (about 244 px high, about 400 px far).
  - The low flank platforms sit inside Crosslash's sweep band.
- **SpawnPoint:** the player's start. **Eclipse:** the boss's placement and scale. At runtime it is replaced by the boss this arena configures.
- **PreviewCamera:** a fixed camera framing the 1920×1080 arena.
- **Optional nodes:** `arena.gd` also supports `Ledges` (`ArenaLedge`), `Floor` (`FloorSection`) and `ChamberLift` nodes. Cataclysm only collapses ledges and floor sections marked `breakable`, so it collapses nothing on a tile-only layout.

## Visuals

Eclipse and its orbs use the painted art from `assets/characters/boss/`:

- **Body:** the idle phases play `boss_body_no_left_arm`, the idle body with only the raised right arm. Casts play the blue or purple cast animation. Those cast paintings still include the old left arm, so the whip hides while they play.
- **Whip arm:** the left arm is the painted spike from `whip_arm/`, laid along the `WhipArm` `Line2D` in stretch mode. It starts on the shoulder stub (`LEFT_SHOULDER`) and bends along the same curves the hits use. A `JointCap` covers its straight-cut base, so the shoulder reads as one rounded joint.
- **Right arm:** during Crosslash, Eclipse switches to the fully armless body. The right arm is then drawn along its curve (`MagicArm`, textured with `arm_shaft.png`) from `RIGHT_SHOULDER`, with a cap at the shoulder. The claw tip is scaled to the shaft's painted thickness and overlaps its end. Afterwards, the arm eases back to the painted pose before the body swaps back.
- **Motion:** arms ease toward each new pose (about 0.12 s). The jab and its recoil stay instant. The bend point never folds past the shoulder–tip line or bulges beyond 0.6× its length.
- **Effects:** at the end of a cast, the painted ball is thrown from the hand to the orb's launch point (`CastBall`). The floor claw (`FloorArm`) rises while Fault hits and retracts in the recovery.
- **Frames and tuning:** the frames are in `combat/boss/eclipse_frames.tres`, `whip_arm_frames.tres`, `floor_arm_frames.tres`, and `combat/attacks/cinder_orb_frames.tres`. The sprite fits are in the constants at the top of `eclipse.gd` and `cinder_orb.gd`.

## Handoff

The arena uses the core Ori scene with a combat adapter. The adapter tunes the room's jump distances, preserves Echo, and lets orbs detect Ori's active hitboxes. Eclipse and Ash Crawler use the shared Hurtbox interface. The arena owns `has_spear` and `boss_health` until flow and choice data are connected.

## Headless verification

```powershell
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://combat/tests/combat_test.tscn
```
