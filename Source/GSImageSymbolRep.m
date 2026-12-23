/* Private vector representation for GNUstep system symbols.
   This file is part of the GNUstep GUI Library and is distributed under
   the GNU Lesser General Public License, version 2 or later. */

#include "config.h"

#include <math.h>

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
  GSSymbolHammer, GSSymbolEraser, GSSymbolSliders, GSSymbolPlay, GSSymbolStop,
  GSSymbolFilterCircle, GSSymbolFilterCircleFill, GSSymbolExclamationOctagon,
  GSSymbolExclamationOctagonFill, GSSymbolDocText,
  GSSymbolBin, GSSymbolXmarkBin, GSSymbolCurvePath,
  GSSymbolSidebarLeft, GSSymbolSidebarRight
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
  { @"stop.fill", GSSymbolStop },
  { @"line.3.horizontal.decrease.circle", GSSymbolFilterCircle },
  { @"line.3.horizontal.decrease.circle.fill", GSSymbolFilterCircleFill },
  { @"exclamationmark.octagon", GSSymbolExclamationOctagon },
  { @"exclamationmark.octagon.fill", GSSymbolExclamationOctagonFill },
  { @"doc.text", GSSymbolDocText },
  { @"trash", GSSymbolBin },
  { @"xmark.bin", GSSymbolXmarkBin },
  { @"point.bottomleft.forward.to.point.topright.scurvepath", GSSymbolCurvePath },
  { @"sidebar.left", GSSymbolSidebarLeft },
  { @"sidebar.leading", GSSymbolSidebarLeft },
  { @"sidebar.right", GSSymbolSidebarRight },
  { @"sidebar.trailing", GSSymbolSidebarRight }
};

static void
addLine(NSBezierPath *path, NSPoint start, NSPoint end)
{
  [path moveToPoint: start];
  [path lineToPoint: end];
}

/* An octagon with a flat top, around the centre of the 16-unit square. */
static void
addOctagon(NSBezierPath *path, CGFloat radius)
{
  for (NSInteger i = 0; i < 8; i++)
    {
      CGFloat angle = M_PI / 8 + i * M_PI / 4;
      NSPoint point = NSMakePoint(8 + radius * cos(angle), 8 + radius * sin(angle));

      if (i == 0)
        [path moveToPoint: point];
      else
        [path lineToPoint: point];
    }
  [path closePath];
}

/* An exclamation mark's bar and dot, as shapes to fill. */
static void
addExclamationMark(NSBezierPath *path, CGFloat width)
{
  [path appendBezierPathWithRoundedRect: NSMakeRect(8 - width / 2, 7 - width / 2,
                                                    width, 4 + width)
                                 xRadius: width / 2 yRadius: width / 2];
  [path appendBezierPathWithOvalInRect: NSMakeRect(8 - width * 0.6, 4.4 - width * 0.6,
                                                   width * 1.2, width * 1.2)];
}

