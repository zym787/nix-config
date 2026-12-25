# 可选功能的声明与实现。具体用户选择自己的 shell、外观和软件。
{
  imports = [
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
