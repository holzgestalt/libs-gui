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
#import <Foundation/NSString.h>
#import <Foundation/NSThread.h>

#import <AppKit/NSAnimationContext.h>
#import <AppKit/NSLayoutConstraint.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>

static NSString *GSAnimationContextStackKey = @"GSAnimationContextStack";
static void *GSAnimationsKey = &GSAnimationsKey;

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
  [super dealloc];
}

+ (void) beginGrouping
{
  NSAnimationContext *context = [self new];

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
  id handler;

  if ([stack count] < 2)
    {
      NSLog(@"+[NSAnimationContext endGrouping] without +beginGrouping");
      return;
    }
  context = [stack lastObject];
  /* Nothing is animated, so the group is done once it ends.  Like
   * Cocoa's, the handler is called later, never from within this call. */
  handler = (id)[context completionHandler];
  if (handler != nil)
    {
      [self performSelector: @selector(_callCompletionHandler:)
                 withObject: handler
                 afterDelay: 0.0];
    }
  [stack removeLastObject];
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

- (void *) timingFunction
{
  return NULL;
}

- (void) setTimingFunction: (void *)timingFunction
{
}

@end

/* What -animator returns: a proxy that passes every message on to its
 * target, which takes the new values at once. */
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
