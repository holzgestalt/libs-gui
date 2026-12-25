/* Implementation of class NSStackView
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory John Casamento <greg.casamento@gmail.com>
   Date: 08-08-2020

   This file is part of the GNUstep Library.
   
   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
   
   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.
   
   You should have received a copy of the GNU Lesser General Public
   License along with this library; if not, write to the Free
   Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
   Boston, MA 02110 USA.
*/

#import "AppKit/NSStackView.h"
#import "AppKit/NSTextStorage.h"
#import "AppKit/NSTextContainer.h"
#import "AppKit/NSLayoutManager.h"
#import "AppKit/NSButton.h"
#import "AppKit/NSLayoutConstraint.h"

#import "GSFastEnumeration.h"

@interface NSString (__StackViewPrivate__)
- (NSRect) _rectOfString;
@end

@interface NSView (__NSViewPrivateMethods__)
- (void) _insertSubview: (NSView *)sv atIndex: (NSUInteger)idx; // implemented in NSView.m
@end

@interface NSView (__StackViewPrivate__)
- (void) _insertView: (NSView *)v atIndex: (NSUInteger)i;
- (void) _removeAllSubviews;
- (void) _addSubviews: (NSArray *)views;
@end

@interface NSStackViewContainer : NSView
{
  NSMutableArray *_nonDroppedViews;
  NSMutableDictionary *_customAfterSpaceMap;
}

- (NSArray *) nonDroppedViews;
- (NSDictionary *) customAfterSpaceMap;
@end

@implementation NSString (__StackViewPrivate__)
- (NSRect) _rectOfString;
{
  NSTextStorage *textStorage = [[NSTextStorage alloc] initWithString: self];
  NSLayoutManager *layoutManager = [[NSLayoutManager alloc] init];
  NSTextContainer *textContainer = [[NSTextContainer alloc] init];
  
  [layoutManager addTextContainer:textContainer];
  [textContainer release];
  
  [textStorage addLayoutManager:layoutManager];
  [layoutManager release];
  
  //Figure out the bounding rectangle
  NSRect stringRect =
    [layoutManager boundingRectForGlyphRange:NSMakeRange(0, [layoutManager numberOfGlyphs])
                             inTextContainer:textContainer];
  return stringRect;
}
@end

@implementation NSStackViewContainer
- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super initWithCoder: coder];
  if (self != nil)
    {
      if ([coder allowsKeyedCoding])
        {
          if ([coder containsValueForKey: @"NSStackViewContainerNonDroppedViews"])
            {
              ASSIGN(_nonDroppedViews,
                     [coder decodeObjectForKey: @"NSStackViewContainerNonDroppedViews"]);
            }

          if ([coder containsValueForKey: @"NSStackViewContainerViewToCustomAfterSpaceMap"])
            {
              ASSIGN(_customAfterSpaceMap,
                     [coder decodeObjectForKey: @"NSStackViewContainerViewToCustomAfterSpaceMap"]);
            }
        }
      else
        {
          ASSIGN(_nonDroppedViews, [coder decodeObject]);
          ASSIGN(_customAfterSpaceMap, [coder decodeObject]);
        }

      [self _addSubviews: _nonDroppedViews];
    }
  return self;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];

  if ([coder allowsKeyedCoding])
    {
      [coder encodeObject: _nonDroppedViews
                   forKey: @"NSStackViewContainerNonDroppedViews"];
      [coder encodeObject: _customAfterSpaceMap
                   forKey: @"NSStackViewContainerViewToCustomAfterSpaceMap"];
    }
  else
    {
      [coder encodeObject: _nonDroppedViews];
      [coder encodeObject: _customAfterSpaceMap];
    }
}

- (NSArray *) nonDroppedViews
{
  return _nonDroppedViews;
}

- (NSDictionary *) customAfterSpaceMap
{
  return _customAfterSpaceMap;
}
@end

@implementation NSView (__StackViewPrivate__)
- (void) _insertView: (NSView *)v atIndex: (NSUInteger)i
{
  [self _insertSubview: v atIndex: i];
}

- (void) _removeAllSubviews
{
  NSArray *subviews = [self subviews];
  FOR_IN(NSView*, v, subviews)
    {
      [v removeFromSuperview];
    }
  END_FOR_IN(subviews);
}

- (void) _addSubviews: (NSArray *)views
{
  FOR_IN(NSView*, v, views)
    {
      [self addSubview: v];
    }
  END_FOR_IN(views);
}

@end

@implementation NSStackView

