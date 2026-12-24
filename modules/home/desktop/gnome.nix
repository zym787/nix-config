# GNOME 可选配置：Shell 扩展。仅在用户显式开启时生效。
# 默认桌面是 Niri；启用步骤见 doc/desktops/gnome.md。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.home.desktop.gnome;
in {
  options.modules.home.desktop.gnome.enable =
    lib.mkEnableOption "GNOME Shell extensions";

  config = lib.mkIf cfg.enable {
    # GNOME Shell 扩展：Home Manager 会安装包，并写入
    # dconf 的 org.gnome.shell.enabled-extensions。
    programs.gnome-shell = {
      enable = true;
      extensions = [
        # 当前 nixpkgs 的 GNOME Shell 是 51；使用 gnome51Extensions，
        # 避免联合集 gnomeExtensions 在版本升级时选到不兼容的扩展版本。
        # 状态栏托盘：AppIndicator、KStatusNotifierItem 和 legacy tray。
        {package = pkgs.gnome51Extensions."appindicatorsupport@rgcjonas.gmail.com";}
        # 输入法面板：原手工安装的 kimpanel@kde.org。
        {package = pkgs.gnome51Extensions."kimpanel@kde.org";}
      ];
    };

    # 旧版 kimpanel 是手工解压到用户扩展目录的。迁移后把它改名备份，
    # 避免用户目录版本遮蔽 Nix/Home Manager 安装的版本。
    home.activation.backupLegacyKimpanel = lib.hm.dag.entryAfter ["installPackages"] ''
      legacy="$HOME/.local/share/gnome-shell/extensions/kimpanel@kde.org"
      if [ -d "$legacy" ] && [ ! -L "$legacy" ]; then
        mv "$legacy" "$legacy.manual-backup.$(${pkgs.coreutils}/bin/date +%Y%m%d%H%M%S)"
      fi
    '';
  };
}
