/*
   NSAnimationContext.h
 
   Created by Gregory John Casamento on Wed Jun 10 2015.
   Copyright (c) 2015 Free Software Foundation, Inc.
 
   Author: Gregory Casamento <greg.casamento@gmail.com>
 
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

#import <objc/runtime.h>

#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSInvocation.h>
#import <Foundation/NSMethodSignature.h>
#import <Foundation/NSProxy.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSString.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSTimer.h>

#import <AppKit/NSApplication.h>
#import <AppKit/NSAnimationContext.h>
#import <AppKit/NSLayoutConstraint.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <QuartzCore/QuartzCore.h>
#include <math.h>

static NSString *GSAnimationContextStackKey = @"GSAnimationContextStack";
static void *GSAnimationsKey = &GSAnimationsKey;
static char GSConstantAnimationKey;

@interface NSAnimationContext (GSConstraintAnimation)
- (void) _animationDidStart;
- (void) _animationDidFinish;
- (void) _scheduleCompletionIfReady;
@end

@interface NSLayoutConstraint (GSLayoutItemLookup)
+ (NSView *) _viewForLayoutItem: (id)item;
@end

@interface NSLayoutConstraint (GSConstantAnimation)
- (void) _cancelConstantAnimation;
@end

/* The thread's stack of contexts.  The first is the thread's own context,
 * used outside any group. */
static NSMutableArray *
contextStack(void)
{
  NSMutableDictionary *dict = [[NSThread currentThread] threadDictionary];
  NSMutableArray *stack = [dict objectForKey: GSAnimationContextStackKey];

  if (stack == nil)
    {
      NSAnimationContext *base = [NSAnimationContext new];

      stack = [NSMutableArray arrayWithObject: base];
      RELEASE(base);
      [dict setObject: stack forKey: GSAnimationContextStackKey];
    }
  return stack;
}

@implementation NSAnimationContext : NSObject

- (id) init
{
  if ((self = [super init]) != nil)
    {
      _duration = 0.25;
    }
  return self;
}

- (void) dealloc
{
  RELEASE((id)_completionHandler);
  RELEASE(_timingFunction);
  [super dealloc];
}

+ (void) beginGrouping
{
  NSAnimationContext *parent = [self currentContext];
  NSAnimationContext *context = [self new];

  [context setDuration: [parent duration]];
  [context setTimingFunction: [parent timingFunction]];
  [context setAllowsImplicitAnimation: [parent allowsImplicitAnimation]];
  [contextStack() addObject: context];
  RELEASE(context);
}

+ (void) _callCompletionHandler: (id)handler
{
  GSAnimationContextCompletionHandler h
    = (GSAnimationContextCompletionHandler)handler;

  CALL_BLOCK_NO_ARGS(h);
}

+ (void) endGrouping
{
  NSMutableArray *stack = contextStack();
  NSAnimationContext *context;

  if ([stack count] < 2)
    {
      NSLog(@"+[NSAnimationContext endGrouping] without +beginGrouping");
      return;
    }
  context = RETAIN([stack lastObject]);
  [stack removeLastObject];
  context->_groupEnded = YES;
  [context _scheduleCompletionIfReady];
  RELEASE(context);
}

+ (NSAnimationContext *) currentContext
{
  return [contextStack() lastObject];
}

+ (void) runAnimationGroup: (GSAnimationContextChanges)changes
         completionHandler: (GSAnimationContextCompletionHandler)completionHandler
{
  NSAnimationContext *context;

  [self beginGrouping];
  context = [self currentContext];
  if (completionHandler != NULL)
    {
      [context setCompletionHandler: completionHandler];
    }
  if (changes != NULL)
    {
      NS_DURING
        {
          CALL_BLOCK(changes, context);
        }
      NS_HANDLER
        {
          [self endGrouping];
          [localException raise];
        }
      NS_ENDHANDLER
    }
  [self endGrouping];
}

+ (void) runAnimationGroup: (GSAnimationContextChanges)changes
{
  [self runAnimationGroup: changes completionHandler: NULL];
}

