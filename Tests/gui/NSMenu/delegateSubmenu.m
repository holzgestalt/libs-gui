/* As on macOS, an item whose submenu is filled by its delegate when it
   opens, as TextMate's Bundles menu fills its bundles' menus, is enabled
   while that submenu is still empty: it could not be opened otherwise.
   An empty submenu without such a delegate stays disabled. */
#include "Testing.h"
#import <AppKit/AppKit.h>

@interface Filler : NSObject
@end
@implementation Filler
- (void) menuNeedsUpdate: (NSMenu *)menu
{
  [menu removeAllItems];
  [menu addItemWithTitle: @"Run" action: @selector(run:) keyEquivalent: @""];
}
- (void) run: (id)sender
{
}
@end

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSMenu delegate submenu")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMenu *menu = [[[NSMenu alloc] initWithTitle: @"Bundles"] autorelease];
  Filler *filler = [[Filler new] autorelease];
  NSMenu *filled = [[[NSMenu alloc] initWithTitle: @"C"] autorelease];
  NSMenu *empty = [[[NSMenu alloc] initWithTitle: @"Empty"] autorelease];
  NSMenuItem *filledItem = [menu addItemWithTitle: @"C" action: NULL keyEquivalent: @""];
  NSMenuItem *emptyItem = [menu addItemWithTitle: @"Empty" action: NULL keyEquivalent: @""];

  [filledItem setSubmenu: filled];
  [filled setDelegate: filler];
  [emptyItem setSubmenu: empty];
  [menu update];

  PASS([filled numberOfItems] == 0, "the delegate hasn't filled the submenu yet");
  PASS([filledItem isEnabled], "an item whose delegate fills its submenu is enabled");
  PASS(![emptyItem isEnabled], "an item with an empty submenu is disabled");

  END_SET("NSMenu delegate submenu")

  DESTROY(arp);
  return 0;
}
