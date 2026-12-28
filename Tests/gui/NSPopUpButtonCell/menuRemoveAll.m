/* An application may empty a pop-up's menu itself and fill it again, as
   TextMate does with its grammar menu before it opens. The cell doesn't
   retain its selected item: once the menu has removed it, the cell must not
   use it again, as the item may be gone. */
#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSMenu.h>
#include <AppKit/NSMenuItem.h>
#include <AppKit/NSPopUpButtonCell.h>

int
main(int argc, char **argv)
{
  START_SET("NSPopUpButtonCell menu emptied by the application")

  NS_DURING
  {
    [NSApplication sharedApplication];
  }
  NS_HANDLER
  {
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  }
  NS_ENDHANDLER

  {
    NSPopUpButtonCell *c = [[NSPopUpButtonCell alloc] initTextCell: @"" pullsDown: NO];
    NSMenu *menu = [c menu];
    NSMenuItem *item;
    NSAutoreleasePool *pool = [NSAutoreleasePool new];

    [c addItemsWithTitles: [NSArray arrayWithObjects: @"a", @"b", @"c", nil]];
    [c selectItemAtIndex: 1];
    [pool release];

    /* The menu holds the only reference: removing the items frees them. */
    pool = [NSAutoreleasePool new];
    [menu removeAllItems];
    [pool release];
    PASS([c selectedItem] == nil && [c indexOfSelectedItem] == -1,
      "the cell has no selected item once the menu removed it");

    pool = [NSAutoreleasePool new];
    [menu addItemWithTitle: @"x" action: NULL keyEquivalent: @""];
    item = [menu addItemWithTitle: @"y" action: NULL keyEquivalent: @""];
    [c selectItem: item];
    PASS([c selectedItem] == item && [[c titleOfSelectedItem] isEqualToString: @"y"]
      && [item state] == NSOnState,
      "an item of the filled menu can be selected");
    PASS([[menu itemAtIndex: 0] state] == NSOffState,
      "no other item of the filled menu is on");
    [pool release];
    [c release];
  }

  END_SET("NSPopUpButtonCell menu emptied by the application")
  return 0;
}
