/* -CGImageForProposedRect:context:hints: gives Quartz images of bitmaps,
   of other representations and of images, where the application links
   Opal. */
#include "Testing.h"
#import <AppKit/AppKit.h>
#include <CoreGraphics/CoreGraphics.h>

static NSBitmapImageRep *
redAndClear(void)
{
  NSBitmapImageRep *rep = [[[NSBitmapImageRep alloc]
    initWithBitmapDataPlanes: NULL pixelsWide: 2 pixelsHigh: 1
    bitsPerSample: 8 samplesPerPixel: 4 hasAlpha: YES isPlanar: NO
    colorSpaceName: NSCalibratedRGBColorSpace bytesPerRow: 0
    bitsPerPixel: 0] autorelease];
  unsigned char *data = [rep bitmapData];

  data[0] = 255; data[1] = 0; data[2] = 0; data[3] = 255;
  data[4] = 0; data[5] = 0; data[6] = 0; data[7] = 0;
  return rep;
}

static BOOL
isRed(CGImageRef image, size_t x, size_t y)
{
  CFDataRef data = CGDataProviderCopyData(CGImageGetDataProvider(image));
  const UInt8 *bytes = CFDataGetBytePtr(data);
  const UInt8 *p = bytes + y * CGImageGetBytesPerRow(image) + x * 4;
  BOOL red = (p[0] > 250 && p[1] < 5 && p[2] < 5 && p[3] > 250);

  CFRelease(data);
  return red;
}

/* A representation that draws without a bitmap. */
@interface RedRep : NSImageRep
@end

@implementation RedRep
- (BOOL) draw
{
  [[NSColor redColor] set];
  NSRectFill(NSMakeRect(0, 0, [self size].width, [self size].height));
  return YES;
}
@end

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSImage CGImage")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSBitmapImageRep *bitmap = redAndClear();
  CGImageRef image = [bitmap CGImageForProposedRect: NULL context: nil hints: nil];

  PASS(image != NULL && CGImageGetWidth(image) == 2
    && CGImageGetHeight(image) == 1 && CGImageGetBitsPerComponent(image) == 8,
    "A bitmap gives an image of its size");
  PASS(image != NULL && CGImageGetAlphaInfo(image) == kCGImageAlphaPremultipliedLast,
    "with its alpha");
  PASS(image != NULL && isRed(image, 0, 0), "and its pixels");

  RedRep *red = [[RedRep new] autorelease];
  NSRect rect = NSMakeRect(0, 0, 3, 2);

  [red setSize: NSMakeSize(3, 2)];
  image = [red CGImageForProposedRect: &rect context: nil hints: nil];
  PASS(image != NULL && CGImageGetWidth(image) == 3
    && CGImageGetHeight(image) == 2 && isRed(image, 1, 1),
    "Another representation gives an image of what it draws");

  NSImage *picture = [[[NSImage alloc] initWithSize: NSMakeSize(2, 1)] autorelease];
  [picture addRepresentation: bitmap];
  image = [picture CGImageForProposedRect: NULL context: nil hints: nil];
  PASS(image != NULL && CGImageGetWidth(image) == 2 && isRed(image, 0, 0),
    "An image gives the image of its representation");

  END_SET("NSImage CGImage")

  DESTROY(arp);
  return 0;
}
