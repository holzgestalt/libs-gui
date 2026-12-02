/* Private vector representation for GNUstep system symbols.
   This file is part of the GNUstep GUI Library and is distributed under
   the GNU Lesser General Public License, version 2 or later. */

#include "config.h"

#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>
#import "AppKit/NSAffineTransform.h"
#import "AppKit/NSBezierPath.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSGraphics.h"
#import "GSImageSymbolRep.h"

typedef enum
{
  GSSymbolChevronUp, GSSymbolChevronDown, GSSymbolChevronLeft,
  GSSymbolChevronRight, GSSymbolXmark, GSSymbolPlus, GSSymbolMinus,
  GSSymbolCheckmark, GSSymbolCircle, GSSymbolSquare, GSSymbolSearch,
  GSSymbolHammer, GSSymbolEraser, GSSymbolSliders, GSSymbolPlay, GSSymbolStop
} GSSymbolShape;

static const struct
{
  NSString *name;
  GSSymbolShape shape;
} systemSymbols[] = {
  { @"chevron.up", GSSymbolChevronUp },
  { @"chevron.down", GSSymbolChevronDown },
  { @"chevron.left", GSSymbolChevronLeft },
  { @"chevron.right", GSSymbolChevronRight },
  { @"xmark", GSSymbolXmark },
  { @"multiply", GSSymbolXmark },
  { @"plus", GSSymbolPlus },
  { @"minus", GSSymbolMinus },
  { @"checkmark", GSSymbolCheckmark },
  { @"circle", GSSymbolCircle },
  { @"square", GSSymbolSquare },
  { @"magnifyingglass", GSSymbolSearch },
  { @"hammer", GSSymbolHammer },
  { @"eraser", GSSymbolEraser },
  { @"slider.horizontal.3", GSSymbolSliders },
  { @"play.fill", GSSymbolPlay },
  { @"stop.fill", GSSymbolStop }
};

static void
addLine(NSBezierPath *path, NSPoint start, NSPoint end)
{
  [path moveToPoint: start];
  [path lineToPoint: end];
}

/* Draw in a 16-unit square and scale to the image's point size. */
static void
drawSymbol(GSSymbolShape shape, CGFloat strokeWidth)
{
  NSBezierPath *path = [NSBezierPath bezierPath];
  BOOL filled = NO;

  switch (shape)
    {
      case GSSymbolChevronUp:
        [path appendBezierPathWithPoints: (NSPoint[]){{3.5, 6}, {8, 10.5}, {12.5, 6}}
                                   count: 3];
        break;
      case GSSymbolChevronDown:
        [path appendBezierPathWithPoints: (NSPoint[]){{3.5, 10}, {8, 5.5}, {12.5, 10}}
                                   count: 3];
        break;
      case GSSymbolChevronLeft:
        [path appendBezierPathWithPoints: (NSPoint[]){{10, 3.5}, {5.5, 8}, {10, 12.5}}
                                   count: 3];
        break;
      case GSSymbolChevronRight:
        [path appendBezierPathWithPoints: (NSPoint[]){{6, 3.5}, {10.5, 8}, {6, 12.5}}
                                   count: 3];
        break;
      case GSSymbolXmark:
        addLine(path, NSMakePoint(4, 4), NSMakePoint(12, 12));
        addLine(path, NSMakePoint(4, 12), NSMakePoint(12, 4));
        break;
      case GSSymbolPlus:
        addLine(path, NSMakePoint(8, 3), NSMakePoint(8, 13));
        addLine(path, NSMakePoint(3, 8), NSMakePoint(13, 8));
        break;
      case GSSymbolMinus:
        addLine(path, NSMakePoint(3, 8), NSMakePoint(13, 8));
        break;
      case GSSymbolCheckmark:
        [path appendBezierPathWithPoints: (NSPoint[]){{3, 7.5}, {6.5, 4}, {13, 11.5}}
                                   count: 3];
        break;
      case GSSymbolCircle:
        [path appendBezierPathWithOvalInRect: NSMakeRect(2.5, 2.5, 11, 11)];
        break;
      case GSSymbolSquare:
        [path appendBezierPathWithRoundedRect: NSMakeRect(2.5, 2.5, 11, 11)
                                       xRadius: 2 yRadius: 2];
        break;
      case GSSymbolSearch:
        [path appendBezierPathWithOvalInRect: NSMakeRect(2.5, 5, 8.5, 8.5)];
        addLine(path, NSMakePoint(10, 6), NSMakePoint(13.5, 2.5));
        break;
      case GSSymbolHammer:
        [path appendBezierPathWithPoints: (NSPoint[]){{5.5, 11}, {8, 13.5}, {13.5, 8}, {11, 5.5}}
                                   count: 4];
        [path closePath];
        addLine(path, NSMakePoint(8.25, 8.25), NSMakePoint(2.75, 2.75));
        break;
      case GSSymbolEraser:
        [path appendBezierPathWithPoints: (NSPoint[]){{2.5, 6}, {10, 13.5}, {14, 9.5},
                                                     {7, 2.5}, {6, 2.5}}
                                   count: 5];
        [path closePath];
        addLine(path, NSMakePoint(5.5, 9), NSMakePoint(9.5, 5));
        break;
      case GSSymbolSliders:
        for (NSInteger row = 0; row < 3; row++)
          {
            CGFloat y = 4 + row * 4;
            CGFloat handle = row == 1 ? 10 : 6;
            addLine(path, NSMakePoint(2.5, y), NSMakePoint(13.5, y));
            addLine(path, NSMakePoint(handle, y - 1.25), NSMakePoint(handle, y + 1.25));
          }
        break;
      case GSSymbolPlay:
        [path appendBezierPathWithPoints: (NSPoint[]){{4, 2.5}, {13.5, 8}, {4, 13.5}}
                                   count: 3];
        [path closePath];
        filled = YES;
        break;
      case GSSymbolStop:
        [path appendBezierPathWithRoundedRect: NSMakeRect(2.75, 2.75, 10.5, 10.5)
                                       xRadius: 1.25 yRadius: 1.25];
        filled = YES;
        break;
    }

  [path setLineCapStyle: NSRoundLineCapStyle];
  [path setLineJoinStyle: NSRoundLineJoinStyle];
  [path setLineWidth: strokeWidth];
  if (filled)
    {
      [path fill];
    }
  [path stroke];
}

