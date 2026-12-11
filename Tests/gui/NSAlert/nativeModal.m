#include "Testing.h"
#import <AppKit/AppKit.h>
#import "../GSThemeTest.h"

@interface NativeAlertTestTheme : GSTheme
{
@public
  NSInteger selection;
  NSInteger defaultIndex;
  NSInteger cancelIndex;
  BOOL presented;
}
- (void) stopModal: (NSTimer *)timer;
@end

@implementation NativeAlertTestTheme
- (BOOL) runNativeAlertWithTitle: (NSString *)title
                       message: (NSString *)message
                       buttons: (NSArray *)buttons
                 defaultButton: (NSInteger)defaultButton
                  cancelButton: (NSInteger)cancelButton
                        result: (NSInteger *)result
{
  presented = YES;
  defaultIndex = defaultButton;
  cancelIndex = cancelButton;
  *result = selection;
  return YES;
}

- (void) stopModal: (NSTimer *)timer
{
  [NSApp abortModal];
}
@end

static NSInteger
RunAlert(NSAlert *alert, NativeAlertTestTheme *theme)
{
  // Keep the test from hanging if the alert uses the AppKit panel.
  NSTimer *timer = [NSTimer timerWithTimeInterval: 0.1
      target: theme selector: @selector(stopModal:) userInfo: nil repeats: NO];
  [[NSRunLoop currentRunLoop] addTimer: timer forMode: NSModalPanelRunLoopMode];
  NSInteger response = [alert runModal];
  [timer invalidate];
  return response;
}

int
main(int argc, const char **argv)
{
  START_SET("NSAlert native modal provider")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No GNUstep display backend available")
    [localException raise];
  NS_ENDHANDLER

  NativeAlertTestTheme *theme = AUTORELEASE([[NativeAlertTestTheme alloc]
    initWithBundle: nil]);
  GSTestSetTheme(theme);
  NSAlert *alert = AUTORELEASE([[NSAlert alloc] init]);
  [[alert addButtonWithTitle: @"Continue"] setTag: 42];
  NSButton *cancel = [alert addButtonWithTitle: @"Cancel"];
  [cancel setKeyEquivalent: @"\033"];
  [cancel setKeyEquivalentModifierMask: 0];

  theme->selection = 0;
  PASS(RunAlert(alert, theme) == 42 && theme->presented,
    "native button indices map to the alert's button tags");
  PASS(theme->defaultIndex == 0 && theme->cancelIndex == 1,
    "Return and Escape map to the native default and cancel buttons");

  theme->selection = 1;
  PASS(RunAlert(alert, theme) == NSAlertSecondButtonReturn,
    "native cancellation returns the Cancel button's tag");

  NSAlert *noCancel = AUTORELEASE([[NSAlert alloc] init]);
  theme->selection = -1;
  PASS(RunAlert(noCancel, theme) == NSModalResponseAbort
    && theme->defaultIndex == 0 && theme->cancelIndex == -1,
    "dismissing a native alert without Cancel ends the modal run");

  GSTestRestoreTheme();
  END_SET("NSAlert native modal provider")

  return 0;
}
