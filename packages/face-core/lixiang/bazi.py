"""生辰八字 — 四柱、大运、流年、喜用神（基于 lunar_python）。"""

from __future__ import annotations

import re
from datetime import datetime
from typing import Dict, List, Optional, Tuple

GAN_WUXING = {
    "甲": "木", "乙": "木", "丙": "火", "丁": "火", "戊": "土",
    "己": "土", "庚": "金", "辛": "金", "壬": "水", "癸": "水",
}
ZHI_WUXING = {
    "子": "水", "丑": "土", "寅": "木", "卯": "木", "辰": "土", "巳": "火",
    "午": "火", "未": "土", "申": "金", "酉": "金", "戌": "土", "亥": "水",
}
GENERATES = {"木": "火", "火": "土", "土": "金", "金": "水", "水": "木"}
CONTROLS = {"木": "土", "土": "水", "水": "火", "火": "金", "金": "木"}

DAY_MASTER_TRAITS = {
    "木": "仁厚进取，重成长与原则，宜以柔和沟通化解固执。",
    "火": "热情外放，行动力强，需注意情绪起伏与耐心。",
    "土": "稳重守信，包容务实，有时显得慢热或保守。",
    "金": "果断讲理，重边界与效率，宜学会柔软表达。",
    "水": "聪慧灵活，善于观察，需避免多疑或摇摆。",
}

# 十神 → 五行类别（相对日主）
SHI_SHEN_CATEGORY = {
    "比肩": "比劫", "劫财": "比劫",
    "正印": "印星", "偏印": "印星",
    "食神": "食伤", "伤官": "食伤",
    "正财": "财星", "偏财": "财星",
    "正官": "官杀", "七杀": "官杀",
}

CATEGORY_ELEMENTS = {
    "比劫": lambda dm: [dm],
    "印星": lambda dm: [k for k, v in GENERATES.items() if v == dm],
    "食伤": lambda dm: [GENERATES[dm]],
    "财星": lambda dm: [CONTROLS[dm]],
    "官杀": lambda dm: [k for k, v in CONTROLS.items() if v == dm],
}

ALL_WUXING = ["木", "火", "土", "金", "水"]
ALL_SHI_SHEN = [
    "比肩", "劫财", "食神", "伤官", "偏财", "正财", "七杀", "正官", "偏印", "正印",
]

SAN_HE_GROUP = {
    "寅": "寅午戌", "午": "寅午戌", "戌": "寅午戌",
    "申": "申子辰", "子": "申子辰", "辰": "申子辰",
    "亥": "亥卯未", "卯": "亥卯未", "未": "亥卯未",
    "巳": "巳酉丑", "酉": "巳酉丑", "丑": "巳酉丑",
}

SAN_HE_LOOKUP = {
    "寅午戌": {"桃花": "卯", "驿马": "申", "华盖": "戌", "将星": "午", "劫煞": "亥", "亡神": "巳"},
    "申子辰": {"桃花": "酉", "驿马": "寅", "华盖": "辰", "将星": "子", "劫煞": "巳", "亡神": "亥"},
    "亥卯未": {"桃花": "子", "驿马": "巳", "华盖": "未", "将星": "卯", "劫煞": "申", "亡神": "寅"},
    "巳酉丑": {"桃花": "午", "驿马": "亥", "华盖": "丑", "将星": "酉", "劫煞": "寅", "亡神": "申"},
}

TIAN_YI_GUI_REN = {
    "甲": ["丑", "未"], "戊": ["丑", "未"], "庚": ["丑", "未"],
    "乙": ["子", "申"], "己": ["子", "申"],
    "丙": ["亥", "酉"], "丁": ["亥", "酉"],
    "壬": ["卯", "巳"], "癸": ["卯", "巳"],
    "辛": ["寅", "午"],
}

WEN_CHANG = {
    "甲": "巳", "乙": "午", "丙": "申", "丁": "酉", "戊": "申", "己": "酉",
    "庚": "亥", "辛": "子", "壬": "寅", "癸": "卯",
}

YANG_REN = {
    "甲": "卯", "丙": "午", "戊": "午", "庚": "酉", "壬": "子",
}

LU_SHEN = {
    "甲": "寅", "乙": "卯", "丙": "巳", "丁": "午", "戊": "巳", "己": "午",
    "庚": "申", "辛": "酉", "壬": "亥", "癸": "子",
}

