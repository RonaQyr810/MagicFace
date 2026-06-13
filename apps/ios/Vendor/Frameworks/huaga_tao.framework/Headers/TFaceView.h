
#ifndef TFaceView_h
#define TFaceView_h

#define EXPORT __attribute__((visibility("default")))

#import "TFaceDetector.h"
#import "TView.h"

EXPORT @interface TFaceView : TView

- (instancetype _Nonnull) init NS_UNAVAILABLE;
- (instancetype _Nonnull) initWithClosure:(TFaceDetector* _Nullable (^ _Nonnull)(void))getDetector;

- (void) SetShowFaceFeatures3D:(bool)status;
- (void) SetShowBoundingBox:(bool)status;

- (void) SetIndices:(TFaceDetector* _Nonnull)detector;

@end

#endif /* TFaceView_h */
