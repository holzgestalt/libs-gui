/* Implementation of class NSLayoutConstraint
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory Casamento <greg.casamento@gmail.com>
   Date: Sat May  9 16:30:22 EDT 2020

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

#include <math.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSException.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSScanner.h>
#include <stdarg.h>

#import "AppKit/NSControl.h"
#import "AppKit/NSView.h"
#import "AppKit/NSAnimation.h"
#import "AppKit/NSLayoutConstraint.h"
#import "NSViewPrivate.h"
#import "NSWindowPrivate.h"
#import "AppKit/NSWindow.h"
#import "AppKit/NSApplication.h"
#import "NSAutoresizingMaskLayoutConstraint.h"
#import "AppKit/NSLayoutGuide.h"
#import "GSFastEnumeration.h"
#import "GSAutoLayoutVFLParser.h"
#import "GSAutoLayoutEngine.h"
#import "GSAutoLayoutAnchorPrivate.h"

NSDictionary *
_NSDictionaryOfVariableBindings(NSString *keys, id firstValue, ...)
{
  NSMutableCharacterSet *separators = AUTORELEASE(
    [[NSCharacterSet whitespaceAndNewlineCharacterSet] mutableCopy]);
  [separators addCharactersInString: @","];

  NSScanner *scanner = [NSScanner scannerWithString: keys];
  [scanner setCharactersToBeSkipped: separators];

  NSMutableDictionary *bindings = [NSMutableDictionary dictionary];
  NSString *key;
  NSString *missingKey = nil;
  id value = firstValue;
  va_list arguments;

  va_start(arguments, firstValue);
  while ([scanner scanUpToCharactersFromSet: separators intoString: &key])
    {
      if (value == nil)
        {
          missingKey = key;
          break;
        }
      [bindings setObject: value forKey: key];
      value = va_arg(arguments, id);
    }
  va_end(arguments);

  if (missingKey != nil)
    [NSException raise: NSInternalInconsistencyException
                format: @"NSDictionaryOfVariableBindings cannot bind nil to '%@'",
                        missingKey];
  return bindings;
}

@interface NSView (GSAutoLayoutInstall)
- (void) removeConstraint: (NSLayoutConstraint *)constraint;
@end

@interface NSLayoutConstraint (GSConstantAnimation)
- (void) _cancelConstantAnimation;
@end

static NSMapTable *installedContainers = nil;
// static NSNotificationCenter *nc = nil;

@implementation NSLayoutConstraint

+ (void) initialize
{
  if (self == [NSLayoutConstraint class])
    {
      [self setVersion: 1];
      installedContainers =
        [[NSMapTable alloc] initWithKeyOptions: NSMapTableObjectPointerPersonality | NSMapTableWeakMemory
                                  valueOptions: NSMapTableWeakMemory
                                      capacity: 10];
      // nc = [NSNotificationCenter defaultCenter];

      // [nc addObserver: self
      //       selector: @selector(_setupNotifications:)
      //           name: NSApplicationDidFinishLaunchingNotification
      //         object: nil];
    }
}

+ (void) _setupNotifications: (NSNotification *)n
{
  /*
  [nc addObserver: self
         selector: @selector(_handleWindowResize:)
             name: NSWindowDidResizeNotification
           object: nil];      
  */
}

+ (NSString *) _attributeToString: (NSLayoutAttribute)attr
{
  NSString *name = nil;

  switch (attr)
    {
    case NSLayoutAttributeLeft:
      name = @"Left";
      break;
    case NSLayoutAttributeRight:
      name = @"Right";
      break;
    case NSLayoutAttributeTop:
      name = @"Top";
      break;
    case NSLayoutAttributeBottom:
      name = @"Bottom";
      break;
    case NSLayoutAttributeLeading:
      name = @"Leading";
      break;
    case NSLayoutAttributeTrailing:
      name = @"Trailing";
      break;
    case NSLayoutAttributeWidth:
      name = @"Width";
      break;
    case NSLayoutAttributeHeight:
      name = @"Height";
      break;
    case NSLayoutAttributeCenterX:
      name = @"CenterX";
      break;
    case NSLayoutAttributeCenterY:
      name = @"CenterY";
      break;
    //case NSLayoutAttributeLastBaseline:
      //name = @"LastBaseline";
      //break;
    case NSLayoutAttributeBaseline:
      name = @"Baseline";
      break;
    case NSLayoutAttributeFirstBaseline:
      name = @"FirstBaseline";
      break;
    case NSLayoutAttributeNotAnAttribute:
      name = @"NotAnAttribute";
      break;
    default:
      break;
    }
  
  return name;
}

