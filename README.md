# Pinpals

Two players share a ball between the Forest and the Lab. The player on the
active table flips. The other player controls devices on that same table.
Shoot up the lane marked **PASS** to send the ball through the veil and
swap roles. Complete five rituals to defeat the Hollow King.

## Play in Warp

Run `make run` from this checkout. The first run builds Warp with Cargo.
The default engine checkout is `~/Documents/Argu/warp-game-engine`.
Override it with `make run WARP_ROOT=/path/to/warp-game-engine` or use a
prebuilt binary with `make run WARP=/path/to/warp`.
For a bot partner use `make run ARGS="--players 1"`.

Every button has one job and always does it, wherever the ball is. The game
draws each button next to the thing it moves. The next step stands out on
the table: rings close in on it and an arrow points at it.

| Pad | What it does | P1 keys | P2 keys |
|---|---|---|---|
| LB, RB | The flippers on your own table | A / D | ← / → |
| Left stick | Aim your pass; the needle on your portal shows where | A / D | ← / → |
| A | Your partner's gate or magnet, and break a shield | W | ↑ |
| B | Your partner's centre post, also for a rescue: one bounce, then 30 s to wind up | S | ↓ |
| X | Move your partner's outlane guard to the other side | R | F |

Press Start or Escape for Warp's menu. The centre post
stands for 1.4 seconds, throws the ball back up once and then needs 30 seconds.
The ring around its button shows how far it is. If it is ready when a ball
drains, the operator can still raise it during the countdown.
After a pass the
centre post stands up by itself until the receiver's flipper hits the ball.
A ball that is lost starts again on the other table: the other player's turn.
A rescue spends the stored bank bonuses. The green outlane guard needs
30 seconds to recharge after a save.

## The summoning run

The operator taps the device button just before the flipper shoots. A green
ring gives you 2.2 seconds to hit the monster with a rising flipper shot.
One hit spends the opening and earns 500 points. Wait for the recharge and
tap again. Holding the button still operates the gate or magnet.

1. **Light the circle.** Hit an Emberwood campfire and pass the burning ball
   to the Lab. Hit all three wicks beside the portal. Lit wicks survive a
   drain, but a lost ball needs another flame.
2. **Hunt the fen wraith.** Pass back. A door is open in the roof of
   Emberwood. Shoot the ball into its light and the view climbs along to
   Moonfen. Watch the current push the ball sideways. P2 taps ↑ to break
   the shield while P1 flips.
3. **Face the thorn widow.** The wraith's death opens Moonfen's door to
   Thorn Hollow. The widow knocks blocked shots toward the sides.
4. **Seal the breach.** Pass to the Lab. P1 now breaks shields with W.
   If a tentacle catches the ball, tap S (pad B) within 1.6 seconds to
   release it before the tentacle throws it down.
5. **Defeat the Hollow King.** Strike the claw in Thorn Hollow to expose
   the King. Pass to the Lab and hit him. Repeat for three wounds. Look
   for extra PASS marks on thorn pods and wicks. A flipper shot into one
   of these sends the ball directly to the next fight.

Drains preserve ritual progress and enemy damage. Each ritual primes a
jackpot. After victory, P1 releases both flippers and presses them together
to start over.

Fast shots over the two bars on the Forest floor charge the gate. Hold it
open for a ramp shot. In the Lab use the blue magnet to catch the ball
above the right bat, then release. A catch ends a ramp combo.

## Splitscreen Club

Warp connects the game to a [Splitscreen Club](https://splitscreen.club) party:
the lobby starts it, seats the players and pauses it. `warp/seats.module.luau`
puts the lobby's names and colours on the tables and names each player's own
buttons. Who sits left on the couch plays the Forest. Twelve seconds after
victory `game.finish()` takes the party back to the lobby, unless P1 replays
first. `warp/gamenight.json` describes the game for the catalogue.

## Develop

The Warp game lives in `warp/`. Its Luau hooks step a single-disc simulation
twice per 120 Hz tick. The raised paths use guided travel. The worlds,
creatures and effects use Warp's vector HUD. Sound patches live in `warp/sounds/`.

`make warp-prepare` stages the shared Lua rules and original board data as
Luau libraries in `warp/shared/`, translating the import paths. The Moonfen and Thorn Hollow
tables are in `warp/table_moonfen.module.luau` and `warp/table_hollow.module.luau`. Repeat it
after editing `core/` or `data/tables/`. The prepared `warp/` folder runs
standalone with `warp run warp`. Include its generated libraries when packaging.

- `make check` runs the existing LÖVE and core checks and a LuaJIT harness
  for Warp controls, scoring, ramps, drains and bot rallies.
- `make warp-check` loads the game in the engine and runs 600 idle ticks.
- `make warp-shot` exercises controls and renders `build/rally/pinpals.png`.
- `PINPALS_RUNS=6 make test-warp` plays six seeded bot campaigns with a
  30-minute simulated limit each. The shorter default harness also checks
  all encounters, victory and replay with controlled shots.
- `warp script warp warp/scripts/rituals.json --out build/rituals` stages
  encounters for screenshots and verifies travel, ward and restart controls.
- `make warp-package` creates `build/pinpals-warp.zip`. Unzip it and run
  `warp run pinpals` with a compatible Warp binary.
- `make love` starts the [LÖVE reference prototype](docs/prototype.md).
  Its editor overlay, probes and session logger remain available there.
