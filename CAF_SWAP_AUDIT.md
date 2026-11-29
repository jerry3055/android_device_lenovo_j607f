# Vendor blob audit: Lenovo TB-J607F/J607Z — Android 13 → LineageOS 23.2 (A16)

Source of blobs: TB-J607Z stock ROW (`TB-J607Z_USR_S160196_...`, Android 12) extracted into
`vendor/lenovo/J607Z/proprietary/` (~1594 files, 584 MB), listed in
`device/lenovo/J607F/proprietary-files.txt`.

Legend for 决策: **开源替换(OK)** = in LOS23.2 workspace 有对等 CAF/LOS 开源实现且已(或即将)切换为源码构建;
**保留blob** = 无对等开源实现(闭源固件/厂商栈), 或替换代价超出本移植(需独立子项目), 保留并注明理由;
**待构建验证** = 与 A16 兼容性由编译/运行结果裁定.

## 决定:整类开关

| # | 类别 | proprietary-files.txt 范围 | 决策 | 理由/替换来源 |
|---|------|---------------------------|------|---------------|
| 1 | **Display / 图形 HAL** | Display(687), Display-calibration, Display Postprocessing, Graphics/SDM/Vulkan(896–960) | 开源替换(OK) | LOS23 已用源码 HAL。device.mk `BOARD_DISPLAY_HAL=hardware/qcom-caf/sm8250/display`(manifest 内, lineage-23.2-caf-sm8250) 编译 composer/gralloc/allocator; 其余专有项多为 runtime 附加库, 保留或按构建冲突裁剪 |
| 2 | **Audio HAL/effects** | Audio(112–153), Audio-Hardware(154), ACDB(3–96), soundfx | 保留blob | LOS23 无 lito 专用 caf audio; caf-sm8250/audio 的 `configs/lito/lito.mk` 要求内核音频 DLKM(techpack asoc 机器/编码器模块 ~30 个), 而本内核 defconfig(vendor/arnoz) 未启用任何 QDSP6/Q6/APR/机器驱动(`CONFIG_SND_SOC_QCOM` 关闭) → 开源替换=内核音频子系统整体 DLKM 化, 独立子项目。本期维持与 A13 完全一致的内核音频配置+blob, 不引入功能回退 |
| 3 | **Camera (CAMX/CHI)** | Camera(248–519), Camera Firmware | 保留blob | CAMX/chi-cdk 无完整开源替代; vendor.qti.hardware.camera…provider 由 blob+CAF 骨架组成 |
| 4 | **GNSS / GPS** | GNSS(826), GPS(847) | 保留blob | vendor.qti.gnss@4.0 / loc_hal 闭源; 树内 hardware/qcom/sm7250/gps 仅 libgps.utils 等辅助, 不足以对等 |
| 5 | **Bluetooth** | Bluetooth(211) | 保留blob | bt_host/controller 栈由高通闭源(QCA6390/cherokee 相关); android.hardware.bluetooth@1.0-impl-qti 等无对等源码 |
| 6 | **Wi-Fi / WCNSS** | WiFi(1725) | 保留blob | qca_cld3 固件/驱动配置; 驱动由 kernel 侧提供 |
| 7 | **FM 收音机** | FM(804) | 保留blob | qcom.fmradio 框架 + 闭源 libfmjni 变体; LOS23 opensource libfmjni/fm-commonsys 仅覆盖部分 |
| 8 | **Radio/IMS/数据(QMI)** | RIL(1239), RIL(IMS)(1347), QMI(1165), DPM(711), CNE(541), Data | 保留blob | vendor.qti 的 RIL/IMS/数据栈无开源对等; vendor/codeaurora/telephony + QMI 框架在 LOS23 树为骨架, 实体仍是厂商闭源 |
| 9 | **Dolby / 音效** | Dolby(669) | 保留blob | 闭源授权组件; A13 已随 GMS/授权剥离? (构建验证) |
| 10 | **DRM/Widevine** | DRM(740–780) | 保留blob | L1/L3 闭源 |
| 11 | **Secure-UI/ESE/Soter/QTEE** | ESE(784), Soter(1693), QTEE Connector(1230), Trusted UI(1719) | 保留blob | TrustZone 生态闭源 |
| 12 | **热管理** | Thermal(1706) | 保留blob | thermal-engine 闭源(vendor/qcom/opensource/thermal-engine 是辅助); LOS23 caf thermal 服务仅限部分 SoC |
| 13 | **传感器** | Sensors(1644–1671), Sensor-calibrate, Sensor-configs | 保留blob | sensors.ssc (SLPI 侧) 闭源; multihal 服务为源码 |
| 14 | **Vibrator** | (device 内置 vibrator/) | 开源替换(OK) | vendor.qcom/opensource/vibrator 或 device 内 vibrator service 已源码; 构建验证 |
| 15 | **ML/CV/CDSP** | ADSP(57), CDSP(522), ML(1023), SCVE(1671) | 保留blob | fastcv/snpe/hexagon 闭源 skel |
| 16 | **充电/外设小项** | Charger(535), Factory(794), Time(1713) | 保留blob | 依赖 vendor 闭源或无关紧要 |
| 17 | **其他库级专有** (libdiag, libqmi…) | 各处 | 保留blob | 无对等开源 |

