# Flatpak 支持：启用 flatpak、XDG Portal 和国内 Flathub 镜像。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.system.flatpak;
  flatpak = "${pkgs.flatpak}/bin/flatpak";
  configureFlathub = pkgs.writeShellScript "flatpak-flathub-cn" ''
    set -euo pipefail
    if ${flatpak} remotes --system --columns=name | ${pkgs.gnugrep}/bin/grep -qx flathub; then
      ${flatpak} remote-modify --system --url=https://mirror.sjtu.edu.cn/flathub flathub
    else
      ${flatpak} remote-add --system --if-not-exists flathub https://mirror.sjtu.edu.cn/flathub/flathub.flatpakrepo
    fi
  '';
in {
  options.modules.system.flatpak.enable = lib.mkEnableOption "Flatpak + China mirror";

  config = lib.mkIf cfg.enable {
    xdg.portal.enable = true;
    services.flatpak.enable = true;

    # Flathub 上海交大镜像。系统级 remote 在启动时确保存在；
    # 失败不吞掉，状态和日志留在 systemd/journal 中，用户级应用按文档手动安装。
    systemd.services.flatpak-flathub-cn = {
      description = "Configure Flathub China mirror";
      wantedBy = ["multi-user.target"];
      after = ["network-online.target"];
      wants = ["network-online.target"];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = configureFlathub;
      };
    };
  };
}
