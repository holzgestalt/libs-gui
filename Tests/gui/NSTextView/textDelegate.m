/* NSTextDelegate is a protocol, as on macOS, and NSTextViewDelegate
   extends it, so a class can declare that it conforms.  The text view
   asks such a delegate before editing.  Checked against AppKit. */
#import "Testing.h"
#include <objc/runtime.h>
#import <Foundation/NSNotification.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSText.h>
#import <AppKit/NSTextView.h>

@interface TextDelegate : NSObject <NSTextDelegate>
{
@public
  int asked;
}
@end

@implementation TextDelegate
- (BOOL) textShouldBeginEditing: (NSText *)textObject
{
  asked++;
  return NO;
}
@end

int main(int argc, const char **argv)
{
  START_SET("NSTextDelegate protocol")

  PASS(protocol_conformsToProtocol(@protocol(NSTextViewDelegate),
    @protocol(NSTextDelegate)),
    "NSTextViewDelegate extends NSTextDelegate");
  PASS([TextDelegate conformsToProtocol: @protocol(NSTextDelegate)],
    "a class can conform to NSTextDelegate");

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  TextDelegate *delegate = AUTORELEASE([TextDelegate new]);
  NSTextView *tv = AUTORELEASE([[NSTextView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  id<NSTextDelegate> d = delegate;

  [tv setDelegate: (id)d];
  PASS([tv delegate] == (id)delegate, "it can be the delegate");
  PASS([tv shouldChangeTextInRange: NSMakeRange(0, 0) replacementString: @"x"]
    == NO, "a delegate that refuses stops editing");
  PASS(delegate->asked == 1, "the delegate was asked");

  END_SET("NSTextDelegate protocol")
  return 0;
}
