---@param index integer
---@param shapeEntity ent_swarmer
---@return Vector
local function sphere(index, shapeEntity)
	local N = shapeEntity:GetCount()
	local R = shapeEntity:GetRadius()

	local zi = 1 - 2 * index / (N - 1)
	local ri = math.sqrt(1 - zi * zi)
	local thetai = math.pi * (3 - math.sqrt(5)) * index

	local xi = R * ri * math.cos(thetai)
	local yi = R * ri * math.sin(thetai)
	zi = R * zi

	return Vector(xi, yi, zi)
end

return sphere
