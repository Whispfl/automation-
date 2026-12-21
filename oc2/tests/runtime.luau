-- Local Luau CLI only. Real scheduler and panel, synthetic signals and module values.
local tick, jobs, scheduled, currentPlayer = 100, {}, 0, nil
local os = {clock=function() return tick end}
local task = {}
function task.delay(delay,fn)
	scheduled += 1
	local job = {time=tick+delay, run=fn, seq=scheduled}
	table.insert(jobs,job)
	return job
end
function task.defer(fn) return task.delay(0,fn) end
function task.cancel(job) job.cancelled=true end
local function advance(time)
	local finish = tick + (time or 0)
	for _=1,100 do
		table.sort(jobs,function(a,b) return a.time < b.time or (a.time == b.time and a.seq < b.seq) end)
		if not jobs[1] or jobs[1].time > finish then tick=finish return end
		local job = table.remove(jobs,1)
		tick=job.time
		if not job.cancelled then job.run() end
	end
	error("Unbounded scheduler")
end
local function signal()
	local callbacks = {}
	local s = {signal=true}
	function s:Connect(fn)
		local c = {active=true}
		function c:Disconnect() self.active=false end
		table.insert(callbacks,{fn,c})
		return c
	end
	function s:Fire(...)
		for _,row in ipairs(table.clone(callbacks)) do if row[2].active then row[1](...) end end
	end
	return s
end
local oldTypeof=typeof
local function typeof(item) return type(item)=="table" and item.signal and "RBXScriptSignal" or oldTypeof(item) end
local function tuple(...) return {...} end
local UDim2,UDim,Vector2,Color3 = {new=tuple,fromOffset=tuple},{new=tuple},{new=tuple},{fromRGB=tuple}
local Enum=setmetatable({}, {__index=function(_,k) return setmetatable({}, {__index=function(_,v) return k.."."..v end}) end})
local objects={}
local Instance={}
function Instance.new(class)
	local item={ClassName=class,Event=signal(),Activated=signal(),Destroying=signal()}
	table.insert(objects,item)
	function item:Fire(...) self.Event:Fire(...) end
	function item:Destroy()
		if self.dead then return end
		self.dead=true
		self.Destroying:Fire()
		for _,child in ipairs(objects) do if child.Parent == self then child:Destroy() end end
	end
	function item:FindFirstChild(name)
		for _,child in ipairs(objects) do
			if not child.dead and child.Parent==self and child.Name==name then return child end
		end
	end
	return item
end
local function find(name)
	for _,item in ipairs(objects) do if not item.dead and item.Name==name then return item end end
	error("UI missing " .. name)
end
local function click(name)
	local item=find(name)
	assert(item.Interactable ~= false,"Disabled button "..name)
	item.Activated:Fire()
end

local profile, ready, failed, loads, reads, during, plaza
local gui=Instance.new("PlayerGui")
currentPlayer={UserId=123,FindFirstChildOfClass=function(_,class) assert(class=="PlayerGui") return gui end}
local players={LocalPlayer=currentPlayer}
local service={Changed=signal(),DataReady=signal()}
function service:IsReady() return ready end
function service:DidLoadFail() return failed end
function service:Get()
	reads+=1
	if during then during(reads) end
	return profile
end
local function tier(value,currency)
	return {Cost={Type="Currency",Amount=value,Currency=currency or "Coins"},Upgrades={{Type="Storage"}}}
end
local function definitions()
	return {Upgrades={
		Pets={Levels={tier(0),tier(10000),tier(85000)}},
		Buffs={Levels={tier(0),tier(5000)}}, Shops={Levels={tier(50000,"Gems")}},
		Rifts={Levels={tier(5000000,"Gems")}},
		Minigames={Levels={tier(20000000,"Tickets")},ShouldShow=function(p)
			return p.WorldsUnlocked["Minigame Paradise"] ~= nil end},
	}}
end
local worlds={["Minigame Paradise"]={UnlockCost=tier(1000000000).Cost},["Seven Seas"]={UnlockCost=tier(2500000000).Cost}}
local function fixtures()
	return {Coins=8000,Gems=42000,Tickets=0,Pearls=0,
		AreasUnlocked={["Outer Space"]=true},WorldsUnlocked={["The Overworld"]=true},
		MasteryLevels={Pets=3,Buffs=2,Shops=0,Rifts=1}, MasteryUpgrades={}}
end
local modules, catalog
local function reset()
	profile, ready, failed, loads, reads, during, plaza=fixtures(),true,false,0,0,nil,false
	catalog=definitions()
	modules={
		["Client.Framework.Services.LocalData"]=service, ["Shared.Data.Mastery"]=catalog,
		["Shared.Utils.IsTradingPlaza"]=function() return plaza end, ["Shared.Data.Worlds"]=worlds,
	}
end
local nodes = {}
local function node(path)
	if nodes[path] then return nodes[path] end
	local n={path=path}
	nodes[path]=n
	function n:FindFirstChild(key)
		return node(self.path=="" and key or self.path.."."..key)
	end
	function n:IsA(class) return class=="ModuleScript" and modules[path]~=nil end
	return n
end
local game={}
function game:GetService(key)
	if key=="Players" then return players end
	assert(key=="ReplicatedStorage","Unexpected service "..key)
	return node("")
end
local function require(module)
	assert(modules[module.path],"Unexpected import")
	loads+=1
	return modules[module.path]
end
reset()
