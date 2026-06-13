
#ifndef TCameraCalibrationUtils_h
#define TCameraCalibrationUtils_h

#define EXPORT __attribute__((visibility("default")))

#import "TCameraCalibration.h"
#import <AVFoundation/AVFoundation.h>
#import <simd/simd.h>

EXPORT @interface TCameraCalibrationUtils : NSObject

+ (TCameraCalibration* _Nullable) GetOnDeviceCalibration:(CMSampleBufferRef _Nonnull)sampleBuffer cameraId:(int)cameraId;
+ (TCameraCalibration* _Nullable) GetCalibration:(simd_float3x3)intrinsic width:(size_t)width height:(size_t)height cameraId:(int)cameraId;

- (id _Nonnull) init;

@end

#endif /* TCameraCalibrationUtils_h */
