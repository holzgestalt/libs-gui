/*
   CALayer.h

   A stand-in for Core Animation's CALayer.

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
#include_next <QuartzCore/CALayer.h>
#else

#ifndef _GNUstep_H_CALAYER
#define _GNUstep_H_CALAYER

#import <Foundation/Foundation.h>

typedef struct CGColor *CGColorRef;
typedef struct CGContext *CGContextRef;

@class CALayer;

/** An action a layer runs when one of its properties changes.  The
 * stand-in CALayer runs none.
 */
@protocol CAAction
- (void) runActionForKey: (NSString *)event
                  object: (id)anObject
               arguments: (NSDictionary *)dict;
@end

/** The methods a layer's delegate can implement.  The stand-in CALayer
 * calls only -drawLayer:inContext:, when a layer-backed view draws the
 * sublayers of its layer.
 */
@protocol CALayerDelegate <NSObject>
@optional
- (void) displayLayer: (CALayer *)layer;
- (void) drawLayer: (CALayer *)layer inContext: (CGContextRef)ctx;
- (void) layerWillDraw: (CALayer *)layer;
- (void) layoutSublayersOfLayer: (CALayer *)layer;
- (id<CAAction>) actionForLayer: (CALayer *)layer forKey: (NSString *)event;
@end

/**
 * <p>GNUstep's views draw themselves without layers, so this CALayer only
 * keeps the values it is given, for code written for macOS that sets up the
 * layer of a view (<code>view.layer.cornerRadius = 5</code>).  Nothing is
 * drawn from them.</p>
 * <p>A view makes its layer when <code>wantsLayer</code> is set; see
 * <code>-[NSView makeBackingLayer]</code>.</p>
 * <p>Opal implements CGColorRef as an Objective-C object, which the layer
 * retains while it uses the color.</p>
 */
@interface CALayer : NSObject
{
  @private
  CGRect _bounds;
  CGPoint _position;
  CGPoint _anchorPoint;
  CGFloat _zPosition;
  CGColorRef _backgroundColor;
  CGColorRef _borderColor;
  CGFloat _borderWidth;
  CGFloat _cornerRadius;
  BOOL _masksToBounds;
  float _opacity;
  BOOL _hidden;
  BOOL _opaque;
  BOOL _needsDisplay;
  BOOL _needsDisplayOnBoundsChange;
  CGColorRef _shadowColor;
  float _shadowOpacity;
  CGSize _shadowOffset;
  CGFloat _shadowRadius;
  id _contents;
  CGFloat _contentsScale;
  NSString *_name;
  id _delegate;
  CALayer *_superlayer;
  NSMutableArray *_sublayers;
  NSArray *_filters;
  NSArray *_backgroundFilters;
  id _compositingFilter;
}

/** Returns a new autoreleased layer. */
+ (instancetype) layer;

/* Geometry.  The frame is worked out from the bounds, position and
 * anchor point, as in Core Animation.
 */
@property CGRect bounds;
@property CGPoint position;
@property CGPoint anchorPoint;
@property CGFloat zPosition;
@property CGRect frame;

/* Appearance.  None of these are drawn. */
@property CGColorRef backgroundColor;
@property CGColorRef borderColor;
@property CGFloat borderWidth;
@property CGFloat cornerRadius;
@property BOOL masksToBounds;
@property float opacity;
@property (getter=isHidden) BOOL hidden;
@property (getter=isOpaque) BOOL opaque;
@property CGColorRef shadowColor;
@property float shadowOpacity;
@property CGSize shadowOffset;
@property CGFloat shadowRadius;
@property (retain) id contents;
@property CGFloat contentsScale;

/* Filters, usually CIFilter objects.  They are kept, not applied. */
@property (copy) NSArray *filters;
@property (copy) NSArray *backgroundFilters;
@property (retain) id compositingFilter;

@property (copy) NSString *name;
/** Not retained, as in Core Animation. */
@property (assign) id<CALayerDelegate> delegate;

/* The layer tree. */
@property (readonly) CALayer *superlayer;
@property (copy) NSArray *sublayers;
- (void) addSublayer: (CALayer *)layer;
- (void) insertSublayer: (CALayer *)layer atIndex: (unsigned)idx;
- (void) removeFromSuperlayer;

/* Display.  A layer only records that it needs to be displayed. */
- (void) setNeedsDisplay;
- (BOOL) needsDisplay;
- (void) displayIfNeeded;
/** Draws the layer's content into ctx: the delegate's
 * -drawLayer:inContext:.  A layer-backed view calls it for the sublayers
 * of its layer when it draws.
 */
- (void) drawInContext: (CGContextRef)ctx;
@property BOOL needsDisplayOnBoundsChange;

@end

#endif /* _GNUstep_H_CALAYER */
#endif /* __APPLE__ */
