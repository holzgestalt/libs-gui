/* As on macOS, a binding passes a nil value to its value transformer, and
   shows the null placeholder only when the result is nil: a check box bound
   to a missing key through NSNegateBoolean is on (TextMate's "Enable this
   item"), and NSIsNil tests the value. */
#include "Testing.h"

#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];

  START_SET("NSKeyValueBinding nil values and transformers")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMutableDictionary *item = [NSMutableDictionary dictionaryWithObject: @"CSS" forKey: @"name"];
  NSObjectController *controller = AUTORELEASE([[NSObjectController alloc] initWithContent: item]);
  NSButton *enabled = AUTORELEASE([[NSButton alloc] initWithFrame: NSMakeRect(0, 0, 100, 20)]);
  NSTextField *field = AUTORELEASE([[NSTextField alloc] initWithFrame: NSMakeRect(0, 0, 100, 20)]);
  NSTextField *placeholder = AUTORELEASE([[NSTextField alloc] initWithFrame: NSMakeRect(0, 0, 100, 20)]);

  [enabled setButtonType: NSSwitchButton];
  [enabled setState: NSOffState];
  [enabled bind: NSValueBinding toObject: controller withKeyPath: @"selection.isDisabled"
    options: [NSDictionary dictionaryWithObject: NSNegateBooleanTransformerName
                                         forKey: NSValueTransformerNameBindingOption]];
  PASS([enabled state] == NSOnState, "NSNegateBoolean turns a missing key on");

  [item setObject: [NSNumber numberWithBool: YES] forKey: @"isDisabled"];
  [controller setContent: nil];
  [controller setContent: item];
  PASS([enabled state] == NSOffState, "and a YES value off");

  [field bind: NSValueBinding toObject: controller withKeyPath: @"selection.missing"
    options: [NSDictionary dictionaryWithObjectsAndKeys:
      NSIsNilTransformerName, NSValueTransformerNameBindingOption,
      @"placeholder", NSNullPlaceholderBindingOption, nil]];
  PASS([[field objectValue] boolValue] == YES, "NSIsNil gets the nil value, not the null placeholder");

  [placeholder bind: NSValueBinding toObject: controller withKeyPath: @"selection.missing"
    options: [NSDictionary dictionaryWithObject: @"none" forKey: NSNullPlaceholderBindingOption]];
  PASS_EQUAL([placeholder stringValue], @"none", "a nil value without a transformer shows the null placeholder");

  END_SET("NSKeyValueBinding nil values and transformers")
  [arp release];
  return 0;
}
