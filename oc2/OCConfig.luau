-- Preview preferences only. There is no live-action mode in this distribution.
local OCConfig = {}

OCConfig.Defaults = {
	GENERAL_SETTINGS = { FULL_AUTO = true, PREVIEW_ONLY = true, AUTO_START = false },
	BRAIN_SETTINGS = { PREFERRED_GOALS = {}, WHEN_BLOCKED = "DO_OTHER_WORK" },
	MASTERY_SETTINGS = {
		PREFERRED_BRANCHES = { "Pets", "Buffs", "Shops", "Rifts", "Minigames" },
		IGNORED_BRANCHES = {}, MAX_TIER_BY_BRANCH = {}, MASTERY_BUDGET_BY_CURRENCY = {},
	},
	BUDGET_SETTINGS = { MINIMUM_BALANCES = {}, SPENDING_LIMITS = {}, DAILY_LIMITS = {}, ACTIVITY_CAPS = {} },
	WORLD_SETTINGS = { IGNORED_WORLDS = {}, GATE_BUDGET_BY_CURRENCY = {} },
	UI_SETTINGS = { ENABLED = true },
}

local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for k,v in pairs(value) do result[k] = copy(v) end
	return result
end

local function list(values)
	local n = 0
	for key,value in pairs(values) do
		assert(type(key) == "number" and key >= 1 and key % 1 == 0 and type(value) == "string"
			and value:match("%S"), "Use a list of names")
		n += 1
	end
	assert(n == #values, "Use consecutive priorities")
end

local function checkLimits(limits)
	for name,value in pairs(limits) do
		assert(type(name) == "string" and (value == "AUTO" or
			(type(value) == "number" and value >= 0 and value < math.huge)), "Invalid limit")
	end
end

function OCConfig.resolve(input)
	input = input or {}
	local settings = copy(OCConfig.Defaults)
	for section,defaults in pairs(settings) do
		local supplied = input[section] or {}
		assert(type(supplied) == "table", "Invalid " .. section)
		for key,value in pairs(defaults) do
			if supplied[key] ~= nil then
				assert(type(supplied[key]) == type(value), "Invalid " .. key)
				defaults[key] = copy(supplied[key])
			end
		end
	end
	local general, mastery, budget = settings.GENERAL_SETTINGS, settings.MASTERY_SETTINGS, settings.BUDGET_SETTINGS
	assert(general.PREVIEW_ONLY and not general.AUTO_START, "Only manual preview is available")
	for _,values in ipairs({settings.BRAIN_SETTINGS.PREFERRED_GOALS, mastery.PREFERRED_BRANCHES,
		mastery.IGNORED_BRANCHES, settings.WORLD_SETTINGS.IGNORED_WORLDS}) do list(values) end
	for _,limits in ipairs({budget.MINIMUM_BALANCES, budget.SPENDING_LIMITS, budget.DAILY_LIMITS,
		mastery.MASTERY_BUDGET_BY_CURRENCY, settings.WORLD_SETTINGS.GATE_BUDGET_BY_CURRENCY}) do checkLimits(limits) end
	for _,limits in pairs(budget.ACTIVITY_CAPS) do checkLimits(limits) end
	for _,tier in pairs(mastery.MAX_TIER_BY_BRANCH) do
		assert(type(tier) == "number" and tier >= 0 and tier % 1 == 0, "Invalid tier limit")
	end
	settings.RESOURCE_SETTINGS = {}
	for _,currency in ipairs({"Coins","Gems","Tickets","Pearls"}) do
		local floor = budget.MINIMUM_BALANCES[currency]
		settings.RESOURCE_SETTINGS[string.upper(currency):gsub("S$", "") .. "_RESERVE"] = type(floor) == "number" and floor or 0
	end
	settings.ACCOUNT_SETTINGS = { ENABLE_ACCOUNT_READER = true }
	mastery.ENABLE_MASTERY_INTELLIGENCE = true
	mastery.MAXIMUM_ACCOUNT_AGE_SECONDS = 10
	mastery.CATEGORY_ORDER = mastery.PREFERRED_BRANCHES
	return settings
end

return OCConfig
