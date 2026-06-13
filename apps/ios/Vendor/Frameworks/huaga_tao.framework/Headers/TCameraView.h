
#ifndef TCameraView_h
#define TCameraView_h

#define EXPORT __attribute__((visibility("default")))

#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import "TRootView.h"

EXPORT @interface TCameraView : TRootView

- (instancetype _Nonnull) init;

- (void) UpdateTexture:(CVImageBufferRef _Nonnull) imageBuffer;

- (void) SetMirrored:(bool)status;

  //deprecated
- (void) SetUseColorDamping:(bool)status;
  //deprecated
- (void) SetColorDampingFactorWithRed:(float)r green:(float)g blue:(float)b alpha:(float)a;
  //deprecated
- (void) SetUseEllipse:(bool)status;
  //deprecated
- (void) SetEllipseWithSizeX:(float)sizeX sizeY:(float)sizeY centerX:(float)centerX centerY:(float)centerY;

- (void) SetMask:(UIImage* _Nullable)mask;
- (void) EnableMask:(bool)status;

@end

#endif /* TCameraView_h */
