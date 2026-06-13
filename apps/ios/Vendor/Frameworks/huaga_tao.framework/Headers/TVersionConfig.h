
#ifndef TVersionConfig_h
#define TVersionConfig_h

#define EXPORT __attribute__((visibility("default")))

#import <Foundation/Foundation.h>

EXPORT @interface TVersionConfig : NSObject

+ (NSString* _Nonnull) GetVersionString;

@end

#endif /* TVersionConfig_h */
