/* NSText's flags are properties, as on macOS, so dot syntax finds them. */
#import <AppKit/AppKit.h>
#import "Testing.h"

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSTextView *text;

  START_SET("NSText properties")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  text = AUTORELEASE([[NSTextView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);

  text.editable = NO;
  PASS(!text.editable && ![text isEditable], "editable is a property");
  text.selectable = NO;
  PASS(!text.selectable, "selectable is a property");
  text.richText = NO;
  PASS(!text.richText && !text.importsGraphics, "richText is a property");
  text.fieldEditor = YES;
  PASS(text.fieldEditor, "fieldEditor is a property");
  text.horizontallyResizable = YES;
  PASS(text.horizontallyResizable, "horizontallyResizable is a property");
  text.maxSize = NSMakeSize(500, 600);
  PASS(NSEqualSizes(text.maxSize, NSMakeSize(500, 600)), "maxSize is a property");
  PASS(!text.rulerVisible, "rulerVisible is a read only property");
  END_SET("NSText properties")
  [arp release];
  return 0;
}
