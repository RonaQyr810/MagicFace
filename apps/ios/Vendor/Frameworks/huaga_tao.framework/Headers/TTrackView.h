
#ifndef TTrackView_h
#define TTrackView_h

#define EXPORT __attribute__((visibility("default")))

#import "TTrackerInterface.h"
#import "TRootView.h"

EXPORT @interface TTrackView : TRootView

- (instancetype _Nonnull) init NS_UNAVAILABLE;
- (instancetype _Nonnull) initWithClosure:(TTrackerInterface* _Nullable (^ _Nonnull)(void))getTracker;

- (void) SetMirrored:(bool)status;

- (void) SetShowInitTracks:(bool)status;
- (void) SetShowMapTracks:(bool)status;

- (void) SetPointSize:(float)size;

@end

#endif /* TTrackView_h */
