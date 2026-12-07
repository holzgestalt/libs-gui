/*
   CoreImage.m

   A stand-in for Core Image: CIColor, CIVector, CIImage and CIFilter.

   Copyright (C) 2026 Free Software Foundation, Inc.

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

#import <Foundation/Foundation.h>
#import "AppKit/NSBitmapImageRep.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSColorSpace.h"
#import "AppKit/NSGraphics.h"
#import "CoreImage/CoreImage.h"

NSString * const kCIInputImageKey = @"inputImage";
NSString * const kCIOutputImageKey = @"outputImage";
NSString * const kCIInputBackgroundImageKey = @"inputBackgroundImage";
NSString * const kCIInputTimeKey = @"inputTime";
NSString * const kCIInputTransformKey = @"inputTransform";
NSString * const kCIInputScaleKey = @"inputScale";
NSString * const kCIInputAspectRatioKey = @"inputAspectRatio";
NSString * const kCIInputCenterKey = @"inputCenter";
NSString * const kCIInputRadiusKey = @"inputRadius";
NSString * const kCIInputAngleKey = @"inputAngle";
NSString * const kCIInputRefractionKey = @"inputRefraction";
NSString * const kCIInputWidthKey = @"inputWidth";
NSString * const kCIInputSharpnessKey = @"inputSharpness";
NSString * const kCIInputIntensityKey = @"inputIntensity";
NSString * const kCIInputEVKey = @"inputEV";
NSString * const kCIInputSaturationKey = @"inputSaturation";
NSString * const kCIInputColorKey = @"inputColor";
NSString * const kCIInputBrightnessKey = @"inputBrightness";
NSString * const kCIInputContrastKey = @"inputContrast";
NSString * const kCIInputBiasKey = @"inputBias";
NSString * const kCIInputWeightsKey = @"inputWeights";
NSString * const kCIInputGradientImageKey = @"inputGradientImage";
NSString * const kCIInputMaskImageKey = @"inputMaskImage";
NSString * const kCIInputTargetImageKey = @"inputTargetImage";
NSString * const kCIInputExtentKey = @"inputExtent";
NSString * const kCIInputVersionKey = @"inputVersion";

NSString * const kCIAttributeFilterName = @"CIAttributeFilterName";
NSString * const kCIAttributeFilterDisplayName = @"CIAttributeFilterDisplayName";
NSString * const kCIAttributeFilterCategories = @"CIAttributeFilterCategories";

NSString * const kCICategoryBlur = @"CICategoryBlur";
NSString * const kCICategoryColorAdjustment = @"CICategoryColorAdjustment";
NSString * const kCICategoryColorEffect = @"CICategoryColorEffect";
NSString * const kCICategoryCompositeOperation = @"CICategoryCompositeOperation";
NSString * const kCICategoryDistortionEffect = @"CICategoryDistortionEffect";
NSString * const kCICategoryGenerator = @"CICategoryGenerator";
NSString * const kCICategoryGeometryAdjustment = @"CICategoryGeometryAdjustment";
NSString * const kCICategoryStylize = @"CICategoryStylize";
NSString * const kCICategoryTransition = @"CICategoryTransition";
NSString * const kCICategoryBuiltIn = @"CICategoryBuiltIn";

@implementation CIColor

+ (instancetype) colorWithRed: (CGFloat)r green: (CGFloat)g blue: (CGFloat)b
                        alpha: (CGFloat)a
{
  return AUTORELEASE([[self alloc] initWithRed: r green: g blue: b alpha: a]);
}

+ (instancetype) colorWithRed: (CGFloat)r green: (CGFloat)g blue: (CGFloat)b
{
  return [self colorWithRed: r green: g blue: b alpha: 1.0];
}

- (instancetype) initWithRed: (CGFloat)r green: (CGFloat)g blue: (CGFloat)b
                       alpha: (CGFloat)a
{
  self = [super init];
  if (self != nil)
    {
      _components[0] = r;
      _components[1] = g;
      _components[2] = b;
      _components[3] = a;
    }
  return self;
}

- (instancetype) initWithRed: (CGFloat)r green: (CGFloat)g blue: (CGFloat)b
{
  return [self initWithRed: r green: g blue: b alpha: 1.0];
}

- (instancetype) initWithColor: (NSColor *)color
{
  NSColor *rgb = [color colorUsingColorSpaceName: NSCalibratedRGBColorSpace];

  if (rgb == nil)
    {
      DESTROY(self);
      return nil;
    }
  return [self initWithRed: [rgb redComponent]
                     green: [rgb greenComponent]
                      blue: [rgb blueComponent]
                     alpha: [rgb alphaComponent]];
}

- (id) copyWithZone: (NSZone *)zone
{
  return RETAIN(self);
}

- (CGFloat) red
{
  return _components[0];
}

- (CGFloat) green
{
  return _components[1];
}

- (CGFloat) blue
{
  return _components[2];
}

- (CGFloat) alpha
{
  return _components[3];
}

- (size_t) numberOfComponents
{
  return 4;
}

- (const CGFloat *) components
{
  return _components;
}

- (NSString *) description
{
  return [NSString stringWithFormat: @"%g %g %g %g",
    (double)_components[0], (double)_components[1],
    (double)_components[2], (double)_components[3]];
}

@end

@implementation CIVector

+ (instancetype) vectorWithValues: (const CGFloat *)values count: (size_t)count
{
  return AUTORELEASE([[self alloc] initWithValues: values count: count]);
}

+ (instancetype) vectorWithX: (CGFloat)x
{
  return AUTORELEASE([[self alloc] initWithX: x]);
}

+ (instancetype) vectorWithX: (CGFloat)x Y: (CGFloat)y
{
  return AUTORELEASE([[self alloc] initWithX: x Y: y]);
}

+ (instancetype) vectorWithX: (CGFloat)x Y: (CGFloat)y Z: (CGFloat)z
{
  return AUTORELEASE([[self alloc] initWithX: x Y: y Z: z]);
}

+ (instancetype) vectorWithX: (CGFloat)x Y: (CGFloat)y Z: (CGFloat)z
                           W: (CGFloat)w
{
  return AUTORELEASE([[self alloc] initWithX: x Y: y Z: z W: w]);
}

+ (instancetype) vectorWithCGPoint: (CGPoint)point
{
  return AUTORELEASE([[self alloc] initWithCGPoint: point]);
}

+ (instancetype) vectorWithCGRect: (CGRect)rect
{
  return AUTORELEASE([[self alloc] initWithCGRect: rect]);
}

- (instancetype) initWithValues: (const CGFloat *)values count: (size_t)count
{
  self = [super init];
  if (self != nil)
    {
      _count = count;
      if (count > 0)
        {
          _values = NSZoneMalloc(NSDefaultMallocZone(),
                                 count * sizeof(CGFloat));
          memcpy(_values, values, count * sizeof(CGFloat));
        }
    }
  return self;
}

- (instancetype) init
{
  return [self initWithValues: NULL count: 0];
}

- (instancetype) initWithX: (CGFloat)x
{
  CGFloat v[1] = { x };

  return [self initWithValues: v count: 1];
}

- (instancetype) initWithX: (CGFloat)x Y: (CGFloat)y
{
  CGFloat v[2] = { x, y };

  return [self initWithValues: v count: 2];
}

- (instancetype) initWithX: (CGFloat)x Y: (CGFloat)y Z: (CGFloat)z
{
  CGFloat v[3] = { x, y, z };

  return [self initWithValues: v count: 3];
}

- (instancetype) initWithX: (CGFloat)x Y: (CGFloat)y Z: (CGFloat)z
                         W: (CGFloat)w
{
  CGFloat v[4] = { x, y, z, w };

  return [self initWithValues: v count: 4];
}

- (instancetype) initWithCGPoint: (CGPoint)point
{
  return [self initWithX: point.x Y: point.y];
}

- (instancetype) initWithCGRect: (CGRect)rect
{
  return [self initWithX: rect.origin.x Y: rect.origin.y
                       Z: rect.size.width W: rect.size.height];
}

- (void) dealloc
{
  if (_values != NULL)
    {
      NSZoneFree(NSDefaultMallocZone(), _values);
    }
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  return RETAIN(self);
}

- (BOOL) isEqual: (id)other
{
  CIVector *v = other;

  if (other == self)
    {
      return YES;
    }
  if (![other isKindOfClass: [CIVector class]] || v->_count != _count)
    {
      return NO;
    }
  return _count == 0
    || memcmp(_values, v->_values, _count * sizeof(CGFloat)) == 0;
}

- (NSUInteger) hash
{
  return _count;
}

- (CGFloat) valueAtIndex: (size_t)index
{
  return index < _count ? _values[index] : 0.0;
}

- (size_t) count
{
  return _count;
}

- (CGFloat) X
{
  return [self valueAtIndex: 0];
}

- (CGFloat) Y
{
  return [self valueAtIndex: 1];
}

- (CGFloat) Z
{
  return [self valueAtIndex: 2];
}

- (CGFloat) W
{
  return [self valueAtIndex: 3];
}

- (CGPoint) CGPointValue
{
  return NSMakePoint([self X], [self Y]);
}

- (CGRect) CGRectValue
{
  return NSMakeRect([self X], [self Y], [self Z], [self W]);
}

- (NSString *) description
{
  NSMutableString *s = [NSMutableString stringWithString: @"["];
  size_t i;

  for (i = 0; i < _count; i++)
    {
      [s appendFormat: (i == 0 ? @"%g" : @" %g"), (double)_values[i]];
    }
  [s appendString: @"]"];
  return s;
}

@end

@implementation CIImage

+ (instancetype) imageWithCGImage: (CGImageRef)image
{
  return AUTORELEASE([[self alloc] initWithCGImage: image]);
}

+ (instancetype) imageWithData: (NSData *)data
{
  return AUTORELEASE([[self alloc] initWithData: data]);
}

+ (instancetype) imageWithContentsOfURL: (NSURL *)url
{
  return AUTORELEASE([[self alloc] initWithContentsOfURL: url]);
}

+ (instancetype) imageWithColor: (CIColor *)color
{
  return AUTORELEASE([[self alloc] initWithColor: color]);
}

+ (instancetype) emptyImage
{
  return AUTORELEASE([[self alloc] init]);
}

- (instancetype) init
{
  self = [super init];
  if (self != nil)
    {
      _extent = NSZeroRect;
    }
  return self;
}

- (instancetype) initWithCGImage: (CGImageRef)image
{
  if (image == NULL)
    {
      DESTROY(self);
      return nil;
    }
  self = [self init];
  if (self != nil)
    {
      _CGImage = image;
    }
  return self;
}

- (instancetype) initWithBitmapImageRep: (NSBitmapImageRep *)bitmapImageRep
{
  if (bitmapImageRep == nil)
    {
      DESTROY(self);
      return nil;
    }
  self = [self init];
  if (self != nil)
    {
      ASSIGN(_bitmap, bitmapImageRep);
      _extent = NSMakeRect(0, 0, [bitmapImageRep pixelsWide],
                           [bitmapImageRep pixelsHigh]);
    }
  return self;
}

- (instancetype) initWithData: (NSData *)data
{
  NSBitmapImageRep *bitmap = nil;

  if (data != nil)
    {
      bitmap = [NSBitmapImageRep imageRepWithData: data];
    }
  return [self initWithBitmapImageRep: bitmap];
}

- (instancetype) initWithContentsOfURL: (NSURL *)url
{
  return [self initWithData: [NSData dataWithContentsOfURL: url]];
}

- (instancetype) initWithColor: (CIColor *)color
{
  if (color == nil)
    {
      DESTROY(self);
      return nil;
    }
  self = [self init];
  if (self != nil)
    {
      ASSIGN(_color, color);
      _extent = NSMakeRect(-FLT_MAX / 2, -FLT_MAX / 2, FLT_MAX, FLT_MAX);
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_bitmap);
  RELEASE(_color);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  return RETAIN(self);
}

- (NSString *) description
{
  return [NSString stringWithFormat: @"<%@: %p; extent = %@>",
    NSStringFromClass([self class]), self, NSStringFromRect(_extent)];
}

- (CGRect) extent
{
  return _extent;
}

- (CGImageRef) CGImage
{
  return _CGImage;
}

- (CIImage *) imageByApplyingFilter: (NSString *)filterName
                withInputParameters: (NSDictionary *)params
{
  CIFilter *filter = [CIFilter filterWithName: filterName
                          withInputParameters: params];

  [filter setValue: self forKey: kCIInputImageKey];
  return [filter outputImage];
}

- (CIImage *) imageByApplyingFilter: (NSString *)filterName
{
  return [self imageByApplyingFilter: filterName withInputParameters: nil];
}

- (CIImage *) imageByCroppingToRect: (CGRect)rect
{
  CIImage *image = [[[self class] alloc] init];

  ASSIGN(image->_bitmap, _bitmap);
  ASSIGN(image->_color, _color);
  image->_CGImage = _CGImage;
  image->_extent = NSIntersectionRect(_extent, rect);
  return AUTORELEASE(image);
}

- (void) drawInRect: (NSRect)rect
           fromRect: (NSRect)fromRect
          operation: (NSCompositingOperation)op
           fraction: (CGFloat)delta
{
  NSRect source = fromRect;

  if (_bitmap == nil)
    {
      return;
    }
  /* The bitmap may be larger than a cropped extent. */
  if (NSIsEmptyRect(source))
    {
      source = _extent;
    }
  [_bitmap drawInRect: rect
             fromRect: source
            operation: op
             fraction: delta
       respectFlipped: NO
                hints: nil];
}

