/* NSMenu's itemArray holds NSMenuItems, as on macOS, so its objects take
   property syntax: menu.itemArray.firstObject.attributedTitle compiles.
   Checked against AppKit.  Creating a menu needs the backend, so the body
   is guarded. */
#import "Testing.h"
#import <Foundation/NSAttributedString.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>

int main(int argc, const char **argv)
{
  START_SET("NSMenu typed itemArray")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMenu *menu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"File"]);
  [menu addItemWithTitle: @"Open" action: NULL keyEquivalent: @""];
  menu.itemArray.firstObject.attributedTitle = AUTORELEASE(
    [[NSAttributedString alloc] initWithString: @"Open…"]);

  PASS_EQUAL(menu.itemArray.firstObject.attributedTitle.string, @"Open…",
    "an item from itemArray takes property syntax");

  END_SET("NSMenu typed itemArray")
  return 0;
}
