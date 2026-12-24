# 通用 GTK/光标外观：Niri、登录后的 GTK 应用和可选 GNOME 共用。
{
  pkgs,
  theme,
  ...
}: {
  # 统一使用 Adwaita，避免依赖已停用的 KDE 光标/图标主题。
  home.pointerCursor = {
    enable = true;
    name = theme.cursorName;
    package = pkgs.adwaita-icon-theme;
    size = theme.cursorSize;
    gtk.enable = true;
    x11.enable = true;
  };

  gtk = {
    enable = true;
    font = {
      name = theme.font;
      size = theme.fontSize;
    };
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
    colorScheme = "dark";
  };
}
