from .classifier import FaceDimensions, classify_dimensions
from .compatibility import (
    CompatibilityResult,
    FaceProfile,
    build_profile,
    compute_compatibility,
)
from .extractor import FaceMetrics, extract_from_image, extract_from_normalized_landmarks

from .traits import TRAIT_CATALOG, detect_traits_with_ids, personality_summary

__all__ = [
    "FaceDimensions",
    "FaceMetrics",
    "FaceProfile",
    "CompatibilityResult",
    "TRAIT_CATALOG",
    "classify_dimensions",
    "build_profile",
    "compute_compatibility",
    "extract_from_image",
    "extract_from_normalized_landmarks",
    "detect_traits_with_ids",
    "personality_summary",
]
