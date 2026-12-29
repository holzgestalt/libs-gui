/* As in AppKit, bind:toObject:withKeyPath:options: binds a key that the
   receiver does not expose as a binding, as long as key-value coding can
   set it: an array controller's content, which TextMate binds, or a
   property of an application's own class. A key that cannot be set is
   still not bound. */
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSArray.h>
#include <Foundation/NSDictionary.h>
#include <Foundation/NSString.h>

#include <AppKit/NSArrayController.h>
#include <AppKit/NSKeyValueBinding.h>

@interface Model : NSObject
{
  NSArray *items;
  NSString *name;
}
@property (retain) NSArray *items;
@property (retain) NSString *name;
@end

@implementation Model
@synthesize items, name;
- (void) dealloc
{
  [items release];
  [name release];
  [super dealloc];
}
@end

@interface Field : NSObject
{
  NSString *_title;
}
@property (copy) NSString *title;
@end

@implementation Field
@synthesize title = _title;
- (NSString *) readOnly
{
  return @"fixed";
}
- (void) dealloc
{
  [_title release];
  [super dealloc];
}
@end

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];

  START_SET("unexposed bindings")
  Model *model = [[Model new] autorelease];
  NSArrayController *ac = [[[NSArrayController alloc] init] autorelease];
  Field *field = [[Field new] autorelease];

  model.items = [NSArray arrayWithObjects: @"b", @"a", nil];
  [ac bind: NSContentBinding toObject: model withKeyPath: @"items"
    options: nil];
  PASS([[ac content] count] == 2,
       "an array controller's content binding takes the bound array");
  PASS([[ac arrangedObjects] count] == 2,
       "the bound content is arranged");
  PASS([ac infoForBinding: NSContentBinding] != nil,
       "the content binding is recorded");

  model.items = [NSArray arrayWithObjects: @"c", @"b", @"a", nil];
  PASS([[ac arrangedObjects] count] == 3,
       "a change of the bound array updates the content");

  model.name = @"first";
  [field bind: @"title" toObject: model withKeyPath: @"name" options: nil];
  PASS([field.title isEqual: @"first"],
       "a property of an application class binds");
  model.name = @"second";
  PASS([field.title isEqual: @"second"],
       "the bound property follows the model");

  [field bind: @"readOnly" toObject: model withKeyPath: @"name" options: nil];
  PASS([field infoForBinding: @"readOnly"] == nil,
       "a key that cannot be set is not bound");
  [field bind: @"missing" toObject: model withKeyPath: @"name" options: nil];
  PASS([field infoForBinding: @"missing"] == nil,
       "an undefined key is not bound");

  [ac unbind: NSContentBinding];
  [field unbind: @"title"];
  END_SET("unexposed bindings")

  [arp release];
  return 0;
}
