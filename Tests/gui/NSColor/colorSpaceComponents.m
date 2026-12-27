#include "Testing.h"
#import <AppKit/NSColor.h>
#import <AppKit/NSColorSpace.h>
#include <math.h>

int main(void)
{
  START_SET("NSColor colorWithColorSpace:components:count:")

  CGFloat rgba[] = { 0.25, 0.5, 0.75, 1.0 };
  NSColor *color = [NSColor colorWithColorSpace: [NSColorSpace sRGBColorSpace]
                                     components: rgba
                                          count: 4];
  PASS(color != nil && fabs([color greenComponent] - 0.5) < 0.001,
    "A color in sRGB is made from its components");

  color = [NSColor colorWithColorSpace: [NSColorSpace sRGBColorSpace]
                            components: rgba
                                 count: 3];
  PASS(color == nil, "The wrong number of components gives no color");

  END_SET("NSColor colorWithColorSpace:components:count:")
  return 0;
}
