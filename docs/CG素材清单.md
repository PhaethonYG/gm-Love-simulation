# CG 素材清单

剧情中共有 **17 张 CG**（林小雨 6 张、苏婉 6 张、夏晴 5 张），目前已完成 2 张，临时占位 1 张，缺 14 张。缺图时游戏会用「配色渐变 + 角色立绘」作为占位，剧情可以正常进行。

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
| 林小雨 | 24 岁，星露咖啡馆店员，在收据背面和黑板上画画 | 棕色长卷发，侧边别一朵白色小花发夹；棕色眼睛，圆润脸型 | 奶白色衬衫 + 红棕色围裙；珍珠吊坠耳环；私服偏柔和的针织、长裙 | 温柔、爱照顾人、容易脸红 |
| 苏婉 | 29 岁，星辰科技项目总监 | 深紫黑色长直发；紫色眼睛，金色细框眼镜 | 深色西装套装 + 白衬衫、窄裙、黑丝、高跟鞋；菱形吊坠耳环、银色手表 | 人前冷艳干练，私下是宅女游戏玩家（黑框眼镜、宽大 T 恤） |
| 夏晴 | 26 岁，活力健身中心教练 | 深棕色长卷发，高马尾 + 白色发圈；小麦色肌肤，琥珀色眼睛 | 墨绿色运动背心、深灰紧身运动裤、白色跑鞋；金色圆环耳环、黑色运动手表 | 辣妹、直率、叛逆 |

## 总览

| id | 标题 | 角色 | 剧情 / 触发 | 主色 | 状态 |
|---|---|---|---|---|---|
| `xy_cg_bento` | 便当盒上的猫 | 林小雨 | xy_05_bento | `#fff3dc` `#d9a066` | 缺失 |
| `xy_cg_umbrella` | 雨中的一把伞 | 林小雨 | xy_07_closing | `#2d3a5c` `#8fb7d8` | 已完成 |
| `xy_cg_night` | 煮沸的热可可 | 林小雨 | xy_09_night | `#2a1f1a` `#ffcf8a` | 缺失 |
| `xy_cg_cat` | 名叫团子的小猫 | 林小雨 | xy_10_dayoff | `#ffd9a0` `#7fbf7f` | 已完成（色彩漂移，见档案 X-1） |
| `xy_cg_confess` | 只给你的一杯 | 林小雨 | xy_12_confession | `#3a2a22` `#ffb38a` | 缺失 |
| `xy_cg_ending` | 店长的热可可 | 林小雨 | xy_15_ending | `#fff3dc` `#c98a5a` | 缺失 |
| `sw_cg_split` | 白天与深夜 | 苏婉 | sw_06_double | `#1c1a24` `#c27aff` | 缺失 |
| `sw_cg_offline` | 认错人了 | 苏婉 | sw_09_offline | `#2a2340` `#ffb3d1` | 缺失 |
| `sw_cg_gameroom` | 门里的房间 | 苏婉 | sw_11_home | `#1e1d26` `#c27aff` | 缺失 |
| `sw_cg_taxi` | 雨夜的出租车 | 苏婉 | sw_12_taxi | `#0f1426` `#ffd27a` | 缺失 |
| `sw_cg_confess` | 门外与门里 | 苏婉 | sw_13_confession | `#141a3a` `#c27aff` | 缺失 |
| `sw_cg_coop` | 双人模式 | 苏婉 | sw_16_ending | `#1e1d26` `#ffd27a` | 缺失 |
| `xq_cg_run` | 晨光中的奔跑 | 夏晴 | xq_03_run | `#ffcf8a` `#8fd3ff` | 占位（跑道透视歪，待重新生成） |
| `xq_cg_shopping` | 改造计划 | 夏晴 | xq_06_makeover | `#ffd27a` `#ff8ab3` | 缺失 |
| `xq_cg_fight` | 连你也要管我 | 夏晴 | xq_10_fight | `#3a3a46` `#ff8a6b` | 缺失 |
| `xq_cg_confess` | 替我保管 | 夏晴 | xq_13_confession | `#ff9a6b` `#ffd27a` | 缺失 |
| `xq_cg_ending` | 首饰自由 | 夏晴 | xq_16_ending | `#ff9a4a` `#ffe08a` | 缺失 |

