
#ifndef TMetadata_h
#define TMetadata_h

#define EXPORT __attribute__((visibility("default")))

#import <Foundation/Foundation.h>

EXPORT @interface TMetadata : NSObject

- (void) AddEmail:(NSString* _Nonnull)email;
- (void) AddApkVersion:(NSString* _Nonnull)version;
- (void) AddAppVersion:(NSString* _Nonnull)version;
- (void) AddTaoLibraryVersion;
- (void) AddPackageName:(NSString* _Nonnull)name;
- (void) AddGitHash:(NSString* _Nonnull)hash;
- (void) AddDeviceModelName:(NSString* _Nonnull)modelName;
- (void) AddDateTime:(NSString* _Nonnull)date_time;
- (void) AddPreferences:(NSString* _Nonnull)json_string;
- (void) AddJsonStringWithKey:(NSString* _Nonnull)key jsonString:(NSString* _Nonnull)jsonString;
- (void) Clear;

- (void) AddIsFace:(BOOL)isFace DEPRECATED_ATTRIBUTE;
- (void) AddPartner:(NSString* _Nonnull)partner DEPRECATED_ATTRIBUTE;
@end

#endif /* TMetadata_h */
