# 全局变量入口。
# flake.nix 通过 `import ./settings { inherit inputs; }` 得到这个 attrset，
# 再经 specialArgs 传给 NixOS / Home Manager 模块。
{...}: {
  # 系统级二进制缓存，供 modules/nixos/base/core.nix 的 nix.settings.substituters 使用。
  # 这里只列国内镜像；NixOS 默认值会自动补上 https://cache.nixos.org/，
  # 所以不要在这里重复写官方源，否则 nix config show 会出现两条官方地址。
  # 注意：flake.nix 的 nixConfig 是独立列表，仍保留官方源作为兜底。
  substituters = [
    "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store?priority=10"
    "https://mirror.sjtu.edu.cn/nix-channels/store"
    "https://mirrors.ustc.edu.cn/nix-channels/store"
    "https://mirrors.cernet.edu.cn/nix-channels/store"
  ];

  # llm-agents.nix 的每日构建缓存（Codex / Claude Code / OpenCode）。
  extraSubstituters = [
    "https://cache.numtide.com"
  ];
  extraTrustedPublicKeys = [
    "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
  ];

  # 必须显式放行的不安全包；卸载依赖它们的软件后要同步删除对应条目。
  permittedInsecurePackages = [
    # Codex / opencode 相关工具链的构建依赖
    "pnpm-10.29.2"
    # Cherry Studio / VS Code 依赖的 Electron
    "electron-40.10.5"
  ];
}