- (void) drawAtPoint: (NSPoint)point
            fromRect: (NSRect)fromRect
           operation: (NSCompositingOperation)op
            fraction: (CGFloat)delta
{
  NSRect source = NSIsEmptyRect(fromRect) ? _extent : fromRect;

  [self drawInRect: NSMakeRect(point.x, point.y,
                               source.size.width, source.size.height)
          fromRect: source
         operation: op
          fraction: delta];
}

@end

@implementation CIFilter

+ (CIFilter *) filterWithName: (NSString *)name
{
  return [self filterWithName: name withInputParameters: nil];
}

+ (CIFilter *) filterWithName: (NSString *)name
          withInputParameters: (NSDictionary *)params
{
  CIFilter *filter;

  if (name == nil)
    {
      return nil;
    }
  filter = AUTORELEASE([[self alloc] init]);
  [filter setName: name];
  if (params != nil)
    {
      [filter->_parameters addEntriesFromDictionary: params];
    }
  return filter;
}

+ (CIFilter *) filterWithName: (NSString *)name
                keysAndValues: (id)key0, ...
{
  CIFilter *filter = [self filterWithName: name];
  va_list ap;
  id key;

  va_start(ap, key0);
  for (key = key0; key != nil; key = va_arg(ap, id))
    {
      id value = va_arg(ap, id);

      [filter setValue: value forKey: key];
    }
  va_end(ap);
  return filter;
}

