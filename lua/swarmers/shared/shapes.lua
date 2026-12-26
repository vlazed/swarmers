---@alias ShapeIteratorFuzzy fun(index: integer, shapeProps: ent_swarmer): Vector?
---@alias ShapeIterator fun(index: integer, shapeProps: ent_swarmer): Vector

---@class Shapes
local shapes = {}

---@type table<string, ShapeIterator>
shapes.shapeIterators = {}

---@type table<string, string>
shapes.shapeType = {}

---@type string[]
local files = file.Find("swarmers/shared/shapes/*.lua", "LUA")
for i, shape in ipairs(files) do
	local shapeName = string.gsub(shape, ".lua", "")
	shapes.shapeType[string.NiceName(shapeName)] = shapeName

	local path = Format("swarmers/shared/shapes/%s.lua", shapeName)
	if file.Exists(path, "LUA") then
		shapes.shapeIterators[shapeName] = include(path)
	end
end

---@param shapeType string
---@param index integer
---@param shapeEntity ent_swarmer
---@return Vector?
function shapes.iterate(shapeType, index, shapeEntity)
	return shapes.shapeIterators[shapeType] and shapes.shapeIterators[shapeType](index, shapeEntity) or vector_origin
end

return shapes
