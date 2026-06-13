
#ifndef TPointCloudFusion_h
#define TPointCloudFusion_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"

EXPORT @interface TPointCloudFusion : NSObject

+ (NSString* _Nonnull) GetDefaultOptionsAsJSONString;
- (NSString* _Nonnull) GetOptionsAsJSONString;

- (bool) InitializeWithJSONOptions:(NSString* _Nonnull)options context:(TContext* _Nonnull)context;

- (void) AddFrame:(int64_t)frame_id;
- (size_t) NumFramesInQueue;
- (bool) IsProcessQueueEmpty;

- (void) Process;
- (void) Reset;
- (void) ReleaseUnusedDataFromModel;
- (void) ReleaseAllHeavyRastersFromModel;

- (void) RegisterKeyframeProcessedCallback:(void (^ _Nonnull)(int64_t))keyframe_processed_cb;

- (float) GetProgress;
- (size_t) GetNumSurfels;

@end

#endif /* TPointCloudFusion_h */
