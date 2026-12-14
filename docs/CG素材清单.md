# CG 素材清单

剧情中共有 **15 张 CG**（林小雨 6 张、苏婉 5 张、夏晴 4 张），目前已完成 2 张，临时占位 1 张，缺 12 张。缺图时游戏会用「配色渐变 + 角色立绘」作为占位，剧情可以正常进行。

CG 在剧情播放到对应位置时全屏显示，看过后在「标题画面 → 画廊」中解锁，可随时回看。

## 规格

- **路径**：`assets/cg/<CG id>.png`（也支持 `.jpg` / `.webp`）；玩家也可放到 `user://custom_assets/cg/<CG id>.png` 替换，无需重新导出游戏。
- **尺寸**：1920×1080（16:9），不需要透明背景。可以出更大的图（如 2560×1440），游戏会自动缩放。
- **安全区**：CG 显示时，对话框会盖住画面**下方约 30%**。人物脸部、关键动作请放在画面上方 2/3 内；底部可以是地面、衣摆、背景等次要内容。
- **风格**：与现有立绘、初遇海报一致——日系恋爱游戏 CG，干净的线稿、柔和的赛璐璐 + 厚涂光影，色彩通透、偏浪漫；不要写实摄影风，不要 3D 渲染感。
- **画面里不要放文字**（标题、台词、Logo、水印都不要），文字由游戏显示。
- **主角**（玩家）：二十多岁的男性，参照 `assets/characters/player/normal.png`——深棕色蓬松短发（刘海遮住眼睛）、白色 T 恤 + 带白色条纹的深棕色连帽拉链外套、工装裤、白色运动鞋，脖子上挂着头戴式耳机，戴黑色智能手表。上班相关的场景可以换成白衬衫。**不画脸**——用背影、侧后方、肩膀、手、伞等局部入镜，方便玩家代入。
- **主色**：下表中的「主色」来自画廊数据（缺图时的占位渐变色），出图时可作为整体色调参考。

### 角色外观速查

| 角色 | 年龄 / 身份 | 发型与五官 | 常用服装与配饰 | 气质 |
|---|---|---|---|---|
| 林小雨 | 24 岁，星露咖啡馆店员，业余画绘本 | 棕色长卷发，侧边别一朵白色小花发夹；棕色眼睛，圆润脸型 | 奶白色衬衫 + 红棕色围裙；珍珠吊坠耳环；私服偏柔和的针织、长裙 | 温柔、内向、容易脸红 |
| 苏婉 | 29 岁，星辰科技项目总监 | 深紫黑色长直发；紫色眼睛，金色细框眼镜 | 深色西装套装 + 白衬衫、窄裙、黑丝、高跟鞋；菱形吊坠耳环、银色手表 | 冷艳干练，私下有柔软的一面 |
| 夏晴 | 26 岁，活力健身中心教练 | 深棕色长卷发，高马尾 + 白色发圈；小麦色肌肤，琥珀色眼睛 | 墨绿色运动背心、深灰紧身运动裤、白色跑鞋；金色圆环耳环、黑色运动手表 | 开朗直率、元气、有点逞强 |

## 总览

