from datetime import datetime

from lixiang.bazi import compute_bazi


def test_compute_bazi_four_pillars():
    result = compute_bazi("1990-05-15", "14:30", "男")
    assert result["display"] == "庚午年 辛巳月 庚辰日 癸未时"
    assert result["pillars"]["day"]["gan"] == "庚"
    assert "日主" in result["summary"]


def test_compute_bazi_deep_fields():
    result = compute_bazi("1990-05-15", "14:30", "女", reference_year=2026)
    assert result["xiYongShen"]["strength"] in ("身强", "身弱", "中和")
    assert len(result["xiYongShen"]["favorable"]) >= 1
    assert len(result["daYun"]) >= 4
    assert any(d["isCurrent"] for d in result["daYun"])
    assert result["currentLiuNian"]["year"] == 2026
    assert len(result["liuNian"]) >= 3
    assert "deepSummary" in result
    assert result["pillars"]["month"]["shiShenGan"]
    assert result["wuxingAnalysis"]["balanceLevel"]
    assert "scores" in result["wuxingAnalysis"]
    assert result["shiShen"]["counts"]["比肩"] >= 1
    assert "summary" in result["shiShen"]
    assert isinstance(result["shenSha"]["items"], list)
    assert "summary" in result["shenSha"]


def test_compute_bazi_requires_lunar_python():
    result = compute_bazi("2000-01-01", "08:00", "男")
    assert len(result["pillars"]) == 4
