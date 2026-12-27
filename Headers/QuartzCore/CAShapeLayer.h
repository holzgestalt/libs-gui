/*
   CAShapeLayer.h

   Core Animation's layer that draws a path.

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
#include_next <QuartzCore/CAShapeLayer.h>
#else
#ifndef _GNUstep_H_CAShapeLayer
#define _GNUstep_H_CAShapeLayer

#import <AppKit/AppKitDefines.h>
#import <QuartzCore/CALayer.h>

@class NSArray;
@class NSString;

typedef const struct CGPath *CGPathRef;

typedef NSString *CAShapeLayerFillRule;
typedef NSString *CAShapeLayerLineCap;
typedef NSString *CAShapeLayerLineJoin;

APPKIT_EXPORT CAShapeLayerFillRule const kCAFillRuleNonZero;
APPKIT_EXPORT CAShapeLayerFillRule const kCAFillRuleEvenOdd;
APPKIT_EXPORT CAShapeLayerLineCap const kCALineCapButt;
APPKIT_EXPORT CAShapeLayerLineCap const kCALineCapRound;
APPKIT_EXPORT CAShapeLayerLineCap const kCALineCapSquare;
APPKIT_EXPORT CAShapeLayerLineJoin const kCALineJoinMiter;
APPKIT_EXPORT CAShapeLayerLineJoin const kCALineJoinRound;
APPKIT_EXPORT CAShapeLayerLineJoin const kCALineJoinBevel;

/**
 * <p>A layer that fills and strokes an Opal path, over its background and
 * under its sublayers, in its own coordinates.</p>
 * <p>The layer retains the path and its colors.  Only a whole stroke is
 * drawn: a stroke whose strokeEnd is not after its strokeStart is not
 * drawn, and any other is drawn whole.</p>
 */
APPKIT_EXPORT_CLASS
@interface CAShapeLayer : CALayer
{
@private
  CGPathRef _path;
  CGColorRef _fillColor;
  CAShapeLayerFillRule _fillRule;
  CGColorRef _strokeColor;
  CGFloat _strokeStart;
  CGFloat _strokeEnd;
  CGFloat _lineWidth;
  CGFloat _miterLimit;
  CAShapeLayerLineCap _lineCap;
  CAShapeLayerLineJoin _lineJoin;
  CGFloat _lineDashPhase;
  NSArray *_lineDashPattern;
}

@property CGPathRef path;
/** Opaque black by default. */
@property CGColorRef fillColor;
@property (copy) CAShapeLayerFillRule fillRule;
@property CGColorRef strokeColor;
@property CGFloat strokeStart;
@property CGFloat strokeEnd;
@property CGFloat lineWidth;
@property CGFloat miterLimit;
@property (copy) CAShapeLayerLineCap lineCap;
@property (copy) CAShapeLayerLineJoin lineJoin;
@property CGFloat lineDashPhase;
@property (copy) NSArray *lineDashPattern;

@end

#endif /* _GNUstep_H_CAShapeLayer */
#endif /* __APPLE__ */
