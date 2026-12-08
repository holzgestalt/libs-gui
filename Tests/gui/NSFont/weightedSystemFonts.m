/* +systemFontOfSize:weight: and +monospacedDigitSystemFontOfSize:weight:
   return a system font at the size, as on macOS, heavier for a heavier
   weight.  Checked against AppKit. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSFontManager.h>

int main(int argc, const char **argv)
{
  START_SET("NSFont weighted system fonts")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSFontManager *fm = [NSFontManager sharedFontManager];
  NSFont *regular = [NSFont systemFontOfSize: 13 weight: NSFontWeightRegular];
  NSFont *bold = [NSFont systemFontOfSize: 13 weight: NSFontWeightBold];
  NSFont *digits = [NSFont monospacedDigitSystemFontOfSize: 11
						    weight: NSFontWeightRegular];

  PASS(regular != nil && [regular pointSize] == 13,
    "systemFontOfSize:weight: has the size");
  PASS_EQUAL([regular familyName], [[NSFont systemFontOfSize: 13] familyName],
    "the regular weight is the system font's family");
  PASS(bold != nil && [fm weightOfFont: bold] >= [fm weightOfFont: regular],
    "a bold weight is no lighter");
  PASS(digits != nil && [digits pointSize] == 11,
    "monospacedDigitSystemFontOfSize:weight: has the size");

  END_SET("NSFont weighted system fonts")
  return 0;
}
