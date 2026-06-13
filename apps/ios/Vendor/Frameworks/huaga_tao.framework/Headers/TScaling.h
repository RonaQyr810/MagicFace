#ifndef TScaling_h
#define TScaling_h

#import <Foundation/Foundation.h>
#import "TContext.h"

#define EXPORT __attribute__((visibility("default")))

EXPORT @interface TScaling : NSObject

- (instancetype _Nonnull) init;

- (bool) InitializeWithJSONOptions:(NSString* _Nonnull)options context:(TContext* _Nonnull)context;

- (float) EstimateScale;

@end

#endif /* TScaling_h */
