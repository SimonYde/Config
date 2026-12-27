inputs: [
  inputs.neovim-nightly.overlays.default
  inputs.nur.overlays.default
  inputs.nix-cachyos-kernel.overlays.pinned

  (
    final: prev:
    let
      mkDate =
        { lastModifiedDate, ... }:
        (final.lib.concatStringsSep "-" [
          (builtins.substring 0 4 lastModifiedDate)
          (builtins.substring 4 2 lastModifiedDate)
          (builtins.substring 6 2 lastModifiedDate)
        ]);

      inherit (prev) config;
      inherit (prev.stdenv.hostPlatform) system;
    in
    {
      stable = import inputs.stable { inherit system config; };

      # inherit (final.stable) heroic;

      nushell-wrapped = final.writeTextFile {
        name = "nushell-wrapped";

        executable = true;
        destination = "/bin/nu";
        passthru.shellPath = "/bin/nu";

        text = # bash
          ''
            #!/usr/bin/env -S bash --login
            exec ${final.nushell}/bin/nu "$@"
          '';
      };

      inherit (inputs.rustaceanvim.packages.${system}) codelldb;
      inherit (inputs.typst-languagetool.packages.${system}) typst-languagetool-lsp;

      # The upstream flake uses a commit hash as the version, which newer
      # nixpkgs rejects in the Python metadata check.
      grawlix = inputs.grawlix.packages.${system}.default.overrideAttrs (_: {
        dontCheckPythonMetadata = true;
      });

      # devenv 2.4.0 pins Nix 2.35, which is incompatible with libgit2 2.0.
      # Nix 2.35 in nixpkgs is built against libgit2 1.x.
      devenv = prev.devenv.override {
        nixVersions = prev.nixVersions.extend (
          _: super: {
            nixComponents_git = super.nixComponents_git.overrideScope (
              _: _: {
                inherit (prev) libgit2;
              }
            );
          }
        );
      };

      comma = prev.comma.override {
        nix = inputs.lix.packages.${system}.default;
      };

      nixpkgs-review = prev.nixpkgs-review.override {
        nix = inputs.lix.packages.${system}.default;
        # FIXME: ugly hack
        nix-eval-jobs = inputs.lix.packages.${final.stdenv.hostPlatform.system}.nix-eval-jobs;
      };

      nix-direnv = prev.nix-direnv.override {
        nix = inputs.lix.packages.${system}.default;
      };

      nix-init = prev.nix-init.override {
        nix = inputs.lix.packages.${system}.default;
      };

      nix-update = prev.nix-update.override {
        nix = inputs.lix.packages.${system}.default;
      };

      nurl = prev.nurl.override {
        nix = inputs.lix.packages.${system}.default;
      };

      agenix = inputs.agenix.packages.${system}.default.override {
        nix = inputs.lix.packages.${system}.default;
        ageBin = prev.lib.getExe final.rage;
      };
      # The upstream flake uses a non-PEP-440 version, which newer nixpkgs
      # rejects in the Python metadata check.
      audiobook-dl = inputs.audiobook-dl.packages.${system}.default.overrideAttrs (_: {
        dontCheckPythonMetadata = true;
      });
      etilbudsavis-cli = inputs.etilbudsavis-cli.packages.${system}.default;

      rbw = prev.rbw.overrideAttrs (
        finalAttrs: _: {
          pname = "rbw-ng";
          version = "1.22.1";
          src = final.fetchFromGitHub {
            owner = "TimotheFCN";
            repo = "rbw-ng";
            tag = finalAttrs.version;
            hash = "sha256-5MQ+bl6aQHA0xfamGltw5EfbsWvGiujghzwaXB/CL+g=";
          };

          cargoDeps = final.rustPlatform.fetchCargoVendor {
            inherit (finalAttrs) pname version src;
            hash = "sha256-75uq2rCWeu8wk7l6cijpPftMX7e+iLg4cql+jlZGw0s=";
          };
        }
      );

      adguard-exporter = final.buildGoModule {
        pname = "adguard-exporter";
        version = mkDate inputs.adguard-exporter;
        src = inputs.adguard-exporter;

        vendorHash = "sha256-fDSR0+INsVBD5XauPdSETMNJZkrIbpKwZ/6Tb2Po4fY=";
        meta.mainProgram = "adguard-exporter";
      };

      inherit (inputs.kattis-cli.packages.${system}) kattis-test kattis-cli;

      vimPlugins = prev.vimPlugins.extend (
        _: _: {
          inherit (inputs.rustaceanvim.packages.${system}) rustaceanvim;

          mini-nvim = prev.vimUtils.buildVimPlugin {
            version = mkDate inputs.mini-nvim;
            pname = "mini.nvim";
            src = inputs.mini-nvim;
          };

          nvim-lspconfig = prev.vimUtils.buildVimPlugin {
            version = mkDate inputs.nvim-lspconfig;
            pname = "nvim-lspconfig";
            src = inputs.nvim-lspconfig;
          };

          tip-vim = prev.vimUtils.buildVimPlugin {
            version = mkDate inputs.tip-vim;
            pname = "tip.vim";
            src = inputs.tip-vim;
          };

          trouble-nvim = prev.vimPlugins.trouble-nvim.overrideAttrs {
            src = inputs.trouble-nvim;
            version = mkDate inputs.trouble-nvim;
            nvimSkipModule = [
              "trouble.docs"
            ];
          };

          vim-alloy = prev.vimUtils.buildVimPlugin {
            version = mkDate inputs.vim-alloy;
            pname = "vim-alloy";
            src = inputs.vim-alloy;
          };

          wezterm-types =
            (prev.vimUtils.buildVimPlugin {
              version = mkDate inputs.wezterm-types;
              pname = "wezterm-types";
              src = inputs.wezterm-types;
            }).overrideAttrs
              {
                nvimSkipModule = [
                  "wezterm"
                ];

              };
        }
      );
    }
  )
]
