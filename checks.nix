# 当前主机的行为约定和仓库静态检查。src 由 flake 传入，覆盖整个仓库。
{
  pkgs,
  lib,
  src,
  e490,
  standalone,
}: let
  homeDrinkto = e490.home-manager.users.drinkto;

  # 关键不变量：纯 eval，速度快，适合 CI。
  evalChecks = [
    {
      name = "standalone-home-matches-drinkto";
      ok =
        standalone.username
        == homeDrinkto.home.username
        && standalone.homeDirectory == homeDrinkto.home.homeDirectory
        && standalone.stateVersion == homeDrinkto.home.stateVersion;
    }
    {
      name = "hostname=e490";
      ok = e490.networking.hostName == "e490";
    }
    {
      name = "defaultSession=niri";
      ok = e490.services.displayManager.defaultSession == "niri";
    }
    {
      name = "niri-enabled";
      ok = e490.programs.niri.enable;
    }
    {
      name = "gnome-disabled";
      ok = !e490.services.desktopManager.gnome.enable;
    }
    {
      name = "gdm-disabled";
      ok = !e490.services.displayManager.gdm.enable;
    }
    {
      name = "dms-greeter-enabled";
      ok = e490.programs.dms-greeter.enable && e490.services.greetd.enable;
    }
    {
      name = "dms-greeter-compositor=niri";
      ok = e490.programs.dms-greeter.compositor.name == "niri";
    }
    {
      name = "system-stateVersion";
      ok = e490.system.stateVersion == "25.05";
    }
    {
      name = "home-stateVersion";
      ok = homeDrinkto.home.stateVersion == "25.05";
    }
    {
      name = "clash-default-enabled";
      ok = e490.programs.clash-verge.enable;
    }
    {
      name = "other-proxy-backends-disabled";
      ok = !e490.services.dae.enable && !e490.services.v2ray.enable && !e490.services.sing-box.enable;
    }
    {
      name = "dms-enabled";
      ok = homeDrinkto.programs.dank-material-shell.enable;
    }
    {
      name = "coding-agents-enabled";
      ok = homeDrinkto.programs.claude-code.enable && homeDrinkto.programs.codex.enable && homeDrinkto.programs.opencode.enable;
    }
    {
      name = "home-niri-enabled";
      ok = homeDrinkto.modules.home.desktop.niri.enable;
    }
    {
      name = "xwayland-satellite-installed";
      ok = builtins.any (p: (p.pname or p.name or "") == "xwayland-satellite") e490.environment.systemPackages;
    }
  ];
  failedEvalChecks = builtins.filter (c: !c.ok) evalChecks;
in {
  formatting =
    pkgs.runCommand "check-formatting" {
      nativeBuildInputs = [pkgs.alejandra];
    } ''
      alejandra --check ${src}
      touch $out
    '';

  eval-tests = pkgs.runCommand "eval-tests" {} (
    if failedEvalChecks == []
    then "touch $out"
    else ''
      echo "eval tests failed: ${lib.concatStringsSep ", " (map (c: c.name) failedEvalChecks)}" >&2
      exit 1
    ''
  );

  niri-config = pkgs.runCommand "niri-validate" {} ''
    ${pkgs.niri}/bin/niri validate -c ${homeDrinkto.xdg.configFile."niri/config.kdl".source}
    touch $out
  '';

  statix =
    pkgs.runCommand "check-statix" {
      nativeBuildInputs = [pkgs.statix];
    } ''
      statix check --config ${src}/statix.toml ${src}
      touch $out
    '';

  deadnix =
    pkgs.runCommand "check-deadnix" {
      nativeBuildInputs = [pkgs.deadnix];
    } ''
      deadnix --fail ${src}
      touch $out
    '';
}
