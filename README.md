# Emberblood

1v1 2D platform fighter in a single HTML file. Sol Varga mirror match — touch controls, keyboard 2P, CPU opponent.

**Play:** https://rowdy9999.github.io/emberblood/

## Controls

| action | P1 keys | P2 keys | touch |
|---|---|---|---|
| move | A / D | ← / → | ◀ ▶ |
| jump / up | W | ↑ | ▲ |
| down / fast-fall | S | ↓ | ▼ |
| attack (jab, tilt, aerial, dash attack) | F | J | ATK |
| heavy / smash (hold to charge) | G | K | HVY |
| special | H | L | SPC |
| shield (shield + attack = grab) | R | U | SHD |
| up modifier (touch) | — | — | UP |

Up + attack / heavy / special gives up-tilt, uair, up-smash, up-special. `UP` on touch does the same without jumping. Enter/Space starts, Esc/P pauses, M mutes, T toggles CPU/2P on the title screen.

## Specials

- **Neutral (Ember Lance):** projectile, hold to charge, clanks with enemy projectiles.
- **Side (Cinder Rush):** dash strike, once per air time.
- **Up (Furnace Lift):** recovery, once per air time, free-fall after.
- **Down (Bloodfever):** needs 100 Fever; 480 frames of +15% damage and +8% speed.

## Rules

60 Hz fixed tick, percent-based knockback, 3 stocks, 7:00 timer. Blast zones off-camera (x ±26, y −10…+14). Hitstun = floor(0.4 × KB), launch speed = KB × 0.0035. Platforms are one-way from above. Respawn gives 120 frames of invincibility.

## Feel / juice (v1.1.0)

- Dynamic camera: pans and zooms with the fighters, kicks on heavy hits, slow-mo + zoom-punch + white flash on KO.
- Combo counter (2+ hits with damage tracked), floating damage numbers, directional hit sparks and expanding rings.
- Tumble spin on strong launches, afterimage trails on dashes/launches/Bloodfever, landing dust, idle/run/attack lean animation.
- Parallax ridge background with drifting embers; layered synth SFX (thud + crack + spark per hit, sub-drop KO, form sweep, landing thud).

## v1.2.0 — animated anime fighters

Characters are now procedural 2D fighters: spiky flame hair, anime eye and brow, jacket with trim, scarf ribbons that react to velocity, boots and gloves, cel outlines. Every move has wind-up / strike / follow-through poses (punches, kicks, uppercut, axe kick, back kick, flip kick, stomp, fireball cast, dash elbow, rising uppercut, Bloodfever power-up, grabs and throws). Crescent slash arcs, charge rings, hitlag flash.

## v1.3.0 — anime impact pass + named arts

- Impact frames (inverted ink/paper silhouettes + ink burst) on heavy hits only; KO gets a longer chain.
- Smear copies + streak lines on active strikes, radial speed lines on specials and KO slow-mo, extra hitstop on heavy launches.
- Expanding face expressions (shout / hurt / calm), velocity-reactive flame hair trail.
- Touch buttons renamed to the actual arts: STRIKE, SMASH, EMBER, GUARD, UP, each with a live sub-label naming the move it will fire (SOL JAB, HEEL FANG, SOLAR BREAKER, EMBER LANCE, CINDER RUSH, FURNACE LIFT, BLOODFEVER…), plus italic move-name callouts when a smash/special/grab starts.

## Files

- `index.html` — the whole game (data inlined, no dependencies)
- `game/` — SPEC.md, JSON schema, character sheet, Android WebView wrapper sources
- `apk/Emberblood-1.3.0.apk` — signed Android build (minSdk 28)

Everything is data-driven: the character sheet is validated on load and fails closed on a bad sheet. Android build: `cd game/android && bash build.sh` (needs JDK, aapt2, d8, apksigner, android.jar).
