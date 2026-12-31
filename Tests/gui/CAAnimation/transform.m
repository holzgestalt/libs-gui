/* Layer transforms: the functions, the properties, their key paths, their
   animations and how layers are drawn with them. */
#import "Testing.h"
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>

static BOOL
near(double a, double b)
{
  return fabs(a - b) < 1e-6;
}

static NSPoint
apply(CATransform3D t, NSPoint p)
{
  CGAffineTransform m = CATransform3DGetAffineTransform(t);

  return NSMakePoint(m.a * p.x + m.c * p.y + m.tx,
                     m.b * p.x + m.d * p.y + m.ty);
}

static CABasicAnimation *
frozen(NSString *path, id from, id to, double time)
{
  CABasicAnimation *a = [CABasicAnimation animationWithKeyPath: path];

  a.fromValue = from;
  a.toValue = to;
  a.duration = 1;
  a.speed = 0;
  a.timeOffset = time;
  return a;
}

@interface LayerView : NSView
@end

@implementation LayerView
- (void) drawRect: (NSRect)r
{
  [[NSColor whiteColor] set];
  NSRectFill([self bounds]);
}
@end

static NSBitmapImageRep *
drawn(NSView *view)
{
  NSBitmapImageRep *rep;

  [view display];
  [view lockFocus];
  rep = AUTORELEASE([[NSBitmapImageRep alloc]
    initWithFocusedViewRect: [view bounds]]);
  [view unlockFocus];
  return rep;
}

/* Whether the pixel at x, y is red rather than white. */
static BOOL
red(NSBitmapImageRep *rep, int x, int y)
{
  NSColor *c = [[rep colorAtX: x y: [rep pixelsHigh] - 1 - y]
    colorUsingColorSpaceName: NSCalibratedRGBColorSpace];

  return [c redComponent] > 0.9 && [c greenComponent] < 0.1;
}

