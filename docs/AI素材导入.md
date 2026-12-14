# 素材导入（含 AI 生成素材）

游戏**不依赖任何图片**也能运行：缺失的背景、立绘、CG、物品图标由程序实时绘制占位图；缺失的音频静默跳过；缺失的视频显示占位卡片。每个素材都可以单独替换，放进约定位置即自动生效。

## 查找顺序

对每个素材，程序依次查找，找到即停止：

1. **映射表**：`data/assets/asset_map.json` 与 `user://custom_assets/asset_map.json`，可把 id 指向任意路径
2. **外部导入目录**：`user://custom_assets/<分类>/...`，**无需重新导出游戏**，适合玩家和美术直接放置 AI 生成的图
3. **工程目录**：`res://assets/<分类>/...`，随游戏一起打包

支持格式：图片 `png` `jpg` `webp`；音频 `ogg` `wav` `mp3`；视频 `ogv`（Theora）。

## 目录与命名规范

```
assets/  （或 user://custom_assets/）
├─ backgrounds/<地点id>.png             1920×1080，例如 cafe.png、park.png
│                                       剧情背景：title、night_street、riverside、taxi
├─ characters/<角色id>/<服装>/<表情>.png  透明背景 PNG，建议高 1600–2000 像素，人物脚底贴近画布底部
│     例：characters/xiaoyu/default/smile.png
│         characters/xiaoyu/casual/shy.png
├─ cg/<CG id>.png                       1920×1080，例如 xy_cg_confess.png
├─ items/<物品id>.png                   256×256 透明背景
├─ videos/<视频id>.ogv                  例如 xy_ending_movie.ogv
├─ fonts/main.ttf（main_bold.ttf）       可选：自定义中文字体（需可商用授权，如思源黑体）
└─ audio/
   ├─ bgm/<id>.ogg                     title daily cafe romance work street park gym restaurant cinema
   ├─ sfx/<id>.ogg                     click notify phone buy
   └─ voice/<角色id>/<语音id>.ogg       例如 voice/xiaoyu/xy_v01.ogg
```

**id 一览**

- 角色：`xiaoyu` 林小雨、`xiaqing` 夏晴、`suwan` 苏婉
- 服装：`default`（工作装）、`casual`（便服）
- 表情：`normal` `smile` `shy` `sad` `surprised` `angry`
- 地点：`apartment` `company` `street` `cafe` `gym` `park` `restaurant` `cinema`
- CG：见 `data/gallery/gallery.json`
- 语音：见各角色 JSON 的 `voices` 字段

**立绘回退规则**：`<服装>/<表情>` → `default/<表情>` → `<表情>`（直接放在角色目录下）→ `<服装>/normal` → `default/normal` → `normal`。所以最少只需要给每个角色放一张 `characters/<id>/normal.png`，其余表情会用它代替。

**背景时间/天气**：程序会根据时段（傍晚偏橙、夜晚偏蓝）给背景叠加色调，户外地点自动叠加雨雪效果。因此一个地点只需要一张白天的背景图。

## AI 生成建议

为保持「现代日系半写实」统一画风：

- 统一一套风格提示词，例如：`modern japanese anime style, semi-realistic, soft lighting, clean lineart, pastel color palette, high detail`
- 角色立绘：固定种子 / 角色参考图（如 IP-Adapter、LoRA）保证同一角色不同表情一致；正面或 3/4 侧身、全身或膝上、纯色背景后再抠图为透明 PNG
- 背景：`no people`，1920×1080，与角色同一色调
- 所有角色设定均为成年人，请在提示词中明确年龄与成熟体态
- **版权**：只使用你有权商用的模型和素材，不要使用付费素材站、未授权的图片或模仿特定在世画师的风格

## 映射表示例

当文件名不符合规范，或想多个 id 共用一个文件时：

```json
{
  "backgrounds": {"cafe": "user://custom_assets/my_bg/cafe_v3_final.png"},
  "characters": {"xiaoyu/default/smile": "res://assets/xiaoyu_smile_new.png"},
  "cg": {"xy_cg_confess": "/Users/me/Pictures/confess.png"},
  "bgm": {"park": "res://assets/audio/bgm/daily.wav"},
  "voice": {"xiaoyu/xy_v01": "user://custom_assets/vo/001.ogg"},
  "videos": {"xy_ending_movie": "user://custom_assets/videos/ending1.ogv"}
}
```

## 视频转换

Godot 只支持 Ogg Theora：

```bash
ffmpeg -i ending.mp4 -c:v libtheora -q:v 7 -c:a libvorbis -q:a 5 xy_ending_movie.ogv
```

## 检查

在游戏「系统设置」中可以打开外部素材目录、重新加载素材。也可以运行截图工具查看效果：

```bash
godot --path . res://tests/screenshot.tscn -- /tmp/shots
```
