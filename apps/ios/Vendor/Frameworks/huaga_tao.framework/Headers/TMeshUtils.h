
#ifndef TMeshUtils_h
#define TMeshUtils_h

#import <UIKit/UIKit.h>
#import "TContext.h"

#define EXPORT __attribute__((visibility("default")))

EXPORT @interface TMeshUtils : NSObject

+ (void) scaleMeshWithFactor:(float)factor context:(TContext* _Nonnull)context;

@end

#endif /* TMeshUtils_h */
