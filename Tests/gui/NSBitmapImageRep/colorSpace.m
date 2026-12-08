/* -[NSBitmapImageRep colorSpace] and
 * -[NSBitmapImageRep bitmapImageRepByRetaggingWithColorSpace:].
 *
 * Retagging keeps the pixels and changes only the colour space: the ICC
 * profile of the new space goes in NSImageColorSyncProfileData, and the
 * colour space name says whether it is a device space.  A space of another
 * model is refused.
 *
 * None of this needs a backend, so it runs anywhere.
 */
#import <Foundation/NSObject.h>
#import "Testing.h"

#import <Foundation/NSData.h>
#import <AppKit/NSBitmapImageRep.h>
#import <AppKit/NSColorSpace.h>
#import <AppKit/NSGraphics.h>

static NSBitmapImageRep *
repWith(NSString *space, int spp)
{
  NSBitmapImageRep *rep;

  rep = AUTORELEASE([[NSBitmapImageRep alloc]
    initWithBitmapDataPlanes: NULL
		  pixelsWide: 2
		  pixelsHigh: 2
	       bitsPerSample: 8
	     samplesPerPixel: spp
		    hasAlpha: NO
		    isPlanar: NO
	      colorSpaceName: space
		 bytesPerRow: 0
		bitsPerPixel: 0]);
  memset([rep bitmapData], 0x5a, [rep bytesPerRow] * 2);
  return rep;
}

int
main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  NSColorSpace		*srgb = [NSColorSpace sRGBColorSpace];
  NSBitmapImageRep	*rgb = repWith(NSDeviceRGBColorSpace, 3);
  NSBitmapImageRep	*gray = repWith(NSCalibratedWhiteColorSpace, 1);
  NSBitmapImageRep	*rep;

  PASS(srgb != nil && [srgb colorSpaceModel] == NSRGBColorSpaceModel,
    "+sRGBColorSpace is an RGB space");
  PASS(srgb == [NSColorSpace sRGBColorSpace], "+sRGBColorSpace is shared");

  PASS([rgb colorSpace] == [NSColorSpace deviceRGBColorSpace],
    "a device RGB bitmap is in the device RGB space");
  PASS([gray colorSpace] == [NSColorSpace genericGrayColorSpace],
    "a calibrated white bitmap is in the generic gray space");

  rep = [rgb bitmapImageRepByRetaggingWithColorSpace: srgb];
  PASS(rep != nil && rep != rgb, "retagging returns a new bitmap");
  PASS_EQUAL([rep colorSpaceName], NSCalibratedRGBColorSpace,
    "an sRGB bitmap has a calibrated colour space name");
  PASS(memcmp([rep bitmapData], [rgb bitmapData], [rgb bytesPerRow] * 2) == 0,
    "retagging keeps the pixels");
  PASS([rgb colorSpace] == [NSColorSpace deviceRGBColorSpace],
    "retagging leaves the receiver alone");
  if ([srgb ICCProfileData] != nil)
    {
      PASS([rep colorSpace] == srgb, "the retagged bitmap is in sRGB");
    }

  rep = [rep bitmapImageRepByRetaggingWithColorSpace:
    [NSColorSpace deviceRGBColorSpace]];
  PASS([rep colorSpace] == [NSColorSpace deviceRGBColorSpace]
    && [rep valueForProperty: NSImageColorSyncProfileData] == nil,
    "retagging with the device space drops the profile");

  PASS([rgb bitmapImageRepByRetaggingWithColorSpace:
    [NSColorSpace genericGrayColorSpace]] == nil,
    "an RGB bitmap is not retagged with a gray space");
  rep = [gray bitmapImageRepByRetaggingWithColorSpace:
    [NSColorSpace deviceGrayColorSpace]];
  PASS_EQUAL([rep colorSpaceName], NSDeviceWhiteColorSpace,
    "a gray bitmap is retagged with the device gray space");

  if ([srgb ICCProfileData] != nil)
    {
      NSColorSpace	*fromData = AUTORELEASE([[NSColorSpace alloc]
	initWithICCProfileData: [srgb ICCProfileData]]);

      PASS([fromData colorSpaceModel] == NSRGBColorSpaceModel,
	"the model of an ICC profile is read from its header");
    }

  DESTROY(arp);
  return 0;
}
