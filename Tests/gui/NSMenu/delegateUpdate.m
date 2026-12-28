/* A menu delegate that changes items in -menuNeedsUpdate:, as menus
   built on demand do, is asked once by -update, and the items it puts in
   are validated once, after it is done. */
#include "Testing.h"
#import <AppKit/AppKit.h>

@interface Builder : NSObject
{
@public
  int asked;
  int validated;
}
@end

@implementation Builder
- (void) menuNeedsUpdate: (NSMenu *)menu
{
  NSMenuItem *item;

  asked++;
  if (asked > 5)
    return;
  [menu removeAllItems];
  item = [menu addItemWithTitle: @"Tab" action: NULL keyEquivalent: @"1"];
  [item setImage: [[[NSImage alloc] initWithSize: NSMakeSize (16, 16)]
    autorelease]];
  [item setToolTip: @"~/tab"];
  [item setState: NSOnState];
  item = [menu addItemWithTitle: @"Other" action: @selector(other:)
                  keyEquivalent: @""];
  [item setTarget: self];
  [item setToolTip: @"~/other"];
  [item setState: NSOffState];
}
- (void) other: (id)sender
{
}
- (BOOL) validateMenuItem: (NSMenuItem *)item
{
  validated++;
  return YES;
}
@end

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSMenu delegate update")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMenu *menu = [[[NSMenu alloc] initWithTitle: @"Tabs"] autorelease];
  Builder *builder = [[Builder new] autorelease];

  [menu setDelegate: builder];
  [menu update];
  PASS(builder->asked == 1, "-update asks the delegate once when it changes items");
  PASS([menu numberOfItems] == 2
    && [[[menu itemAtIndex: 0] title] isEqual: @"Tab"],
    "and the menu has the delegate's items");
  PASS(builder->validated == 1,
    "the items are validated once, after the delegate is done");
  [menu update];
  PASS(builder->asked == 2, "A later -update asks it again");

  END_SET("NSMenu delegate update")

  DESTROY(arp);
  return 0;
}
