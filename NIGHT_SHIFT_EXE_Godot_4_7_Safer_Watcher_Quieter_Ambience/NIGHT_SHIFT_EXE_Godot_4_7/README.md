# NIGHT_SHIFT.EXE — Godot 4.7 Office Expansion Update

A first-person psychological-horror prototype built with **GDScript**, the **Compatibility renderer**, a four-feed `SubViewport` CCTV system, and JSON persistence in `user://save_data.json`. The office has been expanded into a large multi-room floor plan based on the uploaded overhead office references.

## Open the project

1. Extract the ZIP.
2. Open Godot **4.7** (4.7.2 stable is compatible).
3. Choose **Import** and select `NIGHT_SHIFT_EXE_Godot_4_7/project.godot`.
4. Open the project and press **F5**.

The project uses built-in primitive meshes, GDScript, WAV audio and `.gdshader` files. No third-party asset packs are required.

## Controls

| Input | Action |
|---|---|
| Click | Capture mouse (required browser click gesture for Web pointer lock) |
| WASD | Walk |
| Shift | Sprint |
| Mouse | Look around / aim the crosshair |
| E | Purge a targeted active anomaly, cycle/report CCTV, open the bypass, or swipe the keycard |
| F | Toggle flashlight |
| Esc | Release mouse |
| R | Retry / start the next shift after an end screen |

A centered crosshair changes to cyan when it is over an interactable. A contextual prompt appears immediately beneath it, for example **PRESS E TO PURGE ANOMALY** or **PRESS E TO SWIPE KEYCARD**. The White Eyes are different: hold the flashlight beam on them continuously for 1.5 seconds.

## Expanded office layout

The procedural office is a 54 × 56 metre floor plate with a long central hall and four distinct wings:

- **Northwest — Cubicle Farm:** a 3 × 3 workstation grid with monitors, keyboards, chairs and low cubicle dividers.
- **Northeast — Server Room:** rows of full-height server racks, status lights and a restricted-access feel.
- **Southwest — Breakroom:** kitchen counter, fridge, vending machine, dining tables, chairs and lounge seating.
- **Southeast — Executive Suite:** boardroom table, ten seats, wall display, credenza and private executive desks.
- **South lobby — Security Desk:** the CCTV console is near the entrance, facing north into the office.
- **North end of central hall — Keycard Terminal:** a waist-high terminal with a bright cyan display, green card reader and floating beacon.

See `docs/ROOM_LAYOUT.txt` for coordinates and route details. The uploaded reference images are used as layout inspiration; no external image textures are included in the game.

## Keycard terminal and objective marker

The terminal is **at the far north end of the central hallway**, at approximately `(0, 0, -24)` in world coordinates. It is not the security desk. At each 1 AM–5 AM alarm:

1. At each 1 AM–5 AM alarm the top-center banner displays the current objective, a directional arrow and distance in metres.
2. If the main hall is clear, the banner and cyan 3D beacon point directly to **KEYCARD TERMINAL**.
3. If the main hall is blocked, the banner points first to **SIDE BYPASS**. Turn toward the east/right door, aim at it and press **E** to open it.
4. Follow the blue floor strip north. The bypass rejoins the central hall beyond the obstruction; the banner then switches to **KEYCARD TERMINAL** and the kiosk beacon appears.
5. Aim at the kiosk and press **E** when the crosshair prompt says **PRESS E TO SWIPE KEYCARD**.
6. After scanning, the beacon disappears and the navigation banner points back to the security desk.

## CCTV and anomalies

The security desk has physical controls and one 3D screen driven by a shared-world `SubViewport`. Cycle through Cubicle Farm, Server Room, Executive Hallway and Breakroom. Aim at the buttons and press E. Reporting purges active ordinary anomalies in the currently viewed zone. Active ordinary anomalies can also be purged directly by aiming at them and pressing E.

Anomaly candidates activate at random intervals between 15 and 25 seconds. If more than four remain active, the shift ends. The White Eyes increase glitch intensity while watched and are banished by 1.5 seconds of continuous flashlight exposure.

## Save data

`SaveManager.gd` is an Autoload singleton. It stores `current_night` (1–5), unlocked lore logs and settings in:

```text
user://save_data.json
```

Web builds use the browser-managed `user://` location. Clearing browser site data can clear those saves.

## Exporting Windows and Web

Install the matching Godot 4.7 export templates through **Editor → Manage Export Templates**. The included `export_presets.cfg` defines:

- **Windows Desktop** → `build/windows/NIGHT_SHIFT.exe`
- **Web (Single-threaded)** → `build/web/index.html`

The project uses the **Compatibility** renderer. The Web preset has thread support and Extensions Support disabled, so it does not require cross-origin isolation headers. Host the Web output from a web server instead of opening the HTML file directly from disk.

## Main architecture

