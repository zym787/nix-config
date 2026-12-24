# Ghostty 的 desktop 覆盖：官方 desktop 文件设置 DBusActivatable=true，
# 桌面环境会通过 systemd 的 app-com.mitchellh.ghostty.service 启动它。
# systemd 262 使用 Type=notify-reload 并要求 SIGUSR2，而旧版 Ghostty 不处理该信号，
# 所以首次启动失败、第二次才成功。用用户级 desktop 覆盖为直接 Exec 启动。
# 安装和 programs.ghostty.enable 仍由用户层官方开关负责。
{
  config,
  lib,
  pkgs,
  ...
}: {
  config = lib.mkIf config.programs.ghostty.enable {
    xdg.dataFile."applications/com.mitchellh.ghostty.desktop".text = ''
      [Desktop Entry]
      Version=1.0
      Type=Application
      Name=Ghostty
      GenericName=Terminal Emulator
      Comment=A terminal emulator
      Exec=${pkgs.ghostty}/bin/ghostty --gtk-single-instance=true
      Icon=com.mitchellh.ghostty
      Terminal=false
      Categories=System;TerminalEmulator;
      Keywords=terminal;tty;pty;
      StartupNotify=true
      StartupWMClass=com.mitchellh.ghostty
      DBusActivatable=false
      X-GNOME-UsesNotifications=true

      [Desktop Action new-window]
      Name=New Window
      Exec=${pkgs.ghostty}/bin/ghostty --gtk-single-instance=true
    '';
  };
}