| id | 标题 | 角色 | 剧情 / 触发 | 主色 | 状态 |
|---|---|---|---|---|---|
| `xy_cg_umbrella` | 雨中的一把伞 | 林小雨 | xy_03 · 雨天傍晚去咖啡馆 | `#2d3a5c` `#8fb7d8` | 已完成 |
| `xy_cg_cat` | 名叫团子的小猫 | 林小雨 | xy_07 · 公园 | `#ffd9a0` `#7fbf7f` | 已完成 |
| `xy_cg_lantern` | 灯会之夜 | 林小雨 | xy_10 · 晚上去公园 | `#1b1540` `#ff9a5a` | 缺失 |
| `xy_cg_confess` | 樱花树下的告白 | 林小雨 | xy_11 · 告白 | `#ffd6e5` `#ff7aa2` | 缺失 |
| `xy_cg_lastpage` | 伞下的最后一页 | 林小雨 | xy_15 · 恋人阶段 | `#4a5a7a` `#cfe3f5` | 缺失 |
| `xy_cg_ending` | 雨后的绘本 | 林小雨 | xy_12 · 结局 | `#bfe3ff` `#fff3c4` | 缺失 |
| `sw_cg_bar` | 吧台边的侧脸 | 苏婉 | sw_04 · 晚上去云端餐厅 | `#1c1428` `#a0507a` | 缺失 |
| `sw_cg_taxi` | 雨夜的出租车 | 苏婉 | sw_06 · 雨天傍晚去公司 | `#0f1426` `#ffd27a` | 缺失 |
| `sw_cg_confess` | 天台的夜风 | 苏婉 | sw_07 · 告白 | `#141a3a` `#c27aff` | 缺失 |
| `sw_cg_kitchen` | 她的厨房 | 苏婉 | sw_09 · 恋人阶段周末 | `#f2e6d8` `#c27aff` | 缺失 |
| `sw_cg_closure` | 过去的影子 | 苏婉 | sw_11 · 恋人阶段晚上去餐厅 | `#1c1428` `#ffd27a` | 缺失 |
| `xq_cg_run` | 晨光中的奔跑 | 夏晴 | xq_02 · 早上去公园 | `#ffcf8a` `#8fd3ff` | 占位（跑道透视歪，待重新生成） |
| `xq_cg_rain` | 雨天的健身房 | 夏晴 | xq_06 · 雨天去健身房 | `#3a4660` `#ff8a6b` | 缺失 |
| `xq_cg_confess` | 终点线上的告白 | 夏晴 | xq_07 · 告白 | `#ff9a6b` `#ffd27a` | 缺失 |
| `xq_cg_finish` | 一起冲过终点 | 夏晴 | xq_11 · 恋人阶段 | `#ffb36b` `#8fd3ff` | 缺失 |

---

## 林小雨

### `xy_cg_umbrella` 雨中的一把伞

- **触发**：认识林小雨后，好感 ≥ 14，**雨天傍晚**去星露咖啡馆（事件 xy_03_umbrella）。
- **剧情**：打烊前下起大雨，小雨没带伞，站在门口望着雨幕叹气。主角提出一起撑伞送她去车站。
- **画面**：雨夜街道，两人共撑一把透明伞并肩走着（伞下的半身或七分身构图）。伞偏向小雨那边，主角外侧的肩膀被雨淋湿。小雨低着头、侧过脸偷看主角，脸颊微红，双手抱着一个小帆布包。
- **台词氛围**：「你的肩膀，湿了。再、再往我这边靠一点也没关系的。」——若即若离、害羞的距离感。
- **光影 / 色调**：蓝灰色雨夜，路灯与咖啡馆橱窗的暖黄光在湿漉漉的地面上反射；伞面上有雨滴与水痕。整体冷色，人物周围一圈暖光。
- **服装**：店员制服外套一件浅色开衫；花朵发夹。
- **主角**：只露出撑伞的手臂和被打湿的肩膀，或侧后方背影。
- **参考提示词**：anime romance visual novel CG, rainy night street, young woman with long wavy brown hair and white flower hairpin sharing a clear umbrella with a man (face not shown), she looks down shyly with blush, his outer shoulder wet, warm street lamp and cafe window reflections on wet pavement, blue-gray palette with warm highlights, soft cel shading, 16:9

### `xy_cg_cat` 名叫团子的小猫

