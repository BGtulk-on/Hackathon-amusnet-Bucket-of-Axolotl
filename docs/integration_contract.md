# Integration contract

Owned by the lead. Do not change a signature without telling every role.

## Player — core/player/player.tscn, class Player, group "player"
- take_damage(amount: int)
- set_attack_damage(amount: int)
- set_controls_enabled(enabled: bool)
- respawn_at(position: Vector2)
- force_death()
- set_light_warm(on: bool)
- signals: died, health_changed(current: int, maximum: int)

## Eclipse — combat/boss/eclipse.tscn, class Eclipse, group "boss"
- configure(has_spear: bool, max_health: int)
- start_intro()
- take_damage(amount: int)
- signals: health_changed(current: int, maximum: int), died

## Vesper — levels/vesper/vesper.tscn, class Vesper
- guide(path: Path2D, player: Node2D)
- await fly_to(position: Vector2)
- await play(animation: StringName)

## Narrative UI
- ChoicePanel — narrative/choice_panel/choice_panel.tscn: await ask(set: ChoiceSet) -> ChoiceData
- DialogueBox — narrative/dialogue_box/dialogue_box.tscn: await play(data: DialogueData)

## Autoloads
- Transition: change_scene(path: String, style: FlowStep.TransitionStyle), signal finished
- Music: play(stream: AudioStream, fade_seconds := 1.0), stop(fade_seconds := 1.0)
- GameState: reset(), record(choice), has_flag(flag), set_flags_for_testing(flags), choices
- GameFlow: start_new_run(), advance(), retry_current(), return_to_menu(),
  debug_jump(step_id, flags), current_step

## Events signals
player_died, player_respawned, player_health_changed(current, maximum),
choice_made(choice), boss_health_changed(current, maximum), boss_phase_changed(phase),
boss_defeated, camera_shake_requested(strength, duration), hit_stop_requested(seconds)

## Enums
- Flags.Id: SEED, EMBER, CHRONOSPIKE, SEAL (never rename)
- FlowStep.TransitionStyle: FADE, CUT_TO_BLACK, WHITE_FLASH, FADE_TO_WHITE
- FlowStep.ArenaMode: INTRO, FINAL
