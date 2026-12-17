{pkgs, ...}: {
  programs.neovim = {
    enable = true;
    package = pkgs.neovim-unwrapped;
    viAlias = true;
    vimAlias = true;
    withRuby = false;
    withPython3 = false;
    plugins = with pkgs.vimPlugins; [
      LazyVim
      everforest
    ];
    extraPackages = with pkgs; [
      ripgrep
      gcc
      tree-sitter
      tinymist
      lua-language-server
      nixd
      basedpyright
      # LazyVim's default formatters for Lua and shell (mason is disabled)
      stylua
      shfmt
    ];
    initLua = ''
      vim.opt.rtp:prepend("${pkgs.vimPlugins.lazy-nvim}")

      require("lazy").setup({
        lockfile = vim.fn.stdpath("data") .. "/lazy-lock.json",
        spec = {
          { "LazyVim/LazyVim", dir = "${pkgs.vimPlugins.LazyVim}", import = "lazyvim.plugins" },
          {
            "sainnhe/everforest",
            dir = "${pkgs.vimPlugins.everforest}",
            lazy = false,
            priority = 1000,
            config = function()
              vim.g.everforest_background = "hard"
              vim.g.everforest_enable_italic = 1
              vim.g.everforest_transparent_background = 2
            end,
          },
          { "LazyVim/LazyVim", opts = { colorscheme = "everforest" } },
          { import = "plugins" },
        },
        defaults = {
          lazy = false,
          version = false,
        },
        install = { colorscheme = { "everforest", "habamax" } },
        checker = {
          enabled = true,
          notify = false,
        },
        performance = {
          rtp = {
            disabled_plugins = {
              "gzip",
              "tarPlugin",
              "tohtml",
              "tutor",
              "zipPlugin",
            },
          },
        },
      })
    '';
  };
  xdg.configFile."nvim/lua" = {
    source = ./lua;
    recursive = true;
  };
}
