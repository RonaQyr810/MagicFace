
#ifndef TReconstruct_h
#define TReconstruct_h

#define EXPORT __attribute__((visibility("default")))

#import <UIKit/UIKit.h>
#import <GLKit/GLKit.h>

#import "TMetadata.h"

@class GLKModelViewController;
@class TContext;

struct SystemWrapper;

typedef NS_ENUM(NSUInteger, TScanningMode) {
    kScanning,
    kViewing
};

typedef NS_ENUM(NSUInteger, TEventType) {
    TRACKING_PROGRESS,
    KEYFRAME_ADDED,
    MAP_RESET,
    DENSE_PROGRESS,
    MESHING_PROGRESS,
    TEXTURING_PROGRESS
};

EXPORT @protocol TReconstructDelegate <NSObject>

@optional
- (void) OnTaoReady;
- (void) OnTaoLensConverged;
- (void) OnTaoLensFixed;
- (void) OnTaoEvent:(TEventType)eventType arg1:(long)val;

@end

EXPORT @interface TReconstruct : NSObject

@property (nonatomic, assign) IBOutlet id <TReconstructDelegate> _Nullable taoDelegate;

- (instancetype _Nonnull) init;

- (void) initialize:(GLKModelViewController* _Nonnull)viewController;
- (void) InitVisionWithOptions:(NSString* _Nonnull)options isFrontCam:(bool)isFrontCam
                        imageWidth:(int)imageWidth imageHeight:(int)imageHeight
                        trackingWidth:(int)trackingWidth trackingHeight:(int)trackingHeight
                        depthWidth:(int)depthWidth depthHeight:(int)depthHeight;

- (struct SystemWrapper* _Nonnull) GetSystemWrapper;

- (TContext* _Nonnull) GetCurrentContext;

// system setting functions
- (void) SetMode:(TScanningMode)mode;
- (TScanningMode) GetMode;
- (void) SetEnableReconstruction:(bool)State;
- (bool) GetEnableReconstruction;
- (bool) GetUseFaceDetection;
- (void) SetUseFaceDetection:(bool)status;
- (void) SetUseAllKeyframesForDense:(bool)State;
- (void) SetUseEllipse:(bool)status;
- (bool) GetUseEllipse;
- (void) SetEllipseSize:(float)x y:(float)y;

- (bool) GetUseNewStereo;
- (void) SetUseNewStereo:(bool)val;


- (NSString* _Nonnull) GetDefaultTrackerOptionsAsJSONString;
- (NSString* _Nonnull) GetTrackerOptionsAsJSONString;
- (void) SetTrackerOptionsAsJSONString:(NSString* _Nonnull)options;
- (NSString* _Nonnull) GetStereoOptionsAsJSONString;
- (void) SetStereoOptionsAsJSONString:(NSString* _Nonnull)options;
- (NSString* _Nonnull) GetFusionOptionsAsJSONString;
- (void) SetFusionOptionsAsJSONString:(NSString* _Nonnull)options;
- (NSString* _Nonnull) GetMeshingOptionsAsJSONString;
- (void) SetMeshingOptionsAsJSONString:(NSString* _Nonnull)options;
- (NSString* _Nonnull) GetTexturingOptionsAsJSONString;
- (void) SetTexturingOptionsAsJSONString:(NSString* _Nonnull)options;

- (NSString* _Nonnull) GetDefaultStoreOptionsAsJSONString;
- (NSString* _Nonnull) GetDefaultFaceFeatureStoreOptionsAsJSONString;

// system status request functions
- (int)   GetFacePositionCorrectionHint;
- (bool)  GetFaceAngles:(float* _Nonnull)xAngle yAngle:(float* _Nonnull)yAngle;
- (int)   GetTrackingMode;
- (int)   GetTrackerStatus;
- (float) GetDenseProgress;
- (float) GetMeshingProgress;
- (float) GetTexturingProgress;
- (size_t) GetNumDensePoints;

- (void) SetEnableCrashRecovery:(bool)state;
- (bool) GetEnableCrashRecovery;

- (void) StartScan;
- (void) PauseScan;
- (void) ResumeScan;
- (void) ResetScan;
- (void) StartMeshing;

- (void) AddKeyframe;

- (void) PauseProcessing;
- (void) ResumeProcessing;

//- (bool) ScaleLegacyPointCloudWithFactor:(float)factor;

- (bool) StoreToLocalGalleryWithPath:(NSString* _Nonnull) folderPath;
- (TMetadata* _Nonnull) GetMetadata;
- (void) StoreAddSfmModel:(NSString* _Nonnull)jsonStoreOptions containerFilename:(NSString* _Nonnull)filename folderInContainer:(NSString* _Nonnull)folder;
- (void) StoreAddReconstruction:(NSString* _Nonnull)jsonStoreOptions containerFilename:(NSString* _Nonnull)filename folderInContainer:(NSString* _Nonnull)folder;
- (void) StoreAddString:(NSString* _Nonnull)data containerFilename:(NSString* _Nonnull)filename folderInContainer:(NSString* _Nonnull)folder;
- (void) StoreAddFaceFeatures:(NSString* _Nonnull)jsonStoreOptions containerFilename:(NSString* _Nonnull)filename folderInContainer:(NSString* _Nonnull)folder;

  //deprecated, will be removed
- (uint32_t) GetTextureIdY;
- (uint32_t) GetTextureIdUV;
- (void) OnCameraImageAvailable:(CVImageBufferRef _Nonnull) imageBuffer;
- (void) OnCameraImageAvailable:(CVImageBufferRef _Nonnull) imageBuffer depthBuffer:(CVPixelBufferRef _Nullable) depthBuffer;

@end

#endif /* TReconstruct_h */