JIN_YU = {
    "甲": "辰", "乙": "巳", "丙": "未", "丁": "申", "戊": "未", "己": "申",
    "庚": "戌", "辛": "亥", "壬": "丑", "癸": "寅",
}

TIAN_DE = {
    "寅": "丁", "卯": "申", "辰": "壬", "巳": "辛", "午": "亥", "未": "甲",
    "申": "癸", "酉": "寅", "戌": "丙", "亥": "乙", "子": "巳", "丑": "庚",
}

YUE_DE = {
    "寅": "丙", "午": "丙", "戌": "丙",
    "申": "壬", "子": "壬", "辰": "壬",
    "亥": "甲", "卯": "甲", "未": "甲",
    "巳": "庚", "酉": "庚", "丑": "庚",
}

GU_CHEN = {"亥": "寅", "子": "寅", "丑": "寅", "寅": "巳", "卯": "巳", "辰": "巳",
           "巳": "申", "午": "申", "未": "申", "申": "亥", "酉": "亥", "戌": "亥"}
GUA_SU = {"亥": "戌", "子": "戌", "丑": "戌", "寅": "丑", "卯": "丑", "辰": "丑",
          "巳": "辰", "午": "辰", "未": "辰", "申": "未", "酉": "未", "戌": "未"}

KUI_GANG_DAYS = {"庚辰", "庚戌", "壬辰", "戊戌"}

AUSPICIOUS_SHEN = {
    "天乙贵人", "文昌", "天德", "月德", "禄神", "金舆", "将星", "天厨",
}
INAUSPICIOUS_SHEN = {
    "羊刃", "劫煞", "亡神", "孤辰", "寡宿", "魁罡",
}
NEUTRAL_SHEN = {"桃花", "驿马", "华盖"}


def _parse_birth(
    birth_date: str,
    birth_time: str,
) -> Tuple[int, int, int, int, int]:
    date_part = birth_date.strip()[:10]
    d = datetime.strptime(date_part, "%Y-%m-%d")
    time_match = re.match(r"(\d{1,2}):(\d{2})", birth_time.strip())
    if time_match:
        hour, minute = int(time_match.group(1)), int(time_match.group(2))
    else:
        hour, minute = 12, 0
    return d.year, d.month, d.day, hour, minute


def _gender_code(gender: Optional[str]) -> int:
    if gender == "女":
        return 0
    return 1


def _pillar_dict(
    gan_zhi: str,
    na_yin: str = "",
    shi_shen_gan: str = "",
    shi_shen_zhi: Optional[List[str]] = None,
) -> Dict:
    gan, zhi = gan_zhi[0], gan_zhi[1]
    return {
        "ganZhi": gan_zhi,
        "gan": gan,
        "zhi": zhi,
        "ganWuxing": GAN_WUXING.get(gan, ""),
        "zhiWuxing": ZHI_WUXING.get(zhi, ""),
        "naYin": na_yin,
        "shiShenGan": shi_shen_gan,
        "shiShenZhi": shi_shen_zhi or [],
    }


def _element_scores(pillars: Dict[str, dict]) -> Dict[str, float]:
    scores = {w: 0.0 for w in GENERATES}
    for col in pillars.values():
        g, z = col.get("ganWuxing", ""), col.get("zhiWuxing", "")
        if g:
            scores[g] = scores.get(g, 0) + 1.2
        if z:
            scores[z] = scores.get(z, 0) + 1.0
    return scores


def _wuxing_relation_lines(scores: Dict[str, float]) -> Tuple[List[str], List[str]]:
    present = [w for w in ALL_WUXING if scores.get(w, 0) > 0]
    sheng, ke = [], []
    for a in present:
        b = GENERATES.get(a)
        if b in present:
            sheng.append(f"{a}生{b}")
        c = CONTROLS.get(a)
        if c in present:
            ke.append(f"{a}克{c}")
    return sheng, ke


