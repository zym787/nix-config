# Flatpak 支持：启用 flatpak、XDG Portal 和国内 Flathub 镜像。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.system.flatpak;
in {
  options.modules.system.flatpak.enable = lib.mkEnableOption "Flatpak + China mirror";

  config = lib.mkIf cfg.enable {
    xdg.portal.enable = true;
    services.flatpak.enable = true;

    # Flathub 上海交大镜像。系统级 remote 在启动时确保存在；
    # 用户级 remote 由 Home Manager activation 同步。
    systemd.services.flatpak-flathub-cn = {
      description = "Configure Flathub China mirror";
      wantedBy = ["multi-user.target"];
      after = ["network-online.target"];
      wants = ["network-online.target"];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${pkgs.bash}/bin/bash -c '${pkgs.flatpak}/bin/flatpak remote-add --system --if-not-exists flathub https://mirror.sjtu.edu.cn/flathub/flathub.flatpakrepo || true; ${pkgs.flatpak}/bin/flatpak remote-modify --system --url=https://mirror.sjtu.edu.cn/flathub flathub || true'";
      };
    };
  };
}