- (void) _layoutViewsWithOrientation: (NSUserInterfaceLayoutOrientation)o
{
  NSArray *sv = [self subviews];
  NSUInteger n = [sv count];
  CGFloat sp = [self spacing];
  CGFloat x = 0.0;
  CGFloat y = 0.0;
  /* The views are placed inside the stack view's frame: as in AppKit, a stack
     view never changes its own frame, which belongs to its superview or to
     Auto Layout. Growing it here made it larger, and moved it down, on every
     refresh. */
  CGFloat newHeight = NSHeight([self frame]); // start at top of view...
  NSUInteger i = 0;

  // Advance vertically or horizontally depending on orientation...
  if (sp == 0.0 && n > 0)
    {
      NSView *v = [sv objectAtIndex: 0];

      sp = o == NSUserInterfaceLayoutOrientationVertical
        ? [v frame].size.height : [v frame].size.width;
    }

  FOR_IN(NSView*,v,sv)
    {
      NSRect f; 
      NSString *str = nil;
      NSRect sr = NSZeroRect;

      if ([v respondsToSelector: @selector(title)])
        {
          str = [(NSButton *)v title];
        }
                           
      f = [v frame];
      if (f.origin.x < 0.0)
        {
          f.origin.x = 0.0;
        }

      if (str != nil)
        {
          sr = [str _rectOfString];
        }

      // Calculate control position...
      if (o == NSUserInterfaceLayoutOrientationVertical)
        {
          y = newHeight - ((CGFloat)i * sp) - f.size.height;              
          f.origin.y = y;
        }
      else
        {
          x = (CGFloat)i * sp;
          f.origin.x = x;
        }

      // expand width if control is too short for title...
      if (f.size.width < sr.size.width)
        {
          f.size.width = sr.size.width + 5.0;  //+5 to accomodate border...
        }
      
      [v setFrame: f];
      i++;
    }
  END_FOR_IN(sv);
  [self setNeedsDisplay: YES];
}

- (void) _refreshView
{
  NSRect currentFrame = [self frame];
  
  if (_beginningContainer != nil)
    {
      NSSize s = currentFrame.size;
      NSUInteger i = 0;
      CGFloat y = 0.0;
      CGFloat x = 0.0;
      CGFloat w = 0.0; 
      CGFloat h = 0.0;
      
      if (_orientation == NSUserInterfaceLayoutOrientationHorizontal)
        {
          w = s.width / 3.0;  // three sections, always.
          h = s.height; // since we are horiz. the height is the height of the view
        }
      else
        {
          h = s.height / 3.0; // 3 sections
          w = s.width;
        }
      
      for (i = 0; i < 3; i++)
        {
          NSRect f;
          NSStackViewContainer *c = nil;
          
          if (_orientation == NSUserInterfaceLayoutOrientationHorizontal)
            {
              x = w * (CGFloat)i;
            }
          else
            {
              y = h * (CGFloat)i;
            }
          
          f = NSMakeRect(x,y,w,h);          
          if (i == 0)
            {
              c = _beginningContainer;
            }
          if (i == 1)
            {
              c = _middleContainer;
            }
          if (i == 2)
            {
              c = _endContainer;
            }
          
          [super addSubview: c];
          [c setFrame: f];
        }
    }
  else if ([self translatesAutoresizingMaskIntoConstraints] == NO)
    {
      [self _updateStackConstraints];
    }
  else
    {
      [self _layoutViewsWithOrientation: _orientation];
    }
  [self setNeedsDisplay: YES];
}

/* Adds a constraint the stack view makes for its arranged subviews. */
static void
addStackConstraint(NSMutableArray *constraints, id item1, NSLayoutAttribute a1,
                   NSLayoutRelation relation, id item2, NSLayoutAttribute a2,
                   CGFloat constant, NSLayoutPriority priority)
{
  NSLayoutConstraint *c;

  c = [NSLayoutConstraint constraintWithItem: item1 attribute: a1
                                   relatedBy: relation
                                      toItem: item2 attribute: a2
                                  multiplier: 1.0 constant: constant];
  [c setPriority: priority];
  [constraints addObject: c];
}

/* A stack view's hugging priority, for its constraints.  Without one the
   stack view hugs just below a view's default, as Interface Builder sets
   it, so that its views keep their size; a required one cannot give way to
   its views' required sizes, so it is the strongest that can. */
static NSLayoutPriority
stackHuggingPriority(NSLayoutPriority priority)
{
  if (priority <= 0)
    {
      return NSLayoutPriorityDefaultLow - 0.00001;
    }
  if (priority >= NSLayoutPriorityRequired)
    {
      return NSLayoutPriorityRequired - 1;
    }
  return priority;
}

/* A stack view in an Auto Layout hierarchy arranges its views with
   constraints, as in AppKit: one after the other along its orientation,
   with its spacing and edge insets, and aligned across it.  It hugs its
   views: along its orientation it ends with its last view, and across it
   its edges are those of each view, at its hugging priority.  A larger
   stack view so stretches the views that hug less than it does, as the
   rows of a form, and keeps the others at their size.  With a fill
   distribution the views fill the stack view, and the one that hugs least
   takes the room left. */
