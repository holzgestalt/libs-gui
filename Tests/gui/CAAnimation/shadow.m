/* Layer shadows: what a layer draws, blurred, in the shadow's color and
   opacity, moved by the shadow's offset, under the layer. */
#import "Testing.h"
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>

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

/* How dark the pixel at x, y is: 0 white, 1 black. */
static double
dark(NSBitmapImageRep *rep, int x, int y)
{
  NSColor *c = [[rep colorAtX: x y: [rep pixelsHigh] - 1 - y]
    colorUsingColorSpaceName: NSCalibratedRGBColorSpace];

  return 1 - ([c redComponent] + [c greenComponent] + [c blueComponent]) / 3;
}

static BOOL
red(NSBitmapImageRep *rep, int x, int y)
{
  NSColor *c = [[rep colorAtX: x y: [rep pixelsHigh] - 1 - y]
    colorUsingColorSpaceName: NSCalibratedRGBColorSpace];

  return [c redComponent] > 0.9 && [c greenComponent] < 0.1;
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

int main(int argc, const char **argv)
{
  START_SET("layer shadows")
  CALayer *layer = [CALayer layer];
  NSColor *c;

  c = [[NSColor colorWithCGColor: layer.shadowColor]
        colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
  if (c == nil && [(id)layer.shadowColor isKindOfClass: [NSColor class]])
    {
      c = [(id)layer.shadowColor colorUsingColorSpaceName:
        NSCalibratedRGBColorSpace];
    }
  PASS(c != nil && [c redComponent] == 0 && [c alphaComponent] == 1
    && layer.shadowOpacity == 0 && layer.shadowRadius == 3
    && NSEqualSizes(layer.shadowOffset, NSMakeSize(0, -3)),
    "a layer's shadow is opaque black, 3 down and blurred by 3, but hidden");

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  {
    NSWindow *window = AUTORELEASE([[NSWindow alloc]
      initWithContentRect: NSMakeRect(0, 0, 60, 60)
                styleMask: NSBorderlessWindowMask
                  backing: NSBackingStoreBuffered
                    defer: NO]);
    LayerView *view = AUTORELEASE([[LayerView alloc]
      initWithFrame: NSMakeRect(0, 0, 60, 60)]);
    CALayer *square = [CALayer layer];
    NSBitmapImageRep *rep;

    [window setContentView: view];
    [view setWantsLayer: YES];
    square.frame = NSMakeRect(20, 20, 20, 20);
    square.backgroundColor = [[NSColor redColor] CGColor];
    [[view layer] addSublayer: square];

    rep = drawn(view);
    PASS(red(rep, 30, 30) && dark(rep, 43, 17) < 0.02,
      "a layer with a hidden shadow casts none");

    square.shadowOpacity = 1;
    square.shadowRadius = 0;
    square.shadowOffset = NSMakeSize(5, -5);
    rep = drawn(view);
    PASS(red(rep, 30, 30), "the layer draws over its shadow");
    PASS(dark(rep, 43, 17) > 0.95,
      "a sharp shadow is black where the offset moves it (%g)",
      dark(rep, 43, 17));
    PASS(dark(rep, 17, 43) < 0.02 && dark(rep, 47, 17) < 0.02,
      "and nowhere else");

    square.shadowOpacity = 0.5;
    rep = drawn(view);
    PASS(fabs(dark(rep, 43, 17) - 0.5) < 0.05,
      "its opacity makes it lighter (%g)", dark(rep, 43, 17));

    square.shadowOpacity = 1;
    square.shadowRadius = 6;
    rep = drawn(view);
    PASS(dark(rep, 43, 17) > 0.2 && dark(rep, 43, 17) < 0.9,
      "a blurred shadow is softer at its edge (%g)", dark(rep, 43, 17));
    PASS(dark(rep, 47, 12) > 0.02 && dark(rep, 47, 12) < dark(rep, 43, 17),
      "it reaches beyond the layer and fades (%g)", dark(rep, 47, 12));
    PASS(dark(rep, 2, 58) < 0.02, "but not far");

    square.shadowColor = [[NSColor blueColor] CGColor];
    square.shadowRadius = 0;
    rep = drawn(view);
    c = [[rep colorAtX: 43 y: [rep pixelsHigh] - 1 - 17]
          colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
    PASS([c blueComponent] > 0.9 && [c redComponent] < 0.1,
      "a shadow has its color");
    square.shadowColor = [[NSColor blackColor] CGColor];

    square.masksToBounds = YES;
    rep = drawn(view);
    PASS(dark(rep, 43, 17) < 0.02, "a layer that masks to its bounds clips its shadow away");
    square.masksToBounds = NO;

    [square addAnimation: frozen(@"shadowOpacity", @0, @1, 0.5)
                  forKey: @"shadow"];
    rep = drawn(view);
    PASS(fabs(dark(rep, 43, 17) - 0.5) < 0.05,
      "an animation of the shadow's opacity shows (%g)", dark(rep, 43, 17));
    [square removeAllAnimations];

    [view setNeedsDisplay: NO];
    square.shadowOffset = NSMakeSize(10, -10);
    PASS([view needsDisplay], "a new offset draws the view again");
    rep = drawn(view);
    PASS(dark(rep, 48, 12) > 0.95 && dark(rep, 43, 17) > 0.95,
      "where the shadow is now");
  }

  END_SET("layer shadows")
  return 0;
}
