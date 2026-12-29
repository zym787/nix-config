# 当前主机的行为约定和仓库静态检查。src 由 flake 传入，覆盖整个仓库。
{
  pkgs,
  lib,
  src,
  e490,
  standalone,
}: let
  homeDrinkto = e490.home-manager.users.drinkto;

  session = e490.services.displayManager.defaultSession;
  niri = homeDrinkto.modules.home.desktop.niri.enable;
  hyprland = homeDrinkto.modules.home.desktop.hyprland.enable;

  # 校验最终选择的会话，避免将正常的桌面切换当作回归。
  evalChecks = [
    {
      name = "standalone-home-matches-drinkto";
      ok =
        standalone.home.username
        == homeDrinkto.home.username
        && standalone.home.homeDirectory == homeDrinkto.home.homeDirectory
        && standalone.home.stateVersion == homeDrinkto.home.stateVersion;
    }
    {
      name = "hostname=e490";
      ok = e490.networking.hostName == "e490";
    }
    {
      name = "default-session-available";
      ok = builtins.elem session e490.services.displayManager.sessionData.sessionNames;
    }
    {
      name = "niri-session-has-user-config";
      ok = session != "niri" || niri;
    }
    {
      name = "niri-has-session-and-xwayland";
      ok =
        !niri
        || (e490.programs.niri.enable
          && builtins.any (p: (p.pname or p.name or "") == "xwayland-satellite") e490.environment.systemPackages);
    }
    {
      name = "standalone-home-matches-niri";
      ok =
        standalone.modules.home.desktop.niri.enable
        == niri
        && (!niri || standalone.xdg.configFile."niri/config.kdl".text == homeDrinkto.xdg.configFile."niri/config.kdl".text);
    }
    {
      name = "hyprland-has-matching-session";
      ok =
        (hyprland -> e490.programs.hyprland.enable)
        && (builtins.elem session ["hyprland" "hyprland-uwsm"] -> hyprland);
    }
    {
      name = "desktop-has-shell";
      ok =
        !(niri || hyprland)
        || (homeDrinkto.programs.noctalia.enable != homeDrinkto.programs.dank-material-shell.enable);
    }
    {
      name = "standalone-home-matches-shell";
      ok =
        standalone.programs.noctalia.enable
        == homeDrinkto.programs.noctalia.enable
        && standalone.programs.dank-material-shell.enable == homeDrinkto.programs.dank-material-shell.enable;
    }
    {
      name = "gc-monthly-90d";
      ok =
        e490.nix.gc.automatic
        && builtins.elem "monthly" e490.nix.gc.dates
        && e490.nix.gc.options == "--delete-older-than 90d"
        && e490.boot.loader.systemd-boot.configurationLimit == 10;
    }
    {
      name = "display-manager-enabled";
      ok =
        e490.services.displayManager.gdm.enable
        || e490.services.displayManager.sddm.enable
        || (e490.services.displayManager.noctalia-greeter.enable
          && e490.services.greetd.enable)
        || (e490.programs.dms-greeter.enable
          && e490.services.greetd.enable
          && e490.programs.dms-greeter.compositor.name == "niri");
    }
    {
      name = "greeter-selection";
      ok =
        !(e490.services.displayManager.noctalia-greeter.enable
          && e490.programs.dms-greeter.enable);
    }
    {
      name = "noctalia-greeter-config";
      ok =
        !e490.services.displayManager.noctalia-greeter.enable
        || (e490.services.displayManager.noctalia-greeter.settings.session.default
          == "Niri"
          && e490.services.displayManager.noctalia-greeter.passwordlessSyncUsers == ["drinkto"]);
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
      name = "coding-agents-enabled";
      ok = homeDrinkto.programs.claude-code.enable && homeDrinkto.programs.codex.enable && homeDrinkto.programs.opencode.enable;
    }
    {
      name = "removable-media-automount";
      ok = e490.services.udisks2.enable && homeDrinkto.services.udiskie.enable;
    }
    {
      name = "internal-data-disks";
      ok =
        e490.fileSystems ? "/mnt/Document"
        && e490.fileSystems ? "/mnt/BigData"
        && e490.fileSystems."/mnt/Document".fsType == "ntfs3"
        && e490.fileSystems."/mnt/BigData".fsType == "ntfs3";
    }
  ];
  failedEvalChecks = builtins.filter (c: !c.ok) evalChecks;
in
  {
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
  // lib.optionalAttrs niri {
    niri-config = pkgs.runCommand "niri-validate" {} ''
      ${pkgs.niri}/bin/niri validate -c ${homeDrinkto.xdg.configFile."niri/config.kdl".source}
      touch $out
    '';
  }
