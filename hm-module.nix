# Home-manager module with tmux & my personal configuration & the configuration's dependencies
{
  config,
  pkgs,
  tmux,
  ...
}:
let
  pidtree_mon = pkgs.rustPlatform.buildRustPackage rec {
    pname = "pidtree_mon";
    version = "0.2.3";
    src = pkgs.fetchCrate {
      inherit pname version;
      hash = "sha256-3UNs6Lvp5JwCzoqJUmOKxvI6VAbU5mbyJz75fYEzNEI=";
    };
    cargoHash = "sha256-8K5UuOrCkz+mKjE2C4khIx9Y1VoYbwciGnEcAeFxKOk=";
    meta.mainProgram = pname;
  };

  tmux-deps =
    let
      linkDep = pkg: exe: "ln -s ${pkgs.lib.getExe' pkg exe} $out/${exe}";
    in
    pkgs.runCommand "tmux-deps" { } ''
      mkdir -p $out/
      ${linkDep pkgs.fzf "fzf"}
      ${linkDep pkgs.bat "bat"}
      ${linkDep pkgs.xsel "xsel"}
      ${linkDep pkgs.xclip "xclip"}
      ${linkDep pidtree_mon "pidtree_mon"}
      ${linkDep pkgs.ncurses "tput"}
      ${linkDep pkgs.colorized-logs "ansi2txt"}
      ${linkDep pkgs.unixtools.script "script"}
      ${linkDep pkgs.timg "timg"}
    '';

  replaceTmuxVars =
    vars:
    let
      from = pkgs.lib.mapAttrsToList (k: v: ''%hidden ${k}="${v.from}"'') vars;
      to = pkgs.lib.mapAttrsToList (k: v: ''%hidden ${k}="${v.to}"'') vars;
    in
    builtins.replaceStrings from to;
  tmux-conf-input = builtins.readFile ./tmux.conf;
  tmux-conf = replaceTmuxVars {
    DEP_PREFIX = {
      from = "";
      to = "${tmux-deps}/";
    };
    BIN = {
      from = "~/.tmux/bin";
      to = ./tmux/bin;
    };
    OPEN_URL = {
      from = "xdg-open";
      to = pkgs.lib.getExe (
        pkgs.writeShellApplication {
          name = "open-url";
          text = ''${config.dot-tmux.open-url} "$@"'';
        }
      );
    };
  } tmux-conf-input;
in
{
  options.dot-tmux = {
    program = pkgs.lib.mkOption {
      type = pkgs.lib.types.package;
      default = tmux;
    };
    open-url = pkgs.lib.mkOption {
      type = pkgs.lib.types.str;
      default = "xdg-open";
    };
  };

  config.home.packages = [
    config.dot-tmux.program
  ];

  config.home.file.".tmux.conf".text = tmux-conf;
  config.home.file.".tmux/conf.d".source = ./tmux/conf.d;
}
