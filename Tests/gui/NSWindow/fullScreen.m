/* A window covers its screen in full screen and gets its frame back after. */
#import <AppKit/AppKit.h>
#import "Testing.h"

@interface FullScreenDelegate : NSObject
{
@public
  NSMutableArray *calls;
}
@end

@implementation FullScreenDelegate
- (id) init { if ((self = [super init])) calls = [NSMutableArray new]; return self; }
- (void) dealloc { [calls release]; [super dealloc]; }
- (void) windowWillEnterFullScreen: (NSNotification*)n { [calls addObject: @"willEnter"]; }
- (void) windowDidEnterFullScreen: (NSNotification*)n { [calls addObject: @"didEnter"]; }
- (void) windowWillExitFullScreen: (NSNotification*)n { [calls addObject: @"willExit"]; }
- (void) windowDidExitFullScreen: (NSNotification*)n { [calls addObject: @"didExit"]; }
@end

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSWindow *window;
  FullScreenDelegate *delegate;
  NSRect frame;

  START_SET("NSWindow full screen")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  window = AUTORELEASE([[NSWindow alloc] initWithContentRect: NSMakeRect(100, 100, 300, 200)
    styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskResizable
    backing: NSBackingStoreBuffered defer: YES]);
  [window setReleasedWhenClosed: NO];
  delegate = AUTORELEASE([FullScreenDelegate new]);
  [window setDelegate: (id)delegate];
  frame = [window frame];

  [window toggleFullScreen: nil];
  PASS(([window styleMask] & NSWindowStyleMaskFullScreen) != 0,
    "a full screen window has the full screen style");
  PASS(NSEqualRects([window frame], [[window screen] ?: [NSScreen mainScreen] frame]),
    "and covers its screen");
  PASS_EQUAL(delegate->calls, ([NSArray arrayWithObjects: @"willEnter", @"didEnter", nil]),
    "its delegate hears it enter full screen");

  [window toggleFullScreen: nil];
  PASS(([window styleMask] & NSWindowStyleMaskFullScreen) == 0
    && ([window styleMask] & NSWindowStyleMaskResizable) != 0,
    "a window out of full screen has its style back");
  PASS(NSEqualRects([window frame], frame), "and its frame");
  PASS_EQUAL(delegate->calls, ([NSArray arrayWithObjects:
    @"willEnter", @"didEnter", @"willExit", @"didExit", nil]),
    "its delegate hears it exit full screen");
  [window setDelegate: nil];
  END_SET("NSWindow full screen")
  [arp release];
  return 0;
}