---

## 林小雨

### `xy_cg_bento` 便当盒上的猫

- **触发**：交换联系方式 1 天后，工作日上午或下午去公司（事件 xy_05_bento）。
- **剧情**：小雨说「多做了一份员工餐」，围裙都没摘就把布包塞给主角跑了。回到工位打开，便当盒盖上用马克笔画着一只捧着饭碗的猫。
- **画面**：主角视角俯拍工位桌面：键盘、显示器一角、文件，中央是解开的格子布包和便当盒。盒盖上画着一只捧饭碗的猫；盒里是整齐的鸡蛋卷、照烧鸡、蔬菜，旁边贴着一张便利贴。**小雨不在画面里**，或只在画面远处（玻璃门外）留一个系着围裙、跑开的背影。
- **台词氛围**：「蔬菜也要吃完。」——被人惦记的温暖。
- **光影 / 色调**：午间办公室的白光 + 便当的暖色（主色 `#fff3dc` / `#d9a066`）。
- **主角**：只画打开盒盖的双手（白衬衫袖口）。
- **注意**：便利贴上的字不画出可读文字。
- **参考提示词**：anime visual novel CG, top-down view of an office desk at lunchtime, keyboard and monitor edge, a checkered cloth wrapping opened with a homemade bento box, cute cat drawing in marker on the lid, neat tamagoyaki and teriyaki chicken and vegetables, a sticky note, a man's hands in white shirt sleeves opening the lid, warm cozy colors against cool office light, 16:9

### `xy_cg_umbrella` 雨中的一把伞

- **触发**：朋友阶段，送便当之后，好感 ≥ 38，傍晚去咖啡馆听到关店消息；**当天下雨**时显示（事件 xy_07_closing，share 分支）。
- **剧情**：打烊前下起大雨，小雨没带伞，站在门口望着雨幕叹气。主角提出一起撑伞送她去车站。
- **画面**：雨夜街道，两人共撑一把透明伞并肩走着（伞下的半身或七分身构图）。伞偏向小雨那边，主角外侧的肩膀被雨淋湿。小雨低着头、侧过脸偷看主角，脸颊微红，双手抱着一个小帆布包。
- **台词氛围**：「你的肩膀，湿了。再、再往我这边靠一点也没关系的。」——若即若离、害羞的距离感。
- **光影 / 色调**：蓝灰色雨夜，路灯与咖啡馆橱窗的暖黄光在湿漉漉的地面上反射；伞面上有雨滴与水痕。整体冷色，人物周围一圈暖光。
- **服装**：店员制服外套一件浅色开衫；花朵发夹。
- **主角**：只露出撑伞的手臂和被打湿的肩膀，或侧后方背影。
- **参考提示词**：anime romance visual novel CG, rainy night street, young woman with long wavy brown hair and white flower hairpin sharing a clear umbrella with a man (face not shown), she looks down shyly with blush, his outer shoulder wet, warm street lamp and cafe window reflections on wet pavement, blue-gray palette with warm highlights, soft cel shading, 16:9

### `xy_cg_night` 煮沸的热可可

- **触发**：朋友阶段，决定接手咖啡馆之后，傍晚去咖啡馆（事件 xy_09_night）。
- **剧情**：小雨同时打两份工，趴在吧台的账本上睡着了。主角照着墙上便利贴做了一杯热可可（牛奶还是煮沸了），把外套披在她身上。她醒来，看着肩上的外套和那杯结了奶皮的热可可，愣住了。
- **画面**：打烊后的咖啡馆，只亮着吧台上一盏灯。小雨刚从账本上抬起头，脸颊上压出一点红印，肩上披着主角的深色外套；她面前是一杯冒热气、表面结了奶皮的热可可。表情是**惊讶、不知所措，眼眶开始泛红**。吧台上摊着账本、计算器、一张背面画着黑眼圈猫的收据。
- **台词氛围**：「不、不行。这是我的工作才对。」——第一次被照顾时的慌张。
- **光影 / 色调**：黑暗店内 + 一盏暖黄吊灯的小范围光（主色 `#2a1f1a` / `#ffcf8a`），安静、深夜感。
- **服装**：工作装（奶白衬衫 + 红棕围裙），披着主角的深棕连帽外套。
- **主角**：画面边缘只露出放下杯子的手。
- **参考提示词**：anime visual novel CG, dim cafe after closing, single warm pendant light over the counter, gentle young woman with long wavy brown hair and white flower hairpin waking up at the counter over an open ledger, man's dark hoodie draped over her shoulders, a mug of hot cocoa with a milk skin in front of her, surprised teary expression, receipt doodle of a sleepy cat, deep brown shadows and warm amber light, 16:9

