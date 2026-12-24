# X11/XWayland 鼠标与触控板兜底配置。
# Niri 的运行时输入由 modules/home/desktop/niri.nix 管理。
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.desktop.libinput;
in {
  options.modules.desktop.libinput.enable =
    lib.mkEnableOption "libinput fallback settings for X11/XWayland";

  config = lib.mkIf cfg.enable {
    services.libinput = {
      enable = true;

      mouse = {
        accelProfile = "adaptive"; # 自适应加速；"flat" 可关闭加速
        naturalScrolling = false; # 鼠标保持传统滚动方向
        middleEmulation = false; # 不用左右键模拟中键
      };

      touchpad = {
        naturalScrolling = true; # 类似 macOS 的自然滚动
        tapping = true; # 允许轻触点击
        tappingButtonMap = "lrm"; # 左/右/中键映射
        clickMethod = "clickfinger"; # 双指右键、三指中键
        accelProfile = "adaptive";
        disableWhileTyping = true; # 打字时禁用触控板
        scrollMethod = "twofinger"; # 双指滚动
      };
    };
  };
}
