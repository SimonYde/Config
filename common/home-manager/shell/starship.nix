{ lib, ... }:
let
  inherit (lib) concatStrings mkDefault;
in
{
  programs.starship.settings = {
    add_newline = false;

    format = concatStrings [
      "$username"
      "$hostname"
      "$directory"
      "$nix_shell"
      "$vcs"
      "$line_break"
      "$character"
    ];

    right_format = concatStrings [
      "$cmd_duration"
      "$direnv"

      "$gleam"
      "$golang"
      "$java"
      "$lua"
      "$ocaml"
      "$odin"
      "$python"
      "$rust"
      "$scala"
      "$typst"
      "$zig"
    ];

    # Modules
    character = {
      format = "$symbol";
      success_symbol = "[⟩](normal white)";
      error_symbol = "[⟩](bold red)";
    };

    direnv = {
      format = "[($loaded/$allowed)]($style)";
      disabled = false;
      loaded_msg = "";
      allowed_msg = "";
    };

    directory = {
      style = "bold green";
      fish_style_pwd_dir_length = 1;
    };

    git_branch = {
      symbol = " ";
      style = "bold purple";
    };

    git_status = {
      style = "bold purple";
    };

    hostname = {
      ssh_only = false;
      ssh_symbol = "🌐";
    };

    nix_shell = {
      symbol = " ";
      style = "bold blue";
      heuristic = false;
    };

    gleam.disabled = mkDefault true;

    golang = {
      disabled = mkDefault true;
      symbol = " ";
    };

    java = {
      disabled = mkDefault true;
      symbol = " ";
    };
    lua.disabled = mkDefault true;

    ocaml.disabled = mkDefault true;
    odin.disabled = mkDefault true;

    python = {
      disabled = mkDefault true;
      symbol = " ";
    };

    rust.disabled = mkDefault true;

    scala = {
      disabled = mkDefault true;
      symbol = " ";
    };

    typst.disabled = mkDefault true;

    zig = {
      disabled = mkDefault true;
      symbol = " ";
    };
  };
}
