# Rime 用户配置：选择雾凇拼音 rime_ice，并把候选词页设为 9 个。
# rime-ice 的数据由 modules/nixos/input/fcitx5.nix 的 fcitx5-rime.override 提供，
# 这里只放用户覆盖文件，避免把整个 Rime 数据目录写死。
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.home.input.rime;
in {
  options.modules.home.input.rime.enable =
    lib.mkEnableOption "Rime rime-ice user configuration";

  config = lib.mkIf cfg.enable {
    xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
      patch:
        schema_list:
          - schema: rime_ice
        menu/page_size: 9
        ascii_composer/switch_key:
          Shift_L: commit_code
          Shift_R: commit_text
          Control_L: noop
          Control_R: noop
        key_binder/bindings:
          - { when: paging, accept: comma, send: Page_Up }
          - { when: has_menu, accept: period, send: Page_Down }
    '';
  };
}
