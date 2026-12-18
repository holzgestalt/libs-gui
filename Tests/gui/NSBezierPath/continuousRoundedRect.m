#include "Testing.h"
#include <Foundation/NSAutoreleasePool.h>
#include <AppKit/NSBezierPath.h>
#include <math.h>

int main(void)
{
  START_SET("NSBezierPath continuous rounded rectangle")
  NSRect rect = NSMakeRect(10, 20, 100, 60);
  NSBezierPath *path = [NSBezierPath bezierPathWithContinuousRoundedRect: rect
                                                                xRadius: 12
                                                                yRadius: 8];
  NSPoint start[3], first[3], second[3];

  PASS(NSEqualRects([path bounds], rect), "the path fills the rectangle bounds");
  PASS([path elementCount] >= 13
    && [path elementAtIndex: 12] == NSClosePathBezierPathElement,
    "the path is closed");
  PASS([path containsPoint: NSMakePoint(60, 50)]
    && ![path containsPoint: NSMakePoint(11, 79)],
    "the path includes the center and excludes the outer corner");

  [path elementAtIndex: 0 associatedPoints: start];
  PASS([path elementAtIndex: 1 associatedPoints: first] == NSCurveToBezierPathElement
    && [path elementAtIndex: 2 associatedPoints: second] == NSCurveToBezierPathElement,
    "the corner consists of two cubic curves");
  PASS(start[0].y == first[0].y && first[0].y == first[1].y
    && second[0].x == second[1].x && second[1].x == second[2].x,
    "the corner has zero curvature at both straight edges");
  PASS(fabs(first[2].x - (first[1].x + second[0].x) / 2) < 0.000001
    && fabs(first[2].y - (first[1].y + second[0].y) / 2) < 0.000001,
    "the two cubic curves join with matching tangents");

  path = [NSBezierPath bezierPathWithContinuousRoundedRect: rect
                                                   xRadius: 500 yRadius: 50];
  PASS(NSEqualRects([path bounds], rect)
    && [path containsPoint: NSMakePoint(60, 50)],
    "large radii are clamped to the available rectangle");

  path = [NSBezierPath bezierPathWithContinuousRoundedRect: rect
                                                   xRadius: 12 yRadius: 0];
  PASS([path elementCount] == 5 && NSEqualRects([path bounds], rect),
    "a zero radius produces an ordinary rectangle");
  path = [NSBezierPath bezierPathWithContinuousRoundedRect: rect
                                                   xRadius: -12 yRadius: 8];
  PASS([path elementCount] == 5 && NSEqualRects([path bounds], rect),
    "a negative radius produces an ordinary rectangle");
  END_SET("NSBezierPath continuous rounded rectangle")
  return 0;
}
