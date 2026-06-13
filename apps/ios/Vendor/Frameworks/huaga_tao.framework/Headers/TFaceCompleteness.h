
#ifndef TFaceCompleteness_h
#define TFaceCompleteness_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"
#import <simd/simd.h>

EXPORT @interface TFaceCompleteness : NSObject

- (bool) InitializeWithContext:(TContext* _Nonnull)context;

- (void) UpdateWithRotation:(simd_float3x3)rotation translation:(simd_float3)translation;
- (float) CompletenessOfRegion:(int)region;

@end

#endif /* TFaceCompleteness_h */
