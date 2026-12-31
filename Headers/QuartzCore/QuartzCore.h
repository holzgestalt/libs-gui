/*
   QuartzCore.h

   The parts of Apple's QuartzCore framework that don't need layers.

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

/* Code written for macOS often includes <QuartzCore/QuartzCore.h> without
 * needing much of it. GNUstep's views draw without layers. CALayer keeps
 * its values, and CAMediaTimingFunction describes an animation's timing curve.
 * As on macOS, this header also brings in Core Image.
 */

#if defined(__APPLE__)
#include_next <QuartzCore/QuartzCore.h>
#else

#ifndef _GNUstep_H_QUARTZCORE
#define _GNUstep_H_QUARTZCORE

#import <Foundation/Foundation.h>
#import <QuartzCore/CALayer.h>
#import <QuartzCore/CAAnimation.h>
#import <QuartzCore/CAMediaTiming.h>
#import <QuartzCore/CAMediaTimingFunction.h>
#import <QuartzCore/CAShapeLayer.h>
#import <QuartzCore/CATransaction.h>
#import <QuartzCore/CATransform3D.h>
#import <CoreImage/CoreImage.h>
#include <time.h>

/** Returns the seconds of a clock that runs steadily and is never set, to
 * measure how much time has passed.
 */
static inline NSTimeInterval CACurrentMediaTime(void)
{
#if defined(_WIN32)
  /* Windows' clock() counts the time since the process started. */
  return (NSTimeInterval)clock() / CLOCKS_PER_SEC;
#else
  struct timespec now;

  clock_gettime(CLOCK_MONOTONIC, &now);
  return now.tv_sec + now.tv_nsec / 1e9;
#endif
}

#endif /* _GNUstep_H_QUARTZCORE */
#endif /* __APPLE__ */
