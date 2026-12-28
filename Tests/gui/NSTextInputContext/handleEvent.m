/* A view's text input context hands key events to the view's
   -interpretKeyEvents:, and leaves other events to the view. A view that
   adopts NSTextInputClient in a class extension has one too: Clang leaves
   such protocols out for the GNUstep runtime. */
#include "Testing.h"
#import <AppKit/AppKit.h>

@interface Client : NSView <NSTextInputClient>
{
@public
  NSMutableString *text;
  NSMutableArray *commands;
}
@end

@implementation Client
- (id) initWithFrame: (NSRect)frame
{
  if ((self = [super initWithFrame: frame]) != nil)
    {
      text = [NSMutableString new];
      commands = [NSMutableArray new];
    }
  return self;
}
- (BOOL) hasMarkedText { return NO; }
- (NSRange) markedRange { return NSMakeRange(NSNotFound, 0); }
- (NSRange) selectedRange { return NSMakeRange([text length], 0); }
- (void) setMarkedText: (id)s selectedRange: (NSRange)r replacementRange: (NSRange)rr {}
- (void) unmarkText {}
- (NSArray *) validAttributesForMarkedText { return [NSArray array]; }
- (NSAttributedString *) attributedSubstringForProposedRange: (NSRange)r
                                                 actualRange: (NSRangePointer)a
{
  return nil;
}
- (void) insertText: (id)s replacementRange: (NSRange)r
{
  [text appendString: [s isKindOfClass: [NSAttributedString class]]
    ? [s string] : s];
}
- (NSUInteger) characterIndexForPoint: (NSPoint)p { return 0; }
- (NSRect) firstRectForCharacterRange: (NSRange)r actualRange: (NSRangePointer)a
{
  return NSZeroRect;
}
- (void) doCommandBySelector: (SEL)selector
{
  [commands addObject: NSStringFromSelector(selector)];
}
@end

/* Adopts the protocol where TextMate's text view does. */
@interface ExtensionClient : NSView
{
@public
  NSMutableArray *commands;
}
@end

@interface ExtensionClient () <NSTextInputClient>
@end

@implementation ExtensionClient
- (id) initWithFrame: (NSRect)frame
{
  if ((self = [super initWithFrame: frame]) != nil)
    commands = [NSMutableArray new];
  return self;
}
- (BOOL) hasMarkedText { return NO; }
- (NSRange) markedRange { return NSMakeRange(NSNotFound, 0); }
- (NSRange) selectedRange { return NSMakeRange(0, 0); }
- (void) setMarkedText: (id)s selectedRange: (NSRange)r replacementRange: (NSRange)rr {}
- (void) unmarkText {}
- (NSArray *) validAttributesForMarkedText { return [NSArray array]; }
- (NSAttributedString *) attributedSubstringForProposedRange: (NSRange)r
                                                 actualRange: (NSRangePointer)a
{
  return nil;
}
- (void) insertText: (id)s replacementRange: (NSRange)r {}
- (NSUInteger) characterIndexForPoint: (NSPoint)p { return 0; }
- (NSRect) firstRectForCharacterRange: (NSRange)r actualRange: (NSRangePointer)a
{
  return NSZeroRect;
}
- (void) doCommandBySelector: (SEL)selector
{
  [commands addObject: NSStringFromSelector(selector)];
}
@end

static NSEvent *
key(NSString *characters, unsigned short code)
{
  return [NSEvent keyEventWithType: NSKeyDown
                          location: NSZeroPoint
                     modifierFlags: 0
                         timestamp: 0
                      windowNumber: 0
                           context: nil
                        characters: characters
       charactersIgnoringModifiers: characters
                         isARepeat: NO
                           keyCode: code];
}

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSTextInputContext")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  Client *client = AUTORELEASE([[Client alloc] initWithFrame: NSMakeRect(0, 0, 10, 10)]);
  NSView *plain = AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 10, 10)]);
  NSTextInputContext *context = [client inputContext];
  unichar enter = '\r';
  NSEvent *click = [NSEvent mouseEventWithType: NSLeftMouseDown
                                      location: NSZeroPoint
                                 modifierFlags: 0
                                     timestamp: 0
                                  windowNumber: 0
                                       context: nil
                                   eventNumber: 0
                                    clickCount: 1
                                      pressure: 1];

  PASS(context != nil && [context client] == client,
    "a text input client has an input context");
  PASS([client inputContext] == context, "it keeps it");
  PASS([plain inputContext] == nil, "other views have none");

  PASS([context handleEvent: key(@"a", 0)], "the context handles key events");
  PASS_EQUAL(client->text, @"a", "typed text is inserted into the client");
  [context handleEvent: key([NSString stringWithCharacters: &enter length: 1], 36)];
  PASS([client->commands containsObject: @"insertNewline:"],
    "bound keys send their commands");
  PASS(![context handleEvent: click], "mouse events are left to the view");

  ExtensionClient *extension = AUTORELEASE([[ExtensionClient alloc]
    initWithFrame: NSMakeRect(0, 0, 10, 10)]);
  unichar backspace = NSDeleteCharacter;
  PASS([extension inputContext] != nil,
    "a client that adopts the protocol in a class extension has an input context");
  [[extension inputContext] handleEvent:
    key([NSString stringWithCharacters: &backspace length: 1], 51)];
  PASS([extension->commands containsObject: @"deleteBackward:"],
    "and Backspace deletes in it");
  END_SET("NSTextInputContext")

  DESTROY(arp);
  return 0;
}
