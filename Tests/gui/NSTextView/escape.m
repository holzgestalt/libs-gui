/* As on macOS, Escape is the cancelOperation: command: a field editor's
   delegate sees it, as a search field's controller closes its panel then,
   and a text view answers it with completion. */
#include "Testing.h"

#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface EscapeDelegate : NSObject
{
@public
  NSMutableArray *commands;
}
@end
@implementation EscapeDelegate
- (BOOL) textView: (NSTextView *)view doCommandBySelector: (SEL)command
{
  [commands addObject: NSStringFromSelector(command)];
  return YES;
}
@end

@interface CompletingTextView : NSTextView
{
@public
  NSUInteger completions;
}
@end
@implementation CompletingTextView
- (void) complete: (id)sender { completions++; }
@end

static NSEvent *escape(void)
{
  return [NSEvent keyEventWithType: NSKeyDown location: NSZeroPoint
    modifierFlags: 0 timestamp: 0 windowNumber: 0 context: nil
    characters: @"\e" charactersIgnoringModifiers: @"\e"
    isARepeat: NO keyCode: 9];
}

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];

  START_SET("NSTextView Escape")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  EscapeDelegate *delegate = AUTORELEASE([EscapeDelegate new]);
  delegate->commands = [NSMutableArray array];
  NSTextView *view = AUTORELEASE([[NSTextView alloc] initWithFrame: NSMakeRect(0, 0, 200, 100)]);
  [view setDelegate: (id)delegate];
  [view interpretKeyEvents: @[escape()]];
  PASS_EQUAL(delegate->commands, @[@"cancelOperation:"],
    "Escape is the cancelOperation: command");

  CompletingTextView *completing = AUTORELEASE([[CompletingTextView alloc]
    initWithFrame: NSMakeRect(0, 0, 200, 100)]);
  [completing interpretKeyEvents: @[escape()]];
  PASS(completing->completions == 1, "a text view completes on it");

  END_SET("NSTextView Escape")
  [arp release];
  return 0;
}
