/* As on macOS, where the property is declared copy, -itemArray returns the
   items as they are when it is asked: a caller that walks them can change
   the menu, as a validation that fills a menu does while TextMate's "Select
   Bundle Item" lists the main menu's items. */
#include "Testing.h"
#import <AppKit/AppKit.h>

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSMenu itemArray copy")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMenu *menu = [[[NSMenu alloc] initWithTitle: @"Window"] autorelease];
  [menu addItemWithTitle: @"Minimize" action: NULL keyEquivalent: @""];
  [menu addItemWithTitle: @"Zoom" action: NULL keyEquivalent: @""];

  NSArray *items = [menu itemArray];
  [menu addItemWithTitle: @"untitled" action: NULL keyEquivalent: @""];
  PASS([items count] == 2, "the items don't change with the menu");
  PASS([[menu itemArray] count] == 3, "the menu has the new item");

  BOOL raised = NO;
  NSUInteger seen = 0;
  NS_DURING
    for (NSMenuItem *item in [menu itemArray])
      {
        seen++;
        if ([[item title] isEqualToString: @"Zoom"])
          [menu removeItemAtIndex: 0];
      }
  NS_HANDLER
    raised = YES;
  NS_ENDHANDLER
  PASS(!raised && seen == 3, "the menu can change while its items are walked");
  PASS([menu numberOfItems] == 2, "the item is removed");

  // The menu's view follows it, though it no longer sees the items change.
  NSMenuView *view = (NSMenuView *)[menu menuRepresentation];
  NSMenuItem *added = [menu addItemWithTitle: @"Bring All to Front"
                                      action: NULL keyEquivalent: @""];
  PASS([[view menuItemCellForItemAtIndex: 2] menuItem] == added,
       "the menu's view has a cell for an item added later");
  [menu removeItemAtIndex: 0];
  PASS([[view menuItemCellForItemAtIndex: 1] menuItem] == added,
       "and drops the cell of a removed item");

  END_SET("NSMenu itemArray copy")

  DESTROY(arp);
  return 0;
}
