#import "Testing.h"
#import "../GSThemeTest.h"
#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSWindowDecorationView.h>

static BOOL allowsFullSizeContentView;

@interface TitlebarCapabilityTheme : GSTheme
@end

@implementation TitlebarCapabilityTheme
- (BOOL) supportsFullSizeContentView
{
  return allowsFullSizeContentView;
}
@end

@interface RedTitlebarContentView : NSView
@end

@implementation RedTitlebarContentView
- (void) drawRect: (NSRect)rect
{
  [[NSColor redColor] setFill];
  NSRectFill(rect);
}
@end

static BOOL
showsRedContent(NSView *decoration, NSRect area)
{
  NSBitmapImageRep *bitmap;
  NSColor *color;

  [decoration displayRectIgnoringOpacity: area];
  bitmap = [decoration bitmapImageRepForCachingDisplayInRect: area];
  [decoration cacheDisplayInRect: area toBitmapImageRep: bitmap];
  color = [[bitmap colorAtX: [bitmap pixelsWide] / 2
                          y: [bitmap pixelsHigh] / 2]
    colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
  return color != nil && [color redComponent] > 0.9
    && [color greenComponent] < 0.1 && [color blueComponent] < 0.1;
}

static NSWindow *
newTitlebarWindow(NSUInteger style)
{
  return [[NSWindow alloc] initWithContentRect: NSMakeRect(0, 0, 300, 200)
                                    styleMask: style
                                      backing: NSBackingStoreBuffered
                                        defer: NO];
}

static void
checkUnsupportedTheme(NSUInteger ordinaryStyle)
{
  NSWindow *ordinary = AUTORELEASE(newTitlebarWindow(ordinaryStyle));
  NSWindow *requested = AUTORELEASE(newTitlebarWindow(
    ordinaryStyle | NSFullSizeContentViewWindowMask));
  NSView *content = [requested contentView];
  NSView *decoration = [content superview];

  requested.titlebarAppearsTransparent = YES;
  PASS(NSEqualRects([ordinary frame], [requested frame])
       && NSEqualRects([[ordinary contentView] frame], [content frame])
       && NSEqualRects(ordinary.contentLayoutRect, requested.contentLayoutRect),
       "an unsupported theme preserves ordinary window and content geometry");

  if ([decoration isKindOfClass: [GSStandardWindowDecorationView class]])
    {
      NSRect frame = [content frame];
      CGFloat titleHeight = NSMaxY([decoration bounds]) - NSMaxY(frame);

      PASS(titleHeight > 0.0, "an unsupported theme reserves room for the title bar");
      if (titleHeight > 0.0)
        {
          NSRect sample = NSMakeRect(NSMidX(frame) - 2.0,
            NSMaxY(frame) + titleHeight / 2.0 - 2.0, 4.0, 4.0);

          [requested setTitle: @""];
          [requested setBackgroundColor: [NSColor redColor]];
          PASS(!showsRedContent(decoration, sample),
               "an unsupported theme keeps drawing the title bar background");
        }
    }
}

int main(void)
{
  START_SET("NSWindow titlebarAppearsTransparent")

  NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
  NSMutableDictionary *arguments = [NSMutableDictionary dictionaryWithDictionary:
    [defaults volatileDomainForName: NSArgumentDomain]];
  [arguments setObject: @NO forKey: @"GSBackHandlesWindowDecorations"];
  [defaults removeVolatileDomainForName: NSArgumentDomain];
  [defaults setVolatileDomain: arguments forName: NSArgumentDomain];

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
    else
      [localException raise];
  NS_ENDHANDLER

  Class testThemeClass = GSTestThemeSubclass([[GSTheme theme] class],
    [TitlebarCapabilityTheme class], "GSTestTitlebarCapabilityTheme");
  GSTestSetTheme(AUTORELEASE([[testThemeClass alloc] initWithBundle: nil]));

  NSUInteger ordinaryStyle = NSTitledWindowMask | NSClosableWindowMask;
  checkUnsupportedTheme(ordinaryStyle);

  allowsFullSizeContentView = YES;
  NSWindow *window = AUTORELEASE(newTitlebarWindow(
    ordinaryStyle | NSFullSizeContentViewWindowMask));
  NSView *content = AUTORELEASE([[RedTitlebarContentView alloc] init]);

  PASS(window.titlebarAppearsTransparent == NO,
       "title bars are opaque by default");
  window.titlebarAppearsTransparent = YES;
  PASS(window.titlebarAppearsTransparent == YES, "the setting can be enabled");
  window.titlebarAppearsTransparent = NO;
  PASS(window.titlebarAppearsTransparent == NO, "the setting can be disabled");

  [window setContentView: content];
  NSView *decoration = [content superview];
  if ([decoration isKindOfClass: [GSStandardWindowDecorationView class]])
    {
      NSRect layout = [decoration convertRect: window.contentLayoutRect fromView: nil];
      NSRect frame = [content frame];
      CGFloat titleHeight = NSMaxY(frame) - NSMaxY(layout);

      PASS(NSMaxY(frame) == NSMaxY([decoration bounds]) && titleHeight > 0.0,
           "full-size content extends above the safe layout area");
      if (titleHeight > 0.0)
        {
          NSRect sample = NSMakeRect(NSMidX(frame) - 2.0,
            NSMaxY(layout) + titleHeight / 2.0 - 2.0, 4.0, 4.0);
          NSPoint point = [decoration convertPoint:
            NSMakePoint(NSMidX(sample), NSMidY(sample)) toView: nil];

          [window setTitle: @""];
          PASS(!showsRedContent(decoration, sample),
               "the opaque title bar covers the content");
          PASS([decoration hitTest: point] != content,
               "the opaque title bar receives clicks above the content");
          window.titlebarAppearsTransparent = YES;
          PASS(showsRedContent(decoration, sample),
               "the transparent title bar shows the content through");
          PASS([decoration hitTest: point] == content,
               "the transparent title bar lets clicks reach the content");
          window.titlebarAppearsTransparent = NO;
          PASS(!showsRedContent(decoration, sample),
               "the title bar background can be restored");
        }
    }
  else
    {
      GSTestRestoreTheme();
      SKIP("Rendering checks require GNUstep's standard window decoration")
    }

  GSTestRestoreTheme();
  END_SET("NSWindow titlebarAppearsTransparent")
  return 0;
}
