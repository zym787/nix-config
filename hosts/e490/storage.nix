# E490 内置 SATA 硬盘的数据分区：NTFS，开机自动挂载。
# NTFS 支持由 modules/nixos/desktop/default.nix 的 boot.supportedFilesystems 提供。
{...}: {
  fileSystems."/mnt/Document" = {
    device = "/dev/disk/by-uuid/4C7C71EF7C71D3E4";
    fsType = "ntfs3";
    noCheck = true;
    options = [
      "nofail"
      "x-systemd.device-timeout=10s"
      "uid=1000"
      "gid=100"
      "umask=0022"
    ];
  };

  fileSystems."/mnt/BigData" = {
    device = "/dev/disk/by-uuid/9C24AEEA24AEC71C";
    fsType = "ntfs3";
    noCheck = true;
    options = [
      "nofail"
      "x-systemd.device-timeout=10s"
      "uid=1000"
      "gid=100"
      "umask=0022"
    ];
  };

  # 声明挂载点，避免首次挂载时目录不存在。
  systemd.tmpfiles.rules = [
    "d /mnt/Document 0755 root root -"
    "d /mnt/BigData 0755 root root -"
  ];
}
