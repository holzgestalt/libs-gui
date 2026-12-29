/* Panes that have no size yet, as when a split view is made before it has
   a size, share the space once the split view gets one, instead of getting
   NaN sizes from 0/0 proportions (TextMate's bundle editor). */
#include "Testing.h"

#include <math.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSUserDefaults.h>
#include <AppKit/NSApplication.h>
#include <AppKit/NSSplitView.h>

static BOOL
shared(NSSplitView *sv)
{
  NSRect a = [[[sv subviews] objectAtIndex: 0] frame];
  NSRect b = [[[sv subviews] objectAtIndex: 1] frame];

  return isfinite(NSHeight(a)) && isfinite(NSHeight(b))
    && NSHeight(a) > 0 && NSHeight(b) > 0
    && fabs(NSHeight(a) + NSHeight(b) + [sv dividerThickness] - 300) < 1;
}

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSSplitView *sv;

  START_SET("NSSplitView panes without a size")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  sv = AUTORELEASE([[NSSplitView alloc] initWithFrame: NSZeroRect]);
  [sv addSubview: AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect])];
  [sv addSubview: AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect])];
  [sv adjustSubviews];
  [sv setFrame: NSMakeRect(0, 0, 200, 300)];
  [sv adjustSubviews];
  PASS(shared(sv), "panes without a size share the split view's height");

  [[NSUserDefaults standardUserDefaults] setObject:
    [NSDictionary dictionaryWithObject: [NSNumber numberWithDouble: NAN] forKey: @"0"]
    forKey: @"NSSplitView Dividers zeroSizeTest"];
  sv = AUTORELEASE([[NSSplitView alloc] initWithFrame: NSZeroRect]);
  [sv addSubview: AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect])];
  [sv addSubview: AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect])];
  [sv setAutosaveName: @"zeroSizeTest"];
  [sv setFrame: NSMakeRect(0, 0, 200, 300)];
  [sv adjustSubviews];
  PASS(shared(sv), "a saved proportion that isn't a number is not used");
  [[NSUserDefaults standardUserDefaults] removeObjectForKey: @"NSSplitView Dividers zeroSizeTest"];

  END_SET("NSSplitView panes without a size")
  [arp release];
  return 0;
}
