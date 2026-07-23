local remodel = require("./remodel")
local process = require("@lune/process")
local stdio = require("@lune/stdio")
local fs = require("@lune/fs")

local argc = #process.args

local usageStr = "Usage: lune run main path/to/place-file.rbxlx (rbxm/rbxmx)"

if argc ~= 1 and argc ~= 2 then
	stdio.ewrite(usageStr)
	process.exit(1)
end

local path = process.args[1]

local ext = ".rbxmx"
if argc == 2 then
	if process.args[2] == "rbxm" then
		ext = ".rbxm"
	elseif process.args[2] ~= "rbxmx" then
		stdio.ewrite("Argument 2 must be either 'rbxm' or 'rbxmx'")
		stdio.ewrite("\t" .. usageStr)
	end
end

local game: DataModel = remodel.readPlaceFile(path) :: any

local function writeRecursive(instance: Instance, path: string)
	for _, child in instance:GetChildren() do
		if #child:GetChildren() > 0 then
			if child:IsA("Folder") or child.Parent == game then
				local newPath = path .. child.Name .. "/"
				fs.writeDir(newPath)
				writeRecursive(child, newPath)
				continue
			elseif child:IsA("LuaSourceContainer") then
				local scriptExt = ".luau"

				if child:IsA("LocalScript") then
					scriptExt = ".client.luau"
				elseif child:IsA("Script") then
					scriptExt = ".server.luau"
				end

				local newPath = path .. child.Name .. "/"
				fs.writeDir(newPath)
				fs.writeFile(newPath .. "init" .. scriptExt, child.Source)
				writeRecursive(child, newPath)
				continue
			end
		end

		local scriptExt = nil
		if child:IsA("LuaSourceContainer") then
			scriptExt = ".luau"

			if child:IsA("LocalScript") then
				scriptExt = ".client.luau"
			elseif child:IsA("Script") then
				scriptExt = ".server.luau"
			end

			fs.writeFile(path .. child.Name .. scriptExt, child.Source)
		else
			remodel.writeModelFile(path .. child.Name .. (scriptExt or ext), child)
		end
	end
end

local head = string.match(process.args[1], "([^/\\]+)")
local gameName = string.match(head, "^([^%.]+)")

local dirPath = "./" .. gameName .. "/"
fs.writeDir(dirPath)

writeRecursive(game, dirPath)
