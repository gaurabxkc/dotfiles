-- =============================================================================
-- compat.lua: old Neovim API names that plugins still call.
--
-- Some plugins (plenary, telescope-ui-select, jupytext, lualine, otter, ...)
-- use functions Neovim has deprecated. Each one below is pointed at its
-- replacement, which clears `:checkhealth vim.deprecated` and keeps those
-- plugins working once Neovim deletes the old names (0.15 for most of them).
--
-- Must load before any plugin, so it is the first require in core/init.lua.
-- To see whether an entry is still needed, comment it out, use the editor for a
-- while, and run `:checkhealth vim.deprecated`.
-- =============================================================================

-- vim.F.if_nil -> vim.nonnil
if vim.nonnil then
	vim.F = vim.F or {}
	vim.F.if_nil = vim.nonnil
end

-- vim.uri_* -> vim.uri.*
if type(vim.uri) == "table" then
	vim.uri_from_bufnr = vim.uri.from_buf
	vim.uri_from_fname = vim.uri.from_fname
	vim.uri_to_bufnr = vim.uri.to_buf
	vim.uri_to_fname = vim.uri.to_fname
end

-- vim.validate({ name = { value, type, optional_or_msg } })
--   -> vim.validate(name, value, type, optional_or_msg)
-- Only the table form is translated; normal calls pass straight through.
local validate = vim.validate
local aliases = { n = "number", s = "string", t = "table", b = "boolean", f = "function", c = "callable" }

local function expand(validator)
	if type(validator) == "string" then
		return aliases[validator] or validator
	elseif type(validator) == "table" and not vim.is_callable(validator) then
		return vim.tbl_map(expand, validator)
	end
	return validator
end

---@diagnostic disable-next-line: duplicate-set-field
vim.validate = function(name, value, validator, ...)
	if validator ~= nil or type(name) ~= "table" then
		return validate(name, value, validator, ...)
	end
	for param, spec in vim.spairs(name) do
		local ok, err = pcall(validate, param, spec[1], expand(spec[2]), spec[3])
		if not ok then
			error(err, 2)
		end
	end
end
