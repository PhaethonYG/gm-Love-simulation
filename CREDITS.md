# 素材来源与授权（CREDITS）

本文件区分**项目原创素材**与**第三方授权素材**。机器可读的完整清单在 `data/assets/audio_manifest.json`（游戏内「设置 → 素材授权」由它生成）。

## 项目原创

- 程序代码、剧情文本、数据文件。
- 界面音效 `assets/audio/sfx_original/`（点击、菜单、提示、手机消息、好感度升降、剧情事件提示、脚步声）：由 `tools/audio_build_sfx.py` 加法合成，随项目授权。
- 占位音频 `assets/audio/bgm/`、`assets/audio/sfx/`（`tools/gen_placeholder_audio.py` 合成），作为第三方素材缺失时的回退。
- 手机壁纸与图标 `assets/ui/phone/`：程序生成 / 手绘 SVG。

## 第三方授权素材

所有第三方素材均允许商用、允许修改，且允许随源码公开分发原始文件（CC BY 4.0 / CC BY 2.1 JP / 公有领域），因此已提交至仓库。

### 音乐（BGM）

| 素材 | 作者 | 授权 | 需署名 | 可修改 | 可公开源文件 | 项目路径 | 场景 |
|---|---|---|---|---|---|---|---|
| [Pale_Warmth](https://peritune.com/blog/2024/12/05/pale_warmth/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/title.ogg` | 主菜单 |
| [Laid_Back3](https://peritune.com/blog/2021/04/06/laid_back3/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/daily.ogg` | 日常（公寓白天、公司、街道、公园、健身房、电影院） |
| [Petite_Walk](https://peritune.com/blog/2024/12/30/petite_walk/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/morning.ogg` | 清晨（公寓、公园早晨） |
| [SnowChill](https://peritune.com/blog/2022/12/08/snowchill/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/night.ogg` | 夜晚（公寓、街道、公园晚上） |
| [Cafe_Seaside](https://peritune.com/blog/2023/07/31/cafe_seaside/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/cafe.ogg` | 咖啡馆、餐厅 |
| [Hanadoki](https://peritune.com/blog/2025/03/03/hanadoki/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/xiaoyu.ogg` | 林小雨主题（她的剧情事件） |
| [Radiant_Sunshine](https://peritune.com/blog/2023/05/31/radiant_sunshine/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/xiaqing.ogg` | 夏晴主题（她的剧情事件） |
| [Sunlit_Café](https://peritune.com/blog/2025/03/07/sunlit_cafe/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/suwan.ogg` | 苏婉主题（她的剧情事件） |
| [Catnap](https://peritune.com/blog/2023/11/10/catnap/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/date.ogg` | 普通约会 |
| [Kitten's Caprice](https://peritune.com/blog/2024/04/18/kittens-caprice/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/sweet.ogg` | 暧昧与心动（第一次约会） |
| [Memories6](https://peritune.com/blog/2021/06/10/memories6/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/confession.ogg` | 告白（原 romance 场景） |
| [Dark_Moon](https://peritune.com/blog/2022/01/30/dark_moon/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/sad.ogg` | 悲伤与失落（关键选择选错） |
| [Echoed_Art](https://peritune.com/blog/2023/10/13/echoed_art/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/tension.ogg` | 紧张与冲突（苏婉提案危机） |
| [Recollection](https://peritune.com/blog/2022/05/03/recollection/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/ending_happy.ogg` | 幸福结局 |
| [Hesitation](https://peritune.com/blog/2022/02/26/hesitation/) | PeriTune | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 是 | 是 | 是 | `assets/audio/thirdparty/bgm/ending_bittersweet.ogg` | 遗憾（告白被拒绝分支） |

来源网站：PeriTune（https://peritune.com/）。授权依据：https://peritune.com/about/ ——「2026年2月以前に公開された楽曲：従来の Creative Commons Attribution 4.0 International (CC BY 4.0) が継続して適用されます」。所选曲目均发布于 2021-04 至 2025-03。2026 年 3 月以后的新曲适用 PeriTune 独自规约（禁止原文件再分发），本项目未使用。

商用：可（ゲーム等媒体を問わず利用可）。原文件未修改（OGG）；播放音量在游戏内按 `gain_db` 补偿。

### 音效与环境音

| 素材 | 作者 | 授权 | 需署名 | 可修改 | 可公开源文件 | 项目路径 | 场景 | 修改 |
|---|---|---|---|---|---|---|---|---|
| [Door handle creaking](https://commons.wikimedia.org/wiki/File:Door_handle_creaking.ogg) | stephan (pdsounds.org) | [Public Domain (PD-pdsounds.org)](https://commons.wikimedia.org/wiki/Template:PD-pdsounds.org) | 否 | 是 | 是 | `assets/audio/thirdparty/sfx/door_open.wav` | 离开公寓（开门） | 裁剪 2.2 秒，淡出，峰值归一化，转为 44.1kHz 单声道 WAV |
| [Closing an old door](https://commons.wikimedia.org/wiki/File:Closing_an_old_door.ogg) | ezwa (pdsounds.org) | [Public Domain (PD-pdsounds.org)](https://commons.wikimedia.org/wiki/Template:PD-pdsounds.org) | 否 | 是 | 是 | `assets/audio/thirdparty/sfx/door_close.wav` | 回到公寓（关门） | 以关门声为基准裁剪 1.6 秒，淡出，转为 44.1kHz 单声道 WAV |
| [Heartbeat mitral valve 150 bpm](https://commons.wikimedia.org/wiki/File:Heartbeat_mitral_valve_150_bpm.ogg) | ezwa (pdsounds.org) | [Public Domain (PD-pdsounds.org)](https://commons.wikimedia.org/wiki/Template:PD-pdsounds.org) | 否 | 是 | 是 | `assets/audio/thirdparty/sfx/heartbeat.wav` | 关系进入暧昧/恋人时的心跳 | 截取 3.2 秒，淡入淡出，转为 44.1kHz 单声道 WAV |
| [Shaking coins in palm](https://commons.wikimedia.org/wiki/File:Shaking_coins_in_palm.ogg) | ezwa (pdsounds.org) | [Public Domain (PD-pdsounds.org)](https://commons.wikimedia.org/wiki/Template:PD-pdsounds.org) | 否 | 是 | 是 | `assets/audio/thirdparty/sfx/buy.wav` | 商店购买 | 以最响处为基准裁剪 1.4 秒，转为 44.1kHz 单声道 WAV |
| [Rain against the window](https://commons.wikimedia.org/wiki/File:Rain_against_the_window.ogg) | cori (pdsounds.org) | [Public Domain (PD-pdsounds.org)](https://commons.wikimedia.org/wiki/Template:PD-pdsounds.org) | 否 | 是 | 是 | `assets/audio/thirdparty/sfx/rain.wav` | 室外地点下雨时的环境音 | 截取 42 秒并交叉淡化为 40 秒无缝循环，转为 44.1kHz 单声道 WAV |
| [Gentle breeze and birds singing](https://commons.wikimedia.org/wiki/File:Gentle_breeze_and_birds_singing.ogg) | ezwa (pdsounds.org) | [Public Domain (PD-pdsounds.org)](https://commons.wikimedia.org/wiki/Template:PD-pdsounds.org) | 否 | 是 | 是 | `assets/audio/thirdparty/sfx/amb_park.wav` | 公园白天环境音 | 截取并交叉淡化为 30 秒无缝循环，转为 44.1kHz 单声道 WAV |
| [Restaurant ambience](https://commons.wikimedia.org/wiki/File:Restaurant_ambience.ogg) | stephan (pdsounds.org) | [Public Domain (PD-pdsounds.org)](https://commons.wikimedia.org/wiki/Template:PD-pdsounds.org) | 否 | 是 | 是 | `assets/audio/thirdparty/sfx/amb_cafe.wav` | 咖啡馆、餐厅环境音 | 截取并交叉淡化为 45 秒无缝循环，转为 44.1kHz 单声道 WAV |
| [Sunday in the city street noise2](https://commons.wikimedia.org/wiki/File:Sunday_in_the_city_street_noise2.ogg) | cori (pdsounds.org) | [Public Domain (PD-pdsounds.org)](https://commons.wikimedia.org/wiki/Template:PD-pdsounds.org) | 否 | 是 | 是 | `assets/audio/thirdparty/sfx/amb_street.wav` | 商业街环境音 | 截取响度平稳的 47 秒并交叉淡化为 45 秒无缝循环，转为 44.1kHz 单声道 WAV |
| [Suzumushi 06z3286（鈴虫）](https://commons.wikimedia.org/wiki/File:Suzumushi_06z3286.ogg) | ISAKA Yoji (Cory) | [CC BY 2.1 JP（双授权，另一选项 CC BY-SA 3.0 未采用）](https://creativecommons.org/licenses/by/2.1/jp/) | 是 | 是 | 是 | `assets/audio/thirdparty/sfx/amb_night.wav` | 夜晚公园环境音（鈴虫） | 交叉淡化为 13.5 秒无缝循环，转为 WAV |

原始下载地址见 `data/assets/audio_manifest.json` 的 `download_url`。处理流程可用 `python3 tools/audio_build_sfx.py <源文件目录>` 复现。

### 署名文本（CC BY 要求）

- 「Pale_Warmth」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Laid_Back3」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Petite_Walk」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「SnowChill」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Cafe_Seaside」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Hanadoki」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Radiant_Sunshine」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Sunlit_Café」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Catnap」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Kitten's Caprice」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Memories6」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Dark_Moon」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Echoed_Art」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Recollection」 by PeriTune (https://peritune.com/) / CC BY 4.0
- 「Hesitation」 by PeriTune (https://peritune.com/) / CC BY 4.0
- Suzumushi 06z3286 by ISAKA Yoji (Cory), Wikimedia Commons / CC BY 2.1 JP

### 字体

- Noto Serif SC（子集）、DM Mono（子集）：SIL Open Font License 1.1，授权文本见 `assets/fonts/`。

## 调研过但未采用的来源

- OpenGameArt.org：其 robots.txt 明确禁止 Claude 等自动化代理访问（`Disallow: /`），为遵守网站规则未使用。
- OtoLogic、Kenney.nl：脚本访问返回 403（Cloudflare 防护），未绕过。
- itch.io 音乐包（SWEET SERENE、Free Visual Novel Soundtracks）：下载需动态令牌且 robots.txt 禁止 `/game/download/`，未自动下载。SWEET SERENE 为 CC BY 4.0，可手动下载后加入清单。
- Freesound：下载需要登录。
- 甘茶の音楽工房、魔王魂、DOVA-SYNDROME、MusMus、Pixabay、効果音ラボ 等：允许游戏使用但禁止原文件再分发；本仓库可能公开，故第一阶段未采用。
