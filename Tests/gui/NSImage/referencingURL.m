#import "Testing.h"
#import <AppKit/NSBitmapImageRep.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSImage.h>
#import <Foundation/Foundation.h>

int main(void)
{
  START_SET("NSImage URL references")

  NSFileManager *manager = [NSFileManager defaultManager];
  NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [[NSUUID UUID] UUIDString]];
  NSString *path = [directory stringByAppendingPathComponent: @"image.tiff"];
  NSURL *url = [NSURL fileURLWithPath: path];
  NSImage *image = AUTORELEASE([[NSImage alloc] initByReferencingURL: url]);
  NSImage *copy = AUTORELEASE([image copy]);
  NSData *keyed = [NSKeyedArchiver archivedDataWithRootObject: image];
  NSImage *decoded = [NSKeyedUnarchiver unarchiveObjectWithData: keyed];
#ifdef GNUSTEP
  NSData *unkeyed = [NSArchiver archivedDataWithRootObject: image];
  NSImage *decodedUnkeyed = [NSUnarchiver unarchiveObjectWithData: unkeyed];
#endif
  unsigned char pixels[18] = {0};
  unsigned char *planes[5] = {pixels};
  NSBitmapImageRep *bitmap = AUTORELEASE([[NSBitmapImageRep alloc]
    initWithBitmapDataPlanes: planes pixelsWide: 2 pixelsHigh: 3 bitsPerSample: 8
    samplesPerPixel: 3 hasAlpha: NO isPlanar: NO colorSpaceName: NSDeviceRGBColorSpace
    bytesPerRow: 6 bitsPerPixel: 24]);

  PASS(image != nil && [image isDataRetained],
    "the initializer retains a URL even before the file exists")
  PASS([manager createDirectoryAtPath: directory withIntermediateDirectories: NO
    attributes: nil error: NULL], "created the image directory")
  PASS([[bitmap TIFFRepresentation] writeToFile: path atomically: YES],
    "created the source image after copying and archiving the reference")
  PASS([image isValid] && NSEqualSizes([image size], NSMakeSize(2, 3)),
    "the URL is first read when the image is used")
  PASS([copy isValid] && NSEqualSizes([copy size], NSMakeSize(2, 3)),
    "copying preserves the deferred source")
  PASS([decoded isValid] && NSEqualSizes([decoded size], NSMakeSize(2, 3)),
    "keyed archiving and decoding preserve the deferred source")
#ifdef GNUSTEP
  PASS([decodedUnkeyed isValid] && NSEqualSizes([decodedUnkeyed size], NSMakeSize(2, 3)),
    "unkeyed archiving and decoding preserve the deferred source")
#endif

  NSURL *missingURL = [NSURL fileURLWithPath:
    [directory stringByAppendingPathComponent: @"missing.tiff"]];
  NSImage *missing = AUTORELEASE([[NSImage alloc] initByReferencingURL: missingURL]);

  PASS(missing != nil && ![missing isValid],
    "a missing source is reported when the image is validated")

  [manager removeItemAtPath: directory error: NULL];

  END_SET("NSImage URL references")
  return 0;
}
