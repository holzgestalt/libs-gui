/* performAsCurrentDrawingAppearance: makes the receiver the current appearance
 * while the block runs, and only then.
 */
#include "Testing.h"
#include <Foundation/Foundation.h>
#include <AppKit/NSAppearance.h>

int
main(int argc, char **argv)
{
  START_SET("performAsCurrentDrawingAppearance:")
#if __has_feature(blocks)
    NSAppearance	*aqua;
    NSAppearance	*dark;
    __block NSAppearance	*outer = nil;
    __block NSAppearance	*inner = nil;
    __block NSAppearance	*after = nil;

    aqua = [NSAppearance appearanceNamed: NSAppearanceNameAqua];
    dark = [NSAppearance appearanceNamed: NSAppearanceNameDarkAqua];
    [NSAppearance setCurrentAppearance: aqua];

    [dark performAsCurrentDrawingAppearance: ^{
      outer = [NSAppearance currentDrawingAppearance];
      [aqua performAsCurrentDrawingAppearance: ^{
        inner = [NSAppearance currentDrawingAppearance];
      }];
      after = [NSAppearance currentAppearance];
    }];
    PASS(outer == dark, "the block runs with the receiver as the appearance");
    PASS(inner == aqua, "a nested block runs with its own appearance");
    PASS(after == dark, "the outer appearance is back after a nested block");
    PASS([NSAppearance currentDrawingAppearance] == aqua,
      "the appearance from before is back after the block");

    PASS_EXCEPTION([dark performAsCurrentDrawingAppearance: ^{
        [NSException raise: NSGenericException format: @"from the block"];
      }], NSGenericException, "an exception in the block is passed on");
    PASS([NSAppearance currentDrawingAppearance] == aqua,
      "the appearance from before is back after an exception");
#else
    SKIP("the compiler has no blocks")
#endif
  END_SET("performAsCurrentDrawingAppearance:")

  return 0;
}
