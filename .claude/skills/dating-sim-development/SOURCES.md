# 参考来源与许可

本 Skill 为原创文本。以下项目仅用于研究设计思路，未复制其文本或代码。研究日期：2026-12-14。

| 项目 | 许可证 | 研究内容 | 采纳的思路 |
|---|---|---|---|
| [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) | Apache-2.0 | visual-novel、dialogue-systems、game-ui-ux、save-systems、game-docs、audio-design、create-game-assets 及 Skill 格式规范 | 描述中写触发词与"不适用"范围；陷阱按症状→原因→对策；工作流以可运行检查结束；路线图与锁定点、结局门槛留余量；对话图校验；界面栈与焦点；存档版本迁移链、原子写入、样例存档；一页式 GDD、单一事实来源、决策记录；音频总线与语音压低；资源清单与视觉基准 |
| [thedivergentai/Game-Dev-Agentic-Skills](https://github.com/thedivergentai/Game-Dev-Agentic-Skills) `skills/godot-genre-romance` | LGPL-3.0 | SKILL.md、references、scripts | 多维关系（好感开启机会、信任决定成败）；礼物递减与重复约会惩罚；约会结果分级；可错过事件；角色可拒绝；信号驱动而非轮询；反模式清单。其示例代码存在无法解析的问题，未采用 |
| [NarraLeaf/Skills](https://github.com/NarraLeaf/Skills) | MIT | narraleaf-make-game 的工作流与参考文档 | 写作前清点场景/角色/资源/状态；资源命名与统一表情词表；每次存档与跨存档变量的区分；每个场景自行设置舞台；校验分级（引用、不可达、未使用）；自动跑完每条路线；文本与口吻规则（一行一框、删名测试） |
| [little-KaoKao/renpy-agent](https://github.com/little-KaoKao/renpy-agent) | 未声明许可（UNLICENSED，保留所有权利） | 规划→写作→分镜→代码→QA 管线、分镜 Skill、资源注册表 | 仅思路：分镜作为可审阅的中间层、演出用固定枚举、逻辑 id 资源清单与占位状态、跨文件一致性审查、修改时只动最小集合、不编造不存在的内容 |

未采纳：各引擎专属实现（Ren'Py ATL/lint、NarraLeaf 工具与脚本格式、Godot Resource 优先的数据方案、线程加载等通用 UI 技巧）、外部生成服务与成本控制细节。
