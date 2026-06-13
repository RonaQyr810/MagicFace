#ifndef TEventHandlerTrackball_h
#define TEventHandlerTrackball_h

#define EXPORT __attribute__((visibility("default")))

#import "TEventHandler.h"
#import <simd/simd.h>

EXPORT @interface TEventHandlerTrackball : TEventHandler

- (void) Reset;

/// Gallery / offline `HGContext`: reset trackball, frontal preset, then scale view distance (e.g. 0.45–0.55).
- (void) bootstrapOfflineMeshInspectWithScreenOrientation:(int)orientation zoomScale:(double)zoom;

- (simd_float4x4) GetPose;
- (void) SetPose:(simd_float4x4)pose;
/// Orbit center + view; used when follower mirrors leader trackball.
- (void) SetPose:(simd_float4x4)pose center:(simd_float3)center;
- (simd_float3) GetCenter;
- (void) SetCenter:(simd_float3)center;

- (void) SetOrientation:(simd_float3x3)orientation;

/// 相对 `referenceBaselinePose` / `referenceCenter`（通常为扫描完成时的「正面」）重新计算目标视角。
/// 每次都从基准位姿出发，并绕基准正面中的左右检视轴做绝对 orbit，不基于当前 trackball 累加；
/// delta=0 即恢复正面。
- (void) applyInspectYawDelta:(float)deltaYRadians
        referenceBaselinePose:(simd_float4x4)baselinePose
              referenceCenter:(simd_float3)center;

@end

#endif /* TEventHandlerTrackball_h */
