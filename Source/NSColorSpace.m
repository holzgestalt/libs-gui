/* 
   NSColorSpace.h

   The color space class

   Copyright (C) 2007 Free Software Foundation, Inc.

   Author:  H. Nikolaus Schaller <hns@computer.org>
   Date: 2007
   
   This file is part of the GNUstep GUI Library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.	 See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the 
   Free Software Foundation, 51 Franklin Street, Fifth Floor, 
   Boston, MA 02110-1301, USA.
*/ 

#include <string.h>
#if defined(__linux__) || defined(__APPLE__)
#include <dlfcn.h>
#endif

#import <Foundation/NSBundle.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSData.h>
#import <Foundation/NSString.h>
#import <AppKit/NSColorSpace.h>
#import "GSGuiPrivate.h"

/* Opal implements CGColorSpaceRef as an Objective-C object. Keep the
 * optional bridge usable with any display backend and without linking the
 * GUI library against Opal. */
struct __CFData;

@interface NSObject (GSOpalColorSpace)
+ (id) colorSpaceSRGB;
+ (id) colorSpaceGenericGray;
+ (id) colorSpaceGenericCMYK;
/* Opal declares the profile as a CFDataRef; the same type here keeps the
   selector's types equal to Opal's method. */
- (id) initWithICCProfile: (struct __CFData *)data;
- (int) model;
- (size_t) numberOfComponents;
- (NSData *) ICCProfile;
@end

static Class
GSOpalColorSpaceClass(void)
{
  Class cls = NSClassFromString(@"OPColorSpaceLCMS");

#if defined(__linux__) || defined(__APPLE__)
  if (cls == Nil)
    {
      @synchronized([NSColorSpace class])
        {
          static void *opalLibrary;

          if (opalLibrary == NULL)
            {
#if defined(__APPLE__)
              opalLibrary = dlopen("libopal.dylib", RTLD_LAZY | RTLD_LOCAL);
#else
              opalLibrary = dlopen("libopal.so", RTLD_LAZY | RTLD_LOCAL);
              if (opalLibrary == NULL)
                opalLibrary = dlopen("libopal.so.0", RTLD_LAZY | RTLD_LOCAL);
#endif
            }
          cls = NSClassFromString(@"OPColorSpaceLCMS");
        }
    }
#endif
  return cls;
}

@implementation NSColorSpace

- (id) _initWithColorSpaceModel: (NSColorSpaceModel)model
{
  if ((self = [super init]))
    {
      _colorSpaceModel = model;
    }
  return self;
}

/* Loads the named ICC profile that ships as a gui library resource under
   ColorSpaces, so a standard colour space can report its profile data. */
- (void) _loadICCProfileNamed: (NSString *)name
{
  NSBundle *bundle = [NSBundle bundleForLibrary: @"gnustep-gui"];
  NSString *path = [bundle pathForResource: name
                                    ofType: @"icc"
                               inDirectory: @"ColorSpaces"];

  if (path != nil)
    {
      ASSIGN(_iccData, [NSData dataWithContentsOfFile: path]);
    }
}

#define COLORSPACE(model) \
  static NSColorSpace *csp = nil;                     \
  if (!csp)                                                           \
    csp = [[self alloc] _initWithColorSpaceModel: model];             \
  return csp;

+ (NSColorSpace *) deviceCMYKColorSpace
{
  COLORSPACE(NSCMYKColorSpaceModel);
}

+ (NSColorSpace *) deviceGrayColorSpace
{
  COLORSPACE(NSGrayColorSpaceModel); 
}

+ (NSColorSpace *) deviceRGBColorSpace
{
  COLORSPACE(NSRGBColorSpaceModel);
}

+ (NSColorSpace *) genericCMYKColorSpace
{
  COLORSPACE(NSCMYKColorSpaceModel);
}

+ (NSColorSpace *) genericGrayColorSpace
{
  COLORSPACE(NSGrayColorSpaceModel);
}

+ (NSColorSpace *) genericRGBColorSpace
{
  static NSColorSpace *csp = nil;

  if (!csp)
    {
      csp = [[self alloc] _initWithColorSpaceModel: NSRGBColorSpaceModel];
      [csp _loadICCProfileNamed: @"sRGB2014"];
    }
  return csp;
}

+ (NSColorSpace *) sRGBColorSpace
{
  static NSColorSpace *csp = nil;

  if (!csp)
    {
      csp = [[self alloc] _initWithColorSpaceModel: NSRGBColorSpaceModel];
      [csp _loadICCProfileNamed: @"sRGB2014"];
    }
  return csp;
}

- (id) initWithColorSyncProfile: (void *)prof
{
  if ((self = [super init]))
    {
      _colorSyncProfile = prof;
      _colorSpaceModel = NSUnknownColorSpaceModel;
    }
  return self;
}

