#ifndef GLKModelViewController_h
#define GLKModelViewController_h

#define EXPORT __attribute__((visibility("default")))

#import <UIKit/UIKit.h>
#import <GLKit/GLKit.h>
#import <AVFoundation/AVFoundation.h>

#import "TReconstruct.h"
#import "TView.h"

EXPORT @interface GLKModelViewController : GLKViewController

//system display setting functions
- (void) SetDimmCameraImage:(bool)status;
- (bool) GetDimmCameraImage;
- (void) SetShowScaleGrid:(bool)status;
- (bool) GetShowScaleGrid;
- (void) SetShowInitPoints:(bool)status;
- (bool) GetShowInitPoints;
- (void) SetShowMapPoints:(bool)status;
- (bool) GetShowMapPoints;
- (void) SetShowDepthmapView:(bool)status;
- (bool) GetShowDepthmapView;
- (void) SetDenseShadingMode:(int)mode; //0: hidden, 1: colors, 2: shaded, 3: shaded colors
- (int) GetDenseShadingMode;
- (void) SetPreviewMeshShadingMode:(int)mode;
- (void) SetFinalMeshShadingMode:(int)mode;
- (void) SetShowWorldCoordinateSystem:(bool)status;
- (bool) GetShowWorldCoordinateSystem;
- (void) SetShowEllipse:(bool)status;
- (void) SetMask:(UIImage* _Nullable)mask;
- (void) SetEnableMask:(bool)status;

- (int) GetNativeOrientation;
- (void) RequestRender;
- (void) SetReconstruct:(TReconstruct* _Nonnull)reconstruct;
- (void) UpdateCameraTexture:(CVImageBufferRef _Nonnull) imageBuffer;

- (void) AddView:(TView* _Nonnull)view;
- (bool) Pick:(int)x y:(int)y w_x:(float* _Nonnull)w_x w_y:(float* _Nonnull)w_y w_z:(float* _Nonnull)w_z;
- (TView* _Nullable) PickView:(int)x y:(int)y;

- (CGPoint) ConvertLockPoint:(CGPoint)lockPoint mirrored:(BOOL)mirrored;
- (void) FocusAnimationAt:(CGPoint)point sizeMultiplier:(float)sizeMultiplier;
- (void) ViewTapped:(UITapGestureRecognizer* _Nullable)tap;
- (void) FingerPan:(UIPanGestureRecognizer* _Nullable)pan;
- (void) PinchGesture:(UIPinchGestureRecognizer* _Nullable)pinch;
@end

#endif /* GLKModelViewController_h */
