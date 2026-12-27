/* GNUstep turns no scrolls into swipes: the handler hears the swipe end. */
#import <AppKit/AppKit.h>
#import "Testing.h"

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSEvent *event = [NSEvent otherEventWithType: NSApplicationDefined
                                      location: NSZeroPoint
                                 modifierFlags: 0
                                     timestamp: 0
                                  windowNumber: 0
                                       context: nil
                                       subtype: 0
                                         data1: 0
                                         data2: 0];
  __block NSUInteger calls = 0;
  __block NSEventPhase lastPhase = NSEventPhaseNone;
  __block BOOL completed = NO;
  __block CGFloat amount = 1;

  PASS(![NSEvent isSwipeTrackingFromScrollEventsEnabled],
    "scrolls aren't turned into swipes");
  [event trackSwipeEventWithOptions: 0
           dampenAmountThresholdMin: -1
                                max: 1
                       usingHandler: ^(CGFloat a, NSEventPhase p, BOOL c, BOOL *s) {
    calls++;
    amount = a;
    lastPhase = p;
    completed = c;
  }];
  PASS(calls == 1, "the handler is called once");
  PASS(lastPhase == NSEventPhaseCancelled && completed && amount == 0,
    "with the swipe cancelled, complete and without an amount");
  [arp release];
  return 0;
}
