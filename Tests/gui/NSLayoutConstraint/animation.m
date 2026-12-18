#include "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#import <QuartzCore/CAMediaTimingFunction.h>
#include <math.h>

static void pump(void)
{
  [[NSRunLoop currentRunLoop] runUntilDate: [NSDate dateWithTimeIntervalSinceNow: 0.01]];
}

int main(void)
{
  START_SET("Constraint animations")

  CAMediaTimingFunction *function = [CAMediaTimingFunction functionWithName:
    kCAMediaTimingFunctionEaseInEaseOut];
  float first[2], second[2];
  [function getControlPointAtIndex: 1 values: first];
  [function getControlPointAtIndex: 2 values: second];
  PASS(fabs(first[0] - 0.42) < 0.0001 && first[1] == 0
    && fabs(second[0] - 0.58) < 0.0001 && second[1] == 1,
    "the named timing function has the expected Bézier control points");
  NSData *data = [NSKeyedArchiver archivedDataWithRootObject: function];
  CAMediaTimingFunction *decoded = [NSKeyedUnarchiver unarchiveObjectWithData: data];
  [decoded getControlPointAtIndex: 1 values: first];
  PASS(fabs(first[0] - 0.42) < 0.0001 && first[1] == 0,
    "a timing function survives archiving");

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
    [localException raise];
  NS_ENDHANDLER

  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 200, 200)
              styleMask: NSWindowStyleMaskBorderless
                backing: NSBackingStoreBuffered defer: NO]);
  NSView *container = [window contentView];
  NSView *child = AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  [child setTranslatesAutoresizingMaskIntoConstraints: NO];
  [container addSubview: child];
  NSLayoutConstraint *height = [[child heightAnchor] constraintEqualToConstant: 100];
  NSLayoutConstraint *width = [[child widthAnchor] constraintEqualToConstant: 100];
  [NSLayoutConstraint activateConstraints: @[height, width,
    [[child leftAnchor] constraintEqualToAnchor: [container leftAnchor]],
    [[child bottomAnchor] constraintEqualToAnchor: [container bottomAnchor]]]];
  [window layoutIfNeeded];

  __block NSUInteger completions = 0;
  __block BOOL inherited = NO;
  [NSAnimationContext runAnimationGroup: ^(NSAnimationContext *context) {
    context.duration = 0.3;
    context.timingFunction = function;
    [NSAnimationContext runAnimationGroup: ^(NSAnimationContext *inner) {
      inherited = inner.timingFunction == function && inner.duration == context.duration;
      height.animator.constant = 0;
    } completionHandler: nil];
    context.duration = 0.05;
    width.animator.constant = 80;
  } completionHandler: ^{
    completions++;
  }];
  PASS(inherited, "the nested context inherits the duration and timing function");
  PASS(completions == 0 && height.constant == 100,
    "a nonzero duration schedules the constraint change");

  BOOL intermediate = NO, waitsForLongerAnimation = NO;
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow: 2];
  while (completions == 0 && [deadline timeIntervalSinceNow] > 0)
    {
      pump();
      intermediate |= height.constant > 0 && height.constant < 100
        && fabs(NSHeight([child frame]) - height.constant) < 0.1;
      waitsForLongerAnimation |= width.constant == 80 && height.constant > 0 && completions == 0;
    }
  PASS(intermediate, "the view follows intermediate constraint values");
  PASS(waitsForLongerAnimation, "the group waits for the longest animation");
  PASS(completions == 1 && height.constant == 0 && width.constant == 80
    && NSHeight([child frame]) < 0.1,
    "completion runs once the animated constants reach their destinations");

  completions = 0;
  [NSAnimationContext runAnimationGroup: ^(NSAnimationContext *context) {
    context.duration = 0.2;
    height.animator.constant = 100;
  } completionHandler: ^{
    completions++;
  }];
  height.constant = 40;
  deadline = [NSDate dateWithTimeIntervalSinceNow: 0.3];
  while ([deadline timeIntervalSinceNow] > 0)
    pump();
  PASS(completions == 1 && height.constant == 40,
    "a direct constraint change cancels an older animation");

  completions = 0;
  [NSAnimationContext runAnimationGroup: ^(NSAnimationContext *context) {
    context.duration = 0.3;
    height.animator.constant = 100;
  } completionHandler: ^{
    completions++;
  }];
  pump();
  [NSAnimationContext runAnimationGroup: ^(NSAnimationContext *context) {
    context.duration = 0.05;
    height.animator.constant = 10;
  } completionHandler: ^{
    completions++;
  }];
  deadline = [NSDate dateWithTimeIntervalSinceNow: 0.4];
  while ([deadline timeIntervalSinceNow] > 0)
    pump();
  PASS(completions == 2 && height.constant == 10,
    "retargeting a constraint cancels the previous animation without overwriting the new destination");

  [NSAnimationContext runAnimationGroup: ^(NSAnimationContext *context) {
    context.duration = 0;
    height.animator.constant = 20;
  } completionHandler: nil];
  PASS(height.constant == 20, "zero-duration changes apply immediately");

  END_SET("Constraint animations")
  return 0;
}
