/* +imageNamed: returns an NSImage and template is a property, as on
   macOS, so [NSImage imageNamed: name].template = YES compiles and the
   flag reads back.  Checked against AppKit. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSImage.h>

int main(int argc, const char **argv)
{
  START_SET("NSImage template property")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSImage *image = AUTORELEASE([[NSImage alloc]
    initWithSize: NSMakeSize(4, 4)]);

  PASS(image.template == NO, "an image isn't a template at first");
  image.template = YES;
  PASS(image.template, "template reads back with dot syntax");
  PASS([image isTemplate], "isTemplate agrees");

  [image setName: @"templatePropertyTest"];
  [NSImage imageNamed: @"templatePropertyTest"].template = NO;
  PASS(image.template == NO,
    "an image from imageNamed: takes property syntax");
  [image setName: nil];

  END_SET("NSImage template property")
  return 0;
}
