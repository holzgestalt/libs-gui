#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSRulerView.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSClipView.h>
#import <AppKit/NSView.h>

/* As on macOS, a scroll view has no rulers until it is given one, so
   showing the rulers of a scroll view given only a vertical one shows only
   that one. */
int
main(int argc, const char **argv)
{
  START_SET("NSScrollView rulers")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      NSScrollView *sv = AUTORELEASE([[NSScrollView alloc]
        initWithFrame: NSMakeRect(0, 0, 200, 100)]);
      NSRulerView *ruler;

      PASS(![sv hasHorizontalRuler], "a new scroll view has no horizontal ruler");
      PASS(![sv hasVerticalRuler], "nor a vertical one");
      PASS(![sv rulersVisible], "and doesn't show rulers");

      ruler = AUTORELEASE([[NSRulerView alloc] initWithScrollView: sv
        orientation: NSVerticalRuler]);
      [sv setHasVerticalRuler: YES];
      [sv setVerticalRulerView: ruler];
      [sv setRulersVisible: YES];
      PASS([ruler superview] == sv, "a vertical ruler it was given is shown");
      PASS([sv horizontalRulerView] == nil
        || [[sv horizontalRulerView] superview] == nil,
        "and no horizontal ruler");
      PASS(NSMinY([[sv contentView] frame]) == 0
        && NSHeight([[sv contentView] frame]) == 100,
        "so the content keeps the scroll view's height");

      [sv setHasHorizontalRuler: YES];
      PASS([[sv horizontalRulerView] superview] == sv,
        "a horizontal ruler is shown once the scroll view has one");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSScrollView rulers")
  return 0;
}
