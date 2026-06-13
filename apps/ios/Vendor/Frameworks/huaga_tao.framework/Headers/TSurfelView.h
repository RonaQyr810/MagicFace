#ifndef TSurfelView_h
#define TSurfelView_h

#define EXPORT __attribute__((visibility("default")))

#import "TPointCloudFusion.h"
#import "TView.h"

typedef NS_ENUM(NSInteger, TSurfelViewRenderType) {
  TSurfelViewRenderTypeHidden = 0,
  TSurfelViewRenderTypeColor = 1,
  TSurfelViewRenderTypeDiffuse = 2,
  TSurfelViewRenderTypeDiffuseColor = 3,
  /// 老点蓝、与当前批「最新关键帧」同 anchor 的新点绿（见 `gui::SurfelView::StabilityAge`）。
  TSurfelViewRenderTypeStabilityAge = 4,
};

EXPORT @interface TSurfelView : TView

- (instancetype _Nonnull) init NS_UNAVAILABLE;
- (instancetype _Nonnull) initWithClosure:(TPointCloudFusion* _Nullable(^ _Nonnull)(void))getSurfelSource;

- (void) Clear;

- (void) SetPointSize:(float)size;

- (TSurfelViewRenderType) GetRenderType;
- (void) SetRenderType:(TSurfelViewRenderType)render_type;

@end

#endif /* TSurfelView_h */
