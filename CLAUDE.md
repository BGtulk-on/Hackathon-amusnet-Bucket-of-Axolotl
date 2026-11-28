# Flash à Back: rules for AI agents

## Project
2D dark-fantasy platformer. Godot 4.7.2 stable, typed GDScript, Compatibility renderer,
1280x720 (stretch canvas_items, aspect keep), Windows export. No plugins, no external
frameworks. 30-hour hackathon, 5 people, painted art.

## Ownership: edit only your folder
- Lead: core/, project.godot, data/flow/, docs/, tests/debug_menu.tscn, AGENTS.md, CLAUDE.md
- Combat & Boss: combat/
- Level & Environment: levels/
- Narrative: narrative/, data/choices/, data/choice_sets/, data/dialogue/
- Art, UI, Audio & VFX: presentation/, assets/, art_source/
Need a change in someone else's folder? Add it to docs/requests.md and tell the owner.

## Architecture
- Autoloads, in this order: Events, GameState, Transition, GameFlow, Music. Add no others.
- Settings are static vars in core/settings.gd (class Settings).
- Scenes never reference each other. Cross-scene news: Events signals. Next scene:
  GameFlow.advance(). Choices: GameState.record(choice), GameState.has_flag(Flags.Id.X).
- Every scene runs alone with F6: read GameFlow.current_step in _ready() and fall back to
  @export defaults when it is null.
- Characters use core/state_machine (State, StateMachine: one child node per state) and
  core/components (Health, Hitbox, Hurtbox).
- Visual consequences: FlagSwitch nodes. Gameplay consequences: only in
  combat/arena/arena.gd _apply_consequences().

## Public contract (do not change without the lead)
See docs/integration_contract.md.

## Physics layers
1 world, 2 player, 3 boss, 4 player_attack, 5 enemy_attack, 6 triggers

## Input actions (use names only)
move_left, move_right, up, down, jump, attack, attack_down, dash, interact, skip, pause

## Conventions
snake_case files, PascalCase nodes, class_name on reusable types, static typing everywhere,
signals in past tense, private members start with _.

## Working rules
- One agent per working copy. Never edit a .tscn that is open in the Godot editor.
- Work on your feature branch; merge into develop at the gates (hours 6, 14, 20, 25).
- After changes run `godot --headless --path . --import`, then your test scene.
  Never claim a test passed that you did not run.
- Small commits with clear messages. Never force-push, reset or delete others' work.
- Use placeholder shapes until art arrives; reference art by the names in assets/ASSET_GUIDE.md.
