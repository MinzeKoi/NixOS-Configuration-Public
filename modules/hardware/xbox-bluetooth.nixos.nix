{ ... }:
{
  # ====== Xbox Series 蓝牙配对兼容 ======
  # 部分固件需要主机分发身份信息，否则虽显示已连接，手柄仍快闪且无输入。
  # https://github.com/atar-axis/xpadneo/blob/master/docs/TROUBLESHOOTING.md#controller-keeps-blinking-after-pairing
  hardware.bluetooth.settings = {
    General = {
      Privacy = "device";
      JustWorksRepairing = "confirm";
    };
    # 连接间隔和延迟交回 BlueZ 默认策略，减少其他 BLE 外设耗电。
    # 如果旧固件手柄有兼容问题，可回退相关设置。
    LE.ConnectionSupervisionTimeout = 200;
  };
}
