/*
   CAAnimation.h

   Core Animation's animations.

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

#if defined(__APPLE__)
#include_next <QuartzCore/CAAnimation.h>
#else
#ifndef _GNUstep_H_CAAnimation
#define _GNUstep_H_CAAnimation

#import <AppKit/AppKitDefines.h>
#import <Foundation/NSObject.h>
#import <QuartzCore/CALayer.h>
#import <QuartzCore/CAMediaTiming.h>
#import <QuartzCore/CAMediaTimingFunction.h>

@class NSArray;
@class NSString;
@class CAAnimation;

/** The methods an animation's delegate can implement. */
@protocol CAAnimationDelegate <NSObject>
@optional
- (void) animationDidStart: (CAAnimation *)anim;
/** flag is NO when the animation was removed before it ended. */
- (void) animationDidStop: (CAAnimation *)anim finished: (BOOL)flag;
@end

/**
 * <p>An animation of a layer's properties.</p>
 * <p>GNUstep's layers are drawn with their properties' values, without a
 * render server that shows them changing: an animation added to a layer
 * changes nothing on screen.  It keeps its timing, though.  A layer starts
 * it, calls its delegate's -animationDidStart: and -animationDidStop:finished:
 * on the thread's run loop when it would begin and end, and removes it then
 * if it is <code>removedOnCompletion</code>.  A CATransaction's completion
 * block waits for the animations added while the transaction was open.</p>
 */
APPKIT_EXPORT_CLASS
@interface CAAnimation : NSObject <NSCopying, NSSecureCoding, CAMediaTiming,
                                   CAAction>
{
@private
  CFTimeInterval _beginTime;
  CFTimeInterval _duration;
  float _speed;
  CFTimeInterval _timeOffset;
  float _repeatCount;
  CFTimeInterval _repeatDuration;
  BOOL _autoreverses;
  CAMediaTimingFillMode _fillMode;
  CAMediaTimingFunction *_timingFunction;
  id _delegate;
  BOOL _removedOnCompletion;
}

+ (instancetype) animation;
+ (id) defaultValueForKey: (NSString *)key;
- (BOOL) shouldArchiveValueForKey: (NSString *)key;

@property (retain) CAMediaTimingFunction *timingFunction;
/** Retained, as in Core Animation. */
@property (retain) id<CAAnimationDelegate> delegate;
@property (getter=isRemovedOnCompletion) BOOL removedOnCompletion;

@end

/** An animation of one of a layer's properties. */
APPKIT_EXPORT_CLASS
@interface CAPropertyAnimation : CAAnimation
{
@private
  NSString *_keyPath;
  BOOL _additive;
  BOOL _cumulative;
}

+ (instancetype) animationWithKeyPath: (NSString *)path;

@property (copy) NSString *keyPath;
@property (getter=isAdditive) BOOL additive;
@property (getter=isCumulative) BOOL cumulative;

@end

/** An animation of a property from one value to another. */
APPKIT_EXPORT_CLASS
@interface CABasicAnimation : CAPropertyAnimation
{
@private
  id _fromValue;
  id _toValue;
  id _byValue;
}

@property (retain) id fromValue;
@property (retain) id toValue;
@property (retain) id byValue;

@end

/** Animations that run together, in the group's time. */
APPKIT_EXPORT_CLASS
@interface CAAnimationGroup : CAAnimation
{
@private
  NSArray *_animations;
}

@property (copy) NSArray *animations;

@end

#endif /* _GNUstep_H_CAAnimation */
#endif /* __APPLE__ */
