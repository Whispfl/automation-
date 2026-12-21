local count=0
local function equal(actual,expected,what)
	assert(actual==expected, what.." expected "..tostring(expected)..", saw "..tostring(actual))
	count+=1
end
local function expect(api,kind)
	advance()
	local report,phase,pending=api:GetPreview()
	equal(phase,"Running","Session")
	assert(report and not pending,"No settled preview")
	equal(report.Kind,kind,report.Blocker or "Decision")
	assert(report.ActionsEnabled==false and report.ReadOnly and report.Reason and report.Next and report.Alternative)
	equal(find("Goal").Text,report.Goal,"Rendered recommendation")
	return report
end
local function record(name,r)
	print("[OC2 case]",name,r.Goal,r.Reason,r.Blocker,r.Next,r.Alternative,r.Account and r.Account:gsub("\n"," / ") or "",r.Funding or "",r.Access or "",r.Progress or "")
end
local function run(kind,config)
	local a=create(config)
	a:Start()
	return a,expect(a,kind)
end

local config={BUDGET_SETTINGS={MINIMUM_BALANCES={Gems=2000}},
	BRAIN_SETTINGS={PREFERRED_GOALS={"Events","Farming","Mastery"}}}
profile.MasteryLevels={Pets=0,Buffs=0,Shops=0,Rifts=0}
profile.Coins,profile.Gems=0,0
profile.AreasUnlocked={}
local api=create(config)
equal(loads,0,"Manual start")
equal(find("Main").Text,"Start","Initial control")
equal(create(config),api,"One controller")
click("Main")
api:Start()
local fresh=expect(api,"ACCESS")
record("Fresh",fresh)
equal(fresh.Goal,"Reach Outer Space","First access")
equal(loads,4,"One dependency cache")
equal(find("Main").Text,"Pause","Label")
equal(find("Auto").Size[1],0.5,"Stable mode width")
local fixed=find("Main").Position
profile.AreasUnlocked["Outer Space"]=true
service.Changed:Fire("AreasUnlocked")
service.Changed:Fire("Coins")
advance(0.41)
local first=expect(api,"REVIEW")
equal(first.Cost,0,"Free first tier")
equal(first.Branch,"Pets","First branch")
equal(first.Revision,2,"Coalesced changes")
equal(loads,4,"Cache reused")
click("Main")
local before=reads
profile=fixtures()
service.Changed:Fire("MasteryLevels")
advance(1)
equal(reads,before,"No reads during pause")
equal(find("Main").Text,"Resume","Paused control")
click("Main")
local returning=expect(api,"FUND")
record("Returning",returning)
equal(returning.Shortfall,10000,"Reserve-aware shortfall")
equal(returning.Branch,"Shops","Skip completed branches")
equal(returning.GateHeld,true,"Paid world held")
equal(profile.Gems,42000,"Profile stays read-only")
returning.Balances.Gems=9
equal(api:GetPreview().Balances.Gems,42000,"Detached response")
profile.MasteryLevels.Shops=nil
click("Refresh")
local incomplete=expect(api,"WAIT")
record("Incomplete",incomplete)
assert(incomplete.Blocker:find("Shops progress"))
equal(incomplete.GateHeld,true,"Missing progress holds gate")
equal(find("Main").Position,fixed,"Stable control position")
profile.MasteryLevels.Shops=0
profile.Gems=nil
click("Refresh")
assert(expect(api,"WAIT").Blocker:find("Gems balance"))
profile.Gems=52000
profile.MasteryLevels.Shops=1
click("Refresh")
equal(expect(api,"WORLD").GateHeld,false,"Review after reachable completion")
profile.WorldsUnlocked["Minigame Paradise"]=true
click("Refresh")
equal(expect(api,"WAIT").GateHeld,true,"Recheck previously deferred branch")
profile.MasteryLevels.Minigames=1
profile.WorldsUnlocked["Seven Seas"]=true
click("Refresh")
expect(api,"DONE")
click("Stop")
equal(api:GetPreview(),nil,"Stop clears stale snapshot")
click("Main")
click("Main")
click("Main")
click("Stop")
advance(9)
equal(select(2,api:GetPreview()),"Stopped","Rapid interruption")
click("Close")
equal(gui:FindFirstChild("OC2AccountPreview"),nil,"Panel removed")

reset()
profile.MasteryLevels.Pets=0
api=run("REVIEW",config)
for i=1,5 do click(i%2==1 and "Saved" or "Auto") end
local custom=expect(api,"FUND")
equal(custom.Branch,"Shops","Eligible custom goal")
assert(custom.Skipped:find("Events"))
equal(config.BRAIN_SETTINGS.PREFERRED_GOALS[1],"Events","Preserve list")
click("Auto")
equal(expect(api,"REVIEW").Branch,"Pets","Back to auto")
api:Destroy()

