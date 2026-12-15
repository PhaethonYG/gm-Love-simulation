# 参考来源与许可

本 Skill 为原创文本，示例均为原创。下列项目仅用于研究编剧方法，未复制其文本、示例或代码，也未安装任何内容。核查日期：2026-12-15（均可公开访问，未归档）。

| 项目 | 许可证 | 研究内容 | 采纳的思路 |
|---|---|---|---|
| [miles990/claude-domain-skills](https://github.com/miles990/claude-domain-skills) `creative/galgame-master` | MIT | SKILL.md、extended/templates.md、extended/examples.md | 人物分层（表面 / 私下 / 随关系变化）；同一情境下不同人物的不同反应作为区分练习；共同线要有"选择感"、个人线要有"专属感"；CG 说明包含构图、焦点、视角、光线与关键元素；亲密场面"暗示优于直白、留白" |
| [fcsouza/agent-skills](https://github.com/fcsouza/agent-skills) `skills/story-structure-game` | MIT | SKILL.md、branching / story-beat 模板、sources（Schell《The Art of Game Design》第 15 章；Levine GDC 2014 "Narrative Legos"） | 结构是骨架不是公式；分支成本（10 层 × 3 选项 = 88,573 节点）与裁剪：只有必须被感受的选择才开分支，其余用标记改写后续文本；收束后要带着之前选择的效果；结局宜少而完整；选择要很快并在之后再次显示效果；紧张与安静的节拍交替 |
| [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) `skills/genres/visual-novel` | Apache-2.0 | visual-novel SKILL.md 与 script-and-flow（`dating-sim-development` 已研究过其开发侧内容） | 每 5–15 分钟阅读给一次有意义的选择或反应；每个重要选择至少有一处后续台词可见地回应；分支与收束而非完整分树 |
| [NVlabs/Skill2Env](https://github.com/NVlabs/Skill2Env) `SkillHub/skills/game-narrative-director` | Apache-2.0 | SKILL.md | 潜台词作为主要工具（表面与深层分离）；尊重读者智力，不解释可观察的事；回响分即时 / 延迟 / 终局三种时间尺度；人物要有独立于玩家的议程；人物语气文档包含词汇、句法、比喻来源、情绪表达方式与"绝不会说的话"；叙事负债：少而深的分支胜过多而薄 |
| [Donchitos/Claude-Code-Game-Studios](https://github.com/Donchitos/Claude-Code-Game-Studios) | MIT | narrative-director / writer agent、team-narrative skill、人物卡模板、narrative 规则 | 叙事总监与写手分工；先读正典、不发明与正典冲突的设定、冲突时提出而非悄悄改；重大创作决定给 2–4 个方案并推荐、由用户决定；人物卡含"回避或说谎的话题"、动机与弧光表、内在冲突 |

未采纳：
- galgame-master 的萌属性类型库与"类型公式"（傲娇、病娇等组合），与本 Skill"从矛盾出发、不从标签出发"的原则冲突；其好感等级与固定路线章节模板也未采用。
- NVlabs 的人物扮演设定、成功指标数值、LLM NPC / 工具推荐等与本项目无关的内容。
- Donchitos 的多代理编排、配置、审批流程与目录约定。
- fcsouza 的 Mermaid 分支图格式（开发侧已有路线与可达性工具）。
