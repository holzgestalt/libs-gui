/* The macOS 10.12 alert style names, used with dot syntax.  Checked
   against AppKit. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSAlert.h>

int main(int argc, const char **argv)
{
  START_SET("NSAlert style")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSAlert *alert = AUTORELEASE([[NSAlert alloc] init]);

  PASS(NSAlertStyleWarning == 0 && NSAlertStyleInformational == 1
    && NSAlertStyleCritical == 2, "the styles have AppKit's values");
  PASS(alert.alertStyle == NSAlertStyleWarning, "an alert warns at first");
  alert.alertStyle = NSAlertStyleCritical;
  PASS(alert.alertStyle == NSAlertStyleCritical, "the style can be set");

  END_SET("NSAlert style")
  return 0;
}
