-- Independent binary reader, not the Rojo writer. Export manifest without an XML round trip.
local input, output = ...
local place = fs.read(input, "rbxl")
local rows = {}
for _, obj in ipairs(place:GetDescendants()) do
	local row = {path = obj:GetFullName(), kind = obj.ClassName}
	if obj.ClassName == "Script" or obj.ClassName == "LocalScript" or obj.ClassName == "ModuleScript" then
		row.source = tostring(obj.Source)
	elseif obj.ClassName == "BoolValue" then
		row.value = obj.Value
	end
	table.insert(rows, row)
end
fs.write(output, rows, "json")
