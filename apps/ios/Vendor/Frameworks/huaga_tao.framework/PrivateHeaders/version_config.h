#include <string>

#ifndef TAO_VERSION_CONFIG_H_
#define TAO_VERSION_CONFIG_H_

#define TO_STRING_EXPAND(A) #A
#define TO_STRING(A) TO_STRING_EXPAND(A)

#define VERSION_MAJOR 0
#define VERSION_MINOR 1
#define VERSION_REVISION 29
#define TAO_VERSION_STRING TO_STRING(VERSION_MAJOR) "." \
                               TO_STRING(VERSION_MINOR) "." \
                               TO_STRING(VERSION_REVISION)

namespace tao {

static inline std::string GetTaoLibraryVersion() {
  std::string version = "UNKNOWN";
#if defined(VERSION_MAJOR) && defined(VERSION_MINOR) && defined(VERSION_REVISION)
  version = TAO_VERSION_STRING;
#endif
  return version;
}

}  // namespace tao

#endif  // TAO_VERSION_CONFIG_H_
