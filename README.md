# Pinpals

Two players share a ball between the Forest and the Lab. The player on the
active table flips. The other player controls devices on that same table.
Shoot up the lane marked **PASS** to send the ball through the veil and
swap roles. The rally is endless.

## Play in Warp

Run `make run` from this checkout. The first run builds Warp with Cargo.
The default engine checkout is `~/Documents/Argu/warp-game-engine`.
Override it with `make run WARP_ROOT=/path/to/warp-game-engine` or use a
prebuilt binary with `make run WARP=/path/to/warp`.
For a bot partner use `make run ARGS="--players 1"`.

| Action | P1 Forest | P2 Lab | Pad |
|---|---|---|---|
| Flip left and right on your table | A / D | ← / → | LB / RB or X / Y |
| Swap the partner's outlane guard | A or D | ← or → | X or Y |
| Steer a pass you just sent | A / D | ← / → | X / Y |
| Hold the Forest gate or Lab magnet | W | ↑ | A |
| Raise the centre post or rescue | S | ↓ | B |

Press Start or Escape for Warp's menu. The operator can rescue a drain by
raising the post during the countdown. Release it first if already held.
A rescue spends the stored bank bonuses. The green outlane guard needs
30 seconds to recharge after a save.

**Light the circle.** Hit a Forest flame bumper. Pass the burning ball
to the Lab and strike the three wick targets beside the portal. Each stays
lit across trips. Completing the circle primes the Lab jackpot. Pass again
to collect it. Losing the ball extinguishes its fire. The later encounters
and demon fight in [the design](docs/design.md) are still proposals.

Fast shots over the two bars on the Forest floor charge the gate. Hold it
open for a ramp shot. In the Lab use the blue magnet to catch the ball
above the right bat, then release. A catch ends a ramp combo.

## Develop

The Warp game lives in `warp/`. Its Luau hooks step a single-disc simulation
twice per 120 Hz tick. The raised paths use guided travel. The cabinets,
scenery and effects use Warp's vector HUD. Sound patches live in `warp/sounds/`.

`make warp-prepare` stages the shared Lua rules and original board data as
Luau libraries in `warp/shared/`, translating the import paths. Repeat it
after editing `core/` or `data/tables/`. The prepared `warp/` folder runs
standalone with `warp run warp`. Include its generated libraries when packaging.

- `make check` runs the existing LÖVE and core checks and a LuaJIT harness
  for Warp controls, scoring, ramps, drains and bot rallies.
- `make warp-check` loads the game in the engine and runs 600 idle ticks.
- `make warp-shot` exercises controls and renders `build/rally/pinpals.png`.
- `make warp-package` creates `build/pinpals-warp.zip`. Unzip it and run
  `warp run pinpals` with a compatible Warp binary.
- `make love` starts the [LÖVE reference prototype](docs/prototype.md).
  Its editor overlay, probes and session logger remain available there.
