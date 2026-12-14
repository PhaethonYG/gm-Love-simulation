# 都市物语 · City Story

一款以现代都市为舞台的 2D 恋爱养成模拟游戏。玩家是一名独自在城市打拼的年轻上班族，在自由安排的日程中工作、提升自我、结识三位性格迥异的女主角，并通过剧情一步步发展关系。

- 引擎：Godot 4.x（开发与测试版本 4.8 stable），GDScript，Compatibility 渲染器
- 分辨率：1920×1080 基准，窗口可任意缩放（等比适配）
- 平台：macOS / Windows（Linux 理论可用）
- 语言：简体中文
- 存储：全部本地（`user://`），无服务器、无数据库
- 所有恋爱角色均为成年人

---

## 快速开始

1. 安装 Godot 4.3 及以上版本（macOS：`brew install --cask godot`；Windows：官网下载）。
2. 用 Godot 打开本目录下的 `project.godot`，按 F5 运行；或命令行：

```bash
godot --path .
```

3. （可选）重新生成占位音频：`python3 tools/gen_placeholder_audio.py`（第三方音频缺失时的回退）

> 仓库中没有任何美术图片。缺失的背景、立绘、CG 会由程序实时绘制占位图，游戏可以完整游玩。正式素材放入约定目录后自动替换，见 [docs/AI素材导入.md](docs/AI素材导入.md)。

---

## 游戏内容（MVP）

| 内容 | 数量 |
|---|---|
| 可攻略角色 | 3（林小雨、夏晴、苏婉），每人一条完整路线 + 真结局 |
| 地点 | 8（公寓、公司、商业街、咖啡馆、健身房、公园、餐厅、电影院），共 31 项活动 |
| 剧情事件 | 55（角色剧情 41 + 女主交集 6 + 日常随机事件 8） |
| 物品 | 21（礼物、消耗品、书籍、服装、票券） |
| CG / 结局影像 | 15 张 CG、3 段结局视频位 |

### 角色

- **林小雨**（24 岁）· 星露咖啡馆店员。温柔内向，喜欢画画和猫，梦想是出版自己的绘本。
- **夏晴**（26 岁）· 活力健身中心教练。开朗直率，曾是田径运动员，想开一家运动康复工作室。
- **苏婉**（29 岁）· 公司新任项目总监。成熟独立、外冷内热，有一段不愿提起的过去。

### 核心循环

```
早晨起床 → 安排日程（工作 / 学习 / 锻炼 / 社交 / 消费）→ 触发剧情 → 回家睡觉 → 新的一天
```

- **时间**：每天分为 早晨 / 上午 / 下午 / 傍晚 / 晚上 / 深夜 六个时段。活动、移动、对话都会消耗时间。超过凌晨 3 点会体力不支被强制入睡，睡得越晚，体力恢复越少。
- **属性**：金钱、体力、心情、魅力、智力、体质。心情低于 30 时学习与锻炼效率减半；体质提高体力上限；智力提高工资。
- **关系**：好感 / 信任 / 亲密三项数值 + 五个阶段（陌生人 → 相识 → 朋友 → 暧昧 → 恋人）。每个阶段的数值都有上限，**只刷好感无法升级**，必须经历特定剧情才能进入下一阶段。
- **角色日程**：每个角色按星期、时段、天气出现在不同地点；剧情也可临时改变她们当天的行程。
- **手机**：联系人、聊天（每天可主动聊一次）、对方主动发消息、约会邀请（按对方喜好与日程判定是否答应）、日历、待办事项。爽约会大幅降低好感。
- **经济**：工资、加班、发薪日奖金；礼物店、服装店、影城、健身房商店；背包与物品使用。
- **鉴赏**：角色图鉴、CG 回顾、剧情回放、结局影像、语音试听、收集进度。鉴赏数据跨存档保存。
- **存档**：12 个手动存档位 + 每日早晨自动存档，显示时间戳、日期、地点、金钱、游戏时长；带版本号与迁移。

### 操作

| 操作 | 按键 / 鼠标 |
|---|---|
| 地图 / 手机 / 人物 / 背包 / 存档 / 系统 | M / P / C / I / S / Esc |
| 对话推进 | 左键、空格、回车 |
| 快进（按住）/ 切换快进 / 自动 | Ctrl / 「快进」按钮 / A 键或「自动」按钮 |
| 对话历史 | 滚轮上 / L 键 /「历史」按钮 |
| 隐藏对话框 | 右键 /「隐藏」按钮 |

### 攻略提示（剧透少量）

- 林小雨：多去咖啡馆，聊绘画、书和动物；送雏菊、绘本。注意她的心情，告白需要她心情不错。
- 夏晴：先把体质练到 14 以上，她才会收你当训练搭档。
- 苏婉：需要一定的智力（14 / 24 以上）。周五晚上留意餐厅。

---

## 项目结构

```
project.godot
scenes/            场景（UI 大部分在代码中构建，场景文件只是入口）
  main_menu/       主菜单
  world/           游戏主界面
  dialogue/        对话框
  phone/           手机
scripts/
  core/            自动加载：事件总线、数据库、设置、素材、音频、游戏状态、条件、效果、场景切换
  systems/         时间、对话、手机、活动、存档、鉴赏
  characters/      角色管理（关系、日程、心情、聊天、送礼、约会）
  events/          剧情事件管理
  ui/              主题、通用控件、背景/立绘/CG 绘制、各界面
data/              全部游戏内容（JSON）
  config/          全局配置：开局、阶段上限、天气、话题、商店、结局……
  characters/      角色资料
  schedules/       角色日程
  locations/       地点与活动
  items/           物品
  events/          事件触发规则
  dialogues/       对话脚本
  gallery/         CG / 视频登记
  assets/          素材映射表
assets/            美术与音频素材（可为空，缺失时自动占位）
tests/             自动化测试
tools/             辅助脚本
docs/              文档
```