+ (NSArray *) filterNamesInCategory: (NSString *)category
{
  return [NSArray array];
}

+ (NSArray *) filterNamesInCategories: (NSArray *)categories
{
  return [NSArray array];
}

- (id) init
{
  self = [super init];
  if (self != nil)
    {
      _parameters = [[NSMutableDictionary alloc] init];
      _enabled = YES;
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_name);
  RELEASE(_parameters);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  CIFilter *copy = [[[self class] allocWithZone: zone] init];

  [copy setName: _name];
  [copy->_parameters addEntriesFromDictionary: _parameters];
  copy->_enabled = _enabled;
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [coder encodeObject: _name forKey: @"CIFilterName"];
  [coder encodeObject: _parameters forKey: @"CIFilterParameters"];
  [coder encodeBool: _enabled forKey: @"CIEnabled"];
}

- (id) initWithCoder: (NSCoder *)coder
{
  self = [self init];
  if (self != nil)
    {
      NSDictionary *params = [coder decodeObjectForKey: @"CIFilterParameters"];

      [self setName: [coder decodeObjectForKey: @"CIFilterName"]];
      if (params != nil)
        {
          [_parameters addEntriesFromDictionary: params];
        }
      if ([coder containsValueForKey: @"CIEnabled"])
        {
          _enabled = [coder decodeBoolForKey: @"CIEnabled"];
        }
    }
  return self;
}

