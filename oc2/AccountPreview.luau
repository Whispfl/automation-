-- Read a narrow projection through the existing cached, readiness-checked reader.
local Reader = require(script.Parent.AccountStateReader)
local Knowledge = require(script.Parent.GameKnowledge)
local AccountPreview = {}
AccountPreview.__index = AccountPreview
local paths = {
	LocalData = "Client.Framework.Services.LocalData",
	Mastery = "Shared.Data.Mastery",
	Worlds = "Shared.Data.Worlds",
	IsTradingPlaza = "Shared.Utils.IsTradingPlaza",
}
local currencies = {"Coins","Gems","Tickets","Pearls"}

local function project(raw)
	if type(raw) ~= "table" then return nil end
	local fields = {}
	for _,key in ipairs({"AreasUnlocked","WorldsUnlocked","MasteryLevels","MasteryUpgrades","OGData"}) do
		if type(raw[key]) == "table" then fields[key] = raw[key] end
	end
	for _,key in ipairs(currencies) do
		local value = raw[key]
		if type(value) == "number" and value >= 0 and value < math.huge then fields[key] = value end
	end
	return fields
end

function AccountPreview.new(config)
	local reader = Reader.new(config)
	function reader:GetLiveProfile()
		return project(Reader.GetLiveProfile(self))
	end
	return setmetatable({Reader = reader, Knowledge = Knowledge.new(reader)}, AccountPreview)
end

function AccountPreview:load(name)
	local node = game:GetService("ReplicatedStorage")
	for part in paths[name]:gmatch("[^.]+") do
		node = node and node:FindFirstChild(part)
	end
	local reader = self.Reader
	if not node or not node:IsA("ModuleScript") then
		reader.Dependencies[name] = nil
		return nil
	end
	local existing = reader.Dependencies[name]
	if existing and existing.Module == node then return reader:_dependency(name) end
	local ok, value = pcall(require, node)
	if reader.Destroyed or not ok or type(value) ~= (name == "IsTradingPlaza" and "function" or "table") then
		reader.Dependencies[name] = nil
		return nil
	end
	reader.Dependencies[name] = {Module = node, Status = "READY", Value = value}
	return value
end

function AccountPreview:read(token)
	local reader = self.Reader
	for _,name in ipairs({"LocalData","Mastery","IsTradingPlaza","Worlds"}) do
		if token.Cancelled then return nil end
		self:load(name)
	end
	local player = game:GetService("Players").LocalPlayer
	if token.Cancelled or not player or reader.Player ~= player then return nil, "The player changed. Reopen the preview." end
	local service = reader:_dependency("LocalData")
	if not service then return nil, "Account data is unavailable. Refresh when the game has loaded." end
	local profile = reader:GetLiveProfile()
	if not profile then
		if type(service.DidLoadFail) == "function" and service:DidLoadFail() then
			return nil, "Account loading failed. Check the game before refreshing."
		end
		return nil, "Waiting for the account to load.", true
	end
	local snapshot = {
		Ready = true, ReadAt = os.clock(), Revision = reader.Revision + 1,
		Identity = {UserId = player.UserId}, Balances = {},
		UnlockedIslands = profile.AreasUnlocked, UnlockedWorlds = profile.WorldsUnlocked,
		Upgrades = {MasteryLevels = profile.MasteryLevels, MasteryUpgrades = profile.MasteryUpgrades},
	}
	for _,key in ipairs(currencies) do snapshot.Balances[key] = profile[key] end
	reader.Revision, reader.Snapshot = snapshot.Revision, snapshot
	return reader:GetSnapshot()
end

function AccountPreview:gate(snapshot)
	local worlds, owned = self.Knowledge:Get("Worlds"), snapshot.UnlockedWorlds
	if not worlds or not owned then return nil end
	for _,name in ipairs({"Minigame Paradise","Seven Seas"}) do
		if owned[name] == nil then
			local row = worlds[name]
			if type(row) == "table" then return {Name = name, Cost = row.UnlockCost} end
			return nil
		end
	end
	return nil
end

return AccountPreview
