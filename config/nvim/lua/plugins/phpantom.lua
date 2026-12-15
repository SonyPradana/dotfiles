local candidates = {
  vim.fn.exepath("phpantom_lsp"),
  vim.fs.normalize("~/www/phpantom_lsp/target/release/phpantom_lsp"),
}
local phpantom = nil
for _, path in ipairs(candidates) do
  if path ~= "" and vim.fn.executable(path) == 1 then
    phpantom = path
    break
  end
end
if not phpantom then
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
        phpantom = {
          cmd = { phpantom },
          filetypes = { "php" },
          root_markers = { "composer.json", ".git" },
        },
      },
    },
  },
}
