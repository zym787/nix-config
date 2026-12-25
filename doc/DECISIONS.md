# 架构选择与依据

当前只有一台 x86_64 笔记本和一个日常账户。设计要让初学者能沿着真实配置学习，也要让下一台无桌面设备可以单独选择软件和服务。实际文件关系见[架构说明](ARCHITECTURE.md)。

## 用三件事比较方案

| 方案 | 给个人加一个程序 | 换一台屏幕不同的机器 | 新增无桌面主机 |
| --- | --- | --- | --- |
| 全部放在一个系统文件里 | 从一处起步最容易 | 需要从整机设置里分离用户偏好 | 需要逐项挑出可复用配置 |
| 按目录自动扫描并生成开关 | 同类模块多时批量注册省事 | 仍要约定差异来源和覆盖顺序 | 需解释哪些文件被发现、哪些默认启用 |
| 显式入口与可选模块 | 普通安装改一个列表，有官方选项就改入口 | 两种用户输出共用一个本机差异文件 | 复用基础清单，单独选择引导、网络和账户，省去图形环境导入 |

采用第三种。代价是新增共享模块要手动导入，新增主机要在 flake 注册。漏掉导入的文件可能通过格式检查却没有生效，所以验收需要查询实际选项。换方案的理由应能指出具体重复、漏配或维护成本。

## 哪些原则需要调整

### D-001 官方选项和功能组合

曾经只为转发一个选项就维护一个模块。现在直接用官方接口，原有自定义名称已移除。仓库外如有覆盖配置，按下面的对应关系迁移。

| 旧开关 | 现用选项 | 需要同时核对 |
| --- | --- | --- |
| `modules.desktop.gnome.enable` | `services.desktopManager.gnome.enable` | 与 Niri 会话互斥 |
| `modules.desktop.kde.enable` | `services.desktopManager.plasma6.enable` | 会话名 `plasma` |
| `modules.desktop.hyprland.enable` | `programs.hyprland.enable` | 原行为还需 `programs.hyprland.withUWSM` |
| `modules.home.desktop.gnome.enable` | `programs.gnome-shell.enable` | Home Manager 负责扩展 |
| `modules.desktop.libinput.enable` | `services.libinput.enable` | 桌面公共配置提供 Xorg 输入偏好 |
| `modules.system.bluetooth.enable` | `hardware.bluetooth.enable` | 上电行为和 BlueZ 配置 |
| `modules.system.appimage.enable` | `programs.appimage.enable` | 直接执行需启用 `binfmt` |
| `modules.network.localsend.enable` | `programs.localsend.enable` | 按局域网需求决定 `openFirewall` |

[Steam](../modules/nixos/gaming.nix)和[代理](../modules/nixos/network/proxy.nix)有跨服务依赖或互斥规则，保留组合选项。若未来只剩一条转发赋值，就可以删除该层。

### D-002 按归属拆分，按用途导入

系统基础曾经会装入浏览器、音频、字体和 Xorg。现在由图形主机显式导入[桌面公共配置](../modules/nixos/desktop/default.nix)。即使目录名叫 `base`，也只表示该层的共享内容。用户自己决定是否需要共享的 shell 和 GTK 外观。个人软件、别名与 Git 身份归用户。

为 E490 增加[用户差异文件](../hosts/e490/drinkto.nix)多了一次导入，换来 Niri 缩放和构建别名在系统与独立用户配置中的一致性。无主机差异的账户可以直接挂载用户入口。新用户需要重新决定权限、主题来源和家目录。

### D-003 至 D-005 保留运行边界

- **代理**。默认 Clash Verge。切换前需要可用配置和回退方式。模块断言能检查配置是否提供，无法验证节点连通性。
- **数据**。共享主题集中存储。系统、用户各自持有兼容版本，依赖升级不自动提高 `stateVersion`。
- **检查**。原检查固定要求 Niri，即使有意切换也会失败。现在验证默认会话存在、系统和用户的依赖匹配、两种入口生成的 Niri 内容一致。关闭用户 Niri 后省去 KDL 检查。代价是误选另一个有效桌面不会自动报错，审查时需要核对目标会话名。CI 不自动部署。

### D-006 至 D-009 保留简单的组装方式