+ (NSLayoutAttribute) _stringToAttribute: (NSString *)str
{
  NSLayoutAttribute a = 0;

  if ([@"Left" isEqualToString: str])
    {
      a = NSLayoutAttributeLeft;
    }
  else if ([@"Right" isEqualToString: str])
    {
      a = NSLayoutAttributeRight;  
    }
  else if ([@"Top" isEqualToString: str])
    {
      a = NSLayoutAttributeTop;
    }  
  else if ([@"Bottom" isEqualToString: str])
    {
      a = NSLayoutAttributeBottom;
    }
  else if ([@"Leading" isEqualToString: str])
    {
      a = NSLayoutAttributeLeading;
    }  
  else if ([@"Trailing" isEqualToString: str])
    {
      a = NSLayoutAttributeTrailing;
    }
  else if ([@"Width" isEqualToString: str])
    {
      a = NSLayoutAttributeWidth;
    }  
  else if ([@"Height" isEqualToString: str])
    {
      a = NSLayoutAttributeHeight;
    }
  else if ([@"CenterX" isEqualToString: str])
    {
      a = NSLayoutAttributeCenterX;
    }  
  else if ([@"CenterY" isEqualToString: str])
    {
      a = NSLayoutAttributeCenterY;
    }
  else if ([@"Baseline" isEqualToString: str])
    {
      a = NSLayoutAttributeBaseline;
    }  
  else if ([@"FirstBaseline" isEqualToString: str])
    {
      a = NSLayoutAttributeFirstBaseline;
    }
  else if ([@"NotAnAttribute" isEqualToString: str])
    {
      a = NSLayoutAttributeNotAnAttribute;
    }

  return a;
}

+ (NSString *) _relationToString: (NSLayoutRelation)rel
{
  NSString *relation = nil;

  switch (rel)
    {
    case NSLayoutRelationLessThanOrEqual:
      relation = @"<=";
      break;
    case NSLayoutRelationEqual:
      relation = @"=";
      break;
    case NSLayoutRelationGreaterThanOrEqual:
      relation = @">=";
      break;
    default:
      break;
    }

  return relation;
}

+ (NSLayoutRelation) _stringToRelation: (NSString *)str
{
  NSLayoutRelation r = 0;

  if ([@"<=" isEqualToString: str])
    {
      r = NSLayoutRelationLessThanOrEqual;
    }
  else if ([@"=" isEqualToString: str])
    {
      r = NSLayoutRelationEqual;
    }
  else if ([@">=" isEqualToString: str])
    {
      r = NSLayoutRelationGreaterThanOrEqual;
    }
  
  return r;
}

+ (NSView *) _viewForLayoutItem: (id)item
{
  if (item == nil)
    {
      return nil;
    }
  if ([item isKindOfClass: [NSView class]])
    {
      return item;
    }
  if ([item respondsToSelector: @selector(owningView)])
    {
      return [item owningView];
    }
  return nil;
}

CGFloat
GSSystemSpacingBetweenAnchors(NSLayoutAnchor *first, NSLayoutAnchor *second)
{
  NSLayoutAttribute attribute = [first attribute];

  /* Match the Visual Format inset when the anchors share a container edge. */
  if (attribute == [second attribute]
      && attribute >= NSLayoutAttributeLeft && attribute <= NSLayoutAttributeTrailing)
    {
      NSView *firstView = [NSLayoutConstraint _viewForLayoutItem: [first item]];
      NSView *secondView = [NSLayoutConstraint _viewForLayoutItem: [second item]];

      if (firstView != nil && secondView != nil
          && (firstView == secondView || [firstView superview] == secondView
              || [secondView superview] == firstView))
        {
          return GS_DEFAULT_SUPERVIEW_SPACING;
        }
    }
  return GS_DEFAULT_VIEW_SPACING;
}

