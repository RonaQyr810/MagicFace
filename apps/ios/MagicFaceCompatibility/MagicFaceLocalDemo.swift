import Foundation

/// 无后端时的演示建档与本地匹配（与 Python face-core 演示 landmark 对齐）。
enum MagicFaceLocalDemo {
  static func makeProfile(userId: String) -> MagicFaceCompatibilityEngine.FaceProfile {
    let metrics = MagicFaceCompatibilityEngine.FaceMetrics(
      faceRatio: 2.106060606060606,
      jawAngle: 106.94228926602968,
      courtRatios: [0.5107913669064749, 0.2014388489208633, 0.28776978417266186],
      eyeSegmentRatios: [0.15, 0.2, 0.3, 0.2, 0.15],
      templeCheekJaw: [1.1, 1.0, 0.9],
      browSlope: 0,
      eyeWidthRatio: 0.18181818181818182,
      philtrumRatio: 0.04316546762589938,
      lipThicknessRatio: 0.043165467625899075,
      innerEyeDistanceRatio: 0.27272727272727293,
      browEyeDistanceRatio: 0.07194244604316546,
      faceShapeName: "长脸",
      activeTraits: [],
      noseProminence: 0.04
    )
    return MagicFaceCompatibilityEngine.FaceProfile(
      userId: userId,
      metrics: metrics,
      dimensions: MagicFaceCompatibilityEngine.classifyDimensions(metrics: metrics),
      source: "demo"
    )
  }

  /// 与 `makeProfile` 特征互补，用于同一手机连拍时的本地兜底分析。
  static func makePartnerProfile(userId: String) -> MagicFaceCompatibilityEngine.FaceProfile {
    let metrics = MagicFaceCompatibilityEngine.FaceMetrics(
      faceRatio: 0.92,
      jawAngle: 138,
      courtRatios: [0.36, 0.34, 0.30],
      eyeSegmentRatios: [0.18, 0.16, 0.32, 0.18, 0.16],
      templeCheekJaw: [1.05, 1.0, 0.82],
      browSlope: 0.02,
      eyeWidthRatio: 0.12,
      philtrumRatio: 0.06,
      lipThicknessRatio: 0.05,
      innerEyeDistanceRatio: 0.24,
      browEyeDistanceRatio: 0.30,
      faceShapeName: "圆脸",
      activeTraits: [],
      noseProminence: 0.02
    )
    return MagicFaceCompatibilityEngine.FaceProfile(
      userId: userId,
      metrics: metrics,
      dimensions: MagicFaceCompatibilityEngine.classifyDimensions(metrics: metrics),
      source: "demo"
    )
  }

  static func localProfile(userId: String, isSelf: Bool) -> MagicFaceCompatibilityEngine.FaceProfile {
    isSelf ? makeProfile(userId: userId) : makePartnerProfile(userId: userId)
  }

  static func registerLocalProfile(
    userId: String,
    isSelf: Bool,
    in store: inout [String: MagicFaceCompatibilityEngine.FaceProfile]
  ) -> String {
    let id = UUID().uuidString
    store[id] = localProfile(userId: userId, isSelf: isSelf)
    return id
  }

  static func match(
    profileAId: String,
    profileBId: String,
    profileA: MagicFaceCompatibilityEngine.FaceProfile,
    profileB: MagicFaceCompatibilityEngine.FaceProfile
  ) -> MagicFaceAPIClient.MatchResponse {
    let result = MagicFaceCompatibilityEngine.computeCompatibility(profileA: profileA, profileB: profileB)
    return MagicFaceAPIClient.MatchResponse(
      id: nil,
      profileAId: profileAId,
      profileBId: profileBId,
      result: MagicFaceAPIClient.CompatibilityResultDTO(
        overallScore: result.overallScore,
        complementScore: result.complementScore,
        resonanceScore: result.resonanceScore,
        anchorScore: result.anchorScore,
        archetype: result.archetype,
        report: MagicFaceAPIClient.CompatibilityReportDTO(
          chemistry: result.report.chemistry,
          energyFlow: result.report.energyFlow,
          goldenMoments: result.report.goldenMoments,
          stormMoments: result.report.stormMoments,
          advice: result.report.advice
        )
      )
    )
  }
}
