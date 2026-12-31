/*
   GSLayerAnimation.h

   An animation a layer runs.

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

#ifndef _GNUstep_H_GSLayerAnimation
#define _GNUstep_H_GSLayerAnimation

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class CALayer;
@class CAAnimation;
@class NSMutableArray;
@class NSTimer;
@class NSString;

/* An animation added to a layer.  It calls the animation's delegate when
   the animation would begin and end, on the run loop of the thread that
   added it, and tells the transactions that were open then when it ends. */
@interface GSLayerAnimation : NSObject
{
@public
  CALayer *_layer;             /* Not retained: the layer has the entry. */
  NSString *_key;
  CAAnimation *_animation;
  NSMutableArray *_transactions;
  BOOL _started;
  BOOL _stopped;
  /* When the animation was added, in CACurrentMediaTime(). */
  double _addedAt;
  /* Draws the layer again while the animation changes it. */
  NSTimer *_timer;
  /* What the layer covered when the animation last drew it. */
  id _drawnView;
  NSRect _drawnArea;
}
- (id) initWithAnimation: (CAAnimation *)animation
                  forKey: (NSString *)key
                   layer: (CALayer *)layer;
/* Schedules the animation's start and end. */
- (void) run;
/* Stops it without finishing it: the layer removed it.  With notify, its
   delegate hears of that when the run loop next runs. */
- (void) cancelNotifying: (BOOL)notify;

/* Whether the animation gives the layer a value at a time, in
   CACurrentMediaTime(). */
- (BOOL) appliesAt: (double)now;
/* Sets the values the animation gives at a time on presentation, a copy of
   model.  Returns whether it set any. */
- (BOOL) applyTo: (CALayer *)presentation model: (CALayer *)model
              at: (double)now;
/* Whether the animation changes what the layer draws itself, so that its
   content can't come from what it drew before. */
- (BOOL) changesContentOf: (CALayer *)layer;
@end

@interface CALayer (GSLayerAnimation)
/* Removes an animation that ended from the layer, without notifying. */
- (void) _gsForgetAnimation: (GSLayerAnimation *)entry;
/* Whether an animation changes what the layer draws itself. */
- (BOOL) _gsAnimatesContent;
@end

/* Has what a layer covers drawn again, where it is now and where an
   animation last drew it. */
void GSLayerAnimationDraw(CALayer *layer, GSLayerAnimation *entry);

@class CAMediaTimingFunction;
@interface CAMediaTimingFunction (GSLayerAnimation)
/* The function's value at x, from 0 to 1. */
- (double) _gsValueAt: (double)x;
@end

#endif
