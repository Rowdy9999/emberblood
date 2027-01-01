# Platform fighter — kit spec

Target: browser. Vanilla JS, Canvas 2D, single-file build at `web/index.html`. Fixed 60 Hz tick, frames are ticks. Renderer maps 1 unit = 40 px on a 1280×720 canvas (ground line y = 440 px). Origin of a move offset is the ECB midpoint, +x forward, +y up. Angle 0° = forward, 90° = up, 270° = down.

## Stage
- Main platform: x −6.5 … 6.5, y = 0.
- Side platforms: x −7.8 … −4.2 and 4.2 … 7.8, y = 2.6 (one-way from above).
- Blast zones: x ±26, y −10 bottom, +14 top. They sit off-camera.
- Stocks 3, timer 420 s. Percent carries across stocks, resets on KO.
- Respawn: 50 frames after KO at (±2.5, 6.5), 120 frames invincible.

## Global constants
| name | value |
|---|---|
| tick rate | 60 Hz |
| input buffer | 5 frames |
| short hop | hold up ≤ 4 frames; full hop if still held at squat end |
| jump squat | per sheet (4 f) |
| hitlag | floor(damage × 0.25 + 2), both fighters |
| hitstun | floor(0.4 × KB), cap 120 frames |
| launch speed | KB × 0.0035 units/frame |
| landing lag (basic) | 4 frames |
| dash decay | 0.02 units/frame while above run speed |
| shield | 50 hp, drains 0.18/frame held, regen 0.08/frame, break stun 180 frames |
| tech window | 20 frames (not implemented in first build) |

## Knockback
Target percent after the hit is p, damage dealt is d, target weight w, growth s, base kb, multiplier b = 1.0:

```
KB = ((((p / 10 + p * d / 20) * (200 / (w + 100)) * 1.4) + 18) * (s / 100) * b) + base_kb
```

Angle sets the launch vector from the attacker's facing (mirrored for left-facing: 180° − angle). Percent is added before the formula runs. `spike` / `meteor` effects override the launch vector to straight down when the target is airborne. 1 KB ≈ 0.0035 units/frame of launch speed.

Worked check, `fair` (dmg 12, angle 42, base 30, growth 92) on a 92-weight target at 80%:

```
p = 92, d = 12, w = 92, s = 92
(92/10 + 92*12/20) = 64.4
64.4 * (200/192) * 1.4 + 18 = 111.92
111.92 * 0.92 + 30 = 132.96 KB
hitstun floor(0.4 * 132.96) = 53 f
launch 132.96 * 0.0035 = 0.47 u/f at 42°
```

## Move timeline
A move is `total_frames` long. Startup, active, recovery are derived, never stored:

- `startup = min(hitbox.frame_start) - 1` (or `params.spawn_frame - 1` for hook-only moves)
- `active = max(hitbox.frame_end) - startup`
- `recovery = total_frames - startup - active`

Frame numbers inside `hitboxes` are absolute 1-based frames of the move timeline and must satisfy `1 <= frame_start <= frame_end <= total_frames`; the loader rejects violations. Hitboxes fire once per target per move unless `effect` is `multihit` (not implemented yet).

`cancels` opens on the first active frame: the listed slots become pressable while the move runs. `autocancel` is a list of `[first, last]` frame windows; landing inside one applies no `landing_lag`. Charge: holding the button freezes the move at `startup` for up to `max_frames`; damage and KB multipliers scale linearly from 1.0 at frame 0 to the listed maximum.

## Move slots
ground: `jab1 jab2 jab3 ftilt utilt dtilt dashattack fsmash usmash dsmash`
air: `nair fair bair uair dair`
special: `neutral_b side_b up_b down_b`
grab: `grab pummel fthrow bthrow uthrow dthrow`

## Hooks
JSON carries data only; code lives in the engine registry keyed by `hook`. Unknown hook = sheet rejected at load.

| hook | params | behaviour |
|---|---|---|
| `projectile` | `spawn_frame`, `spawn_offset`, `projectile{type,speed,lifetime_frames,radius,damage,angle,base_kb,kb_growth}` | spawns an entity on `spawn_frame`, inherits charge multipliers, clanks with enemy projectiles |
| `dash_strike` | `travel_speed`, `travel_frames`, `air_uses`, `landing_lag` | moves the fighter along facing for `travel_frames`; air use consumes one of `air_uses` per air time |
| `aerial_rise` | `rise_velocity`, `rise_frames`, `drift_speed`, `free_fall_after`, `air_uses`, `ledge_grab_frame` | vertical impulse for `rise_frames` with gravity suppressed, drift allowed, enters free fall after recovery, once per air time |
| `form_toggle` | `gauge`, `cost`, `invincible_frames` | spends gauge, starts form timer, grants brief invincibility; start denied without full gauge |
| `grab` | `hold_max_frames` | on hit attaches target, opens pummel/throw slots; beats shield |