- **触发**：经过书店事件（xy_05）后，好感 ≥ 38，去公园（事件 xy_07_cat）。
- **剧情**：流浪小橘猫「团子」前爪被碎玻璃划伤，两人送它去宠物医院包扎。出来时天已经黑了，团子没有挠人，反而去蹭主角的手。
- **画面**：公园长椅旁 / 宠物医院门口的路灯下，小雨蹲着，双手轻轻捧着前爪缠着白色绷带的小橘猫，抬头对主角笑。画面一侧是主角伸出的手，团子正用脑袋蹭他的手指。
- **台词氛围**：「它很少亲近别人的。……就像我一样。」——温暖、治愈、有点心动。
- **光影 / 色调**：傍晚转夜，暖橙色路灯 + 公园草木的柔绿，空气里有细小的光点。
- **服装**：私服——米色针织开衫 + 长裙。
- **主角**：只画伸过来的手（衬衫袖口）。
- **团子**：圆滚滚的小橘猫，前爪一圈白色绷带，表情委屈又乖巧。
- **参考提示词**：anime visual novel CG, evening park under warm street light, gentle young woman with long brown wavy hair and flower hairpin crouching, holding a small orange kitten with a bandaged front paw, kitten nuzzling a man's outstretched hand (only hand visible), she smiles warmly at him, warm orange and soft green palette, healing atmosphere, 16:9

### `xy_cg_lantern` 灯会之夜

- **触发**：暧昧阶段，收到灯会邀请（xy_10_invite）后**晚上**去公园（事件 xy_10_lantern）。
- **剧情**：中央公园湖边挂满暖黄灯笼，倒影像一条银河。人潮拥挤，她的手几次碰到主角的手背，主角牵起了她的手。
- **画面**：湖边灯笼长廊，两人牵手的瞬间——画面重点是**两人交握的手**与小雨回头的表情：她惊讶后又害羞地回握，脸红到耳根，目光偷偷看向主角。背景是层层灯笼与水面倒影。
- **台词氛围**：「小猫最后找到家了吗？……我现在，好像有点知道答案了。」
- **光影 / 色调**：深蓝紫夜空 + 大量暖橙灯笼光，人物轮廓被暖光勾边，背景散景光斑。
- **服装**：浴衣（淡粉或浅蓝底、小花纹样），头发半挽起，仍戴白色小花发夹。
- **主角**：只画牵着她的手和一点肩膀。
- **参考提示词**：anime romance CG, summer lantern festival by a lake at night, rows of warm orange paper lanterns reflected on water like a milky way, young woman in light pink floral yukata with half-up long brown wavy hair and white flower hairpin, looking back shyly with deep blush while holding hands with a man (only hand visible), focus on clasped hands, deep indigo and warm orange palette, bokeh lights, 16:9

### `xy_cg_confess` 樱花树下的告白

- **触发**：灯会 3 天后，暧昧阶段，好感 75、信任 60 等达标后与她搭话（事件 xy_11_confession，告白选择后）。
- **剧情**：河边的樱花树下，主角告白。小雨说「我喜欢你。从很久以前就是」，又说本来想自己先说的，被抢先了。樱花落在她的发梢，主角伸手替她拂去，她闭上了眼睛。
- **画面**：河边樱花树下，花瓣纷飞。小雨面向镜头（主角视角），微微仰头、**闭着眼睛**，眼角带泪光但嘴角在笑；主角的手从画面一侧伸入，正拂去她发梢上的花瓣。
- **台词氛围**：「我一直在等你说这句话。……不对，我本来想自己先说的。被你抢先了。」
- **光影 / 色调**：午后到傍晚的柔和逆光，粉白樱花、浅粉天空，整体高明度、梦幻柔焦。
- **服装**：私服——白色连衣裙或奶白针织 + 浅色长裙；花朵发夹。
- **主角**：只画伸过去的手。
- **参考提示词**：anime confession scene CG, riverside cherry blossom tree, petals falling, young woman with long wavy brown hair and white flower hairpin facing viewer, eyes closed, gentle teary smile, a man's hand (only hand) brushing a petal from her hair, soft backlight, pastel pink and white palette, dreamy soft focus, 16:9

### `xy_cg_lastpage` 伞下的最后一页