## A16 迁移中的 HIDL→AIDL/模块代际调整(编译驱动, 已实施)
| 项 | A13 | A16(LOS23) |
|----|-----|-----------|
| boot control | HIDL android.hardware.boot@1.1-impl-qti + bootctrl.lito | caf AIDL android.hardware.boot-service.qti(.recovery) |
| DRM clearkey | android.hardware.drm@1.4-service.clearkey | android.hardware.drm-service.clearkey (AIDL) |
| USB | android.hardware.usb@1.3-service-qti | android.hardware.usb-service.qti (+gadget-service.qti) |
| LiveDisplay | vendor.lineage.livedisplay@2.0-service-sdm | vendor.lineage.livedisplay-service.sdm (AIDL) |
| WiFi | android.hardware.wifi@1.0-service (HIDL) | AIDL 转换另列跟进(wifi-service) |
| OMX 编码器/audio 封装库 | libOmx*/libmm-omxcore/libaacwrapper/... | 移除(A16 仅 Codec2) |
| kernel 头库/dlkm glue | kernel/techpack 内 Android.mk | 移除(由 hardware/qcom-caf/common 提供) |

## 开源替换执行清单(已做/待做)

| 组件 | 替换方式 | 状态 |
|------|---------|------|
| Display composer/gralloc/allocator | `hardware/qcom-caf/sm8250/display`(LOS23 caf, 已在 tree) | 树内组件; device 已指向 (BOARD_DISPLAY_HAL) ✅ |
| Boot control | `hardware/qcom-caf/bootctrl` + opensource bootctrl.lito | 树内; A13 已源码 ✅ |
| livedisplay / power / 部分服务 | LOS23 lineage/vendor.qcom 源码 | 构建期核对 |
| Audio HAL | 需 kernel 音频 DLKM + caf-sm8250/audio configs/lito — **独立子项目** | 待定(本期保留blob) |

## boot control 修复记录（VABC sideload 卡 bootloader/snapshotted）

**根因**：`hardware/qcom-caf/bootctrl/gpt-utils/Android.bp` 默认给 `libgptutils.qti`
加 `-D_BSG_FRAMEWORK_KERNEL_HEADERS` → `recovery-ufs-bsg.cpp` 编译进"走 `/dev/ufs-bsg`"
的分支。本机 4.19 内核无 UFS BSG 驱动（无 `CONFIG_SCSI_UFS_BSG`、无 `drivers/scsi/ufs/*bsg*`），
`/dev/ufs-bsg` 永远不存在 → `setActiveBootSlot` 里切换 xbl boot LUN 的步骤失败。
之前的临时补丁把它改成"跳过 boot LUN 切换"，结果是 boot LUN 未切换，ABL 仍从 source 槽的
xbl 启动，`current-slot` 停留在 source，而 misc 里 merge 状态是 SNAPSHOTTED → ABL 拒绝引导
source 槽 → 永远卡 bootloader。

**修复**：
1. `hardware/qcom-caf/bootctrl/gpt-utils/Android.bp`：`USE_BSG_FRAMEWORK` 默认改为**不**加
   `-D_BSG_FRAMEWORK_KERNEL_HEADERS`（仅显式 `true` 时加）→ 走 `/dev/sg*` + `UFS_IOCTL_QUERY`
   路径（内核已有 `CONFIG_CHR_DEV_SG=y` + UAPI `UFS_IOCTL_QUERY`/`ufs_ioctl_query_data`）。
   该路径与 A13 设备树 `librecovery_updater.arnoz` 完全一致，A13 已验证可用。
2. `recovery-ufs-bsg.cpp` 撤销"跳过"补丁，恢复原始 `return ret`。

## 备注
- 本表为初稿; 随 LineageOS 23.2 全量构建的错误反馈与 A16 运行验证持续修订。
- 产物侧重点: 保证设备功能不回退, 替换仅限"对等开源实现存在且可编译运行"。