local function check(kind,change,needle,settings)
	reset()
	if change then change() end
	local a,r=run(kind,settings)
	if needle then assert(r.Blocker:find(needle,1,true),needle.." absent from "..r.Blocker) end
	a:Destroy()
	return r
end
check("WAIT",function() profile.AreasUnlocked=nil end,"Island access")
check("WAIT",function() profile.Gems=0/0 end,"Gems")
check("WAIT",function() profile.Gems=math.huge end,"Gems")
check("WAIT",function() catalog.Upgrades.Shops.Levels[3]=tier(150000) end,"incomplete")
local partial=check("FUND",function() catalog.Upgrades.Pets=nil end)
assert(partial.Branch=="Shops" and partial.Hold:find("Pets") and partial.GateHeld)
check("WAIT",function() catalog.Upgrades.Pets=nil profile.MasteryLevels.Shops=1 end,"Pets")
check("WAIT",function() profile.MasteryLevels=nil end,"progress")
check("WAIT",function() profile.MasteryLevels.Shops=1 catalog.Upgrades.NewBranch={Levels={tier(1)}} end,"new Mastery")
check("WAIT",function() profile.WorldsUnlocked=nil profile.MasteryLevels.Shops=1 end)
check("WAIT",function() modules["Shared.Utils.IsTradingPlaza"]=nil end,"Trading Plaza")
check("ACCESS",function() plaza=true end,"Outside")
check("WAIT",function() modules["Shared.Data.Mastery"]=nil end,"definitions")
check("WAIT",function() ready=false failed=true end,"failed")
check("WAIT",function() during=function(n) if n==2 then profile.Gems=72000 end end end,"changed")
check("WAIT",function() during=function(n) if n==2 then tick+=11 end end end,"out of date")
check("WAIT",function() catalog.Upgrades.Shops.Levels[1].UnlockEarly=function() error("unavailable") end end,"price")
equal(check("REVIEW",function() catalog.Upgrades.Shops.Levels[1].UnlockEarly=function(p) p.Gems=1 return true end end).Cost,0,"Early unlock")
equal(profile.Gems,42000,"Detached predicate")
check("WAIT",nil,"excluded",{MASTERY_SETTINGS={IGNORED_BRANCHES={"Shops"}}})
check("WAIT",nil,"excluded",{MASTERY_SETTINGS={MAX_TIER_BY_BRANCH={Shops=0}}})
check("WAIT",nil,"spending limit",{BUDGET_SETTINGS={SPENDING_LIMITS={Gems=0}}})
check("WAIT",nil,"Events",{GENERAL_SETTINGS={FULL_AUTO=false},BRAIN_SETTINGS={WHEN_BLOCKED="WAIT",PREFERRED_GOALS={"Events"}}})
equal(check("FUND",nil,nil,{GENERAL_SETTINGS={FULL_AUTO=false}}).Shortfall,8000,"Empty list falls back")
local huge=check("REVIEW",function() profile.Gems=2500000000000 end)
assert(huge.Account:find("2,500,000,000,000",1,true))
reset()
ready=false
api=run("WAIT")
ready=true
service.DataReady:Fire()
advance(1)
expect(api,"FUND")
api:Refresh()
api:Stop()
advance(10)
equal(api:GetPreview(),nil,"Old result suppressed")
api:Destroy()
equal(pcall(create,{GENERAL_SETTINGS={PREVIEW_ONLY=false}}),false,"Reject gameplay mode")
equal(pcall(create,{GENERAL_SETTINGS={AUTO_START=true}}),false,"Reject autostart")
reset()
api=run("FUND",{BRAIN_SETTINGS={PREFERRED_GOALS={"Mastery"}}})
click("Saved")
expect(api,"FUND")
equal(find("Priorities").Text,"Mastery","One priority")
equal(find("Progress").Text:find("Shops 0/1",1,true)~=nil,true,"Progress shown")
local fired=false
during=function()
	if not fired then fired=true service.Changed:Fire("Gems") end
