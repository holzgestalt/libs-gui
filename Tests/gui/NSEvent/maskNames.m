/* The NSEventMask... names have the values they have on macOS, the same
   as the older NS...Mask names, and NSEventMaskFromType gives them.
   Checked against AppKit. */
#import "Testing.h"
#import <AppKit/NSEvent.h>

int main(int argc, const char **argv)
{
  START_SET("NSEventMask names")

  PASS(NSEventMaskLeftMouseDown == (1ULL << NSEventTypeLeftMouseDown),
    "NSEventMaskLeftMouseDown is the left mouse down bit");
  PASS(NSEventMaskLeftMouseDown == NSEventMaskFromType(NSEventTypeLeftMouseDown),
    "NSEventMaskFromType gives NSEventMaskLeftMouseDown");
  PASS(NSEventMaskKeyDown == (1ULL << 10) && NSEventMaskKeyUp == (1ULL << 11),
    "the key masks have macOS's values");
  PASS(NSEventMaskScrollWheel == (1ULL << 22)
    && NSEventMaskOtherMouseDragged == (1ULL << 27),
    "the scroll and other mouse masks have macOS's values");
  PASS(NSEventMaskMagnify == (1ULL << 30) && NSEventMaskSwipe == (1ULL << 31),
    "the gesture masks have macOS's values");
  PASS(sizeof(NSEventMask) == 8
    && NSEventMaskPressure == (1ULL << 34)
    && NSEventMaskPressure == NSEventMaskFromType(NSEventTypePressure),
    "a mask above bit 31 keeps its value");
  PASS((NSEventMaskAny & NSEventMaskFromType(NSEventTypeLeftMouseDown))
    && (NSEventMaskAny & NSEventMaskFromType(NSEventTypePressure))
    && (NSEventMaskAny & NSEventMaskFromType(NSEventTypeChangeMode)),
    "NSEventMaskAny matches every type");

  {
    NSEventMask m = NSEventMaskLeftMouseDown | NSEventMaskLeftMouseDragged
      | NSEventMaskLeftMouseUp;
    PASS(m == ((1ULL << 1) | (1ULL << 6) | (1ULL << 2)),
      "masks can be combined");
  }

  END_SET("NSEventMask names")
  return 0;
}