### `xy_cg_cat` 名叫团子的小猫

- **触发**：暧昧阶段，晴天/阴天早上收到「休息日」消息，当天下午去中央公园（事件 xy_10_dayoff）。剧情已改：团子是她每天下班给换药的流浪猫，这一天是她第一次休息，选择之后她说出「我想画画」。
- **剧情**：小雨第一次休息，在湖边长椅上发呆。前爪缠着白绷带的橘猫团子跳上她的膝盖——她每天下班都来给它换药。团子很少亲近别人，却去蹭主角的手。
- **画面**：公园长椅旁 / 宠物医院门口的路灯下，小雨蹲着，双手轻轻捧着前爪缠着白色绷带的小橘猫，抬头对主角笑。画面一侧是主角伸出的手，团子正用脑袋蹭他的手指。
- **台词氛围**：「你看，它在蹭你的手呢。它很少亲近别人的。」——温暖、治愈、有点心动。
- **光影 / 色调**：傍晚转夜，暖橙色路灯 + 公园草木的柔绿，空气里有细小的光点。
- **服装**：私服——米色针织开衫 + 长裙。
- **主角**：只画伸过来的手（衬衫袖口）。
- **团子**：圆滚滚的小橘猫，前爪一圈白色绷带，表情委屈又乖巧。
- **参考提示词**：anime visual novel CG, evening park under warm street light, gentle young woman with long brown wavy hair and flower hairpin crouching, holding a small orange kitten with a bandaged front paw, kitten nuzzling a man's outstretched hand (only hand visible), she smiles warmly at him, warm orange and soft green palette, healing atmosphere, 16:9

### `xy_cg_confess` 只给你的一杯

- **触发**：暧昧阶段，收据小册子事件 2 天后，好感 75、信任 60、亲密 45 且心情足够时与她搭话（事件 xy_12_confession，accept 分支）。
- **剧情**：打烊后，椅子倒扣在桌上，只留吧台前一张。小雨给主角做了一杯热可可，站在吧台另一边说「给我做过热可可的，只有你一个」，然后先告白。
- **画面**：吧台两侧。小雨站在吧台内，双手扶着台面微微前倾，**脸红、眼神认真、带着一点紧张的笑**；吧台上一杯热可可推到主角这侧。背景是倒扣在桌上的椅子、门口的小黑板背面、窗外夜色。
- **台词氛围**：「{player}，我喜欢你。……所以，这次我想先说。」
- **光影 / 色调**：吧台暖灯 + 店内暗处（主色 `#3a2a22` / `#ffb38a`）。
- **服装**：工作装（围裙）。
- **主角**：只画搭在吧台上的手和杯子。
- **参考提示词**：anime confession CG, cozy cafe after hours, chairs upside down on tables, gentle young woman with long wavy brown hair and white flower hairpin in apron behind the counter leaning forward slightly, blushing earnest smile, a cup of hot cocoa pushed toward the viewer, man's hand on the counter, warm amber counter light and dark surroundings, 16:9

### `xy_cg_ending` 店长的热可可（结局）

