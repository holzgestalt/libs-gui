/* The automatic substitution settings, with dot syntax as on macOS:
   each can be set and toggled on its own, and a field editor starts with
   quote and dash substitution off.  Checked against AppKit. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSTextView.h>
#import <AppKit/NSWindow.h>

int main(int argc, const char **argv)
{
  START_SET("NSTextView automatic substitution")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSTextView *view = AUTORELEASE([[NSTextView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 100, 100)
    styleMask: NSTitledWindowMask
    backing: NSBackingStoreBuffered
    defer: YES]);
  NSTextView *fieldEditor;

  [window setReleasedWhenClosed: NO];
  fieldEditor = (NSTextView *)[window fieldEditor: YES forObject: nil];
  PASS(!fieldEditor.automaticQuoteSubstitutionEnabled
    && !fieldEditor.automaticDashSubstitutionEnabled,
    "a field editor doesn't substitute quotes or dashes");

  view.automaticQuoteSubstitutionEnabled = NO;
  view.automaticDashSubstitutionEnabled = YES;
  PASS(!view.automaticQuoteSubstitutionEnabled
    && view.automaticDashSubstitutionEnabled,
    "each setting is set on its own");

  view.automaticTextReplacementEnabled = NO;
  view.automaticSpellingCorrectionEnabled = NO;
  view.automaticLinkDetectionEnabled = YES;
  view.automaticDataDetectionEnabled = YES;
  view.automaticTextCompletionEnabled = NO;
  PASS(!view.automaticTextReplacementEnabled
    && !view.automaticSpellingCorrectionEnabled
    && view.automaticLinkDetectionEnabled
    && view.automaticDataDetectionEnabled
    && !view.automaticTextCompletionEnabled,
    "the other settings are kept");

  [view toggleAutomaticQuoteSubstitution: nil];
  [view toggleAutomaticLinkDetection: nil];
  PASS(view.automaticQuoteSubstitutionEnabled
    && !view.automaticLinkDetectionEnabled, "the actions toggle them");

  END_SET("NSTextView automatic substitution")
  return 0;
}
