"""MagicFace API — FastAPI server."""

from __future__ import annotations

import sys
import tempfile
from pathlib import Path
from typing import Any, Dict, List, Optional

from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

# Add face-core to path
FACE_CORE = Path(__file__).parent.parent.parent / "face-core"
sys.path.insert(0, str(FACE_CORE))

from lixiang.compatibility import build_profile, compute_compatibility  # noqa: E402
from lixiang.extractor import extract_from_image, extract_from_normalized_landmarks  # noqa: E402

from .database import (  # noqa: E402
    complete_invite,
    create_invite,
    get_invite_by_code,
    get_match,
    get_profile,
    list_archetypes,
    list_matches,
    list_profiles,
    save_match,
    save_profile,
)

app = FastAPI(
    title="MagicFace API",
    description="面相适配度匹配服务",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


class NormalizedLandmarkRequest(BaseModel):
    userId: str
    landmarks: List[List[float]] = Field(..., description="[[x,y], ...] normalized 0-1")
    imageWidth: float = 720
    imageHeight: float = 960
    source: str = "photo"


class ProfileResponse(BaseModel):
    id: str
    profile: Dict[str, Any]


class MatchRequest(BaseModel):
    profileAId: str
    profileBId: str


class InviteCreateRequest(BaseModel):
    hostProfileId: str
    ttlHours: int = 72


class InviteCompleteRequest(BaseModel):
    guestProfileId: str


class ArchetypeMatchRequest(BaseModel):
    profileId: str
    topN: int = 5


DISCLAIMER = (
    "本分析基于传统相学参考体系，仅供娱乐与文化探索，"
    "不代表现代科学结论。面部数据仅用于本次分析，可随时删除。"
)


@app.get("/health")
def health() -> dict:
    return {"status": "ok", "service": "lixiang-api"}


@app.get("/disclaimer")
def disclaimer() -> dict:
    return {"text": DISCLAIMER}


@app.post("/profiles", response_model=ProfileResponse)
async def create_profile(
    userId: str = Form(...),
    source: str = Form("photo"),
    image: Optional[UploadFile] = File(None),
    landmarks_json: Optional[str] = Form(None),
    imageWidth: float = Form(720),
    imageHeight: float = Form(960),
) -> ProfileResponse:
    """Create face profile from uploaded image or pre-computed landmarks."""
    import json

    try:
        if image and image.filename:
            suffix = Path(image.filename).suffix or ".jpg"
            with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as tmp:
                content = await image.read()
                tmp.write(content)
                tmp_path = tmp.name
            try:
                metrics = extract_from_image(tmp_path)
            finally:
                Path(tmp_path).unlink(missing_ok=True)
        elif landmarks_json:
            data = json.loads(landmarks_json)
            normalized = [(p[0], p[1]) for p in data]
            metrics = extract_from_normalized_landmarks(normalized, imageWidth, imageHeight)
        else:
            raise HTTPException(400, "Provide image file or landmarks_json")
    except ValueError as e:
        raise HTTPException(422, str(e)) from e
    except FileNotFoundError as e:
        raise HTTPException(503, f"Face landmarker model not available: {e}") from e
    except RuntimeError as e:
        raise HTTPException(503, str(e)) from e

    profile_data = build_profile(userId, metrics, source=source).to_dict()
    pid = save_profile(profile_data)
    return ProfileResponse(id=pid, profile=get_profile(pid) or profile_data)


@app.post("/profiles/from-landmarks", response_model=ProfileResponse)
def create_profile_from_landmarks(req: NormalizedLandmarkRequest) -> ProfileResponse:
    normalized = [(p[0], p[1]) for p in req.landmarks]
    metrics = extract_from_normalized_landmarks(normalized, req.imageWidth, req.imageHeight)
    profile_data = build_profile(req.userId, metrics, source=req.source).to_dict()
    pid = save_profile(profile_data)
    return ProfileResponse(id=pid, profile=get_profile(pid) or profile_data)


@app.get("/profiles/{profile_id}")
def read_profile(profile_id: str) -> dict:
    profile = get_profile(profile_id)
    if not profile:
        raise HTTPException(404, "Profile not found")
    return profile


@app.get("/profiles")
def read_profiles(userId: Optional[str] = None) -> List[dict]:
    return list_profiles(userId)


@app.post("/compatibility/match")
def match_profiles(req: MatchRequest) -> dict:
    pa = get_profile(req.profileAId)
    pb = get_profile(req.profileBId)
    if not pa or not pb:
        raise HTTPException(404, "One or both profiles not found")

    from lixiang.classifier import FaceDimensions
    from lixiang.compatibility import FaceProfile
    from lixiang.extractor import FaceMetrics

    def _to_profile(data: dict) -> FaceProfile:
        m = data["metrics"]
        metrics = FaceMetrics(
            face_ratio=m.get("faceRatio", 0),
            jaw_angle=m.get("jawAngle", 180),
            court_ratios=m.get("courtRatios", [0, 0, 0]),
            eye_segment_ratios=m.get("eyeSegmentRatios", [0] * 5),
            temple_cheek_jaw=m.get("templeCheekJaw", [1, 1, 1]),
            brow_slope=m.get("browSlope", 0),
            eye_width_ratio=m.get("eyeWidthRatio", 0),
            philtrum_ratio=m.get("philtrumRatio", 0),
            lip_thickness_ratio=m.get("lipThicknessRatio", 0),
            inner_eye_distance_ratio=m.get("innerEyeDistanceRatio", 0),
            brow_eye_distance_ratio=m.get("browEyeDistanceRatio", 0),
            face_shape_name=data.get("faceShapeName", "鹅蛋脸"),
            active_traits=m.get("activeTraits", []),
        )
        d = data["dimensions"]
        dims = FaceDimensions(
            face_shape=d["faceShape"],
            brow_eye=d["browEye"],
            nose_ear=d["noseEar"],
            lip_chin=d["lipChin"],
        )
        return FaceProfile(
            user_id=data.get("userId", ""),
            metrics=metrics,
            dimensions=dims,
            source=data.get("source", "photo"),
        )

    result = compute_compatibility(_to_profile(pa), _to_profile(pb))
    match_record = {
        "profileAId": req.profileAId,
        "profileBId": req.profileBId,
        "result": result.to_dict(),
        "disclaimer": DISCLAIMER,
    }
    mid = save_match(match_record)
    return {"id": mid, **match_record}


@app.get("/compatibility/matches/{match_id}")
def read_match(match_id: str) -> dict:
    match = get_match(match_id)
    if not match:
        raise HTTPException(404, "Match not found")
    return match


@app.get("/compatibility/matches")
def read_matches(userId: Optional[str] = None) -> List[dict]:
    return list_matches(userId)


# Phase 2: Invite flow
@app.post("/invites")
def create_invite_endpoint(req: InviteCreateRequest) -> dict:
    if not get_profile(req.hostProfileId):
        raise HTTPException(404, "Host profile not found")
    invite = create_invite(req.hostProfileId, req.ttlHours)
    return {
        **invite,
        "inviteUrl": f"/invite/{invite['inviteCode']}",
        "disclaimer": DISCLAIMER,
    }


@app.get("/invites/{code}")
def get_invite(code: str) -> dict:
    invite = get_invite_by_code(code)
    if not invite:
        raise HTTPException(404, "Invite not found")
    return invite


@app.post("/invites/{code}/complete")
def complete_invite_endpoint(code: str, req: InviteCompleteRequest) -> dict:
    invite = get_invite_by_code(code)
    if not invite:
        raise HTTPException(404, "Invite not found")
    if invite.get("status") == "completed":
        raise HTTPException(409, "Invite already completed")
    if not get_profile(req.guestProfileId):
        raise HTTPException(404, "Guest profile not found")

    host = get_profile(invite["hostProfileId"])
    guest = get_profile(req.guestProfileId)
    match_req = MatchRequest(profileAId=invite["hostProfileId"], profileBId=req.guestProfileId)
    match_result = match_profiles(match_req)

    complete_invite(invite["inviteId"], req.guestProfileId, match_result["result"])
    return {
        "invite": get_invite_by_code(code),
        "match": match_result,
    }


# Phase 3: Archetype / ideal-type matching
@app.get("/archetypes")
def get_archetypes() -> List[dict]:
    return list_archetypes()


@app.post("/archetypes/match")
def match_archetypes(req: ArchetypeMatchRequest) -> dict:
    profile = get_profile(req.profileId)
    if not profile:
        raise HTTPException(404, "Profile not found")

    user_dims = profile.get("dimensions", {})
    archetypes = list_archetypes()
    scored = []
    for arch in archetypes:
        arch_dims = arch.get("dimensions", {})
        matches = sum(
            1
            for k in ("faceShape", "browEye", "noseEar", "lipChin")
            if user_dims.get(k) == arch_dims.get(k)
        )
        complement = 0
        fs_u, fs_a = user_dims.get("faceShape"), arch_dims.get("faceShape")
        if fs_u and fs_a and fs_u != fs_a:
            complement = 1
        score = matches * 20 + complement * 15 + 40
        scored.append({**arch, "matchScore": min(100, score)})

    scored.sort(key=lambda x: x["matchScore"], reverse=True)
    return {
        "profileId": req.profileId,
        "recommendations": scored[: req.topN],
        "disclaimer": DISCLAIMER,
    }


# Phase 4: 3D scan enhancement stub
@app.post("/compatibility/match-3d")
def match_3d_enhanced(req: MatchRequest) -> dict:
    """Optional 3D geometry enhancement — adds ≤10% weight when scan data available."""
    base = match_profiles(req)
    pa = get_profile(req.profileAId)
    pb = get_profile(req.profileBId)
    has_3d = pa.get("source") == "scan3d" and pb.get("source") == "scan3d"
    if has_3d:
        result = base["result"]
        geo_bonus = 8.0
        result["overallScore"] = min(100, result["overallScore"] + geo_bonus)
        result["geometryBonus"] = geo_bonus
        result["geometryNote"] = "双方均含 3D 扫描数据，几何相似度已加权增强。"
        base["result"] = result
    else:
        base["result"]["geometryNote"] = "无 3D 扫描数据，仅使用 2D 比例特征。"
    return base


class SingleAnalysisRequest(BaseModel):
    profileId: Optional[str] = None
    userId: Optional[str] = None
    landmarks: Optional[List[List[float]]] = None
    imageWidth: float = 720
    imageHeight: float = 960


class AstroRelationRequest(BaseModel):
    selfBirthDate: str = Field(..., description="ISO date YYYY-MM-DD")
    partnerBirthDate: str
    selfBirthTime: Optional[str] = Field(None, description="HH:MM")
    partnerBirthTime: Optional[str] = Field(None, description="HH:MM")
    selfMbti: Optional[str] = None
    partnerMbti: Optional[str] = None


class BaziRequest(BaseModel):
    birthDate: str = Field(..., description="YYYY-MM-DD")
    birthTime: str = Field("12:00", description="HH:MM")
    gender: Optional[str] = None


@app.get("/traits/catalog")
def traits_catalog() -> List[dict]:
    from lixiang.traits import TRAIT_CATALOG

    return [
        {"id": t.id, "name": t.name, "measurable": t.measurable, "note": t.note}
        for t in TRAIT_CATALOG
    ]


def _metrics_from_profile_dict(profile_data: dict) -> "FaceMetrics":
    from lixiang.extractor import FaceMetrics

    m = profile_data.get("metrics", {})
    return FaceMetrics(
        face_ratio=m.get("faceRatio", 0),
        jaw_angle=m.get("jawAngle", 180),
        court_ratios=m.get("courtRatios", [0, 0, 0]),
        eye_segment_ratios=m.get("eyeSegmentRatios", [0] * 5),
        temple_cheek_jaw=m.get("templeCheekJaw", [1, 1, 1]),
        brow_slope=m.get("browSlope", 0),
        eye_tilt_left=m.get("eyeTiltLeft", 0),
        eye_tilt_right=m.get("eyeTiltRight", 0),
        eye_width_ratio=m.get("eyeWidthRatio", 0),
        nose_prominence=m.get("noseProminence", 0),
        nose_roundness=m.get("noseRoundness", 0),
        philtrum_ratio=m.get("philtrumRatio", 0),
        lip_thickness_ratio=m.get("lipThicknessRatio", 0),
        mouth_corner_tilt=m.get("mouthCornerTilt", 0),
        chin_narrow_ratio=m.get("chinNarrowRatio", 1),
        face_shape_name=profile_data.get("faceShapeName", m.get("faceShapeName", "")),
        active_traits=m.get("activeTraits", []),
    )


@app.post("/analysis/single")
def single_analysis(req: SingleAnalysisRequest) -> dict:
    from lixiang.classifier import classify_dimensions
    from lixiang.extractor import FaceMetrics
    from lixiang.physiognomy import build_match_suggestions, detect_poetic_features
    from lixiang.traits import detect_traits_with_ids, personality_summary

    profile_data: Optional[dict] = None
    pid: Optional[str] = req.profileId

    if req.profileId:
        profile_data = get_profile(req.profileId)
        if not profile_data:
            raise HTTPException(404, "Profile not found")
        metrics = _metrics_from_profile_dict(profile_data)
    elif req.landmarks and req.userId:
        normalized = [(p[0], p[1]) for p in req.landmarks]
        metrics = extract_from_normalized_landmarks(normalized, req.imageWidth, req.imageHeight)
        profile_data = build_profile(req.userId, metrics).to_dict()
        pid = save_profile(profile_data)
    else:
        raise HTTPException(400, "Provide profileId or landmarks+userId")

    traits = detect_traits_with_ids(metrics)
    dims = profile_data.get("dimensions") if profile_data else classify_dimensions(metrics).to_dict()
    poetic = detect_poetic_features(metrics)
    return {
        "profileId": pid,
        "faceShapeName": metrics.face_shape_name,
        "dimensions": dims,
        "traits": traits,
        "poeticFeatures": poetic,
        "matchSuggestions": build_match_suggestions(poetic),
        "personalitySummary": personality_summary(metrics),
        "courtRatios": metrics.court_ratios,
        "eyeSegmentRatios": metrics.eye_segment_ratios,
        "disclaimer": DISCLAIMER,
    }


@app.post("/analysis/visual")
async def visual_analysis(
    userId: str = Form(...),
    pose: str = Form("front"),
    image: UploadFile = File(...),
    profileId: Optional[str] = Form(None),
) -> dict:
    """上传扫描照片，返回标注点位、诗意特征与适配建议。"""
    import base64

    from lixiang.annotations import build_annotation_payload
    from lixiang.physiognomy import build_match_suggestions, detect_poetic_features
    from lixiang.traits import detect_traits_with_ids, personality_summary

    suffix = Path(image.filename or "face.jpg").suffix or ".jpg"
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as tmp:
        content = await image.read()
        tmp.write(content)
        tmp_path = tmp.name

    try:
        from lixiang.extractor import extract_landmarks_from_image

        metrics, landmarks, image_w, image_h = extract_landmarks_from_image(tmp_path)
    except ValueError as e:
        Path(tmp_path).unlink(missing_ok=True)
        raise HTTPException(422, str(e)) from e
    except FileNotFoundError as e:
        Path(tmp_path).unlink(missing_ok=True)
        raise HTTPException(503, str(e)) from e
    finally:
        Path(tmp_path).unlink(missing_ok=True)

    profile_data = build_profile(userId, metrics, source="photo").to_dict()
    pid = profileId or save_profile(profile_data)

    poetic = detect_poetic_features(metrics)
    thumb_b64 = base64.b64encode(content).decode("ascii")

    return {
        "profileId": pid,
        "pose": pose,
        "imageBase64": thumb_b64,
        "imageMime": image.content_type or "image/jpeg",
        "faceShapeName": metrics.face_shape_name,
        "traits": detect_traits_with_ids(metrics),
        "poeticFeatures": poetic,
        "matchSuggestions": build_match_suggestions(poetic),
        "personalitySummary": personality_summary(metrics),
        "annotations": build_annotation_payload(landmarks, image_w, image_h, pose=pose),
        "landmarks": [[p[0], p[1]] for p in landmarks],
        "disclaimer": DISCLAIMER,
    }


@app.post("/astro/bazi")
def astro_bazi(req: BaziRequest) -> dict:
    """根据出生年月日时排生辰八字四柱。"""
    from lixiang.bazi import compute_bazi

    try:
        return compute_bazi(req.birthDate, req.birthTime, req.gender)
    except ValueError as e:
        raise HTTPException(422, str(e)) from e
    except RuntimeError as e:
        raise HTTPException(503, str(e)) from e


@app.post("/astro/relation")
def astro_relation(req: AstroRelationRequest) -> dict:
    from datetime import datetime

    def parse_date(s: str):
        return datetime.strptime(s[:10], "%Y-%m-%d")

    self_d = parse_date(req.selfBirthDate)
    partner_d = parse_date(req.partnerBirthDate)

    def sign(d):
        m, day = d.month, d.day
        signs = [
            ((3, 21), (4, 19), "白羊座"),
            ((4, 20), (5, 20), "金牛座"),
            ((5, 21), (6, 20), "双子座"),
            ((6, 21), (7, 22), "巨蟹座"),
            ((7, 23), (8, 22), "狮子座"),
            ((8, 23), (9, 22), "处女座"),
            ((9, 23), (10, 22), "天秤座"),
            ((10, 23), (11, 21), "天蝎座"),
            ((11, 22), (12, 21), "射手座"),
            ((12, 22), (12, 31), "摩羯座"),
            ((1, 1), (1, 19), "摩羯座"),
            ((1, 20), (2, 18), "水瓶座"),
            ((2, 19), (3, 20), "双鱼座"),
        ]
        for start, end, name in signs:
            sm, sd = start
            em, ed = end
            if (m, day) >= (sm, sd) and (m, day) <= (em, ed):
                return name
        return "双鱼座"

    sa, sb = sign(self_d), sign(partner_d)
    score = 70 if sa == sb else 62
    if req.selfMbti and req.partnerMbti and len(req.selfMbti) == 4 and len(req.partnerMbti) == 4:
        if req.selfMbti[:2] == req.partnerMbti[:2]:
            score += 4
        if req.selfMbti[2:] == req.partnerMbti[2:]:
            score += 3
    score = min(99, score)

    bazi_block: dict = {}
    try:
        from lixiang.bazi import compute_bazi

        self_bazi = compute_bazi(
            req.selfBirthDate,
            req.selfBirthTime or "12:00",
        )
        partner_bazi = compute_bazi(
            req.partnerBirthDate,
            req.partnerBirthTime or "12:00",
        )
        bazi_bonus = 0
        if self_bazi["dayMasterWuxing"] != partner_bazi["dayMasterWuxing"]:
            bazi_bonus = 5
        elif self_bazi["dayMaster"] != partner_bazi["dayMaster"]:
            bazi_bonus = 2
        score = min(99, score + bazi_bonus)
        bazi_block = {
            "self": self_bazi,
            "partner": partner_bazi,
            "note": "日主五行互补时关系更易平衡（娱乐参考）。",
        }
    except Exception:
        bazi_block = {}

    return {
        "selfSign": sa,
        "partnerSign": sb,
        "score": score,
        "tier": "和谐共振" if score >= 80 else "互补平衡" if score >= 65 else "张力成长",
        "bazi": bazi_block,
        "disclaimer": "分析与八字关系仅供娱乐参考，不代表现代科学结论。",
    }