- **触发**：恋人阶段，陈姐最后一天之后 2 天的早晨（事件 xy_15_ending）。
- **剧情**：新星露开业，墙上挂满了收据背面的画。打烊后，主角系上她的围裙走进吧台：「坐吧，店长。今天轮到我。」这一次，她没有推辞。
- **画面**：从吧台内侧（主角身后）看向吧台外：小雨坐在吧台前，**双手托着下巴，笑着看主角做热可可**。主角只露出系着红棕围裙的背影和手。背景墙上挂满装框的小画（猫、鸽子、窗边老人、长椅上的橘猫）。
- **台词氛围**：「以后的每一天，也要这样。我照顾你，你照顾我。」——温暖、平静的幸福。
- **光影 / 色调**：傍晚的暖光（主色 `#fff3dc` / `#c98a5a`），木质与奶油色。
- **服装**：小雨穿便服（米白开衫），头上仍别着白色小花发夹。
- **注意**：墙上的画和门口黑板都不画可读文字。
- **参考提示词**：anime ending CG, warm cafe interior at dusk, walls covered with small framed drawings of cats and pigeons, gentle young woman with long wavy brown hair and white flower hairpin in a cream cardigan sitting at the counter with her chin in her hands, smiling happily, viewed from behind the counter past a man's back wearing a reddish-brown apron making hot cocoa, cream and warm brown palette, 16:9


## 苏婉

### `sw_cg_split` 白天与深夜

- **触发**：朋友阶段，晚上在公寓打游戏（事件 sw_06_double）。
- **剧情**：苏婉白天把主角的周报打回三次；当晚主角在游戏里向「深夜猫」抱怨上司。屏幕那头，正是苏婉本人。
- **画面**：左右分屏。左：白天的会议室，苏婉穿西装、戴金框眼镜，冷着脸用红笔批改文件。右：深夜她家，同一个人换了黑框眼镜、宽大 T 恤，盘腿抱着手柄盯着屏幕，屏幕光映在脸上，表情专注又有点心虚。中间用一道斜线分开。
- **台词氛围**：「……骂得很凶？」——玩家知道、主角不知道的反差。
- **光影 / 色调**：左冷白办公室光，右深紫夜色 + 屏幕蓝紫光（主色 `#1c1a24` / `#c27aff`）。
- **服装**：左西装套装；右居家服（与 casual 立绘一致）。
- **参考提示词**：anime visual novel CG, diagonal split screen, left side bright office with an elegant woman with long dark purple hair and gold-rimmed glasses in a dark suit coldly marking a report with a red pen, right side dark room at night with the same woman in black-framed glasses and an oversized T-shirt sitting cross-legged holding a game controller lit by a monitor, cool white and deep purple palette, 16:9

### `sw_cg_offline` 认错人了

- **触发**：朋友阶段，周末收到线下活动邀约，当天下午去樱花大道商业街（事件 sw_09_offline）。
- **剧情**：游戏线下活动。一个戴口罩、黑框眼镜、宽大 T 恤、头上一对歪掉的猫耳的女人在为限定黑猫挂件和店员讨价还价。她转过头，和主角对视三秒：「……认错人了。」
- **画面**：活动摊位前，人群中。苏婉回头看向镜头，口罩拉到下巴，**黑框眼镜后的眼睛睁大、整个人僵住**，头上猫耳歪着，手里攥着一只黑猫挂件。背景是游戏海报（不画文字）、彩旗、其他玩家。
- **台词氛围**：「……认错人了。」——社死与喜剧感。
- **光影 / 色调**：室内活动场的彩色灯光（主色 `#2a2340` / `#ffb3d1`）。
- **服装**：居家/宅女装（宽大 T 恤、黑框眼镜、口罩、猫耳发箍）。
- **参考提示词**：anime comedic CG, crowded game fan event booth, woman with long dark purple hair in black-framed glasses, oversized T-shirt and crooked cat-ear headband, face mask pulled down to her chin, freezing wide-eyed as she turns toward the viewer, clutching a black cat keychain, colorful banners and posters without text, purple and pink palette, 16:9

### `sw_cg_gameroom` 门里的房间

