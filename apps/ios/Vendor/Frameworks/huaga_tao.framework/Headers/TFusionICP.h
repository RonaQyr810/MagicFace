#import <Foundation/Foundation.h>

@class TContext;

/// Options for Fusion ICP pose correction
@interface TFusionICPOptions : NSObject

/// Enable FPFH-based coarse alignment before ICP refinement (default: YES)
/// This helps when initial pose has large drift (e.g., TrueDepth face scanning)
@property (nonatomic, assign) BOOL enableFPFHCoarseAlignment;

/// FPFH feature radius for coarse alignment in meters (default: 0.03)
/// For face scanning, 0.02-0.05m is recommended
@property (nonatomic, assign) float fpfhFeatureRadius;

/// Minimum number of FPFH matches required (default: 50)
@property (nonatomic, assign) NSUInteger minFPFHMatches;

/// Sub-sampling density ratio (default: 1.0)
@property (nonatomic, assign) float surfelsSubsampleRatio;

/// Maximum translation correction as ratio of median camera distance (default: 0.3)
@property (nonatomic, assign) float maxErrorPercentageTranslation;

/// Maximum rotation correction cosine threshold (default: 0.866 = ~30 degrees)
@property (nonatomic, assign) float cosAngleThresholdOrientation;

/// Minimum number of points required (default: 2000)
@property (nonatomic, assign) NSUInteger minNumPoints;

/// Returns default options (FPFH enabled)
+ (instancetype)defaultOptions;

/// Returns options optimized for TrueDepth face scanning
+ (instancetype)faceScanningOptions;

@end

/// Point cloud fusion ICP for pose correction
///
/// This class provides two-stage pose correction during point cloud fusion:
/// 1. FPFH-based Fast Global Registration for coarse alignment
/// 2. ICP refinement for precise alignment
///
/// Use case: TrueDepth front camera face scanning where visual tracking may drift
/// on low-texture skin surfaces.
@interface TFusionICP : NSObject

/// Initialize with options
- (instancetype)initWithOptions:(TFusionICPOptions *)options;

/// Initialize with default options
- (instancetype)init;

/// Initialize with Tao context
/// Must be called before using other methods
- (BOOL)initializeWithContext:(TContext *)context;

/// Add a frame to the ICP processing queue
- (void)addFrameToQueue:(int64_t)frameId;

/// Process pending frames with ICP correction
/// Should be called after point cloud fusion updates
- (void)process;

/// Check if processing queue is empty
- (BOOL)isProcessingQueueEmpty;

/// Get number of frames in processing queue
- (NSUInteger)numFramesInQueue;

/// Reset internal state
- (void)reset;

@end
