/* A window's toolbarStyle is NSWindowToolbarStyleAutomatic until it is
   set, and keeps the style it is set to, as on macOS.  Checked against
   AppKit. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>

int main(int argc, const char **argv)
{
  START_SET("NSWindow toolbarStyle")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 100, 100)
	      styleMask: NSTitledWindowMask
		backing: NSBackingStoreBuffered
		  defer: YES]);

  [window setReleasedWhenClosed: NO];
  PASS(window.toolbarStyle == NSWindowToolbarStyleAutomatic,
    "the style is automatic at first");
  window.toolbarStyle = NSWindowToolbarStyleUnified;
  PASS(window.toolbarStyle == NSWindowToolbarStyleUnified,
    "the unified style is kept");
  window.toolbarStyle = NSWindowToolbarStylePreference;
  PASS(window.toolbarStyle == NSWindowToolbarStylePreference,
    "the preference style is kept");
  PASS(NSWindowToolbarStyleAutomatic == 0 && NSWindowToolbarStyleExpanded == 1
    && NSWindowToolbarStylePreference == 2 && NSWindowToolbarStyleUnified == 3
    && NSWindowToolbarStyleUnifiedCompact == 4,
    "the styles have macOS's values");

  END_SET("NSWindow toolbarStyle")
  return 0;
}
