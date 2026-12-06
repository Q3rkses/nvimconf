-- Theme selection: `:Theme cream` / `:Theme neon` (tab-completes).
-- The choice is per machine, kept in stdpath("state")/theme (outside the repo), so
-- switching never shows up as a git change. $NVIM_THEME overrides it for one session.
-- Each theme module (lua/themes/<name>.lua) provides:
--   colorscheme  the base colorscheme to load
--   highlights   groups AstroUI applies on top of it
--   status       heirline colours (see plugins/astroui.lua)
local M = {}

M.names = { "cream", "neon" }
M.default = "neon" -- used until a theme is picked on this machine

local state_file = vim.fn.stdpath "state" .. "/theme"

local function valid(name) return name and vim.tbl_contains(M.names, name) end

--- The theme saved for this machine (or the default)
function M.saved()
  local env = vim.env.NVIM_THEME
  if valid(env) then return env end
  local ok, lines = pcall(vim.fn.readfile, state_file)
  local name = ok and lines[1] and vim.trim(lines[1]) or nil
  return valid(name) and name or M.default
end

M.current = M.saved()

---@param name? string theme name, defaults to the active one
function M.get(name) return require("themes." .. (name or M.current)) end

--- Switch to a theme now and remember it for next time
---@param name string
function M.set(name)
  if not valid(name) then
    vim.notify(("unknown theme %q (pick one of: %s)"):format(name, table.concat(M.names, ", ")), vim.log.levels.ERROR)
    return
  end
  M.current = name
  vim.fn.mkdir(vim.fn.fnamemodify(state_file, ":h"), "p")
  vim.fn.writefile({ name }, state_file)
  -- AstroUI puts the theme's highlights on top and heirline re-reads its status
  -- colours on every ColorScheme, so the whole UI follows
  vim.cmd.colorscheme(M.get(name).colorscheme)
end

vim.api.nvim_create_user_command("Theme", function(args)
  if args.args == "" then
    vim.notify("theme: " .. M.current .. "  (available: " .. table.concat(M.names, ", ") .. ")")
  else
    M.set(args.args)
  end
end, {
  nargs = "?",
  desc = "Show or switch the colour theme (cream / neon)",
  complete = function(lead)
    return vim.tbl_filter(function(n) return n:find(lead, 1, true) == 1 end, M.names)
  end,
})

return M
