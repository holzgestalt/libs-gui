#import "Testing.h"
#import "../GSThemeTest.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <GNUstepGUI/GSWindowDecorationView.h>

@interface TitleRecordingTheme : GSTheme
{
@public
  NSString *drawnTitle;
}
@end

@implementation TitleRecordingTheme
- (void) drawWindowBorder: (NSRect)rect
                withFrame: (NSRect)frame
             forStyleMask: (unsigned int)mask
                    state: (int)state
                 andTitle: (NSString *)title
{
  drawnTitle = title;
}
@end

int main(int argc, const char **argv)
{
  START_SET("NSWindow titleVisibility")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
    else
      [localException raise];
  NS_ENDHANDLER

  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 300, 200)
              styleMask: NSTitledWindowMask | NSClosableWindowMask
                backing: NSBackingStoreBuffered
                  defer: YES]);
  GSStandardWindowDecorationView *decoration = AUTORELEASE(
    [[GSStandardWindowDecorationView alloc]
      initWithFrame: NSMakeRect(0, 0, 300, 240) window: window]);
  TitleRecordingTheme *theme = AUTORELEASE(
    [[TitleRecordingTheme alloc] initWithBundle: nil]);

  [window setTitle: @"Document"];
  GSTestSetTheme(theme);
  @try
    {
      [decoration drawRect: NSZeroRect];
      PASS(window.titleVisibility == NSWindowTitleVisible
           && [theme->drawnTitle isEqualToString: @"Document"],
           "new windows draw their title by default");

      window.titleVisibility = NSWindowTitleHidden;
      [decoration drawRect: NSZeroRect];
      PASS(window.titleVisibility == NSWindowTitleHidden
           && [theme->drawnTitle isEqualToString: @""],
           "a hidden title draws as empty");

      [window setTitle: @"Renamed"];
      [decoration drawRect: NSZeroRect];
      PASS([theme->drawnTitle isEqualToString: @""]
           && [[window title] isEqualToString: @"Renamed"]
           && [[window miniwindowTitle] isEqualToString: @"Renamed"],
           "renaming a window keeps its hidden title and miniwindow title");

      window.titleVisibility = NSWindowTitleVisible;
      [decoration drawRect: NSZeroRect];
      PASS([theme->drawnTitle isEqualToString: @"Renamed"],
           "restoring visibility draws the current title");
    }
  @finally
    {
      GSTestRestoreTheme();
    }

  END_SET("NSWindow titleVisibility")
  return 0;
}