- (void) _updateStackConstraints
{
  BOOL horizontal = (_orientation == NSUserInterfaceLayoutOrientationHorizontal);
  NSLayoutAttribute lead = horizontal ? NSLayoutAttributeLeading : NSLayoutAttributeTop;
  NSLayoutAttribute trail = horizontal ? NSLayoutAttributeTrailing : NSLayoutAttributeBottom;
  NSLayoutAttribute length = horizontal ? NSLayoutAttributeWidth : NSLayoutAttributeHeight;
  NSLayoutAttribute crossLead = horizontal ? NSLayoutAttributeTop : NSLayoutAttributeLeading;
  NSLayoutAttribute crossTrail = horizontal ? NSLayoutAttributeBottom : NSLayoutAttributeTrailing;
  NSLayoutAttribute crossLength = horizontal ? NSLayoutAttributeHeight : NSLayoutAttributeWidth;
  CGFloat insetLead = horizontal ? _edgeInsets.left : _edgeInsets.top;
  CGFloat insetTrail = horizontal ? _edgeInsets.right : _edgeInsets.bottom;
  CGFloat insetCrossLead = horizontal ? _edgeInsets.top : _edgeInsets.left;
  CGFloat insetCrossTrail = horizontal ? _edgeInsets.bottom : _edgeInsets.right;
  NSLayoutPriority hugging = horizontal ? _horizontalHuggingPriority : _verticalHuggingPriority;
  NSLayoutPriority crossHugging = horizontal ? _verticalHuggingPriority : _horizontalHuggingPriority;
  NSLayoutAttribute align = _alignment;
  BOOL fills = (_distribution == NSStackViewDistributionFill
                || _distribution == NSStackViewDistributionFillEqually
                || _distribution == NSStackViewDistributionFillProportionally);
  NSMutableArray *views = [NSMutableArray array];
  NSView *previous = nil;
  NSView *first = nil;

  if (_stackConstraints == nil)
    {
      _stackConstraints = [[NSMutableArray alloc] init];
    }
  else
    {
      [self removeConstraints: _stackConstraints];
      [_stackConstraints removeAllObjects];
    }
  hugging = stackHuggingPriority(hugging);
  crossHugging = stackHuggingPriority(crossHugging);
  /* A stack view decoded from a xib may have no alignment: AppKit then
     centers the views across it. */
  if (horizontal && align != NSLayoutAttributeTop
      && align != NSLayoutAttributeBottom)
    {
      align = NSLayoutAttributeCenterY;
    }
  else if (!horizontal && align != NSLayoutAttributeLeading
           && align != NSLayoutAttributeTrailing
           && align != NSLayoutAttributeLeft
           && align != NSLayoutAttributeRight)
    {
      align = NSLayoutAttributeCenterX;
    }

  FOR_IN(NSView*, v, _arrangedSubviews)
    {
      if ([v superview] == self && !(_detachesHiddenViews && [v isHidden]))
        {
          [views addObject: v];
        }
    }
  END_FOR_IN(_arrangedSubviews);

  FOR_IN(NSView*, v, views)
    {
      [v setTranslatesAutoresizingMaskIntoConstraints: NO];
      if (previous == nil)
        {
          addStackConstraint(_stackConstraints, v, lead, NSLayoutRelationEqual,
                             self, lead, insetLead, NSLayoutPriorityRequired);
          first = v;
        }
      else
        {
          NSNumber *custom = [_customSpacingMap objectForKey: previous];
          CGFloat spacing = _spacing;

          if (custom != nil && [custom doubleValue] < FLT_MAX)
            {
              spacing = [custom doubleValue];
            }
          addStackConstraint(_stackConstraints, v, lead, NSLayoutRelationEqual,
                             previous, trail, spacing, NSLayoutPriorityRequired);
          if (_distribution == NSStackViewDistributionFillEqually)
            {
              addStackConstraint(_stackConstraints, v, length,
                                 NSLayoutRelationEqual, first, length, 0,
                                 NSLayoutPriorityRequired);
            }
        }

      /* Across the stack view: inside its insets, and aligned. */
      addStackConstraint(_stackConstraints, v, crossLead,
                         NSLayoutRelationGreaterThanOrEqual, self, crossLead,
                         insetCrossLead, NSLayoutPriorityRequired);
      addStackConstraint(_stackConstraints, self, crossTrail,
                         NSLayoutRelationGreaterThanOrEqual, v, crossTrail,
                         insetCrossTrail, NSLayoutPriorityRequired);
      if (align == crossLead
          || (!horizontal && align == NSLayoutAttributeLeft))
        {
          addStackConstraint(_stackConstraints, v, align, NSLayoutRelationEqual,
                             self, align, insetCrossLead, NSLayoutPriorityRequired);
        }
      else if (align == crossTrail
               || (!horizontal && align == NSLayoutAttributeRight))
        {
          addStackConstraint(_stackConstraints, self, align, NSLayoutRelationEqual,
                             v, align, insetCrossTrail, NSLayoutPriorityRequired);
        }
      else
        {
          addStackConstraint(_stackConstraints, v, align, NSLayoutRelationEqual,
                             self, align, (insetCrossLead - insetCrossTrail) / 2,
                             NSLayoutPriorityRequired);
        }
      /* The stack view hugs the view across. */
      addStackConstraint(_stackConstraints, v, crossLead, NSLayoutRelationEqual,
                         self, crossLead, insetCrossLead, crossHugging);
      addStackConstraint(_stackConstraints, self, crossTrail, NSLayoutRelationEqual,
                         v, crossTrail, insetCrossTrail, crossHugging);
      previous = v;
    }
  END_FOR_IN(views);

  if (previous != nil)
    {
      /* Along the stack view: a fill distribution ends at its end, the
         others only within it, as close as its hugging allows. */
      addStackConstraint(_stackConstraints, self, trail,
                         fills ? NSLayoutRelationEqual : NSLayoutRelationGreaterThanOrEqual,
                         previous, trail, insetTrail, NSLayoutPriorityRequired);
      if (!fills)
        {
          addStackConstraint(_stackConstraints, self, trail, NSLayoutRelationEqual,
                             previous, trail, insetTrail, hugging);
        }
    }
  /* Without views, the stack view is as thin across as it can be. */
  if (previous == nil)
    {
      addStackConstraint(_stackConstraints, self, crossLength, NSLayoutRelationEqual,
                         nil, NSLayoutAttributeNotAnAttribute, 0, crossHugging);
    }

  [self addConstraints: _stackConstraints];
  [self setNeedsLayout: YES];
}