int main(int argc, const char **argv)
{
  START_SET("layer transforms")
  CATransform3D t, u;
  NSPoint p;
  CALayer *layer = [CALayer layer];
  CALayer *shown;

  PASS(CATransform3DIsIdentity(CATransform3DIdentity)
    && CATransform3DIsAffine(CATransform3DIdentity),
    "the identity is the identity");
  p = apply(CATransform3DMakeRotation(M_PI / 2, 0, 0, 1), NSMakePoint(1, 0));
  PASS(near(p.x, 0) && near(p.y, 1), "a rotation around z turns x into y");
  t = CATransform3DTranslate(CATransform3DMakeScale(2, 2, 1), 1, 0, 0);
  p = apply(t, NSMakePoint(0, 0));
  PASS(near(p.x, 2), "a transform translates before the one it is given");
  t = CATransform3DConcat(CATransform3DMakeScale(2, 3, 1),
                          CATransform3DMakeTranslation(5, 7, 0));
  p = apply(t, NSMakePoint(1, 1));
  PASS(near(p.x, 7) && near(p.y, 10), "concat transforms as a, then b");
  u = CATransform3DConcat(t, CATransform3DInvert(t));
  PASS(near(u.m11, 1) && near(u.m22, 1) && near(u.m41, 0) && near(u.m42, 0)
    && near(u.m12, 0), "a transform and its inverse make the identity");
  PASS(CATransform3DIsIdentity([[NSValue valueWithCATransform3D:
    CATransform3DIdentity] CATransform3DValue]), "NSValue keeps a transform");

  PASS(CATransform3DIsIdentity(layer.transform)
    && CATransform3DIsIdentity(layer.sublayerTransform),
    "a layer isn't transformed");
  layer.bounds = NSMakeRect(0, 0, 10, 10);
  layer.position = NSMakePoint(50, 50);
  layer.transform = CATransform3DMakeScale(2, 2, 1);
  PASS(NSEqualRects(layer.frame, NSMakeRect(40, 40, 20, 20)),
    "a transformed layer's frame is what its bounds cover");
  PASS(near(layer.affineTransform.a, 2) && near(layer.affineTransform.d, 2),
    "its affine transform is the transform's");
  PASS(near([[layer valueForKeyPath: @"transform.scale.x"] doubleValue], 2),
    "the transform's scale is a key path");
  [layer setValue: [NSNumber numberWithDouble: M_PI / 2]
       forKeyPath: @"transform.rotation.z"];
  PASS(near(layer.transform.m11, 0) && near(layer.transform.m12, 2),
    "setting its rotation keeps its scale");
  [layer setValue: [NSValue valueWithCATransform3D: CATransform3DIdentity]
           forKey: @"transform"];
  PASS(CATransform3DIsIdentity(layer.transform),
    "the transform is a value for a key");

  [layer addAnimation: frozen(@"transform.scale", @1, @3, 0.5)
               forKey: @"grow"];
  shown = [layer presentationLayer];
  PASS(near(shown.transform.m11, 2) && near(shown.transform.m22, 2),
    "an animation of the scale goes halfway");
  [layer removeAllAnimations];

  [layer addAnimation: frozen(@"transform",
      [NSValue valueWithCATransform3D: CATransform3DIdentity],
      [NSValue valueWithCATransform3D:
        CATransform3DMakeRotation(M_PI / 2, 0, 0, 1)], 0.5)
               forKey: @"turn"];
  shown = [layer presentationLayer];
  PASS(near(shown.transform.m11, cos(M_PI / 4))
    && near(shown.transform.m12, sin(M_PI / 4)),
    "a transform turns on its way, without shrinking");
  [layer removeAllAnimations];

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  {
    NSWindow *window = AUTORELEASE([[NSWindow alloc]
      initWithContentRect: NSMakeRect(0, 0, 40, 40)
                styleMask: NSBorderlessWindowMask
                  backing: NSBackingStoreBuffered
                    defer: NO]);
    LayerView *view = AUTORELEASE([[LayerView alloc]
      initWithFrame: NSMakeRect(0, 0, 40, 40)]);
    CALayer *square = [CALayer layer];
    NSBitmapImageRep *rep;

    [window setContentView: view];
    [view setWantsLayer: YES];
    square.frame = NSMakeRect(0, 0, 10, 10);
    square.backgroundColor = [[NSColor redColor] CGColor];
    [[view layer] addSublayer: square];

    rep = drawn(view);
    PASS(red(rep, 5, 5) && !red(rep, 18, 18) && !red(rep, 5, 12),
      "the layer draws its bounds");

    square.transform = CATransform3DMakeScale(3, 3, 1);
    rep = drawn(view);
    PASS(red(rep, 18, 18), "a scaled layer draws larger, around its center");

    square.transform = CATransform3DMakeRotation(M_PI / 4, 0, 0, 1);
    rep = drawn(view);
    /* A diamond around 5,5 reaching 7.07 from it. */
    PASS(red(rep, 5, 10) && red(rep, 10, 5) && !red(rep, 9, 9)
      && !red(rep, 0, 0),
      "a turned layer draws turned around its center (%d %d %d %d)",
      red(rep, 5, 10), red(rep, 10, 5), red(rep, 9, 9), red(rep, 0, 0));

    square.transform = CATransform3DIdentity;
    [square addAnimation: frozen(@"transform.scale", @1, @5, 0.5)
                  forKey: @"grow"];
    rep = drawn(view);
    PASS(red(rep, 18, 18) && !red(rep, 25, 25),
      "a layer draws as its transform's animation has it");
    [square removeAllAnimations];

    [[view layer] setSublayerTransform:
      CATransform3DMakeTranslation(10, 0, 0)];
    rep = drawn(view);
    PASS(red(rep, 15, 5) && !red(rep, 5, 5),
      "a sublayer transform moves the sublayers");
    [[view layer] setSublayerTransform: CATransform3DIdentity];

    [view setNeedsDisplay: NO];
    square.transform = CATransform3DMakeScale(2, 2, 1);
    PASS([view needsDisplay], "a new transform draws the view again");
  }

  END_SET("layer transforms")
  return 0;
}
