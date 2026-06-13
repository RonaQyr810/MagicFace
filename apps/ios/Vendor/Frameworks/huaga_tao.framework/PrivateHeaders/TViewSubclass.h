
#ifndef TViewSubclass_h
#define TViewSubclass_h

#import <Foundation/Foundation.h>

#include <memory>
#include "gui/View.h"

//must be implemented in each sub class of TaoView!
@interface TView ()
@property NSMutableArray *childViews;
- (std::shared_ptr<gui::View>) GetPointer;
- (TView *) FindView:(gui::View*)ptr;
@end

#endif /* TViewSubclass_h */
