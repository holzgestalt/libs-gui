/* GNUstep's clicks have one stage: there are no force clicks. */
#import <AppKit/AppKit.h>
#import "Testing.h"

static NSEvent *
mouseDown(float pressure)
{
  return [NSEvent mouseEventWithType: NSLeftMouseDown location: NSZeroPoint
    modifierFlags: 0 timestamp: 0 windowNumber: 0 context: nil
    eventNumber: 0 clickCount: 1 pressure: pressure];
}

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSEvent *other = [NSEvent otherEventWithType: NSApplicationDefined
    location: NSZeroPoint modifierFlags: 0 timestamp: 0 windowNumber: 0
    context: nil subtype: 0 data1: 0 data2: 0];

  PASS([mouseDown(1.0) stage] == 1, "a click with pressure is in stage 1");
  PASS([mouseDown(0.0) stage] == 0, "one without is in no stage");
  PASS([other stage] == 0, "nor is another event");
  PASS([mouseDown(1.0) stageTransition] == 0, "no click moves to a next stage");
  [arp release];
  return 0;
}
