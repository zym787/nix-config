# Flatpak 用户级配置：优先使用上海交大 Flathub 镜像；首次安装百度网盘。
# Flatpak 应用本身不在 Nix store 中，这是用户级运行态；activation 只负责
# 补齐 remote 和缺失的应用。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.home.system.flatpak;
in {
  options.modules.home.system.flatpak.enable =
    lib.mkEnableOption "Flatpak China mirror and initial user apps";

  config = lib.mkIf cfg.enable {
    home.activation.flatpakChinaMirror = lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [ -x ${pkgs.flatpak}/bin/flatpak ]; then
        ${pkgs.flatpak}/bin/flatpak remote-add --user --if-not-exists flathub https://mirror.sjtu.edu.cn/flathub/flathub.flatpakrepo >/dev/null 2>&1 || true
        ${pkgs.flatpak}/bin/flatpak remote-modify --user --url=https://mirror.sjtu.edu.cn/flathub flathub >/dev/null 2>&1 || true
        if ! ${pkgs.flatpak}/bin/flatpak list --user --app --columns=application 2>/dev/null | grep -qx 'com.baidu.NetDisk'; then
          ${pkgs.flatpak}/bin/flatpak install --user -y flathub com.baidu.NetDisk >/dev/null 2>&1 || true
        fi
      fi
    '';
  };
}