- (void) setTranslatesAutoresizingMaskIntoConstraints: (BOOL)flag
{
  [super setTranslatesAutoresizingMaskIntoConstraints: flag];
  if (_arrangedSubviews != nil && _beginningContainer == nil)
    {
      if (flag && _stackConstraints != nil)
        {
          [self removeConstraints: _stackConstraints];
          [_stackConstraints removeAllObjects];
        }
      [self _refreshView];
    }
}

// Overridden methods

- (NSArray *) subviews
{
  if (_beginningContainer != nil)
    {
      NSMutableArray *result = [NSMutableArray array];
      
      [result addObjectsFromArray: [_beginningContainer nonDroppedViews]];
      [result addObjectsFromArray: [_middleContainer nonDroppedViews]];
      [result addObjectsFromArray: [_endContainer nonDroppedViews]];

      return result;
    }

  return [super subviews];
}

// Properties
- (void) setDelegate: (id<NSStackViewDelegate>)delegate
{
  _delegate = delegate;
}

- (id<NSStackViewDelegate>) delegate
{
  return _delegate;
}

- (void) setOrientation: (NSUserInterfaceLayoutOrientation)o
{
  _orientation = o;
  [self _refreshView];
}

- (NSUserInterfaceLayoutOrientation) orientation
{
  return _orientation;
}

- (void) setAlignment: (NSLayoutAttribute)alignment
{
  _alignment = alignment;
  [self _refreshView];
}

- (NSLayoutAttribute) alignment
{
  return _alignment;
}

- (void) setEdgeInsets: (NSEdgeInsets)insets
{
  _edgeInsets = insets;
  [self _refreshView];
}

- (NSEdgeInsets) edgeInsets
{
  return _edgeInsets;
}

- (void) setDistribution: (NSStackViewDistribution)d
{
  _distribution = d;
  [self _refreshView];
}

- (NSStackViewDistribution) distribution
{
  return _distribution;
}

- (void) setSpacing: (CGFloat)f
{
  _spacing = f;
  [self _refreshView];
}

- (CGFloat) spacing
{
  return _spacing;
}

- (void) setDetachesHiddenViews: (BOOL)f
{
  if (_detachesHiddenViews == f)
    {
      return;
    }
  _detachesHiddenViews = f;
  [self _refreshView];
}

/* As in AppKit, a stack view that detaches hidden views arranges its views
   again when one of them is hidden or shown: a hidden view leaves the
   arrangement, and its neighbours close up. -[NSView setHidden:] calls this. */
- (void) _arrangedSubviewDidChangeHidden: (NSView *)view
{
  if (_detachesHiddenViews && [_arrangedSubviews containsObject: view])
    {
      [self _refreshView];
    }
}

- (BOOL) detachesHiddenViews
{
  return _detachesHiddenViews;
}

- (void) setArrangedSubviews: (NSArray *)arrangedSubviews
{
  [self _removeAllSubviews];

  RELEASE(_arrangedSubviews);
  _arrangedSubviews = [[NSMutableArray alloc] initWithArray: arrangedSubviews];
  _distribution = NSStackViewDistributionFill;

  _beginningContainer = nil;
  _middleContainer = nil;
  _endContainer = nil;

  [self _addSubviews: arrangedSubviews];
  [self _refreshView];
}

- (NSArray *) arrangedSubviews
{
  return AUTORELEASE([_arrangedSubviews copy]);
}

- (void) setDetachedViews: (NSArray *)detachedViews
{
  ASSIGN(_detachedViews, detachedViews);
}

- (NSArray *) detachedViews
{
  return _detachedViews;
}

// Instance methods
// Manage views...
- (instancetype) initWithFrame: (NSRect)frameRect
{
  self = [super initWithFrame: frameRect];
  if (self != nil)
    {
      _distribution = NSStackViewDistributionGravityAreas;
      _spacing = 8.0;
      _detachesHiddenViews = YES;
      _alignment = NSLayoutAttributeCenterY;

      _arrangedSubviews = [[NSMutableArray alloc] init];
      _detachedViews = [[NSMutableArray alloc] init];
      _views = [[NSMutableArray alloc] init];
      _customSpacingMap = RETAIN([NSMapTable weakToWeakObjectsMapTable]);
      _visiblePriorityMap = RETAIN([NSMapTable weakToWeakObjectsMapTable]);

      // Gravity...  not used by default.
      _beginningContainer = nil;
      _middleContainer = nil;
      _endContainer = nil;

      [self _refreshView];
    }
  return self;
}

