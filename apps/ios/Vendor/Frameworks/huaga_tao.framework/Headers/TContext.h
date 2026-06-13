
#ifndef TContext_h
#define TContext_h

#define EXPORT __attribute__((visibility("default")))

#import <CoreVideo/CoreVideo.h>
#import <Foundation/Foundation.h>
#import <simd/simd.h>

EXPORT @interface TContext : NSObject

- (bool) InitializeWithJSONOptions:(NSString* _Nonnull)context_options;
- (void) Reset;

- (NSString* _Nonnull) GetUuid;
- (void) SetUuid:(NSString* _Nonnull)uuid;

+ (NSString* _Nonnull) GenerateUuid;

+ (TContext* _Nullable) LoadFromPath:(NSString* _Nonnull)path;

/// 后置等非 `TTrackerFace` 路径：将 MediaPipe 归一化关键点写入 **model frame 0** 的
/// `EYE_MASK` / `LIP_MASK` / `NOSE_MASK` / `UNDER_EYE_BAG_MASK`（与 `MaybeAddFacialLandmarkRegionMasks` 一致）。
/// `landmarksXYFloat32` 为交错 float32 \[x0,y0,x1,y1,…]，坐标空间须为 `NORMALIZED_IMAGE_COORDINATES`。
- (BOOL) addFacialLandmarkRegionMasksToFrameZeroFromNormalizedLandmarks:(NSData* _Nonnull)landmarksXYFloat32
                                                             imageWidth:(int32_t)imageWidth
                                                            imageHeight:(int32_t)imageHeight;

/// Run nail/finger semantic segmentation on a model frame and attach `NAIL_MASK` + binary `OBJECT_MASK`.
- (BOOL) addNailMasksToFrameFromSegmentation:(int64_t)frameId
                                   modelPath:(NSString* _Nullable)modelPath
    NS_SWIFT_NAME(addNailMasksToFrame(fromSegmentation:modelPath:));

/// Attach RGB nail annotation mask (R=finger, G=nail) to a model frame.
- (BOOL) addNailMasksToFrameFromRgbAnnotation:(int64_t)frameId
                                   rgbData:(NSData* _Nonnull)rgbData
                                     width:(int32_t)width
                                    height:(int32_t)height;

/// Run nail segmentation on a frame, VirtualModel dense back-projection, replace mesh2 for GL preview.
- (BOOL) buildDenseNailSurfaceFromSegmentation:(int64_t)frameId
                                     modelPath:(NSString* _Nullable)modelPath
                                outPointCount:(NSInteger* _Nullable)outPointCount
    NS_SWIFT_NAME(buildDenseNailSurface(fromSegmentation:modelPath:outPointCount:));

// MARK: - Foot sole segmentation & measurement

/// Attach binary foot sole mask (`OBJECT_MASK`) to a model frame. `maskBytes` is 1 byte/pixel grayscale.
- (BOOL) setFootSegmentationMaskForFrame:(int64_t)frameId
                                   width:(int32_t)width
                                  height:(int32_t)height
                               maskBytes:(NSData* _Nonnull)maskBytes
    NS_SWIFT_NAME(setFootSegmentationMask(forFrame:width:height:maskBytes:));

/// Run foot sole 3D segmentation (bbox + trim + remesh) using mask on `frameId`.
- (BOOL) runFootSoleSegmentationAndRemeshForFrame:(int64_t)frameId
    NS_SWIFT_NAME(runFootSoleSegmentationAndRemesh(forFrame:));

/// Measure foot dimensions (meters) from segmented frame mask + depth.
- (BOOL) measureFootDimensionsForFrame:(int64_t)frameId
                    outHeelToToeMeters:(float* _Nonnull)outLength
                    outBallWidthMeters:(float* _Nonnull)outWidth
    NS_SWIFT_NAME(measureFootDimensions(forFrame:outHeelToToeMeters:outBallWidthMeters:));

/// 后置普通扫描：按 `frameId` 用高分辨率 **`CVPixelBuffer`（BGRA）** 覆盖该关键帧的 model BGR 及相机，
/// 供贴图链路读取。**须为 `kCVPixelFormatType_32BGRA`**。
/// `useProvidedIntrinsics && hasIntrinsics` 成立时用 `intrinsicMatrixK`（Apple 校准矩阵）重写内参与尺寸；否则按比例缩放-track 相机到新分辨率。
- (BOOL) upsertKeyframeColorFromPixelBuffer:(CVPixelBufferRef _Nonnull)pixelBuffer
                                    frameId:(int64_t)frameId
                    useProvidedIntrinsics:(BOOL)useProvidedIntrinsics
                          intrinsicMatrixK:(simd_float3x3)intrinsicK
                              hasIntrinsics:(BOOL)hasIntrinsics
    NS_SWIFT_NAME(upsertKeyframeColor(fromPixelBuffer:frameId:useProvidedIntrinsics:intrinsicMatrixK:hasIntrinsics:));

/// 对当前 textured face mesh 做局部鼻尖捏脸（C++ 侧执行）：
/// - 以 `anchorFaceWorldXYZ` 为中心选最近顶点
/// - 仅沿该顶点法线方向位移（非任意方向）
/// - 位移夹紧到 ±2mm，影响半径约 6–12mm（与 Swift 传入一致）
/// - 每次都基于首次保存的 baseline mesh 重算，避免累积漂移
- (BOOL) applyNoseTipPinchDeformationWithAnchorFaceWorldXYZ:(simd_float3)anchorFaceWorldXYZ
                                        displacementMeters:(float)displacementMeters
                                             radiusMeters:(float)radiusMeters;