- (id) initWithICCProfileData: (NSData *)iccData
{
  if ((self = [super init]))
    {
      ASSIGN(_iccData, iccData);
      _colorSpaceModel = NSUnknownColorSpaceModel;
      /* The colour space signature in the profile's 128 byte header. */
      if ([iccData length] >= 128)
        {
          const char *sig = (const char *)[iccData bytes] + 16;

          if (memcmp(sig, "RGB ", 4) == 0)
            _colorSpaceModel = NSRGBColorSpaceModel;
          else if (memcmp(sig, "GRAY", 4) == 0)
            _colorSpaceModel = NSGrayColorSpaceModel;
          else if (memcmp(sig, "CMYK", 4) == 0)
            _colorSpaceModel = NSCMYKColorSpaceModel;
          else if (memcmp(sig, "Lab ", 4) == 0)
            _colorSpaceModel = NSLABColorSpaceModel;
        }
    }
  return self;
}

- (instancetype) initWithCGColorSpace: (CGColorSpaceRef)colorSpace
{
  id space = (id)colorSpace;
  Class opalClass;
  NSColorSpaceModel model;

  if (space == nil)
    {
      RELEASE(self);
      return nil;
    }
  opalClass = GSOpalColorSpaceClass();
  if (opalClass == Nil || ![space isKindOfClass: opalClass])
    {
      RELEASE(self);
      return nil;
    }

  /* The supported Core Graphics model values match NSColorSpaceModel. */
  model = (NSColorSpaceModel)[space model];
  if (model < NSGrayColorSpaceModel || model > NSDeviceNColorSpaceModel)
    {
      RELEASE(self);
      return nil;
    }
  if ((self = [self _initWithColorSpaceModel: model]))
    {
      ASSIGN(_cgColorSpace, space);
      ASSIGN(_iccData, [space ICCProfile]);
    }
  return self;
}

- (CGColorSpaceRef) CGColorSpace
{
  @synchronized(self)
    {
      if (_cgColorSpace == nil)
        {
          Class opalClass = GSOpalColorSpaceClass();
          if ([_iccData length] >= 128 && _colorSpaceModel != NSUnknownColorSpaceModel
              && memcmp((const char *)[_iccData bytes] + 36, "acsp", 4) == 0)
            {
              _cgColorSpace = [[opalClass alloc] initWithICCProfile: (struct __CFData *)_iccData];
            }
          else if (_iccData == nil)
            {
              switch (_colorSpaceModel)
                {
                  case NSGrayColorSpaceModel:
                    _cgColorSpace = RETAIN([opalClass colorSpaceGenericGray]);
                    break;
                  case NSRGBColorSpaceModel:
                    _cgColorSpace = RETAIN([opalClass colorSpaceSRGB]);
                    break;
                  case NSCMYKColorSpaceModel:
                    _cgColorSpace = RETAIN([opalClass colorSpaceGenericCMYK]);
                    break;
                  default:
                    break;
                }
            }
        }
      return (CGColorSpaceRef)_cgColorSpace;
    }
}

-(void) dealloc
{
  // FIXME: Free _colorSyncProfile
  RELEASE(_cgColorSpace);
  TEST_RELEASE(_iccData);
  [super dealloc];
}

- (NSColorSpaceModel) colorSpaceModel
{
  return _colorSpaceModel;
}

- (void *) colorSyncProfile
{
  return _colorSyncProfile;
}

- (NSData *) ICCProfileData
{
  if (!_iccData)
    {
      // FIXME: Try to compute this from _colorSyncProfile
    }
  return _iccData;
}

- (NSString *) localizedName
{
  switch (_colorSpaceModel)
    {
      default:
      case NSUnknownColorSpaceModel: 
        return NSLocalizedString(@"unknown", @"color space");
      case NSGrayColorSpaceModel:
        return NSLocalizedString(@"Grayscale", @"color space");
      case NSRGBColorSpaceModel:
        return NSLocalizedString(@"RGB", @"color space");
      case NSCMYKColorSpaceModel:
        return NSLocalizedString(@"CMYK", @"color space");
      case NSLABColorSpaceModel:
        return NSLocalizedString(@"LAB", @"color space");
      case NSDeviceNColorSpaceModel:
        return NSLocalizedString(@"DeviceN", @"color space");
    }
}

- (int) numberOfColorComponents
{
  if (_colorSpaceModel == NSDeviceNColorSpaceModel && _cgColorSpace != nil)
    return (int)[_cgColorSpace numberOfComponents];

  switch (_colorSpaceModel)
    {
      default:
      case NSUnknownColorSpaceModel: return 0;
      case NSGrayColorSpaceModel: return 1;
      case NSRGBColorSpaceModel: return 3;
      case NSCMYKColorSpaceModel: return 4;
      case NSLABColorSpaceModel: return 3;	// FIXME
      case NSDeviceNColorSpaceModel: return 3;	// FIXME
    }
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  // FIXME
  if ([coder allowsKeyedCoding])
    {
    }
  else
    {
    }
}

- (id) initWithCoder: (NSCoder *)aDecoder
{
  // FIXME
  if ([aDecoder allowsKeyedCoding])
    {
    }
  else
    {
    }
  return self;
}

@end