end
click("Refresh")
advance()
local revision=api:GetPreview().Revision
advance(0.5)
equal(api:GetPreview().Revision,revision+1,"Update during refresh retained")
during=function() players.LocalPlayer={UserId=321} end
api:Refresh()
assert(expect(api,"WAIT").Blocker:find("player changed"))
players.LocalPlayer=currentPlayer
api:Destroy()
reset()
api=create({UI_SETTINGS={ENABLED=false}})
api:Start()
advance()
equal(api:GetPreview().Kind,"FUND","Headless decision")
equal(gui:FindFirstChild("OC2AccountPreview"),nil,"Headless has no panel")
api:Destroy()
reset()
local copy=bundle()
api=create()
equal(pcall(copy),false,"Duplicate panel prevented")
api:Destroy()
-- Omitted Rifts is a native display fallback, never an observed numeric zero.
local function firstOffer()
	local defs=catalog.Upgrades
	profile.Coins,profile.Gems=400000,1000000
	profile.MasteryLevels={Pets=3,Buffs=3,Shops=1}
	profile.MasteryUpgrades={{Type="Equips"},{Type="Walkspeed"},{Type="Sale"}}
	defs.Pets.Levels[3].Upgrades={{Type="Equips"}}
	defs.Pets.Levels[4]=tier(250000)
	defs.Buffs.Levels[3]=tier(75500)
	defs.Buffs.Levels[3].Upgrades={{Type="Walkspeed"}}
	defs.Buffs.Levels[4]=tier(150000)
	defs.Shops.Levels[1].Upgrades={{Type="Sale"}}
	defs.Shops.Levels[2]=tier(6500,"Gems")
	defs.Rifts.Levels[1].Upgrades={{Type="UnlockRiftSummon"}}
	defs.Rifts.Levels[2]=tier(35000000,"Gems")
	defs.Rifts.Levels[2].Upgrades={{Type="BetterShardLuck"}}
end
reset()
firstOffer()
api=run("REVIEW",config)
local auto=api:GetPreview()
equal(auto.Branch,"Pets","Verified funded goal first")
assert(auto.Hold:find("Rifts tier 1 estimate") and auto.Progress:find("Rifts unknown"))
equal(auto.GateHeld,true,"Estimated tier cannot clear gate")
click("Saved")
local inferred=expect(api,"ESTIMATE")
equal(inferred.Cost,5000000,"Catalog price")
equal(inferred.Shortfall,4002000,"Reserve-aware estimated gap")
equal(inferred.GateHeld,true,"Unconfirmed progress")
equal(profile.MasteryLevels.Rifts,nil,"Native table untouched")
assert(find("Goal").Text:find("estimate") and find("Next").Text:find("on hold"))
profile.MasteryLevels.Rifts=0
click("Refresh")
local explicit=expect(api,"FUND")
assert(explicit.Progress:find("Rifts 0/2") and not explicit.Hold)
profile.MasteryLevels.Rifts=1
table.insert(profile.MasteryUpgrades,{Type="UnlockRiftSummon"})
click("Refresh")
equal(expect(api,"FUND").Tier,2,"Level change supersedes estimate")
api:Destroy()

local function rejectEstimate(edit)
	reset()
	firstOffer()
	edit()
	local a,r=run("REVIEW",config)
	assert(r.Hold and not r.Hold:find("estimate") and r.GateHeld)
	a:Destroy()
end
rejectEstimate(function() profile.MasteryLevels.Rifts="0" end)
rejectEstimate(function() profile.MasteryLevels.Rifts=false end)
rejectEstimate(function() profile.MasteryLevels.Rifts=-1 end)
rejectEstimate(function() profile.MasteryLevels.Shops=nil end)
rejectEstimate(function() profile.MasteryUpgrades=nil end)
rejectEstimate(function() profile.MasteryUpgrades={} end)
rejectEstimate(function() profile.MasteryUpgrades[2]=nil end)
rejectEstimate(function() profile.MasteryUpgrades[2].Type="Other" end)
rejectEstimate(function() table.insert(profile.MasteryUpgrades,{Type="UnlockRiftSummon"}) end)
rejectEstimate(function() table.insert(profile.MasteryUpgrades,{Type="BetterShardLuck"}) end)
rejectEstimate(function() catalog.Upgrades.Rifts.Levels[1].Cost.Currency="Coins" end)
rejectEstimate(function() catalog.Upgrades.Rifts.Levels[1].Upgrades={{Type="NewEffect"}} end)
rejectEstimate(function() catalog.Upgrades.Rifts.Levels[1].UnlockEarly=function() return true end end)
rejectEstimate(function() profile.Gems=nil end)
local limited=check("REVIEW",firstOffer,nil,{BUDGET_SETTINGS={SPENDING_LIMITS={Gems=0}}})
assert(limited.GateHeld and limited.Hold:find("spending limit"))
local only=check("ESTIMATE",function()
	firstOffer()
	for _,name in ipairs({"Pets","Buffs","Shops"}) do table.remove(catalog.Upgrades[name].Levels) end
	profile.Gems=8000000
end)
assert(only.GateHeld and only.Shortfall==0 and only.Kind~="WORLD")
print("[OC2] PASS",count,"assertions. Three account scenarios and panel/control regressions. Synthetic data only.")
