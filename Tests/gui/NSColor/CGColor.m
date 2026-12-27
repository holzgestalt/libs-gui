#include "Testing.h"
#import <AppKit/NSColor.h>
#import <AppKit/NSColorSpace.h>
#import <QuartzCore/CALayer.h>
#include <math.h>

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

  NSColor *back = [NSColor colorWithCGColor: [rgb CGColor]];
  PASS(back != nil && fabs([back redComponent] - 0.2) < 0.001
    && fabs([back blueComponent] - 0.6) < 0.001
    && fabs([back alphaComponent] - 0.8) < 0.001,
    "An RGB CGColor gives back its color");
  back = [NSColor colorWithCGColor: [gray CGColor]];
  PASS(back != nil && fabs([back whiteComponent] - 0.5) < 0.001
    && fabs([back alphaComponent] - 0.1) < 0.001,
    "A grayscale CGColor gives back its color");
  PASS([NSColor colorWithCGColor: NULL] == nil, "No CGColor gives no color");

  END_SET("NSColor CGColor")
  return 0;
}
