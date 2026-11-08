AddCSLuaFile()
AddCSLuaFile("swarmers/shared/shapes.lua")

---@module "lua.swarmers.shared.shapes"
local shapes = include("swarmers/shared/shapes.lua")

---@module "lua.swarmers.shared.perlin"
local perlin = include("swarmers/shared/perlin.lua")

---@class ent_swarmer: ENT
---@field GetCount fun(self: ent_swarmer): count: integer
---@field SetCount fun(self: ent_swarmer, newCount: integer)
---@field GetRadius fun(self: ent_swarmer): radius: number
---@field SetRadius fun(self: ent_swarmer, newRadius: number)
---@field GetTime fun(self: ent_swarmer): time: number
---@field SetTime fun(self: ent_swarmer, newTime: number)
---@field GetType fun(self: ent_swarmer): type: string
---@field SetType fun(self: ent_swarmer, newType: string)
---@field GetNoiseScale fun(self: ent_swarmer): noiseScale: number
---@field SetNoiseScale fun(self: ent_swarmer, newNoiseScale: number)
---@field GetNoiseSmooth fun(self: ent_swarmer): noiseSmooth: number
---@field SetNoiseSmooth fun(self: ent_swarmer, newNoiseSmooth: number)
local ENT = ENT

ENT.Type = "anim"

ENT.Category = "Swarmers"
ENT.PrintName = "Swarmer Entity"
ENT.Author = "vlazed"

ENT.Purpose = "Make a collection of points to attach props to"
ENT.Instructions = "Spawn this entity, and then use the Swarmer tool to attach props to it"

ENT.Editable = true
ENT.Spawnable = true

---@param slot integer?
---@return fun(): integer
local function orderer(slot)
	slot = slot or 32
	local i = -1
	return function()
		i = i + 1
		if i < slot then
			return i
		else
			error("Went beyond slot")
		end
	end
end

local function networkEdit(type, order, editProps)
	local edit = { type = type, order = order }
	for key, val in pairs(editProps) do
		edit[key] = val
	end
	return edit
end

---@param ent ENT
---@param type string
---@param order integer
---@param name string
---@param editProps table
local function networkVar(ent, type, order, name, editProps)
	ent:NetworkVar(type ~= "Combo" and type or "String", order, name, {
		KeyName = string.lower(name),
		Edit = networkEdit(type, order, editProps),
	})
end

function ENT:SetupDataTables()
	local intSlot = orderer()
	local floatSlot = orderer()

	networkVar(self, "Combo", intSlot(), "Type", { category = "Shape", text = "cube", values = shapes.shapeType })
	networkVar(self, "Int", intSlot(), "Count", { category = "Shape", min = 1, max = 100 })
	networkVar(self, "Float", floatSlot(), "Radius", { category = "Shape", min = 0.001, max = 1e5 })

	networkVar(self, "Float", floatSlot(), "Time", { min = 0, max = 100 })

	networkVar(self, "Float", floatSlot(), "NoiseScale", { category = "Noise", min = 0, max = 1e5 })
	networkVar(self, "Float", floatSlot(), "NoiseSmooth", { category = "Noise", min = 0.01, max = 1e5 })

	self:NetworkVarNotify("Radius", function(entity, name, old, new)
		self:CalculatePositions()
	end)
	self:NetworkVarNotify("Count", function(entity, name, old, new)
		self:CalculatePositions()
	end)
	self:NetworkVarNotify("Time", function(entity, name, old, new)
		self:CalculatePositions()
	end)
	self:NetworkVarNotify("Type", function(entity, name, old, new)
		self:CalculatePositions()
	end)
	self:NetworkVarNotify("NoiseSmooth", function(entity, name, old, new)
		self:CalculatePositions()
	end)
	self:NetworkVarNotify("NoiseScale", function(entity, name, old, new)
		self:CalculatePositions()
	end)
end

function ENT:SetDefaults()
	self:SetNoiseScale(50)
	self:SetNoiseSmooth(500)
	self:SetCount(16)
	self:SetRadius(150)
end

