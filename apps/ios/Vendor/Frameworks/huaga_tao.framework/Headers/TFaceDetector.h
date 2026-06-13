#ifndef TFaceDetector_h
#define TFaceDetector_h

#define EXPORT __attribute__((visibility("default")))

#import <AVFoundation/AVFoundation.h>
#import "TContext.h"
#import "TTexturing.h"

typedef NS_ENUM(NSInteger, TFaceDetectorHint) {
  TFaceDetectorHintGood = 0,
  TFaceDetectorHintPlaceInTarget = 1,
  TFaceDetectorHintNearer = 2,
  TFaceDetectorHintFurtherAway = 3,
  TFaceDetectorHintUnknown = 4,
};

EXPORT @interface TFaceDetector : NSObject

- (bool) InitializeWithClassifierPath:(NSString* _Nonnull)classifierPath
                     featureModelPath:(NSString* _Nonnull)featureModelPath
                              context:(TContext* _Nullable)context
                           imageWidth:(int)width imageHeight:(int)height;

- (TFaceDetectorHint) DetectFace:(CVImageBufferRef _Nonnull)imageBuffer
                       orientation:(int)orientation mirrored:(bool)mirrored
                             sizeX:(float)sizeX sizeY:(float)sizeY;

- (TFaceDetectorHint) DetectFace:(CVImageBufferRef _Nonnull)imageBuffer
                       orientation:(int)orientation mirrored:(bool)mirrored
                             sizeX:(float)sizeX sizeY:(float)sizeY
                         tolerance:(float)tolerance;

- (bool) EstimateFace:(CVImageBufferRef _Nonnull)imageBuffer
          orientation:(int)orientation mirrored:(bool)mirrored
             rotation:(simd_float3x3)rotation translation:(simd_float3)translation;

- (bool) HasValidTransformation;

- (bool) GetTransformation:(simd_float3x3* _Nonnull)rotationScale
               translation:(simd_float3* _Nonnull)translation;

- (bool) GetTransformationUnscaled:(simd_float3x3* _Nonnull)rotation
                       translation:(simd_float3* _Nonnull)translation;

- (bool) GetCameraPositionAngles:(simd_float3x3)rotation
                     translation:(simd_float3)translation
                 horizontalAngle:(float* _Nonnull)horizontalAngle
                   verticalAngle:(float* _Nonnull)verticalAngle;

// Sets face specific options for the texturing module if detection was successful.
// Default options otherwise.
- (void) SetFaceOptions:(TTexturing* _Nonnull)texturingModule;

@end

#endif /* TFaceDetector_h */
