#include "Testing.h"
#import <AppKit/NSColor.h>
#import <AppKit/NSColorSpace.h>
#import <QuartzCore/CALayer.h>

int main(void)
{
  START_SET("NSColor CGColor")

  if ([[NSColorSpace genericGrayColorSpace] CGColorSpace] == NULL)
    SKIP("Core Graphics implementation is unavailable")

  NSColor *gray = [NSColor colorWithWhite: 0.5 alpha: 0.1];
  NSColor *rgb = [NSColor colorWithRed: 0.2 green: 0.4 blue: 0.6 alpha: 0.8];
  NSColor *cmyk = [NSColor colorWithDeviceCyan: 0.1 magenta: 0.2
    yellow: 0.3 black: 0.4 alpha: 0.5];
  PASS([gray CGColor] != NULL && [rgb CGColor] != NULL && [cmyk CGColor] != NULL,
    "Grayscale, RGB and CMYK colors have Core Graphics representations");

  CALayer *layer = [CALayer layer];
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  [layer setBackgroundColor: [gray CGColor]];
  [layer setBorderColor: [rgb CGColor]];
  [layer setShadowColor: [cmyk CGColor]];
  [pool drain];

  PASS([(id)[layer backgroundColor] isEqual: (id)[gray CGColor]]
    && [(id)[layer borderColor] isEqual: (id)[rgb CGColor]]
    && [(id)[layer shadowColor] isEqual: (id)[cmyk CGColor]],
    "Layer colors survive the autorelease pool in which they were created");

  [layer setBackgroundColor: [rgb CGColor]];
  [layer setBorderColor: NULL];
  [layer setShadowColor: NULL];
  PASS([(id)[layer backgroundColor] isEqual: (id)[rgb CGColor]]
    && [layer borderColor] == NULL && [layer shadowColor] == NULL,
    "Layer colors can be replaced and cleared");

  END_SET("NSColor CGColor")
  return 0;
}
