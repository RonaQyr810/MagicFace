#ifndef TTrackerFace_h
#define TTrackerFace_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"
#import "TTrackerInterface.h"
#import "TVideoGrabber.h"
#import <AVFoundation/AVFoundation.h>
#import <simd/simd.h>

/// ObjC wrapper around tao::TrackerFace – the static-camera / moving-head
/// face-scanning tracker.
///
/// It uses ARKit ARFaceTrackingConfiguration to obtain per-frame face 6-DoF
/// pose and TrueDepth depth, then feeds them through TrackerFace which
/// expresses keyframes in a head-fixed coordinate system.
EXPORT @interface TTrackerFace : TTrackerInterface

@property (nonatomic, weak) IBOutlet id <TVideoGrabberDelegate> _Nullable delegate;

- (instancetype _Nonnull) init;

+ (NSString* _Nonnull) GetDefaultOptionsAsJSONString;
- (NSString* _Nonnull) GetOptionsAsJSONString;

- (bool) InitializeWithJSONOptions:(NSString* _Nonnull)options
                           context:(TContext* _Nonnull)context
                            useIMU:(bool)useIMU;

/// Per-frame entry when using external ARSession (shared with HGScanController).
/// @param imageBuffer   YUV pixel buffer from camera.
/// @param depthBuffer   TrueDepth depth (Float32).
/// @param intrinsic     3×3 camera intrinsics (pixel units).
/// @param faceTransform 4×4 column-major face transform (ARFaceAnchor.transform).
- (void) ProcessFaceFrame:(CVImageBufferRef _Nonnull)imageBuffer
               depthBuffer:(CVImageBufferRef _Nullable)depthBuffer
                 intrinsic:(simd_float3x3)intrinsic
             faceTransform:(simd_float4x4)faceTransform;

/// landmarkXYFloats: packed float32 x0,y0,x1,y1,… Prefer same timestamps as imageBuffer.
/// coordinateSpace: e.g. @"TRACKING_IMAGE_PIXELS" when xy use depth-aligned tracker proc WxH.
- (void) ProcessFaceFrame:(CVImageBufferRef _Nonnull)imageBuffer
               depthBuffer:(CVImageBufferRef _Nullable)depthBuffer
                 intrinsic:(simd_float3x3)intrinsic
             faceTransform:(simd_float4x4)faceTransform
              landmarkXY:(NSData* _Nullable)landmarkXYFloats
   landmarkCoordinateSpace:(NSString* _Nonnull)coordinateSpace
        landmarkImageWidth:(int32_t)lmW
       landmarkImageHeight:(int32_t)lmH;

- (void) ProcessFrame:(CVImageBufferRef _Nonnull)imageBuffer
           depthBuffer:(CVImageBufferRef _Nullable)depthBuffer
             intrinsic:(simd_float3x3)intrinsic;

- (void) RegisterKeyframeAddedCallback:(void (^ _Nonnull)(int64_t))keyframe_added_cb;

- (simd_float4x4) GetCurrentPose;
- (simd_float3x3) GetCurrentOrientation;
- (simd_float3) GetCurrentTranslation;
- (ScanDirection) GetCurrentDirection;

- (NSArray<NSNumber*>* _Nonnull) GetFrameIds;
- (simd_float4x4) GetPoseOfFrameId:(int64_t)frameId;

/// Start ARFaceTrackingConfiguration session (TrueDepth camera + face anchors).
- (void) StartPreview;
/// Pause the ARSession.
- (void) StopPreview;
/// Enable/disable feeding frames into TrackerFace while preview keeps running.
- (void) SetTrackingEnabled:(bool)enabled;

+ (bool) HasTrueDepthCamera;

/// Lock exposure, focus, and white balance on the ARKit-managed TrueDepth camera.
/// Call when scanning starts to prevent brightness fluctuations across frames.
- (void) LockCameraAdjustment;
/// Restore continuous auto-exposure / auto-focus / auto-white-balance.
- (void) UnlockCameraAdjustment;

/// ARKit 物理相机外参，与 `FaceEstimator::Update` / `TFaceDetector` 约定一致。
- (simd_float3x3) GetPhysicalCameraRotationForFaceEstimator;
- (simd_float3) GetPhysicalCameraTranslationForFaceEstimator;

