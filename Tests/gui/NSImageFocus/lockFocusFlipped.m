/* -[NSImage lockFocusFlipped:] draws with the origin at the top left. */
#include "Testing.h"
#import <AppKit/AppKit.h>

static NSColor *
colorAt(NSImage *image, int x, int y)
{
  NSBitmapImageRep *rep;
  NSColor *color;

  [image lockFocus];
  rep = [[NSBitmapImageRep alloc] initWithFocusedViewRect:
    NSMakeRect(0, 0, [image size].width, [image size].height)];
  [image unlockFocus];
  /* Row 0 of the representation is the top of the image. */
  color = [[rep colorAtX: x y: y] colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
  RELEASE(rep);
  return color;
}

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSImage lockFocusFlipped:")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSImage *flipped = AUTORELEASE([[NSImage alloc] initWithSize: NSMakeSize(10, 10)]);
  NSImage *plain = AUTORELEASE([[NSImage alloc] initWithSize: NSMakeSize(10, 10)]);
  NSColor *top;
  NSColor *bottom;

  [flipped lockFocusFlipped: YES];
  PASS([[NSView focusView] isFlipped], "the focus is flipped");
  [[NSColor whiteColor] set];
  NSRectFill(NSMakeRect(0, 0, 10, 10));
  [[NSColor redColor] set];
  NSRectFill(NSMakeRect(0, 0, 10, 3));
  [flipped unlockFocus];

  top = colorAt(flipped, 5, 1);
  bottom = colorAt(flipped, 5, 8);
  PASS([top redComponent] > 0.9 && [top greenComponent] < 0.1,
    "a rectangle at y 0 is at the top");
  PASS([bottom greenComponent] > 0.9, "and not at the bottom");

  [plain lockFocusFlipped: NO];
  PASS(![[NSView focusView] isFlipped], "without flipping the focus isn't");
  [[NSColor whiteColor] set];
  NSRectFill(NSMakeRect(0, 0, 10, 10));
  [[NSColor redColor] set];
  NSRectFill(NSMakeRect(0, 0, 10, 3));
  [plain unlockFocus];
  bottom = colorAt(plain, 5, 8);
  PASS([bottom redComponent] > 0.9 && [bottom greenComponent] < 0.1,
    "and y 0 is at the bottom");
  PASS([[flipped layerContentsForContentsScale: 2] isEqual: flipped],
    "a layer shows the image itself");
  END_SET("NSImage lockFocusFlipped:")

  DESTROY(arp);
  return 0;
}
