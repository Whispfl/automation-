-- Entry point for the read-only distribution. No game controller or mechanics adapter.
local Config = require(script.Parent.OCConfig)
local Brain = require(script.Parent.OCBrain)
local Scheduler = require(script.Parent.TaskScheduler)
local Account = require(script.Parent.AccountPreview)
local Plan = require(script.Parent.PreviewPlan)
local Panel = require(script.Parent.PreviewPanel)
local current

return function(input)
	if current then return current end
	local settings = Config.resolve(input)
	local custom = not settings.GENERAL_SETTINGS.FULL_AUTO and #settings.BRAIN_SETTINGS.PREFERRED_GOALS > 0
	local account, brain = Account.new(settings), Brain.new(settings)
	local scheduler = Scheduler.new({ENABLE_TASK_SCHEDULER = true, MAXIMUM_PENDING_TASKS = 1, TASK_TIMEOUT_SECONDS = 8})
	local api = {Build = "__OC_BUILD_ID__", ReadOnly = true}
	local state, view, panel = "Ready", nil, nil
	local epoch, pending, refreshTimer, dirty = 0, false, nil, false
	local connections = {}

	local function render()
		if panel then panel:update(state,view,custom,pending) end
	end
	local function disconnect()
		if refreshTimer then task.cancel(refreshTimer) refreshTimer = nil end
		for _,connection in ipairs(connections) do connection:Disconnect() end
		table.clear(connections)
		epoch += 1
		pending,dirty = false,false
	end
	local function request()
		if state ~= "Running" or pending then return end
		if refreshTimer then task.cancel(refreshTimer) refreshTimer = nil end
		pending = true
		render()
		scheduler:Submit({
			Id = "AccountPreview", Priority = 1, Owner = "OCBrain", Epoch = epoch,
			Execute = function(token)
				local snapshot, reason, loading = account:read(token)
				if token.Cancelled then return nil end
				if not snapshot then
					local waiting = Plan.wait(reason)
					waiting.Loading = loading
					return waiting
				end
				local nextView = Plan.evaluate(brain,account,snapshot,custom)
				if game:GetService("Players").LocalPlayer ~= account.Reader.Player then
					return Plan.wait("The player changed. Reopen the preview.")
				end
				return nextView
			end,
		})
	end
	local function changed()
		if state ~= "Running" or refreshTimer then return end
		if pending then dirty = true return end
		local version = epoch
		refreshTimer = task.delay(0.4,function()
			if version ~= epoch then return end
			refreshTimer = nil
			request()
		end)
	end
	scheduler.Completed.Event:Connect(function(_,status,output,_,job)
		if job.Epoch ~= epoch or state ~= "Running" then return end
		pending = false
		view = status == "COMPLETED" and output or Plan.wait("The account check failed. Try refreshing.")
		local reread = dirty
		disconnect()
		local service = account.Knowledge:Get("LocalData")
		if service then
			for _,key in ipairs({"DataReady","Changed"}) do
				local signal = service[key]
				if typeof(signal) == "RBXScriptSignal" then table.insert(connections,signal:Connect(changed)) end
			end
			-- A ready event may have arrived between the first read and subscription.
			if reread or (view.Loading and account.Reader:GetLiveProfile()) then changed() end
		end
		render()
	end)

	function api:Start()
		if state ~= "Ready" and state ~= "Stopped" then return end
		state = "Running"
		scheduler:Resume()
		request()
	end
	function api:Refresh()
		request()
	end
	function api:Pause()
		if state ~= "Running" then return end
		state = "Paused"
		disconnect()
		scheduler:Pause()
		render()
	end
	function api:Resume()
		if state ~= "Paused" then return end
		state,view = "Running",nil
		scheduler:Resume()
		request()
	end
	function api:Stop()
		if state == "Destroyed" then return end
		state,view = "Stopped",nil
		disconnect()
		scheduler:Stop()
		render()
	end
	function api:SetFullAuto(enabled)
		if state == "Destroyed" or type(enabled) ~= "boolean" then return end
		local nextCustom = not enabled and #settings.BRAIN_SETTINGS.PREFERRED_GOALS > 0
		if custom == nextCustom then return end
		custom,view = nextCustom,nil
		disconnect()
		scheduler:Pause()
		if state == "Running" then scheduler:Resume() request() else render() end
	end
	function api:GetPreview()
		local copy = view and table.clone(view)
		if copy and copy.Balances then copy.Balances = table.clone(copy.Balances) end
		return copy,state,pending,not custom
	end
	function api:Destroy()
		if state == "Destroyed" then return end
		state,view,current = "Destroyed",nil,nil
		disconnect()
		scheduler:Destroy()
		account.Reader:Destroy()
		if panel then panel:destroy() end
	end

	if settings.UI_SETTINGS.ENABLED then
		local player = game:GetService("Players").LocalPlayer
		local gui = player and player:FindFirstChildOfClass("PlayerGui")
		if not gui then api:Destroy() error("Open the preview after the player interface loads.") end
		if gui:FindFirstChild("OC2AccountPreview") then
			api:Destroy()
			error("The account preview is already open.")
		end
		panel = Panel.new(gui,api,settings.BRAIN_SETTINGS.PREFERRED_GOALS)
		render()
	end
	current = api
	return api
end
