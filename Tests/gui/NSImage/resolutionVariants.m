/* As on macOS, an image a bundle loads by name has the representations of
   its files for other resolutions too: Icon@2x.png beside Icon.png, with
   the size of Icon.png, so that a larger drawing, or a HiDPI screen, uses
   its pixels. An image made from the contents of one file has only its own.
   TextMate's bundle item icons are such pairs. */
#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

static NSData *png(NSInteger pixels)
{
  NSBitmapImageRep *rep = AUTORELEASE([[NSBitmapImageRep alloc]
    initWithBitmapDataPlanes: NULL pixelsWide: pixels pixelsHigh: pixels
    bitsPerSample: 8 samplesPerPixel: 4 hasAlpha: YES isPlanar: NO
    colorSpaceName: NSDeviceRGBColorSpace bytesPerRow: 0 bitsPerPixel: 0]);
  memset([rep bitmapData], 0x80, [rep bytesPerRow] * pixels);
  return [rep representationUsingType: NSPNGFileType properties: [NSDictionary dictionary]];
}

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  START_SET("NSImage resolution variants")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *root = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [NSString stringWithFormat: @"resolutionVariants-%d.bundle",
      [[NSProcessInfo processInfo] processIdentifier]]];
  NSString *dir = [root stringByAppendingPathComponent: @"Resources"];
  [fm createDirectoryAtPath: dir withIntermediateDirectories: YES attributes: nil error: NULL];
  [png(15) writeToFile: [dir stringByAppendingPathComponent: @"Icon.png"] atomically: NO];
  [png(30) writeToFile: [dir stringByAppendingPathComponent: @"Icon@2x.png"] atomically: NO];
  [png(45) writeToFile: [dir stringByAppendingPathComponent: @"Icon@3x.png"] atomically: NO];
  [png(15) writeToFile: [dir stringByAppendingPathComponent: @"Single.png"] atomically: NO];

  NSBundle *bundle = [NSBundle bundleWithPath: root];
  NSImage *image = [bundle imageForResource: @"Icon"];
  NSArray *reps = [image representations];
  PASS([reps count] == 3, "the image has a representation for each file");
  PASS(NSEqualSizes([image size], NSMakeSize(15, 15)), "its size is that of Icon.png");
  BOOL sized = YES;
  for (NSImageRep *rep in reps)
    sized = sized && NSEqualSizes([rep size], NSMakeSize(15, 15));
  PASS(sized, "every representation has that size");

  NSImage *larger = AUTORELEASE([image copy]);
  [larger setSize: NSMakeSize(32, 32)];
  NSImageRep *best = [larger bestRepresentationForRect: NSMakeRect(0, 0, 32, 32)
                                               context: nil hints: nil];
  PASS([best pixelsWide] >= 30, "a larger drawing uses the larger files");

  PASS([[[bundle imageForResource: @"Single"] representations] count] == 1,
       "an image without variants has one representation");
  NSImage *contents = AUTORELEASE([[NSImage alloc] initWithContentsOfFile:
    [dir stringByAppendingPathComponent: @"Icon.png"]]);
  PASS([[contents representations] count] == 1,
       "an image from the contents of a file has only that file's");

  [fm removeItemAtPath: root error: NULL];
  END_SET("NSImage resolution variants")
  DESTROY(arp);
  return 0;
}
