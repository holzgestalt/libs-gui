/*
   CAMediaTiming.h

   Core Animation's timing protocol.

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
#include_next <QuartzCore/CAMediaTiming.h>
#else
#ifndef _GNUstep_H_CAMediaTiming
#define _GNUstep_H_CAMediaTiming

#import <AppKit/AppKitDefines.h>
#import <Foundation/NSObject.h>

@class NSString;

/* As in CoreFoundation's CFDate.h. */
typedef double CFTimeInterval;

typedef NSString *CAMediaTimingFillMode;

/** What an animation shows before it begins and after it ends. */
APPKIT_EXPORT CAMediaTimingFillMode const kCAFillModeForwards;
APPKIT_EXPORT CAMediaTimingFillMode const kCAFillModeBackwards;
APPKIT_EXPORT CAMediaTimingFillMode const kCAFillModeBoth;
APPKIT_EXPORT CAMediaTimingFillMode const kCAFillModeRemoved;

/** The timing of an animation. */
@protocol CAMediaTiming
/** When the animation begins: for an animation added to a layer, in the
 * time of CACurrentMediaTime(), where 0 is now; for one in a group, in the
 * group's time. */
@property CFTimeInterval beginTime;
/** How long one pass of the animation takes; 0 means 0.25 seconds. */
@property CFTimeInterval duration;
@property float speed;
@property CFTimeInterval timeOffset;
@property float repeatCount;
@property CFTimeInterval repeatDuration;
@property BOOL autoreverses;
@property (copy) CAMediaTimingFillMode fillMode;
@end

#endif /* _GNUstep_H_CAMediaTiming */
#endif /* __APPLE__ */
