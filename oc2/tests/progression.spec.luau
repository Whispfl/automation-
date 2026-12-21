-- Loaded after tests/runtime.luau and the real preview constructor in the CLI.
local checks, cases = 0, 0
local function eq(actual, expected, label)
	assert(actual == expected, label .. " expected " .. tostring(expected) .. ", got " .. tostring(actual))
	checks += 1
end

local Brain, Scheduler, Plan = moduleFor("OCBrain"), moduleFor("TaskScheduler"), moduleFor("PreviewPlan")
local newBrain, newScheduler, evaluate = Brain.new, Scheduler.new, Plan.evaluate
local brain, scheduler, last, corrupt
local api, journal, label
local brainCount, schedulerCount, evaluations, externalCalls = 0, 0, 0, 0
function Brain.new(...)
	brainCount += 1
	brain = newBrain(...)
	return brain
end
function Scheduler.new(...)
	schedulerCount += 1
	scheduler = newScheduler(...)
	return scheduler
end
function Plan.evaluate(owner, account, snapshot, custom)
	assert(owner == brain and scheduler.Active, "Planner bypassed the controller")
	if corrupt then corrupt(snapshot) end
	last = snapshot
	evaluations += 1
	return journal:evaluate(evaluate, owner, account, snapshot, custom)
end

-- The CLI has no Roblox connection. Fail even if an unexpected service access
-- or a lookup outside the four read-only fixture paths is swallowed by pcall.
local getService, child = game.GetService, node("").FindFirstChild
function game:GetService(name)
	if name ~= "Players" and name ~= "ReplicatedStorage" then
		externalCalls += 1
		error("Unexpected service")
	end
	return getService(self, name)
end
node("").FindFirstChild = function(self, name)
	if name ~= "Client" and name ~= "Shared" then
		externalCalls += 1
		error("Unexpected storage access")
	end
	return child(self, name)
end

local function returning()
	-- Keep the returning account unchanged. A further unfunded Buffs tier
	-- gives the planner a second permanent goal instead of a paid world.
	catalog.Upgrades.Buffs.Levels[3] = tier(75500)
	catalog.Upgrades.Shops.Levels[1].Upgrades = {{Type = "FixtureSale"}}
end

local function start(name, setup, configure)
	if api then
		api:Destroy()
		advance()
		eq(scheduler.Destroyed, true, "Old session closed")
	end
	reset()
	cases += 1
	label, journal, last, corrupt = name, Sequence.new(), nil, nil
	local config = {
		GENERAL_SETTINGS = {PREVIEW_ONLY = true},
		UI_SETTINGS = {ENABLED = false},
		BRAIN_SETTINGS = {PREFERRED_GOALS = {"Farming", "Mastery"}},
		MASTERY_SETTINGS = {PREFERRED_BRANCHES = {"Shops","Pets","Buffs","Rifts","Minigames"}},
		BUDGET_SETTINGS = {MINIMUM_BALANCES = {Gems = 2000}},
	}
	if setup then setup() end
	if configure then configure(config) end
	api = create(config)
	eq(create(config), api, "Duplicate constructor")
	api:Start()
	api:Start()
	advance()
	eq(brainCount, cases, "One Brain per case")
	eq(schedulerCount, cases, "One scheduler per case")
	eq(loads, 4, "Cached dependencies")
end

