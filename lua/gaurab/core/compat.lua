local function flatten_values(values, output)
	output = output or {}
	for _, value in ipairs(values) do
		if type(value) == "table" then
			flatten_values(value, output)
		else
			output[#output + 1] = value
		end
	end
	return output
end

if vim.tbl_flatten then
	vim.tbl_flatten = function(...)
		if select("#", ...) == 1 and type((...)) == "table" then
			return flatten_values((...))
		end
		return flatten_values({ ... })
	end
end

local original_validate = vim.validate
if original_validate then
	vim.validate = function(...)
		if select("#", ...) == 1 and type((...)) == "table" then
			local validators = (...)
			for name, spec in pairs(validators) do
				local value = spec[1]
				local expected_type = spec[2]
				local optional = spec[3]

				if value == nil then
					if not optional then
						error(("invalid value for %s: expected %s, got nil"):format(name, expected_type), 2)
					end
				elseif expected_type ~= nil and type(value) ~= expected_type then
					error(("invalid value for %s: expected %s, got %s"):format(name, expected_type, type(value)), 2)
				end
			end
			return true
		end

		return original_validate(...)
	end
end