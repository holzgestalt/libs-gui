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

@class CALayer;
@class CAAnimation;
@class NSMutableArray;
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
}
- (id) initWithAnimation: (CAAnimation *)animation
                  forKey: (NSString *)key
                   layer: (CALayer *)layer;
/* Schedules the animation's start and end. */
- (void) run;
/* Stops it without finishing it: the layer removed it.  With notify, its
   delegate hears of that when the run loop next runs. */
- (void) cancelNotifying: (BOOL)notify;
@end

@interface CALayer (GSLayerAnimation)
/* Removes an animation that ended from the layer, without notifying. */
- (void) _gsForgetAnimation: (GSLayerAnimation *)entry;
@end

#endif
