
#ifndef TVideoGrabber_h
#define TVideoGrabber_h

#define EXPORT __attribute__((visibility("default")))

#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>

#import "TVideoGrabberUtils.h"

EXPORT @protocol TVideoGrabberDelegate <NSObject>
@required
- (void) OnCameraDataAvailable:(CVPixelBufferRef _Nullable) imageBuffer depthBuffer:(CVPixelBufferRef _Nullable) depthBuffer intrinsic:(simd_float3x3)intrinsic;
@optional
/// When depth is present, depthIntrinsic (depth camera intrinsics) and depth size can be passed for correct scale.
- (void) OnCameraDataAvailable:(CVPixelBufferRef _Nullable) imageBuffer depthBuffer:(CVPixelBufferRef _Nullable) depthBuffer intrinsic:(simd_float3x3)intrinsic depthIntrinsic:(const simd_float3x3 * _Nullable)depthIntrinsic depthWidth:(int)depthWidth depthHeight:(int)depthHeight;
@end

EXPORT @interface TVideoGrabber : NSObject <AVCaptureDataOutputSynchronizerDelegate>

@property (nonatomic, weak) IBOutlet id<TVideoGrabberDelegate> _Nullable delegate;

- (instancetype _Nonnull) init;

// Only use the functions without callback if camera authorization is handled externally.
- (bool) OpenCamera:(TPhysicalCamera)camera depth:(bool)withDepth resolution:(TResolution)resolution;
- (bool) OpenCamera:(TPhysicalCamera)camera lens:(TLens)lens depth:(bool)withDepth resolution:(TResolution)resolution;
// Ask for authorization and call onCompletion once the camera is opened or authorization is declined.
- (bool) OpenCamera:(TPhysicalCamera)camera lens:(TLens)lens depth:(bool)withDepth resolution:(TResolution)resolution lowISOMode:(bool)lowISOMode onCompletion:(void(^ _Nonnull)(bool))onCompletion;
- (void) CloseCamera;

- (void) startPreview;
- (void) stopPreview;

- (TPhysicalCamera) GetActiveCamera;
- (TLens) GetActiveLens;
- (bool) IsDepthActive;
- (TResolution) GetResolution;
- (uint32_t) GetResolutionWidth;
- (uint32_t) GetResolutionHeight;
- (void) ToggleFlashlight;
- (void) SetFlashlight:(bool)status;

- (bool) IsCameraAdjusting;
- (void) LockCameraAdjustment;
- (void) UnlockCameraAdjustment;

- (void) FocusLockOnPoint:(CGPoint)lockPoint;

- (bool) IsLowISOModeSupported;

- (BOOL) attachPhotoOutputIfNeeded;
/// One `AVCapturePhotoOutput` capture on the grabber session. Invoke from main queue.
/// Completion runs on AVFoundation queues. If `pixelBuffer` is non-null, it is retained; caller CFReleases once.
- (void) captureKeyframePhotoWithCompletion:(void (^)(CVPixelBufferRef _Nullable pixelBuffer,
                                                       simd_float3x3 intrinsicK,
                                                       BOOL hasIntrinsicsK,
                                                       NSError* _Nullable error))completion
    NS_SWIFT_NAME(captureKeyframePhoto(completion:));

@end

#endif /* TVideoGrabber_h */
