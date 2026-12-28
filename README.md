# 修罗斩·其一 · 防反与 3 秒吐纳

当前本地快照使用 EndureAttack 处理左右滑步、蹁跹和收刀十字斩的防反起手。吐纳持续 3 秒，三段依次恢复最大生命值的 5%、5%、10%，前两段各恢复 10% 躯干，末段在第 2.967 秒恢复 15% 躯干，三段合计 35%。完成后每 2 秒恢复 1% 生命与躯干，持续 30 秒，期间仍可防反。收刀十字斩（3060）与后撤收刀十字斩（3080）从起手满 0.8 秒到不足 2 秒时感知来袭，优先转快速十字斩（3019），未受攻击时沿用原有吐纳判定。防反感知覆盖 360°，保留距离、冷却和分支概率。

防反时识别到水平斩、手里剑追斩、爆竹追斩、机关斧横扫或长枪追斩的标记后，左右滑步的 20% 概率转给原版防反。EmmaCombat.csv 中的 SWEEP 记录命中的标记。

## 增量安装

只需分发一个 EXE 文件。退出游戏后双击 [Emma-Setup.exe](installer/Emma-Setup.exe)。安装器会从所在目录、Steam 主目录、其他 Steam 库和固定磁盘常见目录查找 `sekiro.exe`。核对下拉框中的路径，也可以点“浏览”手动选择。预检显示加载方式、生效目录、战斗 AI、动作资源和战斗 DLL 的状态。点击“安装 / 更新”应用改动。

- 独立安装会按需补入魄术仓库附带的 Mod Engine（Katalash）及配置。检测到魄术时复用其链载。已有兼容的 64 位原生代理和额外链载路径由 `Emma-data` 记录并转接。遇到无法识别的配置或冲突，先核对提示中的文件和动作编号，再点“重新检测”。
- 安装器同步处理公共 AI 包和 m11_01、m11_02 两个地图包中的 740000 battle 和 logic。原版缺少地图覆盖文件时，从原版资源生成覆盖包。复兴等已集中管理 AI 的地图包只更新已有的永真脚本，缺少的条目不会补入。动作包处理 3040、3075 两个 HKX，以及事件表的 3015、3016、3027、3040、3060、3061、3075、3080、4100、5201、5202、5203。不同动作的事件可并存。相同动作有其他修改时中止合并。
- “卸载”会撤销安装记录中的改动，同时清理能识别的旧版永真 DLL、手动版 AI、动作改动和直接链载设置。没有安装记录时也可使用。遇到未知同名 DLL 会停止。保留其他 Mod 的无关改动、备份和日志。
- 安装记录和启动检查程序位于 `Emma-data`。安装器使用 `Emma-backups` 保存回滚所需的文件。若写入中断，请退出游戏，点击“重新检测”并确认恢复。
- 启动复查用文件大小和创建、修改、变更时间检测变化，发现变化时重新校验。若提示已重新合并资源，请重启游戏。手动预检会跳过启动缓存。

在仓库根目录运行 `pwsh -File installer/build.ps1` 构建单文件安装器，运行 `pwsh -File installer/test.ps1` 做隔离测试。命令行支持 `Emma-Setup.exe check|install|uninstall|recover "游戏目录"`。`check` 只预检，`recover` 撤销中断写入。构建读取 `route60/ai.dcx`、`nativefinish/ani.dcx` 以及本机魄术仓库的 `third_party/modengine` 和 SoulsFormats。根目录的 Install-pauseonly.cmd 等脚本用于历史版本。

在仓库根目录运行 `.\lua.exe route60/test.lua` 检查 AI，在 `nativefinish` 目录运行 `.\test.exe` 检查恢复和连招。重新构建 DLL 可运行该目录的 `build.cmd`。仓库含本地游戏资源，仅供本机使用。

## 历史版本 · 停顿期反击版

本地快照保留当前安装文件、源代码、测试和上一版回退资源。蹁跹 3061 仅在 0.6 秒至 1.2 秒前的停顿期响应玩家攻击，切换到 3075。原版和快速版均保留后两段变招。AI 采用 breath45 版本。

| 仓库文件 | 相对游戏目录的安装路径 |
| --- | --- |
| breath45/ai.dcx | mods/script/aicommon.luabnd.dcx |
| pauseonly/ani.dcx | mods/chr/c7400.anibnd.dcx |
| pauseonly/dinput8_Emma.dll | dinput8_Emma.dll |

仓库位于游戏目录下的 `mods1/永真`。退出游戏后，`Install-pauseonly.cmd` 从 breath45 版升级，`Back-to-breath45.cmd` 回退。脚本会检查已有文件的哈希。Git 切换版本不会自动修改游戏安装目录。

AI 源码和测试在 `breath45`，动画事件、DLL 源码和测试在 `pauseonly`。短版动作生成脚本在 `instant/clip.py`。构建依赖本机 Lua 5.0.3、Python、NumPy、SciPy、VS 2022、MinHook 和 SoulsFormats。仓库含本地游戏资源，仅供本机使用。
