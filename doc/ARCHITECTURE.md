# 读懂这份配置

先看 [主机入口](../hosts/e490/default.nix) 和 [用户入口](../users/drinkto/default.nix)。前者决定机器提供哪些服务，后者决定 drinkto 登录后用哪些程序。改现有功能时，通常只需要打开其中一个入口和对应的实现。

## 从构建命令找到文件

`nixos-rebuild build --flake .#e490` 选择 [flake.nix](../flake.nix) 中的 `nixosConfigurations.e490`。Nix 导入目录时读取其中的 `default.nix`。

```text
flake.nix
├─ nixosConfigurations.e490 → hosts/e490/default.nix
│  ├─ 同目录硬件、图形和打印配置
│  ├─ modules/nixos                 系统基础和可选功能声明
│  ├─ modules/nixos/desktop         图形环境与桌面模块定义
│  └─ home-manager.users.drinkto ─┐
├─ homeConfigurations.e490 ──────┴→ hosts/e490/drinkto.nix
│                                   └─ users/drinkto/default.nix
│                                      ├─ packages.nix
│                                      ├─ modules/home/base 下的外观与 shell
│                                      ├─ modules/home 下的可选功能清单
│                                      └─ Noctalia / 可选 DMS 的 Home Manager 模块
└─ checks.x86_64-linux → checks.nix
```

系统构建集成 Home Manager，使用系统的包集。独立输出另行导入 nixpkgs，适合单独验证用户配置。两条路径共享 `moduleArgs` 里的 inputs、settings 和 theme。独立构建不包含登录管理器、内核或系统服务。

## 按任务找入口

| 要改什么 | 从哪里开始 | 继续看哪里 |
| --- | --- | --- |
| 机器名、账户、信任权限、硬件 | [hosts/e490](../hosts/e490/default.nix) | 同目录硬件文件 |
| 系统服务、游戏、输入法 | 主机的 `modules` 或官方选项 | [系统模块清单](../modules/nixos/default.nix)，Steam 在 `gaming.nix` |
| 屏幕缩放、构建别名 | [主机上的用户差异](../hosts/e490/drinkto.nix) | [Niri 输出与键位](../modules/home/desktop/niri.nix) |
| 终端、编码工具、个人设置 | [users/drinkto](../users/drinkto/default.nix) | [用户模块清单](../modules/home/default.nix)、[个人软件清单](../users/drinkto/packages.nix) |
| Niri 会话和快捷键 | 系统 `modules.desktop.niri.enable` 和用户 `modules.home.desktop.niri.enable` | [系统会话](../modules/nixos/desktop/niri.nix)、[用户 KDL](../modules/home/desktop/niri.nix) |
| 代理后端 | 主机的 `modules.network.proxy.backend` | [代理手册](PROXY.md)，用户侧 Clash 开关只管理更新策略 |
| 字体、颜色、光标 | [theme.nix](../settings/theme.nix) | 共用主题只写一次 |
| 包例外和系统缓存 | [settings](../settings/default.nix) | flake 命令另有顶层 `nixConfig`，改镜像时核对两处 |

## 是否需要新模块

1. **只装包**。个人应用放在 `users/drinkto/packages.nix`，系统基础工具放在 `modules/nixos/base/packages.nix`。包名不等于程序配置，先检查现有模块是否已经安装它。
2. **官方选项能表达**。在使用它的入口直接赋值，如 `programs.localsend.enable`。配置较长时再拆文件，用显式导入或官方选项控制，如 [GNOME 扩展](../modules/home/desktop/gnome.nix)。
3. **有需要共同维护的行为**。Steam 需要 GameMode、gamescope 和 MangoHud，代理后端有互斥条件。这类功能才值得用 `lib.mkEnableOption`、`lib.mkIf` 和断言。系统选项用 `modules.<领域>`，用户选项用 `modules.home.<领域>`。
4. **只在某台机器不同**。例如 Niri 的 `outputConfig` 只接收输出段的 KDL，其他键位仍共用。主机不设置它时采用 Niri 自动检测。两种用户入口都经过同一文件，可避免独立构建丢失缩放。

新建共享文件时检查对应 `imports`。基础和可选功能清单分别由入口选择。将密钥、订阅和登录态留在运行环境。官方选项可查 [NixOS](https://search.nixos.org/options) 和 [Home Manager](https://nix-community.github.io/home-manager/options.xhtml)，最终以锁定版本的求值为准。

## 修改后如何判断结果

- [checks.nix](../checks.nix) 检查格式、静态问题、生成的 Niri 配置和 e490 预期值。检查要求默认会话实际存在，核对两种入口的 Niri/Shell 配置以及 Shell、Greeter 互斥；只有启用 Niri 时才校验 KDL。代理、编码工具以及每月保留 90 天代际的 `nix.gc` 策略都有明确检查。
- [CI](../.github/workflows/flake_evaltests.yml) 运行 flake 检查，并单独求值独立 Home Manager 的激活包。完整系统构建在本地执行。
- [升级手册](UPGRADE.md) 给出验证、切换和回滚步骤。系统与用户的 `stateVersion` 分别归主机和用户入口管理，当前均为 `25.05`，升级软件时保持原值。

新增设备或用户前看[扩展计划](GUIDE.md)。架构取舍见[决策记录](DECISIONS.md)，临时兼容措施见[移除条件](WORKAROUNDS.md)。