// Properties...
- (void) setDuration: (NSTimeInterval)duration
{
  _duration = duration;
}

- (NSTimeInterval) duration
{
  return _duration;
}

- (GSAnimationContextCompletionHandler) completionHandler
{
  return _completionHandler;
}

- (void) setCompletionHandler: (GSAnimationContextCompletionHandler)completionHandler
{
  id old = (id)_completionHandler;

  _completionHandler = (GSAnimationContextCompletionHandler)
    [(id)completionHandler copy];
  RELEASE(old);
}

- (BOOL) allowsImplicitAnimation
{
  return _allowsImplicitAnimation;
}

- (void) setAllowsImplicitAnimation: (BOOL)flag
{
  _allowsImplicitAnimation = flag;
}

- (CAMediaTimingFunction *) timingFunction
{
  return _timingFunction;
}

- (void) setTimingFunction: (CAMediaTimingFunction *)function
{
  ASSIGN(_timingFunction, function);
}

- (void) _scheduleCompletionIfReady
{
  if (_groupEnded && _pendingAnimations == 0 && _completionHandler != NULL)
    {
      id handler = [(id)_completionHandler copy];

      [self setCompletionHandler: NULL];
      if ([NSThread isMainThread])
        {
          [[self class] performSelector: @selector(_callCompletionHandler:)
                             withObject: handler
                             afterDelay: 0.0
                                inModes: @[NSDefaultRunLoopMode, NSModalPanelRunLoopMode,
                                           NSEventTrackingRunLoopMode]];
        }
      else
        {
          [[self class] performSelectorOnMainThread: @selector(_callCompletionHandler:)
                                        withObject: handler
                                     waitUntilDone: NO];
        }
      RELEASE(handler);
    }
}

- (void) _animationDidStart
{
  _pendingAnimations++;
}

- (void) _animationDidFinish
{
  _pendingAnimations--;
  [self _scheduleCompletionIfReady];
}

@end

/* A cubic timing curve is parameterized by (0,0), two control points and
 * (1,1). Invert its time coordinate to find the eased progress. */
static CGFloat curveCoordinate(CGFloat t, CGFloat c1, CGFloat c2)
{
  CGFloat u = 1 - t;
  return 3 * u * u * t * c1 + 3 * u * t * t * c2 + t * t * t;
}

@interface GSConstraintAnimation : NSObject
{
  NSLayoutConstraint *_constraint;
  NSWindow *_window;
  NSArray *_groups;
  NSTimer *_timer;
  NSTimeInterval _startTime, _duration;
  CGFloat _from, _to;
  float _control1[2], _control2[2];
  BOOL _applying, _finished;
}
- (id) initWithConstraint: (NSLayoutConstraint *)constraint
                    value: (CGFloat)value
                   groups: (NSArray *)groups;
- (void) start;
- (void) finish;
- (void) cancel;
@end

@implementation GSConstraintAnimation

- (id) initWithConstraint: (NSLayoutConstraint *)constraint
                    value: (CGFloat)value
                   groups: (NSArray *)groups
{
  self = [super init];
  if (self != nil)
    {
      NSAnimationContext *context = [groups lastObject];
      CAMediaTimingFunction *function = [context timingFunction];
      NSView *view = [NSLayoutConstraint _viewForLayoutItem: [constraint firstItem]];

      _constraint = RETAIN(constraint);
      _window = RETAIN([view window]);
      _groups = [groups copy];
      _duration = [context duration];
      _from = [constraint constant];
      _to = value;
      if (function == nil)
        function = [CAMediaTimingFunction functionWithName: kCAMediaTimingFunctionDefault];
      [function getControlPointAtIndex: 1 values: _control1];
      [function getControlPointAtIndex: 2 values: _control2];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_constraint);
  RELEASE(_window);
  RELEASE(_groups);
  [super dealloc];
}

