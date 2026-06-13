
#ifndef TImageUtils_h
#define TImageUtils_h

#import <UIKit/UIKit.h>

#define EXPORT __attribute__((visibility("default")))

EXPORT @interface TImageUtils : NSObject { }

+ (CGContextRef _Nullable) createRGBA8ContextFromUIImage:(UIImage* _Nonnull)image;
+ (bool) writeBinaryImage:(void* _Nonnull)imageBuffer width:(int)width height:(int)height filename:(NSString* _Nonnull)filename;
+ (bool) writeDepthImage:(void* _Nonnull)depthBuffer width:(int)width height:(int)height filename:(NSString* _Nonnull)filename;
  
@end

#endif /* TImageUtils_h */
