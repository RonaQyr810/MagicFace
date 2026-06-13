
#ifndef TContextIO_h
#define TContextIO_h

#define EXPORT __attribute__((visibility("default")))

#import <Foundation/Foundation.h>
#import "TContext.h"

EXPORT @interface TContextIO : NSObject

+ (bool) ReadFromFile:(NSString* _Nonnull)filename context:(TContext* _Nonnull)context;
+ (bool) WriteToFile:(NSString* _Nonnull)filename context:(TContext* _Nonnull)context;

+ (bool) WriteReconstruction:(NSString* _Nonnull)folder context:(TContext* _Nonnull)context options:(NSString* _Nullable)options;

@end

#endif /* TContextIO_h */