## Gauge and form
Gauge value 0…`max`, starts at `start`. Deal damage → `+gain_on_deal × percent`; take damage → `+gain_on_take × percent`. `decay_per_second` subtracted per elapsed second, floored at 0. Form: costs `cost`, runs `duration_frames`, multiplies outgoing damage by `damage_multiplier` and movement speed by `speed_multiplier`. Gauge gain is frozen while the form runs.

## Controls (keyboard, two players on one board)
| action | P1 | P2 |
|---|---|---|
| move / down | A / D, S | ← / →, ↓ |
| jump / up | W | ↑ |
| attack (jab, tilt, aerial; dash attack while running) | F | J |
| heavy (smash, hold to charge) | G | K |
| special | H | L |
| shield (shield + attack = grab) | R | U |

Up is the jump key: ground up-tilts/smashes/up-special resolve during the 4-frame squat window or when pressed together. Grab + attack: no direction pummels, direction throws (forward/back/up/down). Enter starts and restarts.

## State machine
`IDLE RUN DASH(speed phase) SQUAT FALL FREEFALL ATTACK LANDLAG HITSTUN SHIELD GRABBED HOLD KO` (hitlag is a per-fighter freeze counter, not a state). No ledges, no tech/roll/airdodge, no DI in this build.

## Touch build (Android / mobile browser)
- Coarse pointer or any touch event flips the page into touch mode + full-viewport mode (`#wrap.full`): `#touch` overlay appears, opponent defaults to CPU, tap overlay / FIGHT starts the match.
- Viewport: full `100dvh` (no letterbox); canvas backing store follows CSS size × DPR (max 2); renderer PX = height/16, ground line at 9/16 height, visible world widens on wide phones. Portrait shows a rotate overlay.
- P1 pad (bottom-left): 3×2 grid — ◀ ▶ move, ▲ jump (edge gives jump squat; hold for full hop), ▼ down / fast-fall. Buttons size `--btn: clamp(56px, 16dvh, 86px)`, press scale + glow feedback.
- P1 cluster (bottom-right): 3×2 grid — ATK (spans both rows, primary), HVY, SPC, SHD, plus **UP** modifier. UP sets `input.upOnly`: sets `inUp` without firing the jump edge, so UP + HVY = up-smash, UP + ATK = up-tilt / uair, UP + SPC = up-special, UP held during grab + ATK = uthrow.
- Shield + ATK still grabs. Buttons are pointer-event driven, multi-touch safe, `touch-action: none`; window context menu suppressed in touch mode.
- Safe-area insets respected for notches on HUD and pads.
- Pause: `II` button under the clock or Esc/P; overlay has RESUME / RESTART / MAIN MENU / SFX / FULLSCREEN. Auto-pauses when the tab goes hidden.
- Audio: WebAudio synth (no assets) — hit thunk scaled by KB, shield tink, KO boom, form sweep; muted via SFX toggle or M.
- Menus: title has VS CPU / 2P KEYS, primary FIGHT, control cards, SFX and FULLSCREEN buttons (Fullscreen API + landscape lock attempt); game over has REMATCH and MAIN MENU. Countdown pops per digit; KO! flash on canvas; Bloodfever lights the gauge label + bar.

## CPU opponent (P2)
`cpuInput(brain, world, me, op)` produces a normal input object each tick; no cheats, same sheet and rules.
- Recovery branch when off stage (`x` beyond ±6.4 or `y < −0.3`): drift to stage, double jump under y 1.3, up-special under y 1.0 once.
- Decisions every 9–20 ticks: chase, jab/heavy (charges ~half the time), dtilt, utilt, jump-in, projectile at range, side-b gap close, shield, shield-grab vs shielding opponent, anti-air up-smash.
- Airborne: dair on targets below, uair above, otherwise aerial.
- Leaves a side platform by walking off toward a lower opponent. Does not walk past ±6.2 on main.
- Pushbox: `separateFighters` keeps ECB circles (0.38 + 0.38 = 0.76 u) apart horizontally when heights are within 1.2 u; skipped for KO, grabbed, hold states.

