local TOOL = TOOL

TOOL.Category = "Stop Motion Helper"
TOOL.Name = "#tool.swarmer.name"
TOOL.Command = nil
TOOL.ConfigName = ""

---@enum SwarmerAction
local swarmerActions = {
	request = 0,
	settings = 1,
	detach = 2,
	list = 3,
}
local netCount = math.ceil(math.log(table.Count(swarmerActions) + 1, 2))

local AXES = {
	{ name = "+X" },
	{ name = "-X" },
	{ name = "+Y" },
	{ name = "-Y" },
	{ name = "+Z" },
	{ name = "-Z" },
}

local NET_NAME = "swarmer_tool"
if SERVER then
	util.AddNetworkString(NET_NAME)
end

local function sendAttachments(ply, swarmer)
	net.Start(NET_NAME)
	net.WriteUInt(swarmerActions.list, netCount)
	net.WriteEntity(swarmer)

	local attachments = {}
	for _, entity in ipairs(swarmer.entities or {}) do
		if IsValid(entity) then
			attachments[#attachments + 1] = entity
		end
	end

	net.WriteUInt(#attachments, 16)
	for _, entity in ipairs(attachments) do
		net.WriteEntity(entity)
	end
	net.Send(ply)
end

if SERVER then
	net.Receive(NET_NAME, function(_, ply)
		local action = net.ReadUInt(netCount)
		local swarmer = net.ReadEntity()
		local weapon = ply:GetActiveWeapon()
		if
			not IsValid(swarmer)
			or swarmer:GetClass() ~= "ent_swarmer"
			or not IsValid(weapon)
			or weapon:GetClass() ~= "gmod_tool"
			or weapon:GetMode() ~= TOOL:GetMode()
			or weapon:GetNW2Entity("swarmer_selected_entity") ~= swarmer
		then
			return
		end

		if action == swarmerActions.request then
			sendAttachments(ply, swarmer)
			return
		end

		if action ~= swarmerActions.settings and action ~= swarmerActions.detach then
			return
		end

		local entity = net.ReadEntity()
		if not IsValid(entity) or not table.HasValue(swarmer.entities or {}, entity) then
			return
		end

		if action == swarmerActions.settings then
			local axis = net.ReadUInt(3)
			local offset = net.ReadAngle()
			if axis < 1 or axis > #AXES then
				return
			end

			entity:SetNW2Int("swarmer_axis", axis)
			entity:SetNW2Angle("swarmer_angle_offset", offset)
			return
		end

		if action == swarmerActions.detach then
			table.RemoveByValue(swarmer.entities, entity)
			if entity:GetNW2Entity("swarmer_owner") == swarmer then
				entity:SetNW2Entity("swarmer_owner", NULL)
			end
			swarmer:CalculatePositions()
			sendAttachments(ply, swarmer)
		end
	end)
end

local lastSwarmer = NULL
local lastValidSwarmer = false
local panelNeedsRefresh = true

function TOOL:Think()
	if not CLIENT then
		return
	end

	local currentSwarmer = self:GetSelectedSwarmer()
	local currentValid = IsValid(currentSwarmer)
	local selectionChanged = currentSwarmer ~= lastSwarmer or currentValid ~= lastValidSwarmer
	if not selectionChanged and not panelNeedsRefresh then
		return
	end

	lastSwarmer = currentSwarmer
	lastValidSwarmer = currentValid
	panelNeedsRefresh = false
	self:RebuildControlPanel(currentSwarmer)

	if currentValid and selectionChanged then
		net.Start(NET_NAME)
		net.WriteUInt(swarmerActions.request, netCount)
		net.WriteEntity(currentSwarmer)
		net.SendToServer()
	end
end

function TOOL:GetSelectedSwarmer()
	return self:GetWeapon():GetNW2Entity("swarmer_selected_entity")
end

---@param entity ent_swarmer
function TOOL:SetSelectedSwarmer(entity)
	self:GetWeapon():SetNW2Entity("swarmer_selected_entity", entity)
end

---Remove all swarmers
---@param tr table|TraceResult
---@return boolean
function TOOL:Reload(tr)
	local entity = tr.Entity
	if not IsValid(entity) or entity:IsPlayer() then
		return false
	end

	if CLIENT then
		return true
	end

	return true
end

---Attach an entity to the selected swarmer.
---@param tr table|TraceResult
---@return boolean
function TOOL:LeftClick(tr)
	local entity = tr.Entity
	if not IsValid(entity) or entity:IsPlayer() then
		return false
	end

	local swarmer = self:GetSelectedSwarmer()
	if not IsValid(swarmer) or swarmer == entity then
		return false
	end

	if CLIENT then
		return true
	end

	if IsValid(entity:GetNW2Entity("swarmer_owner")) then
		return false
	end

	swarmer.entities = swarmer.entities or {}
	if table.HasValue(swarmer.entities, entity) then
		return false
	end

	local i = table.insert(swarmer.entities, entity)
	if entity:GetClass() == "ent_swarmer" and not swarmer:Validate() then
		table.remove(swarmer.entities, i)
		swarmer:CalculatePositions()
		return false
	end

	entity:SetNW2Entity("swarmer_owner", swarmer)
	entity:SetNW2Int("swarmer_axis", entity:GetNW2Int("swarmer_axis", 1))
	entity:SetNW2Angle("swarmer_angle_offset", entity:GetNW2Angle("swarmer_angle_offset", angle_zero))
	swarmer:CalculatePositions()
	sendAttachments(self:GetOwner(), swarmer)
	return true
end

---Select a swarmer entity
---@param tr table|TraceResult
---@return boolean
function TOOL:RightClick(tr)
	local entity = tr.Entity
	if not IsValid(entity) or entity:GetClass() ~= "ent_swarmer" then
		return false
	end

	if CLIENT then
		return true
	end

	self:SetSelectedSwarmer(entity)
	sendAttachments(self:GetOwner(), entity)
	return true
end

if SERVER then
	return
end

TOOL:BuildConVarList()

local function sendSettings(swarmer, entity, axis, offset)
	if not IsValid(swarmer) or not IsValid(entity) then
		return
	end

	net.Start(NET_NAME)
	net.WriteUInt(swarmerActions.settings, netCount)
	net.WriteEntity(swarmer)
	net.WriteEntity(entity)
	net.WriteUInt(axis, 3)
	net.WriteAngle(offset)
	net.SendToServer()
end

---Get a nicely formatted model name
---@param entity Entity
---@return string
local function getModelNameNice(entity)
	local mdl = string.Split(entity:GetModel() or "", "/")
	mdl = mdl[#mdl]
	return string.NiceName(string.sub(mdl, 1, #mdl - 4))
end

local attachedEntities = {}

---@param cPanel ControlPanel
---@param swarmer ent_swarmer
local function buildPanel(cPanel, swarmer)
	cPanel:Clear()
	cPanel:Help("#tool.swarmer.help1")

	if not IsValid(swarmer) then
		cPanel:Help("#tool.swarmer.select")
		return
	end

	cPanel:Help("#tool.swarmer.attach")

	local list = vgui.Create("DScrollPanel", cPanel)
	list:SetTall(450)
	cPanel:AddItem(list)

	local entities = attachedEntities[swarmer:EntIndex()] or {}
	if #entities == 0 then
		local empty = vgui.Create("DLabel", list)
		empty:SetText(language.GetPhrase("tool.swarmer.empty"))
		empty:Dock(TOP)
		empty:DockMargin(4, 4, 4, 8)
		empty:SizeToContents()
		return
	end

	for i, entity in ipairs(entities) do
		if not IsValid(entity) then
			continue
		end

		local row = vgui.Create("DPanel", list)
		row:SetTall(154)
		row:Dock(TOP)
		row:DockMargin(0, 0, 0, 5)

		local icon = vgui.Create("SpawnIcon", row)
		icon:SetPos(6, 6)
		icon:SetSize(32, 32)
		icon:SetModel(entity:GetModel())
		icon:SetTooltip(entity:GetClass())
		icon:SetMouseInputEnabled(false)

		local name = vgui.Create("DLabel", row)
		name:SetPos(44, 8)
		name:SetText(Format("[%d] %s: %s", i, getModelNameNice(entity), tostring(entity)))
		name:SizeToContents()
		name:SetDark(true)

		local detach = vgui.Create("DButton", row)
		detach:SetPos(44, 30)
		detach:SetSize(72, 22)
		detach:SetText(language.GetPhrase("tool.swarmer.detach"))
		detach:SetDark(true)
		function detach:DoClick()
			net.Start(NET_NAME)
			net.WriteUInt(swarmerActions.detach, netCount)
			net.WriteEntity(swarmer)
			net.WriteEntity(entity)
			net.SendToServer()
		end

		local axis = math.Clamp(entity:GetNW2Int("swarmer_axis", 1), 1, #AXES)
		local angleOffset = entity:GetNW2Angle("swarmer_angle_offset", angle_zero)
		local axisChoice = vgui.Create("DComboBox", row)
		axisChoice:SetPos(6, 43)
		axisChoice:SetSize(120, 22)
		axisChoice:SetValue(language.GetPhrase("tool.swarmer.forward_axis") .. ": " .. AXES[axis].name)
		for axisId, axisData in ipairs(AXES) do
			axisChoice:AddChoice(axisData.name, axisId)
		end

		local function updateSettings(newAxis, newOffset)
			sendSettings(swarmer, entity, newAxis, newOffset)
		end

		function axisChoice:OnSelect(_, _, data)
			axis = data
			self:SetValue(language.GetPhrase("tool.swarmer.forward_axis") .. ": " .. AXES[axis].name)
			updateSettings(axis, angleOffset)
		end

		local sliders = {
			{ name = language.GetPhrase("tool.swarmer.pitch_offset"), key = "p", value = angleOffset.p },
			{ name = language.GetPhrase("tool.swarmer.yaw_offset"), key = "y", value = angleOffset.y },
			{ name = language.GetPhrase("tool.swarmer.roll_offset"), key = "r", value = angleOffset.r },
		}
		for i, setting in ipairs(sliders) do
			local key = setting.key
			local slider = vgui.Create("DNumSlider", row)
			slider:SetPos(4, 70 + (i - 1) * 25)
			slider:SetSize(250, 24)
			slider:SetText(setting.name)
			slider:SetDark(true)
			slider:SetMin(-180)
			slider:SetMax(180)
			slider:SetDecimals(1)
			slider:SetValue(setting.value)
			function slider:OnValueChanged(value)
				angleOffset[key] = value
				updateSettings(axis, angleOffset)
			end
		end
	end
end

net.Receive(NET_NAME, function()
	local action = net.ReadUInt(netCount)
	if action ~= swarmerActions.list then
		return
	end

	local swarmer = net.ReadEntity()
	local count = net.ReadUInt(16)
	local entities = {}
	for i = 1, count do
		entities[i] = net.ReadEntity()
	end

	if IsValid(swarmer) then
		attachedEntities[swarmer:EntIndex()] = entities
		panelNeedsRefresh = true
	end
end)

function TOOL.BuildCPanel(cPanel, swarmer)
	buildPanel(cPanel, swarmer)
end

TOOL.Information = {
	{ name = "left", stage = 0 },
	{ name = "right", stage = 0 },
	{ name = "reload" },
}
