#ifndef TView_h
#define TView_h

#define EXPORT __attribute__((visibility("default")))

#import <Foundation/Foundation.h>
#import <simd/simd.h>

EXPORT @interface TView : NSObject

- (bool) IsVisible;
- (void) SetVisible:(bool)status;
- (void) SetPickable:(bool)status;

- (void) SetTransform:(simd_float4x4)transform;

- (void) SetUseDepthBuffer:(bool)status;
- (void) SetClearDepthBufferBeforeRendering:(bool)status;

- (void) AddView:(TView* _Nonnull)view;

@end

#endif /* TView_h */
