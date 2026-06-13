
#ifndef TViewController_h
#define TViewController_h

#define EXPORT __attribute__((visibility("default")))

#import <GLKit/GLKit.h>

#import "TEventHandler.h"
#import "TRootView.h"

EXPORT @protocol TViewDelegate <NSObject>
@optional
- (void) MobileGUIDidLoad;
- (void) MobileGUIDidResize;
- (void) MobileGUIOnDrawFrame;
@end

EXPORT @interface TViewController : GLKViewController

@property (nonatomic, weak) IBOutlet id <TViewDelegate> _Nullable TViewDelegate;

- (void) RequestRender;
- (void) SetAutoRender:(bool)status;

- (void) AddRootView:(TRootView* _Nonnull)view;
- (TView* _Nullable) Pick:(float)x y:(float)y w_x:(float* _Nonnull)w_x w_y:(float* _Nonnull)w_y w_z:(float* _Nonnull)w_z;

- (void) SetOrientationOffset:(int)offset invert:(bool)invert;

  /// Set the OpenGL clear color (background) for the camera view. Default is black (0,0,0,1).
  /// Call before or after view loads; takes effect on next draw.
  - (void) setClearColorWithRed:(float)r green:(float)g blue:(float)b alpha:(float)a;

  //user input functions
  //TODO: in future EventHandler may held by the application and GUI does not
  //know anyything about it, all functions below could be removed
- (void) SetEventHandler:(TEventHandler* _Nonnull)handler;
- (void) TapWithX:(int)x y:(int)y;
- (void) SingleMoveWithX:(int)x y:(int)y;
- (void) DoubleMoveWithX:(int)x y:(int)y;
- (void) PinchWithScale:(double)scale;
- (void) TouchStop;
@end

#endif /* TViewController_h */
