#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/NSAffineTransform.h>
#import <AppKit/NSBezierPath.h>
#include <math.h>

static BOOL
isPoint(NSPoint p, CGFloat x, CGFloat y)
{
  return fabs(p.x - x) < 0.001 && fabs(p.y - y) < 0.001;
}

/* An arch from (0,0) to (10,0), 5 high, and one below it, back to (0,0). */
static NSBezierPath *
lens(void)
{
  NSBezierPath	*p = [NSBezierPath bezierPath];

  [p moveToPoint: NSMakePoint(0, 0)];
  [p curveToPoint: NSMakePoint(10, 0) controlPoint: NSMakePoint(5, 10)];
  [p relativeCurveToPoint: NSMakePoint(-10, 0)
	     controlPoint: NSMakePoint(-3, -10)];
  return p;
}

static BOOL
isLens(NSBezierPath *p)
{
  NSPoint	pts[3];

  return [p elementCount] == 3
    && [p elementAtIndex: 1 associatedPoints: pts]
      == NSBezierPathElementQuadraticCurveTo
    && isPoint(pts[0], 5, 10) && isPoint(pts[1], 10, 0)
    && [p elementAtIndex: 2 associatedPoints: pts]
      == NSBezierPathElementQuadraticCurveTo
    && isPoint(pts[0], 7, -10) && isPoint(pts[1], 0, 0);
}

int main(void)
{
  START_SET("NSBezierPath quadratic curves")
  NSBezierPath		*p = lens();
  NSBezierPath		*q;
  NSAffineTransform	*t;
  NSPoint		pts[3];
  NSRect		r;

  PASS(isLens(p), "the elements have the control point and the end point");
  PASS(isPoint([p currentPoint], 0, 0), "the current point is the end point");
  r = [p bounds];
  PASS(isPoint(r.origin, 0, -5) && fabs(r.size.width - 10) < 0.001
    && fabs(r.size.height - 10) < 0.001, "the bounds are those of the curves");
  r = [p controlPointBounds];
  PASS(isPoint(r.origin, 0, -10) && fabs(r.size.height - 20) < 0.001,
    "the control point bounds have the control points");
  PASS([p containsPoint: NSMakePoint(5, 4.8)]
    && ![p containsPoint: NSMakePoint(1, 3)], "containsPoint: follows the curve");

  q = [NSBezierPath bezierPath];
  [q appendBezierPath: p];
  PASS(isLens(q), "appending keeps them");
  PASS(isLens([[p copy] autorelease]), "copying keeps them");
  PASS(isLens([NSKeyedUnarchiver unarchiveObjectWithData:
    [NSKeyedArchiver archivedDataWithRootObject: p]]),
    "keyed archiving keeps them");
  PASS(isLens([NSUnarchiver unarchiveObjectWithData:
    [NSArchiver archivedDataWithRootObject: p]]), "archiving keeps them");

  q = [p bezierPathByFlatteningPath];
  PASS([q elementCount] > 4
    && [q elementAtIndex: 1] == NSBezierPathElementLineTo
    && isPoint([q currentPoint], 0, 0), "flattening makes lines");

  q = [p bezierPathByReversingPath];
  PASS([q elementAtIndex: 1 associatedPoints: pts]
    == NSBezierPathElementQuadraticCurveTo
    && isPoint(pts[0], 7, -10) && isPoint(pts[1], 10, 0)
    && [q elementAtIndex: 2 associatedPoints: pts]
      == NSBezierPathElementQuadraticCurveTo
    && isPoint(pts[0], 5, 10) && isPoint(pts[1], 0, 0),
    "reversing keeps each curve's control point");

  q = [NSBezierPath bezierPath];
  [q moveToPoint: NSMakePoint(0, 0)];
  [q curveToPoint: NSMakePoint(3, 0)
    controlPoint1: NSMakePoint(1, 1)
    controlPoint2: NSMakePoint(2, 1)];
  [q curveToPoint: NSMakePoint(6, 0)
    controlPoint1: NSMakePoint(4, 2)
    controlPoint2: NSMakePoint(5, 2)];
  q = [q bezierPathByReversingPath];
  [q elementAtIndex: 1 associatedPoints: pts];
  PASS(isPoint(pts[0], 5, 2) && isPoint(pts[1], 4, 2) && isPoint(pts[2], 3, 0),
    "reversing keeps each cubic curve's control points");

  t = [NSAffineTransform transform];
  [t translateXBy: 1 yBy: 2];
  [p transformUsingAffineTransform: t];
  [p elementAtIndex: 1 associatedPoints: pts];
  PASS(isPoint(pts[0], 6, 12) && isPoint(pts[1], 11, 2), "transforming moves them");

  END_SET("NSBezierPath quadratic curves")
  return 0;
}
