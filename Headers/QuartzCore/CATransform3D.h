/*
   CATransform3D.h

   Core Animation's transforms.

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
#include_next <QuartzCore/CATransform3D.h>
#else

#ifndef _GNUstep_H_CATransform3D
#define _GNUstep_H_CATransform3D

#import <AppKit/AppKitDefines.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSGeometry.h>

/** A transform of three dimensions.  A point is a row: it is multiplied
 * from the left, so m41, m42 and m43 translate.  Layers are drawn with the
 * part of a transform in their plane: m11, m12, m21, m22, m41 and m42.
 */
typedef struct CATransform3D
{
  CGFloat m11, m12, m13, m14;
  CGFloat m21, m22, m23, m24;
  CGFloat m31, m32, m33, m34;
  CGFloat m41, m42, m43, m44;
} CATransform3D;

APPKIT_EXPORT const CATransform3D CATransform3DIdentity;

APPKIT_EXPORT BOOL CATransform3DIsIdentity(CATransform3D t);
APPKIT_EXPORT BOOL CATransform3DEqualToTransform(CATransform3D a,
                                                 CATransform3D b);
APPKIT_EXPORT CATransform3D CATransform3DMakeTranslation(CGFloat tx,
                                                         CGFloat ty,
                                                         CGFloat tz);
APPKIT_EXPORT CATransform3D CATransform3DMakeScale(CGFloat sx, CGFloat sy,
                                                   CGFloat sz);
/** A rotation by angle radians around the axis x, y, z. */
APPKIT_EXPORT CATransform3D CATransform3DMakeRotation(CGFloat angle,
                                                      CGFloat x, CGFloat y,
                                                      CGFloat z);
/** These transform first as the made transform does, then as t does. */
APPKIT_EXPORT CATransform3D CATransform3DTranslate(CATransform3D t,
                                                   CGFloat tx, CGFloat ty,
                                                   CGFloat tz);
APPKIT_EXPORT CATransform3D CATransform3DScale(CATransform3D t, CGFloat sx,
                                               CGFloat sy, CGFloat sz);
APPKIT_EXPORT CATransform3D CATransform3DRotate(CATransform3D t,
                                                CGFloat angle, CGFloat x,
                                                CGFloat y, CGFloat z);
/** Transforms as a does, then as b does. */
APPKIT_EXPORT CATransform3D CATransform3DConcat(CATransform3D a,
                                                CATransform3D b);
/** The inverse of t, or t if it has none. */
APPKIT_EXPORT CATransform3D CATransform3DInvert(CATransform3D t);
APPKIT_EXPORT CATransform3D CATransform3DMakeAffineTransform(
  CGAffineTransform m);
APPKIT_EXPORT BOOL CATransform3DIsAffine(CATransform3D t);
APPKIT_EXPORT CGAffineTransform CATransform3DGetAffineTransform(
  CATransform3D t);

@interface NSValue (CATransform3DAdditions)
+ (NSValue *) valueWithCATransform3D: (CATransform3D)t;
- (CATransform3D) CATransform3DValue;
@end

#endif /* _GNUstep_H_CATransform3D */
#endif /* __APPLE__ */