- **扩展**。当前用显式输出。第二台机器先写出真实差异，重复稳定后再提取公共函数。跨平台时再按系统生成工具和检查。
- **登录管理**。DMS Greeter 的合成器用 Niri，可以启动其他用户桌面。它与 GDM、SDDM 互斥，版本配套和主题同步见[兼容记录](WORKAROUNDS.md)及[桌面手册](desktops/README.md)。
- **编码工具**。使用官方 Home Manager 模块，包由 `llm-agents` 提供，可独立更新。代价是额外包集和缓存信任。若上游维护或缓存发生变化，复查是否回到 nixpkgs。
- **检查入口**。[flake.nix](../flake.nix) 负责组装，[checks.nix](../checks.nix) 负责检查。检查目前针对 e490。新增设备后按用途新增验证，不要求所有主机都有图形会话。

## 本地模板对照

下表第二列的路径均相对于对应的 `~/Templates/模板名/` 目录。对照范围为 flake、代表性模块、检查和仓库协作说明，未执行模板的安装器或部署命令。16 个目录中有两对相同提交且 Nix 源文件一致，另有一个空目录，共 13 份不同配置。

| 本地模板与版本 | 可复查的入口 | 取舍 |
| --- | --- | --- |
| [Foundry](https://github.com/Misterio77/nix-config/tree/199ee1efc019c3d615153de495868d34466289ba) 与 `misterio77_nix-config` | `hosts/nixos/maia/default.nix`、`hosts/nixos/common/users/gabriel/default.nix` | 主机按需导入，用户有每台机器的差异。这里只有一个账户，保留具体路径就够了 |
| [ryan4yin](https://github.com/ryan4yin/nix-config/tree/125673aece230cbaeb400c7271e6481e9e5ad1b5) 与 `nix-config` | `outputs/default.nix`、`AGENTS.md` | 共享模块参数，说明验证层次。多个 nixpkgs 和平台合并留到实际需要时 |
| [koru-nixos-dotfiles](https://github.com/WallyHao/koru-nixos-dotfiles/tree/b276a4a61197b7831fbbe2e44af418a3b19ae768) | `home/default.nix`、`home/modules-enables.nix`、`flake.nix` | 双入口复用同一组用户配置。目录扫描和依赖表需额外同步，桌面互斥也不适合全部开启测试 |
| `Nix-Dotfiles` · 9c675a7 | `flake.nix`、`nixos/configuration.nix` | 直接连接系统与用户，适合第一课。日常调整不应要求阅读引导主题构建代码 |
| `dotfiles` · 33dd45bd | `flake.nix` 中的 `buildModuleList` | 工具和平台可分开组织。当前模块清单足够短，继续显式导入 |
| `flakes` · baa43f08 | `flake.nix` 的 `nixosConfigurations` | 主机名对应真实目录。远程集群配置需独立的部署需求 |
| `flamework` · 994a9a4 | `lib.nix` 的 `imports` | 目录入口统一是好习惯。下划线、可见性与扫描规则增加初学者要记的约定 |
| `hchogan_nix-config` · 27435f4d | `flake/schema/`、`CLAUDE.md` | 借用单行引用让工具共享指引。主机、用户和部署关系暂可直接写在入口 |
| `hydenix` · 本地无 Git 版本 | `configuration.nix` | 硬件选择应醒目。桌面框架的全局包集覆盖会增加排查版本来源的成本 |
| `nixos-config` · 47d0d94 | `flake.nix` 的 `systemContext` 与 `profiles/` | 分离主机和公共数据。按目录生成配置及多版本包集会延长查找路径 |
| `nixy` · 84e5cb17 | `modules/theme/default.nix`、`flake.nix` | 集中主题数据。现有消费者只需少量颜色，暂不需要色彩转换和自动导入 |
| `serenitea-pot` · 1d4197d2 | `tests/default.nix`、`modules/AGENTS.md` | 区分快速检查与实际运行验证。保留必要的教程和决策依据，指引避免重复模块细节 |
| `zaneyos` · 5057d73 | `flake.nix` 的 `mkNixosConfig` | 显卡差异值得隔离。当前只需 E490 的 graphics.nix，按 GPU 列出多份输出会混淆主机名 |

`my-flakes` 为空，无法据此评价设计。早先单独参考的 [Nyx](https://github.com/notashelf/nyx/blob/d407b4d6e5ab7f60350af61a3d73a62a5e9ac660/parts/default.nix) 提供了拆分检查的思路，未计入本地目录。
