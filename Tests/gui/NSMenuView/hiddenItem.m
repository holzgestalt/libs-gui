/* A hidden menu item takes no room in its menu, can't be hit and doesn't
   show its view.  Laying out a menu needs the backend, so the body is
   guarded. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenuView.h>

int main(int argc, const char **argv)
{
  START_SET("NSMenuView hidden item")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMenu *menu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"M"]);
  NSMenuItem *one = [menu addItemWithTitle: @"One" action: NULL
                             keyEquivalent: @""];
  NSMenuItem *wide = [menu addItemWithTitle:
    @"A title much wider than any other in the menu"
                                     action: NULL keyEquivalent: @""];
  NSMenuItem *three = [menu addItemWithTitle: @"Three" action: NULL
                               keyEquivalent: @""];
  NSMenuView *mv = [menu menuRepresentation];
  NSRect shown;
  NSRect rect;
  NSView *view;

  [mv setHorizontal: NO];
  [mv setNeedsSizing: YES];
  [mv sizeToFit];
  shown = [mv frame];

  [wide setHidden: YES];
  [mv sizeToFit];
  PASS(NSIsEmptyRect([mv rectOfItemAtIndex: 1]),
       "a hidden item has no place in the menu");
  PASS(NSHeight([mv frame]) < NSHeight(shown),
       "the menu is lower without it");
  PASS(NSWidth([mv frame]) < NSWidth(shown),
       "and no wider than its shown items need");
  rect = [mv rectOfItemAtIndex: 0];
  PASS(NSMaxY([mv rectOfItemAtIndex: 2]) == NSMinY(rect)
    || NSMaxY(rect) == NSMinY([mv rectOfItemAtIndex: 2]),
       "the items around it are next to each other");
  rect = [mv rectOfItemAtIndex: 2];
  PASS([mv indexOfItemAtPoint: NSMakePoint(NSMidX(rect), NSMidY(rect))] == 2,
       "the item after it is hit in its place");

  [wide setHidden: NO];
  [mv sizeToFit];
  PASS(NSEqualRects([mv frame], shown), "showing it again restores the menu");

  view = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 40)]);
  [three setView: view];
  [mv setNeedsSizing: YES];
  [mv sizeToFit];
  PASS([view superview] == mv, "the menu shows an item's view");
  [three setHidden: YES];
  [mv sizeToFit];
  PASS([view superview] == nil, "but not that of a hidden item");
  [three setHidden: NO];
  [mv sizeToFit];
  PASS([view superview] == mv, "and shows it again with the item");

  [mv setHorizontal: YES];
  [mv setNeedsSizing: YES];
  [mv sizeToFit];
  [one setHidden: YES];
  [mv sizeToFit];
  PASS(NSIsEmptyRect([mv rectOfItemAtIndex: 0]),
       "a hidden item has no place in a horizontal menu");
  rect = [mv rectOfItemAtIndex: 1];
  PASS([mv indexOfItemAtPoint: NSMakePoint(NSMinX(rect) + 1, NSMidY(rect))]
    == 1, "the next item is hit in its place");

  END_SET("NSMenuView hidden item")

  return 0;
}
