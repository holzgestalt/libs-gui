/* A native peer that sends an event to its view directly makes it NSApp's
   current event first, as -sendEvent: does: TextMate's text view scrolls
   while a selection is dragged by where [NSApp currentEvent] is. */
#include "Testing.h"

#import <Foundation/Foundation.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSEvent.h>
#import <GNUstepGUI/GSNativeView.h>

int main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  START_SET("GSSetCurrentEvent")

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name] isEqualToString: NSInternalInconsistencyException])
        SKIP("It looks like GNUstep backend is not yet installed")
    }
  NS_ENDHANDLER

  NSEvent *drag = [NSEvent mouseEventWithType: NSLeftMouseDragged
                                     location: NSMakePoint(40, 30)
                                modifierFlags: 0
                                    timestamp: 0
                                 windowNumber: 0
                                      context: nil
                                  eventNumber: 0
                                   clickCount: 1
                                     pressure: 1];

  GSSetCurrentEvent(drag);
  PASS([NSApp currentEvent] == drag, "the event becomes NSApp's current event");
  GSSetCurrentEvent(nil);
  PASS([NSApp currentEvent] == drag, "no event leaves the current one");

  END_SET("GSSetCurrentEvent")
  DESTROY(arp);
  return 0;
}
