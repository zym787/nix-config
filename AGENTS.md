# Agent 指引

> 修改配置前先读本文件、`doc/ARCHITECTURE.md` 和 `doc/UPGRADE.md`。
> 基线分支：`main`（模块化重构已合并；后续实验请新建分支）。

本文件规定 agent 的工作边界；目录与 option 对照见 `doc/ARCHITECTURE.md`，
升级操作见 `doc/UPGRADE.md`。开始前先查看 `git status --short --branch`，
保留已有工作区改动；需要试验配置时从 `main` 建新分支。

## 当前状态

- 当前主机：`e490`；当前用户：`drinkto`
- 当前桌面：**Niri + DMS + DMS Greeter（默认）+ Steam gamescope**
- 显示管理器：DMS Greeter（greetd + dux-greeter，Niri compositor）；Niri 会话默认
- 代理默认：**Clash Verge Rev（Mihomo，TUN）**；可选 dae / v2ray / sing-box
- 构建：`nixos-rebuild build --flake .#e490`
- 切换：`sudo nixos-rebuild switch --flake .#e490`（由用户确认后执行）
- 检查：`nix flake check --show-trace`
- 文档入口：`README.md`、`doc/ARCHITECTURE.md`、`doc/UPGRADE.md`、`doc/WORKAROUNDS.md`、`doc/PROXY.md`、`doc/BACKLOG.md`

## 目录与边界

```text
hosts/e490/          机器专属配置：硬件、GPU、打印、主机功能开关
modules/nixos/       系统级模块：base 始终启用；desktop/gaming/network/input/system 按需启用
modules/home/        用户级模块：base 始终启用；agents/apps/desktop/input/system 按需启用
users/drinkto/       个人身份、用户层开关、极少量个人覆盖
settings/            全局数据：镜像源、insecure 包、theme
doc/                 架构、升级、workaround、桌面/代理文档
```

- **系统级选项**：`hosts/e490/default.nix` 优先，只对跨多个官方配置的功能定义 `modules.<domain>.<feature>.enable`。
- **用户级软件**：优先使用 Home Manager/NixOS 官方 `programs.*.enable`、`services.*.enable`；无官方模块或需要组合多个包时，才定义 `modules.home.apps.<name>.enable`。
- **编码 agent**：Codex / Claude Code / OpenCode 使用官方 `programs.codex`、`programs.claude-code`、`programs.opencode`；非敏感配置放 `modules/home/agents/`，密钥/登录态不入库。
- **不要**为已有官方 enable 的单一软件再造一层同义开关。
- **主机专属**参数不要放 `modules/` 公共模块。
- **主题/颜色/字体**统一放 `settings/theme.nix`（纯数据），不要在多个模块复制。

## 硬性规则

1. 禁止硬编码 `/nix/store` 路径，使用 `${pkgs.xxx}/相对路径`。
2. 文件只留生效配置；旧代码删除，交给 `git log`。
3. 新文件先 `git add` 再 `nixos-rebuild build`，flake 只看到 Git tracked 文件。
4. 不手动编辑 `flake.lock`；更新 input 使用 `nix flake update <input>`，一次一个。
5. 不直接自动执行 `sudo nixos-rebuild switch`；`build` 通过后由用户确认。
6. 引入临时方案、固定 rev、补丁或兼容处理，必须在 `doc/WORKAROUNDS.md` 记录原因和移除条件。
7. 改代理方案时，默认保留 Clash Verge 可用；切换 backend 前确保 dae/v2ray/sing-box 配置已准备好，避免断网。
8. 迁移/重构期间不要混入 `flake.lock` 更新；保持 `stateVersion` 值不变，只移动归属。
9. 新增/修改文档要与实际路径、option 名一致；完成一次修改后运行：
   ```bash
   nix flake check --show-trace
   nixos-rebuild build --flake .#e490
   ```

## 代理开发约定

- 配置入口：`modules/nixos/network/proxy.nix`
- 选项：
  ```nix
  modules.network.proxy.enable = true;
  modules.network.proxy.backend = "clash-verge"; # clash-verge | dae | v2ray | sing-box
  ```
- Clash 后端默认启用；dae/v2ray/sing-box 必须提供配置后切换，详见 `doc/PROXY.md`。
- Clash 用户级自动更新策略在 `modules/home/apps/clash-verge.nix`。

## 提交与验证

- 提交信息使用 Conventional Commits：`type(scope): subject`。
- 重构阶段一次只做一类变化；每个阶段单独提交并通过 build。
- 新增模块需同步：
  - 对应 option 和注释；
  - `doc/ARCHITECTURE.md` / `doc/UPGRADE.md` / `doc/WORKAROUNDS.md`（如适用）；
  - 必要时 `flake.nix` 的 eval checks。
- 当前配置以本文件、`doc/ARCHITECTURE.md` 和实际模块为准；历史审计已删除，后续计划见 `doc/BACKLOG.md`。

## 多 agent 协作与交接

- 先按文件划分任务和写入范围。同一文件由一位 agent 负责编辑；其他 agent 可只读审查，
  将发现和建议交给负责者，避免覆盖彼此的工作。
- 开工时记录目标、分支、已有改动及将修改的文件；交接时说明已改文件、尚未解决的事项、
  验证命令与结果。不要把“已评估”写成“已构建”，也不要把构建成功写成已切换。
- 新模块同时核对 `modules/nixos/default.nix` 或 `modules/home/default.nix` 的 import、
  主机或用户入口开关、文档与必要的 eval check。新增文件先暂存再运行 flake 命令。
- 共享工作区只提交自己负责的文件；暂存前查看 `git diff`，提交前查看
  `git diff --cached`。不要用 `git add -A` 把其他 agent 的工作收入提交。
- 架构建议先写明现状证据、影响和触发改动的条件。除非任务要求实施，
  不把审查发现与文档整理混进同一次配置变更。

## 常见错误

| 报错 | 原因 | 修复 |
| :--- | :--- | :--- |
| `Path ... is not tracked by Git` | 新文件未 add | `git add` 后重新 build |
| `The option ... does not exist` | 系统级/用户级层级写错 | 查模块 path 与 `modules/` 位置 |
| `Refusing to evaluate package ... insecure` | 不安全包 | 在 `settings/default.nix` 的 `permittedInsecurePackages` 放行 |
| `bind: permission denied`（Clash DNS） | TUN 需要 53 能力 | 检查 `modules/nixos/network/proxy.nix` 的 Clash capability |
| `assertion` backend 配置失败 | dae/v2ray/sing-box 配置缺失或冲突 | 查 `doc/PROXY.md` 对应 backend |
| Niri 登录黑屏 | KDL 配置错误 | `niri validate -c ~/.config/niri/config.kdl`，查看 `journalctl --user-unit=niri -b` |
| 切换 DM 后注销停在 TTY1 控制台 | `nixos-rebuild switch` 不会重启运行中的 `display-manager.service`，旧会话占用 VT/DRM | 重启系统，或 TTY 执行 `sudo systemctl restart display-manager.service`；查 `journalctl -b -u greetd` |
