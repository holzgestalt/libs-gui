/*
   CATransform3D.m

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

#import <Foundation/Foundation.h>
#import "QuartzCore/CATransform3D.h"
#import "GSLayerTransform.h"
#include <math.h>
#include <string.h>

const CATransform3D CATransform3DIdentity = {
  1, 0, 0, 0,
  0, 1, 0, 0,
  0, 0, 1, 0,
  0, 0, 0, 1
};

BOOL
CATransform3DIsIdentity(CATransform3D t)
{
  return CATransform3DEqualToTransform(t, CATransform3DIdentity);
}

BOOL
CATransform3DEqualToTransform(CATransform3D a, CATransform3D b)
{
  return memcmp(&a, &b, sizeof(a)) == 0;
}

CATransform3D
CATransform3DMakeTranslation(CGFloat tx, CGFloat ty, CGFloat tz)
{
  CATransform3D t = CATransform3DIdentity;

  t.m41 = tx;
  t.m42 = ty;
  t.m43 = tz;
  return t;
}

CATransform3D
CATransform3DMakeScale(CGFloat sx, CGFloat sy, CGFloat sz)
{
  CATransform3D t = CATransform3DIdentity;

  t.m11 = sx;
  t.m22 = sy;
  t.m33 = sz;
  return t;
}

CATransform3D
CATransform3DMakeRotation(CGFloat angle, CGFloat x, CGFloat y, CGFloat z)
{
  CATransform3D t = CATransform3DIdentity;
  CGFloat length = sqrt(x * x + y * y + z * z);
  CGFloat c, s, k;

  if (length < 1e-12)
    {
      return t;
    }
  x /= length;
  y /= length;
  z /= length;
  c = cos(angle);
  s = sin(angle);
  k = 1 - c;
  t.m11 = c + x * x * k;
  t.m12 = y * x * k + z * s;
  t.m13 = z * x * k - y * s;
  t.m21 = x * y * k - z * s;
  t.m22 = c + y * y * k;
  t.m23 = z * y * k + x * s;
  t.m31 = x * z * k + y * s;
  t.m32 = y * z * k - x * s;
  t.m33 = c + z * z * k;
  return t;
}

CATransform3D
CATransform3DConcat(CATransform3D a, CATransform3D b)
{
  CGFloat *pa = &a.m11, *pb = &b.m11;
  CATransform3D r;
  CGFloat *pr = &r.m11;
  int i, j, k;

  for (i = 0; i < 4; i++)
    {
      for (j = 0; j < 4; j++)
        {
          CGFloat sum = 0;

          for (k = 0; k < 4; k++)
            {
              sum += pa[i * 4 + k] * pb[k * 4 + j];
            }
          pr[i * 4 + j] = sum;
        }
    }
  return r;
}

CATransform3D
CATransform3DTranslate(CATransform3D t, CGFloat tx, CGFloat ty, CGFloat tz)
{
  return CATransform3DConcat(CATransform3DMakeTranslation(tx, ty, tz), t);
}

CATransform3D
CATransform3DScale(CATransform3D t, CGFloat sx, CGFloat sy, CGFloat sz)
{
  return CATransform3DConcat(CATransform3DMakeScale(sx, sy, sz), t);
}

CATransform3D
CATransform3DRotate(CATransform3D t, CGFloat angle, CGFloat x, CGFloat y,
                    CGFloat z)
{
  return CATransform3DConcat(CATransform3DMakeRotation(angle, x, y, z), t);
}

/* By Gauss-Jordan elimination, with partial pivoting. */
CATransform3D
CATransform3DInvert(CATransform3D t)
{
  CGFloat m[4][8];
  CGFloat *p = &t.m11;
  CATransform3D r;
  CGFloat *pr = &r.m11;
  int i, j, k;

  for (i = 0; i < 4; i++)
    {
      for (j = 0; j < 4; j++)
        {
          m[i][j] = p[i * 4 + j];
          m[i][j + 4] = i == j ? 1 : 0;
        }
    }
  for (i = 0; i < 4; i++)
    {
      int pivot = i;
      CGFloat f;

      for (k = i + 1; k < 4; k++)
        {
          if (fabs(m[k][i]) > fabs(m[pivot][i]))
            {
              pivot = k;
            }
        }
      if (fabs(m[pivot][i]) < 1e-12)
        {
          return t;
        }
      if (pivot != i)
        {
          for (j = 0; j < 8; j++)
            {
              CGFloat swap = m[i][j];

              m[i][j] = m[pivot][j];
              m[pivot][j] = swap;
            }
        }
      f = m[i][i];
      for (j = 0; j < 8; j++)
        {
          m[i][j] /= f;
        }
      for (k = 0; k < 4; k++)
        {
          if (k != i && m[k][i] != 0)
            {
              f = m[k][i];
              for (j = 0; j < 8; j++)
                {
                  m[k][j] -= f * m[i][j];
                }
            }
        }
    }
  for (i = 0; i < 4; i++)
    {
      for (j = 0; j < 4; j++)
        {
          pr[i * 4 + j] = m[i][j + 4];
        }
    }
  return r;
}

