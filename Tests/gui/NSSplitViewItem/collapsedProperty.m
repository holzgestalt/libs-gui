/* NSSplitViewItem's collapsed and springLoaded are properties with is…
   getters, as on macOS, so item.collapsed can be read with dot syntax.
   Checked against AppKit. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>

int main(int argc, const char **argv)
{
  START_SET("NSSplitViewItem collapsed property")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSViewController *vc = AUTORELEASE([[NSViewController alloc]
    initWithNibName: nil bundle: nil]);
  vc.view = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  NSSplitViewItem *sidebarItem
    = [NSSplitViewItem splitViewItemWithViewController: vc];

  PASS(sidebarItem.collapsed == NO, "is not collapsed at first");
  sidebarItem.collapsed = YES;
  PASS(sidebarItem.collapsed, "collapsed reads back with dot syntax");
  PASS([sidebarItem isCollapsed], "isCollapsed agrees");

  sidebarItem.springLoaded = YES;
  PASS(sidebarItem.springLoaded, "springLoaded reads back with dot syntax");

  END_SET("NSSplitViewItem collapsed property")
  return 0;
}
