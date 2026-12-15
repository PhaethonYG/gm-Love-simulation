"""把一位角色的路线（events + dialogues）渲染成 docs/剧情脚本导出.md 的「路线流程」+「剧情全文」两节。

用法：python3 tools/export_route.py <角色id|cross> [--write]
不加 --write 时打印到标准输出；加 --write 时替换导出文档里该角色的这两节（到「### 日常互动台词」为止）。
角色id 写 cross 时，渲染 events_cross.json，替换「## 4b. 女主角之间的交集」一节。
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOC = ROOT / "docs" / "剧情脚本导出.md"


def load(p):
    return json.loads((ROOT / p).read_text(encoding="utf-8"))


chars = {}
for f in (ROOT / "data" / "characters").glob("*.json"):
    c = json.loads(f.read_text(encoding="utf-8"))
    chars[c["id"]] = c
LOC = {l["id"]: l["name"] for l in load("data/locations/locations.json")["locations"]}
PLAYER = "周远"
STAGE = {"stranger": "陌生人", "acquaintance": "相识", "friend": "朋友", "ambiguous": "暧昧", "lover": "恋人"}
SLOT = {"morning": "早晨", "forenoon": "上午", "afternoon": "下午", "dusk": "傍晚", "evening": "晚上", "late_night": "深夜"}
WEATHER = {"sunny": "晴", "cloudy": "阴", "rain": "雨", "snow": "雪"}
WD = "一二三四五六日"
STAT = {"stamina": "体力", "mood": "心情", "charm": "魅力", "intellect": "智力", "fitness": "体能"}
EXPR = {"smile": "微笑", "shy": "害羞", "sad": "难过", "surprised": "惊讶", "angry": "生气"}
TRIG = {"enter": "进入地点时", "talk": "与她搭话时", "morning": "每天早晨", "action": "进行活动后", "date": "约会时"}
ACT = {"games": "打游戏放松"}


def cname(cid):
    return chars.get(cid, {}).get("name", cid)


def rel_text(cid, r):
    parts = []
    if "stage" in r:
        parts.append("关系＝" + STAGE[r["stage"]])
    if "stage_min" in r:
        parts.append("关系≥" + STAGE[r["stage_min"]])
    if "stage_max" in r:
        parts.append("关系≤" + STAGE[r["stage_max"]])
    for k, n in (("affection", "好感"), ("trust", "信任"), ("intimacy", "亲密")):
        if k in r:
            parts.append(f"{n}≥{r[k]}")
    if "mood_min" in r:
        parts.append(f"她的心情≥{r['mood_min']}")
    return f"{cname(cid)}：" + "、".join(parts)


def cond_text(c):
    out = []
    for e, d in c.get("days_since_event", {}).items():
        out.append(f"{e} 完成后≥{d}天")
    if "weekday" in c:
        out.append("星期" + "/".join(WD[w - 1] for w in c["weekday"]))
    if "location" in c:
        locs = c["location"] if isinstance(c["location"], list) else [c["location"]]
        out.append("地点：" + "/".join(LOC.get(l, l) for l in locs))
    if "slots" in c:
        out.append("时段：" + "/".join(SLOT[s] for s in c["slots"]))
    if "weather" in c:
        out.append("天气：" + "/".join(WEATHER[w] for w in c["weather"]))
    if "present" in c:
        out.append("在场：" + "、".join(cname(x) for x in c["present"]))
    if "met" in c:
        out.append("已认识：" + "、".join(cname(x) for x in c["met"]))
    if "stats" in c:
        out.append("；".join(f"主角{STAT[k]}≥{v}" for k, v in c["stats"].items()))
    if "stats_max" in c:
        out.append("；".join(f"主角{STAT[k]}≤{v}" for k, v in c["stats_max"].items()))
    if "money_min" in c:
        out.append(f"金钱≥{c['money_min']}")
    if c.get("events_done"):
        out.append("已完成：" + "、".join(c["events_done"]))
    if c.get("events_not_done"):
        out.append("未完成：" + "、".join(c["events_not_done"]))
    if "flags" in c:
        out.append("标记：" + "、".join(f"{k}={v}" for k, v in c["flags"].items()))
    if "flags_not" in c:
        out.append("标记不是：" + "、".join(f"{k}={v}" for k, v in c["flags_not"].items()))
    for cid, r in c.get("rel", {}).items():
        out.append(rel_text(cid, r))
    return "；".join(out) if out else "无"


def fx_text(effects):
    rels, others = {}, []
    for e in effects:
        t = e.get("type")
        if t == "rel":
            p = rels.setdefault(e["char"], [])
            for k, n in (("affection", "好感"), ("trust", "信任"), ("intimacy", "亲密")):
                if e.get(k):
                    p.append(f"{n}{e[k]:+d}")
        elif t == "mood":
            others.append(f"{cname(e['char'])}心情{e['delta']:+d}")
        elif t == "stat":
            others.append(f"{STAT[e['stat']]}{e['delta']:+d}")
        elif t == "money":
            others.append(f"金钱{e['delta']:+d}")
        elif t == "stage":
            others.append(f"与{cname(e['char'])}关系→【{STAGE[e['stage']]}】")
        elif t == "contact":
            others.append(f"获得{cname(e['char'])}的联系方式")
        elif t == "flag":
            others.append(f"标记 {e['key']}={e['value']}")
        elif t == "game_over":
            others.append("返回标题画面")
        elif t == "flag_add":
            others.append(f"标记 {e['key']}{int(e.get('delta', 1)):+d}")
        elif t == "ending":
            others.append(f"★达成结局：{load('data/config/game.json')['endings'].get(e['id'], e['id'])}")
        elif t == "toast":
            others.append("提示：" + e["text"])
        elif t == "todo":
            others.append("新待办：" + e["text"])
        elif t == "todo_done":
            others.append("完成待办 " + e["key"])
        elif t == "override":
            others.append(f"{cname(e['char'])}{'/'.join(SLOT[s] for s in e.get('slots', []))}改为在{LOC.get(e['location'], e['location'])}：{e.get('activity', '')}")
        elif t == "message":
            others.append(f"{cname(e['char'])}发来消息：「{e['text']}」")
        else:
            others.append(json.dumps(e, ensure_ascii=False))
    parts = [f"{cname(c)} " + " ".join(p) for c, p in rels.items() if p] + others
    return "；".join(parts)


def speaker(cmd):
    if cmd.get("who") == "player":
        return PLAYER
    if "who" in cmd:
        return cname(cmd["who"])
    return cmd.get("name")


def render_dialogue(cmds):
    out = []
    for c in cmds:
        if "label" in c:
            out.append(f"\n**〔{c['label']}〕**  ")
        elif "bg" in c:
            out.append(f"*【场景：{LOC.get(c['bg'], c['bg'])}】*  ")
        elif "bgm" in c:
            out.append(f"*【音乐：{c['bgm']}】*  ")
        elif "show" in c:
            if c.get("outfit"):
                out.append(f"*【{cname(c['show'])}换装：{c['outfit']}】*  ")
        elif "cg" in c:
            out.append(f"*【CG：{c['cg']}】*  ")
        elif "video" in c:
            out.append(f"*【视频：{c['video']}】*  ")
        elif "choice" in c:
            out.append("\n> **▶ 选择**")
            for o in c["choice"]:
                line = f"> - 「{o['text']}」" if not o["text"].startswith("（") else f"> - {o['text']}"
                if "if" in o:
                    line += f" ［需：{cond_text(o['if'])}］"
                if o.get("effects"):
                    line += f"　〔{fx_text(o['effects'])}〕"
                if "goto" in o:
                    line += f"　→ {o['goto']}"
                out.append(line)
            out.append("")
        elif "if" in c and "text" in c:
            sp = speaker(c)
            ex = EXPR.get(c.get("expr", ""), "")
            who = f"**{sp}**{'（' + ex + '）' if ex else ''}：" if sp else ""
            out.append(f"*［仅当{cond_text(c['if'])}］* {who}{c['text']}  ")
        elif "if" in c:
            s = f"*【判定：{cond_text(c['if'])} → 满足跳 {c['goto']}"
            s += f"，否则跳 {c['else']}】*  " if "else" in c else "】*  "
            out.append(s)
        elif "goto" in c:
            out.append(f"→ 跳到 {c['goto']}  ")
        elif c.get("end"):
            out.append("*（剧情结束）*  ")
        elif "effects" in c:
            out.append(f"*〔{fx_text(c['effects'])}〕*  ")
        elif "text" in c:
            sp = speaker(c)
            if sp:
                ex = EXPR.get(c.get("expr", ""), "")
                out.append(f"**{sp}**{'（' + ex + '）' if ex else ''}：{c['text']}  ")
            else:
                out.append(c["text"].replace("\n", "  \n") + "  ")
    return "\n".join(out)


def render(cid):
    evs = [e for f in (ROOT / "data" / "events").glob("*.json")
           for e in json.loads(f.read_text(encoding="utf-8"))["events"] if e.get("char") == cid]
    dlg = {}
    for f in (ROOT / "data" / "dialogues").glob("*.json"):
        dlg.update(json.loads(f.read_text(encoding="utf-8")))
    lines = ["### 路线流程", "", "| # | 事件ID | 标题 | 触发 | 条件 | 重复 |", "|---|---|---|---|---|---|"]
    for i, e in enumerate(evs, 1):
        trig = TRIG[e["trigger"]] + (f"（{ACT.get(e['action'], e['action'])}）" if e.get("action") else "")
        rep = "一次" if e.get("type", "once") == "once" else f"可重复（冷却{e.get('cooldown_days', 0)}天）"
        lines.append(f"| {i} | `{e['id']}` | {e['title']} | {trig} | {cond_text(e.get('conditions', {}))} | {rep} |")
    lines += ["", "### 剧情全文", ""]
    for e in evs:
        trig = TRIG[e["trigger"]] + (f"（{ACT.get(e['action'], e['action'])}）" if e.get("action") else "")
        lines.append(f"#### {e['id']}　{e['title']}")
        lines.append("")
        lines.append(f"*触发：{trig}｜条件：{cond_text(e.get('conditions', {}))}｜耗时{e.get('minutes', 0)}分*  ")
        lines.append("")
        lines.append(render_dialogue(dlg.get(e.get("dialogue", e["id"]), [])))
        lines.append("")
    return "\n".join(lines) + "\n"


def render_cross():
    evs = json.loads((ROOT / "data" / "events" / "events_cross.json").read_text(encoding="utf-8"))["events"]
    dlg = json.loads((ROOT / "data" / "dialogues" / "dialogues_cross.json").read_text(encoding="utf-8"))
    lines = []
    for e in evs:
        lines.append(f"#### {e['id']}　{e['title']}")
        lines.append("")
        lines.append(f"*触发：{TRIG[e['trigger']]}｜条件：{cond_text(e.get('conditions', {}))}｜耗时{e.get('minutes', 0)}分*  ")
        lines.append("")
        lines.append(render_dialogue(dlg.get(e.get("dialogue", e["id"]), [])))
        lines.append("")
    return "\n".join(lines) + "\n"


def write_cross():
    doc = DOC.read_text(encoding="utf-8")
    i = doc.index("## 4b. 女主角之间的交集")
    a = doc.index("\n", i) + 2
    b = doc.index("## 5. ", a)
    DOC.write_text(doc[:a] + render_cross() + doc[b:], encoding="utf-8")


def write(cid):
    doc = DOC.read_text(encoding="utf-8")
    head = f"## {cname(cid)}（"
    i = doc.index(head)
    a = doc.index("### 路线流程", i)
    b = doc.index("### 日常互动台词", a)
    DOC.write_text(doc[:a] + render(cid) + doc[b:], encoding="utf-8")


if __name__ == "__main__":
    cid = sys.argv[1]
    if cid == "cross":
        if "--write" in sys.argv:
            write_cross()
        else:
            sys.stdout.write(render_cross())
    elif "--write" in sys.argv:
        write(cid)
    else:
        sys.stdout.write(render(cid))
