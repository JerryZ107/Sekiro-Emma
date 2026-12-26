# 永真 Mod · 防反与 3 秒吐纳

当前本地快照使用 EndureAttack 处理左右滑步、蹁跹和收刀十字斩的防反起手。吐纳持续 3 秒，2.024 秒时触发回血，期间仍可防反。收刀十字斩（3060）与后撤收刀十字斩（3080）共用吐纳判定，玩家出刀时优先快速十字斩。

防反时识别到水平斩、手里剑追斩、爆竹追斩、机关斧横扫或长枪追斩的标记后，左右滑步的 20% 概率转给原版防反。EmmaCombat.csv 中的 SWEEP 记录命中的标记。

| 仓库文件 | 相对游戏目录的安装路径 |
| --- | --- |
| horizontal/ai.dcx | mods/script/aicommon.luabnd.dcx |
| sheath3060/ani.dcx | mods/chr/c7400.anibnd.dcx |
| horizontal/dinput8_Emma.dll | dinput8_Emma.dll |

退出游戏后再替换文件。Git 切换版本不会自动修改游戏目录。根目录的 Install-pauseonly.cmd 等脚本用于历史版本。

AI、DLL 源码和测试在 horizontal。使用 Lua 5.0.3 从仓库根目录依次运行 `luac.exe -s -o horizontal/ai.luac horizontal/Parry.lua`、`python horizontal/splice.py` 和 `lua.exe horizontal/test.lua`，在 horizontal 目录运行 pack.ps1 和 build.cmd。动画包沿用 sheath3060。打包使用 PowerShell 7 和 SoulsFormats。仓库含本地游戏资源，仅供本机使用。

## 历史版本 · 停顿期反击版

本地快照保留当前安装文件、源代码、测试和上一版回退资源。蹁跹 3061 仅在 0.6 秒至 1.2 秒前的停顿期响应玩家攻击，切换到 3075。原版和快速版均保留后两段变招。AI 采用 breath45 版本。

| 仓库文件 | 相对游戏目录的安装路径 |
| --- | --- |
| breath45/ai.dcx | mods/script/aicommon.luabnd.dcx |
| pauseonly/ani.dcx | mods/chr/c7400.anibnd.dcx |
| pauseonly/dinput8_Emma.dll | dinput8_Emma.dll |

仓库位于游戏目录下的 `mods1/EmmaTest`。退出游戏后，`Install-pauseonly.cmd` 从 breath45 版升级，`Back-to-breath45.cmd` 回退。脚本会检查已有文件的哈希。Git 切换版本不会自动修改游戏安装目录。

AI 源码和测试在 `breath45`，动画事件、DLL 源码和测试在 `pauseonly`。短版动作生成脚本在 `instant/clip.py`。构建依赖本机 Lua 5.0.3、Python、NumPy、SciPy、VS 2022、MinHook 和 SoulsFormats。仓库含本地游戏资源，仅供本机使用。