- **触发**：暧昧阶段，天台谈话 2 天后的周五到周日与她搭话（事件 sw_11_home）。
- **剧情**：第一次去她家。客厅里是整面墙的游戏和手办，显示器旁放着那只抽了四十次的猫。两人打到凌晨一点，外卖凉在茶几上。
- **画面**：她家客厅，夜。苏婉盘腿坐在沙发上，黑框眼镜滑到鼻尖，抱着手柄，**赢了一局后小幅度地握拳、嘴角藏不住笑**。背景：游戏柜、手办、显示器旁的猫手办、茶几上的外卖盒。
- **台词氛围**：「今天不谈工作。只打游戏。……以前这句话，我没有人可以说。」
- **光影 / 色调**：屏幕光 + 一盏落地灯（主色 `#1e1d26` / `#c27aff`）。
- **服装**：居家服 + 黑框眼镜。
- **主角**：只画旁边握着另一个手柄的手。
- **参考提示词**：anime visual novel CG, cozy living room at night full of game shelves and figures, woman with long dark purple hair in black-framed glasses slipping down her nose and an oversized T-shirt sitting cross-legged on a sofa with a game controller, small victorious fist and suppressed smile, takeout boxes on the coffee table, a man's hand with a second controller, screen glow and floor lamp, dark and purple palette, 16:9

### `sw_cg_taxi` 雨夜的出租车

- **触发**：暧昧阶段，雨天或阴天傍晚去公司（事件 sw_12_taxi）。剧情补充：她睡着时手机从指间滑下来，屏幕亮着「体力已回满」。
- **剧情**：加班后下起雨，打车排到一百多位。两人好不容易坐进同一辆出租车后座，车窗外城市灯光被雨水晕开。车子摇晃中，她靠在主角肩上睡着了。
- **画面**：出租车后座，苏婉**靠在主角肩上熟睡**，眼镜微微歪斜，几缕头发落在脸侧，神情毫无防备。身上可披着主角的深色外套（对应选项「把外套披在她身上」，两种选项都能接受这一画面）。车窗满是雨滴，窗外是模糊的霓虹光斑。
- **台词氛围**：「……我平时不会在别人面前睡着的。」
- **光影 / 色调**：车内昏暗的深蓝，窗外金黄、橙色的城市灯光透过雨滴洒进来，在她脸上形成斑驳光点。
- **服装**：深色西装套装 + 白衬衫。
- **主角**：只画肩膀与一侧手臂（深色外套 / 白衬衫）。
- **参考提示词**：anime romance CG, back seat of a taxi on a rainy night, rain drops on the window, blurred golden city lights bokeh, elegant woman with long dark purple hair and gold glasses asleep leaning on a man's shoulder (face not shown), a dark jacket draped over her, glasses slightly askew, peaceful defenseless expression, dark blue interior with warm golden light spots, 16:9

### `sw_cg_confess` 门外与门里（告白）

- **触发**：暧昧阶段，好感 75、信任 62、智力 45 且心情足够时与她搭话（事件 sw_13_confession，accept 分支）。
- **剧情**：夜晚的天台，主角告白。苏婉说「笨蛋。你知道我等这句话等了多久吗」，向前一步，**额头抵在主角胸口**，衬衫被泪水打湿了一小片。
- **画面**：公司天台，夜风吹起她的长发和西装下摆。苏婉低头把额头抵在主角胸前，双手轻轻抓着主角的衬衫，眼镜下能看到泪光但嘴角在笑。镜头可略俯视或从侧面取景，背景是城市夜景与天台护栏。
- **台词氛围**：「以后在公司，我还是苏总监。但是下班以后……我只是苏婉。」
- **光影 / 色调**：深蓝夜空 + 紫色城市霓虹，月光 / 城市光作为轮廓光，冷色中带一点紫粉的浪漫。
- **服装**：深色西装套装（下班后外套敞开），头发被风吹动。
- **主角**：只画胸口、衬衫与一只扶住她的手。
- **参考提示词**：anime confession CG, office building rooftop at night, wind blowing her long dark purple hair, elegant woman with gold glasses in a dark business suit resting her forehead against a man's chest (man's face not shown), hands gripping his shirt, teary eyes with a small smile, city skyline with purple neon, deep blue and violet palette, moonlight rim light, 16:9

### `sw_cg_coop` 双人模式（结局）

