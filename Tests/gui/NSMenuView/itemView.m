/* A menu item's view is a subview of the menu, in the item's place, and the
   menu makes room for it.  Laying out a menu needs the backend, so the body is
   guarded. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenuView.h>

int main(int argc, const char **argv)
{
  START_SET("NSMenuItem view")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMenu *menu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"M"]);
  [menu addItemWithTitle: @"One" action: NULL keyEquivalent: @""];
  NSMenuItem *item = AUTORELEASE([[NSMenuItem alloc] initWithTitle: @"View"
                                                            action: NULL
                                                     keyEquivalent: @""]);
  [menu addItem: item];
  NSMenuView *mv = [menu menuRepresentation];
  NSView *view = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 400, 90)]);

  [view setAutoresizingMask: NSViewWidthSizable | NSViewHeightSizable];
  item.view = view;
  PASS(item.view == view, "the item keeps its view");

  [mv setNeedsSizing: YES];
  [mv sizeToFit];
  NSRect menuFrame = [mv frame];
  NSRect rect = [mv rectOfItemAtIndex: 1];

  PASS([view superview] == mv, "the menu shows the view");
  PASS(rect.size.height == 90.0 && rect.size.width >= 400.0,
       "the menu makes room for the view");
  PASS(NSEqualPoints([view frame].origin, rect.origin),
       "the view is in the item's place");

  [mv setNeedsSizing: YES];
  [mv sizeToFit];
  PASS(NSEqualRects([mv frame], menuFrame), "the menu keeps its size");

  NSMenuItem *copy = AUTORELEASE([item copy]);
  PASS(copy.view != nil && copy.view != view, "a copy has its own view");

  [menu removeItem: item];
  PASS([view superview] == nil, "removing the item removes the view");

  END_SET("NSMenuItem view")

  return 0;
}