function ENT:Initialize()
	local Radius = 6
	local mins = Vector(1, 1, 1) * Radius * -0.5
	local maxs = Vector(1, 1, 1) * Radius * 0.5

	---@type Vector[]
	self.locus = {}

	---@type Entity[]
	self.entities = {}

	if SERVER then
		self:SetModel("models/props_junk/watermelon01.mdl")

		-- Don't use the model's physics - create a box instead
		self:PhysicsInitBox(mins, maxs)
		self:SetSolid(SOLID_VPHYSICS)

		-- Set up our physics object here
		local phys = self:GetPhysicsObject()
		if IsValid(phys) then
			phys:Wake()
			phys:EnableGravity(false)
			phys:EnableDrag(false)
		end

		self:DrawShadow(false)
		self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	else
		-- So addons can override this
		self.GripMaterial = Material("sprites/grip")
		self.GripMaterialHover = Material("sprites/grip_hover")
		self.GripDirection = Material("sprites/swarmers_arrow")
	end

	-- Set collision bounds exactly
	self:SetCollisionBounds(mins, maxs)

	self:SetType("cube")
end

-- Copied from base_gmodentity.lua
ENT.MaxWorldTipDistance = 256
function ENT:BeingLookedAtByLocalPlayer()
	local ply = LocalPlayer()
	if not IsValid(ply) then
		return false
	end

	local view = ply:GetViewEntity()
	local dist = self.MaxWorldTipDistance
	dist = dist * dist

	-- If we're spectating a player, perform an eye trace
	if view:IsPlayer() then
		return view:EyePos():DistToSqr(self:GetPos()) <= dist and view:GetEyeTrace().Entity == self
	end

	-- If we're not spectating a player, perform a manual trace from the entity's position
	local pos = view:GetPos()

	if pos:DistToSqr(self:GetPos()) <= dist then
		return util.TraceLine({
			start = pos,
			endpos = pos + (view:GetAngles():Forward() * dist),
			filter = view,
		}).Entity == self
	end

	return false
end

function ENT:Use(activator, caller)
	return
end

function ENT:Validate(visited)
	visited = visited or {}

	if visited[self] then
		return false
	end
	visited[self] = true

	for _, entity in ipairs(self.entities or {}) do
		if IsValid(entity) and entity:GetClass() == self:GetClass() then
			if not entity:Validate(visited) then
				visited[self] = nil
				return false
			end
		end
	end

	visited[self] = nil
	return true
end

function ENT:CalculatePositions()
	self.locus = {}

	local count = self:GetCount()
	local type = self:GetType()

	for i = 1, count do
		local v = shapes.iterate(type, i, self)
		if v then
			table.insert(self.locus, v)
		end
	end
	self.clean = self:Validate()
end

function ENT:DrawEffect(flags)
	local isDepthPass = (
		bit.band(flags, STUDIO_SSAODEPTHTEXTURE) ~= 0 or bit.band(flags, STUDIO_SHADOWDEPTHTEXTURE) ~= 0
	)
	if isDepthPass then
		return
	end

	local cvar = GetConVar("cl_draweffectrings")

	if cvar:GetInt() == 0 then
		return
	end

	-- Don't draw the grip if there's no chance of us picking it up
	local ply = LocalPlayer()
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) then
		return
	end

	local weapon_name = wep:GetClass()
	if weapon_name ~= "weapon_physgun" and weapon_name ~= "gmod_tool" then
		return
	end

	if self:BeingLookedAtByLocalPlayer() then
		render.SetMaterial(self.GripMaterialHover)
	else
		render.SetMaterial(self.GripMaterial)
	end

	local pos = self:GetPos()
	local forward = self:GetForward()

	render.DrawSprite(pos, 16, 16, color_white)

	render.SetMaterial(self.GripDirection)

	debugoverlay.Line(pos, pos + forward, 0.1, color_white, true)
	cam.IgnoreZ(true)
	render.DrawBeam(pos + (forward * -3.01), pos + (forward * (20 - 3.01)), 20, 1, 0, color_white)
	cam.IgnoreZ(false)
end

