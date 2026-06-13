
#ifndef TCubeView_h
#define TCubeView_h

#define EXPORT __attribute__((visibility("default")))

#import "TView.h"

typedef NS_ENUM(NSUInteger, TCubeRenderType) {
  kPoints = 1,
  kLines = 2,
  kTriangles = 4
};

EXPORT @interface TCubeView : TView

- (instancetype _Nonnull) init NS_UNAVAILABLE;
- (instancetype) initWithScale:(float)scale w_x:(float)w_x w_y:(float)w_y w_z:(float)w_z;

/// Small shaded sphere for pinch guide dots (radius in mesh/world units).
- (instancetype _Nonnull) initWithSphereRadius:(float)radius w_x:(float)w_x w_y:(float)w_y w_z:(float)w_z;

- (void) SetRenderType:(TCubeRenderType)type;
- (void) SetColor:(float)r green:(float)green blue:(float)blue alpha:(float)alpha;

@end

#endif /* TCubeView_h */
