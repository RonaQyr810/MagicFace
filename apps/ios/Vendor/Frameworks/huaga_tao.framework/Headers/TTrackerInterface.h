
#ifndef TTrackerInterface_h
#define TTrackerInterface_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"
#import <AVFoundation/AVFoundation.h>
#import <simd/simd.h>

EXPORT @interface TTrackerInterface : NSObject

typedef NS_ENUM(NSInteger, ScanDirection) {
  UNKNOWN = 0,
  LEFT = 1,
  RIGHT = 2
};

typedef NS_ENUM(NSInteger, TTrackerStatus) {
  TTrackerStatusGood = 0,
  TTrackerStatusWeak = 1,
  TTrackerStatusLost = 2
};

- (instancetype _Nonnull) init NS_UNAVAILABLE;

+ (NSString* _Nonnull) GetDefaultOptionsAsJSONString;
- (bool) InitializeWithJSONOptions:(NSString* _Nonnull)options context:(TContext* _Nonnull)context useIMU:(bool)useIMU;
- (void) SetKeyframeEllipseMask:(float)relativeWidth relativeHeight:(float)relativeHeight;
- (void) SetKeyframeMask:(UIImage* _Nullable)maskImage;
- (void) SetTrackingEllipseMask:(float)relativeWidth relativeHeight:(float)relativeHeight;
- (void) SetTrackingMask:(UIImage* _Nullable)maskImage;

- (void) ProcessFrame:(CVImageBufferRef _Nonnull)imageBuffer depthBuffer:(CVImageBufferRef _Nullable)depthBuffer intrinsic:(simd_float3x3)intrinsic;
/// When depth is present, pass depth camera intrinsics (pixel units) and depth size for correct scale.
- (void) ProcessFrame:(CVImageBufferRef _Nonnull)imageBuffer depthBuffer:(CVImageBufferRef _Nullable)depthBuffer intrinsic:(simd_float3x3)intrinsic depthIntrinsic:(const simd_float3x3 * _Nullable)depthIntrinsic depthWidth:(int)depthWidth depthHeight:(int)depthHeight;

- (void) RegisterKeyframeAddedCallback:(void (^ _Nonnull)(int64_t))keyframe_added_cb;

- (simd_float4x4) GetCurrentPose;
- (simd_float3x3) GetCurrentOrientation;
- (simd_float3) GetCurrentTranslation;
- (ScanDirection) GetCurrentDirection;

- (NSArray<NSNumber*>* _Nonnull) GetFrameIds;
- (simd_float4x4) GetPoseOfFrameId:(int64_t)frameId;

- (bool) IsMapInitialized;
- (TTrackerStatus) GetTrackingStatus;

@end

#endif /* TTrackerInterface_h */