def _analyze_wuxing_balance(day_wuxing: str, pillars: Dict[str, dict]) -> Dict:
    raw = _element_scores(pillars)
    scores = {w: round(raw.get(w, 0), 1) for w in ALL_WUXING}
    total = sum(scores.values()) or 1.0
    avg = total / len(ALL_WUXING)
    missing = [w for w in ALL_WUXING if scores[w] <= 0]
    strongest = max(scores, key=lambda w: scores[w])
    weakest = min(scores, key=lambda w: scores[w])

    spread = scores[strongest] - scores[weakest]
    if spread <= avg * 0.6 and not missing:
        balance_level = "均衡"
        balance = "五行较均衡"
    elif spread <= avg * 1.2:
        balance_level = "略偏"
        balance = f"{strongest}略旺"
    elif spread <= avg * 2.0:
        balance_level = "偏旺" if scores[strongest] >= avg * 1.5 else "偏弱"
        balance = f"{strongest}偏旺" if balance_level == "偏旺" else f"{weakest}偏弱"
    else:
        balance_level = "失衡"
        balance = f"{strongest}旺而{weakest}弱，五行失衡"

    sheng_rel, ke_rel = _wuxing_relation_lines(scores)
    counts_text = " ".join(f"{w}{int(scores[w]) if scores[w] == int(scores[w]) else scores[w]}" for w in ALL_WUXING)

    day_score = scores.get(day_wuxing, 0)
    dm_note = ""
    if day_score >= avg * 1.4:
        dm_note = f"日主{day_wuxing}得势偏旺"
    elif day_score <= avg * 0.6:
        dm_note = f"日主{day_wuxing}相对偏弱"
    else:
        dm_note = f"日主{day_wuxing}力量适中"

    summary_parts = [balance, dm_note]
    if missing:
        summary_parts.append(f"缺{'、'.join(missing)}")
    if sheng_rel:
        summary_parts.append(f"局内相生：{'、'.join(sheng_rel[:3])}")
    if ke_rel:
        summary_parts.append(f"局内相克：{'、'.join(ke_rel[:3])}")

    return {
        "scores": scores,
        "countsText": counts_text,
        "missing": missing,
        "strongest": strongest,
        "weakest": weakest,
        "balance": balance,
        "balanceLevel": balance_level,
        "shengRelations": sheng_rel,
        "keRelations": ke_rel,
        "summary": "；".join(summary_parts) + "。",
    }


def _collect_shi_shen(ec, pillars: Dict[str, dict]) -> Dict:
    zhi_map = {
        "year": list(ec.getYearShiShenZhi()),
        "month": list(ec.getMonthShiShenZhi()),
        "day": list(ec.getDayShiShenZhi()),
        "hour": list(ec.getTimeShiShenZhi()),
    }
    for key in pillars:
        pillars[key]["shiShenZhi"] = zhi_map.get(key, [])

    by_pillar: Dict[str, Dict] = {}
    counts: Dict[str, int] = {s: 0 for s in ALL_SHI_SHEN}

    for label, key in [("年柱", "year"), ("月柱", "month"), ("日柱", "day"), ("时柱", "hour")]:
        p = pillars[key]
        gan_ss = p.get("shiShenGan") or ""
        zhi_ss = p.get("shiShenZhi") or []
        by_pillar[key] = {"label": label, "gan": gan_ss, "zhi": zhi_ss}
        if gan_ss and gan_ss != "日主" and gan_ss in counts:
            counts[gan_ss] += 1
        for ss in zhi_ss:
            if ss in counts:
                counts[ss] += 1

    present = [k for k, v in counts.items() if v > 0]
    missing = [k for k, v in counts.items() if v == 0]

    dominant = sorted(counts.items(), key=lambda x: (-x[1], x[0]))
    top = [f"{n}×{c}" for n, c in dominant if c > 0][:4]
    summary = f"十神以{'、'.join(top)}为主" if top else "十神分布平和"
    if missing:
        summary += f"，缺{'、'.join(missing[:4])}"
        if len(missing) > 4:
            summary += "等"
    summary += "。"

    return {
        "byPillar": by_pillar,
        "counts": counts,
        "present": present,
        "missing": missing,
        "summary": summary,
    }


def _add_shen_sha_item(
    items: List[dict],
    seen: set,
    name: str,
    hits: List[str],
    note: str,
) -> None:
    if not hits:
        return
    key = (name, tuple(hits))
    if key in seen:
        return
    seen.add(key)
    if name in AUSPICIOUS_SHEN:
        kind = "吉"
    elif name in INAUSPICIOUS_SHEN:
        kind = "凶"
    else:
        kind = "中性"
    items.append({
        "name": name,
        "pillars": hits,
        "type": kind,
        "note": note,
    })


