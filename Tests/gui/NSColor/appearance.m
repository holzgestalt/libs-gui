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

  START_SET("named asset colors")
    NSString *bundlePath = [NSTemporaryDirectory() stringByAppendingPathComponent:
      [[[NSUUID UUID] UUIDString] stringByAppendingPathExtension: @"bundle"]];
    NSString *colorSet = [bundlePath stringByAppendingPathComponent:
      @"Resources/Colors/Theme/dividerColor.colorset"];
    NSFileManager *manager = [NSFileManager defaultManager];
    NSBundle *bundle;
    NSColor *color;

    PASS([manager createDirectoryAtPath: colorSet withIntermediateDirectories: YES
                             attributes: nil error: NULL],
      "create a bundle with a color set");
    PASS([@"{\"colors\":["
           "{\"idiom\":\"universal\",\"color\":{\"color-space\":\"srgb\","
           "\"components\":{\"red\":\"0.25\",\"green\":0.5,\"blue\":0.75,\"alpha\":\"0x80\"}}},"
           "{\"idiom\":\"mac\",\"appearances\":[{\"appearance\":\"luminosity\",\"value\":\"dark\"}],"
           "\"color\":{\"color-space\":\"gray-gamma-22\",\"components\":{\"white\":\"0.875\",\"alpha\":1}}}"
           "]}" writeToFile: [colorSet stringByAppendingPathComponent: @"Contents.json"]
                   atomically: YES encoding: NSUTF8StringEncoding error: NULL],
      "write numeric and string color components");
    bundle = [NSBundle bundleWithPath: bundlePath];
    PASS(bundle != nil, "open the resource bundle");
    [NSAppearance setCurrentAppearance: [NSAppearance appearanceNamed: NSAppearanceNameAqua]];
    color = [NSColor colorNamed: @"Theme/dividerColor" bundle: bundle];
    PASS(color != nil, "find the named asset color in its namespace");
    PASS([[color colorUsingColorSpaceName: NSCalibratedRGBColorSpace] redComponent] == 0.25
      && [color alphaComponent] > 0.50 && [color alphaComponent] < 0.51,
      "the default RGB and hex alpha components are used in Aqua");
    [NSAppearance setCurrentAppearance: [NSAppearance appearanceNamed: NSAppearanceNameDarkAqua]];
    PASS(brightness(color) == 0.875 && [color alphaComponent] == 1,
      "a retained named color resolves to the Dark Aqua variant");
    PASS([NSColor colorNamed: @"missing" bundle: bundle] == nil,
      "an unknown asset name returns nil");
    [NSAppearance setCurrentAppearance: nil];
    [manager removeItemAtPath: bundlePath error: NULL];
  END_SET("named asset colors")

  return 0;
}
