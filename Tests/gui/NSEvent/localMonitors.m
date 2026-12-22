/* +addLocalMonitorForEventsMatchingMask:handler: and +removeMonitor:.
   A handler sees the events whose type is in its mask, in the order the
   monitors were added, and returns the event to dispatch or nil.
   NSApplication passes each event it dispatches through the private
   +_eventByCallingLocalMonitors: before -sendEvent:, tested directly here
   so the test needs no display. */
#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <AppKit/NSEvent.h>

@interface NSEvent (LocalMonitors)
+ (NSEvent *) _eventByCallingLocalMonitors: (NSEvent *)theEvent;
@end

static NSEvent *
makeEvent(NSEventType type)
{
  return [NSEvent otherEventWithType: type
                            location: NSZeroPoint
                       modifierFlags: 0
                           timestamp: 0
                        windowNumber: 0
                             context: nil
                             subtype: 0
                               data1: 0
                               data2: 0];
}

int main(int argc, const char **argv)
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  NSEvent *periodic = makeEvent(NSEventTypePeriodic);
  NSEvent *defined = makeEvent(NSEventTypeApplicationDefined);
  NSEvent *other = makeEvent(NSEventTypeApplicationDefined);
  __block int calls = 0;
  __block int secondCalls = 0;
  id first;
  id second;

  START_SET("NSEvent local monitors")

  PASS([NSEvent _eventByCallingLocalMonitors: defined] == defined,
    "without monitors an event is dispatched unchanged");

  first = [NSEvent addLocalMonitorForEventsMatchingMask:
    NSEventMaskApplicationDefined handler: ^NSEvent *(NSEvent *e) {
      calls++;
      return e;
    }];
  PASS(first != nil, "adding a monitor returns an object");
  PASS([NSEvent _eventByCallingLocalMonitors: defined] == defined
    && calls == 1, "a matching event reaches the handler and is kept");
  PASS([NSEvent _eventByCallingLocalMonitors: periodic] == periodic
    && calls == 1, "an event outside the mask does not reach the handler");

  second = [NSEvent addLocalMonitorForEventsMatchingMask: NSEventMaskAny
    handler: ^NSEvent *(NSEvent *e) {
      secondCalls++;
      return (e == defined) ? other : nil;
    }];
  PASS([NSEvent _eventByCallingLocalMonitors: defined] == other
    && calls == 2 && secondCalls == 1,
    "monitors run in order and a handler can replace the event");
  PASS([NSEvent _eventByCallingLocalMonitors: periodic] == nil
    && secondCalls == 2, "a handler returning nil drops the event");

  [NSEvent removeMonitor: second];
  PASS([NSEvent _eventByCallingLocalMonitors: defined] == defined
    && calls == 3 && secondCalls == 2,
    "a removed monitor is no longer called");
  [NSEvent removeMonitor: first];
  PASS([NSEvent _eventByCallingLocalMonitors: defined] == defined
    && calls == 3, "with every monitor removed nothing is called");
  [NSEvent removeMonitor: nil];
  [NSEvent removeMonitor: first];
  PASS(YES, "removing nil or a monitor twice is harmless");

  END_SET("NSEvent local monitors")
  [pool release];
  return 0;
}
