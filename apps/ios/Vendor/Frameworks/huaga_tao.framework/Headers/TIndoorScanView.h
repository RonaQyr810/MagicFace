
#ifndef TIndoorScanView_h
#define TIndoorScanView_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"
#import "TView.h"

/**
 * TIndoorScanView - Specialized view for large indoor LiDAR scanning
 *
 * Features:
 * - Wireframe overlay showing triangle structure
 * - Invalid/hole region highlighting (red by default)
 * - Smooth confidence-based blending
 * - Optimized for large meshes
 *
 * This view provides a professional-looking visualization for indoor
 * LiDAR scanning, showing scanned regions with a light mesh and wireframe,
 * while highlighting unscanned holes in red.
 */
EXPORT @interface TIndoorScanView : TView

- (instancetype _Nonnull) init NS_UNAVAILABLE;
- (instancetype _Nonnull) initWithClosure:(TContext* _Nullable(^ _Nonnull)(void))getContext;

/// Update mesh from context
- (void) UpdateMeshFromContext:(TContext* _Nonnull)context
    NS_SWIFT_NAME(updateMesh(from:));

// MARK: - Wireframe Settings

/// Enable/disable wireframe overlay
- (void) SetWireframeEnabled:(BOOL)enabled;
- (BOOL) GetWireframeEnabled;

/// Set wireframe color (r, g, b, a in 0-1 range)
- (void) SetWireframeColorWithRed:(float)red green:(float)green blue:(float)blue alpha:(float)alpha;

/// Set wireframe line width
- (void) SetWireframeWidth:(float)width;

// MARK: - Invalid Region (Holes) Settings

/// Set invalid/hole region color (red by default)
- (void) SetInvalidColorWithRed:(float)red green:(float)green blue:(float)blue alpha:(float)alpha;

/// Set confidence threshold (0-1). Regions below this are marked as invalid/holes.
- (void) SetConfidenceThreshold:(float)threshold;

/// Enable/disable invalid region highlighting
- (void) SetInvalidRegionEnabled:(BOOL)enabled;
- (BOOL) GetInvalidRegionEnabled;

// MARK: - Color Settings

typedef NS_ENUM(NSInteger, TIndoorScanViewColorMode) {
  TIndoorScanViewColorModeUniform = 0,     /// Solid color
  TIndoorScanViewColorModeVertexColor = 1, /// Per-vertex color
  TIndoorScanViewColorModeTexture = 2,     /// Texture mapped
};

/// Set color mode (uniform, vertex color, or texture)
- (void) SetColorMode:(TIndoorScanViewColorMode)mode;
- (TIndoorScanViewColorMode) GetColorMode;

/// Set uniform color (used when color mode is Uniform)
- (void) SetUniformColorWithRed:(float)red green:(float)green blue:(float)blue alpha:(float)alpha;

// MARK: - Lighting Settings

/// Enable/disable diffuse lighting
- (void) SetDiffuseEnabled:(BOOL)enabled;

/// Enable/disable specular lighting
- (void) SetSpecularEnabled:(BOOL)enabled;

/// Set light direction
- (void) SetLightDirection:(simd_float3)direction;

/// Set shininess for specular lighting
- (void) SetShininess:(float)shininess;

/// Match C++ \c gui::WireframeMeshView::RedWaxTriWireframePreset (bright teal + gray-blue edges + markers).
- (void) ApplyRedWaxTriWireframePreset;

/// Gray diffuse fill + cyan edge lines; invalid regions off (face / generic preview).
- (void) ApplyNeutralTriangleWireframePreviewStyle;

// MARK: - Confidence Data

/// Set per-vertex confidence data (0.0 = invalid/hole, 1.0 = valid/scanned)
/// The array length should match the number of vertices in the mesh.
/// If not set, all vertices default to confidence = 1.0 (valid)
- (void) SetConfidenceData:(NSArray<NSNumber*>* _Nonnull)confidence;

@end

#endif /* TIndoorScanView_h */

