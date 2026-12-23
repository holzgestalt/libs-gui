/*
   CALayer.m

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

#import <Foundation/Foundation.h>
#import "QuartzCore/CALayer.h"

/* Opal's CGColorRef is an Objective-C object, but not declared as one, so
 * ASSIGN() can't be used for it. */
static void
setColor(CGColorRef *ivar, CGColorRef color)
{
  id old = (id)*ivar;

  *ivar = (CGColorRef)RETAIN((id)color);
  RELEASE(old);
}

@implementation CALayer

+ (instancetype) layer
{
  return AUTORELEASE([[self alloc] init]);
}

- (id) init
{
  self = [super init];
  if (self != nil)
    {
      _anchorPoint = NSMakePoint(0.5, 0.5);
      _opacity = 1.0;
      _shadowOffset = NSMakeSize(0.0, -3.0);
      _shadowRadius = 3.0;
      _contentsScale = 1.0;
    }
  return self;
}

- (void) dealloc
{
  NSEnumerator *e = [_sublayers objectEnumerator];
  CALayer *sublayer;

  while ((sublayer = [e nextObject]) != nil)
    {
      sublayer->_superlayer = nil;
    }
  RELEASE(_sublayers);
  RELEASE((id)_backgroundColor);
  RELEASE((id)_borderColor);
  RELEASE((id)_shadowColor);
  RELEASE(_contents);
  RELEASE(_name);
  RELEASE(_filters);
  RELEASE(_backgroundFilters);
  RELEASE(_compositingFilter);
  [super dealloc];
}

- (NSString *) description
{
  return [NSString stringWithFormat: @"<%@: %p; frame = %@>",
    NSStringFromClass([self class]), self, NSStringFromRect([self frame])];
}

/* Geometry */

- (CGRect) bounds
{
  return _bounds;
}

- (void) setBounds: (CGRect)bounds
{
  BOOL resized = !NSEqualSizes(bounds.size, _bounds.size);

  _bounds = bounds;
  if (resized && _needsDisplayOnBoundsChange)
    {
      [self setNeedsDisplay];
    }
}

- (CGPoint) position
{
  return _position;
}

- (void) setPosition: (CGPoint)position
{
  _position = position;
}

- (CGPoint) anchorPoint
{
  return _anchorPoint;
}

- (void) setAnchorPoint: (CGPoint)anchorPoint
{
  _anchorPoint = anchorPoint;
}

- (CGFloat) zPosition
{
  return _zPosition;
}

- (void) setZPosition: (CGFloat)zPosition
{
  _zPosition = zPosition;
}

- (CGRect) frame
{
  CGRect frame;

  frame.size = _bounds.size;
  frame.origin.x = _position.x - _anchorPoint.x * _bounds.size.width;
  frame.origin.y = _position.y - _anchorPoint.y * _bounds.size.height;
  return frame;
}

- (void) setFrame: (CGRect)frame
{
  CGRect bounds = _bounds;

  _position.x = frame.origin.x + _anchorPoint.x * frame.size.width;
  _position.y = frame.origin.y + _anchorPoint.y * frame.size.height;
  bounds.size = frame.size;
  [self setBounds: bounds];
}

/* Appearance */

- (CGColorRef) backgroundColor
{
  return _backgroundColor;
}

- (void) setBackgroundColor: (CGColorRef)color
{
  setColor(&_backgroundColor, color);
}

- (CGColorRef) borderColor
{
  return _borderColor;
}

- (void) setBorderColor: (CGColorRef)color
{
  setColor(&_borderColor, color);
}

- (CGFloat) borderWidth
{
  return _borderWidth;
}

- (void) setBorderWidth: (CGFloat)width
{
  _borderWidth = width;
}

- (CGFloat) cornerRadius
{
  return _cornerRadius;
}

- (void) setCornerRadius: (CGFloat)radius
{
  _cornerRadius = radius;
}

- (BOOL) masksToBounds
{
  return _masksToBounds;
}

- (void) setMasksToBounds: (BOOL)flag
{
  _masksToBounds = flag;
}

- (float) opacity
{
  return _opacity;
}

- (void) setOpacity: (float)opacity
{
  _opacity = opacity;
}

- (BOOL) isHidden
{
  return _hidden;
}

