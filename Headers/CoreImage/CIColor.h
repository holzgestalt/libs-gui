/*
   CIColor.h

   A stand-in for Core Image's CIColor.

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
#include_next <CoreImage/CIColor.h>
#else

#ifndef _GNUstep_H_CICOLOR
#define _GNUstep_H_CICOLOR

#import <Foundation/Foundation.h>
#import <AppKit/AppKitDefines.h>

@class NSColor;

/** A color as Core Image's filters take it: red, green, blue and alpha. */
APPKIT_EXPORT_CLASS
@interface CIColor : NSObject <NSCopying>
{
  @private
  CGFloat _components[4];
}

+ (instancetype) colorWithRed: (CGFloat)r green: (CGFloat)g blue: (CGFloat)b
                        alpha: (CGFloat)a;
+ (instancetype) colorWithRed: (CGFloat)r green: (CGFloat)g blue: (CGFloat)b;
- (instancetype) initWithRed: (CGFloat)r green: (CGFloat)g blue: (CGFloat)b
                       alpha: (CGFloat)a;
- (instancetype) initWithRed: (CGFloat)r green: (CGFloat)g blue: (CGFloat)b;
/** Takes the components of color in the calibrated RGB color space, or
 * returns nil where it can't be converted.
 */
- (instancetype) initWithColor: (NSColor *)color;

@property (readonly) CGFloat red;
@property (readonly) CGFloat green;
@property (readonly) CGFloat blue;
@property (readonly) CGFloat alpha;
/** Four, the red, green, blue and alpha. */
@property (readonly) size_t numberOfComponents;
@property (readonly) const CGFloat *components;

@end

#endif /* _GNUstep_H_CICOLOR */
#endif /* __APPLE__ */
