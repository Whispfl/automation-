# OC 2.0 · Read-only account and goal preview

This branch builds [Milestone 1](oc2/README.md). Its two distribution files contain only the preview. They start idle, show a recommendation and cannot run gameplay tasks. The archived OC 1.0 material below describes the previous branch and its original test boundaries. No previous action approvals carry forward.

## Historical OC 1.0 release notes

[Remote wheel trial](docs/PHASE5-WHEEL-SPIN-REMOTE.md), build **c43d84fc5121**, permits an initialized native spin with its UI closed and without approaching the wheel. No UI opening or teleport is added. All previous releases remain pinned; server acceptance from afar awaits the owner's one authorized ticket trial. The [complete remote preflight](examples/Phase5WheelSpinRemoteDisabled.luau) remains read-only with spin permission OFF. Future concurrent farming must preserve honest currency-reward attribution.

Current repository: **[Whispfl/automation-](https://github.com/Whispfl/automation-)**, development branch **codex/phase4-test-b**. The trailing hyphen is part of the repository name.

Development follows the permanent [Action-First Development Policy](AGENTS.md#action-first-development-policy) for all current and future OC phases: Build → Offline verification → Publish → Owner live test → Fix observed failures → Move forward. Existing authorization and owner-test gates remain in force.

[Native one-spin candidate](docs/PHASE5-WHEEL-SPIN.md), build **646b0df72fed**, reuses the game's Spin callback, animation and guarded queue settlement. One charged allowance, captured native pool index, actual ticket debit and matching received reward are required; uncertainty never retries. [The full disabled preflight loader](examples/Phase5WheelSpinDisabled.luau) keeps every action OFF and controls STOPPED. Compilation, all 684 baseline regressions, historical gates and 247 new wheel checks pass. A real spin still requires separate owner authorization. AGENTS.md now grants standing source-edit approval within explicitly requested features, while live consumption/spending stays separately gated.

[Free wheel-ticket candidate](docs/PHASE5-FREE-WHEEL-TICKET.md), build **668d0af6f157**, adds one account-authorized, charged-before-dispatch `ClaimFreeWheelSpin` attempt through the existing reward coordinator/scheduler. Receipt requires both a renewed future deadline and canonical ticket-stock increase; incomplete, interrupted or ambiguous operations retain the shared barrier without retry. The owner ran one separately authorized trial and confirmed stock increased from 1 to 2 and the timer reset; the automatic receipt remained unconfirmed. [The complete disabled loader](examples/Phase5FreeWheelTicketDisabled.luau) keeps controls STOPPED, every gameplay action OFF, account authorization zero and owner idle confirmation false. Official compilation, 684 baseline + 90 Mastery + 102 reward + 100 wheel-ticket cases PASS. Another claim is not authorized. Earlier releases and teleport behavior are preserved.

The new [reward intelligence](docs/PHASE5-REWARDS-READ-ONLY.md) separates free due/claimed rewards, paid World Rewards, quests, chest timers, consumable stock and pending/unknown facts. It preserves permanent Mastery priority and every existing method. [Phase5RewardsReadOnly.luau](examples/Phase5RewardsReadOnly.luau) is the current complete pinned read-only loader; controls remain STOPPED and all gameplay actions/spending are OFF. Use `OC:GetRewardPlan()` or `OC:PrintRewardPlan()` for reports. No new gameplay test is requested.

The new [Mastery component](docs/PHASE5-MASTERY-READ-ONLY.md) reports native sequential tiers, eligibility evidence, prices, explicit reserves, remaining currency packages and Mastery-first recommendations. It uses the existing GameKnowledge, account reader and OCBrain; all existing methods and gameplay behavior are preserved. Qualified stationary income informs conditional funding ETA, never invented Mastery earnings.

[Phase5MasteryReadOnly.luau](examples/Phase5MasteryReadOnly.luau) is the complete pinned read-only loader: controls stay STOPPED, all gameplay actions and spending are OFF. Reports are available with `OC:GetMasteryPlan()` or `OC:PrintMasteryPlan()`. Loading facts remain UNKNOWN until actual LocalData/native definitions are ready. No new gameplay test is requested.

The successful hatch, isolated direct movement and Mastery releases remain immutable. [Current Phase 4 acceptance](docs/PHASE4.md) keeps those milestones distinct from universal movement and full acceptance. Raw latest owner evidence remains local; public summaries are sanitized. Further reward authorization/receipt contracts remain separately scoped.

## Historical Phase 4 delivery notes

The following notes describe earlier releases. Their old retest instructions are superseded by the current Phase 4 status; do not repeat the successful teleport or hatch.

The owner tested build `a0ee412ac828`: initialization/account reads worked, but Common Egg's eleven observations produced zero accepted models and no approved destination. **No movement, hatch, spending or equipment change occurred.** The earlier `141b7608bedf` benchmark converged in 66 native comparisons at score 1,752. Earlier equipment acceptance and immutable release pins are preserved.

The [location investigation](docs/PHASE4-EGG-LOCATION-EVIDENCE.md) identifies a concrete bug: geometry used the nonnegative economic validator and rejected valid negative coordinates, including real Common originals and the native receiver. Signed geometry is fixed without changing economic validation. TRAVEL_ONLY now verifies source-associated originals against live world spawns/island pivots and LocalData access, chooses among verified physical placements, and retains the exact Instance. Paid hatching keeps the independent strict registration, prompt, range, inventory and spending gates. Generic/decor-only displays cannot establish a destination.

**Run only Test A — [Phase4TravelOnly.luau](examples/Phase4TravelOnly.luau):** MANUAL selects **Common Egg** for this focused retest; the matching `phase4-travel-...` pin loads one bounded physical travel attempt with zero hatch/spending/equipment/pickup actions. Center X/Z is tried first; actual support and full-avatar collision clearance decide the pose. Noncollidable visual overlap is permitted. Arrival requires stable real position, including proximity to the requested standing CFrame after direct assignment. Logs separate `PHYSICAL_TARGET_RESOLVED`, `DIRECT_POSITION_ATTEMPTED`, `PHYSICAL_ARRIVAL_OBSERVED` and the independently verified or unverified hatch interaction. The normal console reports one target with bounded candidates and material changes only; the 15-second summary retains real blockers. Use `OC:PrintEggLocations("Common Egg")` for expanded read-only details.

**Test B is held.** Its prepared example retains the historical `phase4-tests-141b7608bedf` pin; this delivery neither activates it nor changes its allowance. Wait for the owner's travel result before any hatch test.

The complete Test A Config and bundle use anonymous public raw URLs. Build, regression and public-byte checks are reported with publication. **Real movement/arrival is owner pending; Phase 4 remains open.** Both completed research libraries remain intact. The earlier [blocker fixes](docs/PHASE4-BLOCKER-FIXES.md) and [integration record](docs/PHASE4-INTEGRATION.md) retain their historical evidence; these travel instructions supersede their initial test scope.

## Preserved migration baseline

Migration preserved the existing ancestry, source/tests/configuration, both completed research libraries and build **005f77211830**. [examples/MigrationVerify.luau](examples/MigrationVerify.luau) remains the actions-OFF, zero-budget baseline pinned to `migration-005f77211830`. The owner's migration log confirmed correct initialization and actual Coins/Gems reads while idle. That observation does not verify the new Phase 4 travel/hatch behavior.

**[dist/OC.local.lua](dist/OC.local.lua)** still embeds the entire matching bundle and downloads no code. Its initial `TEST_MODE = "NONE"` leaves all actions OFF; the previously authorized A/B/C/D isolated presets remain available without being enabled by migration. [Local instructions and limitations](docs/LOCAL_FEATURES.md), [original delivery record](docs/LOCAL_FEATURES_DELIVERY.json), and [migration coverage/exclusions](docs/MIGRATION.md) preserve the existing evidence.

The owner reports **playtime auto-claim failure, awaiting investigation**; this Phase 4 task excludes that debugging. Owned-team success remains accepted; new hatch/travel acceptance, reward/anti-AFK verification and Phase 3 limitations remain open. Migration completed no development phase. Roblox Studio inspection for development remains strictly read-only.

The implementation and acceptance history below is retained. Current Notion phase gates and the owner's explicit instructions control any future work.

# Preserved implementation and owner acceptance record

Phase 4 development is authorized. The owner confirmed the owned-team equipment
milestone at commit `d64b6c8a303d43a2eedd9846dcbeb8c630c1a15b`, build
`90ce16e63ccd`: Test A showed correct lineups; Test B acknowledged all 12 commands,
retained team 1 and protected Shiny Ice Kitty, and reached the frozen seven-pet
membership with stack copies. Native score changed **117 -> 1586** (about 13.6x).
The owner also observed the in-game Coin multiplier enter the **1k** range.
Coins/Gems stayed unchanged during the equipment test, and one-time authorization
ended without repeated swaps. This verifies multiplier improvement, not a precise
Coins-per-minute rate. The optimizer and equipment adapter are preserved.

The current slice corrects hatch ROI to the **feasible owned-team benchmark**,
then ranks loaded eligible eggs for the real objective. Search bounds, unknown
owned records/native projections and unused Super units can block paid selection;
the optimizer does not claim a global optimum. Native client weights remain
conditional estimates, and server odds/variants/pity remain UNKNOWN. The Brain
passes its financially eligible model/destination to the existing travel manager,
which confirms stable native Prompt/Root range before hatch dispatch. Frozen
pre-hatch owned facts and actual received records establish reported usefulness;
an animation, spending or counter alone cannot establish the result.

[Phase 4 integration and owner checks](docs/PHASE4-INTEGRATION.md) describe AUTO
and MANUAL modes, fresh reserve/capacity guards, one scheduler handoff, interrupted
travel, result uncertainty and later equipment/pickup acceptance. The new first
Config enables one hatch only. Native auto-hatch must be inactive and native
auto-delete empty; OC does not change those settings. Pause preserves evidence
and budgets; Stop permanently ends this controller's one-hatch authorization.
An uncertain request is never retried. Reloading creates a new budget and must
not be used as an uncertain retry.

The earlier [EggAnalysis.luau](examples/EggAnalysis.luau) remains actions-OFF;
[HatchOnceTest.luau](examples/HatchOnceTest.luau) remains an inactive MANUAL
template. Their former equipped-baseline/manual-only delivery decisions are
annotated as superseded in [PHASE4.md](docs/PHASE4.md). `OC:PrintPetTeam()` and the
existing [analysis](examples/Pets.luau)/[equipment-only](examples/PetEquipTest.luau)
examples remain available. Do not repeat the accepted equipment test as a
prerequisite. No destructive inventory action or complete Phase 4 approval is
introduced.

Phase 1 and Phase 2's agreed stationary farming scope are owner-approved. Phase 3
is explicitly authorized; the owner confirmed all five Overworld discoveries through
actual AreasUnlocked updates in build 78b2a278c20d (approximately 41 seconds). Rejoin
persistence and actual world purchases remain pending. The owner also confirmed the
integrated discovery-skip -> actual world shortage -> Void travel -> credited stationary
farming handoff in build fdda549304a0. The approved baseline remains available
with [examples/Progression.luau](examples/Progression.luau)
and [Phase 3 evidence, controls and live checks](docs/PHASE3.md). Progression spending
and progression travel default OFF; the current Phase 3 example enables actual
world-cost shortage farming and native farming-island travel. It connects
sequential Overworld discovery through genuine UnlockHitboxes using the runtime's
optional `firetouchinterest` to the approved stationary collector. A world funding
batch stops new dispatches as soon as received balances satisfy its objective; an
affordable world waits with purchases disabled. Server-only validation rules remain
unknown, despite the owner's confirmed discovery acknowledgements.
No climbing, physics changes or movement fallback is added; correct LocalData flags
are mandatory, and a live rejoin test must establish persistence.

Phase 3 now reports measured funding rates, conditional time-to-afford and economic
bottlenecks, with native upgrade/selling recommendations that enable no actions.
Gate travel rechecks live affordability and authorization immediately before dispatch;
unsupported gate approach reports actual distance and retains the manual blocker.
See [economic findings, completion gaps and next test](docs/PHASE3-ECONOMICS.md).
The owner confirmed Pause/Resume/Stop and in-game economic diagnostics. Console
defaults to a compact summary about every 15 seconds, with immediate meaningful
events. Set DIAGNOSTIC_SETTINGS.ENABLE_DEBUG_LOGGING=true to restore detail under
the existing LOG_* flags. See [Phase 3 acceptance review](docs/PHASE3-ACCEPTANCE.md):
paid world unlocking, automatic gate approach and actual leave/rejoin persistence
remain open; no Phase 3 approval or scope deferral is inferred.

The existing Phase 2 configuration remains available below.
Stationary pickup requests now use the Flame reference's genuine-ID approach in
the existing Brain/scheduler. Only its pickup mechanism is used.

Run [examples/StationaryOnly.luau](examples/StationaryOnly.luau). The Brain's active
**Coins** requirement prefers **The Void**; **Gems** prefers **Zen**. OC checks actual
LocalData unlocks and uses native island teleportation in **The Overworld**, followed
by stable arrival. An unavailable preferred island permits only the other selected,
unlocked island, with an explicit limitation and a matching native currency pool.
[Loader.luau](examples/Loader.luau) and [PickupOnly.luau](examples/PickupOnly.luau)
contain the same complete goal-driven configuration. OC blowing, selling, exploration,
purchases and equipment changes are disabled for this currency run. With no verified
active resource need, OC waits; it does not invent a perpetual currency or bubble goal.

## Public loader

The example supplies an editable Config and this unauthenticated entry:

```lua
local OC = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Whispfl/automation-/migration-005f77211830/dist/OC.lua"
))()(Config)
```

The single dist/OC.lua returns an initializer accepting Config. Settings remain
centralized in OCConfig.luau with UPPER_SNAKE_CASE names. No tokens or headers are
required. shared.__OC_PHASE1_INSTANCE exposes controls and status; PrintAccount(100)
retains the Phase 1 account report.

## Continuous batches

- At most 32 real, classified Coins/Gems registry IDs per task, at least 50 ms
  between requests, then a confirmation window and one-second batch cooldown.
  Remaining IDs and new spawns continue in subsequent scheduled tasks.
- Fresh registry identity, current allowed island and actual LocalData unlocks
  are checked before each request. Chunker-only objects cannot fabricate IDs.
- Normally invoked IDs remain deduplicated while active. Only transport errors
  retry after backoff, at most twice per ID. Pause/Stop cancel the remaining batch.
  A genuine replacement Model or new native ID starts a fresh lifecycle.
- Distance and radius are logged, with no OC pickup distance limit. The native
  registry covers loaded pickups; OC does not force unloaded IDs into existence.
- No lifetime quota, expiry or permanent position invalidation. Old quota/time/
  drift settings are deprecated no-ops. Manual position changes permit continued
  farming once new eligible IDs are available.
- After successful dispatch, OC calls the actual native pickup Chunker's Remove,
  clears only the matching registry entry, and destroys that local visual Model.
  Failed dispatches retain their pickups. Cleanup failure holds further dispatches
  and retries cleanup with backoff; no hidden Model store is created.
- No walking, pathfinding, pickup repositioning or movement fallback. Native
  teleportation is for selected-island travel only. Already on the selected island
  means no repeated teleport; locked islands are never unlocked automatically.

STATIONARY_RESULT prints actual Coins/Gems gains, before/after balances, batch size,
processing/window times, visuals cleaned and matching-credit or inconclusive outcomes. Matching balance
increases are required for observed credit; invocation and disappearance never
establish collection success. Native collection and other rewards can contribute.
The owner confirms continuous stationary collection, cleanup and native island travel
at commit 2ac673d; the owner subsequently approved the goal-driven Phase 2 scope. Each batch
still verifies balances; individual server acceptance remains
unknown and the implementation does not assume all requests succeed.

See [test instructions and evidence limits](docs/STATIONARY_TEST.md).
[CombinedFarming.luau](examples/CombinedFarming.luau) is retained as a compatibility
filename and now supplies the same goal-driven configuration. Background blowing is
disabled even with older combined-mode settings. Full bubbles and measured bubble
income cannot select blowing or selling for a currency goal.

The reader recognizes already-received unfinished `LocalData.Quests.Tasks/Progress`
requirements through native `QuestUtil:GetRequirement`: Coins/Gems collection,
`Bubbles`, and `Sell`. It accepts or claims no quests. Bubble actions default off;
explicitly enabling their existing permission toggles still requires an active,
matching unfinished native bubble task at dispatch. Unsupported milestones or
prerequisites remain unknown and cannot trigger bubbles. Required native selling
retains the original farming island for return, including when that task finishes.

Studio tools are strictly read-only. Source inspection, offline tests and bundle
verification are not live gameplay verification. The owner-confirmed saved session
is Game; MCP cannot independently expose its actual PlaceId. See the
[ReplicatedStorage-first architecture](docs/ARCHITECTURE.md).

## Build and publication

```powershell
node scripts/build.mjs
node scripts/test.mjs
node scripts/verify-public.mjs
```

Tests compile source, examples and the function-returning bundle, retain Phase 1/2
regressions and check batching, currency evidence, deduplication, cancellation,
continuous new IDs and absence of pickup navigation. Publication compares raw main
and exact commit bytes with the rebuilt local bundle.
