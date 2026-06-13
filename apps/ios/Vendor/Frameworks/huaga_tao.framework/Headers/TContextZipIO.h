
#ifndef TContextZipIO_h
#define TContextZipIO_h

#define EXPORT __attribute__((visibility("default")))

#import "TContext.h"
#import "TMetadata.h"

EXPORT @interface TContextZipIO : NSObject

+ (NSString* _Nonnull) getDefaultStoreOptionsAsJSONString;

+ (bool) AddSfMModelToZip:(NSString* _Nonnull)filename
                subFolder:(NSString* _Nonnull)subFolder
                  context:(TContext* _Nonnull)context
                  options:(NSString* _Nonnull)options
                 password:(NSString* _Nullable)password;

+ (bool) AddPointCloudToZip:(NSString* _Nonnull)filename
                  subFolder:(NSString* _Nonnull)subFolder
                    context:(TContext* _Nonnull)context
                    options:(NSString* _Nonnull)options
                   password:(NSString* _Nullable)password;

+ (bool) AddMeshToZip:(NSString* _Nonnull)filename
            subFolder:(NSString* _Nonnull)subFolder
              context:(TContext* _Nonnull)context
              options:(NSString* _Nonnull)options
             password:(NSString* _Nullable)password;

+ (bool) AddMetaDataToZip:(NSString* _Nonnull)filename
                subFolder:(NSString* _Nonnull)subFolder
                 metadata:(TMetadata* _Nonnull)metadata
                  options:(NSString* _Nonnull)options
                 password:(NSString* _Nullable)password;

+ (bool) AddLogToZip:(NSString* _Nonnull)filename
           subFolder:(NSString* _Nonnull)subFolder
             context:(TContext* _Nonnull)context
             options:(NSString* _Nonnull)options
            password:(NSString* _Nullable)password;

+ (bool) ReadMeshFromZip:(NSString* _Nonnull)filename
               subFolder:(NSString* _Nonnull)subFolder
                 context:(TContext* _Nonnull)context
                password:(NSString* _Nullable)password;

/// 从 zip 读取 `subFolder/model.pb`（失败不致命；旧包可能无 sfm）。
+ (bool) ReadSfMFromZip:(NSString* _Nonnull)filename
             subFolder:(NSString* _Nonnull)subFolder
               context:(TContext* _Nonnull)context
              password:(NSString* _Nullable)password;

/// 将 TContext 中已设置的所有捏脸锚点写入 zip 的 `pinch/anchors.json`。
+ (bool) AddPinchAnchorsToZip:(NSString* _Nonnull)filename
                      context:(TContext* _Nonnull)context
                     password:(NSString* _Nullable)password;

/// 从 zip 的 `pinch/anchors.json` 读取锚点并写入 TContext 内存。
+ (bool) LoadPinchAnchorsFromZip:(NSString* _Nonnull)filename
                         context:(TContext* _Nonnull)context
                        password:(NSString* _Nullable)password;

/// 将锚点写入目录（非 zip）：`folder/pinch/anchors.json`。
+ (bool) SavePinchAnchorsToFolder:(NSString* _Nonnull)folder
                          context:(TContext* _Nonnull)context;

/// 写入完整 pinch 导出：`anchors.json`、`edits.json`、以及每个已编辑区域的
/// `pinch/{region}/mesh/mesh.glb`。
+ (bool) SavePinchExportsToFolder:(NSString* _Nonnull)folder
                          context:(TContext* _Nonnull)context
                   meshFileFormat:(NSString* _Nonnull)meshFileFormat;

/// 将 pinch 目录全部写入 zip（含 anchors、edits、各 region 子目录）。
+ (bool) AddPinchExportsToZip:(NSString* _Nonnull)filename
                      context:(TContext* _Nonnull)context
                     password:(NSString* _Nullable)password
                 meshFileFormat:(NSString* _Nonnull)meshFileFormat;

/// 从目录（非 zip）加载锚点：`folder/pinch/anchors.json`。
+ (bool) LoadPinchAnchorsFromFolder:(NSString* _Nonnull)folder
                            context:(TContext* _Nonnull)context;

@end

#endif /* TContextZipIO_h */
