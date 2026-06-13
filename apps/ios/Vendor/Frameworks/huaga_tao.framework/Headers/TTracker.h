
#ifndef TTracker_h
#define TTracker_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"
#import "TTrackerInterface.h"
#import <AVFoundation/AVFoundation.h>
#import <simd/simd.h>

EXPORT @interface TTracker : TTrackerInterface

- (instancetype _Nonnull) init;

+ (NSString* _Nonnull) GetDefaultOptionsAsJSONString;
- (NSString* _Nonnull) GetOptionsAsJSONString;

- (bool) InitializeWithJSONOptions:(NSString* _Nonnull)options context:(TContext* _Nonnull)context useIMU:(bool)useIMU;
- (void) SetKeyframeEllipseMask:(float)relativeWidth relativeHeight:(float)relativeHeight;
- (void) SetKeyframeMask:(UIImage* _Nullable)maskImage;
- (void) SetTrackingEllipseMask:(float)relativeWidth relativeHeight:(float)relativeHeight;
- (void) SetTrackingMask:(UIImage* _Nullable)maskImage;

- (void) ProcessFrame:(CVImageBufferRef _Nonnull) imageBuffer depthBuffer:(CVImageBufferRef _Nullable)depthBuffer intrinsic:(simd_float3x3)intrinsic;
- (void) ProcessFrame:(CVImageBufferRef _Nonnull) imageBuffer depthBuffer:(CVImageBufferRef _Nullable)depthBuffer intrinsic:(simd_float3x3)intrinsic depthIntrinsic:(const simd_float3x3 * _Nullable)depthIntrinsic depthWidth:(int)depthWidth depthHeight:(int)depthHeight;

- (void) RegisterKeyframeAddedCallback:(void (^ _Nonnull)(int64_t))keyframe_added_cb;

- (simd_float4x4) GetCurrentPose;
- (simd_float3x3) GetCurrentOrientation;
- (simd_float3) GetCurrentTranslation;
- (ScanDirection) GetCurrentDirection;

- (simd_float4x4) GetPoseOfFrameId:(int64_t)frameId;

- (bool) IsMapInitialized;
- (TTrackerStatus) GetTrackingStatus;

@end

#endif /* TTracker_h */