// The view that owns a constraint is the nearest ancestor shared by its two
// items (or the single item for a non-relational constraint). The constraint is
// handed to that view's per-window layout engine.
+ (NSView *) _containerViewForConstraint: (NSLayoutConstraint *)constraint
{
  NSView *firstView = [self _viewForLayoutItem: [constraint firstItem]];
  NSView *secondView = [self _viewForLayoutItem: [constraint secondItem]];

  if (secondView == nil)
    {
      return firstView;
    }
  if (firstView == nil)
    {
      return secondView;
    }
  if (firstView == secondView)
    {
      return firstView;
    }
  return [firstView ancestorSharedWithView: secondView];
}

/* Views own installed constraints, including those in detached hierarchies.
   This weak map records ownership without keeping either side alive. */
+ (void) _setOwner: (NSView *)view forConstraint: (NSLayoutConstraint *)constraint
{
  if (view != nil)
    [installedContainers setObject: view forKey: constraint];
  else
    [installedContainers removeObjectForKey: constraint];
}

+ (NSView *) _ownerForConstraint: (NSLayoutConstraint *)constraint
{
  return [installedContainers objectForKey: constraint];
}

+ (void) _activateConstraint: (NSLayoutConstraint *)constraint
{
  if ([self _ownerForConstraint: constraint] != nil)
    return;
  NSView *container = [self _containerViewForConstraint: constraint];
  if (container == nil)
    [NSException raise: NSInvalidArgumentException
                format: @"Constraint items have no common ancestor"];
  [container addConstraint: constraint];
}

+ (void) _removeConstraint: (NSLayoutConstraint *)constraint
{
  [[self _ownerForConstraint: constraint] removeConstraint: constraint];
}

+ (NSArray *) constraintsWithVisualFormat: (NSString *)fmt 
                                  options: (NSLayoutFormatOptions)opt 
                                  metrics: (NSDictionary *)metrics 
                                    views: (NSDictionary *)views
{
  GSAutoLayoutVFLParser *parser = [[GSAutoLayoutVFLParser alloc]
    initWithFormat: fmt
    options: opt
    metrics: metrics
    views: views];
  NSArray *constraints = [parser parse];

  RELEASE(parser);

  return constraints;
}

/* The view whose -safeAreaLayoutGuide item is, or nil.  Where it isn't
 * nil, *offset is how far the guide's attribute is from the view's, in
 * the direction of the attribute: right for x, down for y.
 */
static NSView *
safeAreaView(id item, NSLayoutAttribute attribute, CGFloat *offset)
{
  NSView	*view;
  NSEdgeInsets	insets;

  if (![item isKindOfClass: [NSLayoutGuide class]]
    || ![[item identifier] isEqualToString: @"NSViewSafeAreaLayoutGuide"])
    {
      return nil;
    }
  view = [item owningView];
  if (view == nil || [view safeAreaLayoutGuide] != item)
    {
      return nil;
    }
  insets = [view safeAreaInsets];
  switch (attribute)
    {
      case NSLayoutAttributeLeft:
      case NSLayoutAttributeLeading:
        *offset = insets.left;
        break;
      case NSLayoutAttributeRight:
      case NSLayoutAttributeTrailing:
        *offset = -insets.right;
        break;
      case NSLayoutAttributeTop:
        *offset = insets.top;
        break;
      case NSLayoutAttributeBottom:
        *offset = -insets.bottom;
        break;
      case NSLayoutAttributeWidth:
        *offset = -(insets.left + insets.right);
        break;
      case NSLayoutAttributeHeight:
        *offset = -(insets.top + insets.bottom);
        break;
      case NSLayoutAttributeCenterX:
        *offset = (insets.left - insets.right) / 2;
        break;
      case NSLayoutAttributeCenterY:
        *offset = (insets.top - insets.bottom) / 2;
        break;
      default:
        *offset = 0;
        break;
    }
  return view;
}

