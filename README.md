# YLN
* 基于 [Perseus](https://github.com/Egoistically/Perseus) 和 [PiePerseus](https://github.com/4pii4/PiePerseus) 源代码创建，优化并新增功能。  
本项目二次开发名为 **Elaina**，配置文件名为 `Elaina.json`。

## 教程
* 使用mt管理器，在游戏根目录下找到Elaina.json，enable改成true启用对应模块，false禁用对应模块
* true/false 启用对应参数，-1为默认数值
* 修改后需要重启游戏以使配置生效

## 下载和更新
* 使用Release里的压缩包或分卷压缩包，下载解压安装即可
* 以前就在用的可以单独把lib里的对应.so文件放到对应文件夹, 达到直接更新(3.3及以下版本暂不支持)
* 升级新版本之前建议备份一下旧版本，我只会轻微测试一次就发布

## 各渠道服安装包官方下载地址
若您有一定的动手能力，请自行fork本仓库，手动运行工作流来获取对应的APK

### 🧭 先确认用哪个工作流
本仓库有两个，别选错了：

| 要拿的包 | 用哪个工作流 | 怎么填 |
| :--- | :--- | :--- |
| 国服（官服 / 各渠道服） | `APK AzurLane Elaina Build Work` | `区服名称` 填渠道名；`APK下载链接` 多数情况可以留空 |
| 台服 / 日服 / 韩服 / 国际服 | `XAPK AzurLane Elaina Build Work` | 在下拉框里选 `TW` / `JP` / `KR` / `EN`，链接能自己拿到就填，拿不到就留空 |

### ✅ 直链可以留空的渠道
在 `APK AzurLane Elaina Build Work` 里运行，`下载链接` **留空就行**，脚本会自己去取当前最新包。区服名不分大小写都一样：

| 填写 | 渠道 | 取包方式 |
| :--- | :--- | :--- |
| `bilibili`（或任意未识别的写法） | 官服 B 服 | 碧蓝官网下载接口 |
| `xiaomi` | 小米 | 小米应用商店 |
| `vivo` | vivo | vivo 应用商店搜索接口 |
| `4399` | 4399 | a.4399.cn 移动详情页 |
| `360` / `qihoo` | 360 | m.app.so.com 详情页 |
| `lenovo` / `联想` | 联想 | 乐商店搜索 + yydownload |
| `yyb` / `tencent` | 应用宝 | sj.qq.com 详情页 |
| `jiuyou` / `uc` | 九游（UC） | a.9game.cn 页面 |
| `huawei` | 华为 | apkeep 华为应用市场 |
| `meizu` | 魅族 | 魅族应用商店 |

### ⚠️⚠️⚠️ 注意！！！
- **OPPO**、**荣耀**暂时还不能自动取链，请自行下载安装包，上传网盘后把直链填进 `下载链接`。网盘建议使用[钛盘](https://tmp.link)来获取下载直链

### 🧾 构建失败了怎么看
工作流是跑在 GitHub 的机器上的，跟本地环境无关。日志最后一行是 `Error: Process completed with exit code 1`，说明某一步没过去，往上翻找最后一条中文提示就行：

- `下载到的文件只有 xxx 字节` —— 直链返回的是错误页，不是安装包，多半是链接过期或网盘限制了一次性直链
- `Apktool下载失败` / `无法找到Apktool下载链接` —— 取不到 GitHub 上的 ApkTool，重跑一次通常就好
- `文件大小异常` / 反编译报错 —— 包没下完整，或者官方换了版本、补丁对不上


<div align="center" style="margin: 10px 0;">
  <a href="https://game.bilibili.com/blhx"><img src="images/bilibili.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://app.mi.com/details?id=com.bilibili.blhx.mi"><img src="images/xiaomi.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://sj.qq.com/appdetail/com.tencent.tmgp.bilibili.blhx"><img src="images/yingyongbao.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://www.9game.cn/search/?keyword=%E7%A2%A7%E8%93%9D%E8%88%AA%E7%BA%BF"><img src="images/jiuyou.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://game.vivo.com.cn/#/detail/56580"><img src="images/vivo.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://a.4399.cn/game-id-107008.html"><img src="images/4399.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://game.oppomobile.com/about/index2.html"><img src="images/oppo.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://app.so.com/detail/index?pname=com.bilibili.blhx.qihoo&id=3804929"><img src="images/360.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://game.mlinkapp.com/game/detail/3162763?contentId=3162763"><img src="images/meizu.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://3g.lenovomm.com/redsea/com.bilibili.blhx.lenovo"><img src="images/lenovo.svg" width="50" style="margin: 0 5px;"></a>
  <a href="https://www.honor.com/cn/tech/honor-app-market"><img src="images/honor.svg" width="50" style="margin: 0 5px;"></a>
</div>

## 预览
<img width="1296" height="769" alt="MuMuNxDevice_MoR2AVyFGX" src="https://github.com/user-attachments/assets/24ec6d06-6e11-4ab8-93f2-56b8de53e4a9" />
<img width="1296" height="769" alt="MuMuNxDevice_MGJ11O6uzD" src="https://github.com/user-attachments/assets/d9da0b0d-f7bf-4308-8bda-ded662bf8775" />

## Elaina 配置文件说明 (Elaina.json)

> **声明**：由@伊蕾娜/@Elaina构建，本资源完全免费禁止盗卖。如有闪退，请将`Elaina.json`删除后重启游戏。
> 
> **版本**：3.4.1
> 
> **项目地址**：[https://github.com/elaina-al/AL](https://github.com/elaina-al/AL)

### ✈️ 双方飞机 (Aircraft)
| 字段 (Field) | 默认值 (Default) | 说明 (Description) |
| :--- | :--- | :--- |
| `Enabled` | `false` | 功能总开关 (true=开, false=关) |
| `Accuracy` | `-1` | 命中率 |
| `AccuracyGrowth` | `-1` | 命中率成长值 |
| `AttackPower` | `-1` | 攻击力 |
| `AttackPowerGrowth` | `-1` | 攻击力成长值 |
| `CrashDamage` | `-1` | 碰撞伤害 |
| `Hp` | `-1` | 生命值 |
| `HpGrowth` | `-1` | 生命成长值 |
| `Speed` | `-1` | 航速 |

### 👾 敌方数据 (Enemies)
| 字段 (Field) | 默认值 (Default) | 说明 (Description) |
| :--- | :--- | :--- |
| `Enabled` | `false` | 功能总开关 (true=开, false=关) |
| `AntiAir` | `-1` | 防空 |
| `AntiAirGrowth` | `-1` | 防空成长值 |
| `AntiSubmarine` | `-1` | 反潜 |
| `Armor` | `-1` | 装甲 |
| `ArmorGrowth` | `-1` | 装甲成长值 |
| `Cannon` | `-1` | 炮击 |
| `CannonGrowth` | `-1` | 炮击成长值 |
| `Evasion` | `-1` | 机动 |
| `EvasionGrowth` | `-1` | 机动成长值 |
| `Hit` | `-1` | 命中 |
| `HitGrowth` | `-1` | 命中成长值 |
| `Hp` | `-1` | 生命值 |
| `HpGrowth` | `-1` | 生命成长值 |
| `Luck` | `-1` | 幸运值 |
| `LuckGrowth` | `-1` | 幸运成长值 |
| `Reload` | `-1` | 装填 |
| `ReloadGrowth` | `-1` | 装填成长值 |
| `Speed` | `-1` | 航速 |
| `SpeedGrowth` | `-1` | 航速成长值 |
| `Torpedo` | `-1` | 雷击 |
| `TorpedoGrowth` | `-1` | 雷击成长值 |
| `InstakillOnSpawn` | `false` | 敌方舰船生成即死 |
| `InstakillOnSpawnDelay`| `-1.0` | 敌方舰船生成即死延迟 (秒) |

### 🛡️ 己方数据 (Friendlies)
| 字段 (Field) | 默认值 (Default) | 说明 (Description) |
| :--- | :--- | :--- |
| `Enabled` | `false` | 功能总开关 (true=开, false=关) |
| `HpMultiplier` | `1.0` | 己方血量倍数 |
| `Damage` | `-1` | 武器伤害 |
| `ReloadMax` | `-1` | 最大装填时间 |

### 🎭 自慰/伪装功能 (Spoof)
> *注：自慰功能仅限本地客户端显示，其他人无法看到。*

| 字段 (Field) | 默认值 (Default) | 说明 (Description) |
| :--- | :--- | :--- |
| `Enabled` | `false` | 功能总开关 (true=开, false=关) |
| `Name` | `""` | 指挥官昵称 |
| `Id` | `""` | UID |
| `Lv` | `0` | 指挥官等级 |

### ⚙️ 杂项功能 (Misc)
| 字段 (Field) | 默认值 (Default) | 说明 (Description) |
| :--- | :--- | :--- |
| `Enabled` | `false` | 功能总开关 (true=开, false=关) |
| `ExerciseGodmode` | `false` | 演习无敌 |
| `FastStageMovement` | `false` | 快速移动 |
| `Skins` | `false` | 解锁全皮肤 |
| `AutoRepeatLimit` | `-1` | 连续作战次数 (自律次数) |
| `ChatCommands` | `false` | 聊天框命令 |
| `RemoveBBAnimation` | `false` | 移除舰船开炮动画 |
| `RemoveAwakenAnimation`| `false` | 移除觉醒动画 |
| `RemoveMoraleWarning` | `false` | 移除心情过低警告 |
| `RemoveHardModeStatLimit`| `false` | 移除困难属性限制 |
| `RemoveNSFWArts` | `false` | 移除不适合在公共场合展示的图像 (和谐图) |
| `AllBlueprintsConvertible`| `false` | 科研，所有图纸都可以转换 |
| `OathAll` | `false` | 全舰船誓约 |
| `UnlockUI` | `false` | 解锁全部战斗主题UI和头像框 |
| `EXProtection` | `false` | EX关卡防封/保护 |
| `MetaProtection` | `false` | Meta战防封/保护 |

---

## 感谢
* [Egoistically/Perseus](https://github.com/Egoistically/Perseus)
* [4pii4/PiePerseus](https://github.com/4pii4/PiePerseus)
* [Chtholly344/Azurlane-Build](https://github.com/Chtholly344/Azurlane-Build)
* [L-JINBIN/MTDataFilesProvider](https://github.com/L-JINBIN/MTDataFilesProvider)
* [ElainaAL](https://github.com/ElainaAL/ElainaAL)
