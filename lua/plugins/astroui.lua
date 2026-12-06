---@type LazySpec
return {
  "AstroNvim/astroui",
  ---@type AstroUIOpts
  opts = {
    -- colours come from the selected theme in lua/themes/ (`:Theme cream` / `:Theme neon`)
    colorscheme = require("themes").get().colorscheme,
    -- each theme's groups go on top of its own colorscheme only, so switching live is clean
    highlights = {
      ayu = require("themes.neon").highlights, -- ayu-dark registers itself as "ayu"
      zenwritten = require("themes.cream").highlights,
    },
    status = {
      attributes = {
        mode = { bold = true },
      },
      -- a function so heirline picks up the active theme's colours on every switch
      colors = function(colors)
        return vim.tbl_extend("force", colors, require("themes").get().status)
      end,
    },
    -- Icons can be configured throughout the interface
    icons = {
      -- configure the loading of the lsp in the status line
      LSPLoading1 = "⠋",
      LSPLoading2 = "⠙",
      LSPLoading3 = "⠹",
      LSPLoading4 = "⠸",
      LSPLoading5 = "⠼",
      LSPLoading6 = "⠴",
      LSPLoading7 = "⠦",
      LSPLoading8 = "⠧",
      LSPLoading9 = "⠇",
      LSPLoading10 = "⠏",
    },
  },
}
