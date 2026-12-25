# 读懂这份配置

先看 [主机入口](../hosts/e490/default.nix) 和 [用户入口](../users/drinkto/default.nix)。前者决定机器提供哪些服务，后者决定 drinkto 登录后用哪些程序。改现有功能时，通常只需要打开其中一个入口和对应的实现。

## 从构建命令找到文件

`nixos-rebuild build --flake .#e490` 选择 [flake.nix](../flake.nix) 中的 `nixosConfigurations.e490`。Nix 导入目录时读取其中的 `default.nix`。

```text
flake.nix
├─ nixosConfigurations.e490 → hosts/e490/default.nix
│  ├─ hardware-configuration.nix、graphics.nix、printing.nix
│  ├─ modules/nixos/default.nix → 系统基础和可选功能
│  ├─ modules/nixos/desktop/default.nix → 桌面公共配置
│  └─ home-manager.users.drinkto → hosts/e490/drinkto.nix → users/drinkto/default.nix
│                                  ├─ modules/home/default.nix → 用户模块
│                                  └─ inputs.dms.homeModules.dank-material-shell
├─ homeConfigurations.e490 → hosts/e490/drinkto.nix → users/drinkto/default.nix
└─ checks.x86_64-linux → checks.nix
```

系统构建集成 Home Manager，使用系统的包集。独立输出另行导入 nixpkgs，适合单独验证用户配置。两条路径共享 `moduleArgs` 里的 inputs、settings 和 theme。独立构建不包含登录管理器、内核或系统服务。

## 按任务找入口

| 要改什么 | 从哪里开始 | 继续看哪里 |
| --- | --- | --- |
| 机器名、账户、信任权限、硬件 | [hosts/e490](../hosts/e490/default.nix) | 同目录硬件文件 |
| 系统服务、游戏、输入法 | 主机的 `modules` 或官方选项 | [系统模块清单](../modules/nixos/default.nix)，Steam 在 `gaming.nix` |
| 屏幕缩放、构建别名 | [主机上的用户差异](../hosts/e490/drinkto.nix) | 个人软件见 [packages.nix](../users/drinkto/packages.nix) |
| 终端、编码工具、个人设置 | [users/drinkto](../users/drinkto/default.nix) | [用户模块清单](../modules/home/default.nix) 的 apps、agents、base |
| Niri 会话和快捷键 | 系统 `modules.desktop.niri.enable` 和用户 `modules.home.desktop.niri.enable` | [系统会话](../modules/nixos/desktop/niri.nix)、[用户 KDL](../modules/home/desktop/niri.nix) |
| 代理后端 | 主机的 `modules.network.proxy.backend` | [代理手册](PROXY.md)，用户侧 Clash 开关只管理更新策略 |
| 字体、颜色、光标 | [theme.nix](../settings/theme.nix) | 共用主题只写一次 |
| 包例外和系统缓存 | [settings](../settings/default.nix) | flake 命令另有顶层 `nixConfig`，改镜像时核对两处 |

## 第一次改配置

以 Ghostty 为例。只想启用或关闭时，改用户入口的 `programs.ghostty.enable`。要改终端行为时，打开 [ghostty.nix](../modules/home/apps/ghostty.nix)。它用 `lib.mkIf` 让配置跟随官方开关。下面的搜索能找到开关、导入和实现。

```bash
rg -n 'programs\.ghostty|ghostty\.nix' users modules/home
```

新增功能先查 [NixOS](https://search.nixos.org/options) 或 [Home Manager](https://nix-community.github.io/home-manager/options.xhtml) 的官方选项。单一软件直接使用官方开关。组合多个服务、处理互斥关系或缺少官方模块时，才考虑 `lib.mkEnableOption` 和 `lib.mkIf`。系统选项放在 `modules.<领域>`，用户选项放在 `modules.home.<领域>`。

可选模块加入对应清单的 `imports`。用户入口直接选用共享 shell 和外观，个人软件单独列出。新增文件按路径暂存。密钥、订阅和登录态留在运行环境。

## 修改后如何判断结果

- [checks.nix](../checks.nix) 检查格式、静态问题、生成的 Niri 配置和 e490 预期值。检查要求默认会话实际存在，并核对两种入口的 Niri 配置。只有启用 Niri 时才校验 KDL。代理和编码工具仍有明确的默认值检查。
- [CI](../.github/workflows/flake_evaltests.yml) 运行 flake 检查，并单独求值独立 Home Manager 的激活包。完整系统构建在本地执行。
- [升级手册](UPGRADE.md) 给出验证、切换和回滚步骤。系统与用户的 `stateVersion` 分别归主机和用户入口管理，当前均为 `25.05`，升级软件时保持原值。

新增设备或用户前看[扩展计划](GUIDE.md)。架构取舍见[决策记录](DECISIONS.md)，临时兼容措施见[移除条件](WORKAROUNDS.md)。
