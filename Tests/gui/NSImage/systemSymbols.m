#import <AppKit/AppKit.h>
#import "Testing.h"
#import "../GSDrawTest.h"
#include <math.h>

static NSBitmapImageRep *
renderSymbol(NSImage *image)
{
  NSRect rect = NSMakeRect(0, 0, 64, 64);
  NSImage *canvas = GSDrawBeginWhite(rect.size.width, rect.size.height);

  [[NSColor redColor] set];
  [image drawInRect: rect fromRect: NSZeroRect
           operation: NSCompositeSourceOver fraction: 1.0];
  return GSDrawEnd(canvas, rect.size.width, rect.size.height);
}

static NSUInteger
redPixelCount(NSBitmapImageRep *bitmap)
{
  return GSPixelCount(bitmap,
    NSMakeRect(0, 0, [bitmap pixelsWide], [bitmap pixelsHigh]), 255, 0, 0);
}

int
main(void)
{
  START_SET("system symbol images")

  NSArray *names = @[@"chevron.up", @"chevron.down", @"xmark", @"stop.fill",
                     @"hammer", @"eraser", @"slider.horizontal.3",
                     @"trash", @"xmark.bin"];
  for (NSString *name in names)
    {
      NSImage *image = [NSImage imageWithSystemSymbolName: name
                                 accessibilityDescription: name];
      PASS([image isTemplate] && [image symbolConfiguration] != nil,
           "%s is available as a configurable template", [name UTF8String]);
    }
  PASS([[NSImage imageNamed: NSImageNamePathTemplate] isTemplate],
       "NSImageNamePathTemplate is available as a template");
  PASS([NSImage imageWithSystemSymbolName: @"unknown.test.symbol"
                  accessibilityDescription: nil] == nil,
       "Unknown system symbol names return nil");

  NSImage *base = [NSImage imageWithSystemSymbolName: @"plus"
                           accessibilityDescription: @"Add"];
  NSSize originalSize = [base size];
  NSImageSymbolConfiguration *bold = [NSImageSymbolConfiguration
    configurationWithPointSize: 24 weight: NSFontWeightBold];
  NSImageSymbolConfiguration *small = [NSImageSymbolConfiguration
    configurationWithScale: NSImageSymbolScaleSmall];
  NSImage *configured = [[base imageWithSymbolConfiguration: bold]
    imageWithSymbolConfiguration: small];
  PASS(fabs([configured size].width - 19.2) < 0.001,
       "Applying a scale preserves the configured point size");
  PASS(NSEqualSizes([base size], originalSize) && base != configured,
       "Applying a configuration produces a new image");
  PASS([[configured accessibilityDescription] isEqualToString: @"Add"],
       "The configuration preserves the accessibility description");
  NSImage *title = [base imageWithSymbolConfiguration:
    [NSImageSymbolConfiguration configurationWithTextStyle: NSFontTextStyleTitle1]];
  PASS([title size].width > originalSize.width,
       "A title text style increases the symbol's natural size");
  NSImage *ordinary = AUTORELEASE([[NSImage alloc] initWithSize: NSMakeSize(8, 8)]);
  PASS([ordinary imageWithSymbolConfiguration: bold] == nil,
       "Ordinary images have no symbol variants");

  NSImage *keyed = [NSKeyedUnarchiver unarchiveObjectWithData:
    [NSKeyedArchiver archivedDataWithRootObject: configured]];
  NSImage *unkeyed = [NSUnarchiver unarchiveObjectWithData:
    [NSArchiver archivedDataWithRootObject: configured]];
  PASS([keyed isTemplate] && [keyed symbolConfiguration] != nil
       && NSEqualSizes([keyed size], [configured size])
       && [[keyed accessibilityDescription] isEqualToString: @"Add"],
       "Keyed archives preserve the symbol and its configuration");
  PASS([unkeyed isTemplate] && [unkeyed symbolConfiguration] != nil
       && NSEqualSizes([unkeyed size], [configured size])
       && [[unkeyed accessibilityDescription] isEqualToString: @"Add"],
       "Unkeyed archives preserve the symbol and its configuration");

  END_SET("system symbol images")

  START_SET("system symbol views")

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      SKIP("GNUstep backend is unavailable");
    }
  NS_ENDHANDLER

  NSImage *base = [NSImage imageWithSystemSymbolName: @"plus"
                           accessibilityDescription: @"Add"];
  NSSize originalSize = [base size];
  NSImageSymbolConfiguration *bold = [NSImageSymbolConfiguration
    configurationWithPointSize: 24 weight: NSFontWeightBold];
  NSImage *ordinary = AUTORELEASE([[NSImage alloc] initWithSize: NSMakeSize(8, 8)]);
  NSImageView *imageView = [NSImageView imageViewWithImage: base];
  [imageView setSymbolConfiguration: bold];
  PASS([imageView image] == base && [imageView intrinsicContentSize].width == 24,
       "An image view uses the configuration for sizing its symbol");
  NSImageView *decoded = [NSKeyedUnarchiver unarchiveObjectWithData:
    [NSKeyedArchiver archivedDataWithRootObject: imageView]];
  PASS([decoded symbolConfiguration] != nil && [decoded intrinsicContentSize].width == 24,
       "An archived image view retains its symbol configuration");
  [imageView setSymbolConfiguration: nil];
  PASS(NSEqualSizes([imageView intrinsicContentSize], originalSize),
       "Clearing a view configuration restores the image's size");
  [imageView setImage: ordinary];
  [imageView setSymbolConfiguration: bold];
  PASS([imageView image] == ordinary && [imageView intrinsicContentSize].width == 8,
       "An image view's configuration leaves ordinary images intact");

  END_SET("system symbol views")

  START_SET("system symbol drawing")

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      SKIP("GNUstep backend is unavailable");
    }
  NS_ENDHANDLER
  if (!GSCanDrawOffscreen())
    {
      SKIP("The installed backend does not draw offscreen");
    }

  NSImage *plus = [NSImage imageWithSystemSymbolName: @"plus"
                           accessibilityDescription: nil];
  NSImage *light = [plus imageWithSymbolConfiguration:
    [NSImageSymbolConfiguration configurationWithPointSize: 24 weight: NSFontWeightThin]];
  NSImage *heavy = [plus imageWithSymbolConfiguration:
    [NSImageSymbolConfiguration configurationWithPointSize: 24 weight: NSFontWeightHeavy]];
  NSBitmapImageRep *rendered = renderSymbol(light);
  PASS(GSPixelIs(rendered, 32, 32, 255, 0, 0)
       && GSPixelIs(rendered, 5, 5, 255, 255, 255),
       "A symbol draws as a tinted template over a clear background");
  PASS(redPixelCount(renderSymbol(heavy)) > redPixelCount(rendered),
       "A heavier weight increases the rendered stroke width");

  END_SET("system symbol drawing")
  return 0;
}