- (void) start
{
  NSRunLoop *runLoop = [NSRunLoop currentRunLoop];

  for (NSAnimationContext *context in _groups)
    [context _animationDidStart];
  objc_setAssociatedObject(_constraint, &GSConstantAnimationKey, self,
                           OBJC_ASSOCIATION_ASSIGN);
  _startTime = CACurrentMediaTime();
  _timer = [NSTimer timerWithTimeInterval: 1.0 / 60.0
                                  target: self
                                selector: @selector(tick:)
                                userInfo: nil
                                 repeats: YES];
  [runLoop addTimer: _timer forMode: NSDefaultRunLoopMode];
  [runLoop addTimer: _timer forMode: NSModalPanelRunLoopMode];
  [runLoop addTimer: _timer forMode: NSEventTrackingRunLoopMode];
}

- (void) finish
{
  if (_finished)
    return;
  RETAIN(self);
  _finished = YES;
  if (objc_getAssociatedObject(_constraint, &GSConstantAnimationKey) == self)
    objc_setAssociatedObject(_constraint, &GSConstantAnimationKey, nil,
                             OBJC_ASSOCIATION_ASSIGN);
  [_timer invalidate];
  _timer = nil;
  for (NSAnimationContext *context in _groups)
    [context _animationDidFinish];
  RELEASE(self);
}

- (void) cancel
{
  if (!_applying)
    [self finish];
}

- (void) tick: (NSTimer *)timer
{
  if (_finished)
    return;
  if (![_constraint isActive])
    {
      [self finish];
      return;
    }

  CGFloat progress = MIN(1, (CACurrentMediaTime() - _startTime) / _duration);
  CGFloat lower = 0, upper = 1;
  CGFloat value = _to;

  if (progress < 1)
    {
      for (int i = 0; i < 24; i++)
        {
          CGFloat t = (lower + upper) / 2;

          if (curveCoordinate(t, _control1[0], _control2[0]) < progress)
            lower = t;
          else
            upper = t;
        }
      value = _from + (_to - _from) * curveCoordinate((lower + upper) / 2,
                                                    _control1[1], _control2[1]);
    }

  RETAIN(self);
  @try
    {
      _applying = YES;
      [_constraint setConstant: value];
      _applying = NO;
      [_window layoutIfNeeded];
      [NSApp setWindowsNeedUpdate: YES];
      if (progress >= 1)
        [self finish];
    }
  @catch (id exception)
    {
      _applying = NO;
      [self finish];
      @throw;
    }
  @finally
    {
      RELEASE(self);
    }
}

@end

/* What -animator returns: a proxy that schedules supported properties and
 * forwards other messages directly to its target. */
@interface GSAnimatorProxy : NSProxy
{
  id _target;
}
- (id) initWithTarget: (id)target;
@end

@implementation GSAnimatorProxy

- (id) initWithTarget: (id)target
{
  ASSIGN(_target, target);
  return self;
}

- (void) dealloc
{
  RELEASE(_target);
  [super dealloc];
}

- (id) animator
{
  return self;
}

- (NSMethodSignature *) methodSignatureForSelector: (SEL)aSelector
{
  return [_target methodSignatureForSelector: aSelector];
}

- (void) forwardInvocation: (NSInvocation *)anInvocation
{
  if ([anInvocation selector] == @selector(setConstant:)
      && [_target isKindOfClass: [NSLayoutConstraint class]]
      && [NSThread isMainThread]
      && [(NSLayoutConstraint *)_target isActive])
    {
      NSArray *stack = contextStack();
      NSTimeInterval duration = [[stack lastObject] duration];
      CGFloat value;

      [anInvocation getArgument: &value atIndex: 2];
      if ([stack count] > 1 && duration > 0 && isfinite(duration)
          && isfinite(value) && value != [(NSLayoutConstraint *)_target constant])
        {
          NSArray *groups = [stack subarrayWithRange: NSMakeRange(1, [stack count] - 1)];
          GSConstraintAnimation *previous = objc_getAssociatedObject(_target, &GSConstantAnimationKey);

          [previous finish];
          GSConstraintAnimation *animation = [[GSConstraintAnimation alloc]
            initWithConstraint: _target value: value groups: groups];

          [animation start];
          RELEASE(animation);
          return;
        }
    }
  [anInvocation invokeWithTarget: _target];
}

