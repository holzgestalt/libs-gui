/*
   CIVector.h

   A stand-in for Core Image's CIVector.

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
#include_next <CoreImage/CIVector.h>
#else

#ifndef _GNUstep_H_CIVECTOR
#define _GNUstep_H_CIVECTOR

#import <Foundation/Foundation.h>
#import <AppKit/AppKitDefines.h>

/** A list of numbers, as Core Image's filters take points, rectangles and
 * offsets.  A point is (x, y); a rectangle is (x, y, width, height).
 */
APPKIT_EXPORT_CLASS
@interface CIVector : NSObject <NSCopying>
{
  @private
  size_t _count;
  CGFloat *_values;
}

+ (instancetype) vectorWithValues: (const CGFloat *)values count: (size_t)count;
+ (instancetype) vectorWithX: (CGFloat)x;
+ (instancetype) vectorWithX: (CGFloat)x Y: (CGFloat)y;
+ (instancetype) vectorWithX: (CGFloat)x Y: (CGFloat)y Z: (CGFloat)z;
+ (instancetype) vectorWithX: (CGFloat)x Y: (CGFloat)y Z: (CGFloat)z
                           W: (CGFloat)w;
+ (instancetype) vectorWithCGPoint: (CGPoint)point;
+ (instancetype) vectorWithCGRect: (CGRect)rect;
- (instancetype) initWithValues: (const CGFloat *)values count: (size_t)count;
- (instancetype) initWithX: (CGFloat)x;
- (instancetype) initWithX: (CGFloat)x Y: (CGFloat)y;
- (instancetype) initWithX: (CGFloat)x Y: (CGFloat)y Z: (CGFloat)z;
- (instancetype) initWithX: (CGFloat)x Y: (CGFloat)y Z: (CGFloat)z
                         W: (CGFloat)w;
- (instancetype) initWithCGPoint: (CGPoint)point;
- (instancetype) initWithCGRect: (CGRect)rect;

/** Returns the value at index, or 0 past the end. */
- (CGFloat) valueAtIndex: (size_t)index;
@property (readonly) size_t count;
@property (readonly) CGFloat X;
@property (readonly) CGFloat Y;
@property (readonly) CGFloat Z;
@property (readonly) CGFloat W;
@property (readonly) CGPoint CGPointValue;
@property (readonly) CGRect CGRectValue;

@end

#endif /* _GNUstep_H_CIVECTOR */
#endif /* __APPLE__ */