/* GNUstep lays out constraints between views only: one with a view's
 * safe area guide is made with the view instead.
 * first + offset = m * second + c, so first = m * second + c - offset;
 * first = m * (second + offset) + c = m * second + c + m * offset.
 */
static void
replaceSafeAreaGuides(id *firstItem, NSLayoutAttribute firstAttribute,
                      id *secondItem, NSLayoutAttribute secondAttribute,
                      CGFloat multiplier, CGFloat *constant)
{
  NSView	*view;
  CGFloat	offset;

  if ((view = safeAreaView(*firstItem, firstAttribute, &offset)) != nil)
    {
      *firstItem = view;
      *constant -= offset;
    }
  if ((view = safeAreaView(*secondItem, secondAttribute, &offset)) != nil)
    {
      *secondItem = view;
      *constant += multiplier * offset;
    }
}

- (instancetype) initWithItem: (id)firstItem 
                    attribute: (NSLayoutAttribute)firstAttribute 
                    relatedBy: (NSLayoutRelation)relation 
                       toItem: (id)secondItem
                    attribute: (NSLayoutAttribute)secondAttribute 
                   multiplier: (CGFloat)multiplier
                     constant: (CGFloat)constant
                     priority: (CGFloat)priority
{
  self = [super init];
  if (self != nil)
    {
      replaceSafeAreaGuides(&firstItem, firstAttribute, &secondItem,
                            secondAttribute, multiplier, &constant);
      _firstItem = firstItem;
      _secondItem = secondItem;
      _firstAttribute = firstAttribute;
      _secondAttribute = secondAttribute;
      _relation = relation;
      _multiplier = multiplier;
      _constant = constant;
      _priority = priority;
    }
  return self;
}

+ (instancetype) constraintWithItem: (id)view1
                          attribute: (NSLayoutAttribute)attr1 
                          relatedBy: (NSLayoutRelation)relation 
                             toItem: (id)view2 
                          attribute: (NSLayoutAttribute)attr2 
                         multiplier: (CGFloat)mult 
                           constant: (CGFloat)c
{
  NSLayoutConstraint *constraint =
    [[NSLayoutConstraint alloc] initWithItem: view1
                                   attribute: attr1
                                   relatedBy: relation
                                      toItem: view2
                                   attribute: attr2
                                  multiplier: mult
                                    constant: c
                                    priority: NSLayoutPriorityRequired];

  AUTORELEASE(constraint);
  return constraint;
}

+ (void) activateConstraints: (NSArray *)constraints
{
  NSEnumerator *en = [constraints objectEnumerator];
  NSLayoutConstraint *c = nil;

  while ((c = [en nextObject]) != nil)
    {
      [NSLayoutConstraint _activateConstraint: c];
    }
}

+ (void) deactivateConstraints: (NSArray *)constraints
{
  NSEnumerator *en = [constraints objectEnumerator];
  NSLayoutConstraint *c = nil;

  while ((c = [en nextObject]) != nil)
    {
      [NSLayoutConstraint _removeConstraint: c];
    }
}

// Active  
- (BOOL) isActive
{
  return [installedContainers objectForKey: self] != nil;
}

- (void) setActive: (BOOL)flag
{
  if (flag)
    {
      [NSLayoutConstraint _activateConstraint: self];
    }
  else
    {
      [NSLayoutConstraint _removeConstraint: self];
    }
}

// compare and isEqual...
- (NSComparisonResult) compare: (NSLayoutConstraint *)constraint
{
  if ([self priority] < [constraint priority])
    {
      return NSOrderedAscending;
    }
  else if ([self priority] > [constraint priority])
    {
      return NSOrderedDescending;
    }
  
  return NSOrderedSame;
}

- (BOOL) isEqual: (id)object
{
  return self == object;
}

