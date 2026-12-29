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
- **登录管理**。默认使用 NixOS 官方 Noctalia Greeter（greetd），可以启动 Niri、Steam、GNOME、Plasma 等会话。DMS Greeter 保留为可选模块，两者与 GDM、SDDM 互斥；版本配套见[兼容记录](WORKAROUNDS.md)及[桌面手册](desktops/README.md)。
- **编码工具**。使用官方 Home Manager 模块，包由 `llm-agents` 提供，可独立更新。代价是额外包集和缓存信任。若上游维护或缓存发生变化，复查是否回到 nixpkgs。
- **检查入口**。[flake.nix](../flake.nix) 负责组装，[checks.nix](../checks.nix) 负责检查。检查目前针对 e490。新增设备后按用途新增验证，不要求所有主机都有图形会话。

### D-010 Flatpak 初始化不进入 activation

- **状态**：adopted
- **决策**：系统级 Flathub 镜像由 `flatpak-flathub-cn.service` 维护，脚本不吞掉错误；Home Manager activation 不再联网修改用户 remote 或安装应用。用户级 remote 和百度网盘安装使用[维护手册](MAINTENANCE.md)中的显式命令。
- **原因**：activation 联网安装会让 `nixos-rebuild switch` 在离线或失败时仍显示成功，实际应用却未安装；显式命令能直接暴露错误，也保持系统切换确定性。

### D-011 默认切换到 Niri + Noctalia，保留 DMS 选项

- **状态**：adopted
- **决策**：用户默认 Shell 使用 Home Manager 官方 `programs.noctalia`，登录界面使用 NixOS 官方 `services.displayManager.noctalia-greeter`。DMS 与 DMS Greeter 的 flake 输入、模块和固定 revision 保留，但默认关闭；Niri/Hyprland 根据当前启用的 Shell 生成启动命令和键位，断言防止同时启用两个 Shell 或两个 Greeter。
- **原因**：Noctalia 已是 nixpkgs 中的官方模块，和 Niri 原生配合；通过启用开关而不是删除旧配置，需要时可以切回 DMS，同时避免两个 Shell 争抢通知、锁屏和壁纸。
