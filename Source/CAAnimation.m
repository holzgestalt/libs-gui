/*
   CAAnimation.m

   Core Animation's animations and transactions.

   Copyright (C) 2026 Free Software Foundation, Inc.

   This file is part of the GNUstep GUI Library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.	 See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the
   Free Software Foundation, 51 Franklin Street, Fifth Floor,
   Boston, MA 02110-1301, USA.

*/

#import <Foundation/Foundation.h>
#import "AppKit/NSApplication.h"
#import "QuartzCore/CAAnimation.h"
#import "QuartzCore/CATransaction.h"
#import "GSLayerAnimation.h"
#include <math.h>
#include <time.h>

CAMediaTimingFillMode const kCAFillModeForwards = @"forwards";
CAMediaTimingFillMode const kCAFillModeBackwards = @"backwards";
CAMediaTimingFillMode const kCAFillModeBoth = @"both";
CAMediaTimingFillMode const kCAFillModeRemoved = @"removed";

NSString * const kCATransactionAnimationDuration = @"animationDuration";
NSString * const kCATransactionDisableActions = @"disableActions";
NSString * const kCATransactionAnimationTimingFunction
  = @"animationTimingFunction";
NSString * const kCATransactionCompletionBlock = @"completionBlock";

/* The run loop modes animations end in, as Core Animation's do while
   menus track and modal panels run. */
static NSArray *
animationModes(void)
{
  static NSArray *modes = nil;

  if (modes == nil)
    {
      modes = [[NSArray alloc] initWithObjects: NSDefaultRunLoopMode,
        NSModalPanelRunLoopMode, NSEventTrackingRunLoopMode, nil];
    }
  return modes;
}

/* How long an animation runs, in seconds, from when it begins. */
static NSTimeInterval
activeDuration(CAAnimation *animation)
{
  CFTimeInterval duration = [animation duration];
  float speed = [animation speed];
  CFTimeInterval total;

  if (duration <= 0)
    {
      duration = 0.25;
    }
  if ([animation repeatDuration] > 0)
    {
      total = [animation repeatDuration];
    }
  else
    {
      float count = [animation repeatCount];

      if (isinf(count))
        {
          return INFINITY;
        }
      total = duration * (count > 0 ? count : 1);
      if ([animation autoreverses])
        {
          total *= 2;
        }
    }
  if (speed == 0)
    {
      return INFINITY;
    }
  return total / fabs(speed);
}

static NSTimeInterval
mediaTime(void)
{
  struct timespec now;

  clock_gettime(CLOCK_MONOTONIC, &now);
  return now.tv_sec + now.tv_nsec / 1e9;
}

/* Transactions */

@interface GSTransaction : NSObject
{
@public
  NSMutableDictionary *_values;
  NSUInteger _pending;
  BOOL _committed;
  BOOL _implicit;
  BOOL _completed;
}
- (void) animationEnded;
@end

static NSMutableArray *
transactionStack(BOOL create)
{
  NSMutableDictionary *d = [[NSThread currentThread] threadDictionary];
  NSMutableArray *stack = [d objectForKey: @"GSCATransactions"];

  if (stack == nil && create)
    {
      stack = [NSMutableArray array];
      [d setObject: stack forKey: @"GSCATransactions"];
    }
  return stack;
}

/* The innermost transaction, begun implicitly if there is none. */
static GSTransaction *
currentTransaction(void)
{
  NSMutableArray *stack = transactionStack(YES);

  if ([stack count] == 0)
    {
      GSTransaction *t = AUTORELEASE([GSTransaction new]);

      t->_implicit = YES;
      [stack addObject: t];
      [CATransaction performSelector: @selector(_gsCommitImplicit)
                          withObject: nil
                          afterDelay: 0
                             inModes: animationModes()];
    }
  return [stack lastObject];
}

@implementation GSTransaction

- (id) init
{
  if ((self = [super init]) != nil)
    {
      _values = [NSMutableDictionary new];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_values);
  [super dealloc];
}