- `MainOffice.gd` — night flow, security-desk/terminal waypoint switching, patrol completion and morning reset.
- `OfficeBuilder.gd` — procedural large office floor plan, furniture, glass panels, lighting and morning sunlight.
- `Player.gd` — first-person movement, browser-safe mouse capture, crosshair targeting, interaction feedback and flashlight.
- `HUD.gd` — crosshair, contextual E prompt, objective banner, direction arrow, distance and glitch overlay.
- `CCTVSystem.gd` — four `Camera3D` feeds in a shared-world `SubViewport`.
- `AnomalyNode.gd` — normal/anomalous prop visuals and a raycastable interaction body.
- `AnomalyManager.gd` — anomaly timing, zone reporting and game-over threshold.
- `WhiteEyes.gd` — gaze static and flashlight purge timer.
- `LoopingCorridor.gd` — blocked-route check, physical side bypass and terminal scan.
- `PatrolInteractable.gd` — E prompts and interactions for bypass and card terminal.
- `SaveManager.gd` — JSON persistence.

The project files are source assets and configuration. Compiled Windows/Web binaries are produced by Godot's exporter on your machine after the matching export templates are installed.


## Latest update — Glass office, coworkers and dual security monitors

- Added a dedicated enclosed Security Control Room. The player starts inside and must walk out to patrol or physically purge anomalies.
- Replaced narrow window strips with full-height glass curtain walls, warm sun disc and DirectionalLight3D sunlight at 06:00.
- Added a safe 06:00–09:00 morning phase. Anomalies and patrols stop; the player remains free to explore.
- Six office workers appear and animate at their workstations. Right-click to talk; their responses explain that nobody believes the night-shift report.
- Security now has two independent CCTV screens: left = Cubicle/Server, right = Executive/Breakroom. Each screen has its own SubViewport and its own Cycle/Report buttons.
- Left-click purges a targeted active anomaly. Right-click uses CCTV controls, talks, opens bypasses and swipes the keycard terminal. E remains as a keyboard fallback.
- The crosshair is now a single 4 px translucent dot.

Controls: WASD move, Shift sprint, left click purge, right click interact, E keyboard fallback, F flashlight, Esc release mouse.


## Latest stability / morning-life update

- The south/front glass entrance now has solid sliding-door collision, plus a hidden safety catch floor below the full office footprint.
- The sunrise disc is visible just outside the east glazing and moves along the window line while gradually climbing from 06:00 to 09:00. The directional sunlight rotates with it.
- Day-shift coworkers now follow individual waypoint loops, pause at destinations as if performing small tasks, swing their arms/legs while walking, and remain interactable through collision layer 2.
- Staying within 6 metres of any active anomaly for more than 1.25 seconds gradually increases the same screen-static/glitch overlay used by the White Eyes. The effect fades after leaving the area.


## Browser performance and morning lighting update

- Coworkers now use physics-tick route following with short task pauses and longer individual hallway errands.
- The morning sun follows a rising arc rather than sliding rapidly sideways. The Compatibility directional sunlight casts real-time shadows during the morning phase. Shadow maps cost GPU time, especially in WebGL; if a low-end browser struggles, set `MorningSunlight.shadow_enabled = false` in `OfficeBuilder.gd`.
- Ambient ceiling fixtures were reduced from 25 to 9, CCTV render targets from 480x270 to 320x180, and the internal 3D viewport from 1280x720 to 960x540 to improve browser performance.
- Navigation arrows are vector-drawn, not font glyphs; the waypoint banner shows distance, red blocked-route status, and green patrol-complete status.
- The Windows window size remains 1280x720; the lower internal viewport scales to it.


## Hallway Entity, Morning Staff & Office Ambience Update

- Added a procedural tall, thin shadow entity built entirely from Godot primitive meshes. In the hallway, the player sees its full body, long arms/fingers, fragmented silhouette and bright white eyes. CCTV feed cameras render only its eyes, preserving the distant watcher effect.
- Added a quiet, looped HVAC/fan/monitor ambience bed at -29 dB. It is generated as a small WAV asset and plays through an AudioStreamPlayer.
- Reworked all six morning staff routes so each employee moves within a specific office wing rather than attempting to cross walls between distant areas. Employees now alternate walking with subtle typing/working gestures.
- Fixed the coworker update loop to remain enabled and activate explicitly at the morning shift.
- Added a 30 FPS project cap (retained).

The procedural entity and audio are compatible with the Compatibility renderer. Browser performance still depends on the user's GPU/browser; the ambience itself has negligible rendering cost.

## The Watcher — turn-away stalking encounter

The Watcher now uses a gaze-driven encounter instead of simply appearing for a fixed number of seconds:

- It appears ahead in the hallway and remains perfectly still while the player looks directly at it.
- After the player turns away for a short grace period, it advances toward a position behind the player. It does not move while observed.
- Turning back reveals that it has moved much closer. A brief HUD interference spike and message call out the reveal.
- If it gets extremely close, it vanishes with a stronger interference burst and a short warning message, then waits before its next encounter.
- The full body remains on its separate render layer; the glowing eyes retain their CCTV-visible layer.

The encounter is intentionally non-lethal in this prototype. It creates pressure and disorientation without abruptly ending the night.