### 自动加载（Autoload）

| 名称 | 职责 |
|---|---|
| Bus | 全局信号（提示、HUD 刷新） |
| DataDB | 读取 `res://data` 与 `user://mods/data` 中的 JSON |
| Settings | 音量、文字速度、全屏等设置（`user://settings.cfg`） |
| Assets | 素材查找与占位 |
| AudioManager | BGM / 音效 / 语音 |
| TimeManager | 日期、时段、天气、随机数 |
| GameState | 玩家属性、金钱、背包、标记、当前位置 |
| Cond / Fx | 通用条件判断 / 通用效果执行（JSON 驱动的核心） |
| Characters | 角色关系、日程、心情 |
| Gallery | 鉴赏数据（`user://persistent.json`） |
| DialogueManager | 对话脚本解释器 |
| Events | 剧情事件触发 |
| PhoneManager | 手机：聊天、邀约、日历、待办 |
| Activities | 地点活动、移动、睡眠 |
| SaveManager | 存档 / 读档 / 版本迁移 |
| Router | 场景切换与淡入淡出 |

---

## 测试

```bash
# 1. 所有脚本与场景能否编译加载
godot --headless --path . res://tests/compile_check.tscn

# 2. 逻辑测试（约 990 项断言）
godot --headless --path . res://tests/test_runner.tscn

# 3. 冒烟测试：实际加载主菜单与游戏场景，打开各界面、移动、睡觉
godot --headless --path . res://tests/smoke_test.tscn

# 4. 截图（需要图形界面）
godot --path . res://tests/screenshot.tscn -- /tmp/shots
```

`test_runner` 覆盖：数据完整性（事件/对话/标签/地点/物品引用）、时间推进与跨月跨年、条件与效果、阶段上限、事件触发与冷却、天气影响日程、对话分支与回放、活动与营业时间、手机聊天与约会/爽约、送礼与话题、存档往返与版本迁移。另外有一个「路线机器人」模拟玩家从第一天玩到结局，三条路线都必须能通关（当前约 22–31 天）。

测试使用独立的鉴赏数据文件和 `test` 存档位，不会影响玩家数据。

---

## 扩展内容

新增角色、地点、物品、剧情**不需要改代码**，只需添加 JSON，详见 [docs/内容扩展指南.md](docs/内容扩展指南.md)。

替换美术与音频素材，详见 [docs/AI素材导入.md](docs/AI素材导入.md)。

## 导出发布

在 Godot 中「项目 → 导出」添加 macOS / Windows 预设。注意在「资源 → 筛选导出非资源文件」中填入 `*.json, CREDITS.md`，以确保 `data/` 下的内容与授权清单被打包（CC BY 素材要求随作品提供署名）。玩家自定义的素材与 MOD 放在 `user://` 目录，无需重新导出。

## 版权

程序代码与剧情文本为本项目原创。占位图形由代码实时绘制。**第三方素材的作者、授权与署名见 [CREDITS.md](CREDITS.md)**，游戏内「设置 → 素材授权」也会显示署名。

### 音频

- **BGM**：PeriTune 的 15 首曲目（CC BY 4.0，需署名），位于 `assets/audio/thirdparty/bgm/`，按场景、角色主题、剧情情绪分配。
- **音效 / 环境音**：PDsounds.org（公有领域）与 Wikimedia Commons（CC BY 2.1 JP）的录音，经 `tools/audio_build_sfx.py` 裁剪并做成无缝循环，位于 `assets/audio/thirdparty/sfx/`；界面提示音为原创合成（`assets/audio/sfx_original/`）。
- **清单**：`data/assets/audio_manifest.json` 记录每个文件的来源、授权、用途、别名与音量补偿 `gain_db`（`python3 tools/audio_loudness.py` 重新计算）。
- **回退**：清单中的文件缺失时，自动回退到 `tools/gen_placeholder_audio.py` 合成的占位音频（`assets/audio/bgm/`、`assets/audio/sfx/`）。
- **播放规则**：BGM 交叉淡入淡出、循环；同一曲目（包括别名，如公园与街道共用日常曲）不会从头重播；地点数据的 `bgm` / `bgm_morning` / `bgm_night`、`ambience` / `ambience_night`、`outdoor`（下雨时换成雨声）控制场景音乐与环境音；角色数据 `theme_bgm` 为其剧情事件的默认音乐，对话里的 `{"bgm": ...}` 指令优先。

标题页按 Figma 设计稿「都市物语 · 标题页面」实现：插画 `assets/backgrounds/title.png`、线饰与图标 `assets/ui/title/`（SVG 源文件在 `src/`，用 `godot --headless --path . -s tools/rasterize_ui_svgs.gd` 重新生成 PNG）。

字体（SIL Open Font License 1.1，可商用，授权文本见 `assets/fonts/`）：
- `title_serif.ttf`：Noto Serif SC Black 子集，仅含「都市物语」四字
- `ui_mono.ttf`：DM Mono Regular 子集，仅含 ASCII
# gm-Love-simulation
