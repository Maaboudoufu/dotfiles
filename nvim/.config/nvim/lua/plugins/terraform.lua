-- LazyVim's terraform extra calls the terraform binary. Use OpenTofu where only that is installed.
if vim.fn.executable("terraform") == 1 or vim.fn.executable("tofu") == 0 then
  return {}
end

return {
  {
    "mfussenegger/nvim-lint",
    opts = { linters_by_ft = { terraform = { "tofu" }, tf = { "tofu" } } },
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        terraform = { "tofu_fmt" },
        tf = { "tofu_fmt" },
        ["terraform-vars"] = { "tofu_fmt" },
      },
    },
  },
}
