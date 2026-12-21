-- Advisory output only. No task is produced from a recommendation.
local Plan = {}
local permanent = {"Pets","Buffs","Shops","Rifts","Minigames"}
local seasonal = {Christmas = true, Easter = true, Summer = true}

local function number(value)
	if type(value) ~= "number" then return "Unknown" end
	local formatted = string.format("%.0f", value):reverse():gsub("(%d%d%d)", "%1,")
	return formatted:reverse():gsub("^,", "")
end

local function amount(value, currency)
	return number(value) .. " " .. currency
end

local function result(kind, goal, reason, blocker, nextStep)
	return {Kind = kind, Goal = goal, Reason = reason, Blocker = blocker, Next = nextStep,
		Alternative = "No other verified goal yet.", GateHeld = true, ReadOnly = true, ActionsEnabled = false}
end

function Plan.wait(message)
	return result("WAIT", "Waiting for data", "The preview needs a current account snapshot.",
		message, "Refresh after the missing data loads.")
end

local function blocked(config, row, world)
	local budget = config.BUDGET_SETTINGS
	local caps = budget.ACTIVITY_CAPS[world and "Worlds" or "Mastery"] or {}
	local localBudget = world and config.WORLD_SETTINGS.GATE_BUDGET_BY_CURRENCY
		or config.MASTERY_SETTINGS.MASTERY_BUDGET_BY_CURRENCY
	for _,limits in ipairs({budget.SPENDING_LIMITS, budget.DAILY_LIMITS, caps, localBudget}) do
		local limit = limits[row.Currency]
		if type(limit) == "number" and row.Amount > limit then return true end
	end
	return false
end

local function title(row)
	return row.Name .. " · Tier " .. row.NextTier .. (row.Estimated and " (estimate)" or "")
end

local function problem(row)
	if not row.MaximumTier then return row.Name .. " tier list is missing or incomplete." end
	if not row.CurrentTier then return row.Name .. " progress is missing or inconsistent." end
	if not row.NextPrice then return row.Name .. " tier price is unknown." end
	return row.Currency .. " balance is unavailable for " .. row.Name .. "."
end

-- The native Rifts panel offers level 1 for an omitted key. Keep that
-- projection separate from received progress, and never clear a world gate.
local function firstRiftsOffer(config, snapshot, rows, catalog)
	local row = rows.Rifts
	local levels = snapshot.Upgrades.MasteryLevels
	local effects = snapshot.Upgrades.MasteryUpgrades
	if not row or row.Status ~= "UNKNOWN" or row.Visibility ~= "VISIBLE" or not row.MaximumTier
		or not levels or levels.Rifts ~= nil or not effects or not catalog then return nil end
	local definitions = catalog.Upgrades
	local branch = definitions.Rifts
	local first = branch.Levels[1]
	local cost = first.Cost
	if first.UnlockEarly ~= nil or type(cost) ~= "table" or cost.Type ~= "Currency"
		or cost.Currency ~= "Gems" or type(cost.Amount) ~= "number" or not (cost.Amount > 0 and cost.Amount < math.huge)
		or type(first.Upgrades) ~= "table" or type(first.Upgrades[1]) ~= "table"
		or first.Upgrades[1].Type ~= "UnlockRiftSummon" then return nil end

	-- A partial level map alone is insufficient. Require a populated, coherent
	-- effect list backed by a received tier in another permanent branch.
	local active, count, last = {}, 0, 0
	for index,effect in pairs(effects) do
		if type(index) ~= "number" or index < 1 or index % 1 ~= 0 or type(effect) ~= "table"
			or type(effect.Type) ~= "string" or effect.Type == "" then return nil end
		active[effect.Type] = true
		count += 1
		last = math.max(last,index)
	end
	if count == 0 or count ~= last then return nil end
	for _,tier in ipairs(branch.Levels) do
		if type(tier.Upgrades) ~= "table" then return nil end
		for _,effect in pairs(tier.Upgrades) do
			if type(effect) ~= "table" or type(effect.Type) ~= "string" or active[effect.Type] then return nil end
		end
	end
	local corroborated = false
	for _,name in ipairs({"Pets","Buffs","Shops"}) do
		local other = rows[name]
		if not other or not other.CurrentTier or not other.MaximumTier or other.CurrentTier > other.MaximumTier then return nil end
		if other.CurrentTier > 0 then
			local earned = definitions[name].Levels[other.CurrentTier].Upgrades
			if type(earned) ~= "table" then return nil end
			local matched = false
			for _,effect in pairs(earned) do
				if type(effect) == "table" and active[effect.Type] then matched = true end
			end
			if not matched then return nil end
			corroborated = true
		end
	end
	local balance, reserve = snapshot.Balances.Gems, config.RESOURCE_SETTINGS.GEM_RESERVE
	if not corroborated or not balance then return nil end
	local gap = math.max(0,cost.Amount - math.max(0,balance - reserve))
	return {Name = "Rifts", Estimated = true, NextTier = 1, Currency = "Gems", Amount = cost.Amount,
		Reserve = reserve, Shortage = gap, Order = row.Order, Status = gap > 0 and "FUNDING" or "REVIEW"}
