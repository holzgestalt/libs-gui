/* -[NSBundle imageForResource:] loads an image resource of the bundle, as
   on macOS: with or without the extension, a new unnamed image each time,
   a template for a name ending in Template, and nil for a name the bundle
   doesn't have, even a system image.  The bundle is written to a temporary
   folder, with its resources where GNUstep and macOS look for them.
   Checked against AppKit. */
#import "Testing.h"
#import <Foundation/NSBundle.h>
#import <Foundation/NSData.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSProcessInfo.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSImage.h>

/* A 3 x 2 pixel red PNG. */
static const unsigned char png[] = {
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x03, 0x00, 0x00, 0x00, 0x02,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x12, 0x16, 0xf1, 0x4d, 0x00, 0x00, 0x00,
  0x10, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9c, 0x63, 0xf8, 0xcf, 0xc0, 0x00,
  0x41, 0x0c, 0x70, 0x16, 0x00, 0x41, 0xd2, 0x05, 0xfb, 0x87, 0xf0, 0xb9,
  0x48, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, 0xae, 0x42, 0x60,
  0x82
};

int main(int argc, const char **argv)
{
  START_SET("NSBundle imageForResource:")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *root = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [NSString stringWithFormat: @"imageForResource-%d.bundle",
      [[NSProcessInfo processInfo] processIdentifier]]];
  NSData *data = [NSData dataWithBytes: png length: sizeof(png)];
  NSArray *dirs = [NSArray arrayWithObjects: @"Resources",
    @"Contents/Resources", nil];
  NSUInteger i;

  for (i = 0; i < [dirs count]; i++)
    {
      NSString *dir = [root stringByAppendingPathComponent:
	[dirs objectAtIndex: i]];

      [fm createDirectoryAtPath: dir withIntermediateDirectories: YES
		     attributes: nil error: NULL];
      [data writeToFile: [dir stringByAppendingPathComponent: @"Pic.png"]
	     atomically: NO];
      [data writeToFile:
	[dir stringByAppendingPathComponent: @"StarTemplate.png"]
	     atomically: NO];
    }

  NSBundle *bundle = [NSBundle bundleWithPath: root];
  NSImage *image = [bundle imageForResource: @"Pic"];
  NSImage *again = [bundle imageForResource: @"Pic"];

  PASS(image != nil, "finds an image without its extension");
  PASS([image isValid], "the image can be loaded");
  PASS(image != again, "each call returns a new image");
  PASS([image name] == nil, "the image has no name");
  PASS([bundle imageForResource: @"Pic.png"] != nil,
    "finds an image with its extension");
  PASS([[bundle imageForResource: @"StarTemplate"] isTemplate],
    "a name ending in Template gives a template image");
  PASS([bundle imageForResource: @"Nope"] == nil,
    "returns nil for a name the bundle doesn't have");
  PASS([bundle imageForResource: @"NSApplicationIcon"] == nil,
    "doesn't return system images");
  PASS([NSImage imageNamed: @"Pic"] == nil,
    "doesn't make a named image");

  [fm removeItemAtPath: root error: NULL];
  END_SET("NSBundle imageForResource:")
  return 0;
}
