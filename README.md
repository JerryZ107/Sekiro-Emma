# 永真 Mod · 防反与 3 秒吐纳

当前本地快照使用 EndureAttack 处理左右滑步、蹁跹和收刀十字斩的防反起手。吐纳持续 3 秒，三段依次恢复最大生命值的 5%、5%、10%，前两段各恢复 10% 躯干，末段触发原版 30% 躯干恢复。完成后每 2 秒恢复 1% 生命与躯干，持续 30 秒，期间仍可防反。收刀十字斩（3060）与后撤收刀十字斩（3080）从起手满 0.8 秒到不足 2 秒时感知来袭，优先转快速十字斩（3019），未受攻击时沿用原有吐纳判定。防反感知覆盖 360°，保留距离、冷却和分支概率。

防反时识别到水平斩、手里剑追斩、爆竹追斩、机关斧横扫或长枪追斩的标记后，左右滑步的 20% 概率转给原版防反。EmmaCombat.csv 中的 SWEEP 记录命中的标记。

| 仓库文件 | 相对游戏目录的安装路径 |
| --- | --- |
| route60/ai.dcx | mods/script/aicommon.luabnd.dcx |
| nativefinish/ani.dcx | mods/chr/c7400.anibnd.dcx |
| nativefinish/dinput8_Emma.dll | dinput8_Emma.dll |

退出游戏后再替换文件。Git 切换版本不会自动修改游戏目录。根目录的 Install-pauseonly.cmd 等脚本用于历史版本。

本地仓库位于 `mods1/永真`。AI 源码和测试在 `route60`，当前动画事件、DLL 源码和测试在 `nativefinish`。根目录下的 `chr`、`script` 保留原工作区的素材和脚本。当前安装文件以上表为准。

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