/* Draw in a 16-unit square and scale to the image's point size. */
static void
drawSymbol(GSSymbolShape shape, CGFloat strokeWidth)
{
  NSBezierPath *path = [NSBezierPath bezierPath];
  BOOL filled = NO;
  BOOL stroked = YES;
  NSBezierPath *marks = nil;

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
      case GSSymbolFilterCircle:
        /* Three lines, each shorter than the one above, in a circle. */
        [path appendBezierPathWithOvalInRect: NSMakeRect(1.5, 1.5, 13, 13)];
        for (NSInteger row = 0; row < 3; row++)
          {
            CGFloat y = 10.6 - row * 2.6;
            CGFloat half = 3.25 - row * 1.25;
            addLine(path, NSMakePoint(8 - half, y), NSMakePoint(8 + half, y));
          }
        break;
      case GSSymbolFilterCircleFill:
        /* A filled circle, with the lines cut out of it. */
        [path appendBezierPathWithOvalInRect: NSMakeRect(1, 1, 14, 14)];
        for (NSInteger row = 0; row < 3; row++)
          {
            CGFloat y = 10.6 - row * 2.6;
            CGFloat half = 3.25 - row * 1.25;
            CGFloat width = strokeWidth;
            [path appendBezierPathWithRoundedRect:
                    NSMakeRect(8 - half - width / 2, y - width / 2,
                               2 * half + width, width)
                                           xRadius: width / 2 yRadius: width / 2];
          }
        [path setWindingRule: NSEvenOddWindingRule];
        filled = YES;
        stroked = NO;
        break;
      case GSSymbolExclamationOctagon:
        addOctagon(path, 6.6);
        marks = [NSBezierPath bezierPath];
        addExclamationMark(marks, strokeWidth);
        break;
      case GSSymbolExclamationOctagonFill:
        /* A filled octagon, with the mark cut out of it. */
        addOctagon(path, 7.2);
        addExclamationMark(path, strokeWidth);
        [path setWindingRule: NSEvenOddWindingRule];
        filled = YES;
        stroked = NO;
        break;
      case GSSymbolDocText:
        /* A page, and lines of text on it. */
        [path appendBezierPathWithRoundedRect: NSMakeRect(3, 1.5, 10, 13)
                                       xRadius: 2 yRadius: 2];
        addLine(path, NSMakePoint(6, 10.5), NSMakePoint(10, 10.5));
        addLine(path, NSMakePoint(6, 8), NSMakePoint(10, 8));
        addLine(path, NSMakePoint(6, 5.5), NSMakePoint(8.5, 5.5));
        break;
      case GSSymbolCurvePath:
        /* A curve between two points. */
        [path appendBezierPathWithOvalInRect: NSMakeRect(1.5, 1.5, 3, 3)];
        [path appendBezierPathWithOvalInRect: NSMakeRect(11.5, 11.5, 3, 3)];
        [path moveToPoint: NSMakePoint(4.5, 3)];
        [path curveToPoint: NSMakePoint(11.5, 13)
             controlPoint1: NSMakePoint(13, 3)
             controlPoint2: NSMakePoint(3, 13)];
        break;
      case GSSymbolSidebarLeft:
      case GSSymbolSidebarRight:
        /* A window, and the sidebar inside it with two rows. */
        {
          CGFloat divider = shape == GSSymbolSidebarLeft ? 6 : 10;
          CGFloat rowStart = shape == GSSymbolSidebarLeft ? 3.5 : 11.5;

          [path appendBezierPathWithRoundedRect: NSMakeRect(1.5, 2.5, 13, 11)
                                         xRadius: 2 yRadius: 2];
          addLine(path, NSMakePoint(divider, 2.5), NSMakePoint(divider, 13.5));
          addLine(path, NSMakePoint(rowStart, 11), NSMakePoint(rowStart + 1, 11));
          addLine(path, NSMakePoint(rowStart, 9), NSMakePoint(rowStart + 1, 9));
        }
        break;
      case GSSymbolBin:
      case GSSymbolXmarkBin:
        /* The lid with its handle, and the bin below it. */
        addLine(path, NSMakePoint(2.5, 12), NSMakePoint(13.5, 12));
        addLine(path, NSMakePoint(6.5, 14), NSMakePoint(9.5, 14));
        [path appendBezierPathWithPoints: (NSPoint[]){{3.5, 12}, {4.5, 2}, {11.5, 2}, {12.5, 12}}
                                   count: 4];
        if (shape == GSSymbolBin)
          {
            addLine(path, NSMakePoint(6.75, 9.5), NSMakePoint(6.75, 4.5));
            addLine(path, NSMakePoint(9.25, 9.5), NSMakePoint(9.25, 4.5));
          }
        else
          {
            addLine(path, NSMakePoint(6.4, 5.4), NSMakePoint(9.6, 8.6));
            addLine(path, NSMakePoint(6.4, 8.6), NSMakePoint(9.6, 5.4));
          }
        break;
    }

  [path setLineCapStyle: NSRoundLineCapStyle];
  [path setLineJoinStyle: NSRoundLineJoinStyle];
  [path setLineWidth: strokeWidth];
  if (filled)
    {
      [path fill];
    }
  if (stroked)
    {
      [path stroke];
    }
  [marks fill];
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
