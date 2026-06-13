
#ifndef TMeshView_h
#define TMeshView_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"
#import "TView.h"

typedef NS_ENUM(NSInteger, TMeshViewType) {
  TMeshViewTypeMeshingOutput = 0,
  TMeshViewTypeTexturingOutput = 1,
};

typedef NS_ENUM(NSInteger, TMeshViewRenderType) {
  TMeshViewRenderTypePoints = 0,
  TMeshViewRenderTypeLines = 1,
  TMeshViewRenderTypeTriangles = 2,
};

typedef NS_ENUM(NSInteger, TMeshViewColorType) {
  TMeshViewColorTypeUniformColor = 0,
  TMeshViewColorTypeAttributeColor = 1,
  TMeshViewColorTypeTextureColor = 2,
};

typedef NS_ENUM(NSInteger, TMeshViewShaderType) {
  TMeshViewShaderTypeOff = 0,
  TMeshViewShaderTypeDiffuse = 1,
};

EXPORT @interface TMeshView : TView

- (instancetype _Nonnull) init NS_UNAVAILABLE;
- (instancetype _Nonnull) initWithClosure:(TContext* _Nullable(^ _Nonnull)(void))getContext type:(TMeshViewType)type;

- (void) UpdateMeshFromContext:(TContext* _Nonnull)context
    NS_SWIFT_NAME(updateMesh(from:));

- (void) SetPointSize:(float)size;
- (void) SetLineSize:(float)size;
- (void) SetUniformColorWithRed:(float)red green:(float)green blue:(float)blue alpha:(float)alpha;

- (TMeshViewRenderType) GetRenderType;
- (void) SetRenderType:(TMeshViewRenderType)render_type;
- (TMeshViewColorType) GetColorType;
- (void) SetColorType:(TMeshViewColorType)color_type;
- (TMeshViewShaderType) GetShaderType;
- (void) SetShaderType:(TMeshViewShaderType)shader_type;

/// Teal diagnostic albedo + lights for white-model preview (see \c gui::WireframeMeshView::RedWaxTriWireframePreset).
- (void) ApplyRedWaxUniformDiffuseAppearance;

- (bool) GetAnimmationEnable;
- (void) SetAnimmationEnable:(bool)status;
- (float) GetAnimmationDuration;
- (void) SetAnimmationDuration:(float)duration;
- (float) GetAnimmationWidth;
- (void) SetAnimmationWidth:(float)width;
- (simd_float3) GetAnimmationDirection;
- (void) SetAnimmationDirection:(simd_float3)direction;
- (void) AddViewToDisableAfterAnimation:(TView* _Nonnull)view;
- (void) SetRequestRenderCallback:(void(^ _Nonnull)(void))requestRender;

@end

#endif /* TMeshView_h */
