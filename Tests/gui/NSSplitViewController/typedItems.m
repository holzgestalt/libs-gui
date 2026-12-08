/* -[NSSplitViewController splitViewItems] is an array of split view
   items, as on macOS, so its elements' properties can be used with dot
   syntax.  This is mostly checked by compiling.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSSplitViewController.h>
#include <AppKit/NSSplitViewItem.h>
#include <AppKit/NSView.h>
#include <AppKit/NSViewController.h>

int
main()
{
  START_SET("NSSplitViewController typed items")

  NSSplitViewController	*svc;
  NSViewController	*vc;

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

  vc = AUTORELEASE([[NSViewController alloc] init]);
  [vc setView: AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)])];
  svc = AUTORELEASE([[NSSplitViewController alloc] init]);
  [svc addSplitViewItem: [NSSplitViewItem sidebarWithViewController: vc]];

  PASS(svc.splitViewItems.firstObject.viewController == vc,
    "the first item's view controller can be read with dot syntax");
  PASS(svc.splitViewItems.lastObject.isCollapsed == NO,
    "and so can the last item's properties");

  END_SET("NSSplitViewController typed items")

  return 0;
}
