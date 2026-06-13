
#ifndef TVideoGrabberUtils_h
#define TVideoGrabberUtils_h

#define EXPORT __attribute__((visibility("default")))

#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>

typedef NS_ENUM(NSUInteger, TPhysicalCamera) {
  kInvalidCamera,
  kBackFacing,
  kFrontFacing
};

typedef NS_ENUM(NSUInteger, TResolution) {
  kResolutionUnknown,
  kResolution640x480,
  kResolution1280x720,
  kResolution1920x1080,
  kResolution3840x2160
};

typedef NS_ENUM(NSUInteger, TLens) {
  kUnknown,
  kWide,
  kTele,
  kUltraWide
};

EXPORT @interface TVideoGrabberUtils : NSObject

+ (void) HandleCameraAuthorizationWithClosure:(void(^ _Nonnull)(bool))userGrantedAccess;

+ (NSArray<NSNumber*>* _Nonnull) GetLensesOfCamera:(TPhysicalCamera)camera;
+ (NSArray<NSNumber*>* _Nonnull) GetDepthLensesOfCamera:(TPhysicalCamera)camera;
+ (NSArray<NSNumber*>* _Nonnull) GetResolutionsOfCamera:(TPhysicalCamera)camera depth:(bool)withDepth lens:(TLens)lens;

// Internal utility functions, do not use.
+ (AVCaptureDevice* _Nullable) GetDevice:(TPhysicalCamera)camera depth:(bool)withDepth lens:(TLens)lens;

@end

#endif /* TVideoGrabberUtils_h */
