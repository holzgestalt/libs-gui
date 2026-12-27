/* A wrapping text field's intrinsic size wraps at preferredMaxLayoutWidth;
   single line mode is its cell's. */
#include "Testing.h"
#import <AppKit/AppKit.h>

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSTextField layout width")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSTextField *field = AUTORELEASE([[NSTextField alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 20)]);
  NSSize line;
  NSSize wrapped;

  [field setStringValue:
    @"A label with enough words in it to need several lines at 80 points"];
  [[field cell] setWraps: YES];
  line = [field intrinsicContentSize];
  PASS([field preferredMaxLayoutWidth] == 0, "there is no width by default");
  [field setPreferredMaxLayoutWidth: 80];
  wrapped = [field intrinsicContentSize];
  PASS(wrapped.width == 80, "the field is no wider than its layout width");
  PASS(wrapped.height > line.height * 2, "its text wraps onto more lines");

  [field setUsesSingleLineMode: YES];
  PASS([field usesSingleLineMode] && [[field cell] usesSingleLineMode],
    "single line mode is the cell's");
  END_SET("NSTextField layout width")

  START_SET("NSEvent scrolling deltas")
  NSEvent *move = [NSEvent mouseEventWithType: NSMouseMoved
                                     location: NSZeroPoint
                                modifierFlags: 0
                                    timestamp: 0
                                 windowNumber: 0
                                      context: nil
                                  eventNumber: 0
                                   clickCount: 0
                                     pressure: 0];
  PASS([move scrollingDeltaX] == [move deltaX]
    && [move scrollingDeltaY] == [move deltaY]
    && ![move hasPreciseScrollingDeltas],
    "scrolling deltas are the wheel's");
  PASS(![NSEvent isSwipeTrackingFromScrollEventsEnabled],
    "scrolling doesn't swipe");
  END_SET("NSEvent scrolling deltas")

  DESTROY(arp);
  return 0;
}