## Android packaging
- `android/` — WebView wrapper, package `com.ritmada.emberblood`, minSdk 28, target 36, sensor-landscape, fullscreen immersive, keep screen on, no permissions.
- `resources`: values strings/styles, 192px launcher icon.
- `android/build.sh` — aapt2 compile/link with `-A assets` (assets/index.html copied from `web/index.html`) → javac (source/target 8 against `android.jar`) → d8 → zip classes.dex → apksigner (v3). Output `android/build/Emberblood-1.0.0.apk`.
- WebView: JS + DOM storage on, zoom off, file access on, content access off, no cache, 100% text zoom.

## Load rules
- Sheet compiled by `compileCharacter` against the JSON schema rules plus cross-field checks (frame bounds, autocancel windows inside `total_frames`, cooldown ≥ 0, hook known, gauge form valid).
- Invalid sheet fails closed: the game refuses to boot and prints the rejection reason.
- Character data lives in `data/characters/*.json`; the browser build inlines the same object for zero-fetch loading.

## Juice pass (v1.1.0)
- **Camera**: `CAM {x, y, zoom}`; updates each frame with k = 1 − exp(−dt·5.5) toward targets — zoom `worldW / max(15.5, sep + 8.5)` clamped 0.94…1.32, x follows midpoint clamped ±8.5, y follows `(maxY − 3.2) × 0.4` clamped 0…3.6. `zoomPunch` kick (decays ×0.86/tick) up to 0.16 on KO, 0.085 scaled by KB on hits, 0.05 on form. Reset on match start. `w2s` uses `PX·zoom` and camera offsets; all drawing/glow/projectile/particle positions go through it.
- **KO slow-mo**: `world.slowmo = 0.45` real seconds; boot frame loop scales sim dt ×0.26 while active, camera zoom-punch, white `hitFlash = 0.6` decaying ×0.86 per tick, KO ring + sparks, `KO!` canvas text 55 frames.
- **Combo + damage numbers**: `applyHit` tracks `comboCount/comboDmg/comboTtl/comboBy` per target (chained when target is already in hitstun); HUD shows `N HIT / X% DMG` on attacker's side from 2 hits, pops on each hit; `floaters[]` render rising damage numbers at 0.036 × VIEW_H font with dark outline.
- **Directional sparks + rings**: `sparkBurst(x, y, vx, vy, color, n, kb)` emits 4 white core sparks + directional streaks along launch vector; `rings[]` expand/fade (hit, shield break, form, land, KO).
- **Tumble**: hits with hitstun ≥ 18 set `tumble = hitstun`; airborne hitstun rotates sprite by `spin` (+0.26 rad/tick ± vx sign), decays on ground. Hitstun air drag `vx × 0.994`.
- **Trails + dust**: `ghosts[]` afterimage capsule/head every 3 ticks while fast airborne, dashing (run > run_speed×1.03, dash_strike) or in form; landing puffs + ring when impact > 0.18 / > 0.3; jump squat takeoff puff; gentle ambient ember particles per fighter.
- **Animation**: grounded idle/run bob (sine), run lean 0.085 rad, attack anticipation lean −0.05 rad pre-active, form aura, invincibility flicker only outside form.
- **Background**: two parallax ridge silhouettes (0.12 / 0.24 × camera px), moon glow offset 0.05, 26 drifting embers in 3 depths wrapping across the viewport.
- **Audio layers**: hit = sine thud (85–120 Hz) + square crack + high triangle spark, all scaled by KB; shield ping 720→420 + 1180 blip; KO = 72→28 sine 0.7 s + 160→38 square + saw sweep; form = saw 180→640 + sine 360→980; landing thud by impact; land hook fires for every landing.
- **HUD**: Bloodfever label/bar glow, pulsing red percent ≥ 120%, combo counter elements `#combo0/#combo1`.

## Fighter rig (v1.2.0)
Characters are drawn as procedural anime fighters, no image assets. Top-level data: `POSE_BASE`, `PS` (squat / shield / hurt / grabbed / hold / land / jump / fall / freefall), `MOVE_ANIM` (wind / hit / follow key poses for all 25 slots), `PALETTES` (P1 ember-orange / P2 blue-flame).

