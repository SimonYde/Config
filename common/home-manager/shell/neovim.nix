{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.programs.neovim;
in
{
  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      tree-sitter
      gcc
    ];
    programs.neovim = {
      package = pkgs.neovim;
      sideloadInitLua = true;

      defaultEditor = true;

      vimAlias = true;
      vimdiffAlias = true;
      viAlias = true;

      withRuby = false;
      withNodeJs = false;
      withPython3 = false;

      plugins =
        with pkgs.vimPlugins;
        [
          # ----- Workflow -----
          mini-nvim
          snacks-nvim
          vim-sleuth
          friendly-snippets
          catppuccin-nvim
          lazydev-nvim

          # ----- UI -----
          vim-alloy
          tip-vim
        ]
        ++ config.lib.meta.lazyNeovimPlugins [
          # ----- Completion -----
          blink-cmp
          wezterm-types
          nvim-lspconfig

          # ----- Workflow -----
          obsidian-nvim
          conform-nvim
          trouble-nvim
          neogit
          todo-comments-nvim
          img-clip-nvim

          yazi-nvim
          nvim-dap
          nvim-dap-ui

          # ----- UI -----
          lspsaga-nvim
          nvim-ufo
          (nvim-treesitter.withAllGrammars)
          nvim-treesitter-context
          nvim-treesitter-textobjects
          render-markdown-nvim
          which-key-nvim
        ];

      extraPackages = with pkgs; [
        inotify-tools
        tree-sitter
        ghostscript # snacks.nvim PDF rendering
      ];
    };
  };
}