def _compute_shen_sha(
    pillars: Dict[str, dict],
    day_gan: str,
    day_zhi: str,
    month_zhi: str,
    year_zhi: str,
) -> Dict:
    items: List[dict] = []
    seen: set = set()
    labels = {"year": "年", "month": "月", "day": "日", "hour": "时"}
    all_zhi = {labels[k]: pillars[k]["zhi"] for k in labels}

    def hits_for_zhi(target: str) -> List[str]:
        return [f"{lab}支{z}" for lab, z in all_zhi.items() if z == target]

    def hits_for_gan(target: str) -> List[str]:
        return [f"{lab}干{g}" for lab, g in (
            (labels[k], pillars[k]["gan"]) for k in labels
        ) if g == target]

    # 天乙贵人
    for z in TIAN_YI_GUI_REN.get(day_gan, []):
        _add_shen_sha_item(items, seen, "天乙贵人", hits_for_zhi(z), "贵人扶持，逢难有助")

    # 文昌
    wc = WEN_CHANG.get(day_gan)
    if wc:
        _add_shen_sha_item(items, seen, "文昌", hits_for_zhi(wc), "利学习、表达与文书")

    # 羊刃
    yr = YANG_REN.get(day_gan)
    if yr:
        _add_shen_sha_item(items, seen, "羊刃", hits_for_zhi(yr), "性刚易急，宜修身养性")

    # 禄神 / 金舆
    ls = LU_SHEN.get(day_gan)
    if ls:
        _add_shen_sha_item(items, seen, "禄神", hits_for_zhi(ls), "主福禄与稳定")
    jy = JIN_YU.get(day_gan)
    if jy:
        _add_shen_sha_item(items, seen, "金舆", hits_for_zhi(jy), "利出行与际遇")

    # 魁罡
    day_gz = pillars["day"]["ganZhi"]
    if day_gz in KUI_GANG_DAYS:
        _add_shen_sha_item(items, seen, "魁罡", [f"日柱{day_gz}"], "性格刚直，做事果决")

    # 天德 / 月德（查月支对应天干是否入柱）
    td = TIAN_DE.get(month_zhi)
    if td:
        _add_shen_sha_item(items, seen, "天德", hits_for_gan(td), "逢凶化吉，德行护佑")
    yd = YUE_DE.get(month_zhi)
    if yd:
        _add_shen_sha_item(items, seen, "月德", hits_for_gan(yd), "人缘和顺，少遇波折")

    # 三合局神煞（年支、日支各查一遍）
    for anchor_zhi, anchor_label in ((year_zhi, "年"), (day_zhi, "日")):
        group = SAN_HE_GROUP.get(anchor_zhi, "")
        lookup = SAN_HE_LOOKUP.get(group, {})
        for sha_name, target in lookup.items():
            _add_shen_sha_item(
                items, seen, sha_name, hits_for_zhi(target),
                {
                    "桃花": "人缘与魅力，亦主情感波动",
                    "驿马": "动中求财，利变动与远行",
                    "华盖": "孤高审美，宜艺术或玄学",
                    "将星": "领导力与担当",
                    "劫煞": "竞争冲劲，防突发波折",
                    "亡神": "思虑多，注意精神内耗",
                }.get(sha_name, ""),
            )

    # 孤辰寡宿
    gc = GU_CHEN.get(year_zhi)
    if gc:
        _add_shen_sha_item(items, seen, "孤辰", hits_for_zhi(gc), "宜主动社交，防孤立感")
    gs = GUA_SU.get(year_zhi)
    if gs:
        _add_shen_sha_item(items, seen, "寡宿", hits_for_zhi(gs), "感情上宜慢热经营")

    auspicious = [i["name"] for i in items if i["type"] == "吉"]
    inauspicious = [i["name"] for i in items if i["type"] == "凶"]
    neutral = [i["name"] for i in items if i["type"] == "中性"]

    if not items:
        summary = "未检出常见神煞，命局以五行十神为主。"
    else:
        parts = []
        if auspicious:
            parts.append(f"吉神：{'、'.join(dict.fromkeys(auspicious))}")
        if inauspicious:
            parts.append(f"凶煞：{'、'.join(dict.fromkeys(inauspicious))}")
        if neutral:
            parts.append(f"中性：{'、'.join(dict.fromkeys(neutral))}")
        summary = "；".join(parts) + "。"

    return {
        "items": items,
        "auspicious": list(dict.fromkeys(auspicious)),
        "inauspicious": list(dict.fromkeys(inauspicious)),
        "neutral": list(dict.fromkeys(neutral)),
        "summary": summary,
    }