- **触发**：恋人阶段，好感 88、亲密 62，周五早上（事件 sw_16_ending）。
- **剧情**：项目庆功之后的深夜，她家客厅，两个手柄。屏幕上两个角色并排站着：一个法师，一个总被骂的坦克。「这关你拖后腿了。」「再来一局？」「……当然。」
- **画面**：从两人身后看向电视：苏婉和主角并肩坐在沙发上，她把头轻轻靠在主角肩上，手里仍握着手柄。屏幕上两个游戏角色并排站立（法师与坦克）。
- **台词氛围**：平静、默契的幸福。
- **光影 / 色调**：屏幕暖光 + 深色客厅（主色 `#1e1d26` / `#ffd27a`）。
- **服装**：苏婉居家服；主角便服。
- **主角**：背影。
- **参考提示词**：anime ending CG, view from behind a couple sitting side by side on a sofa in a dark cozy living room, woman with long dark purple hair leaning her head on the man's shoulder, both holding game controllers, TV screen showing a mage and a tank character standing together, warm screen glow, dark room with gold highlights, 16:9


## 夏晴

### `xq_cg_run` 晨光中的奔跑

- **触发**：体验课之后，好感 ≥ 12，早上去中央公园（事件 xq_03_run）。剧情已改：她带着「讨厌运动的人」跑团慢跑，体能不足时主角放慢到王阿姨的速度跑完全程。
- **剧情**：清晨公园晨跑，主角稳稳跟在她身侧跑了好几圈，夏晴惊讶地加快速度，喊「最后一百米冲刺」。朝阳从湖面升起，把她汗湿的侧脸照得闪闪发光。
- **画面**：湖边跑道，夏晴迈步冲刺的**动态侧身构图**，高马尾和发丝向后飞扬，回头对主角大笑；汗珠在阳光下闪光。背景是湖面与刚升起的朝阳，远处有树影。
- **台词氛围**：「早上跑步的感觉最棒了！就好像整个世界都是你的。」——活力、清爽、元气满满。
- **光影 / 色调**：橙金色朝阳逆光 + 清晨天蓝，强烈的轮廓光与镜头光晕，充满速度感。
- **服装**：墨绿色运动背心（或运动外套敞开）+ 紧身运动裤 + 白色跑鞋；运动手表、金色圆环耳环。
- **参考提示词**：anime visual novel CG, early morning lakeside running track, sunrise over the lake, energetic tanned woman with high ponytail and white scrunchie sprinting, hair flying, looking back with a big laugh, sweat glistening in sunlight, dark green sports top and leggings, golden backlight and lens flare, warm orange and sky blue palette, dynamic motion, 16:9

### `xq_cg_shopping` 改造计划

- **触发**：成为朋友后的周日早上收到邀约，当天下午去樱花大道商业街（事件 xq_06_makeover）。
- **剧情**：夏晴把主角拖进七家店，嫌他总挑黑白灰。试衣间外，她一手举一件衣服，逼他选。
- **画面**：服装店试衣间外。夏晴一手各举一件衬衫/外套，**挑眉、得意地笑**，身体前倾逼近镜头；身后是衣架、镜子、购物袋。主角只露出被塞了一堆衣服的手臂。
- **台词氛围**：「你别老挑黑白灰啊，你又不是去参加葬礼！」——热闹、被拽着走的快乐。
- **光影 / 色调**：商场明亮的暖色灯光（主色 `#ffd27a` / `#ff8ab3`）。
- **服装**：辣妹便服（白衬衫 + 蝴蝶结、格纹短裙、腰系针织衫）；金色大圆环耳环。
- **参考提示词**：anime visual novel CG, bright clothing boutique, fitting room curtain and mirrors, tanned woman with high ponytail and big gold hoop earrings in a gyaru school-style outfit holding up two shirts toward the viewer, raised eyebrow and confident grin, shopping bags, man's arm full of clothes, warm yellow and pink palette, lively mood, 16:9

### `xq_cg_fight` 连你也要管我

