# Niri 桌面会话：可滚动平铺 Wayland 合成器。
# 默认会话和 XWayland 依赖放在这里；默认登录界面是 Noctalia Greeter，
# 可选的 DMS Greeter 由 desktop/dms-greeter.nix 负责。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.desktop.niri;
in {
  options.modules.desktop.niri.enable = lib.mkEnableOption "Niri desktop";

  config = lib.mkIf cfg.enable {
    programs.niri.enable = true;
    programs.niri.useNautilus = false;

    # Niri 25.08+ 会自动集成 PATH 中的 xwayland-satellite，
    # 让 Steam 和旧 X11 应用无需手写 DISPLAY 或手动启动 XWayland。
    environment.systemPackages = [pkgs.xwayland-satellite];

    services.displayManager.defaultSession = lib.mkDefault "niri";

    assertions = [
      {
        assertion = !config.services.desktopManager.gnome.enable;
        message = "modules.desktop.niri 和 services.desktopManager.gnome 不能同时启用；请只保留一个默认桌面。";
      }
    ];
  };
}
