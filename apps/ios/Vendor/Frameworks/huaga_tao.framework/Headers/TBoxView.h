
#ifndef TBoxView_h
#define TBoxView_h

#define EXPORT __attribute__((visibility("default")))

#import "TBoundingBox.h"
#import "TContext.h"
#import "TView.h"

EXPORT @interface TBoxView : TView

- (instancetype _Nonnull) init;
- (void) setFromContext:(TContext * _Nonnull)context;
- (void) setFromBoundingBox:(TBoundingBox * _Nonnull)boundingBox;

@end

#endif /* TBoxView_h */
