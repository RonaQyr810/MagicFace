
#ifndef TRootView_h
#define TRootView_h

#define EXPORT __attribute__((visibility("default")))

#import "TView.h"

typedef NS_ENUM(NSUInteger, TViewAlignment) {
  kBegin,
  kCenter,
  kEnd
};

EXPORT @interface TRootView : TView

- (void) SetAspectRatio:(float)ratio;
- (void) SetHorizontalAlignment:(TViewAlignment)align;
- (void) SetVerticalAlignment:(TViewAlignment)align;

@end

#endif /* TRootView_h */
