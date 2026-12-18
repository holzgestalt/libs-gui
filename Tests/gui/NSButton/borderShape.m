#include "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSButton.h>

int main(void)
{
  START_SET("NSButton borderShape")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
        || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display backend available")
    [localException raise];
  NS_ENDHANDLER

  NSButton *button = AUTORELEASE([[NSButton alloc]
    initWithFrame: NSMakeRect(0, 0, 40, 40)]);
  PASS(button.borderShape == NSControlBorderShapeAutomatic,
    "the default border shape is automatic");
  NSData *oldData = [NSKeyedArchiver archivedDataWithRootObject: button];
  NSButton *decoded = [NSKeyedUnarchiver unarchiveObjectWithData: oldData];
  PASS(decoded.borderShape == NSControlBorderShapeAutomatic,
    "an archived button with the default shape stays automatic");

  [button setBezelStyle: NSRoundedBezelStyle];
  button.borderShape = NSControlBorderShapeCapsule;
  PASS(button.borderShape == NSControlBorderShapeCapsule,
    "the capsule border shape round-trips");
  button.borderShape = NSControlBorderShapeRoundedRectangle;
  PASS(button.borderShape == NSControlBorderShapeRoundedRectangle,
    "the rounded rectangle border shape round-trips");
  button.borderShape = NSControlBorderShapeCircle;
  PASS(button.borderShape == NSControlBorderShapeCircle
    && [button bezelStyle] == NSRoundedBezelStyle,
    "the circle shape preserves the original bezel style");
  [button setBezelStyle: NSTexturedRoundedBezelStyle];
  PASS(button.borderShape == NSControlBorderShapeCircle,
    "changing the bezel style preserves the requested shape");

  NSData *data = [NSKeyedArchiver archivedDataWithRootObject: button];
  decoded = [NSKeyedUnarchiver unarchiveObjectWithData: data];
  PASS(decoded.borderShape == NSControlBorderShapeCircle,
    "the requested shape survives keyed archiving");
#ifdef GNUSTEP
  data = [NSArchiver archivedDataWithRootObject: button];
  decoded = [NSUnarchiver unarchiveObjectWithData: data];
  PASS(decoded.borderShape == NSControlBorderShapeCircle,
    "the requested shape survives unkeyed archiving");
#endif
  button.borderShape = NSControlBorderShapeAutomatic;
  PASS(button.borderShape == NSControlBorderShapeAutomatic,
    "the theme's automatic border shape can be restored");
  END_SET("NSButton borderShape")
  return 0;
}
