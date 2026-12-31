/*
   A cubic Bézier timing function for animations.

   Copyright (C) 2026 Free Software Foundation, Inc.
   This file is part of the GNUstep GUI Library, licensed under the GNU
   Lesser General Public License, version 2 or (at your option) any later version.
*/

#import "QuartzCore/CAMediaTimingFunction.h"
#import "QuartzCore/CALayer.h"
#import "GSLayerAnimation.h"
#include <math.h>
#if !defined(__APPLE__)
#import <Foundation/NSCoder.h>
#import <Foundation/NSException.h>
#import <Foundation/NSString.h>

CAMediaTimingFunctionName const kCAMediaTimingFunctionLinear = @"linear";
CAMediaTimingFunctionName const kCAMediaTimingFunctionEaseIn = @"easeIn";
CAMediaTimingFunctionName const kCAMediaTimingFunctionEaseOut = @"easeOut";
CAMediaTimingFunctionName const kCAMediaTimingFunctionEaseInEaseOut = @"easeInEaseOut";
CAMediaTimingFunctionName const kCAMediaTimingFunctionDefault = @"default";

@implementation CAMediaTimingFunction

+ (instancetype) functionWithName: (CAMediaTimingFunctionName)name
{
  if ([name isEqualToString: kCAMediaTimingFunctionLinear])
    return [self functionWithControlPoints: 0 : 0 : 1 : 1];
  if ([name isEqualToString: kCAMediaTimingFunctionEaseIn])
    return [self functionWithControlPoints: 0.42 : 0 : 1 : 1];
  if ([name isEqualToString: kCAMediaTimingFunctionEaseOut])
    return [self functionWithControlPoints: 0 : 0 : 0.58 : 1];
  if ([name isEqualToString: kCAMediaTimingFunctionEaseInEaseOut])
    return [self functionWithControlPoints: 0.42 : 0 : 0.58 : 1];
  if ([name isEqualToString: kCAMediaTimingFunctionDefault])
    return [self functionWithControlPoints: 0.25 : 0.1 : 0.25 : 1];

  [NSException raise: @"CAMediaTimingFunctionInvalid"
              format: @"Unknown timing function name: %@", name];
  return nil;
}

+ (instancetype) functionWithControlPoints: (float)c1x : (float)c1y
                                          : (float)c2x : (float)c2y
{
  return AUTORELEASE([[self alloc] initWithControlPoints: c1x : c1y : c2x : c2y]);
}

- (instancetype) initWithControlPoints: (float)c1x : (float)c1y
                                      : (float)c2x : (float)c2y
{
  self = [super init];
  if (self != nil)
    {
      _controlPoints[0] = c1x;
      _controlPoints[1] = c1y;
      _controlPoints[2] = c2x;
      _controlPoints[3] = c2y;
    }
  return self;
}

- (void) getControlPointAtIndex: (size_t)index values: (float *)values
{
  if (index > 3)
    {
      [NSException raise: @"CAMediaTimingFunctionInvalidControlPoint"
                  format: @"Control point index %lu is out of range", (unsigned long)index];
      return;
    }
  if (index == 0 || index == 3)
    {
      values[0] = values[1] = index == 0 ? 0 : 1;
    }
  else
    {
      values[0] = _controlPoints[2 * (index - 1)];
      values[1] = _controlPoints[2 * (index - 1) + 1];
    }
}

/* The curve is a cubic Bézier from 0,0 to 1,1: find the parameter where
   its x is x, by Newton's method, or by bisection where that fails. */
- (double) _gsValueAt: (double)x
{
  double ax, bx, cx, ay, by, cy, t, lo = 0, hi = 1;
  int i;

  if (x <= 0 || x >= 1)
    {
      return x <= 0 ? 0 : 1;
    }
  cx = 3 * _controlPoints[0];
  bx = 3 * (_controlPoints[2] - _controlPoints[0]) - cx;
  ax = 1 - cx - bx;
  cy = 3 * _controlPoints[1];
  by = 3 * (_controlPoints[3] - _controlPoints[1]) - cy;
  ay = 1 - cy - by;
  t = x;
  for (i = 0; i < 8; i++)
    {
      double err = ((ax * t + bx) * t + cx) * t - x;
      double slope = (3 * ax * t + 2 * bx) * t + cx;

      if (fabs(err) < 1e-7)
        {
          return ((ay * t + by) * t + cy) * t;
        }
      if (fabs(slope) < 1e-6)
        {
          break;
        }
      t -= err / slope;
    }
  t = x;
  for (i = 0; i < 60 && hi - lo > 1e-7; i++)
    {
      double v = ((ax * t + bx) * t + cx) * t;

      if (v < x)
        {
          lo = t;
        }
      else
        {
          hi = t;
        }
      t = (lo + hi) / 2;
    }
  return ((ay * t + by) * t + cy) * t;
}

+ (BOOL) supportsSecureCoding
{
  return YES;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      [coder encodeFloat: _controlPoints[0] forKey: @"c1x"];
      [coder encodeFloat: _controlPoints[1] forKey: @"c1y"];
      [coder encodeFloat: _controlPoints[2] forKey: @"c2x"];
      [coder encodeFloat: _controlPoints[3] forKey: @"c2y"];
    }
  else
    {
      [coder encodeArrayOfObjCType: @encode(float) count: 4 at: _controlPoints];
    }
}

- (instancetype) initWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    return [self initWithControlPoints: [coder decodeFloatForKey: @"c1x"]
                                     : [coder decodeFloatForKey: @"c1y"]
                                     : [coder decodeFloatForKey: @"c2x"]
                                     : [coder decodeFloatForKey: @"c2y"]];

  float points[4];
  [coder decodeArrayOfObjCType: @encode(float) count: 4 at: points];
  return [self initWithControlPoints: points[0] : points[1] : points[2] : points[3]];
}

@end
#endif