- (void) complete
{
  void (^block)(void) = [_values objectForKey: kCATransactionCompletionBlock];

  if (block != nil)
    {
      block();
    }
}

/* Runs the completion block once the transaction is committed and its
   animations have ended. */
- (void) completeIfDone
{
  if (_committed && _pending == 0 && !_completed)
    {
      _completed = YES;
      if ([_values objectForKey: kCATransactionCompletionBlock] != nil)
        {
          [self performSelector: @selector(complete)
                     withObject: nil
                     afterDelay: 0
                        inModes: animationModes()];
        }
    }
}

- (void) animationEnded
{
  if (_pending > 0)
    {
      _pending--;
    }
  [self completeIfDone];
}

@end

@implementation CATransaction

+ (void) begin
{
  [transactionStack(YES) addObject: AUTORELEASE([GSTransaction new])];
}

+ (void) commit
{
  NSMutableArray *stack = transactionStack(NO);
  GSTransaction *t = [stack lastObject];

  if (t == nil)
    {
      NSLog(@"CATransaction: -commit without -begin");
      return;
    }
  RETAIN(t);
  [stack removeLastObject];
  t->_committed = YES;
  [t completeIfDone];
  RELEASE(t);
}

+ (void) _gsCommitImplicit
{
  NSMutableArray *stack = transactionStack(NO);

  while ([stack count] > 0
         && ((GSTransaction *)[stack lastObject])->_implicit)
    {
      [self commit];
    }
}

+ (void) flush
{
}

static NSRecursiveLock *transactionLock = nil;

+ (void) lock
{
  if (transactionLock == nil)
    {
      transactionLock = [NSRecursiveLock new];
    }
  [transactionLock lock];
}

+ (void) unlock
{
  [transactionLock unlock];
}

+ (id) valueForKey: (NSString *)key
{
  NSEnumerator *e = [transactionStack(NO) reverseObjectEnumerator];
  GSTransaction *t;

  while ((t = [e nextObject]) != nil)
    {
      id value = [t->_values objectForKey: key];

      if (value != nil)
        {
          return value;
        }
    }
  return nil;
}

+ (void) setValue: (id)anObject forKey: (NSString *)key
{
  GSTransaction *t = currentTransaction();

  if (anObject == nil)
    {
      [t->_values removeObjectForKey: key];
    }
  else
    {
      [t->_values setObject: anObject forKey: key];
    }
}

+ (CFTimeInterval) animationDuration
{
  id value = [self valueForKey: kCATransactionAnimationDuration];

  return value != nil ? [value doubleValue] : 0.25;
}

+ (void) setAnimationDuration: (CFTimeInterval)duration
{
  [self setValue: [NSNumber numberWithDouble: duration]
          forKey: kCATransactionAnimationDuration];
}

+ (CAMediaTimingFunction *) animationTimingFunction
{
  return [self valueForKey: kCATransactionAnimationTimingFunction];
}

+ (void) setAnimationTimingFunction: (CAMediaTimingFunction *)function
{
  [self setValue: function forKey: kCATransactionAnimationTimingFunction];
}

+ (BOOL) disableActions
{
  return [[self valueForKey: kCATransactionDisableActions] boolValue];
}

+ (void) setDisableActions: (BOOL)flag
{
  [self setValue: [NSNumber numberWithBool: flag]
          forKey: kCATransactionDisableActions];
}

+ (void (^)(void)) completionBlock
{
  return [self valueForKey: kCATransactionCompletionBlock];
}

+ (void) setCompletionBlock: (void (^)(void))block
{
  id copy = [(id)block copy];

  [self setValue: copy forKey: kCATransactionCompletionBlock];
  RELEASE(copy);
}

@end

/* Animations on layers */

@implementation GSLayerAnimation