end

local function choose(config, snapshot, report, custom, catalog)
	if report.TradingPlazaStatus == "ACTIVE" then
		return result("ACCESS","Leave Trading Plaza","Mastery is hidden in Trading Plaza.",
			"Outside access is required.", "Check Mastery in a regular world.")
	end
	if not snapshot.UnlockedIslands then return Plan.wait("Island access is unknown.") end
	if snapshot.UnlockedIslands["Outer Space"] == nil then
		return result("ACCESS","Reach Outer Space","Outer Space unlocks the Mastery panel.",
			"Outer Space is missing from your unlocked islands.", "Check your route, then review the first available tier.")
	end
	if report.TradingPlazaStatus ~= "INACTIVE" then return Plan.wait("Trading Plaza status is unknown.") end
	local rows, candidates, issues = {}, {}, {}
	local settings = config.MASTERY_SETTINGS
	local function issue(value) table.insert(issues, value) end
	for _,row in ipairs(report.Categories) do
		rows[row.Name] = row
		if not table.find(permanent,row.Name) and not seasonal[row.Name] then
			issue("A new Mastery branch needs review.")
		end
	end
	local estimate = firstRiftsOffer(config,snapshot,rows,catalog)
	for _,name in ipairs(permanent) do
		local row = name == "Rifts" and estimate or rows[name]
		if not row then
			issue(name .. " is missing from the tier list.")
		elseif row.Status == "LOCKED" then
			if name ~= "Minigames" or not snapshot.UnlockedWorlds or snapshot.UnlockedWorlds["Minigame Paradise"] ~= nil then
				issue(name .. " access needs review.")
			end
		elseif row.Status == "COMPLETE" then
			continue
		elseif row.Status ~= "REVIEW" and row.Status ~= "FUNDING" then
			issue(problem(row))
		elseif table.find(settings.IGNORED_BRANCHES,name) or row.NextTier > (settings.MAX_TIER_BY_BRANCH[name] or math.huge) then
			issue(title(row) .. " is excluded. Paid worlds stay on hold.")
		elseif blocked(config,row,false) then
			issue(title(row) .. " exceeds a spending limit.")
		else
			table.insert(candidates,row)
		end
	end
	-- Never let a preference erase a prerequisite. A funding preference changes
	-- the order only when an unfunded, reachable tier actually exists.
	local priorities = config.BRAIN_SETTINGS.PREFERRED_GOALS
	local preferred, skipped
	if custom then
		for _,goal in ipairs(priorities) do
			if (goal == "Mastery" or goal == "Progression") and #candidates > 0 then preferred = goal break end
			if goal == "Farming" then
				for _,r in ipairs(candidates) do if r.Shortage > 0 then preferred = goal break end end
				if preferred then break end
			end
			if goal == "World Unlock" and #candidates == 0 and #issues == 0 then preferred = goal break end
			if goal == "Mastery" and #candidates == 0 and #issues == 0 then continue end
			skipped = skipped or goal
			if config.BRAIN_SETTINGS.WHEN_BLOCKED == "WAIT" then
				return result("WAIT","Priority on hold","Your saved order is unchanged.",
					goal .. " has no verified option in this preview.", "Refresh when eligible or choose Full Auto.")
			end
		end
	end
	local function score(row)
		if preferred == "Farming" then return row.Shortage > 0 and 0 or 1 end
		if row.Amount == 0 then return 0 end
		return row.Shortage == 0 and 1 or 2
	end
	table.sort(candidates,function(a,b)
		if preferred == "Farming" and score(a) ~= score(b) then return score(a) < score(b) end
		if (a.Estimated == true) ~= (b.Estimated == true) then return not a.Estimated end
		if score(a) ~= score(b) then return score(a) < score(b) end
		if a.Order ~= b.Order then return a.Order < b.Order end
		return a.Name < b.Name
	end)
	local best, other = candidates[1], candidates[2]
	local advice
	if best then
		local funding = best.Shortage > 0
		local reason = funding and "Fund this reachable permanent tier before the next paid world."
			or (best.Amount == 0 and "This permanent tier is free." or "Your balance covers this permanent tier and reserve.")
		if preferred == "Farming" then reason = "Your farming priority can fund this permanent tier." end
		advice = result(funding and "FUND" or "REVIEW", title(best), reason,
			funding and ("Need " .. amount(best.Shortage,best.Currency) .. " more.") or "No funding gap.",
			funding and ("Earn " .. amount(best.Shortage,best.Currency) .. ", then check the price again.")
			or "Review the tier in Mastery. Refresh after progress changes.")
		advice.Branch, advice.Tier = best.Name, best.NextTier
		if best.Estimated then
			advice.Kind = "ESTIMATE"
			advice.Reason = "Rift Summoning appears locked. The game didn’t report a Rifts level."
			advice.Next = "Check the Level 1 offer in Rifts Mastery. World progression stays on hold."
		end
		if other then advice.Alternative = title(other) .. (other.Shortage > 0 and (" needs " .. amount(other.Shortage,other.Currency) .. " more.") or " is also funded.") end
	elseif #issues > 0 then
		advice = Plan.wait(issues[1])
	elseif not snapshot.UnlockedWorlds then
		advice = Plan.wait("World access is unknown.")
	elseif snapshot.UnlockedWorlds["Minigame Paradise"] ~= nil and snapshot.UnlockedWorlds["Seven Seas"] ~= nil then
		advice = result("DONE","Reachable Mastery complete","Both later worlds are already unlocked.",
			"No paid world remains in this preview.", "Review your next saved priority.")
	else
		local gate = report.WorldGate
		if not gate.Amount or gate.Affordability == "UNKNOWN" then return Plan.wait("World price or balance is unknown.") end
		if table.find(config.WORLD_SETTINGS.IGNORED_WORLDS,gate.Name) or blocked(config,gate,true) then
			return result("WAIT","World on hold","Reachable permanent tiers are complete.",
				"Your settings exclude this world or its price.", "Review world preferences and limits.")
		end
		best = gate
		advice = result("WORLD", "Review " .. gate.Name, "Reachable permanent tiers are complete.",
			gate.Shortage > 0 and ("Need " .. amount(gate.Shortage,gate.Currency) .. " more.") or "No funding gap.",
			"Check world requirements in the game. Purchases are off.")
		advice.GateHeld = false
	end
	if best then
		advice.Shortfall, advice.Currency, advice.Cost = best.Shortage, best.Currency, best.Amount
		advice.Funding = amount(best.Amount,best.Currency) .. " cost  ·  " .. number(best.Reserve) .. " reserve"
		if issues[1] then advice.Hold = "World on hold. " .. issues[1] end
		if estimate and not best.Estimated and not advice.Hold then
			advice.Hold = "Rifts tier 1 estimate · " .. amount(estimate.Amount,"Gems")
				.. (estimate.Shortage > 0 and (" · " .. number(estimate.Shortage) .. " short.") or ".")
				.. " World on hold."
		end
	end
	if skipped then advice.Skipped = skipped .. " keeps its place in your list." end
	return advice
