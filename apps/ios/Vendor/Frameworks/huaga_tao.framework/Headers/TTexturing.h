
#ifndef TTexturing_h
#define TTexturing_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"

EXPORT @interface TTexturing : NSObject

+ (NSString* _Nonnull) GetDefaultOptionsAsJSONString;
- (NSString* _Nonnull) GetOptionsAsJSONString;

- (bool) InitializeWithJSONOptions:(NSString* _Nonnull)options context:(TContext* _Nonnull)context;
- (void) RegisterOnProgressCallback:(void (^ _Nonnull)())on_progress_cb;

- (void) Process;
- (void) Reset;

- (float) GetProgress;

@end

#endif /* TTexturing_h */
