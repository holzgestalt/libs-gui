/* Coverage for NSSplitView subview membership, divider position, and
   holding priorities during frame-managed resizing. */
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSKeyedArchiver.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSView.h>
#include <AppKit/NSSplitView.h>
#include <AppKit/NSSplitViewController.h>
#include <AppKit/NSSplitViewItem.h>
#include <math.h>

int main()
{
  NSSplitView *sv;
  NSView *a, *b;

  START_SET("NSSplitView structure")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      sv = AUTORELEASE([[NSSplitView alloc]
        initWithFrame: NSMakeRect(0, 0, 200, 100)]);
      a = AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 200, 40)]);
      b = AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 200, 40)]);
      [sv addSubview: a];
      [sv addSubview: b];
      [sv adjustSubviews];

      PASS([[sv subviews] count] == 2, "two added subviews are present");
      PASS([sv isSubviewCollapsed: a] == NO,
           "an added subview is not collapsed");
      PASS([sv isSubviewCollapsed: b] == NO,
           "the second added subview is not collapsed");
      PASS([sv minPossiblePositionOfDividerAtIndex: 0] == 0,
           "the minimum position of the first divider is 0");

      PASS([sv holdingPriorityForSubviewAtIndex: 0] == NSLayoutPriorityDefaultLow
        && [sv holdingPriorityForSubviewAtIndex: 1] == NSLayoutPriorityDefaultLow,
        "holding priorities default to NSLayoutPriorityDefaultLow");
      [sv setHoldingPriority: 350 forSubviewAtIndex: 0];
      [sv setHoldingPriority: 400 forSubviewAtIndex: 2];
      PASS([sv holdingPriorityForSubviewAtIndex: 0] == 350,
        "a holding priority round-trips");
      PASS([sv holdingPriorityForSubviewAtIndex: -1] == NSLayoutPriorityDefaultLow
        && [sv holdingPriorityForSubviewAtIndex: 2] == NSLayoutPriorityDefaultLow,
        "out-of-range indices report the default priority");

      CGFloat oldHeightA = NSHeight([a frame]);
      CGFloat oldHeightB = NSHeight([b frame]);
      [sv setFrameSize: NSMakeSize(200, 125)];
      PASS(fabs(NSHeight([a frame]) - oldHeightA) < 1
        && fabs(NSHeight([b frame]) - oldHeightB - 25) < 1,
        "a horizontal split grows the pane with lower holding priority");
      [sv setFrameSize: NSMakeSize(200, 90)];
      PASS(fabs(NSHeight([a frame]) - oldHeightA) < 1
        && fabs(NSHeight([b frame]) - oldHeightB + 10) < 1,
        "a horizontal split shrinks the pane with lower holding priority");

      NSSplitView *decoded = [NSKeyedUnarchiver unarchiveObjectWithData:
        [NSKeyedArchiver archivedDataWithRootObject: sv]];
      PASS([decoded holdingPriorityForSubviewAtIndex: 0] == 350
        && [decoded holdingPriorityForSubviewAtIndex: 1] == NSLayoutPriorityDefaultLow,
        "keyed archives preserve customized holding priorities");

      NSSplitViewController *controller = AUTORELEASE([NSSplitViewController new]);
      NSViewController *content = AUTORELEASE([NSViewController new]);
      [content setView: AUTORELEASE([[NSView alloc] initWithFrame:
        NSMakeRect(0, 0, 100, 100)])];
      NSSplitViewItem *item = [NSSplitViewItem splitViewItemWithViewController: content];
      [item setHoldingPriority: 330];
      [controller addSplitViewItem: item];
      PASS([[controller splitView] holdingPriorityForSubviewAtIndex: 0] == 330,
        "a managed split view reports its item's holding priority");
      [item setHoldingPriority: 375];
      PASS([[controller splitView] holdingPriorityForSubviewAtIndex: 0] == 375,
        "the managed split view reflects changes to the item's holding priority");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSSplitView structure")

  return 0;
}
