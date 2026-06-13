
#ifndef TContextUtils_h
#define TContextUtils_h

#define EXPORT __attribute__((visibility("default")))

#import <Foundation/Foundation.h>
#import "TContext.h"

EXPORT @interface TContextUtils : NSObject

- (instancetype _Nonnull) init NS_UNAVAILABLE;

+ (bool) GenerateModelToContext:(TContext* _Nonnull)context;

+ (void) ScaleWithFactor:(float)factor context:(TContext* _Nonnull)context;

@end

#endif /* TContextUtils_h */
