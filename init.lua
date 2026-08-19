-- =============================================================================
-- init.lua — entry point. Keep minimal.
-- =============================================================================
-- if vim.fn.has("win32") == 1 then
-- 	vim.opt.shell        = "cmd.exe"
-- 	vim.opt.shellcmdflag = "/c"
-- 	vim.opt.shellquote   = ""
-- 	vim.opt.shellxquote  = ""
-- end
require("gaurab.core")
require("gaurab.lazy")
require("gaurab.lsp")
