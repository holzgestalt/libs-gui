#import "Testing.h"
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>

@interface Listener : NSObject <CAAnimationDelegate>
{
@public
  NSMutableArray *events;
}
@end

@implementation Listener
- (id) init
{
  if ((self = [super init]) != nil)
    events = [NSMutableArray new];
  return self;
}
- (void) animationDidStart: (CAAnimation *)anim
{
  [events addObject: @"start"];
}
- (void) animationDidStop: (CAAnimation *)anim finished: (BOOL)flag
{
  [events addObject: flag ? @"finished" : @"removed"];
}
@end

static void
runFor(NSTimeInterval seconds)
{
  [[NSRunLoop currentRunLoop] runUntilDate:
    [NSDate dateWithTimeIntervalSinceNow: seconds]];
}

int main(int argc, const char **argv)
{
  START_SET("CAAnimation timing")
  CALayer *layer = [CALayer layer];
  Listener *listener = AUTORELEASE([Listener new]);
  CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath: @"opacity"];
  CAAnimation *added;
  NSData *data;
  CABasicAnimation *decoded;

  fade.duration = 0.1;
  fade.fromValue = @1;
  fade.toValue = @0;
  fade.delegate = listener;
  PASS(fade.speed == 1 && fade.removedOnCompletion
    && [fade.fillMode isEqualToString: kCAFillModeRemoved],
    "a new animation runs at speed 1, is removed on completion and fills "
    "nothing");

  [layer addAnimation: fade forKey: @"fade"];
  added = [layer animationForKey: @"fade"];
  PASS(added != nil && added != fade
    && [[(CABasicAnimation *)added keyPath] isEqualToString: @"opacity"],
    "the layer keeps a copy of the animation");
  PASS_EQUAL([layer animationKeys], [NSArray arrayWithObject: @"fade"],
    "the layer gives its animation keys");
  PASS([listener->events count] == 0,
    "the delegate hears nothing before the run loop runs");

  runFor(0.02);
  PASS_EQUAL(listener->events, [NSArray arrayWithObject: @"start"],
    "the delegate hears that the animation started");
  runFor(0.2);
  PASS_EQUAL(listener->events, (@[@"start", @"finished"]),
    "and that it finished, after its duration");
  PASS([layer animationForKey: @"fade"] == nil,
    "an animation removed on completion is gone when it ends");

  [listener->events removeAllObjects];
  fade.removedOnCompletion = NO;
  fade.fillMode = kCAFillModeForwards;
  [layer addAnimation: fade forKey: @"kept"];
  runFor(0.2);
  PASS([layer animationForKey: @"kept"] != nil,
    "an animation not removed on completion stays");
  [layer removeAllAnimations];
  runFor(0.02);
  PASS_EQUAL(listener->events, (@[@"start", @"finished"]),
    "removing an animation that ended doesn't call its delegate again");
  PASS([layer animationKeys] == nil, "the layer has no animations left");

  [listener->events removeAllObjects];
  fade.duration = 10;
  [layer addAnimation: fade forKey: @"long"];
  [layer removeAnimationForKey: @"long"];
  PASS([listener->events count] == 0,
    "the delegate of a removed animation hears of it later");
  runFor(0.02);
  PASS_EQUAL(listener->events, [NSArray arrayWithObject: @"removed"],
    "it hears that the animation didn't finish");

  [listener->events removeAllObjects];
  [layer addAnimation: fade forKey: @"same"];
  [layer addAnimation: fade forKey: @"same"];
  runFor(0.02);
  PASS_EQUAL(listener->events, (@[@"removed", @"start"]),
    "an animation for the same key replaces the one before");
  [layer removeAllAnimations];
  runFor(0.02);

  fade.autoreverses = YES;
  fade.repeatCount = 2;
  fade.duration = 0.05;
  fade.removedOnCompletion = YES;
  [listener->events removeAllObjects];
  [layer addAnimation: fade forKey: nil];
  runFor(0.12);
  PASS(![listener->events containsObject: @"finished"],
    "repeats and reversals make an animation run longer");
  runFor(0.2);
  PASS([listener->events containsObject: @"finished"],
    "it finishes after all of them");

  data = [NSKeyedArchiver archivedDataWithRootObject: fade];
  decoded = [NSKeyedUnarchiver unarchiveObjectWithData: data];
  PASS(decoded != nil && decoded.duration == 0.05 && decoded.autoreverses
    && decoded.repeatCount == 2 && [decoded.keyPath isEqualToString: @"opacity"]
    && [decoded.toValue isEqual: @0],
    "an animation is archived with its values");

  CAAnimationGroup *group = [CAAnimationGroup animation];
  group.animations = [NSArray arrayWithObject: fade];
  group.duration = 0.3;
  PASS([[[group copy] animations] count] == 1,
    "a group is copied with its animations");
  END_SET("CAAnimation timing")

  START_SET("CATransaction")
  CALayer *layer = [CALayer layer];
  CABasicAnimation *move = [CABasicAnimation animationWithKeyPath: @"position"];
  __block int completions = 0;

  PASS([CATransaction animationDuration] == 0.25
    && ![CATransaction disableActions],
    "transactions animate for 0.25 seconds, with actions");

  [CATransaction begin];
  [CATransaction setAnimationDuration: 2];
  [CATransaction begin];
  PASS([CATransaction animationDuration] == 2,
    "a nested transaction has the values of the one around it");
  [CATransaction setDisableActions: YES];
  [CATransaction commit];
  PASS(![CATransaction disableActions],
    "its own values end with it");
  [CATransaction setCompletionBlock: ^{ completions++; }];
  [CATransaction commit];
  PASS(completions == 0, "the completion block doesn't run at once");
  runFor(0.02);
  PASS(completions == 1,
    "it runs when the run loop runs, if no animation was added");

  move.duration = 0.1;
  [CATransaction begin];
  [CATransaction setCompletionBlock: ^{ completions++; }];
  [layer addAnimation: move forKey: @"move"];
  [CATransaction commit];
  runFor(0.05);
  PASS(completions == 1,
    "a completion block waits for the transaction's animations");
  runFor(0.2);
  PASS(completions == 2, "and runs once they have ended");

  [CATransaction setAnimationDuration: 1];
  PASS([CATransaction animationDuration] == 1,
    "a value set outside a transaction begins one");
  runFor(0.02);
  PASS([CATransaction animationDuration] == 0.25,
    "which is committed when the run loop runs");
  END_SET("CATransaction")
  return 0;
}