- **触发**：朋友阶段，「规矩的用法」1 天后、交换联系方式 10 天后去健身房（事件 xq_10_fight）。
- **剧情**：她和新店长吵完，把工牌拍在前台，说要明天就开工作室。主角劝她先别冲动，她回头吼：「连你也要管我？！」
- **画面**：健身房玻璃门外的台阶，傍晚。夏晴**背对镜头**往前走，教练外套甩在一边肩上，头微微侧回，眼角发红、咬着嘴唇，表情是愤怒里夹着委屈。远处是健身房亮着灯的玻璃门。
- **台词氛围**：「连你也要管我？！」
- **光影 / 色调**：傍晚的灰蓝 + 门内透出的暖橙灯光（主色 `#3a3a46` / `#ff8a6b`），压抑。
- **服装**：运动装，外套甩在肩上；圆环耳环。
- **主角**：不入镜，或只在前景有一只伸出又停住的手。
- **参考提示词**：anime dramatic CG, steps outside a gym at dusk, tanned athletic woman with high ponytail and gold hoop earrings walking away from the viewer, jacket slung over one shoulder, half turning back with angry teary eyes and bitten lip, lit glass doors behind, gray-blue dusk with warm orange light, tense mood, 16:9

### `xq_cg_confess` 替我保管

- **触发**：暧昧阶段，谈判 3 天后，好感 75、信任 60、亲密 45 且心情足够时与她搭话（事件 xq_13_confession，accept 分支）。
- **剧情**：湖边跑道跑了一圈又一圈，她在终点停下，报出续卡率全馆第一，然后摘下一只耳环放进主角手心：「上课的时候不能戴。所以……帮我保管。」接着大声告白。
- **画面**：傍晚跑道终点线前。近景：主角摊开的手心里放着一只金色大圆环耳环；夏晴的手还按在上面。背景（略虚化）是她**满脸通红、却笑得很灿烂**的脸，一侧耳朵空着，另一侧还戴着耳环。地面能看到白色终点线。
- **台词氛围**：「我喜欢你！以后都由你保管！……不许反悔！」——直球、热烈。
- **光影 / 色调**：夕阳的橙红与金黄（主色 `#ff9a6b` / `#ffd27a`），逆光。
- **服装**：运动装；高马尾。
- **主角**：只画摊开的手。
- **参考提示词**：anime confession CG, park running track at sunset, close-up of a man's open palm holding one big gold hoop earring, a tanned woman's hand pressing it into his palm, in soft focus behind her blushing bright smile, one ear bare and the other wearing a matching hoop, high ponytail, white finish line on the ground, orange and gold backlight, 16:9

### `xq_cg_ending` 首饰自由（结局）

- **触发**：恋人阶段，写完工作室计划 2 天后的早晨（事件 xq_16_ending）。
- **剧情**：「晴空」开业，墙刷成明亮的橙色。她宣布唯一的规矩「上课时间，不戴首饰！下课时间——首饰自由！」，然后从口袋里摸出一只小小的金色圆环，夹在主角的领带上。
- **画面**：工作室门口，橙色墙面。夏晴站在主角面前，**低头专注地把一只小圆环夹在主角领带上**，嘴角带笑、脸微红；她自己戴着两只大圆环耳环。背景里王阿姨等学员举手欢呼（可虚化）。
- **台词氛围**：「这是我的规矩。我自己定的。……以后的规矩，我们一起定。」
- **光影 / 色调**：明亮的上午阳光 + 橙色墙（主色 `#ff9a4a` / `#ffe08a`），热闹、开阔。
- **服装**：若玩家在 xq_06 为她挑过浅蓝连衣裙，剧情写她穿着它；无立绘，出图前需用户确定是否画连衣裙（见 `docs/角色档案/xiaqing.md` Q-10）。
- **主角**：只画领带、衬衫胸口和下巴以下。
- **注意**：招牌「晴空」不画文字。
- **参考提示词**：anime ending CG, small fitness studio entrance with bright orange walls, sunny morning, tanned woman with high ponytail and big gold hoop earrings clipping a small gold hoop onto a man's necktie, shy happy smile, man shown from chin down in white shirt and tie, cheering students in soft focus behind, orange and warm yellow palette, 16:9

---

## 放入后的检查

1. 把图片按 id 命名放进 `assets/cg/`，用 Godot 打开项目一次（或运行 `--import`）完成导入。
2. 从「标题画面 → 画廊」查看已解锁的 CG；未解锁的可以通过对应存档进入剧情触发。
3. 把上方总览表的「状态」改为「已完成」。
