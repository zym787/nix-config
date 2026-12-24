# 用户级模块清单：基础模块始终加载，可选模块定义 modules.home.*.enable 开关。
{
  imports = [
    ./base/appearance.nix
    ./base/git.nix
    ./base/packages.nix
    ./base/shell.nix

    ./agents/claude-code.nix
    ./agents/codex.nix
    ./agents/opencode.nix

    ./apps/clash-verge.nix
    ./apps/ghostty.nix
    ./apps/obsidian.nix

    ./desktop/gnome.nix
    ./desktop/hyprland.nix
    ./desktop/niri.nix

    ./input/rime.nix
    ./system/flatpak.nix
  ];
}