- (instancetype) initWithViews: (NSArray *)views
{
  self = [self initWithFrame: NSZeroRect];
  if (self != nil)
    {
      FOR_IN(NSView*, v, views)
        {
          [self addArrangedSubview: v];
        }
      END_FOR_IN(views);
    }
  return self;
}

- (void) dealloc
{
  /* Cleared, not released: -[super dealloc] removes the subviews and reaches
     -willRemoveSubview:, which reads _arrangedSubviews. */
  DESTROY(_arrangedSubviews);
  RELEASE(_detachedViews);
  DESTROY(_views);
  RELEASE(_customSpacingMap);
  RELEASE(_visiblePriorityMap);
  RELEASE(_stackConstraints);

  RELEASE(_beginningContainer);
  RELEASE(_middleContainer);
  RELEASE(_endContainer);
  
  _delegate = nil;
  [super dealloc];
}

+ (instancetype) stackViewWithViews: (NSArray *)views
{
  return AUTORELEASE([[self alloc] initWithViews: views]);
}

- (void) setCustomSpacing: (CGFloat)spacing afterView: (NSView *)v
{
  if (_hasEqualSpacing == NO)
    {
      NSNumber *n = [NSNumber numberWithFloat: spacing];
      [_customSpacingMap setObject: n
                            forKey: v];
      [self _refreshView];
    }
}

- (CGFloat) customSpacingAfterView: (NSView *)v
{
  return [[_customSpacingMap objectForKey: v] floatValue];
}

- (void) _untrackDirectView: (NSView *)view
{
  for (NSMutableArray *views in _views)
    {
      [views removeObjectIdenticalTo: view];
    }
}

- (void) addArrangedSubview: (NSView *)v
{
  if (v == nil)
    {
      return;
    }

  [self _untrackDirectView: v];
  [_arrangedSubviews removeObject: v];
  [_arrangedSubviews addObject: v];
  if ([v superview] != self)
    {
      [self addSubview: v];
    }
  [self _refreshView];
}

- (void) insertArrangedSubview: (NSView *)v atIndex: (NSInteger)idx
{
  if (v == nil)
    {
      return;
    }

  [self _untrackDirectView: v];
  [_arrangedSubviews removeObject: v];
  if (idx > (NSInteger)[_arrangedSubviews count])
    {
      idx = [_arrangedSubviews count];
    }
  [_arrangedSubviews insertObject: v atIndex: idx];
  if ([v superview] != self)
    {
      [self addSubview: v];
    }
  [self _refreshView];
}

- (void) removeArrangedSubview: (NSView *)v
{
  if (![_arrangedSubviews containsObject: v])
    {
      return;
    }

  [_arrangedSubviews removeObject: v];
  [self _refreshView];
}

- (void) willRemoveSubview: (NSView *)subview
{
  [_arrangedSubviews removeObject: subview];
  [self _untrackDirectView: subview];
  [super willRemoveSubview: subview];
}

// Custom priorities
- (void)setVisibilityPriority: (NSStackViewVisibilityPriority)priority
                      forView: (NSView *)v
{
  NSNumber *n = [NSNumber numberWithInteger: priority];
  [_visiblePriorityMap setObject: n
                          forKey: v];
  [self _refreshView];
}

- (NSStackViewVisibilityPriority) visibilityPriorityForView: (NSView *)v
{
  NSNumber *n = [_visiblePriorityMap objectForKey: v];
  NSStackViewVisibilityPriority p = (NSStackViewVisibilityPriority)[n integerValue];
  return p;
}
 
- (NSLayoutPriority)clippingResistancePriorityForOrientation:(NSLayoutConstraintOrientation)o
{
  NSLayoutPriority p = 0L;
  if (o == NSLayoutConstraintOrientationHorizontal)
    {
      p = _horizontalClippingResistancePriority;
    }
  else if (o == NSLayoutConstraintOrientationVertical)
    {
      p = _verticalClippingResistancePriority;
    }
  return p;
}

- (void) setClippingResistancePriority: (NSLayoutPriority)clippingResistancePriority
                        forOrientation: (NSLayoutConstraintOrientation)o
{
  if (o == NSLayoutConstraintOrientationHorizontal)
    {
      _horizontalClippingResistancePriority = clippingResistancePriority;
    }
  else if (o == NSLayoutConstraintOrientationVertical)
    {
      _verticalClippingResistancePriority = clippingResistancePriority;
    }
  [self _refreshView];
}

- (NSLayoutPriority) huggingPriorityForOrientation: (NSLayoutConstraintOrientation)o
{
  NSLayoutPriority p = 0L;
  if (o == NSLayoutConstraintOrientationHorizontal)
    {
      p = _horizontalHuggingPriority;
    }
  else if (o == NSLayoutConstraintOrientationVertical)
    {
      p = _verticalHuggingPriority;
    }
  return p;
}