/// 存储最新一帧的 MediaPipe 人脸关键点，供下一次 ARKit 关键帧创建时写入 Model。
/// 线程安全；每次 ARKit 回调到来后自动消费一次（消费后清空，避免重复写入陈旧数据）。
///
/// @param landmarkXYFloats  packed float32 x0,y0,x1,y1,…（归一化 [0,1] 或像素坐标均可）
/// @param coordinateSpace   坐标空间标识（建议 @"NORMALIZED_IMAGE_COORDINATES"）
/// @param imageWidth        对应 MP 图像宽（归一化时填摄像头缓冲区宽）
/// @param imageHeight       对应 MP 图像高
- (void) SetCurrentMediaPipeLandmarks:(NSData* _Nullable)landmarkXYFloats
                      coordinateSpace:(NSString* _Nonnull)coordinateSpace
                           imageWidth:(int32_t)imageWidth
                          imageHeight:(int32_t)imageHeight;

/// 与 `NORMALIZED_IMAGE_COORDINATES` 首帧对齐：鼻尖 MediaPipe index 1 经 TrueDepth + `T_cam_face` 映射到 TrackerFace 「脸局部」世界坐标，
/// 与稠密网格/轨道球同属 Tao 上下文（供 GL 标点）。
@property (nonatomic, readonly) BOOL noseTipFaceWorldValid;
@property (nonatomic, readonly) simd_float3 noseTipFaceWorldXYZ;

/// 山根 MediaPipe index 6；同上反投影。
@property (nonatomic, readonly) BOOL noseBridgeFaceWorldValid;
@property (nonatomic, readonly) simd_float3 noseBridgeFaceWorldXYZ;

/// 左眉 MediaPipe index 105；右眉 index 334（眉折线中点，同上反投影）。
@property (nonatomic, readonly) BOOL leftEyebrowFaceWorldValid;
@property (nonatomic, readonly) simd_float3 leftEyebrowFaceWorldXYZ;
@property (nonatomic, readonly) BOOL rightEyebrowFaceWorldValid;
@property (nonatomic, readonly) simd_float3 rightEyebrowFaceWorldXYZ;

/// 对比报告苹果肌 mask 质心经 TrueDepth 反投影（脸局部世界坐标）。
@property (nonatomic, readonly) BOOL leftCheekFaceWorldValid;
@property (nonatomic, readonly) simd_float3 leftCheekFaceWorldXYZ;
@property (nonatomic, readonly) BOOL rightCheekFaceWorldValid;
@property (nonatomic, readonly) simd_float3 rightCheekFaceWorldXYZ;

/// 捏脸「眼睛」tab：左右眼球中心（MP 478 虹膜 468/473，否则眼眶轮廓质心）。
@property (nonatomic, readonly) BOOL leftEyePinchFaceWorldValid;
@property (nonatomic, readonly) simd_float3 leftEyePinchFaceWorldXYZ;
@property (nonatomic, readonly) BOOL rightEyePinchFaceWorldValid;
@property (nonatomic, readonly) simd_float3 rightEyePinchFaceWorldXYZ;

/// 捏脸「下巴」tab：MP 152 下巴最低点。
@property (nonatomic, readonly) BOOL chinFaceWorldValid;
@property (nonatomic, readonly) simd_float3 chinFaceWorldXYZ;

/// 直接从 ARKit face anchor transform 提取的头部偏航角（弧度）。
/// 正值 = 用户向右转头；负值 = 用户向左转头；零 = 正视。
/// 此值每帧更新（无需 FaceEstimator 收敛），可用于驱动 UI 引导。
@property (nonatomic, readonly) float faceYaw;

/// 若初始化 JSON 中 `SaveKeyframeColorAtCameraResolution` 为 true 且本 block 已设置，则在每帧产生关键帧时额外回调 **未缩放** 的相机分辨率彩色图
///（与 `CVPixelBuffer` Y 平面同尺寸，通常为 ARKit 4:3 全分辨率）。SFM/Model 内的关键帧仍为与 TrueDepth 对齐的小图，供稠密/融合使用；导出高清请用本回调。
@property (nonatomic, copy) void (^ _Nullable onKeyframeFullResolutionColor)(int64_t frameId, UIImage * _Nonnull fullResolutionColor);

/// 与上类似，但直接提供 **BGRA** `CVPixelBuffer` 与 Y 平面全幅内参（`fxY/fyY/cxY/cyY`），供 `TContext.upsertKeyframeColor` 写回贴图，避免 UIImage 编解码损失。
@property (nonatomic, copy) void (^ _Nullable onKeyframeFullResolutionPixelBuffer)(int64_t frameId, CVPixelBufferRef _Nonnull pixelBuffer, simd_float3x3 intrinsicMatrixK);

- (bool) IsMapInitialized;
- (TTrackerStatus) GetTrackingStatus;

@end

#endif /* TTrackerFace_h */
