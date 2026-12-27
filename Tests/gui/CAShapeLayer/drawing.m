#import "Testing.h"
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreGraphics/CoreGraphics.h>

/* Draws a shape layer as its view's layer tree would. */
@interface ShapeView : NSView
{
@public
  CAShapeLayer *shape;
}
@end

@implementation ShapeView
- (void) drawRect: (NSRect)r
{
  [[NSColor whiteColor] set];
  NSRectFill([self bounds]);
  [shape drawInContext: NULL];
}
@end

static NSColor *
pixel(NSBitmapImageRep *rep, int x, int y)
{
  /* Bitmap rows count from the top. */
  return [[rep colorAtX: x y: [rep pixelsHigh] - 1 - y]
    colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
}

int main(int argc, const char **argv)
{
  START_SET("CAShapeLayer drawing")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  CAShapeLayer *shape = [CAShapeLayer layer];
  CGPathRef path = CGPathCreateWithRoundedRect(CGRectMake(4, 4, 24, 24),
                                               8, 8, NULL);
  NSBitmapImageRep *rep = nil;
  NSColor *c;

  PASS(shape.fillColor != NULL && shape.strokeColor == NULL
    && shape.lineWidth == 1 && shape.strokeEnd == 1
    && [shape.fillRule isEqualToString: kCAFillRuleNonZero],
    "a shape layer fills, without a stroke, by default");

  shape.path = path;
  CGPathRelease(path);
  PASS(shape.path != NULL, "the layer keeps its path");
  shape.fillColor = [[NSColor redColor] CGColor];
  shape.strokeColor = [[NSColor blueColor] CGColor];
  shape.lineWidth = 2;

  NS_DURING
    {
      NSWindow *w = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 32, 32)
                  styleMask: NSWindowStyleMaskBorderless
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      ShapeView *v = AUTORELEASE([[ShapeView alloc]
        initWithFrame: NSMakeRect(0, 0, 32, 32)]);

      v->shape = shape;
      [w setContentView: v];
      [v lockFocus];
      [v drawRect: [v bounds]];
      rep = AUTORELEASE([[NSBitmapImageRep alloc]
        initWithFocusedViewRect: NSMakeRect(0, 0, 32, 32)]);
      [v unlockFocus];
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available to render into")
  NS_ENDHANDLER

  c = pixel(rep, 16, 16);
  PASS(c != nil && [c redComponent] > 0.9 && [c blueComponent] < 0.1,
    "the path is filled with the fill color");
  c = pixel(rep, 16, 4);
  PASS(c != nil && [c blueComponent] > 0.5 && [c redComponent] < 0.5,
    "and stroked with the stroke color");
  c = pixel(rep, 1, 1);
  PASS(c != nil && [c redComponent] > 0.9 && [c greenComponent] > 0.9
    && [c blueComponent] > 0.9, "outside it nothing is drawn");
  /* 10.6 from the corner's center: outside the radius and the stroke. */
  c = pixel(rep, 4, 4);
  PASS(c != nil && [c redComponent] > 0.9 && [c greenComponent] > 0.9,
    "the corners are rounded");
  END_SET("CAShapeLayer drawing")
  return 0;
}
