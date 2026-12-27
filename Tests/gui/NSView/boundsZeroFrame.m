#import "Testing.h"
#import <Foundation/NSGeometry.h>
#import <math.h>
#import <AppKit/NSView.h>

/* Bounds given to a view with no width keep their origin on the axis that
   has a size, as on macOS, where a view's gutter gets its bounds before
   its frame is laid out.  Bounds of a view with a size keep working. */
static BOOL
near(CGFloat a, CGFloat b)
{
  return fabs(a - b) < 0.001;
}

int
main(int argc, const char **argv)
{
  START_SET("NSView bounds of a view with no width")

  NSView *sup = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  NSView *gutter = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 0, 100)]);
  NSView *view = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(10, 10, 50, 50)]);
  NSRect b;
  NSPoint p;

  [sup addSubview: gutter];
  [sup addSubview: view];

  [gutter setBounds: NSMakeRect(0, 40, 30, 100)];
  b = [gutter bounds];
  PASS(near(b.origin.y, 40) && near(b.size.height, 100)
    && near(b.size.width, 30),
    "a view with no width keeps the bounds it is given");
  p = [gutter convertPoint: NSMakePoint(0, 40) toView: sup];
  PASS(near(p.y, 0), "the origin of its bounds is at the bottom of its frame");
  p = [gutter convertPoint: NSMakePoint(0, 90) toView: sup];
  PASS(near(p.y, 50), "and a point above it is that far up");

  [gutter setBounds: NSMakeRect(0, 70, 30, 100)];
  p = [gutter convertPoint: NSMakePoint(0, 70) toView: sup];
  PASS(near(p.y, 0), "it keeps doing so when its bounds move");

  [view setBounds: NSMakeRect(5, 5, 50, 50)];
  p = [view convertPoint: NSMakePoint(5, 5) toView: sup];
  PASS(near(p.x, 10) && near(p.y, 10),
    "a view with a size maps the origin of its bounds to its frame's");
  [view setBounds: NSMakeRect(0, 0, 100, 100)];
  p = [view convertPoint: NSMakePoint(100, 100) toView: sup];
  PASS(near(p.x, 60) && near(p.y, 60), "and scales larger bounds into it");

  END_SET("NSView bounds of a view with no width")
  return 0;
}