// Items
- (id) firstItem
{
  return _firstItem;
}

- (NSLayoutAttribute) firstAttribute
{
  return _firstAttribute;
}

- (NSLayoutRelation) relation
{
  return _relation;
}

- (id) secondItem
{
  return _secondItem;
}

- (NSLayoutAttribute) secondAttribute
{
  return _secondAttribute;
}

- (CGFloat) multiplier
{
  return _multiplier;
}

- (CGFloat) constant
{
  return _constant;
}

- (void) setConstant: (CGFloat)constant
{
  [self _cancelConstantAnimation];
  if (_constant != constant)
    {
      GSInvalidateLayout();
      GSInvalidateNativeIsland([installedContainers objectForKey: self], YES);
    }
  _constant = constant;
}

- (BOOL) shouldBeArchived
{
  return _shouldBeArchived;
}

- (void) setShouldBeArchived: (BOOL)flag
{
  _shouldBeArchived = flag;
}
  
- (NSString *) identifier
{
  return _identifier;
}

- (void) setIdentifier: (NSString *)identifier
{
  ASSIGN(_identifier, identifier);
}

- (NSLayoutAnchor *) firstAnchor
{
  return _firstAnchor;
}

- (NSLayoutAnchor *) secondAnchor
{
  return _secondAnchor;
}

- (NSLayoutPriority) priority
{
  return _priority;
}

- (void) setPriority: (NSLayoutPriority)priority
{
  if (_priority != priority)
    {
      GSInvalidateLayout();
      GSInvalidateNativeIsland([installedContainers objectForKey: self], YES);
    }
  _priority = priority;
}

// Coding...
- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super init]; 
  if (self != nil)
    {
      if ([coder allowsKeyedCoding])
        {
          if ([coder containsValueForKey: @"NSConstant"])
            {
              _constant = [coder decodeFloatForKey: @"NSConstant"];
            }

          if ([coder containsValueForKey: @"NSFirstAttribute"])
            {
              _firstAttribute = [coder decodeIntegerForKey: @"NSFirstAttribute"];
            }

          if ([coder containsValueForKey: @"NSFirstItem"])
            {
              _firstItem = [coder decodeObjectForKey: @"NSFirstItem"];
            }

          if ([coder containsValueForKey: @"NSSecondAttribute"])
            {
              _secondAttribute = [coder decodeIntegerForKey: @"NSSecondAttribute"];
            }

          if ([coder containsValueForKey: @"NSSecondItem"])
            {
              _secondItem = [coder decodeObjectForKey: @"NSSecondItem"];
            }

          if ([coder containsValueForKey: @"NSMultiplier"])
            {
              _multiplier = [coder decodeFloatForKey: @"NSMultiplier"];
            }
          else
            {
              _multiplier = 1.0; // identity multiplier if not present
            }

          if ([coder containsValueForKey: @"NSRelation"])
            {
              _relation = [coder decodeIntegerForKey: @"NSRelation"];
            }
          else
            {
              _relation = NSLayoutRelationEqual;
            }

          if ([coder containsValueForKey: @"NSPriority"])
            {
              _priority = [coder decodeFloatForKey: @"NSPriority"];
            }
          else
            {
              _priority = NSLayoutPriorityRequired; // if it is not present, this defaults to 1000... per testing with Cocoa.
            }
          replaceSafeAreaGuides(&_firstItem, _firstAttribute, &_secondItem,
                                _secondAttribute, _multiplier, &_constant);
        }
      else
        {
          [coder decodeValueOfObjCType: @encode(float)
                                    at: &_constant];
          [coder decodeValueOfObjCType: @encode(NSUInteger)
                                    at: &_firstAttribute];
          _firstItem = RETAIN([coder decodeObject]);
          [coder decodeValueOfObjCType: @encode(NSUInteger)
                                    at: &_secondAttribute];
          _secondItem = RETAIN([coder decodeObject]);
         [coder decodeValueOfObjCType: @encode(float)
                                    at: &_multiplier];
         [coder decodeValueOfObjCType: @encode(NSUInteger)
                                    at: &_relation];
         [coder decodeValueOfObjCType: @encode(float)
                                    at: &_priority];
        }
    }
  
  return self;
}


