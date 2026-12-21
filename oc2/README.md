# Account and goal preview

This milestone answers one question. What prerequisite or reachable permanent Mastery tier should the account review next?

The [bundle](../dist/OC.lua) returns a function accepting a Config table. The [self-contained version](../dist/OC.local.lua) embeds that same distribution. Both start idle. There is no live-action mode, automated movement, spending, free claim, ticket use or gameplay adapter. No profile data is exported or persisted.

## Offline checks

With Node, the existing Luau CLI tools in `.tools/luau`, and the complete release history available, run these from the repository root.

```sh
node scripts/build.mjs
node scripts/test.mjs
node scripts/preview-report.mjs
```

The last command writes `.test-output/OC-2-Preview.html` from the three synthetic test results. The HTML compares the decisions. It is independent of Roblox rendering. For a focused iteration, `node scripts/test-preview.mjs` runs the new suite alone.

| Example | Expected recommendation |
| --- | --- |
| Fresh, no Outer Space | Reach Outer Space. Re-evaluate the first tier when access arrives. |
| Returning, 42,000 Gems with 2,000 protected | Fund Shops tier 1. The example price is 50,000 Gems, leaving a 10,000 Gem gap. |
| Incomplete, no Shops level | State which field is unavailable and hold the paid world. Other independently verified tiers can still be reviewed. |

## MS02 offline Mastery progression

Run `node scripts/test-progression.mjs` after the build. The full suite includes it. Two runs must produce the same decision trace in `.test-output/MS02-trace.txt`. The test uses the preview constructor, its existing Brain and scheduler, and synthetic account changes. Neither the sequence nor its simulation input ships in either distribution.

The returning fixture starts with 42,000 Gems and protects 2,000. A synthetic Shops tier costs 50,000, so the gap is 10,000. At 52,000 the test records one simulated decision. It supplies the resulting snapshots separately. Only the expected debit plus the matching tier or a distinct new effect confirms the result. The next eligible goal in the example is Buffs tier 3. All amounts are test data.

Read **Planner proposal** separately from **Accepted next goal** in the trace. An early tier update can produce a world proposal while the debit is missing. The sequence holds that proposal. A debit arriving first can leave independent funding advice available without retrying the upgrade. The in-memory test record survives Pause and Stop within the scenario. It makes no claim about persistent storage, real account changes or server receipts.

## Preview controls

An example of the supported preferences follows. The two modes share the same access checks. Leaving the goal list empty selects Full Auto.

```lua
local Config = {
    GENERAL_SETTINGS = { PREVIEW_ONLY = true, FULL_AUTO = true, AUTO_START = false },
    BRAIN_SETTINGS = { PREFERRED_GOALS = { "Farming", "Mastery", "World Unlock" } },
    MASTERY_SETTINGS = { PREFERRED_BRANCHES = { "Pets", "Buffs", "Shops", "Rifts", "Minigames" } },
    BUDGET_SETTINGS = { MINIMUM_BALANCES = { Gems = 2000 } },
}
```

Start reads the current account. Refresh checks again. Pause freezes the displayed snapshot. Resume reads new data. Stop clears the preview and disconnects its subscriptions. Close releases the panel and scheduler. The controller also provides `GetPreview()`, `SetFullAuto(boolean)` and `Destroy()`.

The picker switches between automatic ranking and an ordered list supplied in Config. Mastery and Progression review reachable tiers, Farming prioritizes funding a known tier, and World Unlock remains behind the permanent Mastery check. Unavailable priorities retain their position. No profile storage or further activities are implemented. Missing progress stays unknown. No income sample means no ETA. Displayed prices and spending limits support planning only. The preview cannot establish an actual remaining allowance, eligibility on the server or a successful purchase.

## Reading the Rifts estimate

When the Rifts level is absent from an otherwise populated account, the preview can show a first-tier estimate. It checks the received upgrade list against other earned Mastery tiers, rules out existing Rift effects and reads the first offer from the current catalog. Missing or conflicting evidence leaves the warning in place.

The account snapshot still says **Rifts unknown** because no numerical level was received. Full Auto favors verified tiers. With Farming first, an unfunded Rifts estimate can appear when no verified funding gap takes precedence. The estimate never counts as completion or clears a paid world. Refresh after any account change.

## Source boundaries

`scripts/preview-bundle.mjs` links selected methods of the existing account reader, GameKnowledge and OCBrain, together with TaskScheduler and MasteryPolicy. The controller schedules a read on demand and groups account updates. Definitions and LocalData are read from the client only when started. Receipt verification is outside this milestone.

The unchanged OC 1.0 production source, prior examples and tests remain in their original directories. The legacy runner uses a separate ignored local checkout of `7284f78` so its exact artifact comparisons are meaningful. Its first run needs Git local clone access. No online testing is involved.
