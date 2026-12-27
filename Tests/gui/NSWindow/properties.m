/* NSWindow's represented URL, animation behavior, separator style, style
   changes, workspace and tabbing. */
#include "Testing.h"
#import <AppKit/AppKit.h>

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSWindow properties")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(100, 100, 200, 100)
              styleMask: NSWindowStyleMaskBorderless
                backing: NSBackingStoreBuffered
                  defer: NO]);
  NSURL *url = [NSURL fileURLWithPath: @"/tmp/notes.txt"];
  NSRect content = [window contentRectForFrameRect: [window frame]];

  [window setReleasedWhenClosed: NO];
  [window setRepresentedURL: url];
  PASS_EQUAL([window representedURL], url, "a window keeps its URL");
  PASS_EQUAL([window representedFilename], @"/tmp/notes.txt",
    "a file URL is the represented filename");

  PASS([window animationBehavior] == NSWindowAnimationBehaviorDefault,
    "a window animates the default way");
  [window setAnimationBehavior: NSWindowAnimationBehaviorAlertPanel];
  PASS([window animationBehavior] == NSWindowAnimationBehaviorAlertPanel,
    "it keeps the animation it is given");

  PASS([window titlebarSeparatorStyle] == NSTitlebarSeparatorStyleAutomatic,
    "a window's title bar separator is automatic");
  [window setTitlebarSeparatorStyle: NSTitlebarSeparatorStyleNone];
  PASS([window titlebarSeparatorStyle] == NSTitlebarSeparatorStyleNone,
    "it keeps the separator style it is given");

  PASS([window isOnActiveSpace], "a window is on the active workspace");

  [window setStyleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable];
  PASS([window styleMask] == (NSWindowStyleMaskTitled | NSWindowStyleMaskClosable),
    "a window's style can be changed");
  PASS(NSEqualRects([window contentRectForFrameRect: [window frame]], content),
    "the content keeps its place and size");

  PASS([NSWindow allowsAutomaticWindowTabbing],
    "windows are tabbed automatically by default");
  [NSWindow setAllowsAutomaticWindowTabbing: NO];
  PASS(![NSWindow allowsAutomaticWindowTabbing], "unless that is turned off");
  END_SET("NSWindow properties")

  DESTROY(arp);
  return 0;
}