- (id) initWithAnimation: (CAAnimation *)animation
                  forKey: (NSString *)key
                   layer: (CALayer *)layer
{
  if ((self = [super init]) != nil)
    {
      _layer = layer;
      ASSIGNCOPY(_key, key);
      _animation = [animation copy];
      /* The animation keeps the transactions open now waiting. */
      _transactions = [[NSMutableArray alloc]
        initWithArray: transactionStack(NO)];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_key);
  RELEASE(_animation);
  RELEASE(_transactions);
  [super dealloc];
}

- (void) run
{
  NSTimeInterval delay = 0;
  NSTimeInterval duration = activeDuration(_animation);
  NSEnumerator *e = [_transactions objectEnumerator];
  GSTransaction *t;

  while ((t = [e nextObject]) != nil)
    {
      t->_pending++;
    }
  if ([_animation beginTime] > 0)
    {
      delay = MAX(0, [_animation beginTime] - mediaTime());
    }
  [self performSelector: @selector(begin)
             withObject: nil
             afterDelay: delay
                inModes: animationModes()];
  if (!isinf(duration))
    {
      [self performSelector: @selector(end)
                 withObject: nil
                 afterDelay: delay + duration
                    inModes: animationModes()];
    }
}

- (void) begin
{
  id delegate = [_animation delegate];

  if (_stopped || _started)
    {
      return;
    }
  _started = YES;
  if ([delegate respondsToSelector: @selector(animationDidStart:)])
    {
      [delegate animationDidStart: _animation];
    }
}

- (void) stop
{
  NSEnumerator *e = [_transactions objectEnumerator];
  GSTransaction *t;

  _stopped = YES;
  [NSObject cancelPreviousPerformRequestsWithTarget: self
                                           selector: @selector(begin)
                                             object: nil];
  [NSObject cancelPreviousPerformRequestsWithTarget: self
                                           selector: @selector(end)
                                             object: nil];
  while ((t = [e nextObject]) != nil)
    {
      [t animationEnded];
    }
  [_transactions removeAllObjects];
}

- (void) notifyStop: (NSNumber *)finished
{
  id delegate = [_animation delegate];

  if ([delegate respondsToSelector: @selector(animationDidStop:finished:)])
    {
      [delegate animationDidStop: _animation finished: [finished boolValue]];
    }
}

- (void) end
{
  if (_stopped)
    {
      return;
    }
  RETAIN(self);
  [self begin];
  [self stop];
  if ([_animation isRemovedOnCompletion])
    {
      [_layer _gsForgetAnimation: self];
    }
  [self notifyStop: [NSNumber numberWithBool: YES]];
  RELEASE(self);
}

- (void) cancelNotifying: (BOOL)notify
{
  if (_stopped)
    {
      return;
    }
  [self stop];
  if (notify)
    {
      [self performSelector: @selector(notifyStop:)
                 withObject: [NSNumber numberWithBool: NO]
                 afterDelay: 0
                    inModes: animationModes()];
    }
}

@end

/* The animations */

@implementation CAAnimation

+ (instancetype) animation
{
  return AUTORELEASE([[self alloc] init]);
}

+ (id) defaultValueForKey: (NSString *)key
{
  return nil;
}

+ (BOOL) supportsSecureCoding
{
  return YES;
}

- (BOOL) shouldArchiveValueForKey: (NSString *)key
{
  return YES;
}

