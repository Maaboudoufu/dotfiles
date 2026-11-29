-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function(args)
    vim.diagnostic.enable(false, { bufnr = args.buf })
  end,
})

-- Transparent UI chrome: lackluster paints tabs/statusline/sidebars solid grey, which looks
-- patchy over ghostty's transparent background. Strip bg from those groups (keep cursorline/selection).
local function clear_chrome_bg()
  for name, hl in pairs(vim.api.nvim_get_hl(0, {})) do
    if
      hl.bg
      and (name:match("^BufferLine") or name:match("^StatusLine") or name:match("^TabLine") or name:match("^WinBar") or name:match("^lualine") or name:match("^NeoTree"))
      and not name:match("CursorLine")
    then
      hl.bg = nil
      vim.api.nvim_set_hl(0, name, hl)
    end
  end
end
-- schedule: run after bufferline/lualine re-apply their own highlights
vim.api.nvim_create_autocmd("ColorScheme", { callback = function() vim.schedule(clear_chrome_bg) end })
vim.schedule(clear_chrome_bg)
