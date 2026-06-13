#ifndef TTrackballView_h
#define TTrackballView_h

#define EXPORT __attribute__((visibility("default")))

#import <Foundation/Foundation.h>
#import <simd/simd.h>
#import "TRootView.h"
#import "TEventHandlerTrackball.h"

EXPORT @interface TTrackballView : TRootView

- (instancetype) init NS_UNAVAILABLE;
- (instancetype) initWithTrackball:(TEventHandlerTrackball*)handler;
- (instancetype) initWithTrackball:(TEventHandlerTrackball*)handler fov:(float)fov z_near:(float)z_near z_far:(float)z_far;

- (void) SetShowCenterDot:(bool)status;
- (void) SetShowTrackball:(bool)status;

- (void) setCompareContourXYOverlayReferencePoints:(NSArray<NSValue*>* _Nullable)referencePoints
                                   currentPoints:(NSArray<NSValue*>* _Nullable)currentPoints
    NS_SWIFT_NAME(setCompareContourXYOverlay(referencePoints:currentPoints:));
- (void) clearCompareContourXYOverlay
    NS_SWIFT_NAME(clearCompareContourXYOverlay());

@end

#endif /* TTrackballView_h */
