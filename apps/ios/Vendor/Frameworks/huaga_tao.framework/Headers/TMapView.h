
#ifndef TMapView_h
#define TMapView_h

#define EXPORT __attribute__((visibility("default")))

#import "TTrackerInterface.h"
#import "TView.h"

EXPORT @interface TMapView : TView

- (instancetype _Nonnull) init NS_UNAVAILABLE;
- (instancetype _Nonnull) initWithClosure:(TTrackerInterface* _Nullable (^ _Nonnull)(void))getTracker;

- (void) SetPointSize:(float)size;
- (void) SetNormalCulling:(bool)status;
- (void) SetNormalCullingMaxCosAngle:(float)value;

- (void) SetShowMapPoints:(bool)status;
- (void) SetShowCameraAxis:(bool)status;
- (void) SetShowOriginAxis:(bool)status;

@end

#endif /* TMapView_h */