- (id) init
{
  if ((self = [super init]) != nil)
    {
      _speed = 1;
      _removedOnCompletion = YES;
      _fillMode = RETAIN(kCAFillModeRemoved);
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_fillMode);
  RELEASE(_timingFunction);
  RELEASE(_delegate);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  CAAnimation *copy = [[[self class] allocWithZone: zone] init];

  copy->_beginTime = _beginTime;
  copy->_duration = _duration;
  copy->_speed = _speed;
  copy->_timeOffset = _timeOffset;
  copy->_repeatCount = _repeatCount;
  copy->_repeatDuration = _repeatDuration;
  copy->_autoreverses = _autoreverses;
  ASSIGN(copy->_fillMode, _fillMode);
  ASSIGN(copy->_timingFunction, _timingFunction);
  ASSIGN(copy->_delegate, _delegate);
  copy->_removedOnCompletion = _removedOnCompletion;
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [coder encodeDouble: _beginTime forKey: @"beginTime"];
  [coder encodeDouble: _duration forKey: @"duration"];
  [coder encodeFloat: _speed forKey: @"speed"];
  [coder encodeDouble: _timeOffset forKey: @"timeOffset"];
  [coder encodeFloat: _repeatCount forKey: @"repeatCount"];
  [coder encodeDouble: _repeatDuration forKey: @"repeatDuration"];
  [coder encodeBool: _autoreverses forKey: @"autoreverses"];
  [coder encodeObject: _fillMode forKey: @"fillMode"];
  [coder encodeObject: _timingFunction forKey: @"timingFunction"];
  [coder encodeBool: _removedOnCompletion forKey: @"removedOnCompletion"];
}

- (id) initWithCoder: (NSCoder *)coder
{
  if ((self = [self init]) != nil)
    {
      _beginTime = [coder decodeDoubleForKey: @"beginTime"];
      _duration = [coder decodeDoubleForKey: @"duration"];
      if ([coder containsValueForKey: @"speed"])
        {
          _speed = [coder decodeFloatForKey: @"speed"];
        }
      _timeOffset = [coder decodeDoubleForKey: @"timeOffset"];
      _repeatCount = [coder decodeFloatForKey: @"repeatCount"];
      _repeatDuration = [coder decodeDoubleForKey: @"repeatDuration"];
      _autoreverses = [coder decodeBoolForKey: @"autoreverses"];
      if ([coder containsValueForKey: @"fillMode"])
        {
          ASSIGN(_fillMode, [coder decodeObjectOfClass: [NSString class]
                                                forKey: @"fillMode"]);
        }
      ASSIGN(_timingFunction,
        [coder decodeObjectOfClass: [CAMediaTimingFunction class]
                            forKey: @"timingFunction"]);
      if ([coder containsValueForKey: @"removedOnCompletion"])
        {
          _removedOnCompletion
            = [coder decodeBoolForKey: @"removedOnCompletion"];
        }
    }
  return self;
}

- (void) runActionForKey: (NSString *)event
                  object: (id)anObject
               arguments: (NSDictionary *)dict
{
  if ([anObject isKindOfClass: [CALayer class]])
    {
      [(CALayer *)anObject addAnimation: self forKey: event];
    }
}

- (CFTimeInterval) beginTime { return _beginTime; }
- (void) setBeginTime: (CFTimeInterval)t { _beginTime = t; }
- (CFTimeInterval) duration { return _duration; }
- (void) setDuration: (CFTimeInterval)d { _duration = d; }
- (float) speed { return _speed; }
- (void) setSpeed: (float)s { _speed = s; }
- (CFTimeInterval) timeOffset { return _timeOffset; }
- (void) setTimeOffset: (CFTimeInterval)t { _timeOffset = t; }
- (float) repeatCount { return _repeatCount; }
- (void) setRepeatCount: (float)c { _repeatCount = c; }
- (CFTimeInterval) repeatDuration { return _repeatDuration; }
- (void) setRepeatDuration: (CFTimeInterval)d { _repeatDuration = d; }
- (BOOL) autoreverses { return _autoreverses; }
- (void) setAutoreverses: (BOOL)flag { _autoreverses = flag; }
- (CAMediaTimingFillMode) fillMode { return _fillMode; }
- (void) setFillMode: (CAMediaTimingFillMode)mode { ASSIGNCOPY(_fillMode, mode); }
- (CAMediaTimingFunction *) timingFunction { return _timingFunction; }
- (void) setTimingFunction: (CAMediaTimingFunction *)f { ASSIGN(_timingFunction, f); }
- (id<CAAnimationDelegate>) delegate { return _delegate; }
- (void) setDelegate: (id<CAAnimationDelegate>)d { ASSIGN(_delegate, (id)d); }
- (BOOL) isRemovedOnCompletion { return _removedOnCompletion; }
- (void) setRemovedOnCompletion: (BOOL)flag { _removedOnCompletion = flag; }

