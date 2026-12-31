/*
   GSLayerTransform.h

   The parts of a layer's transform.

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

#ifndef _GNUstep_H_GSLayerTransform
#define _GNUstep_H_GSLayerTransform

#import "QuartzCore/CATransform3D.h"

/* The part of a transform in the plane of a layer, in parts that animate
   well: a rotation goes round rather than through a smaller scale. */
typedef struct
{
  CGFloat scaleX, scaleY, rotation, translateX, translateY;
  CATransform3D rest;
} GSTransformParts;

GSTransformParts GSTransformDecompose(CATransform3D t);
CATransform3D GSTransformCompose(GSTransformParts parts);

#endif