- **触发**：恋人阶段，母亲事件（xy_14）2 天后与她搭话（事件 xy_15_last_page）。
- **剧情**：傍晚的公园下起细雨。小雨支起画板，让主角撑着伞当模特。她画得很慢，时不时抬头看主角一眼；画完把画板转过来——画中雨夜路灯下，撑伞的人蹲身向一只湿漉漉的小猫伸出手，那个人终于有了脸。
- **画面**：小雨坐在折叠凳上抱着画板，铅笔停在纸上，**抬眼看向镜头**（主角的位置），温柔又专注；画板一角能看到铅笔草图（撑伞的人与小猫）。前景是主角撑着的伞的伞沿，雨丝细细落下。
- **台词氛围**：「家不是一个地方。是有一个人，愿意在雨里等你。」
- **光影 / 色调**：阴天傍晚的灰蓝色调，公园路灯刚亮起一点暖光；画面安静、细腻。
- **服装**：浅色雨衣式风衣或开衫；头发略被雨打湿。
- **参考提示词**：anime visual novel CG, light rain at dusk in a park, young woman with long wavy brown hair and white flower hairpin sitting with a sketchboard, pencil paused, looking up at the viewer with gentle focused eyes, pencil sketch on the board of a person with umbrella reaching to a wet kitten, foreground umbrella edge held by viewer, gray-blue palette with a hint of warm street light, quiet atmosphere, 16:9

### `xy_cg_ending` 雨后的绘本（结局）

- **触发**：林小雨路线结局（事件 xy_12_ending，早晨自动触发）。
- **剧情**：小雨拿到新人奖，绘本《雨天的小猫找到了家》明年春天出版。那天下午两人去公园，团子已经痊愈，懒洋洋地趴在她膝盖上晒太阳。她说绘本最后一页画的是伞下等小猫的人。
- **画面**：雨后放晴的公园草地 / 长椅，小雨坐着，膝上趴着晒太阳的团子（绷带已拆），怀里抱着一本绘本样书，转头对主角露出最灿烂的笑容。地面还有小水洼，倒映蓝天，远处可以有淡淡的彩虹。
- **台词氛围**：「以后的每一个雨天，也要一起度过哦。……约好了。」——圆满、明亮、幸福。
- **光影 / 色调**：雨后清透的天蓝 + 奶黄色阳光，高明度，水洼与叶子上有闪光。
- **服装**：私服——明亮的浅色连衣裙或针织；花朵发夹。
- **主角**：可以只露肩膀坐在她身边，或不入镜。
- **参考提示词**：anime ending CG, park after rain, clear sky blue and soft yellow sunlight, puddles reflecting the sky, faint rainbow, young woman with long wavy brown hair and white flower hairpin sitting on a bench, a relaxed orange cat sunbathing on her lap, holding a picture book, turning to the viewer with a radiant happy smile, bright and hopeful, 16:9

---

## 苏婉

### `sw_cg_bar` 吧台边的侧脸

- **触发**：朋友阶段以上，**晚上**去云端餐厅（事件 sw_04_bar）。
- **剧情**：周五晚上，苏婉换下西装，穿着简单的针织衫坐在吧台边，面前一杯红酒。她说今晚不谈工作，转着酒杯讲出三年前婚礼前一个月被背叛的往事。
- **画面**：高层餐厅吧台，苏婉的**侧脸特写 / 七分身**：一手托腮或转动红酒杯，眼神望向酒杯，神情比平时柔和、带一点寂寞。背景是落地窗外的城市夜景与吧台暖光。
- **台词氛围**：「……被你看到了。坐吧，今晚不谈工作。」
- **光影 / 色调**：深紫黑夜景 + 吧台的酒红色、暖金色灯光，侧光勾出她的轮廓和眼镜反光。
- **服装**：**不穿西装**——浅灰或燕麦色的针织衫，头发自然披散；仍戴金框眼镜与菱形耳环。
- **参考提示词**：anime visual novel CG, upscale bar counter at night, city night view through floor-to-ceiling windows, elegant woman with long dark purple hair and gold-rimmed glasses in a soft beige knit sweater, side profile, turning a glass of red wine, gentle lonely expression, warm amber bar lights and deep purple shadows, 16:9

### `sw_cg_taxi` 雨夜的出租车