@end

@implementation CAPropertyAnimation

+ (instancetype) animationWithKeyPath: (NSString *)path
{
  CAPropertyAnimation *animation = [self animation];

  [animation setKeyPath: path];
  return animation;
}

- (void) dealloc
{
  RELEASE(_keyPath);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  CAPropertyAnimation *copy = [super copyWithZone: zone];

  ASSIGN(copy->_keyPath, _keyPath);
  copy->_additive = _additive;
  copy->_cumulative = _cumulative;
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  [coder encodeObject: _keyPath forKey: @"keyPath"];
  [coder encodeBool: _additive forKey: @"additive"];
  [coder encodeBool: _cumulative forKey: @"cumulative"];
}

- (id) initWithCoder: (NSCoder *)coder
{
  if ((self = [super initWithCoder: coder]) != nil)
    {
      ASSIGN(_keyPath, [coder decodeObjectOfClass: [NSString class]
                                           forKey: @"keyPath"]);
      _additive = [coder decodeBoolForKey: @"additive"];
      _cumulative = [coder decodeBoolForKey: @"cumulative"];
    }
  return self;
}

- (NSString *) keyPath { return _keyPath; }
- (void) setKeyPath: (NSString *)path { ASSIGNCOPY(_keyPath, path); }
- (BOOL) isAdditive { return _additive; }
- (void) setAdditive: (BOOL)flag { _additive = flag; }
- (BOOL) isCumulative { return _cumulative; }
- (void) setCumulative: (BOOL)flag { _cumulative = flag; }

@end

@implementation CABasicAnimation

- (void) dealloc
{
  RELEASE(_fromValue);
  RELEASE(_toValue);
  RELEASE(_byValue);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  CABasicAnimation *copy = [super copyWithZone: zone];

  ASSIGN(copy->_fromValue, _fromValue);
  ASSIGN(copy->_toValue, _toValue);
  ASSIGN(copy->_byValue, _byValue);
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  [coder encodeObject: _fromValue forKey: @"fromValue"];
  [coder encodeObject: _toValue forKey: @"toValue"];
  [coder encodeObject: _byValue forKey: @"byValue"];
}

- (id) initWithCoder: (NSCoder *)coder
{
  if ((self = [super initWithCoder: coder]) != nil)
    {
      ASSIGN(_fromValue, [coder decodeObjectForKey: @"fromValue"]);
      ASSIGN(_toValue, [coder decodeObjectForKey: @"toValue"]);
      ASSIGN(_byValue, [coder decodeObjectForKey: @"byValue"]);
    }
  return self;
}

- (id) fromValue { return _fromValue; }
- (void) setFromValue: (id)value { ASSIGN(_fromValue, value); }
- (id) toValue { return _toValue; }
- (void) setToValue: (id)value { ASSIGN(_toValue, value); }
- (id) byValue { return _byValue; }
- (void) setByValue: (id)value { ASSIGN(_byValue, value); }

@end

@implementation CAAnimationGroup

- (void) dealloc
{
  RELEASE(_animations);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  CAAnimationGroup *copy = [super copyWithZone: zone];

  ASSIGN(copy->_animations, _animations);
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  [coder encodeObject: _animations forKey: @"animations"];
}

- (id) initWithCoder: (NSCoder *)coder
{
  if ((self = [super initWithCoder: coder]) != nil)
    {
      ASSIGN(_animations, [coder decodeObjectForKey: @"animations"]);
    }
  return self;
}

- (NSArray *) animations { return _animations; }
- (void) setAnimations: (NSArray *)animations { ASSIGNCOPY(_animations, animations); }

@end
