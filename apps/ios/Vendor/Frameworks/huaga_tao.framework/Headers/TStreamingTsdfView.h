#ifndef TStreamingTsdfView_h
#define TStreamingTsdfView_h

#import <Foundation/Foundation.h>
#import <simd/simd.h>
#import "TView.h"

#define EXPORT __attribute__((visibility("default")))

@class TStreamingTsdf;

/// A TView wrapper for rendering streaming TSDF mesh.
/// This view integrates with the existing OpenGL rendering pipeline.
EXPORT @interface TStreamingTsdfView : TView

/// Initialize with a streaming TSDF instance.
- (instancetype _Nonnull)initWithStreamingTsdf:(TStreamingTsdf * _Nonnull)tsdf;

/// Set wireframe enabled.
- (void)setWireframeEnabled:(BOOL)enabled;

/// Set invalid regions enabled.
- (void)setInvalidRegionsEnabled:(BOOL)enabled;

/// Set wireframe color.
- (void)setWireframeColorWithRed:(float)r green:(float)g blue:(float)b alpha:(float)a;

/// Set invalid color.
- (void)setInvalidColorWithRed:(float)r green:(float)g blue:(float)b alpha:(float)a;

@end

#endif /* TStreamingTsdfView_h */

