# Flash à Back

## Play the campaign

From the repository root, run the campaign with Godot 4.7.2.

```sh
godot --path . --script res://levels/play_full_game.gd
```

New Game begins with the one-attempt Eclipse prologue, followed by Rooms 1–3 and Cataclysm. Open a room or arena scene and press F6 to test it in isolation.

## Project layout

| Path | Contents |
| --- | --- |
| `levels/` | Playable rooms, level hazards, and the campaign launcher |
| `combat/` | Boss arenas, attacks, and combat tests |
| `core/` | Shared player, components, state machine, and events |
| `presentation/` | Menu, settings, shared environment effects, and soundtrack playback |
| `assets/environments/` | Canonical terrain kit, painted backdrops, and environment props |
| `assets/music/` | Looping campaign soundtrack tracks |
| `art_source/` | Source artwork |

## Soundtrack

| Scene | Cue |
| --- | --- |
| Main menu and Room 1 | The Descending Motif |
| Eclipse and Cataclysm | Ritual Bell Strike |
| Level 2 | Three-Note Descent |
| Level 3 | Stalactite Pulse |

The campaign crossfades between cues and keeps the current track playing when the same room is retried.
