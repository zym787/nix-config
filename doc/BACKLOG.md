# 后续计划 / 已知待办

本文件只记录**当前核对后仍然有效**的后续事项；历史整改记录已从仓库移除，
需要时通过 `git log` 查看。完成一项后直接删除或勾选，不保留过期清单。

## 功能与可靠性

- [ ] **Wireshark 抓包权限**：`modules/home/base/packages.nix` 已包含 `wireshark`，
  但尚未启用 `programs.wireshark` 或把用户加入 `wireshark` 组；需要时补充并验证
  `dumpcap -D`。
- [ ] **SSH 决策**：`hosts/e490/default.nix` 保留了 SSH 公钥，但
  `services.openssh.enable` 未启用；决定删除公钥还是启用加固后的 sshd。
- [ ] **Flatpak activation**：`modules/home/system/flatpak.nix` 仍在 activation 中
  联网安装/修正 remote，错误被吞掉；用户层切换可能显示成功但应用未安装。
  后续可改为显式初始化命令，或至少报告失败并保留重试入口。
- [ ] **Btrfs 维护**：尚未启用定期 scrub / 快照；如需保护 `/home`，评估
  `services.btrfs.autoScrub` 与 snapper。
- [ ] **笔记本电源与休眠**：电池充电阈值、`boot.resumeDevice`/休眠尚未声明；
  需要时先验证硬件行为。
- [ ] **异地备份**：尚无 restic/borg 等异地备份方案。
- [ ] **Secrets 管理**：尚未接入 agenix/sops-nix；第一个密钥入仓前先确定方案。
- [ ] **字体回退顺序**：`modules/nixos/base/fonts.nix` 仍把等宽/文本字体放在
  emoji 前，必要时按实际字体渲染结果调整。

## 工程与长期维护

- [ ] **独立 Home Manager 输出映射**：`flake.nix` 的 `mkHome` 忽略 host 参数，
  `homeConfigurations.e490` 固定载入 `users/drinkto`。增加第二台主机或独立用户时，
  先建立明确的 host/user 映射并为每个输出增加 eval 检查。
- [ ] **文档入口收敛**：`README.md` 与 `doc/MAINTENANCE.md` 都包含操作命令，
  后续功能变更需同步核对；若再出现漂移，将 README 缩为导航并以 `doc/UPGRADE.md`
  作为升级流程的唯一详述。

- [ ] **pre-commit 自动 `git add`**：`.githooks/pre-commit` 格式化后会重新暂存整个
  文件；部分暂存时可能带入未预期改动，后续可改为检查模式或 git-hooks。
- [ ] **主機/用户抽象**：`nrs`/`nrb` 别名、`trusted-users`、Niri 的
  `eDP-1`/缩放仍绑定当前主机；出现第二台主机时再抽象。
- [ ] **CI 扩展**：当前 CI 做 flake checks + 独立 HM evaluation；完整闭包构建、
  缓存和多主机矩阵等有需要时再加，不自动部署。
- [ ] **历史文档**：`doc/GUIDE.md` 是历史设计参考，后续可继续压缩或归档。
- [ ] **公开仓库元数据**：配置文件/历史提交可能含邮箱、SSH 公钥、磁盘 UUID 等
  个人或设备元数据；公开前按 `doc/MAINTENANCE.md` 的隐私边界评估。
