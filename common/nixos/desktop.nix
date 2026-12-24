# 桌面环境：Niri + DMS + GDM + Wayland（XWayland 兼容 X11 应用）。
{pkgs, ...}: {
  # 实际会话是 Niri Wayland；services.xserver 仍开启是为了 GDM/XWayland。
  services.xserver.enable = true;

  # 显示管理器继续使用 GDM；默认会话由 Niri 提供。
  services.displayManager.gdm.enable = true;
  services.displayManager.sddm.enable = false;
  services.displayManager.defaultSession = "niri";

  # 默认桌面：Niri（可滚动平铺窗口管理器）。
  programs.niri.enable = true;
  programs.niri.useNautilus = false;

  # Niri 25.08+ 会自动集成 PATH 中的 xwayland-satellite，
  # 让 Steam 和旧 X11 应用无需手写 DISPLAY 或手动启动 XWayland。
  environment.systemPackages = [pkgs.xwayland-satellite];

  # 可选桌面（默认关闭）；切换前先关闭 Niri，并同步调整用户 imports：
  # users/drinkto/default.nix 的 DMS/niri 配置。
  #
  # GNOME（还需取消 users/drinkto/default.nix 的 ../../common/home/gnome.nix）：
  # services.desktopManager.gnome.enable = true;
  #
  # KDE Plasma：
  # services.desktopManager.plasma6.enable = true;
  #
  # Hyprland（还需取消 users/drinkto/default.nix 的 hyprland import）：
  # programs.hyprland.enable = true;
  # programs.hyprland.withUWSM = true;

  # 鼠标/触控板设置：主要作为 X11/Xorg 的 fallback。
  # Niri 的输入由 users/drinkto/niri.nix 管理，这里的选项不会覆盖 Niri。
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
}
