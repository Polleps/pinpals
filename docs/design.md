# Pinpals — Game Design Document

**Status:** draft v0.2 · **Scope of this doc:** the game, not the code (see `technical-choices.md`)

Items marked **DECIDED** are settled. Items marked **OPEN** need a call before they block work.

---

## 1. Pitch

Two players on one couch share a single pinball between a mysterious **Forest** and
an occult **Lab**. To defeat a powerful demon, they first have to summon it.

Find magic in the woods, carry it through the tube and perform rituals in the Lab.
Sometimes the ball itself is the ingredient. Set it on fire in the Forest and pass
it to your partner to light the torches around the summoning circle.

Whoever has the ball plays the flippers. Whoever doesn't reaches into their partner's
table and starts messing with it — sliding gates open, raising walls, charging magnets —
trying to help. The moment the ball crosses a tube, the roles swap.

It is a game about handing something fragile to a friend, and about the friend
rearranging the floor beneath it while shouting about what they're doing.

**The run ends in victory when the demon falls.** The [Warp game](../README.md#the-summoning-run)
implements five rituals, including the cross-world fight. The LÖVE reference
prototype still pairs Foundry and Glasshouse in an endless rally.

## 2. Design pillars

1. **Nobody waits.** There is no state in which a player has nothing to do. Ball position
   assigns roles; both roles are active at all times.
2. **The pass is the game.** Passing isn't transport, it's the central skill. A pass
   carries difficulty: where the ball arrives, how fast, and how prepared the receiving
   board is are all the sender's responsibility.
3. **Talking is a mechanic.** The operator can't act well without telling the flipper what
   they're about to do. We design for two people shouting at each other in one room.
4. **Generosity under pressure.** Almost every choice is "do I take the safe thing for me,
   or set up the good thing for you." That tension is the whole game.

## 3. Scope — v1 **DECIDED**

| | v1 | Later |
|---|---|---|
| Players | 2 | 3–4 (ring topology) |
| Balls | 1 | Multiball as an escalation |
| Boards | 2, different, interconnected | More boards |
| Multiplayer | Local, one screen, two inputs | Local co-op remains the focus |

Starting at one ball is deliberate: it keeps the role-swap clean, and it *preserves
multiball as an escalation* we can spend later. If balls-per-player were the baseline we'd
have burned pinball's best card on the tutorial.

## 4. Core loop

```
        ┌─────────────────── ball crosses a tube ───────────────────┐
        │                                                           │
        ▼                                                           │
  Player A: FLIPPER                                       Player B: FLIPPER
  - owns board A's flippers                               - owns board B's flippers
  - explores the Forest, gathers magic                    - performs rituals in the Lab
  - decides when and where to pass                        - decides when and where to pass
        +                                                           +
  Player B: OPERATOR                                      Player A: OPERATOR
  - controls devices ON BOARD A                           - controls devices ON BOARD B
  - opens/closes routes, saves, sets traps                - opens/closes routes, saves, sets traps
        │                                                           │
        └─────────────────── ball crosses a tube ───────────────────┘
```

Both players are always looking at the same board — the one with the ball. Roles are
implicit in ball position; there is no role-select UI and no mode switch.

## 5. The link

**DECIDED:** Boards are connected by tubes. A ball entering a tube on one board emerges at
a defined entry point on the other.

- **Multiple exits, multiple entries.** Each board has several tube mouths; each maps to a
  different arrival point on the partner board. Choosing which tube to shoot is choosing
  how hard your partner's next ten seconds are.
- **The pass carries state.** A clean ramp shot arrives controllable; a desperate flail
  arrives fast. A bad pass is a real thing you can do to your friend.

  **As built.** The tube carries speed. During transit the sender uses the flipper
  controls to aim the launch relative to the receiving board’s entry direction.
  The original heading and spin are discarded.

  **Planned.** A pass can also carry magic or cargo (§11). The sender who lit the
  ball can aim it toward the first torch and call the shot to the receiver.
- **Transit is visible and takes time.** Tune the roughly 800 ms crossing around
  how long players need to read the arrival, aim and swap roles.
- **Players choose when to pass.** Completing a ritual can require a crossing.
  Give the sender a reason to linger, such as gathering another ingredient, and
  a reason to leave now, such as a flame that's about to go out.

**OPEN:** How many tubes per board? Are any one-way? Proposal: 3 per board, all one-way,
so the topology is a directed cycle and "can I even get back?" is a real question.

## 6. The operator

The ball-less player acts on the *active* board. This is what makes one ball work.

### 6.1 Local timing and readable actions **DECIDED**

Design for two people sharing a screen. Online latency no longer sets the timing
of a save, shot or pass. This supersedes the networking assumptions in
`technical-choices.md` §6 and earlier prototype notes.

Keep held actions like raising a post, opening a gate or charging a magnet.
Precise actions are welcome too. The operator can spring a trap as a creature
crosses it or fire a ballista between bounces. Give the flipper player enough
information to plan around the action. Show the armed trap, the ballista’s aim
and the path a bolt will cross before the operator fires.

### 6.2 Every operator action is a trade **DECIDED**

If opening the gate is always correct, the operator is a button-presser. Each device
should give and take:

- The gate that opens the jackpot ramp **closes the safe return lane.**
- The magnet that saves the ball **kills the combo timer.**
- The wall that guards the outlane **blocks a scoring shot.**
- Raising the paddle **opens the lane underneath it.**

This is what forces the talking. The operator has to announce, and the flipper has to trust.

**OPEN:** Do operator actions cost a resource? Proposal for v1: per-device cooldowns, no
shared meter. Simpler to read, and the trade-offs above already provide the restraint.
*Answered for one device — see §6.3, which is on a cooldown and nothing else is.*

### 6.3 The outlane guard, as built **PROVISIONAL (2026-09-06)**

The third bullet above, built. Each board has **one** barrier across the mouth of an
outlane, and it is on the left lane or the right lane, never both. The operator switches
it with **either flipper button** — the two controls their role otherwise leaves them
nothing to do with — and the swap takes `GUARD_TRAVEL` (300ms), during which *neither*
lane is sealed.

It bumps rather than blocks: restitution 1.30, tilted inward-and-down, so a ball that was
about to be lost is thrown back across the playfield and scores `SCORE_GUARD`. A guard
that merely stopped the ball would hand it straight back to the same drain.

**It is good for one save per ball.** The contact spends it: the bar retracts and both
outlanes are live for `GUARD_COOLDOWN` (30s) before it comes back. The cooldown is longer
than a ball lives (5–15s) *on purpose* — that is what makes it one save and not a lane the
operator opens and closes at will — and it **clears the moment the ball is lost**, on both
boards, so the ball that pays for a save is the ball that spent it. Charging a save near
the end of one ball against the start of the next two would be a cost the player who spent
it does not pay.

A **rescue** (§8) does not clear it: the ball was never lost, so it keeps the rally *and*
keeps the guard spent. You do not get a fresh save for nearly dropping it. Neither does a
pass — a crossing is not a ball loss, and the cooldown follows the board across the rally.

This is the §6.2 OPEN question above, answered for this one device. The side stays
switchable while it recharges, because choosing where the next save happens is the only
decision left; the board draws an empty outline filling on that lane so the choice is
visible before it matters.

Measured (`tests/probe_guard.lua`), 40 balls dropped into each lane:

```
  lane                escaped   drained   parked   guard hits/ball
  guarded                  40         0        0              1.00
  unguarded                 5        34        0              0.00
```

One contact per save, no rattling, and nothing ever parks in the lane. The trade is
real: guarding one side leaves the other at ~86% drain, and a spent guard leaves *both*
sides at that number until it recharges.

The **side is a genuine decision**, which is the part that was not designed. Whole-board
random play, 96 balls a cell, drains/s:

```
  board       ball from      guard left   guard right   no guard
  Foundry     the plunger        0.0755        0.0766     0.0951
  Foundry     the tube           0.0860        0.0680     0.0761
  Glasshouse  the plunger        0.0537        0.1619     0.1792
  Glasshouse  the tube           0.1267        0.1142     0.1270
```

No board has a side that is right in both columns, so the operator has to know both the
board and where the ball came in. Glasshouse's enormous plunger-column bias is mostly an
artifact of its plunger sitting a ball's width from the left lane, which is why the two
starts are reported separately and not averaged.

**What the cooldown costs**, same runs with and without the rule. `armed` is the share of
ball time the bar was actually in its lane:

```
  board       ball from      guard   armed   drains/s   if it never ran out
  Foundry     the plunger     left     85%     0.0812                0.0816
  Foundry     the plunger     right    81%     0.0770                0.0671
  Foundry     the tube        left     87%     0.0857                0.0884
  Foundry     the tube        right    80%     0.0858                0.0779
  Glasshouse  the plunger     left      7%     0.1156                0.0994
  Glasshouse  the plunger     right    93%     0.1764                0.1754
  Glasshouse  the tube        left     89%     0.1197                0.1326
  Glasshouse  the tube        right    90%     0.1210                0.0985
```

30s against a 5–15s ball reads like a device that is absent most of the time. Measured, it
is armed **80–93%** of ball time under random play, because the bar is only spent when a
ball actually goes down the lane it is standing in — uncommon — and because the loss reset
hands it back with every new ball. It is one save you have to time, not a device that
disappears. (Without the reset the same runs measure 61–76%, so the reset is worth roughly
a fifth of the guard's presence.)

The 7% cell is the exception, and it is the plunger again: Glasshouse serves a ball's
width from its left lane, and the served ball drops straight back into it. That guard is
spent inside the first second of nearly every ball, which is also why the loss reset does
nothing for it — it just gets spent again immediately. It is still a genuine save (0.1792
→ 0.1156 drains/s), but it is a save the board makes for you rather than one the operator
places.

**OPEN, and now sharper.** Glasshouse's outlanes are barely where a tube-arrival dies, and
its plunger eats the left guard before the ball is properly in play — the one thing the
loss reset cannot help, because the spend happens on the new ball too. Either the guard
moves on that board, the plunger does, or Glasshouse is simply not a board the guard is
for.

## 7. Boards **DECIDED**

The two boards are **different, and interconnected by state**. Not mirrors.

- Each player has a home board they'll learn deeply. Passing means handing the ball to the
  person whose board suits what you're trying to do.
- **Cross-board state:** completing something on board A arms something on board B. You
  play A to prepare B, then pass and cash in — which arms A again.
- **The dormant board keeps its state.** Your unlocks sit there waiting. Arriving on a
  board you prepared should feel like coming home to something.
- The dormant board is shown as a small panel that lights up when cross-board state
  changes, so you always know what you've built up over there.

### Planned board identities

| Home board | Job during the run | Prototype starting point |
|---|---|---|
| Forest (A) | Explore different areas, fight enemies and gather ingredients or enchanted items. | Foundry’s chaotic bumper field and workshop |
| Lab (B) | Perform rituals, enchant the ball for return trips and contain mishaps. | Glasshouse’s precision targets, lanes and magnet |

The Forest changes **where** you play. The Lab is one familiar ritual site that
changes **as a consequence of what you do**. A completed ritual might raise a
new ramp or build a kickback. A failed one might tear holes in the floor.
Try keeping the lower third consistent across Forest areas so players know how
to recover a bad bounce while learning the new upper field.

### Prototype measurements

The names and measurements below describe the existing layouts. The proposed
Forest and Lab encounters in §11 still need playtesting.

**Foundry is where a rally survives. Glasshouse is where it pays.**

> **Current, 2026-09-24** (Glasshouse v4, `docs/glasshouse.md`; `probe_identity`, 12 seeds):
>
> | | Foundry | Glasshouse |
> |---|---|---|
> | Content | 3-bumper arena, workshop loop, 3-target Forge | 3 drop-target Vault, 3-target Gallery, S-U-N lanes with lane change, skyway |
> | Operator devices | post, workshop gate, guard | post, **magnet**, guard |
> | Drain gap | 26.9px | 35.9px |
> | Mean ball life | 8.50s | 7.46s |
> | Drains per second | 0.067 | 0.075 |
> | Points per second | 45 | 244 |
>
> Glasshouse still pays ~5x and still drains faster, but by ~12% rather than 2.3x.
> The gap sweep showed the gap is not what sets the drain rate. The table below and
> the text after it are the 2026-09-06 measurements, kept for history.

| | Foundry | Glasshouse |
|---|---|---|
| Character | chaotic, forgiving, cheap | clean, precise, expensive |
| Content | a five-bumper nest across the top | two target banks, four standups |
| Drain gap | 27.6px | 43.6px |
| Mean ball life | 10.76s | 5.40s |
| Drains per second | 0.0666 | 0.1543 |
| Pass rate from a swept flip | 50% | 50% |
| Pass rate from a *received* ball | 32% | 62% |
| **Points per second** | **14** | **242** |

That puts §6.2's trade — "the safe thing for me or the good thing for you" — one level
up, onto the pass itself: do I keep the rally alive, or send it somewhere it can
actually score? And because §9 makes a hot rally worth more, the temptation to cash in
on Glasshouse grows at exactly the rate the cost of losing it does.

Glasshouse pays roughly 17× per second of ball time and kills the ball 2.3× as fast.
Neither number was chosen; both fell out of giving each board content its own shape can
actually deliver to the ball.

> **Re-measured 2026-09-06 on the boards-v2 layout** (448×960, outlanes, slingshots,
> short ramps — see `docs/boards-v2.md`). The two boards diverged, which is the point:
> Glasshouse used to drain only 7% faster than Foundry despite a 16px wider flipper
> gap, so the identity was a claim more than a fact. It now drains 2.3× faster.
>
> Foundry barely moved (12.19s → 10.76s a ball) and is actually *safer* per second
> than before despite gaining two outlanes, because its bumper nest keeps the ball up
> the board. Glasshouse lost nearly half its ball life, 9.86s → 5.40s: a wider flipper
> gap also means a longer unguarded run down each side, so outlanes cost it far more.
>
> Whether 5.40s a ball is *too* short is open, and the knob is outlane width.
> `docs/boards-v2.md` §8 flags it as the first thing to tune.
>
> The points-per-second figures moved partly because `probe_identity` was wrong: it
> treated every target on a board as one bank and cleared the lit set at the start of
> each ball, where `core/state.lua` completes per bank and keeps lit state for the
> life of the match. Accurate while Glasshouse had two targets in one bank, silently
> wrong the moment it had four in two — it reported one completion where the rules
> produce twenty-one. Fixed, and this table is measured after the fix.

**Was open underneath this, and is now partly answered:** the two boards differ in what
they are *for*, and as of boards-v2 also in how they are *played* — Foundry's pass is
the left flipper's shot and Glasshouse's is the right flipper's, and the reach maps put
Foundry's traffic up the left orbit against Glasshouse's down the middle-left. What is
still missing is a *skill* one board rewards and the other punishes.

### 7.1 The cross-board loop, as built **PROVISIONAL (2026-09-06)**

The §7 hook, concretely:

```
  Foundry bumpers  ──charge──▶  Glasshouse vault
        ▲                              │
        │                          clear it
     lit x5                            │
        └──────────arms────────────────┘
```

1. **Grind Foundry.** Each bumper hit charges Glasshouse's vault, up to ×10. At the
   measured 0.6 hits/s that fills in ~17 seconds.
2. **Pass.** Past the cap, Foundry pays only its own 24 points/s — the cap is what
   gives players a reason to pass now while leaving the timing up to them (§5).
3. **Clear the vault.** The bank bonus is multiplied by everything Foundry built, so a
   full vault pays many times a cold one.
4. **Which arms Foundry again** — its bumpers light for 12 hits at ×5, and those hits
   recharge the vault. The loop closes.

Neither board can run this alone, which is what makes the pass structural rather than
optional. The wiring lives in the board data (`links`), not in the rules, so a new
cross-board relationship is a table entry rather than a branch — and `core/validate.lua`
rejects a link naming a board, meter or target that does not exist, because a typo here
would be a mechanic that silently never fires.

## 8. Failure and rescue **DECIDED**

- **Shared ball pool.** The baseline gives both players one pool of lives. Pinball is random enough that
  per-player lives just manufacture blame.
- **Purgatory rescue.** A ball that drains doesn't die immediately — it enters a brief
  purgatory, and the *partner* can rescue it back into play by hitting a save shot within a
  few seconds. My mistake becomes your chance to be a hero, which is the best feeling co-op
  can produce.

**PROVISIONAL (2026-09-06):** Rescue window length, and whether the rescue is on the
drained board or the partner board. **Built as: 1.9s, on the drained board, using the
post the operator already has.**

- **The post is the rescue.** No new device and no new binding: the operator raises the
  same post they use to guard. It cannot have been up already — a raised post stops
  100% of drains, so if the ball drained, the post was down. Reaching for it is
  therefore always a real action taken inside the window.
- **1.9s**, which has to clear the post's own 0.26s of travel with room to spare or the
  rescue is a reflex test rather than the decision §8 describes.
- **The rally survives.** Relay count, rally score and the drain counter are all
  untouched until the window actually expires. That is the point: what the two of them
  built is not thrown away by one bad bounce.
- **It costs every vault charge on both boards** (§7.1). Without a cost, rescuing is
  always correct and the operator is a button-presser again (§6.2). With one, the
  question is live and has to be answered in under two seconds while being shouted at:
  *keep the rally, or keep the preparation?*

**As built**, a failed rescue simply re-serves. Team lives still need implementing.
**OPEN** — How many losses should end a run? A proposed alternative is shared
sanity. Drains, dead familiars and botched rituals could lower it, with spontaneous
hauntings at low sanity. Decide what a rescue costs once players can carry magic,
and which ingredients and completed ritual steps survive a drain.

## 9. Scoring

The multiplier lives on **passing**, not on shots. **DECIDED**

- **Relay heat. BUILT 2026-09-06.** A ball relayed back and forth without draining gets
  hotter with each crossing — worth more, and moving faster. The multiplier *is* the
  crossing count, so ×7 means "we have passed seven times without dropping it": a
  ten-crossing rally is worth 55,000 against 10,000 for the same ten passes spread over
  ten drains, 5.5×. "Moving faster" is a separate and much gentler curve, +5% arrival
  speed per crossing to +55%, because speed is a difficulty knob and a tunneling risk
  where score is free.
- **Simultaneity objectives** for the big jackpots: both boards holding a state at once,
  or matching shots within a window. Shots you cannot make alone. **Not built.**
- **Home-grind lines. BUILT, as the vault cap.** Foundry's bumpers charge Glasshouse's
  vault (§7.1) at ~0.6 hits/s to a ceiling of ×10, so staying home pays for about 17
  seconds and then stops. Only a pass lets the team collect the vault bonus (§5).

**DECIDED** — Rituals advance the run and defeating the demon wins it. Score
rewards skill along the way. **OPEN** — Use it for an end-of-run rating, let
players spend it on preparations, or keep it as a separate record?

The existing multiplier was tuned for endless play. Revisit the 5.5× example
above once the team has a finite loss budget. Keep relay heat visually distinct
from a magical flame so players can tell whether a ball can light a torch.

## 10. Presentation

All four are **built as of 2026-09-06**; the notes say how.

- **One shared camera on the active board.** Because both players are always attending to
  the same board, we need no split screen and make no compromise on framing. This falls out
  of the one-ball decision and is a large part of why it's the right call.
- **Dormant board as a live side panel**, small, with change highlights. The panel
  outlines itself when its cross-board state moves (§7.1), so a charge landing on the
  board nobody is watching is visible on that board.
- **Tube transit gets its own beat** — both boards pull back, the ball arcs between them
  leaving a wake, and rings collapse onto the entry point it is heading for. The HUD
  stays up throughout, which it did not originally: hiding it was what made the beat
  read as dead air, since the sender can aim the launch during the crossing.
- **Audio does the warning work.** Thirteen synthesized voices, no asset files. Incoming
  ball, operator devices arming, the purgatory window, and relay heat pitching the whole
  kit up as the rally gets hotter. The drain sound deliberately does not play when the
  ball crosses the line — the ball may still be rescued, and saying otherwise would be
  a lie told 1.9 seconds early.

## 11. The summoning run

**DECIDED** — The team works through a series of rituals, summons the demon
and fights it together. Both boards contribute throughout.

**In Warp.** The circle opens Moonfen, where the wraith guards the route to
Thorn Hollow. Defeating the widow opens the Lab breach. Sealing the breach
summons the Hollow King. A timed operator ward and a rising flipper shot
are required for each wound. The shared approach to the flippers stays
familiar across clearings while the upper shot layouts change. Players can
return to any unlocked clearing.

The encounters below
are design proposals. Their order, number and exact rules are open.

### 11.1 How a run could unfold

1. **Light the circle.** Learn to bring fire from the Forest to the Lab.
2. **Reach deeper woods.** Use a Lab enchantment to clear a path. Find a
   creature in the newly opened area and capture it back at the ritual site.
3. **Contain the breach.** Something reaches through before the summoning is
   complete. Repair the Lab and finish the circle.
4. **Defeat the demon.** Use the connections between the boards one last time.

This is one possible sequence. A grimoire could show the current recipe, what
the team has gathered and the next useful shot on either board. Later runs could
offer a choice of recipes based on the ingredients found. If recipes or drops
vary, always leave a reachable way to finish the summoning.

### 11.2 Encounters

#### Fire and torches

Ignite the ball in the Forest. Pass it while burning and strike the Lab torches
with it. Each lit torch marks progress around the circle. The sender aims the
arrival and then operates the Lab devices while the receiver takes the shot.

Try the basic handoff first. Later, the flame could fade with time or impacts,
rain could put it out in certain areas, or a ritual could specify a lighting
order. Make the remaining flame and next valid torch visible to both players.

#### A living familiar

An action in the Forest makes a creature appear in the Lab. The flipper player
keeps the ball away from it while the operator hits a switch at the instant
the creature crosses a trap. Ball strikes injure it and repeated hits kill it.
Show its health and the trap’s capture zone.

One variation lets a risky hit herd it toward the trap. A live familiar could
guard an outlane. If it dies, its bones could power a weaker ritual or trigger
a mishap, giving the team a way forward.

#### Exploring the Forest

Different areas have their own ingredients, routes and dangers. Show the next
blocked path and what would open it. Clearing an area can reveal a new ritual
step, a deeper clearing or an item to bring home. Keep cleared paths visible
when the ball returns from the Lab.

#### Hunting with an enchanted ball

The Lab empowers the ball against enemies in the Forest. Pass it back, strike
the enemies and clear the whole group to unlock the next area or ritual step.
For example, silver could hurt undead creatures. A ghost ball could pass through
veil walls to reach a hidden path. Give each form a distinct appearance that
survives the crossing.

#### Holding the line

Some monsters shrug off ball strikes and slam the ball back down the board.
If they drive it past the defenders, the team falls back to the previous
Forest area. The flipper player fights to hold ground while the operator aims
and fires a mounted turret or ballista to kill the attackers.

An optional twist lets bolts knock the ball off course too. Try it only if
players can read the line of fire and call out “firing left!” in time.

#### A ritual goes wrong

Holes open across the Lab floor and tentacles reach through. Shoot the
tentacles to seal the holes and repair the ritual. This could be a story
beat every team sees, or a consequence of a mistake such as losing the
familiar or lighting torches out of order.

A hole could act as a temporary drain, or a tentacle could seize the ball
until the operator frees it. Show which danger each hole presents. Decide
how much of the interrupted ritual the team keeps after sealing the breach.

### 11.3 The summoning and the fight

Each ritual brings the demon closer. Eyes open in the Lab, candles gutter
and walls begin to move by themselves. One possible final ritual has players
shoot lanes at the points of a pentagram and trace its lines with orbit shots.
The completed sigil opens the circle.

**Proposed fight.** The demon’s body rises in the Lab while its hands tear
through the Forest. Hit a hand to expose a weak point in the Lab, then pass
to strike it. The operator can raise a shield against a telegraphed attack
or open a route to the weak point. Both boards show the same health bar.
At zero health the demon falls and the team wins.

A simpler variant has the wounded demon flee through the tube. Chase it
across the boards while it blocks lanes, moves walls or briefly freezes a
flipper. A later multiball finale could show both boards side by side with
both players flipping at once. That temporarily removes the operator role
and sits outside v1.

### 11.4 Other ideas to revisit

- **Cargo.** Carry a cooling ember, deliver shards or protect a fragile glass
  ball that shatters on a fast arrival. Let players see the risk before passing.
- **Living boards.** Seedlings grow into bumpers or harvestable targets and can
  overgrow lanes. A furnace could overheat until the team vents it by passing.
  Moon phases could change which ingredients appear or when the circle opens.
  Avoid making players wait through a phase with nothing useful to shoot.
- **New tools.** Rituals could unlock a magnet, gate or kickback during the run.
  A bestiary of captured creatures could persist between runs after v1.
- **Bonus stages and upper floors.** Between rituals one player could flip while
  the other steers a moving goal. An upper playfield could drop a drained ball
  back to the floor below, like losing ground in the Forest.

The original references were *Sonic Spinball* for objectives opening a boss,
*Pokémon Pinball* for catching creatures, travel and ball upgrades, and
*Kirby’s Pinball Land* for stacked playfields and recoverable falls.

## 12. Non-goals for v1

- Online play and network timing requirements
- More than 2 players
- Multiball
- Roguelite / meta progression
- Table editor
- Tilt / nudge mechanics — **OPEN** whether these exist at all, and who owns them

## 13. Open questions, consolidated

1. **Settled** — Forest and Lab (§7). Which areas and layout changes come first?
2. **Settled** — A run ends with the demon fight (§11). How many rituals, how long
   should a run take, and what ends a failed attempt (§8)?
3. Tube count and directionality
4. Operator resource model — cooldowns only, or a meter?
5. ~~Rescue window mechanics~~ **PROVISIONAL, see §8**
6. Does nudge/tilt exist, and is it an operator power?
7. Which failures cause a breach and which simply cost an ingredient?
8. What does score buy or measure in a completed run (§9)?

## 14. Prototypes

### Next playable ritual — proposed

Start with fire and torches on the existing two boards. Give the Forest a
clearly marked ignition shot and the Lab a small set of torch targets.
Show the flame through transit and lit torches on the dormant panel. For
the first test, let torches stay lit across passes and drains, allow any
order and leave the flame untimed. Completing the set should visibly finish
the ritual.

Check whether both players can tell who needs to do what next, whether the
sender’s aim matters, and whether the operator can help after arrival.
Measure ignition, successful deliveries, passes per completion and completion
time over multiple seeds. Playtest with a pair before adding time pressure.

### Original rally prototype

Build the smallest thing that answers *"does the rally feel good?"*:

- Two crude boards, one ball, one screen, two keyboards/gamepads
- One tube each way, working transit animation
- Two operator devices per board (one gate, one paddle) with real trade-offs
- No scoring, no modes, no cross-board unlocks

If the rally is fun and the tube transit reads clearly, everything else in this document is
worth building. If it isn't, nothing else saves it.