end

function Plan.evaluate(brain, source, snapshot, custom)
	local report = brain:AnalyzeMastery(snapshot, source.Knowledge, {Now = os.clock(), WorldGate = source:gate(snapshot)})
	if #report.Categories == 0 then
		local missing = report.Unknowns[1] or ""
		if missing:find("catalog") then return Plan.wait("Mastery definitions are unavailable.") end
		return Plan.wait("Account data changed or is out of date.")
	end
	local advice = choose(brain.Config,snapshot,report,custom,source.Knowledge:Get("Mastery"))
	local tiers = {}
	for _,row in ipairs(report.Categories) do
		if table.find(permanent,row.Name) then
			local value = row.Status == "LOCKED" and "locked" or
				(row.CurrentTier and row.MaximumTier and (row.CurrentTier .. "/" .. row.MaximumTier) or "unknown")
			table.insert(tiers,row.Name .. " " .. value)
		end
	end
	advice.Progress = table.concat(tiers,"   ·   ")
	local b = snapshot.Balances
	advice.Balances = table.clone(b)
	advice.Account = "Coins  " .. number(b.Coins) .. "    ·    Gems  " .. number(b.Gems)
		.. "\nTickets  " .. number(b.Tickets) .. "    ·    Pearls  " .. number(b.Pearls)
	advice.Access = not snapshot.UnlockedIslands and "Island access unknown"
		or (snapshot.UnlockedIslands["Outer Space"] ~= nil and "Outer Space unlocked" or "Outer Space locked")
	advice.Revision = snapshot.Revision
	return advice
end

return Plan