- (NSString *) description
{
  return [NSString stringWithFormat: @"<%@: %p; name = %@; %@>",
    NSStringFromClass([self class]), self, _name, _parameters];
}

- (NSString *) name
{
  return _name;
}

- (void) setName: (NSString *)name
{
  ASSIGNCOPY(_name, name);
}

- (BOOL) isEnabled
{
  return _enabled;
}

- (void) setEnabled: (BOOL)flag
{
  _enabled = flag;
}

- (NSArray *) inputKeys
{
  return [_parameters allKeys];
}

- (NSArray *) outputKeys
{
  return [NSArray arrayWithObject: kCIOutputImageKey];
}

- (NSDictionary *) attributes
{
  if (_name == nil)
    {
      return [NSDictionary dictionary];
    }
  return [NSDictionary dictionaryWithObjectsAndKeys:
    _name, kCIAttributeFilterName,
    _name, kCIAttributeFilterDisplayName,
    nil];
}

- (CIImage *) outputImage
{
  return [_parameters objectForKey: kCIInputImageKey];
}

- (void) setDefaults
{
}

/* The parameters aren't properties, so key-value coding comes here for
 * them.
 */
- (void) setValue: (id)value forUndefinedKey: (NSString *)key
{
  if (value == nil)
    {
      [_parameters removeObjectForKey: key];
    }
  else
    {
      [_parameters setObject: value forKey: key];
    }
}

- (id) valueForUndefinedKey: (NSString *)key
{
  return [_parameters objectForKey: key];
}

- (void) setNilValueForKey: (NSString *)key
{
  [_parameters removeObjectForKey: key];
}

@end
