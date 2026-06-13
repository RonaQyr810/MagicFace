"""Simple JSON-file persistence for MVP."""

from __future__ import annotations

import json
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional

DATA_DIR = Path(__file__).parent.parent / "data"
PROFILES_FILE = DATA_DIR / "profiles.json"
MATCHES_FILE = DATA_DIR / "matches.json"
INVITES_FILE = DATA_DIR / "invites.json"
ARCHETYPES_FILE = DATA_DIR / "archetypes.json"


def _ensure_data_dir() -> None:
    DATA_DIR.mkdir(parents=True, exist_ok=True)


def _load_json(path: Path) -> Dict[str, Any]:
    _ensure_data_dir()
    if not path.exists():
        return {}
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def _save_json(path: Path, data: Dict[str, Any]) -> None:
    _ensure_data_dir()
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)


def save_profile(profile: Dict[str, Any]) -> str:
    store = _load_json(PROFILES_FILE)
    pid = profile.get("id") or str(uuid.uuid4())
    profile["id"] = pid
    profile["createdAt"] = profile.get("createdAt") or datetime.now(timezone.utc).isoformat()
    store[pid] = profile
    _save_json(PROFILES_FILE, store)
    return pid


def get_profile(profile_id: str) -> Optional[Dict[str, Any]]:
    return _load_json(PROFILES_FILE).get(profile_id)


def list_profiles(user_id: Optional[str] = None) -> List[Dict[str, Any]]:
    store = _load_json(PROFILES_FILE)
    profiles = list(store.values())
    if user_id:
        profiles = [p for p in profiles if p.get("userId") == user_id]
    return sorted(profiles, key=lambda p: p.get("createdAt", ""), reverse=True)


def save_match(match: Dict[str, Any]) -> str:
    store = _load_json(MATCHES_FILE)
    mid = match.get("id") or str(uuid.uuid4())
    match["id"] = mid
    match["createdAt"] = match.get("createdAt") or datetime.now(timezone.utc).isoformat()
    store[mid] = match
    _save_json(MATCHES_FILE, store)
    return mid


def get_match(match_id: str) -> Optional[Dict[str, Any]]:
    return _load_json(MATCHES_FILE).get(match_id)


def list_matches(user_id: Optional[str] = None) -> List[Dict[str, Any]]:
    store = _load_json(MATCHES_FILE)
    matches = list(store.values())
    if user_id:
        matches = [
            m
            for m in matches
            if m.get("profileAId") in _user_profile_ids(user_id)
            or m.get("profileBId") in _user_profile_ids(user_id)
        ]
    return sorted(matches, key=lambda m: m.get("createdAt", ""), reverse=True)


def _user_profile_ids(user_id: str) -> set:
    return {p["id"] for p in list_profiles(user_id)}


def create_invite(host_profile_id: str, ttl_hours: int = 72) -> Dict[str, Any]:
    store = _load_json(INVITES_FILE)
    invite_id = str(uuid.uuid4())
    code = uuid.uuid4().hex[:8].upper()
    invite = {
        "inviteId": invite_id,
        "inviteCode": code,
        "hostProfileId": host_profile_id,
        "status": "pending",
        "expiresAt": (datetime.now(timezone.utc) + timedelta(hours=ttl_hours)).isoformat(),
        "createdAt": datetime.now(timezone.utc).isoformat(),
    }
    store[invite_id] = invite
    _save_json(INVITES_FILE, store)
    return invite


def get_invite_by_code(code: str) -> Optional[Dict[str, Any]]:
    store = _load_json(INVITES_FILE)
    for invite in store.values():
        if invite.get("inviteCode", "").upper() == code.upper():
            return invite
    return None


def complete_invite(invite_id: str, guest_profile_id: str, result: Dict[str, Any]) -> Optional[Dict[str, Any]]:
    store = _load_json(INVITES_FILE)
    invite = store.get(invite_id)
    if not invite:
        return None
    invite["status"] = "completed"
    invite["guestProfileId"] = guest_profile_id
    invite["result"] = result
    invite["completedAt"] = datetime.now(timezone.utc).isoformat()
    store[invite_id] = invite
    _save_json(INVITES_FILE, store)
    return invite


def list_archetypes() -> List[Dict[str, Any]]:
    store = _load_json(ARCHETYPES_FILE)
    if store:
        return list(store.values())
    return _seed_archetypes()


def _seed_archetypes() -> List[Dict[str, Any]]:
    """Seed ideal-type library with synthetic reference profiles."""
    seeds = [
        {
            "id": "ideal-warm",
            "name": "温润包容型",
            "category": "ideal",
            "description": "圆脸、唇饱满、亲和力高",
            "dimensions": {
                "faceShape": "A",
                "browEye": "bothSoft",
                "noseEar": "balanced",
                "lipChin": "lipStrong",
            },
            "faceShapeName": "圆脸",
        },
        {
            "id": "ideal-power",
            "name": "坚毅力量型",
            "category": "ideal",
            "description": "方脸、下颌分明、责任感强",
            "dimensions": {
                "faceShape": "B",
                "browEye": "strongBrow_softEye",
                "noseEar": "noseStrong",
                "lipChin": "chinStrong",
            },
            "faceShapeName": "方脸",
        },
        {
            "id": "ideal-wisdom",
            "name": "智慧洞察型",
            "category": "ideal",
            "description": "长脸、眉眼锐利、思维敏捷",
            "dimensions": {
                "faceShape": "C",
                "browEye": "softBrow_sharpEye",
                "noseEar": "balanced",
                "lipChin": "balanced",
            },
            "faceShapeName": "长脸",
        },
        {
            "id": "celebrity-ref-01",
            "name": "参考名人 A",
            "category": "celebrity",
            "description": "鹅蛋脸、格局均衡",
            "dimensions": {
                "faceShape": "A",
                "browEye": "bothSoft",
                "noseEar": "balanced",
                "lipChin": "balanced",
            },
            "faceShapeName": "鹅蛋脸",
        },
    ]
    store = {s["id"]: s for s in seeds}
    _save_json(ARCHETYPES_FILE, store)
    return seeds
