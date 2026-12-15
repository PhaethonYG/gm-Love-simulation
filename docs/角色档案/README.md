# 角色档案（Character Bible）

每位主要角色一份档案，补充心理、行为、叙事与视觉设定，并把现有素材关联到角色。写剧情、审剧情、出新 CG 前先读相关角色的档案。

| 角色 | 档案 | 数据 |
|---|---|---|
| 林小雨 | [xiaoyu.md](xiaoyu.md) | `data/characters/xiaoyu.json`、`data/events/events_xiaoyu.json`、`data/dialogues/dialogues_xiaoyu.json` |
| 夏晴 | [xiaqing.md](xiaqing.md) | `data/characters/xiaqing.json`、`data/events/events_xiaqing.json`、`data/dialogues/dialogues_xiaqing.json` |
| 苏婉 | [suwan.md](suwan.md) | `data/characters/suwan.json`、`data/events/events_suwan.json`、`data/dialogues/dialogues_suwan.json` |

三人的交集事件在 `data/events/events_cross.json` 和 `data/dialogues/dialogues_cross.json`。

## 使用规则

- **以什么为准**：项目数据（角色 JSON、事件、对话）> `docs/剧情脚本导出.md` > 本档案。档案不重复记录数据里已有的字段（日程、喜好、话题、礼物、消息台词等），需要时直接查数据。
- **档案里的两种内容**：
  - 正典：直接来自现有剧情与数据，标注了出处事件。
  - 叙事解读：根据既有剧情归纳的心理、动机和行为规律，用来指导新剧情，不改变既定设定。与正典冲突时以正典为准，并修正档案。
- **视觉设定**：以 `assets/characters/<id>/` 的现有立绘为基准，CG 与初遇海报为辅。已有素材里的绘画错误和色彩漂移不算角色特征，见各档案的「已知问题」。
- **修改设定**：发现档案与剧情或素材冲突时，先记入「已知问题」，由用户决定改哪一边。

## 共用视觉规范

- **CG 规格与画风**：见 `docs/CG素材清单.md`「规格」一节（1920×1080、16:9、不透明、下方约 30% 被对话框遮挡、画面不放文字、主角不画脸）。本档案不重复。
- **立绘规格**（现有素材实测）：1024×1536 PNG，带透明通道，全身站姿、正面或 3/4 侧身，人物外围有一圈柔和的半透明外发光（小雨、夏晴、主角）。新差分沿用同尺寸、同构图、同站位，才能共用 `portrait_half` 裁切框。
- **画风**（现有素材实测）：日系恋爱游戏插画；干净细线稿；赛璐璐底色叠加柔和厚涂光影；眼睛大、高光多层；暖色轮廓光；色彩偏暖、偏粉。苏婉的立绘明显更成熟、半写实，皮肤与布料渲染更重。
- **主角**：外观见 `docs/CG素材清单.md`；立绘 `assets/characters/player/normal.png`：深棕色蓬松短发、刘海完全遮住眼睛、白 T 恤、深棕近黑的连帽拉链外套（袖子有白色斜条纹）、深棕工装裤、白色运动鞋、颈挂黑色头戴耳机、左腕黑色智能手表、背黑色双肩包。CG 中只用背影、侧后方、肩膀或手入镜。

## 素材总览

状态说明：**已有** = 文件存在；**占位** = 文件存在但已知要重做；**未制作** = 剧情中引用但没有文件（游戏用程序绘制的占位图）。

| 类别 | 已有 | 未制作 |
|---|---|---|
| 角色立绘 | 3 位女主各 `normal.png`（工作装）+ `casual/normal.png`（便服）；主角 `player/normal.png`；苏婉便服原图 `assets/characters/_src/suwan_casual_original.png` | 无 |
| 表情差分 | 无（所有立绘只有 `normal`） | 剧情使用 `smile` `shy` `sad` `surprised` `angry`（小雨无 `angry`），目前全部回退到 `normal` |
| 初遇海报 | `assets/intro_cards/xiaoyu.png`、`xiaqing.png`、`suwan.png`（1672×941，含文字排版，作为演出成品使用） | 无 |
| 剧情 CG | `xy_cg_umbrella`、`xy_cg_cat`、`xq_cg_run`（占位） | 其余 14 张，见各档案 |
| 结局动画 | 无 | `xy_ending_movie`、`xq_ending_movie`、`sw_ending_movie`（`assets/videos/` 为空） |
| 场景背景 | `assets/backgrounds/` 下 8 个地点日景 + 7 个夜景 + `title.png`（均 1536×864） | 剧情背景 `taxi`、`xy_room`、`sw_home`（`data/config/game.json` 中只有占位配色；`riverside` 已不被剧情使用）；苏婉告白的「公司天台」借用 `night_street` |

生成参数：仓库中没有任何已有素材的 Seed、基础模型、LoRA、ComfyUI 工作流或原始提示词记录。`docs/CG素材清单.md` 中的「参考提示词」是为待制作 CG 写的，不是已有图的生成参数。不要补写或猜测。

## 跨角色的已知问题

| # | 问题 | 位置 | 建议 |
|---|---|---|---|
| G-1 | 已有 CG 与初遇海报都是约 1670×941，低于规格 1920×1080；背景是 1536×864，低于 `docs/AI素材导入.md` 写的 1920×1080 | `assets/cg/`、`assets/intro_cards/`、`assets/backgrounds/` | 游戏会缩放，能用；以后重出或新出按规格 |
| G-2 | 所有立绘没有表情差分，剧情里的表情变化全部显示为 `normal` | `assets/characters/` | 优先补每人 `smile` `shy` `sad`，从现有 `normal` 派生 |
| G-3 | 3 个剧情背景和公司天台没有图 | 见上表 | 列入美术需求 |
| G-4 | `docs/AI素材导入.md` 的风格提示词写「现代日系半写实」，`docs/CG素材清单.md` 写「日系恋爱游戏 CG、赛璐璐 + 厚涂」，两处措辞不一致 | 两份文档 | 以现有成品为准统一说法，需用户确认 |
| G-5 | 角色 JSON 的 `placeholder` 配色与实际立绘不符（如小雨 `hair_style: bob`，实际是长卷发；夏晴发色偏红） | `data/characters/*.json` | 只影响缺图时的占位绘制，低优先级 |

## 共通结局

- **无人在意**（`gen_end_nobody`，`nobody_cares`）：第 60 天早上没有任何女主角是恋人时触发。主角独白，按是否认识三位女主角各有一句不同的描写。结局后返回标题画面（效果 `game_over`）。
