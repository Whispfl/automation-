-- MS02. One synthetic decision, followed by observations only.
-- This module owns no profile, controller, scheduler or gameplay adapter.
local Sequence = {}
Sequence.__index = Sequence

function Sequence.new()
	return setmetatable({attempts = 0, advances = 0}, Sequence)
end

-- Do not suggest funding the same unconfirmed tier again. Let the same
-- planner rank alternatives with a temporary exclusion for this read only.
function Sequence:evaluate(evaluate, brain, account, snapshot, custom)
	local pending = self.pending
	local levels = snapshot.Upgrades.MasteryLevels
	if not pending or not levels or levels[pending.branch] ~= pending.tier - 1 then
		return evaluate(brain, account, snapshot, custom)
	end
	local settings = brain.Config.MASTERY_SETTINGS
	local original = settings.IGNORED_BRANCHES
	local excluded = table.clone(original)
	table.insert(excluded, pending.branch)
	settings.IGNORED_BRANCHES = excluded
	local ok, view = pcall(evaluate, brain, account, snapshot, custom)
	settings.IGNORED_BRANCHES = original
	if not ok then error(view, 0) end
	return view
end

local function hasEffect(effects, name)
	if type(effects) ~= "table" then return nil end
	local found, count, last = false, 0, 0
	for i, effect in pairs(effects) do
		if type(i) ~= "number" or i < 1 or i % 1 ~= 0 or type(effect) ~= "table"
			or type(effect.Type) ~= "string" or effect.Type == "" then return nil end
		if effect.Type == name then found = true end
		count += 1
		last = math.max(last, i)
	end
	if count ~= last then return nil end
	return found
end

-- Only a new effect unique to this fixture's tier can stand in for a missing
-- level. In particular, the generic Storage effect is shared by several tiers.
local function distinctEffect(catalog, branch, tier)
	local target = catalog[branch]
	local row = target and target.Levels and target.Levels[tier]
	local effects = row and row.Upgrades
	if hasEffect(effects, nil) ~= false or #effects ~= 1 then return nil end
	local name = effects[1].Type
	for other, definition in pairs(catalog) do
		if type(definition.Levels) ~= "table" then return nil end
		for index, level in pairs(definition.Levels) do
			if type(level) ~= "table" then return nil end
			if other ~= branch or index ~= tier then
				if hasEffect(level.Upgrades, name) ~= false then return nil end
			end
		end
	end
	return name
end

local function proof(pending, snapshot, catalog)
	local balance = snapshot.Balances[pending.currency]
	if balance ~= pending.after then return nil end
	local levels = snapshot.Upgrades.MasteryLevels
	local definition = catalog[pending.branch]
	local tier = definition and definition.Levels and definition.Levels[pending.tier]
	local cost = tier and tier.Cost
	if not levels or not cost or cost.Type ~= "Currency" or cost.Amount ~= pending.cost
		or cost.Currency ~= pending.currency then return nil end
	local level = levels[pending.branch]
	if level == pending.tier then return "tier" end
	if level == nil and pending.effect and distinctEffect(catalog, pending.branch, pending.tier) == pending.effect
		and hasEffect(snapshot.Upgrades.MasteryUpgrades, pending.effect) then return "effect" end
	return nil
end

-- 'allowed' is a test input, never inferred from balances or preview settings.
-- The caller supplies the real planner's result and the exact snapshot it saw.
function Sequence:observe(view, snapshot, catalog, allowed)
	assert(view.ReadOnly and view.ActionsEnabled == false)
	if self.confirmed then return "SETTLED" end
	self.independent = nil
	local pending = self.pending
	if not snapshot or not view.Revision or view.Revision ~= snapshot.Revision
		or not snapshot.Identity or not snapshot.Identity.UserId then
		return pending and "PENDING" or "HOLD"
	end
	local id = snapshot.Identity.UserId
	if self.account and self.account ~= id then return pending and "PENDING" or "HOLD" end
	if self.revision and self.revision >= snapshot.Revision then return "DUPLICATE" end
	self.account, self.revision = id, snapshot.Revision
	if view.Kind == "ACCESS" or view.Kind == "WAIT" then
		return pending and "PENDING" or view.Kind
	end

	if pending then
		local matched = proof(pending, snapshot, catalog)
		if not matched then
			-- Independent advice is allowed. It never consumes the pending
			-- currency, starts another attempt or accepts a paid world.
			self.independent = view.Kind == "FUND" and view.Branch ~= pending.branch
				and view.Currency ~= pending.currency and view.Goal or nil
			return "PENDING"
		end
		self.pending, self.confirmed = nil, matched
		self.advances += 1
		self.nextGoal = view.Goal
		return "VERIFIED"
	end

	-- Only a sequential, numerically observed Mastery tier is simulatable.
	if view.Kind ~= "FUND" and view.Kind ~= "REVIEW" then return "HOLD" end
	local branch, tier = view.Branch, view.Tier
	local levels = snapshot.Upgrades.MasteryLevels
	if not levels or levels[branch] ~= tier - 1 then return "HOLD" end
	local quote = self.quote
	if not quote then
		self.quote = {branch = branch, tier = tier, currency = view.Currency, cost = view.Cost}
		return view.Kind == "FUND" and "FUND" or "QUOTED"
	end
	if quote.branch ~= branch or quote.tier ~= tier then return "REPLAN" end
	if quote.currency ~= view.Currency or quote.cost ~= view.Cost then return "PRICE_CHANGED" end
	if view.Kind == "FUND" then return "FUND" end
	if allowed ~= true then return "BLOCKED" end

	local balance = snapshot.Balances[quote.currency]
	assert(view.Shortfall == 0 and balance >= quote.cost)
	local effect = distinctEffect(catalog, branch, tier)
	if hasEffect(snapshot.Upgrades.MasteryUpgrades, effect) ~= false then effect = nil end
	self.pending = {branch = branch, tier = tier, currency = quote.currency, cost = quote.cost,
		before = balance, after = balance - quote.cost, effect = effect}
	self.attempts += 1
	return "SIMULATED"
end

return Sequence