local noiseVector = Vector()
local attachmentAxisAngles = {
	Angle(0, 0, 0),
	Angle(0, 180, 0),
	Angle(0, 90, 0),
	Angle(0, -90, 0),
	Angle(-90, 0, 0),
	Angle(90, 0, 0),
}
---@param v Vector
function ENT:Perturb(v, i)
	local x, y, z = v.x, v.y, v.z
	local strength = 1 / self:GetNoiseSmooth()
	local time = self:GetTime() - i
	local noise = perlin:noise(x * strength - time, y * strength - time, z * strength - time) * self:GetNoiseScale()
	noiseVector:SetUnpacked(noise, noise, noise)
	v:Add(noiseVector)
end

local ipairs = ipairs
local LocalToWorld = LocalToWorld

function ENT:DrawPoints(flags)
	if not self.clean then
		return
	end

	-- Don't draw the grip if there's no chance of us picking it up
	local ply = LocalPlayer()
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) then
		return
	end

	local weapon_name = wep:GetClass()
	if weapon_name ~= "weapon_physgun" and weapon_name ~= "gmod_tool" then
		return
	end

	cam.Start2D()

	local pos, ang = self:GetPos(), self:GetAngles()
	for i, point in ipairs(self.locus) do
		local v = LocalToWorld(point, angle_zero, pos, ang)
		self:Perturb(v, i)
		local screen = v:ToScreen()
		surface.SetDrawColor(0, 255, 0, 255)
		surface.DrawRect(screen.x, screen.y, 20, 20)
	end
	cam.End2D()
end

function ENT:Draw(flags)
	self:DrawEffect(flags)
	self:DrawPoints(flags)
end

if SERVER then
	function ENT:PreEntityCopy()
		local attachments = {}

		for _, entity in ipairs(self.entities or {}) do
			if IsValid(entity) then
				attachments[#attachments + 1] = {
					entity = entity:EntIndex(),
					axis = math.Clamp(entity:GetNW2Int("swarmer_axis", 1), 1, #attachmentAxisAngles),
					offset = entity:GetNW2Angle("swarmer_angle_offset", angle_zero),
				}
			end
		end

		duplicator.StoreEntityModifier(self, "ent_swarmer_attachments", attachments)
	end

	function ENT:PostEntityPaste(ply, ent, createdEntities)
		local entityMods = ent.EntityMods
		local attachments = entityMods and entityMods.ent_swarmer_attachments
		if not istable(attachments) or not istable(createdEntities) then
			return
		end

		ent.entities = {}
		for _, attachment in ipairs(attachments) do
			if not istable(attachment) or not isnumber(attachment.entity) then
				continue
			end

			local entity = createdEntities[attachment.entity]
			if not IsValid(entity) or entity == ent then
				continue
			end

			local axis = math.Clamp(tonumber(attachment.axis) or 1, 1, #attachmentAxisAngles)
			local offset = isangle(attachment.offset) and attachment.offset or angle_zero

			table.insert(ent.entities, entity)
			entity:SetNW2Entity("swarmer_owner", ent)
			entity:SetNW2Int("swarmer_axis", axis)
			entity:SetNW2Angle("swarmer_angle_offset", offset)
		end

		ent:CalculatePositions()
	end

	function ENT:Think()
		if self.clean then
			local pos, ang = self:GetPos(), self:GetAngles()
			for i, point in ipairs(self.locus) do
				local v = LocalToWorld(point, angle_zero, pos, ang)
				self:Perturb(v, i)
				local entity = self.entities[i]
				if IsValid(entity) then
					local axis = math.Clamp(entity:GetNW2Int("swarmer_axis", 1), 1, 6)
					local offset = entity:GetNW2Angle("swarmer_angle_offset", angle_zero)
					local _, localAng = LocalToWorld(vector_origin, offset, vector_origin, attachmentAxisAngles[axis])
					local _, attachedAng = LocalToWorld(vector_origin, localAng, pos, ang)
					local po = entity:GetPhysicsObject()
					if po then
						po:SetPos(v, true)
						po:SetAngles(attachedAng)
						po:EnableMotion(false)
						po:Wake()
					else
						entity:SetPos(v)
						entity:SetAngles(attachedAng)
					end
				end
			end
		end

		self:NextThink(CurTime())
		return true
	end

	hook.Remove("PlayerSpawnedSENT", "ent_swarmer")
	hook.Add("PlayerSpawnedSENT", "ent_swarmer", function(ply, ent)
		if ent:GetClass() == "ent_swarmer" then
			ent:SetDefaults()
		end
	end)
end
