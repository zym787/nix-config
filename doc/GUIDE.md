# 学习路线与扩展计划

从仓库根目录开始。每节先预测结果，再用命令核对。前四节都可以只读完成。遇到陌生语法可查 [Nix 语言速查](https://nix.dev/tutorials/nix-language.html) 和 [NixOS 模块教程](https://nix.dev/tutorials/module-system/index.html)。

## 1. 从一个值学会读 Nix

打开[主题数据](../settings/theme.nix)。花括号里是属性集，`fontSize = 10;` 定义数字，`font = "Fira Code";` 定义字符串。点号访问属性。先预测下面两条命令是否返回同一个值。

```bash
nix eval --json --file ./settings/theme.nix fontSize
nix eval --json .#homeConfigurations.e490.config.gtk.font.size
```

当前都应得到 `10`。第一条读取纯数据，第二条读取合并后的配置。[appearance.nix](../modules/home/base/appearance.nix) 用 `theme.fontSize` 连接两者。想改全局字号时要先查看哪些程序使用它。

## 2. 从软件安装学会区分包和选项

[个人包列表](../users/drinkto/packages.nix) 的 `[ ... ]` 表示列表，`with pkgs;` 让列表中的 `ripgrep` 指向 `pkgs.ripgrep`。若只需要命令行程序，把包放在使用它的用户或系统列表中即可。需要生成配置或服务时，先查 [Home Manager](https://nix-community.github.io/home-manager/options.xhtml) 或 [NixOS](https://search.nixos.org/options)。

在[用户入口](../users/drinkto/default.nix) 找到 Ghostty，再找哪个文件会处理它的桌面启动器。

```bash
rg -n 'programs\.ghostty|ghostty\.nix' users modules/home
nix eval --json .#homeConfigurations.e490.config.programs.ghostty.enable
```

预期为 `true`。[ghostty.nix](../modules/home/apps/ghostty.nix) 的 `lib.mkIf` 让启动器修正随官方开关生效。关闭安装开关前还需检查快捷键中直接引用的包。

## 3. 从主机学会读模块和导入

[主机入口](../hosts/e490/default.nix) 中的 `{ pkgs, ... }:` 表示接收参数的函数。模块系统提供 `pkgs`、`lib` 和 `config`。`imports` 列出参与合并的模块。目录路径会读取 `default.nix`。检查[桌面清单](../modules/nixos/desktop/default.nix)导入的输入设置，再看 Niri 的真实输入配置归谁管理。

```bash
nix eval --json .#nixosConfigurations.e490.config.services.libinput.touchpad.tapping
nix eval --raw .#homeConfigurations.e490.config.modules.home.desktop.niri.outputConfig
```

第一条为 `true`，对应 Xorg 输入设置。第二条显示 E490 内屏和缩放，来自[本机用户配置](../hosts/e490/drinkto.nix)。Niri 的触摸板设置直接写在[生成 KDL 的模块](../modules/home/desktop/niri.nix)里。能解释为什么改 Xorg 设置不能调整 Niri，才算找对了配置层。

## 4. 从 flake 学会验证

[flake.nix](../flake.nix) 声明依赖来源，`flake.lock` 锁定版本。两个输出分别用系统和用户模块生成结果。沿[架构图](ARCHITECTURE.md)追踪它们汇合的位置。

```bash
nix eval --raw .#nixosConfigurations.e490.config.services.displayManager.defaultSession
nix eval --json .#nixosConfigurations.e490.config.services.displayManager.sessionData.sessionNames
nix eval --raw .#homeConfigurations.e490.activationPackage.drvPath
```

当前默认值 `niri` 应在会话列表中，另有 `steam`。第三条返回构建计划的路径。它不能证明用户环境已成功构建。完整验证见[升级手册](UPGRADE.md)。

## 5. 第一次动手

先按 [AGENTS.md](../AGENTS.md) 了解工作区规则。在实验分支里，给 drinkto 的 `programs.zsh.shellAliases` 增加一行 `gstbrief = "git status --short";`。只需改[用户入口](../users/drinkto/default.nix)。用下面的命令确认系统集成和独立输出都返回 `git status --short`。

```bash
nix eval --raw .#nixosConfigurations.e490.config.home-manager.users.drinkto.programs.zsh.shellAliases.gstbrief
nix eval --raw .#homeConfigurations.e490.config.programs.zsh.shellAliases.gstbrief
nix flake check --show-trace
nixos-rebuild build --flake .#e490
```

练习结束后只撤去刚加的那一行并核对 `git diff`。整个练习无需切换系统。进阶练习可以读[代理模块](../modules/nixos/network/proxy.nix)，说明为什么后端选择需要枚举、为何 dae 的两个输入必须二选一。

## 给 Agent 的任务示例

Codex 和 OpenCode 使用仓库根目录的 [AGENTS.md](../AGENTS.md)，Claude Code 通过 [CLAUDE.md](../CLAUDE.md) 引用同一份规则。其他工具可把 AGENTS.md 加入上下文。描述任务时给出目标、范围、验收结果和是否允许修改。

**学习一项配置**

> 只读讲解 E490 上的 Niri 缩放。请从最终值反向找到主机差异、用户模块和生成文件。解释每个文件为何存在，给出可复现的查询命令和预期结果，最后留一道不用切换系统的小练习。

**完成一个小改动**

> 给 drinkto 增加 gstbrief 别名，执行 git status --short。适用于该用户的所有主机。先检查是否已有同名别名，沿用现有 Zsh 配置。验证两种 Home Manager 入口的最终值，按仓库规则构建。说明如何撤销这次改动，停在构建完成。

**审查一次架构变化**

> 只读审查当前 diff，假设下一台设备是无图形界面的主机。检查它会继承哪些桌面服务、权限和个人软件。按影响排序，给出文件位置、复现方法、最小修改和需要推迟的抽象。区分已验证结果与推断。

**升级与交接**

> 只更新 llm-agents。记录基线，在升级手册规定的范围内验证，说明锁文件涉及哪些节点、闭包变化及失败原因。交接时列出分支、改动文件、已运行命令、未验证的运行时行为。不要部署。

## 扩展计划

| 何时开始 | 最小改动 | 完成标准 |
| --- | --- | --- |
| 日常升级 | 每次一个 input，复查[兼容项](WORKAROUNDS.md) | 比较新旧闭包，构建 e490，核对独立用户输出，保留回滚代际 |
| 需要抓包分析 | 按[待办](BACKLOG.md)处理 Wireshark 抓包权限 | `dumpcap -D` 可用且无需手工提权 |
| 需要第二个用户 | 单独建立用户入口，在主机添加账户和 Home Manager 绑定 | 分别检查家目录、组、信任权限和软件。新用户不继承 drinkto 的 Git 身份和个人包 |
| 需要第二台主机 | 按下方步骤注册。两个主机有重复组装代码时再提取小函数 | 原机和新机独立构建，CI 分别验证，主机差异不串用 |
| 出现第二种平台 | 按实际架构提供包集、formatter 和检查，先确认非自由软件及驱动支持 | 每个目标均可求值，在匹配架构上完成构建 |
| 需要部署或备份多机 | 先演练恢复，明确密钥归属和授权范围，再选运维工具 | 能在隔离环境恢复用户数据，单台失败可独立回退 |

### 第二台主机的接入顺序

1. 建立自己的主机目录，使用目标机生成的硬件配置。决定引导、网络、账户、权限和初始兼容版本。不要复制 E490 的磁盘标识、SSH 公钥或信任列表。
2. 导入 [系统模块](../modules/nixos/default.nix)。桌面主机可再选[图形环境](../modules/nixos/desktop/default.nix)。无桌面机器先核对网络、引导、地区和软件许可策略。
3. 若复用 drinkto，先检查其桌面及软件是否适用。只在需要不同选择时拆出个人共用部分。仅需本机差异时，参考 [E490 用户配置](../hosts/e490/drinkto.nix)。
4. 在 flake 显式注册主机。需要独立用户输出时，复用同一个用户模块路径，可用 `用户名@主机名` 区分新增组合。已有 `homeConfigurations.e490` 继续有效。
5. 保留 [e490 检查](../checks.nix)，给新机写符合其用途的验证条件。复查 [CI](../.github/workflows/flake_evaltests.yml) 和 [Justfile](../Justfile) 中指定的目标。

设计依据与架构取舍见[决策记录](DECISIONS.md)。尚未实施的事项见[待办](BACKLOG.md)。