def _analyze_xiyongshen(day_wuxing: str, pillars: Dict[str, dict]) -> Dict:
    """扶抑法简化：月令得气 + 五行力量判断身强身弱，推导喜忌五行。"""
    month_zhi = pillars["month"]["zhiWuxing"]
    scores = _element_scores(pillars)

    de_ling = month_zhi == day_wuxing or GENERATES.get(month_zhi) == day_wuxing
    support_el = [k for k, v in GENERATES.items() if v == day_wuxing] + [day_wuxing]
    drain_el = [GENERATES[day_wuxing], CONTROLS[day_wuxing]] + [
        k for k, v in CONTROLS.items() if v == day_wuxing
    ]
    support = sum(scores.get(e, 0) for e in support_el)
    drain = sum(scores.get(e, 0) for e in drain_el if e)

    if de_ling and support >= drain * 1.1:
        strength = "身强"
        favor_cats = ["官杀", "食伤", "财星"]
        unfavor_cats = ["印星", "比劫"]
    elif not de_ling and support <= drain * 0.9:
        strength = "身弱"
        favor_cats = ["印星", "比劫"]
        unfavor_cats = ["官杀", "食伤", "财星"]
    else:
        strength = "中和"
        favor_cats = ["印星", "比劫", "食伤"]
        unfavor_cats = ["官杀"]

    favor: List[str] = []
    unfavor: List[str] = []
    for cat in favor_cats:
        favor.extend(CATEGORY_ELEMENTS[cat](day_wuxing))
    for cat in unfavor_cats:
        unfavor.extend(CATEGORY_ELEMENTS[cat](day_wuxing))
    favor = list(dict.fromkeys(favor))
    unfavor = [e for e in dict.fromkeys(unfavor) if e not in favor]

    if strength == "身强":
        reason = f"日主{day_wuxing}得月令之气且帮扶偏旺，宜克泄耗以平衡，喜用神倾向{'、'.join(favor)}。"
    elif strength == "身弱":
        reason = f"日主{day_wuxing}失令或克泄偏重，宜生扶以增强，喜用神倾向{'、'.join(favor)}。"
    else:
        reason = f"日主{day_wuxing}力量较均衡，喜用神可取{'、'.join(favor)}，随大运流年灵活调整。"

    return {
        "strength": strength,
        "favorable": favor,
        "unfavorable": unfavor,
        "reason": reason,
    }


def _build_dayun(ec, gender: Optional[str], current_year: int) -> Tuple[Dict, List[dict], Optional[dict]]:
    yun = ec.getYun(_gender_code(gender))
    start = {
        "year": yun.getStartYear(),
        "month": yun.getStartMonth(),
        "day": yun.getStartDay(),
        "age": yun.getStartYear(),  # lunar_python: start year offset as age proxy
        "forward": yun.isForward(),
        "description": f"出生后{yun.getStartYear()}年{yun.getStartMonth()}月起运",
    }
    # Recompute readable起运
    start_solar = yun.getStartSolar()
    start["solarDate"] = f"{start_solar.getYear()}-{start_solar.getMonth():02d}-{start_solar.getDay():02d}"
    start["description"] = f"约于 {start['solarDate']} 起运"

    da_yun_list: List[dict] = []
    current_dy: Optional[dict] = None
    for dy in yun.getDaYun()[1:9]:  # skip index 0 (pre-start)
        item = {
            "ganZhi": dy.getGanZhi(),
            "startAge": dy.getStartAge(),
            "endAge": dy.getEndAge(),
            "startYear": dy.getStartYear(),
            "endYear": dy.getEndYear(),
            "isCurrent": dy.getStartYear() <= current_year <= dy.getEndYear(),
        }
        da_yun_list.append(item)
        if item["isCurrent"]:
            current_dy = item

    return start, da_yun_list, current_dy