- (void) encodeWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      [coder encodeFloat: _constant
                  forKey: @"NSConstant"];
      [coder encodeInteger: _firstAttribute
                    forKey: @"NSFirstAttribute"];
      [coder encodeObject: _firstItem
                   forKey: @"NSFirstItem"];
      [coder encodeInteger: _secondAttribute
                    forKey: @"NSSecondAttribute"];
      [coder encodeObject: _secondItem
                   forKey: @"NSSecondItem"];
      [coder encodeFloat: _multiplier
                    forKey: @"NSMultiplier"];
      [coder encodeInteger: _relation
                    forKey: @"NSRelation"];
      [coder encodeFloat: _priority
                    forKey: @"NSPriority"];
    }
  else
    {
      [coder encodeValueOfObjCType: @encode(float)
                                at: &_constant];
      [coder encodeValueOfObjCType: @encode(NSUInteger)
                                at: &_firstAttribute];
      [coder encodeObject: _firstItem];
      [coder encodeValueOfObjCType: @encode(NSUInteger)
                                at: &_secondAttribute];
      [coder encodeObject: _secondItem];       
      [coder encodeValueOfObjCType: @encode(float)
                                at: &_multiplier];
      [coder encodeValueOfObjCType: @encode(NSUInteger)
                                at: &_relation];
      [coder encodeValueOfObjCType: @encode(float)
                                at: &_priority];
    }
}

- (id) copyWithZone: (NSZone *)z
{
  NSLayoutConstraint *constraint = [[NSLayoutConstraint allocWithZone: z]
                                     initWithItem: _firstItem
                                        attribute: _firstAttribute
                                        relatedBy: _relation
                                           toItem: _secondItem
                                        attribute: _secondAttribute
                                       multiplier: _multiplier
                                         constant: _constant
                                         priority: _priority];
  return constraint;
}

- (void) dealloc
{
  RELEASE(_identifier);
  [super dealloc];
}

static NSString *
GSLayoutAttributeName(NSLayoutAttribute attribute)
{
  switch (attribute)
    {
      case NSLayoutAttributeLeft: return @"left";
      case NSLayoutAttributeRight: return @"right";
      case NSLayoutAttributeTop: return @"top";
      case NSLayoutAttributeBottom: return @"bottom";
      case NSLayoutAttributeLeading: return @"leading";
      case NSLayoutAttributeTrailing: return @"trailing";
      case NSLayoutAttributeWidth: return @"width";
      case NSLayoutAttributeHeight: return @"height";
      case NSLayoutAttributeCenterX: return @"centerX";
      case NSLayoutAttributeCenterY: return @"centerY";
      case NSLayoutAttributeLastBaseline: return @"lastBaseline";
      case NSLayoutAttributeFirstBaseline: return @"firstBaseline";
      default: return [NSString stringWithFormat: @"attribute%ld", (long)attribute];
    }
}

static NSString *
GSLayoutItemName(id item)
{
  if ([item respondsToSelector: @selector(identifier)] && [item identifier] != nil)
    {
      return [NSString stringWithFormat: @"%@:%p'%@'",
        NSStringFromClass([item class]), item, [item identifier]];
    }
  return [NSString stringWithFormat: @"%@:%p", NSStringFromClass([item class]), item];
}

