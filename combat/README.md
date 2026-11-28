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
- **Orbs:** a ball forms in the raised hand and is thrown. Strike the orb to send it back for 3 damage (4 with the spear override) and a stagger. A delayed orb hangs in place before firing at you, and you can strike it during that wait or on approach.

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

Open `combat/arena/arena.tscn`. `cataclysm.tscn` and `eclipse_prologue.tscn` inherit it. `arena.gd` works with whatever terrain the scene holds:

- **Layout (optional):** a `Layout` node is authored in 1280×720 space and scaled 1.5× on the challenge canvas. Without it, the scene is played as authored.
- **Backdrop:** a `Backdrop` `TextureRect` gets the tinted cave shader.
- **Spawn:** `PlayerSpawn` or `SpawnPoint` sets the start position.
- **Boss:** `BossAnchor`, or an `Eclipse` placed in the editor, sets the boss position. A placed Eclipse is replaced at runtime by the boss this arena configures, with its health and difficulty.
- **Breakable terrain:** `Ledges` holds `ArenaLedge` one-way platforms (with `modes`, `breakable`, `mushroom`, `revealed_by`), and `Floor` holds `FloorSection` blocks (with `breakable`). Both are optional. Cataclysm collapses what is marked `breakable`.
- **Lifts:** `ChamberLift` nodes placed at their lower stop. `floor_section` links a lift to the section it falls with.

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