/// 图库离线捏脸：基于当前网格近似鼻尖锚点（脸局部世界坐标）。
- (simd_float3) approximateOfflineNoseTipAnchor;

/// 人脸扫描：网格化完成后、贴图开始前，对当前 `mesh2` 做解剖锚点裁剪（与 `mesh2_face_cut_cli` 默认策略一致）。
/// `zBackDepth` 对应 `Mesh2FaceCut::Options::z_back_depth`（保留 z 不超过鼻尖后方一定深度）；传入 `NAN` 则使用自动深度（与 Options 默认一致）。
- (BOOL) applyAnatomyFaceCutBeforeTexturingWithZBackDepth:(float)zBackDepth;

// MARK: - Face Pinch Anchors (saved during scan, loaded in gallery)

/// 在内存中存储指定区域的 3D 捏脸锚点（脸局部世界坐标）。
/// region: 0=鼻尖, 9=山根, 3=眼睛, 4=下巴, 5=左眉, 6=右眉, 7=左苹果肌, 8=右苹果肌
- (void) setFacePinchAnchor:(simd_float3)xyz forRegion:(int)region;

/// 读取指定区域的 3D 锚点；若未设置则返回 (0,0,0)。
- (simd_float3) facePinchAnchorForRegion:(int)region;

/// 是否已为指定区域设置锚点。
- (BOOL) hasFacePinchAnchorForRegion:(int)region;

/// 清空所有已设置的锚点。
- (void) clearFacePinchAnchors;

/// 将当前所有锚点序列化为 JSON 字符串，供持久化使用。
- (NSString* _Nonnull) facePinchAnchorsAsJSON;

/// 从 JSON 字符串恢复锚点（图库加载后调用）。
- (BOOL) loadFacePinchAnchorsFromJSON:(NSString* _Nonnull)json;

/// 记录某区域的捏脸位移（米，内收为负）；会基于 baseline 重算预览网格。
- (void) setFacePinchDisplacementMeters:(float)displacementMeters
                                forRegion:(int)region
                             radiusMeters:(float)radiusMeters;

/// 图库离线：按 region 近似 3D 锚点（landmark 反投影或几何启发式）。
- (simd_float3) approximateFacePinchAnchorForRegion:(int)region;

/// 保存 `pinch/`：anchors.json + 每个已编辑区域的 `pinch/{slug}/mesh`。
- (BOOL) saveFacePinchRegionExportsToFolder:(NSString* _Nonnull)folder
                           meshFileFormat:(NSString* _Nonnull)meshFileFormat;

/// 使用 `sfm/model.pb` 内 2D landmark + 深度反投影 + RANSAC Sim3，估计将 **self** 对齐到 `reference` 的 4×4 变换（列向量：`p_ref ≈ T * p_src`）。
/// 需要双方均已通过 `LoadFromPath` / `WriteReconstruction` 加载 `sfm/model.pb`。
- (BOOL) estimateFaceSimilarityTransformToReference:(TContext* _Nonnull)reference
                                   outTransform4x4:(simd_float4x4* _Nonnull)outTransform;

/// 对比报告分区（与 Figma Tab 一致）。
typedef NS_ENUM(NSInteger, TCompareFaceRegion) {
  TCompareFaceRegionEyes = 0,
  TCompareFaceRegionCheek = 1,
  TCompareFaceRegionContour = 2,
};

/// 将 **self**（当前）相对 **reference**（基准）的表面误差着色为 0–`maxErrorMeters` 光谱热力图（`Mesh2Error::SurfaceError`）。
/// `transform`：`p_ref ≈ T * p_self`（与 `estimateFaceSimilarityTransformToReference` 一致）。仅对 `region` 内顶点着色，区外为浅灰。
- (BOOL) applyFaceCompareHeatmapFromReference:(TContext* _Nonnull)reference
                        alignmentTransform4x4:(simd_float4x4)transform
                                     region:(TCompareFaceRegion)region
                             maxErrorMeters:(float)maxErrorMeters
                                  outMeanMm:(float* _Nullable)outMeanMm
                                   outMaxMm:(float* _Nullable)outMaxMm
                                  outRmseMm:(float* _Nullable)outRmseMm;

/// Dijkstra 轮廓折线投影到同一 XY 平面（`z =` 两线平均高度），用于对比可视化。
/// 调用方 `free(*outReferencePoints)` / `free(*outCurrentPoints)`。
/// `outReferencePointCount` / `outCurrentPointCount` 分别为两条折线的点数；调用方 `free` 两个指针数组。
- (BOOL) buildCompareContourXYOverlayFromReference:(TContext* _Nonnull)reference
                           alignmentTransform4x4:(simd_float4x4)transform
                               referencePoints:(simd_float3* _Nullable* _Nonnull)outReferencePoints
                                 currentPoints:(simd_float3* _Nullable* _Nonnull)outCurrentPoints
                            referencePointCount:(NSInteger* _Nonnull)outReferencePointCount
                              currentPointCount:(NSInteger* _Nonnull)outCurrentPointCount;

@end

#endif /* TContext_h */
