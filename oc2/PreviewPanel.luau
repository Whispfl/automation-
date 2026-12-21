-- Temporary client-only panel. Layout and input stay independent of planning.
local Panel = {}
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local ink, muted, accent = rgb(243,246,251),rgb(181,194,214),rgb(122,231,198)
local paper, fill, dark = rgb(18,24,36),rgb(40,51,70),rgb(13,39,36)
local function make(parent,class,props)
	local item = Instance.new(class)
	for key,value in pairs(props) do item[key] = value end
	item.Parent = parent
	return item
end
local function round(item,radius)
	make(item,"UICorner",{CornerRadius = UDim.new(0,radius)})
end

-- Same strings are read by the offline fixtures and the in-client view.
function Panel.rows(view, state, pending, priorities)
	local rows = {}
	local function add(name,text,style)
		if text then table.insert(rows,{Name = name, Text = text, Style = style}) end
	end
	if view then
		add("Goal", view.Goal, "title")
		add("Reason",view.Reason)
		add("Funding",view.Funding,"muted")
		add("Blocker",view.Blocker,view.Kind == "REVIEW" and "accent" or "warning")
		add("NextLabel","Next step","muted")
		add("Next",view.Next)
		add("OtherLabel","Alternative","muted")
		add("Other",view.Alternative)
		add("Hold",view.Hold,"warning")
		add("Skipped",view.Skipped,"muted")
		if view.Account then
			add("AccountLabel",state == "Paused" and "Paused snapshot" or "Account snapshot","muted")
			add("Balances",view.Account)
			add("Access",view.Access,"muted")
			add("Progress",view.Progress,"muted")
		end
	else
		add("Goal", pending and "Checking account…" or (state == "Paused" and "Preview paused" or "Account preview"), "title")
		add("Reason",pending and "Checking balances, access and permanent Mastery."
			or (state == "Paused" and "Resume to read current progress." or "Start to see your first goal, why it comes first and what you still need."))
		add("ReadOnly","Preview only. No game actions or purchases.","accent")
	end
	if priorities then add("Priorities",priorities,"muted") end
	return rows
end

function Panel.new(parent,api,goals)
	local screen = make(nil,"ScreenGui",{Name = "OC2AccountPreview", ResetOnSpawn = false, DisplayOrder = 8})
	local box = make(screen,"Frame",{Name = "Preview", AnchorPoint = Vector2.new(1,0),
		Position = UDim2.new(1,-12,0,12), Size = UDim2.new(1,-24,1,-24), BackgroundColor3 = paper, BorderSizePixel = 0})
	round(box,16)
	make(box,"UISizeConstraint",{MaxSize = Vector2.new(386,574)})
	make(box,"UIStroke",{Color = fill, Thickness = 1})
	local function fixedLabel(name, text, pos, size, color)
		return make(box,"TextLabel",{Name=name,Text=text,Position=pos,Size=size,TextSize=15,
			Font=Enum.Font.GothamMedium,TextColor3=color,TextXAlignment=Enum.TextXAlignment.Left,
			BackgroundTransparency=1,TextTruncate=Enum.TextTruncate.AtEnd})
	end
	fixedLabel("Brand","OC 2.0   /   Read-only",UDim2.fromOffset(16,4),UDim2.new(1,-76,0,44),ink)
	local status = fixedLabel("Status","",UDim2.fromOffset(16,99),UDim2.new(1,-32,0,26),muted)
	local function button(name, label, pos, size, onClick)
		local b = make(box,"TextButton",{Name=name,Text=label,Position=pos,Size=size,TextSize=14,
			Font=Enum.Font.GothamMedium,TextColor3=ink,BackgroundColor3=fill,BorderSizePixel=0,
			AutoButtonColor=true,Selectable=true})
		round(b,9)
		b.Activated:Connect(onClick)
		return b
	end
	button("Close","Close",UDim2.new(1,-67,0,4),UDim2.fromOffset(55,44),function() api:Destroy() end)
	local auto = button("Auto","Full Auto",UDim2.fromOffset(12,53),UDim2.new(0.5,-16,0,44),function() api:SetFullAuto(true) end)
	local saved = button("Saved","My priorities",UDim2.new(0.5,4,0,53),UDim2.new(0.5,-16,0,44),function() api:SetFullAuto(false) end)
	local main = button("Main","Start",UDim2.new(0,12,1,-56),UDim2.new(0.4,-14,0,44),function()
		local _,phase = api:GetPreview()
		if phase == "Running" then api:Pause() elseif phase == "Paused" then api:Resume() else api:Start() end
	end)
	main.BackgroundColor3,main.TextColor3 = accent,dark
	local refresh = button("Refresh","Refresh",UDim2.new(0.4,4,1,-56),UDim2.new(0.32,-10,0,44),function() api:Refresh() end)
	local stop = button("Stop","Stop",UDim2.new(0.72,0,1,-56),UDim2.new(0.28,-12,0,44),function() api:Stop() end)
	local body = make(box,"ScrollingFrame",{Name="Details",Position=UDim2.fromOffset(16,131),
		Size=UDim2.new(1,-28,1,-199),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,
		AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,
		CanvasSize=UDim2.fromOffset(0,0),ClipsDescendants=true})
	make(body,"UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
	local priorityText = #goals > 0 and table.concat(goals,"  →  ") or "Add preferred goals in Config to use My priorities."
	local labels = {}
	local function enabled(b,value)
		b.Interactable,b.Selectable,b.TextTransparency = value,value,value and 0 or 0.48
	end
	local function selectMode(b,selected)
		b.BackgroundColor3 = selected and rgb(25,70,66) or fill
		b.TextColor3 = selected and accent or ink
		b.BorderSizePixel = 0
	end
	local self = {}
	function self:update(state,view,custom,pending)
		status.Text = pending and "Checking account…" or (state == "Running" and "Preview active" or state)
		main.Text = state == "Running" and "Pause" or (state == "Paused" and "Resume" or "Start")
		enabled(saved,#goals > 0)
		enabled(refresh,state == "Running" and not pending)
		enabled(stop,state == "Running" or state == "Paused")
		selectMode(auto,not custom)
		selectMode(saved,custom)
		local showList = custom or #goals == 0
		local active = {}
		for order,row in ipairs(Panel.rows(view,state,pending,showList and priorityText or nil)) do
			local label = labels[row.Name]
			if not label then
				label = make(body,"TextLabel",{Name=row.Name,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,
					Size=UDim2.new(1,-10,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
				labels[row.Name] = label
			end
			active[row.Name] = true
			label.Visible,label.LayoutOrder = true,order
			label.TextSize = row.Style == "title" and 23 or (row.Style == "muted" and 14 or 16)
			label.Font = row.Style == "title" and Enum.Font.GothamBold or Enum.Font.Gotham
			label.TextColor3 = row.Style == "muted" and muted or row.Style == "warning" and rgb(255,207,136)
				or row.Style == "accent" and accent or ink
			if label.Text ~= row.Text then label.Text = row.Text end
		end
		for name,label in pairs(labels) do if not active[name] then label.Visible = false end end
	end
	local closing = false
	function self:destroy() if not closing then screen:Destroy() end end
	screen.Destroying:Connect(function() closing = true api:Destroy() end)
	screen.Parent = parent
	return self
end

return Panel
