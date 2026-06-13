
#ifndef TTrackerArKit_h
#define TTrackerArKit_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"
#import "TTrackerInterface.h"
#import "TVideoGrabber.h"
#import <AVFoundation/AVFoundation.h>
#import <simd/simd.h>

EXPORT @interface TTrackerArKit : TTrackerInterface

@property (nonatomic, weak) IBOutlet id <TVideoGrabberDelegate> _Nullable delegate;

- (instancetype _Nonnull) init;

+ (NSString* _Nonnull) GetDefaultOptionsAsJSONString;
- (NSString* _Nonnull) GetOptionsAsJSONString;

- (bool) InitializeWithJSONOptions:(NSString* _Nonnull)options context:(TContext* _Nonnull)context useIMU:(bool)useIMU;
- (void) SetKeyframeEllipseMask:(float)relativeWidth relativeHeight:(float)relativeHeight;
- (void) SetKeyframeMask:(UIImage* _Nullable)maskImage;
- (void) SetTrackingEllipseMask:(float)relativeWidth relativeHeight:(float)relativeHeight;
- (void) SetTrackingMask:(UIImage* _Nullable)maskImage;

- (void) ProcessFrame:(CVImageBufferRef _Nonnull) imageBuffer depthBuffer:(CVImageBufferRef _Nullable)depthBuffer intrinsic:(simd_float3x3)intrinsic;

+ (bool) HasDepthSensor;
- (void) StartPreview;
- (void) StopPreview;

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

#endif /* TTrackerArKit_h */
