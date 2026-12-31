/* The values animations give layers, and how layers draw them.  An
   animation with speed 0 stays at its timeOffset, which gives values at
   known times. */
#import "Testing.h"
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>

static void
runFor(NSTimeInterval seconds)
{
  [[NSRunLoop currentRunLoop] runUntilDate:
    [NSDate dateWithTimeIntervalSinceNow: seconds]];
}

static BOOL
near(double a, double b)
{
  return fabs(a - b) < 1e-3;
}

/* An animation of path frozen at time of its one second. */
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

static NSColor *
pixel(NSBitmapImageRep *rep, int x, int y)
{
  /* Bitmap rows count from the top. */
  return [[rep colorAtX: x y: [rep pixelsHigh] - 1 - y]
    colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
}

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

int main(int argc, const char **argv)
{
  START_SET("CAAnimation interpolation")
  CALayer *layer = [CALayer layer];
  CALayer *shown;
  CABasicAnimation *a;
  CAAnimationGroup *group;
  NSColor *c;

  PASS([layer presentationLayer] == layer && [layer modelLayer] == layer,
    "a layer without animations shows itself");

  layer.opacity = 1;
  [layer addAnimation: frozen(@"opacity", @1, @0, 0.25) forKey: @"fade"];
  shown = [layer presentationLayer];
  PASS(shown != layer && [shown modelLayer] == layer,
    "an animated layer has a presentation layer of its model layer");
  PASS(near(shown.opacity, 0.75) && layer.opacity == 1,
    "the presentation has the value a quarter of the way, the model its own");
  [layer removeAllAnimations];
  PASS([layer presentationLayer] == layer,
    "a layer shows itself again once its animations are removed");

  layer.position = NSMakePoint(10, 20);
  [layer addAnimation: frozen(@"position",
      [NSValue valueWithPoint: NSMakePoint(0, 0)],
      [NSValue valueWithPoint: NSMakePoint(100, 200)], 0.5) forKey: @"move"];
  shown = [layer presentationLayer];
  PASS(near(shown.position.x, 50) && near(shown.position.y, 100),
    "a point goes halfway");
  [layer removeAllAnimations];

  [layer addAnimation: frozen(@"position.x", @0, @100, 0.5) forKey: @"x"];
  shown = [layer presentationLayer];
  PASS(near(shown.position.x, 50) && near(shown.position.y, 20),
    "an animation of one field of a structure changes only that");
  PASS(near([[layer valueForKeyPath: @"position.y"] doubleValue], 20),
    "a layer gives a field of a structure by key path");
  [layer removeAllAnimations];

  layer.bounds = NSMakeRect(0, 0, 10, 10);
  [layer addAnimation: frozen(@"bounds.size.width", @10, @30, 0.5)
               forKey: @"w"];
  shown = [layer presentationLayer];
  PASS(near(shown.bounds.size.width, 20) && near(shown.bounds.size.height, 10),
    "and of a field of a field");
  [layer removeAllAnimations];

  a = frozen(@"bounds", [NSValue valueWithRect: NSMakeRect(0, 0, 10, 10)],
             [NSValue valueWithRect: NSMakeRect(10, 20, 30, 50)], 0.5);
  [layer addAnimation: a forKey: @"bounds"];
  shown = [layer presentationLayer];
  PASS(NSEqualRects(shown.bounds, NSMakeRect(5, 10, 20, 30)),
    "a rectangle goes halfway");
  [layer removeAllAnimations];

  a = frozen(@"opacity", @0, @1, 0.5);
  a.timingFunction = [CAMediaTimingFunction functionWithName:
    kCAMediaTimingFunctionEaseIn];
  [layer addAnimation: a forKey: @"ease"];
  shown = [layer presentationLayer];
  PASS(shown.opacity > 0.25 && shown.opacity < 0.35,
    "a timing function shapes the progress (%g)", shown.opacity);
  [layer removeAllAnimations];

  a = frozen(@"opacity", @0, @1, 0.5);
  a.timingFunction = [CAMediaTimingFunction functionWithName:
    kCAMediaTimingFunctionEaseInEaseOut];
  [layer addAnimation: a forKey: @"ease"];
  PASS(near([[layer presentationLayer] opacity], 0.5),
    "ease in and out is halfway at half the time");
  [layer removeAllAnimations];

  layer.opacity = 0.5;
  a = frozen(@"opacity", nil, @1, 0.5);
  [layer addAnimation: a forKey: @"to"];
  PASS(near([[layer presentationLayer] opacity], 0.75),
    "an animation without a from value goes from the layer's value");
  [layer removeAllAnimations];

  a = frozen(@"position", nil, nil, 0.5);
  a.byValue = [NSValue valueWithPoint: NSMakePoint(10, -10)];
  [layer addAnimation: a forKey: @"by"];
  shown = [layer presentationLayer];
  PASS(near(shown.position.x, 15) && near(shown.position.y, 15),
    "one with only a by value goes that far from the layer's value");
  [layer removeAllAnimations];

  a = frozen(@"position.x", @0, @4, 0.5);
  a.additive = YES;
  [layer addAnimation: a forKey: @"add"];
  PASS(near([[layer presentationLayer] position].x, 12),
    "an additive animation adds to the layer's value");
  [layer removeAllAnimations];

  a = frozen(@"opacity", @0, @1, 1.5);
  a.autoreverses = YES;
  [layer addAnimation: a forKey: @"back"];
  PASS(near([[layer presentationLayer] opacity], 0.5),
    "an animation that reverses goes back in its second half");
  [layer removeAllAnimations];

  a = frozen(@"position.x", @0, @10, 2.5);
  a.repeatCount = 3;
  a.cumulative = YES;
  [layer addAnimation: a forKey: @"sum"];
  PASS(near([[layer presentationLayer] position].x, 25),
    "each pass of a cumulative animation goes on from the last (%g)",
    [[layer presentationLayer] position].x);
  [layer removeAllAnimations];

  a = frozen(@"opacity", @0, @1, 2);
  [layer addAnimation: a forKey: @"after"];
  PASS([layer presentationLayer] == layer,
    "an animation gives no value after it ends");
  [layer removeAllAnimations];
  a.fillMode = kCAFillModeForwards;
  [layer addAnimation: a forKey: @"after"];
  PASS(near([[layer presentationLayer] opacity], 1),
    "unless it fills forwards");
  [layer removeAllAnimations];

  layer.backgroundColor = [[NSColor redColor] CGColor];
  a = frozen(@"backgroundColor", (id)[[NSColor redColor] CGColor],
             (id)[[NSColor blueColor] CGColor], 0.5);
  [layer addAnimation: a forKey: @"color"];
  c = [[NSColor colorWithCGColor: [[layer presentationLayer] backgroundColor]]
        colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
  PASS(c != nil && near([c redComponent], 0.5) && near([c blueComponent], 0.5)
    && near([c alphaComponent], 1),
    "a color goes halfway");
  [layer removeAllAnimations];

  group = [CAAnimationGroup animation];
  a = [CABasicAnimation animationWithKeyPath: @"opacity"];
  a.fromValue = @0;
  a.toValue = @1;
  group.animations = @[a, frozen(@"position.y", @0, @100, 0.5)];
  group.duration = 2;
  group.speed = 0;
  group.timeOffset = 0.5;
  [layer addAnimation: group forKey: @"group"];
  shown = [layer presentationLayer];
  PASS(near(shown.opacity, 0.25),
    "an animation in a group lasts as long as the group");
  [layer removeAllAnimations];

  /* As TextMate's highlight: a fade that ends with its group, which holds
     its end. */
  group = [CAAnimationGroup animation];
  a = [CABasicAnimation animationWithKeyPath: @"opacity"];
  a.fromValue = @1;
  a.toValue = @0;
  a.beginTime = 0.35;
  a.duration = 0.35;
  group.animations = @[a];
  group.duration = 0.7;
  group.fillMode = kCAFillModeForwards;
  group.speed = 0;
  group.timeOffset = 2;
  [layer addAnimation: group forKey: @"held"];
  PASS(near([[layer presentationLayer] opacity], 0),
    "a group that holds its end holds that of an animation ending with it");
  [layer removeAllAnimations];

  PASS([CAShapeLayer needsDisplayForKey: @"strokeEnd"]
    && ![CALayer needsDisplayForKey: @"opacity"],
    "a shape layer draws again for a change of its stroke");
  {
    CAShapeLayer *shape = [CAShapeLayer layer];

    shape.lineWidth = 3;
    [shape addAnimation: frozen(@"strokeEnd", @0, @1, 0.5) forKey: @"draw"];
    PASS([(CAShapeLayer *)[shape presentationLayer] strokeEnd] == 0.5
      && [(CAShapeLayer *)[shape presentationLayer] lineWidth] == 3,
      "a shape layer's presentation has its values");
  }

  /* A running animation, in real time. */
  a = [CABasicAnimation animationWithKeyPath: @"opacity"];
  a.fromValue = @0;
  a.toValue = @1;
  a.duration = 0.4;
  [layer addAnimation: a forKey: @"run"];
  runFor(0.2);
  shown = [layer presentationLayer];
  PASS(shown != layer && shown.opacity > 0.2 && shown.opacity < 0.8,
    "a running animation is part of the way (%g)", shown.opacity);
  runFor(0.4);
  PASS([layer presentationLayer] == layer,
    "and it's gone when it ends");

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
    c = pixel(rep, 5, 5);
    PASS(c != nil && [c redComponent] > 0.9 && [c greenComponent] < 0.1,
      "the layer draws where its model is");

    [square addAnimation: frozen(@"position",
        [NSValue valueWithPoint: NSMakePoint(5, 5)],
        [NSValue valueWithPoint: NSMakePoint(45, 45)], 0.5) forKey: @"move"];
    rep = drawn(view);
    c = pixel(rep, 5, 5);
    PASS([c greenComponent] > 0.9, "an animation moves what it draws away");
    c = pixel(rep, 25, 25);
    PASS([c redComponent] > 0.9 && [c greenComponent] < 0.1,
      "to where the animation has it");
    [square removeAllAnimations];

    [square addAnimation: frozen(@"opacity", @1, @0, 0.5) forKey: @"fade"];
    rep = drawn(view);
    c = pixel(rep, 5, 5);
    PASS([c redComponent] > 0.9 && fabs([c greenComponent] - 0.5) < 0.05,
      "a fading layer draws half transparent (%g)", [c greenComponent]);
    [square removeAllAnimations];

    a = [CABasicAnimation animationWithKeyPath: @"opacity"];
    a.fromValue = @1;
    a.toValue = @0;
    a.duration = 0.5;
    [square addAnimation: a forKey: @"tick"];
    runFor(0.05);
    [view setNeedsDisplay: NO];
    runFor(0.05);
    PASS([view needsDisplay], "a running animation draws the view again");
    [square removeAllAnimations];
  }

  END_SET("CAAnimation interpolation")
  return 0;
}