- **触发**：完成提案事件（sw_05）后，**下雨或阴天的傍晚**去公司（事件 sw_06_taxi）。
- **剧情**：加班后下起雨，打车排到一百多位。两人好不容易坐进同一辆出租车后座，车窗外城市灯光被雨水晕开。车子摇晃中，她靠在主角肩上睡着了。
- **画面**：出租车后座，苏婉**靠在主角肩上熟睡**，眼镜微微歪斜，几缕头发落在脸侧，神情毫无防备。身上可披着主角的深色外套（对应选项「把外套披在她身上」，两种选项都能接受这一画面）。车窗满是雨滴，窗外是模糊的霓虹光斑。
- **台词氛围**：「……我平时不会在别人面前睡着的。」
- **光影 / 色调**：车内昏暗的深蓝，窗外金黄、橙色的城市灯光透过雨滴洒进来，在她脸上形成斑驳光点。
- **服装**：深色西装套装 + 白衬衫。
- **主角**：只画肩膀与一侧手臂（深色外套 / 白衬衫）。
- **参考提示词**：anime romance CG, back seat of a taxi on a rainy night, rain drops on the window, blurred golden city lights bokeh, elegant woman with long dark purple hair and gold glasses asleep leaning on a man's shoulder (face not shown), a dark jacket draped over her, glasses slightly askew, peaceful defenseless expression, dark blue interior with warm golden light spots, 16:9

### `sw_cg_confess` 天台的夜风（告白）

- **触发**：出租车事件 5 天后，暧昧阶段，好感 75、信任 62、亲密 45 等达标后与她搭话（事件 sw_07_confession，告白选择后）。
- **剧情**：夜晚的天台，主角告白。苏婉说「笨蛋。你知道我等这句话等了多久吗」，向前一步，**额头抵在主角胸口**，衬衫被泪水打湿了一小片。
- **画面**：公司天台，夜风吹起她的长发和西装下摆。苏婉低头把额头抵在主角胸前，双手轻轻抓着主角的衬衫，眼镜下能看到泪光但嘴角在笑。镜头可略俯视或从侧面取景，背景是城市夜景与天台护栏。
- **台词氛围**：「以后在公司，我还是苏总监。但是下班以后……我只是苏婉。」
- **光影 / 色调**：深蓝夜空 + 紫色城市霓虹，月光 / 城市光作为轮廓光，冷色中带一点紫粉的浪漫。
- **服装**：深色西装套装（下班后外套敞开），头发被风吹动。
- **主角**：只画胸口、衬衫与一只扶住她的手。
- **参考提示词**：anime confession CG, office building rooftop at night, wind blowing her long dark purple hair, elegant woman with gold glasses in a dark business suit resting her forehead against a man's chest (man's face not shown), hands gripping his shirt, teary eyes with a small smile, city skyline with purple neon, deep blue and violet palette, moonlight rim light, 16:9

### `sw_cg_kitchen` 她的厨房

- **触发**：恋人阶段，告白 2 天后的**周五到周日**与她搭话（事件 sw_09_kitchen）。
- **剧情**：苏婉第一次在家下厨，第一次做砸了。第二次两人挤在不大的厨房里：主角切菜，她掌勺，一边念叨菜谱上的克数一边认真称盐。她尝了一口，「这次成功了」，眼睛亮了一下——那是会议室里从没见过的表情。
- **画面**：温馨的小厨房，苏婉系着围裙、拿着汤勺试味道，**眼睛亮起来、露出孩子气的得意笑容**，转头看向主角。灶台上有锅和蒸汽，旁边是电子秤、写满批注的菜谱、切好的菜。
- **台词氛围**：「……这次成功了。」——反差萌、居家感。
- **光影 / 色调**：暖白色室内灯 + 奶油米色的厨房，蒸汽带来柔光，点缀一点她的代表色紫色（围裙或餐具）。
- **服装**：居家服——宽松的白色或浅紫针织 / T 恤 + 浅色围裙，头发随意扎成低马尾，仍戴眼镜。
- **参考提示词**：anime slice of life romance CG, cozy small home kitchen with warm white lights, elegant woman with long dark purple hair in a low ponytail and gold glasses, wearing a casual light lavender sweater and apron, tasting soup from a ladle, eyes lighting up with a proud childlike smile, looking at viewer, steam, kitchen scale and annotated recipe book, cream beige palette with lavender accents, 16:9