- (void) setHidden: (BOOL)flag
{
  _hidden = flag;
}

- (BOOL) isOpaque
{
  return _opaque;
}

- (void) setOpaque: (BOOL)flag
{
  _opaque = flag;
}

- (CGColorRef) shadowColor
{
  return _shadowColor;
}

- (void) setShadowColor: (CGColorRef)color
{
  setColor(&_shadowColor, color);
}

- (float) shadowOpacity
{
  return _shadowOpacity;
}

- (void) setShadowOpacity: (float)opacity
{
  _shadowOpacity = opacity;
}

- (CGSize) shadowOffset
{
  return _shadowOffset;
}

- (void) setShadowOffset: (CGSize)offset
{
  _shadowOffset = offset;
}

- (CGFloat) shadowRadius
{
  return _shadowRadius;
}

- (void) setShadowRadius: (CGFloat)radius
{
  _shadowRadius = radius;
}

- (id) contents
{
  return _contents;
}

- (void) setContents: (id)contents
{
  ASSIGN(_contents, contents);
}

- (CGFloat) contentsScale
{
  return _contentsScale;
}

- (void) setContentsScale: (CGFloat)scale
{
  _contentsScale = scale;
}

- (NSArray *) filters
{
  return _filters;
}

- (void) setFilters: (NSArray *)filters
{
  ASSIGNCOPY(_filters, filters);
}

- (NSArray *) backgroundFilters
{
  return _backgroundFilters;
}

- (void) setBackgroundFilters: (NSArray *)filters
{
  ASSIGNCOPY(_backgroundFilters, filters);
}

- (id) compositingFilter
{
  return _compositingFilter;
}

- (void) setCompositingFilter: (id)filter
{
  ASSIGN(_compositingFilter, filter);
}

- (NSString *) name
{
  return _name;
}

- (void) setName: (NSString *)name
{
  ASSIGNCOPY(_name, name);
}

- (id<CALayerDelegate>) delegate
{
  return _delegate;
}

- (void) setDelegate: (id<CALayerDelegate>)delegate
{
  _delegate = delegate;
}

/* The layer tree */

- (CALayer *) superlayer
{
  return _superlayer;
}

- (NSArray *) sublayers
{
  return AUTORELEASE([_sublayers copy]);
}

- (void) setSublayers: (NSArray *)sublayers
{
  NSEnumerator *e;
  CALayer *layer;

  while ([_sublayers count] > 0)
    {
      [[_sublayers lastObject] removeFromSuperlayer];
    }
  e = [sublayers objectEnumerator];
  while ((layer = [e nextObject]) != nil)
    {
      [self addSublayer: layer];
    }
}

- (void) insertSublayer: (CALayer *)layer atIndex: (unsigned)idx
{
  if (layer == nil || layer == self)
    {
      return;
    }
  RETAIN(layer);
  [layer removeFromSuperlayer];
  if (_sublayers == nil)
    {
      _sublayers = [[NSMutableArray alloc] init];
    }
  if (idx > [_sublayers count])
    {
      idx = [_sublayers count];
    }
  [_sublayers insertObject: layer atIndex: idx];
  layer->_superlayer = self;
  RELEASE(layer);
}

- (void) addSublayer: (CALayer *)layer
{
  [self insertSublayer: layer atIndex: [_sublayers count]];
}

- (void) removeFromSuperlayer
{
  CALayer *superlayer = _superlayer;

  if (superlayer != nil)
    {
      _superlayer = nil;
      [superlayer->_sublayers removeObjectIdenticalTo: self];
    }
}

/* Display */

- (void) setNeedsDisplay
{
  _needsDisplay = YES;
}

- (BOOL) needsDisplay
{
  return _needsDisplay;
}

- (void) displayIfNeeded
{
  _needsDisplay = NO;
}

- (void) drawInContext: (CGContextRef)ctx
{
  if ([_delegate respondsToSelector: @selector(drawLayer:inContext:)])
    {
      [_delegate drawLayer: self inContext: ctx];
    }
}

- (BOOL) needsDisplayOnBoundsChange
{
  return _needsDisplayOnBoundsChange;
}

- (void) setNeedsDisplayOnBoundsChange: (BOOL)flag
{
  _needsDisplayOnBoundsChange = flag;
}

@end