def _build_liunian(ec, gender: Optional[str], current_year: int, span: int = 6) -> Tuple[Optional[dict], List[dict]]:
    yun = ec.getYun(_gender_code(gender))
    current_ln: Optional[dict] = None
    nearby: List[dict] = []

    for dy in yun.getDaYun():
        for ln in dy.getLiuNian():
            year = ln.getYear()
            if year < current_year - 1 or year > current_year + span:
                continue
            item = {
                "year": year,
                "ganZhi": ln.getGanZhi(),
                "age": ln.getAge(),
                "isCurrent": year == current_year,
            }
            nearby.append(item)
            if item["isCurrent"]:
                current_ln = item

    nearby.sort(key=lambda x: x["year"])
    if not current_ln:
        for item in nearby:
            if item["year"] == current_year:
                current_ln = item
                break
    return current_ln, nearby


def compute_bazi(
    birth_date: str,
    birth_time: str = "12:00",
    gender: Optional[str] = None,
    reference_year: Optional[int] = None,
) -> Dict:
    """根据公历出生年月日时计算四柱、大运、流年、喜用神。"""
    try:
        from lunar_python import Solar
    except ImportError as e:
        raise RuntimeError("lunar_python 未安装，请 pip install lunar_python") from e

    y, m, d, h, mi = _parse_birth(birth_date, birth_time)
    solar = Solar.fromYmdHms(y, m, d, h, mi, 0)
    lunar = solar.getLunar()
    ec = lunar.getEightChar()
    current_year = reference_year or datetime.now().year

    year_gz = ec.getYear()
    month_gz = ec.getMonth()
    day_gz = ec.getDay()
    hour_gz = ec.getTime()
    day_gan = day_gz[0]
    day_wuxing = GAN_WUXING.get(day_gan, "")
    lunar_date = f"{lunar.getYearInChinese()}年{lunar.getMonthInChinese()}月{lunar.getDayInChinese()}"

    pillars = {
        "year": _pillar_dict(year_gz, ec.getYearNaYin(), ec.getYearShiShenGan()),
        "month": _pillar_dict(month_gz, ec.getMonthNaYin(), ec.getMonthShiShenGan()),
        "day": _pillar_dict(day_gz, ec.getDayNaYin(), ec.getDayShiShenGan()),
        "hour": _pillar_dict(hour_gz, ec.getTimeNaYin(), ec.getTimeShiShenGan()),
    }

    shi_shen = _collect_shi_shen(ec, pillars)
    wuxing_analysis = _analyze_wuxing_balance(day_wuxing, pillars)
    shen_sha = _compute_shen_sha(
        pillars,
        day_gan,
        pillars["day"]["zhi"],
        pillars["month"]["zhi"],
        pillars["year"]["zhi"],
    )

    display = f"{year_gz}年 {month_gz}月 {day_gz}日 {hour_gz}时"
    trait = DAY_MASTER_TRAITS.get(day_wuxing, "日主五行需结合全局喜忌综合判断。")
    xi_yong = _analyze_xiyongshen(day_wuxing, pillars)
    yun_start, da_yun, current_da_yun = _build_dayun(ec, gender, current_year)
    current_liu_nian, liu_nian = _build_liunian(ec, gender, current_year)

    deep_summary = (
        f"{xi_yong['strength']}，喜{'、'.join(xi_yong['favorable'])}，忌{'、'.join(xi_yong['unfavorable']) or '无突出忌神'}。"
    )
    if current_da_yun:
        deep_summary += f" 当前大运【{current_da_yun['ganZhi']}】（{current_da_yun['startYear']}-{current_da_yun['endYear']}）。"
    if current_liu_nian:
        deep_summary += f" {current_year}流年【{current_liu_nian.get('ganZhi', '')}】。"

    return {
        "solarDate": birth_date[:10],
        "solarTime": f"{h:02d}:{mi:02d}",
        "lunarDate": lunar_date,
        "gender": gender,
        "pillars": pillars,
        "display": display,
        "dayMaster": day_gan,
        "dayMasterWuxing": day_wuxing,
        "summary": f"日主{day_gan}{day_wuxing}。{trait}",
        "xiYongShen": xi_yong,
        "yunStart": yun_start,
        "daYun": da_yun,
        "currentDaYun": current_da_yun,
        "liuNian": liu_nian,
        "currentLiuNian": current_liu_nian,
        "deepSummary": deep_summary,
        "wuxingAnalysis": wuxing_analysis,
        "shiShen": shi_shen,
        "shenSha": shen_sha,
        "disclaimer": "八字、大运、流年与喜用神基于传统历法与扶抑法简化推演，仅供文化娱乐参考，不代表现代科学结论。",
    }
