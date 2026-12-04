/* The system colors follow the appearance that is drawn with, the other colors
 * don't.
 */
#include "Testing.h"
#include <Foundation/Foundation.h>
#include <AppKit/NSAppearance.h>
#include <AppKit/NSColor.h>
#include <AppKit/NSGraphics.h>

static CGFloat
brightness(NSColor *color)
{
  return [[color colorUsingColorSpaceName: NSCalibratedRGBColorSpace]
    brightnessComponent];
}

int
main(int argc, char **argv)
{
  START_SET("system colors and the appearance")
    NSAppearance	*light;
    NSAppearance	*dark;
    NSColor		*text = [NSColor textColor];
    NSColor		*ground = [NSColor textBackgroundColor];
    NSColor		*label = [NSColor secondaryLabelColor];
    CGFloat		before = brightness(text);

    light = [NSAppearance appearanceNamed: NSAppearanceNameAqua];
    dark = [NSAppearance appearanceNamed: NSAppearanceNameDarkAqua];

    [NSAppearance setCurrentAppearance: dark];
    PASS(brightness(text) > brightness(ground),
      "text is light on dark in the dark appearance");
    PASS(brightness(label) > brightness(ground),
      "labels are light on dark in the dark appearance");
    PASS(brightness([text colorWithAlphaComponent: 0.5]) > brightness(ground),
      "a color made from a system color is for the current appearance");
    PASS(brightness([NSColor blackColor]) == 0.0,
      "black stays black in the dark appearance");

    [NSAppearance setCurrentAppearance: light];
    PASS(brightness(text) < brightness(ground),
      "text is dark on light in the light appearance");

    [NSAppearance setCurrentAppearance: nil];
    PASS(brightness(text) == before,
      "the theme's colors are back without an appearance");

#if __has_feature(blocks)
    [NSAppearance setCurrentAppearance: light];
    [dark performAsCurrentDrawingAppearance: ^{
      PASS(brightness(text) > brightness(ground),
        "the colors follow performAsCurrentDrawingAppearance:");
    }];
    PASS(brightness(text) < brightness(ground),
      "and are back afterwards");
#endif
  END_SET("system colors and the appearance")

  return 0;
}
