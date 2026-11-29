-- Black and white (grayscale) theme with a transparent background, to match ghostty looks/black.
-- Previous theme: tokyonight (transparent).
return {
  {
    "slugbyte/lackluster.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      tweak_background = {
        normal = "none",
        telescope = "none",
        -- menus/popups stay solid; lackluster's README says transparent ones are hard to read
        menu = "default",
        popup = "default",
      },
    },
  },
  { "LazyVim/LazyVim", opts = { colorscheme = "lackluster" } },
}
