
#ifndef TCameraCalibration_h
#define TCameraCalibration_h

#define EXPORT __attribute__((visibility("default")))

#import <Foundation/Foundation.h>

EXPORT @interface TCameraCalibration : NSObject

- (instancetype) init:(NSDictionary *)calib isCalibrated:(BOOL)calibrated;
- (NSString*) GetJSONString;
- (BOOL) IsCalibrated;

@end

#endif /* TCameraCalibration_h */