### `sw_cg_closure` 过去的影子

- **触发**：恋人阶段，流言事件（sw_10）2 天后**晚上**去云端餐厅（事件 sw_11_past）。
- **剧情**：苏婉的前未婚夫顾言出现。她紧紧扣住主角的手指，平静地告诉他「我现在不恨你了」，因为遇到了一个人；顾言离开后，她长长呼出一口气，**把头靠在了主角的肩上**，问「我刚才是不是很狼狈」。
- **画面**：餐厅靠窗的座位，夜景背景。苏婉侧身把头靠在主角肩上，眼睛半闭，神情是如释重负的疲惫和安心；两人**十指相扣**的手放在桌上，是画面的视觉焦点。远处门口可以有一个模糊离开的男性背影（顾言），不画清楚。
- **台词氛围**：「……嗯。都结束了。」
- **光影 / 色调**：深紫夜色 + 金色暖光（烛台 / 吊灯），带一点雨后般的释然感。
- **服装**：下班后的深色西装或正式一些的深色连衣裙；眼镜、菱形耳环。
- **主角**：只画肩膀与相扣的手。
- **参考提示词**：anime romance CG, restaurant window seat at night, city lights, elegant woman with long dark purple hair and gold glasses leaning her head on a man's shoulder (face not shown), eyes half closed with relieved tired expression, their fingers tightly interlocked on the table as focal point, a blurred figure of a man leaving in the far background, deep purple and warm gold candlelight palette, 16:9

---

## 夏晴

### `xq_cg_run` 晨光中的奔跑

- **触发**：认识夏晴后，好感 ≥ 8，**早上**去公园（事件 xq_02_run）。
- **剧情**：清晨公园晨跑，主角稳稳跟在她身侧跑了好几圈，夏晴惊讶地加快速度，喊「最后一百米冲刺」。朝阳从湖面升起，把她汗湿的侧脸照得闪闪发光。
- **画面**：湖边跑道，夏晴迈步冲刺的**动态侧身构图**，高马尾和发丝向后飞扬，回头对主角大笑；汗珠在阳光下闪光。背景是湖面与刚升起的朝阳，远处有树影。
- **台词氛围**：「早上跑步的感觉最棒了！就好像整个世界都是你的。」——活力、清爽、元气满满。
- **光影 / 色调**：橙金色朝阳逆光 + 清晨天蓝，强烈的轮廓光与镜头光晕，充满速度感。
- **服装**：墨绿色运动背心（或运动外套敞开）+ 紧身运动裤 + 白色跑鞋；运动手表、金色圆环耳环。
- **参考提示词**：anime visual novel CG, early morning lakeside running track, sunrise over the lake, energetic tanned woman with high ponytail and white scrunchie sprinting, hair flying, looking back with a big laugh, sweat glistening in sunlight, dark green sports top and leggings, golden backlight and lens flare, warm orange and sky blue palette, dynamic motion, 16:9

### `xq_cg_rain` 雨天的健身房

- **触发**：受伤事件（xq_05）后，**下雨或阴天**去健身房（事件 xq_06_rain）。
- **剧情**：大雨天，健身房里只剩两人。夏晴坐在拳击台边缘晃着腿，说出想开康复工作室的秘密。被主角鼓励后，她跳下拳击台，**用额头轻轻撞了一下主角的肩膀**，「让我靠一会儿……别看我的脸」。
- **画面**：空荡的健身房，窗外大雨。夏晴额头抵在主角肩上，脸埋着只露出通红的耳朵和侧脸一角，双手攥着自己的毛巾。背景是拳击台、器械与雨水流淌的落地窗。
- **台词氛围**：「你这家伙，为什么总是能说出让人心跳加速的话啊。」——平时大大咧咧的她难得害羞。
- **光影 / 色调**：窗外灰蓝的雨天冷光 + 室内少量暖橙灯光（对应主色 `#3a4660` / `#ff8a6b`），安静、亲密。
- **服装**：运动背心外套一件宽松的运动外套，脖子上挂着毛巾，马尾略松。
- **主角**：只画被靠着的肩膀与上臂。
- **参考提示词**：anime romance CG, empty gym on a rainy day, heavy rain on large windows, boxing ring in background, tanned athletic woman with high ponytail resting her forehead on a man's shoulder (man's face not shown), hiding her face, ears bright red, towel around her neck, loose sports jacket over a green top, cool blue-gray light with a touch of warm orange, quiet intimate mood, 16:9