local function observe(expected, allowed)
	local view, state, pending = api:GetPreview()
	eq(state, "Running", "Active preview")
	eq(pending, false, "Completed read")
	assert(view and view.ReadOnly and view.ActionsEnabled == false and api.ReadOnly)
	local status = journal:observe(view, last, catalog.Upgrades, allowed)
	local p = journal.pending
	local levels = last and last.Upgrades.MasteryLevels
	local effects = {}
	for _, item in pairs(last.Upgrades.MasteryUpgrades or {}) do table.insert(effects, item.Type) end
	local facts = string.format("Gems=%s Shops=%s effects=%s", tostring(profile.Gems),
		tostring(levels and levels.Shops), #effects > 0 and table.concat(effects, ",") or "-")
	local expectedChange = p and string.format("%s %d%s, %s %d->%d",
		p.branch, p.tier, p.effect and " or new " .. p.effect or "", p.currency, p.before, p.after) or "-"
	print(label, facts, view.Goal, view.Currency or "-", view.Cost or "-", view.Shortfall or "-", status,
		expectedChange, journal.confirmed or "-", journal.independent or "-", journal.nextGoal or "-",
		journal.attempts, journal.advances)
	eq(status, expected, label)
	assert(journal.attempts <= 1 and journal.advances <= journal.attempts)
	if journal.pending then assert(journal.nextGoal == nil and journal.advances == 0) end
	return view
end

local function update(key, expected, allowed)
	local before = evaluations
	service.Changed:Fire(key)
	service.Changed:Fire(key)
	advance(0.41)
	eq(evaluations, before + 1, "Single replan for batched signals")
	return observe(expected, allowed)
end

local function fund()
	local first = observe("FUND", true)
	eq(first.Branch, "Shops", "First goal")
	eq(first.Tier, 1, "First tier")
	eq(first.Cost, 50000, "Fixture price")
	eq(first.Shortfall, 10000, "Gap above reserve")
	eq(journal.attempts, 0, "No early spending")
	profile.Gems = 52000
	local funded = update("Gems", "SIMULATED", true)
	eq(funded.Shortfall, 0, "Fully funded")
	eq(journal.pending.after, 2000, "Expected remainder")
	eq(profile.Gems, 52000, "Simulation did not write account data")
	eq(profile.MasteryLevels.Shops, 0, "Simulation did not write a tier")
end

print("Case", "Observed", "Planner proposal", "Currency", "Cost", "Gap", "Decision", "Expected while pending",
	"Proof", "Independent advice", "Accepted next goal", "Attempts", "Advances")
start("A", returning)
fund()
profile.Gems, profile.MasteryLevels.Shops = 2000, 1
local nextView = update("MasteryLevels", "VERIFIED", true)
eq(journal.confirmed, "tier", "Exact tier with debit")
eq(journal.nextGoal, "Buffs · Tier 3", "Second eligible goal")
eq(nextView.Currency, "Coins", "Independent currency")
eq(nextView.Shortfall, 67500, "Remaining Coins")
eq(nextView.GateHeld, true, "World held")
observe("SETTLED", true)
update("Gems", "SETTLED", true)
eq(journal.attempts, 1, "One simulated decision")
eq(journal.advances, 1, "One advance even on fresh duplicate")
eq(loads, 4, "Same reader cache")

start("B", function()
	profile.MasteryLevels = {Pets=0, Buffs=0, Shops=0, Rifts=0}
	profile.Coins, profile.Gems, profile.AreasUnlocked = 0, 0, {}
end)
eq(observe("ACCESS", true).Goal, "Reach Outer Space", "Access before tier")
profile.AreasUnlocked["Outer Space"] = true
local free = update("AreasUnlocked", "QUOTED", true)
eq(free.Branch, "Pets", "Fresh account replans")
eq(free.Cost, 0, "Free first tier")

start("C", function() profile.MasteryLevels.Shops = nil end)
local missing = observe("WAIT", true)
assert(missing.GateHeld and missing.Blocker:find("Shops progress"))
profile.MasteryLevels.Buffs = 1
eq(update("MasteryLevels", "QUOTED", true).Branch, "Buffs", "Independent tier available")

start("Permission off", returning)
observe("FUND")
profile.Gems = 52000
update("Gems", "BLOCKED", false)
update("Gems", "BLOCKED", nil)
eq(journal.attempts, 0, "No implied permission")
start("Spending off", function()
	profile.Gems, profile.MasteryLevels.Pets = 52000, 0
end, function(config)
	config.BUDGET_SETTINGS.SPENDING_LIMITS = {Gems = 0, Coins = 0}
end)
local alternative = observe("QUOTED", false)
eq(alternative.Branch, "Pets", "Independent free tier when spending is off")
eq(alternative.Cost, 0, "No paid alternative")
update("Gems", "BLOCKED", false)
eq(journal.attempts, 0, "Free still requires permission")
for _, limit in ipairs({"SPENDING_LIMITS", "DAILY_LIMITS", "ACTIVITY_CAPS", "MASTERY_BUDGET_BY_CURRENCY"}) do
	start(limit, returning, function(config)
		local cap = {Gems = 0}
		if limit == "ACTIVITY_CAPS" then config.BUDGET_SETTINGS.ACTIVITY_CAPS = {Mastery = cap}
		elseif limit == "MASTERY_BUDGET_BY_CURRENCY" then config.MASTERY_SETTINGS[limit] = cap
		else config.BUDGET_SETTINGS[limit] = cap end
	end)
	local independent = observe("FUND", true)
	eq(independent.Branch, "Buffs", "Cap permits independent goal")
	assert(independent.GateHeld and independent.Hold:find("spending limit"))
	profile.Gems = 52000
	update("Gems", "FUND", true)
	eq(journal.attempts, 0, "Gain does not lift cap")
end

start("Changed price", returning)
observe("FUND")
catalog.Upgrades.Shops.Levels[1].Cost.Amount = 49000
profile.Gems = 52000
update("Gems", "PRICE_CHANGED", true)
eq(journal.attempts, 0, "Reject changed quote even when cheaper")

start("Reserve boundary", returning)
observe("FUND")
profile.Gems = 51999
eq(update("Gems", "FUND", true).Shortfall, 1, "Last Gem remains protected")
eq(journal.attempts, 0, "Cannot dip into reserve")

start("Stale", returning)
observe("FUND")
profile.Gems = 52000
corrupt = function(snapshot) snapshot.ReadAt -= 11 end
eq(update("Gems", "HOLD", true).Kind, "WAIT", "Stale planner input")
eq(journal.attempts, 0, "No stale decision")

start("Access lost", returning)
observe("FUND")
profile.Gems, profile.AreasUnlocked = 52000, {}
update("AreasUnlocked", "ACCESS", true)
eq(journal.attempts, 0, "Access rechecked")

start("Debit first", returning)
fund()
profile.Gems = 2000
update("Gems", "PENDING", true)
eq(journal.independent, "Buffs · Tier 3", "Only independent funding advice while pending")
eq(#brain.Config.MASTERY_SETTINGS.IGNORED_BRANCHES, 0, "No leaked exclusions")
eq(brain.Config.MASTERY_SETTINGS.PREFERRED_BRANCHES[1], "Shops", "Priority order preserved")
observe("DUPLICATE", true)
update("Gems", "PENDING", true)
local before = reads
api:Pause()
service.Changed:Fire("Gems")
advance(20)
eq(reads, before, "No reads while paused")
api:Resume()
advance()
observe("PENDING", true)
api:Stop()
eq(api:GetPreview(), nil, "Stop releases view")
eq(scheduler:GetStatus().PendingCount, 0, "Stop releases queued work")
api:Start()
advance()
observe("PENDING", true)
eq(journal.attempts, 1, "No retry on restart")
profile.MasteryLevels.Shops = 1
update("MasteryLevels", "VERIFIED", true)
eq(journal.advances, 1, "Late tier resolves once")

start("Tier first")
fund()
profile.MasteryLevels.Shops = 1
local premature = update("MasteryLevels", "PENDING", true)
eq(premature.Kind, "WORLD", "Unfiltered planner sees completed tiers")
eq(journal.nextGoal, nil, "Missing debit prevents world advancement")
eq(journal.independent, nil, "No world detour during pending result")
profile.Gems = 2001
update("Gems", "PENDING", true)
profile.Gems = 2000
corrupt = function(snapshot) snapshot.Identity.UserId += 1 end
update("Gems", "PENDING", true)
corrupt = function(snapshot) snapshot.ReadAt -= 11 end
update("Gems", "PENDING", true)
eq(journal.advances, 0, "Wrong or stale evidence cannot settle")

start("Conflict", returning)
fund()
profile.Gems, profile.MasteryLevels.Buffs = 2000, 3
update("MasteryLevels", "PENDING", true)
profile.MasteryLevels.Shops = 1
catalog.Upgrades.Shops.Levels[1].Cost.Amount = 51000
update("MasteryLevels", "PENDING", true)
eq(journal.advances, 0, "Unrelated tier and conflicting terms cannot settle")

start("Account switch", returning)
fund()
local originalId = currentPlayer.UserId
currentPlayer.UserId += 1
profile.Gems, profile.MasteryLevels.Shops = 2000, 1
update("MasteryLevels", "PENDING", true)
eq(journal.advances, 0, "Another account cannot settle a receipt")
currentPlayer.UserId = originalId

start("Effect", returning)
fund()
profile.Gems = 2000
profile.MasteryLevels.Shops = nil
profile.MasteryUpgrades = {{Type="Unrelated"}}
update("MasteryUpgrades", "PENDING", true)
profile.MasteryUpgrades = {[2]={Type="FixtureSale"}}
update("MasteryUpgrades", "PENDING", true)
profile.MasteryUpgrades = {{Type="FixtureSale"}}
local effectView = update("MasteryUpgrades", "VERIFIED", true)
eq(journal.confirmed, "effect", "New distinct effect with debit")
assert(effectView.GateHeld and effectView.Progress:find("Shops unknown"))
eq(journal.nextGoal, "Buffs · Tier 3", "Independent next choice without inferring tier")

start("Old effect", function()
	returning()
	profile.MasteryUpgrades = {{Type="FixtureSale"}}
end)
fund()
profile.Gems, profile.MasteryLevels.Shops = 2000, nil
update("MasteryLevels", "PENDING", true)
eq(journal.advances, 0, "Pre-existing effect is not proof")

start("Shared effect", function()
	returning()
	catalog.Upgrades.Shops.Levels[1].Upgrades = {{Type="Storage"}}
end)
fund()
profile.Gems, profile.MasteryLevels.Shops = 2000, nil
profile.MasteryUpgrades = {{Type="Storage"}}
update("MasteryUpgrades", "PENDING", true)
eq(journal.advances, 0, "Non-unique effect is not proof")

start("Rifts estimate", function()
	profile.MasteryLevels.Rifts = nil
	profile.Coins, profile.Gems = 400000, 1000000
	profile.MasteryLevels.Shops = 1
	profile.MasteryUpgrades = {{Type="Storage"}}
	catalog.Upgrades.Pets.Levels[4] = tier(250000)
	catalog.Upgrades.Rifts.Levels[1].Upgrades = {{Type="UnlockRiftSummon"}}
end, function(config) config.GENERAL_SETTINGS.FULL_AUTO = false end)
local estimate = observe("HOLD", true)
eq(estimate.Kind, "ESTIMATE", "Farming priority gets estimate")
assert(estimate.GateHeld and estimate.Progress:find("Rifts unknown"))
api:SetFullAuto(true)
advance()
eq(observe("QUOTED", true).Branch, "Pets", "Full Auto prefers verified goal")
eq(journal.attempts, 0, "Estimate cannot spend")

start("Funded estimate", function()
	profile.MasteryLevels.Shops, profile.MasteryLevels.Rifts = 1, nil
	profile.MasteryUpgrades = {{Type="Storage"}}
	catalog.Upgrades.Rifts.Levels[1].Upgrades = {{Type="UnlockRiftSummon"}}
	profile.Gems = 5002000
end)
eq(observe("HOLD", true).Shortfall, 0, "Estimate can be funded")
local held = update("Gems", "HOLD", true)
eq(held.Kind, "ESTIMATE", "Estimate stays advisory")
eq(held.GateHeld, true, "Estimate cannot clear world")
eq(journal.attempts, 0, "No attempt on funded estimate")
api:Destroy()
eq(brainCount, cases, "No extra Brain")
eq(schedulerCount, cases, "No extra scheduler")
eq(externalCalls, 0, "No external calls")
print("[MS02] PASS", cases, "cases", checks, "checks", evaluations, "evaluations",
	externalCalls, "external calls", schedulerCount, "isolated schedulers (one per case)")