- (void) setHuggingPriority: (NSLayoutPriority)huggingPriority
             forOrientation: (NSLayoutConstraintOrientation)o
{
  if (o == NSLayoutConstraintOrientationHorizontal)
    {
      _horizontalHuggingPriority = huggingPriority;
    }
  else if (o == NSLayoutConstraintOrientationVertical)
    {
      _verticalHuggingPriority = huggingPriority;
    }
  [self _refreshView];
}

- (void) setHasEqualSpacing: (BOOL)f
{
  _hasEqualSpacing = f;
}

- (BOOL) hasEqualSpacing
{
  return _hasEqualSpacing;
}

- (NSMutableArray *) _directViewsInGravity: (NSStackViewGravity)gravity
{
  if (gravity < NSStackViewGravityLeading || gravity > NSStackViewGravityTrailing)
    {
      [NSException raise: NSInternalInconsistencyException
                  format: @"Unknown stack view gravity %ld", (long)gravity];
    }
  if ([_views count] == 0)
    {
      [_views addObject: [NSMutableArray array]];
      [_views addObject: [NSMutableArray array]];
      [_views addObject: [NSMutableArray array]];
    }
  return [_views objectAtIndex: gravity - NSStackViewGravityLeading];
}

- (void) _insertDirectView: (NSView *)view
                   atIndex: (NSUInteger)index
                  inGravity: (NSStackViewGravity)gravity
{
  NSMutableArray *views = [self _directViewsInGravity: gravity];

  if ([view superview] != self)
    {
      [super addSubview: view];
    }
  [_arrangedSubviews removeObjectIdenticalTo: view];
  [self _untrackDirectView: view];
  [views insertObject: view atIndex: MIN(index, [views count])];
}

- (void)addView: (NSView *)view inGravity: (NSStackViewGravity)gravity
{
  if (_beginningContainer != nil)
    {
      switch (gravity)
        {
        case NSStackViewGravityTop:  // or leading...
          [_beginningContainer addSubview: view];
          break;
        case NSStackViewGravityCenter:
          [_middleContainer addSubview: view];
          break;
        case NSStackViewGravityBottom:
          [_endContainer addSubview: view]; // or trailing...
          break;
        default:
          [NSException raise: NSInternalInconsistencyException
                      format: @"Attempt to add view %@ to unknown container %ld.", view, gravity];
          break;
        }
    }
  else
    {
      [self _insertDirectView: view atIndex: NSUIntegerMax inGravity: gravity];
    }
  
  [self _refreshView];
}

- (void)insertView: (NSView *)view atIndex: (NSUInteger)index inGravity: (NSStackViewGravity)gravity
{
  if (_beginningContainer == nil)
    {
      [self _insertDirectView: view atIndex: index inGravity: gravity];
      [self _refreshView];
      return;
    }
  switch (gravity)
    {
    case NSStackViewGravityTop:  // or leading...
      [_beginningContainer _insertView: view atIndex: index];
      break;
    case NSStackViewGravityCenter:
      [_middleContainer _insertView: view atIndex: index];
      break;
    case NSStackViewGravityBottom:
      [_endContainer _insertView: view atIndex: index]; // or trailing...
      break;
    default:
      [NSException raise: NSInternalInconsistencyException
                  format: @"Attempt insert view %@ at index %ld into unknown container %ld.", view, index, gravity];
      break;
    }
  [self _refreshView];
}

- (void)removeView: (NSView *)view
{
  [view removeFromSuperview];
  [self _refreshView];
}

- (NSArray *) viewsInGravity: (NSStackViewGravity)gravity
{
  NSMutableArray *result = [NSMutableArray array];

  if (_beginningContainer != nil)
    {
      switch (gravity)
        {
        case NSStackViewGravityTop:  // or leading...
          [result addObjectsFromArray: [_beginningContainer subviews]];
          break;
        case NSStackViewGravityCenter:
          [result addObjectsFromArray: [_middleContainer subviews]];
          break;
        case NSStackViewGravityBottom:
          [result addObjectsFromArray: [_endContainer subviews]];
          break;
        default:
          [NSException raise: NSInternalInconsistencyException
                      format: @"Attempt get array of views from unknown gravity %ld.", gravity];
          break;
        }
    }
  else
    {
      return AUTORELEASE([[self _directViewsInGravity: gravity] copy]);
    }
  
  return result;
}

- (void)setViews: (NSArray *)views inGravity: (NSStackViewGravity)gravity
{
  if (_beginningContainer != nil)
    {
      switch (gravity)
        {
        case NSStackViewGravityTop:  // or leading...
          [_beginningContainer _removeAllSubviews];
          [_beginningContainer _addSubviews: views];
          break;
        case NSStackViewGravityCenter:
          [_middleContainer _removeAllSubviews];
          [_middleContainer _addSubviews: views];
          break;
        case NSStackViewGravityBottom:
          [_endContainer _removeAllSubviews];
          [_endContainer _addSubviews: views];
          break;
        default:
          [NSException raise: NSInternalInconsistencyException
                      format: @"Attempt set array of views %@ into unknown gravity %ld.", views, gravity];
          break;
        }
    }
  else
    {
      NSArray *oldViews = AUTORELEASE([[self _directViewsInGravity: gravity] copy]);

      for (NSView *view in oldViews)
        {
          [view removeFromSuperview];
        }
      for (NSView *view in views)
        {
          [self _insertDirectView: view atIndex: NSUIntegerMax inGravity: gravity];
        }
    }
  
  [self _refreshView];
}

