{
  description = "NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    stable.url = "github:NixOS/nixpkgs/nixos-26.05";
    nur = {
      url = "github:nix-community/NUR";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
      };
    };

    # Hacking around duplicate inputs
    systems.url = "github:nix-systems/default";
    flake-utils = {
      url = "github:numtide/flake-utils";
      inputs.systems.follows = "systems";
    };
    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-compat.url = "github:edolstra/flake-compat";
    pre-commit-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-compat.follows = "flake-compat";
      };
    };
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # NixOS modules
    arcana = {
      url = "git+ssh://git@git.afnix.fr/arcana/arcana.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
    };

    nh = {
      url = "github:nix-community/nh";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    adguard-exporter = {
      url = "github:henrywhitaker3/adguard-exporter/9d49a564a88d46d32a5fa5afa42b620e2ce40af7";
      flake = false;
    };

    ncro = {
      url = "github:feel-co/ncro";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    musnix = {
      url = "github:musnix/musnix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl = {
      url = "github:nix-community/nixos-wsl";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-compat.follows = "flake-compat";
      };
    };

    gramps-web-nix = {
      # Native Nix packaging for Gramps Web, used by common/services/gramps-web.nix
      url = "github:nSimonFR/gramps-web-nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
      };
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    secrets = {
      url = "git+ssh://git@github.com/SimonYde/secrets.git";
      flake = false;
    };

    trackerlist = {
      url = "github:ngosang/trackerslist";
      flake = false;
    };

    lix = {
      url = "git+https://gerrit.lix.systems/lix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        pre-commit-hooks.follows = "pre-commit-hooks";
        flake-compat.follows = "flake-compat";
        nix_2_18.inputs.nixpkgs.follows = "nixpkgs";
      };
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        pre-commit.follows = "pre-commit-hooks";
        rust-overlay.follows = "rust-overlay";
      };
    };

    # home-manager modules
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    neovim-nightly = {
      url = "github:nix-community/neovim-nightly-overlay";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
      };
    };
    mini-nvim = {
      url = "github:echasnovski/mini.nvim";
      flake = false;
    };
    nvim-lspconfig = {
      url = "github:neovim/nvim-lspconfig";
      flake = false;
    };
    wezterm-types = {
      url = "github:gonstoll/wezterm-types";
      flake = false;
    };
    trouble-nvim = {
      url = "github:folke/trouble.nvim";
      flake = false;
    };
    vim-alloy = {
      url = "github:grafana/vim-alloy";
      flake = false;
    };
    tip-vim = {
      url = "github:SimonYde/tip.vim";
      flake = false;
    };
    rustaceanvim = {
      url = "github:mrcjkb/rustaceanvim/v9.2.1";
      inputs = {
        flake-parts.follows = "flake-parts";
        neovim-nightly-overlay.follows = "neovim-nightly";
        nixpkgs.follows = "nixpkgs";
      };
    };

    firefox-csshacks = {
      url = "github:MrOtherGuy/firefox-csshacks";
      flake = false;
    };
    betterfox = {
      url = "github:yokoffing/Betterfox";
      flake = false;
    };

    tinted-schemes = {
      url = "github:tinted-theming/schemes";
      flake = false;
    };
    stylix = {
      url = "github:danth/stylix";
      inputs = {
        flake-parts.follows = "flake-parts";
        nixpkgs.follows = "nixpkgs";
        nur.follows = "nur";
        systems.follows = "systems";
        tinted-schemes.follows = "tinted-schemes";
      };
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
      };
    };

    walker = {
      url = "github:abenz1267/walker";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
      };
    };

    waybar = {
      url = "github:Alexays/Waybar";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-compat.follows = "flake-compat";
      };
    };

    voxtype = {
      url = "github:peteonrails/voxtype/v1.1.1";
    };

    # My flakes
    etilbudsavis-cli = {
      url = "github:SimonYde/etilbudsavis-cli";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };

    typst-languagetool = {
      url = "gitlab:SimonYde/typst-languagetool.nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };

    kattis-cli = {
      url = "github:SimonYde/kattis-cli.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    grawlix = {
      url = "github:SimonYde/grawlix.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    audiobook-dl = {
      url = "github:jo1gi/audiobook-dl";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };
  };

  nixConfig = {
    extra-substituters = [
      "https://simonyde.cachix.org"
    ];
    extra-trusted-public-keys = [
      "simonyde.cachix.org-1:8NLbpUJlsbus5yewqulyiHTxXR6ZtWF0p0O1bRYS94w="
    ];
  };

  outputs =
    inputs:
    with import ./utils/mkConfig.nix {
      inherit inputs;
      username = "syde";
      patches =
        p: with p; {
          nixpkgs = [
            (npr 586160 "sha256-PHK6JiCTffKApdWCi22sAATibWvy0COe8dLc3MsJI44=") # netbird 0.85.1
          ];
        };
    }; {
      legacyPackages.x86_64-linux = pkgs;

      checks.x86_64-linux = {
        pre-commit-check = inputs.pre-commit-hooks.lib.x86_64-linux.run {
          src = ./.;
          hooks = {
            nixfmt.enable = true;
            stylua.enable = true;
            deadnix.enable = true;
            statix.enable = true;
            pretty-format-json = {
              enable = true;
              args = [
                "--autofix"
                "--no-ensure-ascii"
              ];
            };
          };
          package = pkgs.prek;
        };
      };

      devShells.x86_64-linux.default = pkgs.mkShellNoCC {
        inherit (inputs.self.checks.x86_64-linux.pre-commit-check) shellHook;
        buildInputs = inputs.self.checks.x86_64-linux.pre-commit-check.enabledPackages;
        packages = with pkgs; [
          (inputs.arcana.packages.x86_64-linux.arcana.override {
            inherit (inputs.lix.packages.x86_64-linux) nix-eval-jobs;
          })

          cachix
          just
          stow
          kanidm_1_12
        ];
      };

      homeConfigurations = {
        stub = mkHome { username = "syde"; };
      };

      nixosConfigurations = inputs.self.arcanaHive.nodes;

      allMachines =
        let
          toLink = name: value: {
            inherit name;
            path = value.config.system.build.toplevel;
          };
          links = pkgs.lib.mapAttrsToList toLink inputs.self.nixosConfigurations;
        in
        pkgs.linkFarm "all-machines" links;

      arcanaHive = inputs.arcana.lib.makeHive {
        meta = hiveMeta;

        eunomia = mkSystem {
          hostname = "eunomia";
        };

        hestia = mkSystem {
          hostname = "hestia";
        };

        icarus = mkSystem {
          hostname = "icarus";
          allowLocalDeployment = true;
        };

        icarus-wsl = mkWslSystem {
          hostname = "icarus";
        };

        sisyphos-wsl = mkWslSystem {
          hostname = "sisyphos";
        };

        iso = mkSystem {
          hostname = "iso";
        };

        perdix = mkSystem {
          hostname = "perdix";
        };

        talos = mkSystem {
          hostname = "talos";
          allowLocalDeployment = true;
        };
      };
    };
}
