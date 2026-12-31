/*
   CAShapeLayer.m

   Core Animation's layer that draws a path.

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
#import "QuartzCore/CAShapeLayer.h"
#import "AppKit/NSBezierPath.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSGraphics.h"

CAShapeLayerFillRule const kCAFillRuleNonZero = @"non-zero";
CAShapeLayerFillRule const kCAFillRuleEvenOdd = @"even-odd";
CAShapeLayerLineCap const kCALineCapButt = @"butt";
CAShapeLayerLineCap const kCALineCapRound = @"round";
CAShapeLayerLineCap const kCALineCapSquare = @"square";
CAShapeLayerLineJoin const kCALineJoinMiter = @"miter";
CAShapeLayerLineJoin const kCALineJoinRound = @"round";
CAShapeLayerLineJoin const kCALineJoinBevel = @"bevel";

/* Opal's paths are Objective-C objects, and Opal is loaded on its own: the
   path's elements are read from the object. */
@interface NSObject (GSOpalPath)
- (NSUInteger) count;
- (int) elementTypeAtIndex: (NSUInteger)index points: (NSPoint *)outPoints;
@end

enum
{
  GSPathMoveTo = 0,
  GSPathLineTo = 1,
  GSPathQuadCurveTo = 2,
  GSPathCurveTo = 3,
  GSPathClose = 4
};

static NSBezierPath *
bezierPathFromCGPath(CGPathRef path)
{
  id object = (id)path;
  NSBezierPath *bezier = [NSBezierPath bezierPath];
  NSUInteger i, count;
  NSPoint last = NSZeroPoint;

  if (![object respondsToSelector: @selector(elementTypeAtIndex:points:)])
    {
      return nil;
    }
  count = [object count];
  for (i = 0; i < count; i++)
    {
      NSPoint p[3];

      switch ([object elementTypeAtIndex: i points: p])
        {
          case GSPathMoveTo:
            [bezier moveToPoint: p[0]];
            last = p[0];
            break;
          case GSPathLineTo:
            [bezier lineToPoint: p[0]];
            last = p[0];
            break;
          case GSPathQuadCurveTo:
            /* The cubic curve with the same shape. */
            [bezier curveToPoint: p[1]
                   controlPoint1: NSMakePoint(last.x + 2 * (p[0].x - last.x) / 3,
                                              last.y + 2 * (p[0].y - last.y) / 3)
                   controlPoint2: NSMakePoint(p[1].x + 2 * (p[0].x - p[1].x) / 3,
                                              p[1].y + 2 * (p[0].y - p[1].y) / 3)];
            last = p[1];
            break;
          case GSPathCurveTo:
            [bezier curveToPoint: p[2] controlPoint1: p[0] controlPoint2: p[1]];
            last = p[2];
            break;
          case GSPathClose:
            [bezier closePath];
            break;
        }
    }
  return bezier;
}

/* Opal's CGColorRef and CGPathRef are Objective-C objects, but not declared
   as ones, so ASSIGN() can't be used for them. */
static void
setObject(const void **ivar, const void *value)
{
  id old = (id)*ivar;

  *ivar = (const void *)RETAIN((id)value);
  RELEASE(old);
}

@implementation CAShapeLayer

- (id) init
{
  if ((self = [super init]) != nil)
    {
      _fillColor = (CGColorRef)RETAIN((id)[[NSColor blackColor] CGColor]);
      _fillRule = RETAIN(kCAFillRuleNonZero);
      _strokeEnd = 1;
      _lineWidth = 1;
      _miterLimit = 10;
      _lineCap = RETAIN(kCALineCapButt);
      _lineJoin = RETAIN(kCALineJoinMiter);
    }
  return self;
}

- (id) initWithLayer: (id)layer
{
  if ((self = [super initWithLayer: layer]) != nil
      && [layer isKindOfClass: [CAShapeLayer class]])
    {
      CAShapeLayer *other = layer;

      setObject((const void **)&_path, other->_path);
      setObject((const void **)&_fillColor, other->_fillColor);
      setObject((const void **)&_strokeColor, other->_strokeColor);
      ASSIGNCOPY(_fillRule, other->_fillRule);
      _strokeStart = other->_strokeStart;
      _strokeEnd = other->_strokeEnd;
      _lineWidth = other->_lineWidth;
      _miterLimit = other->_miterLimit;
      ASSIGNCOPY(_lineCap, other->_lineCap);
      ASSIGNCOPY(_lineJoin, other->_lineJoin);
      _lineDashPhase = other->_lineDashPhase;
      ASSIGNCOPY(_lineDashPattern, other->_lineDashPattern);
    }
  return self;
}

+ (BOOL) needsDisplayForKey: (NSString *)key
{
  static NSSet *keys = nil;

  if (keys == nil)
    {
      keys = [[NSSet alloc] initWithObjects: @"path", @"fillColor",
        @"strokeColor", @"strokeStart", @"strokeEnd", @"lineWidth",
        @"miterLimit", @"lineDashPhase", nil];
    }
  return [keys containsObject: key] || [super needsDisplayForKey: key];
}