### `xq_cg_confess` 终点线上的告白

- **触发**：雨天健身房事件 5 天后，暧昧阶段，好感 75、信任 60、亲密 45 等达标后与她搭话（事件 xq_07_confession，告白选择后）。
- **剧情**：公园跑道上两人跑了一圈又一圈，夏晴在终点线前停下，转身大声说「我喜欢你！……这次换我先说」，说以后跑步、吃火锅、开工作室的时候都想主角在旁边。
- **画面**：傍晚的跑道终点线前，夏晴转身面向主角（镜头），双手握拳放在胸前或向主角伸出一只手，**满脸通红却笑得很灿烂**，眼睛亮晶晶。地面上能看到白色终点线。
- **台词氛围**：「我这个人，不会拐弯抹角，所以就直说了。我喜欢你！」——直球、热烈。
- **光影 / 色调**：夕阳的橙红与金黄（对应主色 `#ff9a6b` / `#ffd27a`），逆光让她的轮廓发光，长长的影子落在跑道上。
- **服装**：运动背心 + 运动裤，或一件敞开的薄运动外套；高马尾。
- **参考提示词**：anime confession CG, park running track at sunset, white finish line on the ground, tanned athletic woman with high ponytail turning to face the viewer, fists clenched at her chest, deep blush and a bright bold smile, sparkling eyes, orange and gold sunset backlight, long shadows, energetic and heartfelt, 16:9

### `xq_cg_finish` 一起冲过终点

- **触发**：恋人阶段，计划事件（xq_10）2 天后去健身房或公园（事件 xq_11_relapse）。
- **剧情**：旧伤复发后，夏晴决定和主角一起走完马拉松。两人走在最后，三个多小时后走到终点，计时牌早已停了，志愿者们还在等。最后十米，她握紧主角的手跑了起来——很慢，但确确实实是在跑。两人一起冲过了终点线。
- **画面**：城市马拉松终点拱门下，夏晴牵着主角的手冲线，膝盖戴着护膝、胸前别着号码布，**又哭又笑**；两侧的志愿者在鼓掌、撒彩带。计时牌显示早已停止的时间（不需要写具体数字）。
- **台词氛围**：「工作室的名字就叫『晴空』。下雨天之后，总会放晴的。」——苦尽甘来、感动。
- **光影 / 色调**：午后明亮的阳光与晴空（主色 `#ffb36b` / `#8fd3ff`），彩带与阳光碎片，画面开阔。
- **服装**：马拉松装束——运动背心 + 号码布、运动短裤或紧身裤、护膝、跑鞋；马尾。
- **主角**：只画被她牵着的手和一点背影。
- **参考提示词**：anime emotional CG, city marathon finish line arch, tanned athletic woman with high ponytail, race bib and knee brace, running through the finish line hand in hand with a man (back view only), crying and laughing at the same time, volunteers clapping, confetti, bright afternoon sun and clear blue sky, warm orange and sky blue palette, uplifting, 16:9

---

## 放入后的检查

1. 把图片按 id 命名放进 `assets/cg/`，用 Godot 打开项目一次（或运行 `--import`）完成导入。
2. 从「标题画面 → 画廊」查看已解锁的 CG；未解锁的可以通过对应存档进入剧情触发。
3. 把上方总览表的「状态」改为「已完成」。