// As in AppKit: <NSLayoutConstraint:0x... 'id' View:0x....top == View:0x....top + 8>
- (NSString *) description
{
  NSMutableString *text = [NSMutableString stringWithFormat: @"<%@:%p",
    NSStringFromClass([self class]), self];
  NSString *relation = _relation == NSLayoutRelationLessThanOrEqual ? @"<="
    : (_relation == NSLayoutRelationGreaterThanOrEqual ? @">=" : @"==");

  if (_identifier != nil)
    [text appendFormat: @" '%@'", _identifier];
  [text appendFormat: @" %@.%@ %@ ", GSLayoutItemName(_firstItem),
    GSLayoutAttributeName(_firstAttribute), relation];
  if (_secondItem != nil && _secondAttribute != NSLayoutAttributeNotAnAttribute)
    {
      if (_multiplier != 1)
        [text appendFormat: @"%g*", _multiplier];
      [text appendFormat: @"%@.%@", GSLayoutItemName(_secondItem),
        GSLayoutAttributeName(_secondAttribute)];
      if (_constant != 0)
        [text appendFormat: @" %@ %g", (_constant < 0 ? @"-" : @"+"), fabs(_constant)];
    }
  else
    {
      [text appendFormat: @"%g", _constant];
    }
  if (_priority != NSLayoutPriorityRequired)
    [text appendFormat: @" (priority %g)", _priority];
  if (![self isActive])
    [text appendString: @" (inactive)"];
  [text appendString: @">"];
  return text;
}

// item1.attribute1 = multiplier × item2.attribute2 + constant
- (void) _applyConstraint
{
  // Currently not implemented.
}

+ (void) _handleWindowResize: (NSNotification *)notification
{
  /*
  NSLayoutConstraint *c = nil;
  NSEnumerator *en = [activeConstraints objectEnumerator];

  // Only apply to the window in the notification...
  while ((c = [en nextObject]) != nil)
    {
      NSWindow *w = [[c firstItem] window];
      if (w == [notification object])
        {
          [c _applyConstraint];
        }
    }
  */
}

@end

@implementation NSWindow (NSConstraintBasedLayoutCoreMethods)

- (void) updateConstraintsIfNeeded
{
  [[self contentView] updateConstraintsForSubtreeIfNeeded];
}

/* A pass that changes a frame (or resizes the window) is followed by
   another, up to this many in one call, so that one call leaves a settled
   layout. */
#define GSMaxLayoutPasses 4

- (void) layoutIfNeeded
{
  /* The window whose passes are running.  A pass that resizes the window
     comes back here; the loop below runs the next pass instead. */
  static NSWindow *windowInPass = nil;
  GSAutoLayoutEngine *engine = [self _layoutEngine];
  NSWindow *outerWindow;
  NSTimeInterval start;
  NSUInteger passes = 0;

  if (windowInPass == self)
    {
      return;
    }
  /* Nothing a pass reads has changed since the last one. */
  if (engine != nil && [engine isLayoutCurrent])
    {
      return;
    }

  /* --GNU-Debug=GSLayoutTiming logs the time of each call. */
  start = [NSDate timeIntervalSinceReferenceDate];
  outerWindow = windowInPass;
  windowInPass = self;
  @try
    {
      do
        {
          NSUInteger generation = GSLayoutGeneration;

          [self updateConstraintsIfNeeded];
          [[self contentView] _layoutViewAndSubViews];
          passes++;
          /* The first pass can create the engine. */
          engine = [self _layoutEngine];
          [engine setLayoutGeneration: generation];
        }
      while (engine != nil && ![engine isLayoutCurrent] && passes < GSMaxLayoutPasses);
    }
  @finally
    {
      windowInPass = outerWindow;
    }
  NSDebugLLog(@"GSLayoutTiming", @"layout %.1f ms, %lu passes%@, content %@",
    ([NSDate timeIntervalSinceReferenceDate] - start) * 1000,
    (unsigned long)passes, ([engine isLayoutCurrent] ? @"" : @" (not settled)"),
    NSStringFromSize([[self contentView] bounds].size));
}

- (void) _bootstrapAutoLayout
{
  GSAutoLayoutEngine *layoutEngine = [[GSAutoLayoutEngine alloc] init];
  [self _setLayoutEngine: layoutEngine];
  RELEASE(layoutEngine);

  // Pin the content view to its own bounds so subview constraints resolve to
  // absolute positions in the content view's coordinate system. Without this
  // the content view's origin and size are left undetermined by the solver.
  [layoutEngine pinContentView: [self contentView]];
}

@end
