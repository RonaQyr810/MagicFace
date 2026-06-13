
#ifndef TBoundingBox_h
#define TBoundingBox_h

#define EXPORT __attribute__((visibility("default")))

#import <GLKit/GLKit.h> // simd_x types

EXPORT @interface TBoundingBox : NSObject

- (instancetype _Nonnull) init UNAVAILABLE_ATTRIBUTE;

- (simd_float3) GetDimensions;
- (simd_float3) GetPosition;
- (simd_float3) GetOrientationAsAngleAxis;

@end

#endif /* TBoundingBox_h */
