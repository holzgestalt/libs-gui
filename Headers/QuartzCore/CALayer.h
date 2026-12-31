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
#import <QuartzCore/CATransform3D.h>

typedef struct CGColor *CGColorRef;
typedef struct CGContext *CGContextRef;

@class CALayer;
@class CAAnimation;
@class NSMutableArray;

/** An action a layer runs when one of its properties changes.  The
 * stand-in CALayer runs none.
 */
@protocol CAAction
- (void) runActionForKey: (NSString *)event
                  object: (id)anObject
               arguments: (NSDictionary *)dict;
@end

/** The methods a layer's delegate can implement.  The stand-in CALayer
 * calls -displayLayer: and -drawLayer:inContext: when a layer that needs
 * display is drawn.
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
 * <p>GNUstep's views draw themselves without a window server that
 * composites layers.  A layer-backed view draws its layer tree when it
 * draws: the background and border of its own layer under and over its
 * content, and the sublayers of its layer over it.  A sublayer draws its
 * background, its contents (an NSImage or NSImageRep), what its delegate
 * or -drawInContext: draws, its sublayers and its border, with its opacity.
 * Shadows, filters and transforms are kept, not drawn.  Animations keep
 * their timing and call their delegates, but don't change what is drawn;
 * see CAAnimation.</p>
 * <p>As in Core Animation, a layer keeps what it drew in a backing store and
 * draws again only after -setNeedsDisplay.  The view keeps what its
 * -drawRect: drew, so a change to a layer only composites the area the
 * layer covers again, without the view's -drawRect:.</p>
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
  id _backingStore;
  NSMutableArray *_animations;
  CALayer *_modelLayer;
  CATransform3D _transform;
  CATransform3D _sublayerTransform;
}

/** Returns a new autoreleased layer. */
+ (instancetype) layer;

/** Makes a copy of layer's values, for a presentation layer.  A subclass
 * with values of its own copies them too. */
- (id) initWithLayer: (id)layer;

/** Whether a change of the value for key needs the layer to be drawn
 * again: an animation of it draws the layer in each frame. */
+ (BOOL) needsDisplayForKey: (NSString *)key;

/* Geometry.  The frame is worked out from the bounds, position and
 * anchor point, as in Core Animation.
 */
@property CGRect bounds;
@property CGPoint position;
@property CGPoint anchorPoint;
@property CGFloat zPosition;
/** Without a transform, the bounds where they lie in the superlayer; with
 * one, what the transformed bounds cover there. */
@property CGRect frame;
/** How the layer is transformed around its anchor point in its superlayer. */
@property CATransform3D transform;
/** The transform as an affine one. */
- (CGAffineTransform) affineTransform;
- (void) setAffineTransform: (CGAffineTransform)m;
/** How the sublayers are transformed, around the layer's anchor point. */
@property CATransform3D sublayerTransform;

/* Appearance.  The shadow is not drawn. */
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

/* Display.  A layer that needs display draws its content into its
 * backing store the next time it is drawn.
 */
- (void) setNeedsDisplay;
- (BOOL) needsDisplay;
/** Has the delegate's -displayLayer: set the contents now, if it has one,
 * and the layer draw its content again the next time it is drawn. */
- (void) display;
- (void) displayIfNeeded;
/** Draws the layer's content into ctx: the delegate's
 * -drawLayer:inContext:.  The layer calls it to fill its backing store.
 */
- (void) drawInContext: (CGContextRef)ctx;
@property BOOL needsDisplayOnBoundsChange;

/* Animations.  The layer adds a copy of the animation; one added for a key
 * replaces the one it had for that key.  They don't change what the layer
 * draws. */
- (void) addAnimation: (CAAnimation *)anim forKey: (NSString *)key;
- (CAAnimation *) animationForKey: (NSString *)key;
- (void) removeAnimationForKey: (NSString *)key;
- (void) removeAllAnimations;
- (NSArray *) animationKeys;

/** The layer as it is shown: the layer itself, since its properties
 * aren't animated. */
- (instancetype) presentationLayer;
- (instancetype) modelLayer;

@end

#endif /* _GNUstep_H_CALAYER */
#endif /* __APPLE__ */
