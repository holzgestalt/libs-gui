/* As on macOS, a cell without an object value doesn't ask its formatter
   for one: a formatter can assume a value, as TextMate's syntax formatter,
   which makes an attributed string of it, does. */
#include "Testing.h"

#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface StringFormatter : NSFormatter
{
@public
  NSUInteger nils;
}
@end
@implementation StringFormatter
- (NSString *) stringForObjectValue: (id)value
{
  if (value == nil) nils++;
  return value;
}
- (NSAttributedString *) attributedStringForObjectValue: (id)value
                                  withDefaultAttributes: (NSDictionary *)attributes
{
  if (value == nil) nils++;
  return value ? AUTORELEASE([[NSAttributedString alloc] initWithString: value
                                                            attributes: attributes]) : nil;
}
- (BOOL) getObjectValue: (id *)value forString: (NSString *)string
       errorDescription: (NSString **)error
{
  *value = string;
  return YES;
}
@end

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];

  START_SET("NSCell nil formatter value")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  StringFormatter *formatter = AUTORELEASE([StringFormatter new]);
  NSTextField *field = AUTORELEASE([[NSTextField alloc] initWithFrame: NSMakeRect(0, 0, 100, 22)]);
  [field setFormatter: formatter];
  [field setObjectValue: nil];
  PASS_EQUAL([field stringValue], @"", "a cell without a value shows nothing");
  PASS([[field attributedStringValue] length] == 0, "and has an empty attributed string");
  [[field cell] cellSize];
  PASS(formatter->nils == 0, "its formatter isn't asked to format nil");

  [field setObjectValue: @"body"];
  PASS_EQUAL([[field attributedStringValue] string], @"body", "a value goes through the formatter");

  END_SET("NSCell nil formatter value")
  [arp release];
  return 0;
}