CATransform3D
CATransform3DMakeAffineTransform(CGAffineTransform m)
{
  CATransform3D t = CATransform3DIdentity;

  t.m11 = m.a;
  t.m12 = m.b;
  t.m21 = m.c;
  t.m22 = m.d;
  t.m41 = m.tx;
  t.m42 = m.ty;
  return t;
}

BOOL
CATransform3DIsAffine(CATransform3D t)
{
  return t.m13 == 0 && t.m14 == 0 && t.m23 == 0 && t.m24 == 0
    && t.m31 == 0 && t.m32 == 0 && t.m33 == 1 && t.m34 == 0
    && t.m43 == 0 && t.m44 == 1;
}

CGAffineTransform
CATransform3DGetAffineTransform(CATransform3D t)
{
  CGAffineTransform m;

  m.a = t.m11;
  m.b = t.m12;
  m.c = t.m21;
  m.d = t.m22;
  m.tx = t.m41;
  m.ty = t.m42;
  return m;
}

/* The part of a transform in the plane, as scales, a rotation and a
   translation; what lies outside the plane is kept as it is. */
GSTransformParts
GSTransformDecompose(CATransform3D t)
{
  GSTransformParts parts;

  parts.scaleX = sqrt(t.m11 * t.m11 + t.m12 * t.m12);
  parts.rotation = parts.scaleX > 1e-12 ? atan2(t.m12, t.m11) : 0;
  parts.scaleY = parts.scaleX > 1e-12
    ? (t.m11 * t.m22 - t.m12 * t.m21) / parts.scaleX
    : sqrt(t.m21 * t.m21 + t.m22 * t.m22);
  parts.translateX = t.m41;
  parts.translateY = t.m42;
  parts.rest = t;
  return parts;
}

CATransform3D
GSTransformCompose(GSTransformParts parts)
{
  CATransform3D t = parts.rest;
  CGFloat c = cos(parts.rotation), s = sin(parts.rotation);

  t.m11 = parts.scaleX * c;
  t.m12 = parts.scaleX * s;
  t.m21 = -parts.scaleY * s;
  t.m22 = parts.scaleY * c;
  t.m41 = parts.translateX;
  t.m42 = parts.translateY;
  return t;
}

@implementation NSValue (CATransform3DAdditions)

+ (NSValue *) valueWithCATransform3D: (CATransform3D)t
{
  return [self valueWithBytes: &t objCType: @encode(CATransform3D)];
}

- (CATransform3D) CATransform3DValue
{
  CATransform3D t = CATransform3DIdentity;

  if (strcmp([self objCType], @encode(CATransform3D)) == 0)
    {
      [self getValue: &t];
    }
  return t;
}

@end
