#import "Testing.h"
#import <AppKit/AppKit.h>

/* An element the old way: it answers by attribute name. */
@interface OldStyle : NSView
@end
@implementation OldStyle
- (id) accessibilityAttributeValue: (NSString *)attribute
{
  if ([attribute isEqualToString: NSAccessibilityRoleAttribute])
    return NSAccessibilityTextAreaRole;
  return [super accessibilityAttributeValue: attribute];
}
@end

@interface Searcher : NSObject <NSAccessibilityCustomRotorItemSearchDelegate>
@end
@implementation Searcher
- (NSAccessibilityCustomRotorItemResult *) rotor: (NSAccessibilityCustomRotor *)rotor
                       resultForSearchParameters: (NSAccessibilityCustomRotorSearchParameters *)parameters
{
  return nil;
}
@end

int main(int argc, const char **argv)
{
  START_SET("NSAccessibility properties")
  NSAccessibilityElement *element = AUTORELEASE([NSAccessibilityElement new]);
  NSValue *range;

  PASS(![element isAccessibilityElement] && [element accessibilityLabel] == nil,
    "an element starts without values");
  [element setAccessibilityElement: YES];
  [element setAccessibilityLabel: @"Symbols"];
  [element setAccessibilityRole: NSAccessibilityGroupRole];
  [element setAccessibilitySelectedTextRange: NSMakeRange(2, 3)];
  [element setAccessibilityFrame: NSMakeRect(1, 2, 3, 4)];
  PASS([element isAccessibilityElement]
    && [[element accessibilityLabel] isEqualToString: @"Symbols"]
    && NSEqualRanges([element accessibilitySelectedTextRange],
                     NSMakeRange(2, 3)),
    "an element keeps the values it is told");
  PASS_EQUAL([element accessibilityAttributeValue:
    NSAccessibilityDescriptionAttribute], @"Symbols",
    "a label is the description attribute");
  PASS_EQUAL([element accessibilityAttributeValue: NSAccessibilityRoleAttribute],
    NSAccessibilityGroupRole, "the role is its attribute");
  range = [element accessibilityAttributeValue:
    NSAccessibilitySelectedTextRangeAttribute];
  PASS(NSEqualRanges([range rangeValue], NSMakeRange(2, 3)),
    "a range attribute is a range value");
  PASS(NSEqualPoints([[element accessibilityAttributeValue:
    NSAccessibilityPositionAttribute] pointValue], NSMakePoint(1, 2))
    && NSEqualSizes([[element accessibilityAttributeValue:
    NSAccessibilitySizeAttribute] sizeValue], NSMakeSize(3, 4)),
    "the position and size come from the frame");
  [element accessibilitySetValue: @"Help me"
                    forAttribute: NSAccessibilityHelpAttribute];
  PASS_EQUAL([element accessibilityHelp], @"Help me",
    "an attribute set by name is the property");
  PASS([[element accessibilityAttributeNames]
    containsObject: NSAccessibilityHelpAttribute],
    "the attribute names include those set");
  PASS(![element accessibilityIsIgnored], "an element isn't ignored");
  [element setAccessibilityLabel: nil];
  PASS([element accessibilityLabel] == nil, "setting nil forgets a value");

  Searcher *searcher = AUTORELEASE([Searcher new]);
  NSAccessibilityCustomRotor *rotor = AUTORELEASE([[NSAccessibilityCustomRotor
    alloc] initWithLabel: @"Symbols" itemSearchDelegate: searcher]);
  PASS(rotor != nil && [[rotor label] isEqualToString: @"Symbols"]
    && [rotor itemSearchDelegate] == searcher,
    "a rotor keeps its label and delegate");
  NSAccessibilityCustomRotorItemResult *result
    = AUTORELEASE([[NSAccessibilityCustomRotorItemResult alloc]
      initWithTargetElement: element]);
  [result setTargetRange: NSMakeRange(4, 2)];
  [result setCustomLabel: @"main"];
  PASS([result targetElement] == element
    && NSEqualRanges([result targetRange], NSMakeRange(4, 2))
    && [[result customLabel] isEqualToString: @"main"],
    "a rotor result keeps its element, range and label");
  NSAccessibilityCustomRotorSearchParameters *parameters
    = AUTORELEASE([NSAccessibilityCustomRotorSearchParameters new]);
  [parameters setFilterString: @"ma"];
  [parameters setCurrentItem: result];
  [parameters setSearchDirection: NSAccessibilityCustomRotorSearchDirectionNext];
  PASS([[parameters filterString] isEqualToString: @"ma"]
    && [parameters currentItem] == result
    && [parameters searchDirection] == NSAccessibilityCustomRotorSearchDirectionNext,
    "search parameters keep their values");
  END_SET("NSAccessibility properties")

  START_SET("NSAccessibility defaults of views and windows")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(100, 100, 200, 100)
              styleMask: NSWindowStyleMaskTitled
                backing: NSBackingStoreBuffered
                  defer: YES]);
  NSView *content = [window contentView];
  NSButton *button = AUTORELEASE([[NSButton alloc]
    initWithFrame: NSMakeRect(10, 20, 80, 30)]);
  OldStyle *old = AUTORELEASE([[OldStyle alloc]
    initWithFrame: NSMakeRect(0, 0, 10, 10)]);

  [window setTitle: @"Document"];
  [button setTitle: @"OK"];
  [content addSubview: button];
  [content addSubview: old];

  PASS([button accessibilityParent] == content
    && [content accessibilityParent] == window
    && [window accessibilityParent] == NSApp,
    "the parents are the superview, the window and the application");
  PASS([[content accessibilityChildren] containsObject: button],
    "a view's children are its subviews");
  PASS_EQUAL([button accessibilityRole], NSAccessibilityButtonRole,
    "a button's role is button");
  PASS_EQUAL([button accessibilityTitle], @"OK",
    "a button's title is its title");
  PASS([button isAccessibilityElement] && ![content isAccessibilityElement],
    "controls are elements, plain views aren't");
  PASS_EQUAL([window accessibilityTitle], @"Document",
    "a window's title is its title");
  PASS_EQUAL([window accessibilityRole], NSAccessibilityWindowRole,
    "a window's role is window");
  PASS([button accessibilityWindow] == window, "a view's window is its window");
  NSRect frame = [button accessibilityFrame];
  NSRect expected = [window convertRectToScreen:
    [button convertRect: [button bounds] toView: nil]];
  PASS(NSEqualRects(frame, expected), "a view's frame is on the screen");
  [button setAccessibilityLabel: @"Confirm"];
  PASS_EQUAL([button accessibilityAttributeValue:
    NSAccessibilityDescriptionAttribute], @"Confirm",
    "a view keeps a label it is told");
  [button setAccessibilityRole: NSAccessibilityRadioButtonRole];
  PASS_EQUAL([button accessibilityRole], NSAccessibilityRadioButtonRole,
    "a role it is told replaces its own");
  PASS_EQUAL([old accessibilityAttributeValue: NSAccessibilityRoleAttribute],
    NSAccessibilityTextAreaRole,
    "an element can answer by attribute name");
  PASS([[old accessibilityAttributeValue: NSAccessibilityParentAttribute]
    isEqual: content], "and pass other attributes on");
  END_SET("NSAccessibility defaults of views and windows")
  return 0;
}
