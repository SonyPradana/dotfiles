local phpantom = vim.fn.exepath("phpantom_lsp")
if phpantom == "" then
  return {}
end

return {
  -- Konfigurasi PHPantom LSP
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- Nonaktifkan LSP PHP lain jika diperlukan
        rector = { enabled = false },
        intelephense = { enabled = false },
        phptools = { enabled = false },

        -- Tambahkan PHPantom
        phpantom_lsp = {
          cmd = { phpantom },
          filetypes = { "php" },
          root_markers = { ".phpantom.toml", ".git", "composer.json" },
        },
      },
    },
  },
}