- (void) setViews: (NSArray *)views
{
  ASSIGN(_arrangedSubviews, views);
  [self _refreshView];
}

- (NSArray *) views
{
  NSMutableArray *views = [NSMutableArray arrayWithArray: _arrangedSubviews];

  for (NSStackViewGravity gravity = NSStackViewGravityLeading;
       gravity <= NSStackViewGravityTrailing; gravity++)
    {
      [views addObjectsFromArray: [self viewsInGravity: gravity]];
    }
  for (NSView *view in _detachedViews)
    {
      if ([views indexOfObjectIdenticalTo: view] == NSNotFound)
        {
          [views addObject: view];
        }
    }
  return AUTORELEASE([views copy]);
}

// Encoding...
- (void) encodeWithCoder: (NSCoder *)coder
{
  /* The constraints that arrange the views are made again when the stack
     view is decoded; archived, they would be there twice. */
  if ([_stackConstraints count] > 0)
    {
      [self removeConstraints: _stackConstraints];
    }
  [super encodeWithCoder: coder];
  if ([_stackConstraints count] > 0)
    {
      [self addConstraints: _stackConstraints];
    }
  if ([coder allowsKeyedCoding])
    {
      [coder encodeInteger: _alignment forKey: @"NSStackViewAlignment"];
      [coder encodeObject: _beginningContainer forKey: @"NSStackViewBeginningContainer"];
      [coder encodeObject: _middleContainer forKey: @"NSStackViewMiddleContainer"];
      [coder encodeObject: _endContainer forKey: @"NSStackViewEndContainer"];
      [coder encodeBool: _detachesHiddenViews forKey: @"NSStackViewDetachesHiddenViews"];
      [coder encodeFloat: _edgeInsets.bottom forKey: @"NSStackViewEdgeInsets.bottom"];
      [coder encodeFloat: _edgeInsets.left forKey: @"NSStackViewEdgeInsets.left"];
      [coder encodeFloat: _edgeInsets.right forKey: @"NSStackViewEdgeInsets.right"];
      [coder encodeFloat: _edgeInsets.top forKey: @"NSStackViewEdgeInsets.top"];
      [coder encodeBool: _hasFlagViewHierarchy forKey: @"NSStackViewHasFlagViewHierarchy"];
      [coder encodeFloat: _horizontalClippingResistancePriority forKey: @"NSStackViewHorizontalClippingResistance"];
      [coder encodeFloat: _horizontalHuggingPriority forKey: @"NSStackViewHorizontalHuggingPriority"];
      [coder encodeInteger: _orientation forKey: @"NSStackViewOrientation"];
      [coder encodeInteger: _alignment forKey: @"NSStackViewSecondaryAlignment"];
      [coder encodeFloat: _spacing forKey: @"NSStackViewSpacing"];
      [coder encodeFloat: _verticalClippingResistancePriority forKey: @"NSStackViewVerticalClippingResistance"];
      [coder encodeFloat: _verticalHuggingPriority forKey: @"NSStackViewVerticalHuggingPriority"];
      [coder encodeInteger: _distribution forKey: @"NSStackViewdistribution"];
    }
  else
    {
      [coder encodeValueOfObjCType: @encode(NSUInteger)
                                at: &_alignment];
      [coder encodeObject: _beginningContainer];
      [coder encodeObject: _middleContainer];
      [coder encodeObject: _endContainer];
      [coder encodeValueOfObjCType: @encode(BOOL)
                                at: &_detachesHiddenViews];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_edgeInsets.bottom];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_edgeInsets.left];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_edgeInsets.right];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_edgeInsets.top];
      [coder encodeValueOfObjCType: @encode(BOOL)
                                at: &_hasFlagViewHierarchy];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_horizontalClippingResistancePriority];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_horizontalHuggingPriority];
      [coder encodeValueOfObjCType: @encode(NSInteger)
                                at: &_orientation];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_secondaryAlignment];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_spacing];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_verticalClippingResistancePriority];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_verticalHuggingPriority];
      [coder encodeValueOfObjCType: @encode(NSInteger)
                                at: &_distribution];
    }
}

- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super initWithCoder: coder];
  if (self != nil)
    {
      _arrangedSubviews = [[NSMutableArray alloc] init];
      _detachedViews = [[NSMutableArray alloc] init];
      _views = [[NSMutableArray alloc] init];
      _customSpacingMap = RETAIN([NSMapTable weakToWeakObjectsMapTable]);
      _visiblePriorityMap = RETAIN([NSMapTable weakToWeakObjectsMapTable]);

      if ([coder allowsKeyedCoding])
        {
          if ([coder containsValueForKey: @"NSStackViewAlignment"])
            {
              _alignment = [coder decodeIntForKey: @"NSStackViewAlignment"];
            }
          if ([coder containsValueForKey: @"NSStackViewBeginningContainer"])
            {
              ASSIGN(_beginningContainer, [coder decodeObjectForKey: @"NSStackViewBeginningContainer"]);
            }
          if ([coder containsValueForKey: @"NSStackViewMiddleContainer"])
            {
              ASSIGN(_middleContainer, [coder decodeObjectForKey: @"NSStackViewMiddleContainer"]);
            }
          if ([coder containsValueForKey: @"NSStackViewEndContainer"])
            {
              ASSIGN(_endContainer, [coder decodeObjectForKey: @"NSStackViewEndContainer"]);
            }
          if ([coder containsValueForKey: @"NSStackViewDetachesHiddenViews"])
            {
              _detachesHiddenViews = [coder decodeBoolForKey: @"NSStackViewDetachesHiddenViews"];
            }
          if ([coder containsValueForKey: @"NSStackViewEdgeInsets.bottom"])
            {
              _edgeInsets.bottom = [coder decodeFloatForKey: @"NSStackViewEdgeInsets.bottom"];
            }
          if ([coder containsValueForKey: @"NSStackViewEdgeInsets.left"])
            {
              _edgeInsets.left = [coder decodeFloatForKey: @"NSStackViewEdgeInsets.left"];
            }
          if ([coder containsValueForKey: @"NSStackViewEdgeInsets.right"])
            {
              _edgeInsets.right = [coder decodeFloatForKey: @"NSStackViewEdgeInsets.right"];              
            }
          if ([coder containsValueForKey: @"NSStackViewEdgeInsets.top"])
            {
              _edgeInsets.top = [coder decodeFloatForKey: @"NSStackViewEdgeInsets.top"];              
            }
          if ([coder containsValueForKey: @"NSStackViewHasFlagViewHierarchy"])
            {
              _hasFlagViewHierarchy = [coder decodeBoolForKey: @"NSStackViewHasFlagViewHierarchy"];
            }
          if ([coder containsValueForKey: @"NSStackViewHorizontalClippingResistance"])
            {
              _horizontalClippingResistancePriority = [coder decodeFloatForKey: @"NSStackViewHorizontalClippingResistance"];
            }
          if ([coder containsValueForKey: @"NSStackViewHorizontalHuggingPriority"])
            {
              _horizontalHuggingPriority = [coder decodeFloatForKey: @"NSStackViewHorizontalHuggingPriority"];
            }
          if ([coder containsValueForKey: @"NSStackViewOrientation"])
            {
              _orientation = [coder decodeIntForKey: @"NSStackViewOrientation"];
            }
          if ([coder containsValueForKey: @"NSStackViewSecondaryAlignment"])
            {
              _secondaryAlignment = [coder decodeFloatForKey: @"NSStackViewSecondaryAlignment"];
            }
          if ([coder containsValueForKey: @"NSStackViewSpacing"])
            {
              _spacing = [coder decodeFloatForKey: @"NSStackViewSpacing"];
            }
          if ([coder containsValueForKey: @"NSStackViewVerticalClippingResistance"])
            {
              _verticalClippingResistancePriority = [coder decodeFloatForKey: @"NSStackViewVerticalClippingResistance"];
            }
          if ([coder containsValueForKey: @"NSStackViewVerticalHuggingPriority"])
            {
              _verticalHuggingPriority = [coder decodeFloatForKey: @"NSStackViewVerticalHuggingPriority"];
            }
          else if ([coder containsValueForKey: @"NSStackViewVerticalHugging"])
            {
              _verticalHuggingPriority = [coder decodeFloatForKey: @"NSStackViewVerticalHugging"];
            }
          if ([coder containsValueForKey: @"NSStackViewdistribution"])
            {
              _distribution = [coder decodeIntForKey: @"NSStackViewdistribution"];
            }        
        }
      else
        {
          [coder decodeValueOfObjCType: @encode(NSUInteger)
                                    at: &_alignment];
          ASSIGN(_beginningContainer, [coder decodeObject]);
          [coder decodeValueOfObjCType: @encode(BOOL)
                                    at: &_detachesHiddenViews];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_edgeInsets.bottom];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_edgeInsets.left];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_edgeInsets.right];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_edgeInsets.top];
          [coder decodeValueOfObjCType: @encode(BOOL)
                                    at: &_hasFlagViewHierarchy];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_horizontalClippingResistancePriority];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_horizontalHuggingPriority];
          [coder decodeValueOfObjCType: @encode(NSInteger)
                                    at: &_orientation];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_secondaryAlignment];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_spacing];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_verticalClippingResistancePriority];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_verticalHuggingPriority];
          [coder decodeValueOfObjCType: @encode(NSInteger)
                                    at: &_distribution];
        }
      /* Without gravity containers, as a xib gives a stack view, its
         subviews are its arranged subviews. */
      if (_beginningContainer == nil)
        {
          [_arrangedSubviews addObjectsFromArray: [super subviews]];
        }
      [self _refreshView];
    }
  return self;
}
  
@end

