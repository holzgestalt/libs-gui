/* -convertPointFromScreen: and -convertPointToScreen: move a point
   between the screen and the window's coordinates by the window's
   origin, as on macOS.  Checked against AppKit. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>

int main(int argc, const char **argv)
{
  START_SET("NSWindow convertPoint screen")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(100, 200, 300, 150)
	      styleMask: NSBorderlessWindowMask
		backing: NSBackingStoreBuffered
		  defer: YES]);
  NSPoint origin;
  NSPoint p;

  [window setReleasedWhenClosed: NO];
  [window setFrameOrigin: NSMakePoint(100, 200)];
  origin = [window frame].origin;

  p = [window convertPointFromScreen:
    NSMakePoint(origin.x + 10, origin.y + 20)];
  PASS(p.x == 10 && p.y == 20,
    "convertPointFromScreen: subtracts the window's origin");

  p = [window convertPointToScreen: NSMakePoint(10, 20)];
  PASS(p.x == origin.x + 10 && p.y == origin.y + 20,
    "convertPointToScreen: adds the window's origin");

  p = [window convertPointFromScreen:
    [window convertPointToScreen: NSMakePoint(-5, 7.5)]];
  PASS(p.x == -5 && p.y == 7.5, "the conversions are inverse");

  END_SET("NSWindow convertPoint screen")
  return 0;
}
