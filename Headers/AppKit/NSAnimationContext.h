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


#ifndef _GNUstep_H_NSAnimationContext_
#define _GNUstep_H_NSAnimationContext_
#import <AppKit/AppKitDefines.h>

#import <Foundation/NSObject.h>
#import <Foundation/NSDate.h>
#import <QuartzCore/CAMediaTimingFunction.h>

@class NSAnimationContext;
@class NSDictionary;
@class NSString;

DEFINE_BLOCK_TYPE_NO_ARGS(GSAnimationContextCompletionHandler, void);
DEFINE_BLOCK_TYPE(GSAnimationContextChanges, void, NSAnimationContext*);

/**
 * Adopted by objects whose properties can be changed through an animator
 * proxy, NSView and NSWindow among them.
 */
@protocol NSAnimatablePropertyContainer
/**
 * Returns a proxy for the receiver.  Messages sent to it go to the
 * receiver.  It has the receiver's type, so its properties can be set
 * with dot syntax. Active layout constraints can animate their constant
 * within a group. Other property changes take their new value at once.
 */
- (instancetype) animator;

/** Returns the animations set for the receiver's keys. */
- (NSDictionary *) animations;

/** Sets the animations to use for the receiver's keys. */
- (void) setAnimations: (NSDictionary *)animations;

/**
 * Returns the animation for key: the one in -animations, otherwise
 * +defaultAnimationForKey:.
 */
- (id) animationForKey: (NSString *)key;

/** Returns the default animation for key.  GNUstep returns nil. */
+ (id) defaultAnimationForKey: (NSString *)key;
@end

APPKIT_EXPORT_CLASS
@interface NSAnimationContext : NSObject
{
  NSTimeInterval _duration;
  GSAnimationContextCompletionHandler _completionHandler;
  BOOL _allowsImplicitAnimation;
  CAMediaTimingFunction *_timingFunction;
  NSUInteger _pendingAnimations;
  BOOL _groupEnded;
}

/** Starts a new group, which becomes the current context. */
+ (void) beginGrouping;

/**
 * Ends the current group. Its completion handler is called from the run
 * loop once all its animations have finished.
 */
+ (void) endGrouping;

/**
 * Returns the context of the current group.  Outside any group, this is
 * the thread's own context.
 */
+ (NSAnimationContext *) currentContext;

/**
 * Calls changes in a new group, with that group's context, then ends the
 * group.  completionHandler is called from the run loop afterwards.
 */
+ (void) runAnimationGroup: (GSAnimationContextChanges)changes
         completionHandler: (GSAnimationContextCompletionHandler)completionHandler;

/** Like -runAnimationGroup:completionHandler: without a handler. */
+ (void) runAnimationGroup: (GSAnimationContextChanges)changes;

// Properties...
- (void) setDuration: (NSTimeInterval)duration;
- (NSTimeInterval) duration;

#if GS_HAS_DECLARED_PROPERTIES
@property (retain) CAMediaTimingFunction *timingFunction;
#else
- (CAMediaTimingFunction *) timingFunction;
- (void) setTimingFunction: (CAMediaTimingFunction *)function;
#endif

- (GSAnimationContextCompletionHandler) completionHandler;
- (void) setCompletionHandler: (GSAnimationContextCompletionHandler)completionHandler;

- (BOOL) allowsImplicitAnimation;
- (void) setAllowsImplicitAnimation: (BOOL)flag;

@end

#endif
