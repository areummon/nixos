return {
  { "mason-org/mason.nvim", enabled = false },
  { "mason-org/mason-lspconfig.nvim", enabled = false },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        rust_analyzer = {},
        hls = {},
        clangd = {},
        zls = {},
        tinymist = {},
        lua_ls = {},
        nixd = {},
        basedpyright = {},
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "rust",
        "haskell",
        "zig",
        "nix",
        "typst",
      },
    },
  },
}