@implementation GSImageSymbolRep

- (instancetype) initWithSymbolName: (NSString *)name
                      configuration: (NSImageSymbolConfiguration *)configuration
{
  self = [super init];
  if (self == nil)
    {
      return nil;
    }

  for (NSUInteger i = 0; i < sizeof(systemSymbols) / sizeof(systemSymbols[0]); i++)
    {
      if ([systemSymbols[i].name isEqualToString: name])
        {
          _symbolName = [systemSymbols[i].name copy];
          _shape = systemSymbols[i].shape;
          _configuration = configuration != nil ? [configuration copy]
            : [NSImageSymbolConfiguration new];
          CGFloat size = [_configuration _symbolSize];
          [self setSize: NSMakeSize(size, size)];
          [self setAlpha: YES];
          [self setColorSpaceName: NSDeviceRGBColorSpace];
          return self;
        }
    }

  RELEASE(self);
  return nil;
}

- (void) dealloc
{
  RELEASE(_symbolName);
  RELEASE(_configuration);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  GSImageSymbolRep *copy = [super copyWithZone: zone];
  copy->_symbolName = [_symbolName copyWithZone: zone];
  copy->_configuration = [_configuration copyWithZone: zone];
  return copy;
}

- (NSString *) symbolName
{
  return _symbolName;
}

- (NSImageSymbolConfiguration *) symbolConfiguration
{
  return _configuration;
}

- (BOOL) draw
{
  [NSGraphicsContext saveGraphicsState];
  NSAffineTransform *transform = [NSAffineTransform transform];
  [transform scaleXBy: _size.width / 16.0 yBy: _size.height / 16.0];
  [transform concat];
  [[NSColor blackColor] set];
  drawSymbol(_shape, [_configuration _symbolStrokeWidth]);
  [NSGraphicsContext restoreGraphicsState];
  return YES;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      [coder encodeObject: _symbolName forKey: @"GSSymbolName"];
      [coder encodeObject: _configuration forKey: @"GSSymbolConfiguration"];
    }
  else
    {
      [coder encodeObject: _symbolName];
      [coder encodeObject: _configuration];
    }
}

- (instancetype) initWithCoder: (NSCoder *)coder
{
  NSString *name;
  NSImageSymbolConfiguration *configuration;
  if ([coder allowsKeyedCoding])
    {
      name = [coder decodeObjectOfClass: [NSString class] forKey: @"GSSymbolName"];
      configuration = [coder decodeObjectOfClass: [NSImageSymbolConfiguration class]
                                         forKey: @"GSSymbolConfiguration"];
    }
  else
    {
      name = [coder decodeObject];
      configuration = [coder decodeObject];
    }
  return [self initWithSymbolName: name configuration: configuration];
}

@end