- (BOOL) respondsToSelector: (SEL)aSelector
{
  return [_target respondsToSelector: aSelector];
}

- (BOOL) isKindOfClass: (Class)aClass
{
  return [_target isKindOfClass: aClass];
}

- (BOOL) isMemberOfClass: (Class)aClass
{
  return [_target isMemberOfClass: aClass];
}

- (BOOL) conformsToProtocol: (Protocol *)aProtocol
{
  return [_target conformsToProtocol: aProtocol];
}

- (NSString *) description
{
  return [NSString stringWithFormat: @"<%@: %p> for %@",
    NSStringFromClass(object_getClass(self)), self, _target];
}

@end

static id
animatorFor(id object)
{
  return AUTORELEASE([[GSAnimatorProxy alloc] initWithTarget: object]);
}

static NSDictionary *
animationsOf(id object)
{
  NSDictionary *animations = objc_getAssociatedObject(object, GSAnimationsKey);

  return animations != nil ? animations : [NSDictionary dictionary];
}

static void
setAnimationsOf(id object, NSDictionary *animations)
{
  objc_setAssociatedObject(object, GSAnimationsKey, animations,
                           OBJC_ASSOCIATION_COPY);
}

static id
animationOf(id object, NSString *key)
{
  id animation = [objc_getAssociatedObject(object, GSAnimationsKey)
                   objectForKey: key];

  return animation != nil ? animation
    : [[object class] defaultAnimationForKey: key];
}

@implementation NSView (NSAnimatablePropertyContainer)

- (instancetype) animator
{
  return animatorFor(self);
}

- (NSDictionary *) animations
{
  return animationsOf(self);
}

- (void) setAnimations: (NSDictionary *)animations
{
  setAnimationsOf(self, animations);
}

- (id) animationForKey: (NSString *)key
{
  return animationOf(self, key);
}

+ (id) defaultAnimationForKey: (NSString *)key
{
  return nil;
}

@end

@implementation NSWindow (NSAnimatablePropertyContainer)

- (instancetype) animator
{
  return animatorFor(self);
}

- (NSDictionary *) animations
{
  return animationsOf(self);
}

- (void) setAnimations: (NSDictionary *)animations
{
  setAnimationsOf(self, animations);
}

- (id) animationForKey: (NSString *)key
{
  return animationOf(self, key);
}

+ (id) defaultAnimationForKey: (NSString *)key
{
  return nil;
}

@end

@implementation NSLayoutConstraint (NSAnimatablePropertyContainer)

- (instancetype) animator
{
  return animatorFor(self);
}

- (NSDictionary *) animations
{
  return animationsOf(self);
}

- (void) setAnimations: (NSDictionary *)animations
{
  setAnimationsOf(self, animations);
}

- (id) animationForKey: (NSString *)key
{
  return animationOf(self, key);
}

+ (id) defaultAnimationForKey: (NSString *)key
{
  return nil;
}

@end

@implementation NSLayoutConstraint (GSConstantAnimation)

- (void) _cancelConstantAnimation
{
  GSConstraintAnimation *animation = objc_getAssociatedObject(self, &GSConstantAnimationKey);

  [animation cancel];
}

@end

@implementation NSSplitViewItem (NSAnimatablePropertyContainer)

- (instancetype) animator
{
  return animatorFor(self);
}

- (NSDictionary *) animations
{
  return animationsOf(self);
}

- (void) setAnimations: (NSDictionary *)animations
{
  setAnimationsOf(self, animations);
}

- (id) animationForKey: (NSString *)key
{
  return animationOf(self, key);
}

+ (id) defaultAnimationForKey: (NSString *)key
{
  return nil;
}

@end