- **Skeleton** (`rigJoints(pose, H)`): hip → torso vector (0.30H at lean `torso`) → shoulder → neck → head (0.13H, radius 0.105H); two legs (thigh 0.235H, shin 0.235H) and two arms (upper 0.155H, forearm 0.155H). Angles are canvas-space radians in local coords (forward = +x, down = +y). Idle stance: hip −0.445H, torso lean 0.16, staggered legs, lead guard fist forward, rear fist by the head.
- **Animation** (`poseFor(f, now)`): attack timeline split at `firstActive` and last hitbox frame — startup blends idle→wind (smoothstep), active blends wind→hit over the first half then hit→follow, recovery blends follow→idle. Guard/run/jump/fall/tumble/shield/grab states use `PS`; run is a procedural 2-bone cycle; idle gets breathing offsets.
- **Rendering** (`drawRig`): cel-shaded limbs (dark outline stroke + fill bone), jacket torso path with trim stripe, belt, shoulder guard, pants, boots, gloves, sleeve band, spiky flame hair (8 spikes with wave + highlight pair), anime eye with iris/brow, mouth, scarf knot and two velocity-reactive scarf ribbons (stretch + lag from `vx/vy`, sine wave). Mirrored by `ctx.scale(facing, 1)`; tumble rotates the rig around body center by `spin`.
- **Hit fx**: active hitbox still draws the soft glow plus a white-hot crescent slash arc sweeping along the strike direction; charge ring; form hand glow on both fists; hitlag white body flash; shield bubble; form aura in world space.
- **Poses verified** by numeric joint sanity + rasterized contact sheet (`pose_sheet.png`, 24 poses) before shipping.

## Anime effect pass (v1.3.0)
Reference read: Slopcannon Director's Wiki "Impact frames, smears and speed lines" (slop.cc/wiki/impact-frames-and-smears), Animeblip "Impact Frames in Anime" (animeblip.com/blog/impact-frames-anime), plus impact-frame sakuga clip references gathered via search (YouTube R5WnVcpNyag, h-Lx9rHAwEk, xDBH0ehRqQs).

Rules taken and implemented:
- **Impact frames** — 2–4 inverted black/white frames on contact, strictly on heavy hits or bursts (not every hit). `applyHit` sets `world.impact = {t: 0.05…0.066, x, y, ko}` when `hitstun >= 28 || dmg >= 12`; `throwHit` same; `ko()` sets `t: 0.1, ko: true`. Timer runs on real dt in boot; render swaps the frame for flat paper-white / ink-black silhouettes (rig drawn with a single-ink palette), 22 radial ink wedges and a 10-spike ink splat at the contact point, alternating look each 60 Hz frame. Weak jabs never trigger it.
- **Smear frames** — active strike frames draw two trailing copies of the whole rig behind the strike (alpha 0.26·(1−prog)/k, offsets 0.055k·h) plus 4 motion streak lines parallel to the strike vector around the hitbox; crescent slash arc and glow retained.
- **Speed lines** — `world.speedFx` set when a special/`dashattack` starts (0.16–0.22), on heavy hits (0.18), KO (0.5) and while KO slow-mo runs. `drawSpeedFx` draws 34 radial focus lines centred on the fighters' midpoint, behind characters.
- **Hitstop** — 50–80 ms heavy / 100–150 ms critical: hitlag = floor(dmg·0.25 + 2) + 2 extra frames when KB ≥ 120.
- **Expression hold** — face reacts: hurt/grabbed = squeezed-shut eye + open mouth, active attack or Bloodfever = sharp eye, steeper brow, open shouting mouth, idle = neutral line mouth.
- **Secondary motion** — three velocity-reactive flame hair tongues (stretch with speed, trail opposite vx/vy, wave with time) behind the 8-spike hair; scarf ribbons already velocity-reactive.
- **Named arts + button rename** — touch buttons are STRIKE / SMASH / EMBER / GUARD / UP with live sub-labels showing the move each will fire (`updateMoveLabels`): SOL JAB, HEEL FANG, RISING EMBER, ASH SWEEP, FLARE LUNGE, SPIN FLARE, METEOR HEEL, BACKDRAFT, RISING FANG, PYRE STOMP, SOLAR BREAKER, PROMINENCE, EMBER CYCLONE, EMBER LANCE, CINDER RUSH, FURNACE LIFT, BLOODFEVER (or FEVER n% when locked). `MOVE_NAMES` covers all 25 slots; `CALLOUT_SLOTS` (smashes, specials, dashattack, grab) fire italic anime-style name callouts on each side (`#callout0/#callout1`, 0.6 s pop animation) when the move starts.