- (void) dealloc
{
  RELEASE((id)_path);
  RELEASE((id)_fillColor);
  RELEASE((id)_strokeColor);
  RELEASE(_fillRule);
  RELEASE(_lineCap);
  RELEASE(_lineJoin);
  RELEASE(_lineDashPattern);
  [super dealloc];
}

- (void) drawInContext: (CGContextRef)ctx
{
  NSBezierPath *bezier = _path != NULL ? bezierPathFromCGPath(_path) : nil;

  if (bezier != nil)
    {
      NSColor *fill = _fillColor ? [NSColor colorWithCGColor: _fillColor] : nil;
      NSColor *stroke
        = _strokeColor ? [NSColor colorWithCGColor: _strokeColor] : nil;

      [NSGraphicsContext saveGraphicsState];
      if (fill != nil)
        {
          [bezier setWindingRule:
            [_fillRule isEqualToString: kCAFillRuleEvenOdd]
            ? NSEvenOddWindingRule : NSNonZeroWindingRule];
          [fill set];
          [bezier fill];
        }
      if (stroke != nil && _lineWidth > 0 && _strokeEnd > _strokeStart)
        {
          NSUInteger count = [_lineDashPattern count];

          [bezier setLineWidth: _lineWidth];
          [bezier setMiterLimit: _miterLimit];
          [bezier setLineCapStyle:
            [_lineCap isEqualToString: kCALineCapRound] ? NSRoundLineCapStyle
            : [_lineCap isEqualToString: kCALineCapSquare]
            ? NSSquareLineCapStyle : NSButtLineCapStyle];
          [bezier setLineJoinStyle:
            [_lineJoin isEqualToString: kCALineJoinRound] ? NSRoundLineJoinStyle
            : [_lineJoin isEqualToString: kCALineJoinBevel]
            ? NSBevelLineJoinStyle : NSMiterLineJoinStyle];
          if (count > 0)
            {
              CGFloat dashes[count];
              NSUInteger i;

              for (i = 0; i < count; i++)
                {
                  dashes[i] = [[_lineDashPattern objectAtIndex: i] doubleValue];
                }
              [bezier setLineDash: dashes count: count phase: _lineDashPhase];
            }
          [stroke set];
          [bezier stroke];
        }
      [NSGraphicsContext restoreGraphicsState];
    }
  [super drawInContext: ctx];
}

#define SETTER(name, type, ivar) \
- (void) name: (type)value \
{ \
  if (ivar != value) { ivar = value; [self setNeedsDisplay]; } \
}

- (CGPathRef) path { return _path; }
- (void) setPath: (CGPathRef)path
{
  if (path != _path)
    {
      setObject((const void **)&_path, path);
      [self setNeedsDisplay];
    }
}
- (CGColorRef) fillColor { return _fillColor; }
- (void) setFillColor: (CGColorRef)color
{
  setObject((const void **)&_fillColor, color);
  [self setNeedsDisplay];
}
- (CGColorRef) strokeColor { return _strokeColor; }
- (void) setStrokeColor: (CGColorRef)color
{
  setObject((const void **)&_strokeColor, color);
  [self setNeedsDisplay];
}
- (CAShapeLayerFillRule) fillRule { return _fillRule; }
- (void) setFillRule: (CAShapeLayerFillRule)rule
{
  ASSIGNCOPY(_fillRule, rule);
  [self setNeedsDisplay];
}
- (CAShapeLayerLineCap) lineCap { return _lineCap; }
- (void) setLineCap: (CAShapeLayerLineCap)cap
{
  ASSIGNCOPY(_lineCap, cap);
  [self setNeedsDisplay];
}
- (CAShapeLayerLineJoin) lineJoin { return _lineJoin; }
- (void) setLineJoin: (CAShapeLayerLineJoin)join
{
  ASSIGNCOPY(_lineJoin, join);
  [self setNeedsDisplay];
}
- (NSArray *) lineDashPattern { return _lineDashPattern; }
- (void) setLineDashPattern: (NSArray *)pattern
{
  ASSIGNCOPY(_lineDashPattern, pattern);
  [self setNeedsDisplay];
}
- (CGFloat) strokeStart { return _strokeStart; }
SETTER(setStrokeStart, CGFloat, _strokeStart)
- (CGFloat) strokeEnd { return _strokeEnd; }
SETTER(setStrokeEnd, CGFloat, _strokeEnd)
- (CGFloat) lineWidth { return _lineWidth; }
SETTER(setLineWidth, CGFloat, _lineWidth)
- (CGFloat) miterLimit { return _miterLimit; }
SETTER(setMiterLimit, CGFloat, _miterLimit)
- (CGFloat) lineDashPhase { return _lineDashPhase; }
SETTER(setLineDashPhase, CGFloat, _lineDashPhase)

@end
