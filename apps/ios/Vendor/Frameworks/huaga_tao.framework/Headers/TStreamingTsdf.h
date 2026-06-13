#ifndef TStreamingTsdf_h
#define TStreamingTsdf_h

#import <Foundation/Foundation.h>
#import <simd/simd.h>

#define EXPORT __attribute__((visibility("default")))

@class TContext;

/// Options for streaming TSDF fusion.
EXPORT @interface TStreamingTsdfOptions : NSObject

/// Size of each voxel in meters (default: 0.02 = 2cm).
@property (nonatomic, assign) float voxelSize;

/// Grid resolution in each dimension (default: 256).
@property (nonatomic, assign) int gridResolutionX;
@property (nonatomic, assign) int gridResolutionY;
@property (nonatomic, assign) int gridResolutionZ;

/// Maximum depth in meters (default: 5.0).
@property (nonatomic, assign) float maxDepth;

/// Minimum depth in meters (default: 0.1).
@property (nonatomic, assign) float minDepth;

/// Truncation distance in voxels (default: 5).
@property (nonatomic, assign) int truncationDistance;

/// Block size in voxels (default: 8).
@property (nonatomic, assign) int blockSize;

/// Enable wireframe overlay (default: YES).
@property (nonatomic, assign) BOOL showWireframe;

/// Wireframe color (RGBA, default: cyan).
@property (nonatomic, assign) simd_float4 wireframeColor;

/// Wireframe line width (default: 1.5).
@property (nonatomic, assign) float wireframeWidth;

/// Show invalid/unscanned regions in red (default: YES).
@property (nonatomic, assign) BOOL showInvalidRegions;

/// Invalid region color (RGBA, default: red).
@property (nonatomic, assign) simd_float4 invalidColor;

/// Get default options.
+ (instancetype _Nonnull)defaultOptions;

@end

/// Statistics about the current scan.
EXPORT @interface TStreamingTsdfStats : NSObject

/// Number of active mesh blocks.
@property (nonatomic, readonly) NSUInteger numBlocks;

/// Total number of triangles.
@property (nonatomic, readonly) NSUInteger numTriangles;

/// Total number of vertices.
@property (nonatomic, readonly) NSUInteger numVertices;

/// Number of blocks pending mesh extraction.
@property (nonatomic, readonly) NSUInteger numDirtyBlocks;

/// Estimated scan coverage percentage.
@property (nonatomic, readonly) float coveragePercentage;

@end

/// Real-time streaming TSDF fusion for LiDAR indoor scanning.
///
/// This class provides real-time 3D reconstruction by:
/// 1. Incrementally integrating depth frames into a TSDF volume
/// 2. Extracting triangle mesh from modified blocks using Marching Cubes
/// 3. Streaming mesh updates to GPU for rendering
///
/// Usage:
/// @code
///   TStreamingTsdf *tsdf = [[TStreamingTsdf alloc] init];
///   [tsdf initializeWithOptions:[TStreamingTsdfOptions defaultOptions]
///                    gridOrigin:simd_make_float3(0, 0, 0)];
///
///   // For each depth frame:
///   [tsdf integrateDepthFrame:depthData
///                       width:width
///                      height:height
///                  cameraPose:pose
///                          fx:fx fy:fy cx:cx cy:cy];
///
///   // In render loop:
///   [tsdf updateGPUBuffers];
///   [tsdf renderWithProjection:projMatrix modelView:mvMatrix];
/// @endcode
///
EXPORT @interface TStreamingTsdf : NSObject

/// Initialize with options.
- (BOOL)initializeWithOptions:(TStreamingTsdfOptions * _Nonnull)options
                   gridOrigin:(simd_float3)origin;

/// Reset the TSDF volume and GPU buffers.
- (void)reset;

/// Check if initialized.
- (BOOL)isInitialized;

/// Integrate a depth frame.
/// @param depth Pointer to depth values (float, in meters).
/// @param width Depth image width.
/// @param height Depth image height.
/// @param cameraPose 4x4 camera-to-world transformation matrix (column-major).
/// @param fx Focal length x.
/// @param fy Focal length y.
/// @param cx Principal point x.
/// @param cy Principal point y.
- (void)integrateDepthFrame:(const float * _Nonnull)depth
                      width:(int)width
                     height:(int)height
                 cameraPose:(simd_float4x4)cameraPose
                         fx:(float)fx
                         fy:(float)fy
                         cx:(float)cx
                         cy:(float)cy;

/// Integrate a depth frame with color.
- (void)integrateDepthFrameWithColor:(const float * _Nonnull)depth
                               color:(const uint8_t * _Nullable)colorBGR
                               width:(int)width
                              height:(int)height
                          cameraPose:(simd_float4x4)cameraPose
                                  fx:(float)fx
                                  fy:(float)fy
                                  cx:(float)cx
                                  cy:(float)cy;

/// Update GPU buffers with latest mesh data.
/// Must be called from the render (GL) thread, once per frame before rendering.
- (void)updateGPUBuffers;

/// Render the streaming mesh.
/// Must be called from the render (GL) thread.
/// @param projection 4x4 projection matrix (column-major).
/// @param modelView 4x4 model-view matrix (column-major).
- (void)renderWithProjection:(simd_float4x4)projection
                   modelView:(simd_float4x4)modelView;

/// Get current scan statistics.
- (TStreamingTsdfStats * _Nonnull)getStats;

/// Set wireframe visibility.
- (void)setWireframeEnabled:(BOOL)enabled;

/// Set invalid region highlighting.
- (void)setInvalidRegionsEnabled:(BOOL)enabled;

/// Set wireframe color.
- (void)setWireframeColorWithRed:(float)r green:(float)g blue:(float)b alpha:(float)a;

/// Set invalid region color.
- (void)setInvalidColorWithRed:(float)r green:(float)g blue:(float)b alpha:(float)a;

/// Get the underlying C++ TaoStreamingTsdf pointer (for internal use only).
- (void* _Nonnull)getCppTsdf;

@end

#endif /* TStreamingTsdf_h */

