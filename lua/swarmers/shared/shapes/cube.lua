local halfVector = Vector(0.5, 0.5, 0.5)

---@param index integer
---@param shapeEntity ent_swarmer
---@return Vector
local function cube(index, shapeEntity)
	local N = math.ceil(shapeEntity:GetCount() ^ (1 / 3))
	local radius = shapeEntity:GetRadius()

	local mid = (N - 1) * 0.5

	local xi = math.floor(index / (N * N)) % N
	local yi = math.floor(index / N) % N
	local zi = index % N

	-- local scale = N > 1 and N - 1 or 1
	local cx = (xi + math.floor(mid)) % N
	local cy = (yi + math.floor(mid)) % N
	local cz = (zi + math.floor(mid)) % N

	local x = (cx + 0.5) / N
	local y = (cy + 0.5) / N
	local z = (cz + 0.5) / N

	local center = Vector(x, y, z)
	center:Sub(halfVector)

	return center * radius
end

return cube
