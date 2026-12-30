/* Copyright (C) 2023 Free Software Foundation, Inc.

   By: Benjamin Johnson
   Date: 28-2-2023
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

#import "GSAutoLayoutEngine.h"
#import "GNUstepGUI/GSNativeView.h"
#import "AppKit/NSLayoutConstraint.h"
#import "AppKit/NSClipView.h"
#import "GSCSConstraint.h"
#import "GSFastEnumeration.h"
#import "NSViewPrivate.h"

enum
{
  GSLayoutAttributeNotAnAttribute = 0,
  GSLayoutAttributeLeft = 1,
  GSLayoutAttributeRight,
  GSLayoutAttributeTop,
  GSLayoutAttributeBottom,
  GSLayoutAttributeLeading,
  GSLayoutAttributeTrailing,
  GSLayoutAttributeWidth,
  GSLayoutAttributeHeight,
  GSLayoutAttributeCenterX,
  GSLayoutAttributeCenterY,
  GSLayoutAttributeLastBaseline,
  GSLayoutAttributeBaseline = GSLayoutAttributeLastBaseline,
  GSLayoutAttributeFirstBaseline,
  GSLayoutAttributeMinX = 32,
  GSLayoutAttributeMinY = 33,
  GSLayoutAttributeMaxX = 36,
  GSLayoutAttributeMaxY = 37
};
typedef NSInteger GSLayoutAttribute;

enum
{
  GSLayoutViewAttributeBaselineOffsetFromBottom = 1,
  GSLayoutViewAttributeFirstBaselineOffsetFromTop,
  GSLayoutViewAttributeIntrinsicWidth,
  GSLayoutViewAttributeIntrinsicHeight,
} GSLayoutViewAttribue;
typedef NSInteger GSLayoutViewAttribute;

@interface GSAutoLayoutEngine (PrivateMethods)
- (void) updateFrameConstraintsForView: (NSView *)view;

- (GSCSConstraint *) solverConstraintForConstraint:
    (NSLayoutConstraint *)constraint;

- (void) mapLayoutConstraint: (NSLayoutConstraint *)layoutConstraint
          toSolverConstraint: (GSCSConstraint *)solverConstraint;

- (void) reportBrokenConstraints;

- (void) updateAlignmentRectsForTrackedViews;

- (void) updateAlignmentRectsForTrackedViewsForSolution:
    (GSCSSolution *)solution;

- (BOOL) hasConstraintsForView: (NSView *)view;

- (GSCSConstraint *) getExistingConstraintForAutolayoutConstraint:
    (NSLayoutConstraint *)constraint;

- (void) addConstraintAgainstViewConstraintsArray:
    (NSLayoutConstraint *)constraint;

- (void) removeConstraintAgainstViewConstraintsArray:
    (NSLayoutConstraint *)constraint;

- (void) addSupportingInternalConstraintsToView: (NSView *)view
                                   forAttribute: (NSLayoutAttribute)attribute
                                     constraint: (GSCSConstraint *)constraint;

- (void) removeInternalConstraintsForView: (NSView *)view;

- (void) addSolverConstraint: (GSCSConstraint *)constraint;

- (void) removeSolverConstraint: (GSCSConstraint *)constraint;

- (NSArray *) constraintsForView: (NSView *)view;

- (NSNumber *) indexForView: (NSView *)view;

- (void) notifyViewsOfAlignmentRectChange: (NSArray *)viewsWithChanges;

- (BOOL) solverCanSolveAlignmentRectForView: (NSView *)view
                                   solution: (GSCSSolution *)solution;

- (void) recordAlignmentRect: (NSRect)alignmentRect
                forViewIndex: (NSNumber *)viewIndex;

- (NSRect) solverAlignmentRectForView: (NSView *)view
                             solution: (GSCSSolution *)solution;

- (NSRect) currentAlignmentRectForViewAtIndex: (NSNumber *)viewIndex;

- (BOOL) updateViewAligmentRect: (GSCSSolution *)solution view: (NSView *)view;

- (BOOL) hasAddedWidthAndHeightConstraintsToView: (NSView *)view;

- (GSCSVariable *) variableForView: (NSView *)view
                      andAttribute: (GSLayoutAttribute)attribute;

- (GSCSVariable *) variableForView: (NSView *)view
                  andViewAttribute: (GSLayoutViewAttribute)attribute;

- (void) resolveVariableForView: (NSView *)view
                      attribute: (GSLayoutViewAttribute)attribute;

- (GSCSVariable *) createVariableWithName: (NSString *)name;

- (GSCSVariable *) getExistingVariableForView: (NSView *)view
                                withAttribute: (GSLayoutAttribute)attribute;

- (GSCSVariable *) getExistingVariableForView: (NSView *)view
                            withViewAttribute:
                              (GSLayoutViewAttribute)attribute;

- (GSCSVariable *) variableWithName: (NSString *)variableName;

- (NSString *) getVariableIdentifierForView: (NSView *)view
                              withAttribute: (GSLayoutAttribute)attribute;

- (NSString *) getAttributeName: (GSLayoutAttribute)attribute;

- (NSString *) getLayoutViewAttributeName: (GSLayoutViewAttribute)attribute;

- (NSString *) getDynamicVariableIdentifierForView: (NSView *)view
                                 withViewAttribute:
                                   (GSLayoutViewAttribute)attribute;

- (NSString *) getIdentifierForView: (NSView *)view;

- (NSInteger) registerView: (NSView *)view;

- (void) addInternalWidthConstraintForView: (NSView *)view;

- (void) addInternalHeightConstraintForView: (NSView *)view;

- (void) addInternalLeadingConstraintForView: (NSView *)view
                                  constraint: (GSCSConstraint *)constraint;

- (void) addInternalTrailingConstraintForView: (NSView *)view
                                   constraint: (GSCSConstraint *)constraint;

- (void) addInternalLeftConstraintForView: (NSView *)view
                               constraint: (GSCSConstraint *)constraint;

- (void) addInternalRightConstraintForView: (NSView *)view
                                constraint: (GSCSConstraint *)constraint;

- (void) addInternalBottomConstraintForView: (NSView *)view
                                 constraint: (GSCSConstraint *)constraint;

- (void) addInternalTopConstraintForView: (NSView *)view
                              constraint: (GSCSConstraint *)constraint;

- (void) addInternalCenterXConstraintsForView: (NSView *)view
                                   constraint: (GSCSConstraint *)constraint;

- (void) addInternalCenterYConstraintsForView: (NSView *)view
                                   constraint: (GSCSConstraint *)constraint;

- (void) addInternalFirstBaselineConstraintsForView: (NSView *)view
                                         constraint:
                                           (GSCSConstraint *)constraint;

- (void) addInternalBaselineConstraintsForView: (NSView *)view
                                    constraint: (GSCSConstraint *)constraint;

- (void) addInternalSolverConstraint: (GSCSConstraint *)constraint
                             forView: (NSView *)view;

- (void) addIntrinsicContentSizeConstraintsToView: (NSView *)view;

- (void) addSupportingIntrinsicSizeConstraintsToView: (NSView *)view
                                        orientation:
                                          (NSLayoutConstraintOrientation)
                                            orientation
                             intrinsicSizeAttribute:
                               (GSLayoutViewAttribute)intrinsicSizeAttribute
                                 dimensionAttribute:
                                   (GSLayoutAttribute)dimensionAttribute;

- (void) addSupportingConstraintForLayoutViewAttribute:
           (GSLayoutViewAttribute)attribute
                                                  view: (NSView *)view
                                            constraint:
                                              (GSCSConstraint *)constraint;

- (GSCSConstraint *) solverConstraintForRelationalConstraint:
  (NSLayoutConstraint *)constraint;

- (GSCSConstraint *) solverConstraintForNonRelationalConstraint:
  (NSLayoutConstraint *)constraint;

- (void) addObserverToConstraint: (NSLayoutConstraint *)constranit;

- (void) observeValueForKeyPath: (NSString *)keyPath
                       ofObject: (id)object
                         change: (NSDictionary *)change
                        context: (void *)context;

- (void) updateConstraint: (NSLayoutConstraint *)constraint;

- (void) addSupportingSolverConstraint: (GSCSConstraint *)supportingConstraint
                   forSolverConstraint: (GSCSConstraint *)constraint;

- (CGFloat) valueForView: (NSView *)view
               attribute: (GSLayoutViewAttribute)attribute;

@end

BOOL GSAutoLayoutEngineExists = NO;
NSUInteger GSLayoutGeneration = 0;

/* Imported frame sizes dominate ordinary optional constraints, while still
   allowing required content minimums to win. This is an internal solver
   weight, not a public NSLayoutPriority. */
static const CGFloat GSLayoutFrameSizeStrength = 1.0e9;

BOOL GSLayoutEngineImportsFrameOfView(NSView *view)
{
  static Class splitViewClass = Nil;

  if ([view translatesAutoresizingMaskIntoConstraints])
    return YES;
  if (splitViewClass == Nil)
    splitViewClass = NSClassFromString(@"NSSplitView");
  return [[view superview] isKindOfClass: splitViewClass];
}

@implementation GSAutoLayoutEngine

- (instancetype) initWithSolver: (GSCassowarySolver *)cassowarySolver;
{
  self = [super init];
  if (self != nil)
    {
      GSAutoLayoutEngineExists = YES;
      ASSIGN(_solver, cassowarySolver);
      [_solver enablePriorityLevels];

      ASSIGN(_variablesByKey, [NSMapTable strongToStrongObjectsMapTable]);

      /* Layout constraints are compared by value, so the solver constraint of
         each one is kept against the object itself. */
      ASSIGN(_constraintsByAutoLayoutConstaintHash,
        [NSMapTable mapTableWithKeyOptions:
                      NSPointerFunctionsObjectPointerPersonality
                                | NSPointerFunctionsStrongMemory
                      valueOptions: NSPointerFunctionsObjectPersonality
                                | NSPointerFunctionsStrongMemory]);

      ASSIGN(_layoutConstraintsBySolverConstraint, [NSMapTable strongToStrongObjectsMapTable]);

      ASSIGN(_solverConstraints, [NSMutableArray array]);

      ASSIGN(_trackedViews, [NSMutableArray array]);

      ASSIGN(_supportingConstraintsByConstraint, [NSMapTable strongToStrongObjectsMapTable]);

      ASSIGN(_viewAlignmentRectByViewIndex, [NSMutableDictionary dictionary]);

      ASSIGN(_viewIndexByViewHash, [NSMapTable mapTableWithKeyOptions:
        NSPointerFunctionsObjectPointerPersonality | NSPointerFunctionsStrongMemory
        valueOptions: NSPointerFunctionsStrongMemory]);

      ASSIGN(_constraintsByViewIndex, [NSMutableDictionary dictionary]);

      ASSIGN(_internalConstraintsByViewIndex, [NSMapTable strongToStrongObjectsMapTable]);

      ASSIGN(_batchedSolverConstraints, [NSMutableArray array]);
      ASSIGN(_frameConstraintsByView, [NSMapTable strongToStrongObjectsMapTable]);
      ASSIGN(_intrinsicConstraintsByView, [NSMapTable strongToStrongObjectsMapTable]);
      _batchDepth = 0;
    }
  return self;
}

- (instancetype) init
{
  GSCassowarySolver *solver = [[GSCassowarySolver alloc] init];
  self = [self initWithSolver: solver];
  RELEASE(solver);
  return self;
}

/* The solver reaches an optimal tableau once per call, and every tracked view
   is measured against the solution afterwards, so a group of constraints is
   handed over in one go rather than one at a time. */
- (void) addConstraints: (NSArray *)constraints
{
  if ([constraints count] == 0)
    {
      return;
    }

  _batchDepth++;
  FOR_IN(NSLayoutConstraint *, constraint, constraints)
    [self addConstraint: constraint];
  END_FOR_IN(constraints);
  _batchDepth--;

  [_solver addConstraints: _batchedSolverConstraints];
  [_batchedSolverConstraints removeAllObjects];
  if (!_measuringIsland)
    [self reportBrokenConstraints];
  [self updateAlignmentRectsForTrackedViews];
}

- (void) addConstraint: (NSLayoutConstraint *)constraint
{
  if ([self getExistingConstraintForAutolayoutConstraint: constraint] != nil)
    return;

  /* Frame-managed ancestors (split views, clip views, and window content)
     supply the coordinate system for constrained descendants. */
  NSView *item = [constraint firstItem];
  while ((item = [item superview]) != nil && item != [_contentView superview])
    [self addSupportingInternalConstraintsToView: item
                                  forAttribute: NSLayoutAttributeNotAnAttribute
                                    constraint: nil];
  item = [constraint secondItem];
  while ((item = [item superview]) != nil && item != [_contentView superview])
    [self addSupportingInternalConstraintsToView: item
                                  forAttribute: NSLayoutAttributeNotAnAttribute
                                    constraint: nil];

  GSCSConstraint *solverConstraint =
      [self solverConstraintForConstraint: constraint];

  [self mapLayoutConstraint: constraint toSolverConstraint: solverConstraint];

  [self addSupportingInternalConstraintsToView: [constraint firstItem]
                                  forAttribute: [constraint firstAttribute]
                                    constraint: solverConstraint];

  if ([constraint secondItem])
    {
      [self
          addSupportingInternalConstraintsToView: [constraint secondItem]
                                    forAttribute: [constraint secondAttribute]
                                      constraint: solverConstraint];
    }

  [self addSolverConstraint: solverConstraint];
  if (_batchDepth == 0)
    {
      [self updateAlignmentRectsForTrackedViews];
    }

  [self addConstraintAgainstViewConstraintsArray: constraint];
  if (!_measuringIsland)
    [self addObserverToConstraint: constraint];
}

- (void) removeConstraint: (NSLayoutConstraint *)constraint
{
  GSCSConstraint *solverConstraint =
      [self getExistingConstraintForAutolayoutConstraint: constraint];
  if (solverConstraint == nil)
    {
      return;
    }

  [constraint removeObserver: self forKeyPath: @"constant"];
  [constraint removeObserver: self forKeyPath: @"priority"];

  [self removeSolverConstraint: solverConstraint];

  NSArray *internalConstraints =
      [_supportingConstraintsByConstraint objectForKey: solverConstraint];
  if (internalConstraints)
    {
      FOR_IN(GSCSConstraint *, internalConstraint, internalConstraints)
        [self removeSolverConstraint: internalConstraint];
      END_FOR_IN(internalConstraints);
    }

  [_supportingConstraintsByConstraint removeObjectForKey: solverConstraint];
  [_constraintsByAutoLayoutConstaintHash removeObjectForKey: constraint];
  [_layoutConstraintsBySolverConstraint removeObjectForKey: solverConstraint];

  if (_batchDepth == 0)
    {
      [self updateAlignmentRectsForTrackedViews];
    }
  [self removeConstraintAgainstViewConstraintsArray: constraint];

  /* The internal constraints of a view exist to support its own constraints,
     so they go when the last of those is removed. */
  if (![self hasConstraintsForView: [constraint firstItem]])
    {
      [self removeInternalConstraintsForView: [constraint firstItem]];
    }
  if ([constraint secondItem] != nil &&
      ![self hasConstraintsForView: [constraint secondItem]])
    {
      [self removeInternalConstraintsForView: [constraint secondItem]];
    }
}

- (void) removeConstraints: (NSArray *)constraints
{
  if ([constraints count] == 0)
    {
      return;
    }

  _batchDepth++;
  FOR_IN(NSLayoutConstraint *, constraint, constraints)
    [self removeConstraint: constraint];
  END_FOR_IN(constraints);
  _batchDepth--;

  [_solver removeConstraints: _batchedSolverConstraints];
  [_batchedSolverConstraints removeAllObjects];
  [self updateAlignmentRectsForTrackedViews];
}

- (GSCSConstraint *) solverConstraintForConstraint:
    (NSLayoutConstraint *)constraint
{
  if ([constraint secondItem] == nil)
    {
      return [self solverConstraintForNonRelationalConstraint: constraint];
    }
  else
    {
      return [self solverConstraintForRelationalConstraint: constraint];
    }
}

- (GSCSConstraint *) solverConstraintForNonRelationalConstraint:
    (NSLayoutConstraint *)constraint
{
  GSCSVariable *firstItemConstraintVariable =
    [self variableForView: [constraint firstItem]
             andAttribute: (GSLayoutAttribute)[constraint firstAttribute]];
  GSCSConstraint *newConstraint;
  switch ([constraint relation])
    {
    case NSLayoutRelationLessThanOrEqual:
      newConstraint = [GSCSConstraint constraintWithLeftVariable: firstItemConstraintVariable operator: GSCSConstraintOperatorLessThanOrEqual rightConstant: [constraint constant]];
      break;
    case NSLayoutRelationEqual:
    default:
      newConstraint =  [GSCSConstraint constraintWithLeftVariable: firstItemConstraintVariable operator: GSCSConstraintOperatorEqual rightConstant: [constraint constant]];
      break;
    case NSLayoutRelationGreaterThanOrEqual:
      newConstraint = [GSCSConstraint constraintWithLeftVariable: firstItemConstraintVariable operator: GSCSConstraintOperationGreaterThanOrEqual rightConstant: [constraint constant]];
      break;
    }
  GSCSStrength *strength =
    [[GSCSStrength alloc] initWithName: nil strength:
      (constraint == _contentWidthConstraint || constraint == _contentHeightConstraint)
        ? GSLayoutFrameSizeStrength : [constraint priority]];
  [newConstraint setStrength: strength];
  RELEASE(strength);

  return newConstraint;
}

- (GSCSConstraint *) solverConstraintForRelationalConstraint:
  (NSLayoutConstraint *)constraint
{
  GSCSVariable *firstItemConstraintVariable =
    [self variableForView: [constraint firstItem]
             andAttribute: (GSLayoutAttribute)[constraint firstAttribute]];
  GSCSVariable *secondItemConstraintVariable =
    [self variableForView: [constraint secondItem]
             andAttribute: (GSLayoutAttribute)[constraint secondAttribute]];

  CGFloat multiplier = [constraint multiplier];

  GSCSConstraintOperator op = GSCSConstraintOperatorEqual;
  switch ([constraint relation])
    {
    case NSLayoutRelationEqual:
      op = GSCSConstraintOperatorEqual;
      break;
    case NSLayoutRelationLessThanOrEqual:
      op = GSCSConstraintOperatorLessThanOrEqual;
      break;
    case NSLayoutRelationGreaterThanOrEqual:
      op = GSCSConstraintOperationGreaterThanOrEqual;
      break;
    }
  double constant = [constraint constant];

  GSCSLinearExpression *rightExpression = [[GSCSLinearExpression alloc]
    initWithVariable: secondItemConstraintVariable
         coefficient: multiplier
            constant: constant];
  GSCSConstraint *newConstraint = [GSCSConstraint constraintWithLeftVariable: firstItemConstraintVariable operator: op rightExpression: rightExpression];
  RELEASE(rightExpression);

  GSCSStrength *strength =
    [[GSCSStrength alloc] initWithName: nil strength: [constraint priority]];
  [newConstraint setStrength: strength];
  RELEASE(strength);

  return newConstraint;
}

- (GSCSVariable *) variableForView: (NSView *)view
                  andViewAttribute: (GSLayoutViewAttribute)attribute
{
  NSString *variableName = [self getDynamicVariableIdentifierForView: view
                                                   withViewAttribute: attribute];
  
  GSCSVariable *existingVariable = [self variableWithName: variableName];
  if (existingVariable != nil)
    {
      return existingVariable;
    }
  else
    {
      return [self createVariableWithName: variableName];
    }
}

- (GSCSVariable *) variableForView: (NSView *)view
                      andAttribute: (GSLayoutAttribute)attribute
{
  NSString *variableName =
    [self getVariableIdentifierForView: view withAttribute: attribute];
  GSCSVariable *existingVariable = [self variableWithName: variableName];
  if (existingVariable != nil)
    {
      return existingVariable;
    }
  else
    {
      return [self createVariableWithName: variableName];
    }
}

- (GSCSVariable *) getExistingVariableForView: (NSView *)view
                                withAttribute: (GSLayoutAttribute)attribute
{
  NSString *variableIdentifier =
    [self getVariableIdentifierForView: view
                          withAttribute: (GSLayoutAttribute)attribute];
  return [self variableWithName: variableIdentifier];
}

- (GSCSVariable *) createVariableWithName: (NSString *)name
{
  GSCSVariable *variable = [GSCSVariable variableWithValue: 0 name: name];
  [_variablesByKey setObject: variable forKey: name];

  return variable;
}

- (GSCSVariable *) getExistingVariableForView: (NSView *)view
                            withViewAttribute: (GSLayoutViewAttribute)attribute
{
  NSString *variableIdentifier =
    [self getDynamicVariableIdentifierForView: view
                            withViewAttribute: attribute];
  return [self variableWithName: variableIdentifier];
}

- (GSCSVariable *) variableWithName: (NSString *)variableName
{
  return [_variablesByKey objectForKey: variableName];
}

- (NSString *) getVariableIdentifierForView: (NSView *)view
                              withAttribute: (GSLayoutAttribute)attribute
{
  NSString *viewIdentifier = [self getIdentifierForView: view];
  return [NSString stringWithFormat: @"%@.%@", viewIdentifier,
                                    [self getAttributeName: attribute]];
}

- (NSString *) getAttributeName: (GSLayoutAttribute)attribute
{
  switch (attribute)
    {
    case GSLayoutAttributeTop:
          return @"top";
    case GSLayoutAttributeBottom:
          return @"bottom";
    case GSLayoutAttributeLeading:
          return @"leading";
    case GSLayoutAttributeLeft:
          return @"left";
    case GSLayoutAttributeRight:
          return @"right";
    case GSLayoutAttributeTrailing:
          return @"trailing";
    case GSLayoutAttributeHeight:
          return @"height";
    case GSLayoutAttributeWidth:
          return @"width";
    case GSLayoutAttributeCenterX:
          return @"centerX";
    case GSLayoutAttributeCenterY:
          return @"centerY";
    case GSLayoutAttributeBaseline:
          return @"baseline";
    case GSLayoutAttributeFirstBaseline:
          return @"firstBaseline";
    case GSLayoutAttributeMinX:
          return @"minX";
    case GSLayoutAttributeMinY:
          return @"minY";
    case GSLayoutAttributeMaxX:
          return @"maxX";
    case GSLayoutAttributeMaxY:
          return @"maxY";
    default:
          [[NSException exceptionWithName: @"Not handled"
                                   reason: @"GSLayoutAttribute not handled"
                                 userInfo: nil] raise];
          return nil;
    }
}

- (NSString *) getLayoutViewAttributeName: (GSLayoutViewAttribute)attribute
{
  switch (attribute)
  {
  case GSLayoutViewAttributeBaselineOffsetFromBottom:
    return @"baselineOffsetFromBottom";
  case GSLayoutViewAttributeFirstBaselineOffsetFromTop:
    return @"firstBaselineOffsetFromTop";
  case GSLayoutViewAttributeIntrinsicWidth:
    return @"intrinsicContentSize.width";
  case GSLayoutViewAttributeIntrinsicHeight:
    return @"intrinsicContentSize.height";
  default:
    [[NSException
      exceptionWithName: @"GSLayoutViewAttribute Not handled"
                  reason: @"The provided GSLayoutViewAttribute does "
                        @"not have a name"
                userInfo: nil] raise];
    return nil;
  }
}

- (NSString *) getDynamicVariableIdentifierForView: (NSView *)view
                                 withViewAttribute:
                                   (GSLayoutViewAttribute)attribute
{
  NSString *viewIdentifier = [self getIdentifierForView: view];
  return
    [NSString stringWithFormat: @"%@.%@", viewIdentifier,
                                [self getLayoutViewAttributeName: attribute]];
}

- (NSString *) getIdentifierForView: (NSView *)view
{
  NSUInteger viewIndex;
  NSNumber *existingViewIndex = [self indexForView: view];
  if (existingViewIndex)
    {
      viewIndex = [existingViewIndex unsignedIntegerValue];
    }
  else
    {
      viewIndex = [self registerView: view];
    }

  return [NSString stringWithFormat: @"view%ld", (long)viewIndex];
}

- (NSInteger) registerView: (NSView *)view
{
  NSUInteger viewIndex = _viewCounter++;
  [_trackedViews addObject: view];
  [_viewIndexByViewHash
    setObject: [NSNumber numberWithUnsignedInteger: viewIndex]
        forKey: view];

  return viewIndex;
}

/* Logs a required constraint the solver had to leave out, as AppKit does,
   with the constraints that share a variable with it and the views they
   belong to. Variables are named "view<N>.<attribute>". */
- (NSString *) descriptionForTrackedView: (NSView *)view
{
  NSMutableString *text = [NSMutableString stringWithFormat: @"%@:%p frame %@",
    NSStringFromClass([view class]), view, NSStringFromRect([view frame])];

  if ([view identifier] != nil)
    [text appendFormat: @" identifier %@", [view identifier]];
  if ([view translatesAutoresizingMaskIntoConstraints])
    [text appendString: @" translatesAutoresizingMaskIntoConstraints"];
  if ([view superview] != nil)
    [text appendFormat: @" in %@:%p", NSStringFromClass([[view superview] class]),
      [view superview]];
  return text;
}

- (NSString *) sourceOfSolverConstraint: (GSCSConstraint *)constraint
{
  NSLayoutConstraint *layoutConstraint =
    [_layoutConstraintsBySolverConstraint objectForKey: constraint];
  NSEnumerator *enumerator;
  id key;

  if (layoutConstraint != nil)
    return [layoutConstraint description];
  enumerator = [_frameConstraintsByView keyEnumerator];
  while ((key = [enumerator nextObject]) != nil)
    if ([[[_frameConstraintsByView objectForKey: key] objectForKey: @"constraints"]
          indexOfObjectIdenticalTo: constraint] != NSNotFound)
      return [NSString stringWithFormat:
        @"autoresizing frame of view%@", [self indexForView: key]];
  enumerator = [_intrinsicConstraintsByView keyEnumerator];
  while ((key = [enumerator nextObject]) != nil)
    if ([[[_intrinsicConstraintsByView objectForKey: key] objectForKey: @"constraints"]
          indexOfObjectIdenticalTo: constraint] != NSNotFound)
      return [NSString stringWithFormat:
        @"intrinsic content size of view%@", [self indexForView: key]];
  enumerator = [_internalConstraintsByViewIndex keyEnumerator];
  while ((key = [enumerator nextObject]) != nil)
    if ([[_internalConstraintsByViewIndex objectForKey: key]
          indexOfObjectIdenticalTo: constraint] != NSNotFound)
      return [NSString stringWithFormat:
        @"internal geometry of view%@", [self indexForView: key]];
  enumerator = [_supportingConstraintsByConstraint keyEnumerator];
  while ((key = [enumerator nextObject]) != nil)
    if ([[_supportingConstraintsByConstraint objectForKey: key]
          indexOfObjectIdenticalTo: constraint] != NSNotFound)
      return [NSString stringWithFormat: @"supporting %@",
        [self sourceOfSolverConstraint: key]];
  return @"internal";
}

- (void) reportBrokenConstraints
{
  NSArray *broken = [_solver takeBrokenConstraints];

  FOR_IN(GSCSConstraint *, constraint, broken)
    NSMutableSet *variables = [NSMutableSet set];
    NSMutableSet *viewIndexes = [NSMutableSet set];
    NSMutableString *text = [NSMutableString string];
    NSEnumerator *enumerator;
    NSView *view;

    FOR_IN(GSCSVariable *, variable, [[constraint expression] termVariables])
      if ([variable isExternal])
        [variables addObject: variable];
    END_FOR_IN([[constraint expression] termVariables])

    [text appendString: @"Unable to simultaneously satisfy constraints.\n"
      @"Probably at least one of the constraints in the following list "
      @"is one you don't want:\n(\n"];
    /* Follow shared variables a few steps out, which is where conflicts
       between a constraint and its views' frames show up. */
    {
      NSMutableArray *related = [NSMutableArray array];
      NSUInteger step;

      for (step = 0; step < 3; step++)
        {
          NSMutableSet *reached = [NSMutableSet set];

          FOR_IN(GSCSConstraint *, other, _solverConstraints)
            NSMutableSet *shared;

            if (other == constraint || ![other isRequired]
              || [related indexOfObjectIdenticalTo: other] != NSNotFound)
              continue;
            shared = [NSMutableSet setWithArray: [[other expression] termVariables]];
            [shared intersectSet: variables];
            if ([shared count] == 0)
              continue;
            [related addObject: other];
            [reached addObjectsFromArray: [[other expression] termVariables]];
          END_FOR_IN(_solverConstraints)
          [reached minusSet: variables];
          if ([reached count] == 0)
            break;
          [variables unionSet: reached];
        }
      FOR_IN(GSCSConstraint *, other, related)
        [text appendFormat: @"    %@\n        from %@\n", other,
          [self sourceOfSolverConstraint: other]];
      END_FOR_IN(related)
    }
    [text appendFormat: @")\nWill attempt to recover by breaking constraint\n"
      @"    %@\n        from %@\n", constraint,
      [self sourceOfSolverConstraint: constraint]];

    FOR_IN(GSCSVariable *, variable, [variables allObjects])
      NSString *name = [variable name];

      if ([name hasPrefix: @"view"])
        [viewIndexes addObject: [NSNumber numberWithInteger:
          [[name substringFromIndex: 4] integerValue]]];
    END_FOR_IN([variables allObjects])
    [text appendString: @"where\n"];
    enumerator = [_viewIndexByViewHash keyEnumerator];
    while ((view = [enumerator nextObject]) != nil)
      {
        NSNumber *index = [_viewIndexByViewHash objectForKey: view];

        if ([viewIndexes containsObject: index])
          [text appendFormat: @"    view%@ = %@\n", index,
            [self descriptionForTrackedView: view]];
      }
    NSLog(@"%@", text);
  END_FOR_IN(broken)
}

- (void) mapLayoutConstraint: (NSLayoutConstraint *)layoutConstraint
          toSolverConstraint: (GSCSConstraint *)solverConstraint
{
  [_constraintsByAutoLayoutConstaintHash setObject: solverConstraint
                                            forKey: layoutConstraint];
  [_layoutConstraintsBySolverConstraint setObject: layoutConstraint
                                            forKey: solverConstraint];
}

- (void) addSupportingInternalConstraintsToView: (NSView *)view
                                   forAttribute: (NSLayoutAttribute)attribute
                                     constraint: (GSCSConstraint *)constraint
{
  if (![self hasAddedWidthAndHeightConstraintsToView: view])
    {
      [self addInternalWidthConstraintForView: view];
      [self addInternalHeightConstraintForView: view];
      if (_island && view == _contentView)
        ; /* Its native peer sets its size. */
      else if (!GSLayoutEngineImportsFrameOfView(view))
        [self addIntrinsicContentSizeConstraintsToView: view];
      else if (view != _contentView && _contentView != nil)
        [self updateFrameConstraintsForView: view];
    }

  switch (attribute)
    {
    case NSLayoutAttributeTrailing:
      [self addInternalTrailingConstraintForView: view
                                      constraint: constraint];
      break;
    case NSLayoutAttributeLeading:
      [self addInternalLeadingConstraintForView: view
                                      constraint: constraint];
      break;
    case NSLayoutAttributeLeft:
      [self addInternalLeftConstraintForView: view
                                  constraint: constraint];
      break;
    case NSLayoutAttributeRight:
      [self addInternalRightConstraintForView: view
                                    constraint: constraint];
      break;
    case NSLayoutAttributeTop:
      [self addInternalTopConstraintForView: view
                                  constraint: constraint];
      break;
    case NSLayoutAttributeBottom:
      [self addInternalBottomConstraintForView: view
                                    constraint: constraint];
      break;
    case NSLayoutAttributeCenterX:
      [self addInternalCenterXConstraintsForView: view
                                      constraint: constraint];
      break;
    case NSLayoutAttributeCenterY:
      [self addInternalCenterYConstraintsForView: view
                                      constraint: constraint];
      break;
    case NSLayoutAttributeBaseline:
      [self addInternalBaselineConstraintsForView: view
                                        constraint: constraint];
      break;
    case NSLayoutAttributeFirstBaseline:
      [self addInternalFirstBaselineConstraintsForView: view
                                            constraint: constraint];
    default:
            break;
      }
}

- (BOOL) hasAddedWidthAndHeightConstraintsToView: (NSView *)view
{
  NSArray *added = [_internalConstraintsByViewIndex objectForKey: view];
  return added != nil;
}

- (void) addInternalWidthConstraintForView: (NSView *)view
{
  GSCSVariable *widthConstraintVariable =
    [self variableForView: view andAttribute: GSLayoutAttributeWidth];
  GSCSVariable *minX = [self variableForView: view
                                andAttribute: GSLayoutAttributeMinX];
  GSCSVariable *maxX = [self variableForView: view
                                andAttribute: GSLayoutAttributeMaxX];

  GSCSLinearExpression *maxXMinusMinX =
    [[GSCSLinearExpression alloc] initWithVariable: maxX];
  [maxXMinusMinX addVariable: minX coefficient: -1];
  GSCSConstraint *widthRelationshipToMaxXAndMinXConstraint = [GSCSConstraint constraintWithLeftVariable: widthConstraintVariable operator: GSCSConstraintOperatorEqual rightExpression: maxXMinusMinX];

  [self addInternalSolverConstraint: widthRelationshipToMaxXAndMinXConstraint
                            forView: view];
  [self addInternalSolverConstraint: [GSCSConstraint
    constraintWithLeftVariable: widthConstraintVariable
                      operator: GSCSConstraintOperationGreaterThanOrEqual
                 rightConstant: 0] forView: view];
  RELEASE(maxXMinusMinX);
}

- (void) addInternalHeightConstraintForView: (NSView *)view
{
  GSCSVariable *heightConstraintVariable =
    [self variableForView: view andAttribute: GSLayoutAttributeHeight];
  GSCSVariable *minY = [self variableForView: view
                                andAttribute: GSLayoutAttributeMinY];
  GSCSVariable *maxY = [self variableForView: view
                                andAttribute: GSLayoutAttributeMaxY];

  GSCSLinearExpression *maxYMinusMinY =
    [[GSCSLinearExpression alloc] initWithVariable: maxY];
  [maxYMinusMinY addVariable: minY coefficient: -1];
  GSCSConstraint *heightConstraint = [GSCSConstraint constraintWithLeftVariable: heightConstraintVariable operator: GSCSConstraintOperatorEqual rightExpression: maxYMinusMinY];
  [self addInternalSolverConstraint: heightConstraint forView: view];
  [self addInternalSolverConstraint: [GSCSConstraint
    constraintWithLeftVariable: heightConstraintVariable
                      operator: GSCSConstraintOperationGreaterThanOrEqual
                 rightConstant: 0] forView: view];

  RELEASE(maxYMinusMinY);
}

- (void) addInternalLeadingConstraintForView: (NSView *)view
                                  constraint: (GSCSConstraint *)constraint
{
  GSCSVariable *minX = [self variableForView: view
                                andAttribute: GSLayoutAttributeMinX];
  GSCSVariable *leadingVariable =
    [self variableForView: view andAttribute: GSLayoutAttributeLeading];
  GSCSConstraint *minXLeadingRelationshipConstraint = [GSCSConstraint constraintWithLeftVariable: minX operator: GSCSConstraintOperatorEqual rightVariable: leadingVariable];
  [self addSupportingSolverConstraint: minXLeadingRelationshipConstraint
                  forSolverConstraint: constraint];
}

- (void) addInternalTrailingConstraintForView: (NSView *)view
                                   constraint: (GSCSConstraint *)constraint
{
  GSCSVariable *trailingVariable =
    [self variableForView: view andAttribute: GSLayoutAttributeTrailing];
  GSCSVariable *maxX = [self variableForView: view
                                andAttribute: GSLayoutAttributeMaxX];
  GSCSConstraint *maxXTrailingRelationshipConstraint = [GSCSConstraint constraintWithLeftVariable: maxX operator: GSCSConstraintOperatorEqual rightVariable: trailingVariable];
  [self addSupportingSolverConstraint: maxXTrailingRelationshipConstraint
                  forSolverConstraint: constraint];
}

- (void) addInternalLeftConstraintForView: (NSView *)view
                               constraint: (GSCSConstraint *)constraint
{
  GSCSVariable *minX = [self variableForView: view
                                andAttribute: GSLayoutAttributeMinX];
  GSCSVariable *leftVariable = [self variableForView: view
                                        andAttribute: GSLayoutAttributeLeft];
  GSCSConstraint *minXLeadingRelationshipConstraint = [GSCSConstraint constraintWithLeftVariable: minX operator: GSCSConstraintOperatorEqual rightVariable: leftVariable];
  [self addSupportingSolverConstraint: minXLeadingRelationshipConstraint
                  forSolverConstraint: constraint];
}

- (void) addInternalRightConstraintForView: (NSView *)view
                                constraint: (GSCSConstraint *)constraint
{
  GSCSVariable *maxX = [self variableForView: view
                                andAttribute: GSLayoutAttributeMaxX];
  GSCSVariable *rightVariable =
    [self variableForView: view andAttribute: GSLayoutAttributeRight];
  GSCSConstraint *maxXRightRelationshipConstraint = [GSCSConstraint constraintWithLeftVariable: maxX operator: GSCSConstraintOperatorEqual rightVariable: rightVariable];
  [self addSupportingSolverConstraint: maxXRightRelationshipConstraint
                  forSolverConstraint: constraint];
}

- (void) addInternalBottomConstraintForView: (NSView *)view
                                 constraint: (GSCSConstraint *)constraint
{
  GSCSVariable *minY = [self variableForView: view
                                andAttribute: GSLayoutAttributeMaxY];
  GSCSVariable *bottomVariable =
    [self variableForView: view andAttribute: GSLayoutAttributeBottom];
  GSCSConstraint *minYBottomRelationshipConstraint = [GSCSConstraint constraintWithLeftVariable: minY operator: GSCSConstraintOperatorEqual rightVariable: bottomVariable];
  [self addSupportingSolverConstraint: minYBottomRelationshipConstraint
                  forSolverConstraint: constraint];
}

- (void) addInternalTopConstraintForView: (NSView *)view
                              constraint: (GSCSConstraint *)constraint
{
    GSCSVariable *maxY = [self variableForView: view
                                  andAttribute: GSLayoutAttributeMinY];
    GSCSVariable *topVariable = [self variableForView: view
                                         andAttribute: GSLayoutAttributeTop];
    GSCSConstraint *maxYTopRelationshipConstraint = [GSCSConstraint constraintWithLeftVariable: maxY operator: GSCSConstraintOperatorEqual rightVariable: topVariable];
    [self addSupportingSolverConstraint: maxYTopRelationshipConstraint
                    forSolverConstraint: constraint];
}

- (void) addInternalCenterXConstraintsForView: (NSView *)view
                                   constraint: (GSCSConstraint *)constraint
{
    GSCSVariable *centerXVariable =
      [self variableForView: view andAttribute: GSLayoutAttributeCenterX];
    GSCSVariable *width = [self variableForView: view
                                   andAttribute: GSLayoutAttributeWidth];
    GSCSVariable *minX = [self variableForView: view
                                  andAttribute: GSLayoutAttributeMinX];

    GSCSLinearExpression *exp =
      [[GSCSLinearExpression alloc] initWithVariable: minX];
    [exp addVariable: width coefficient: 0.5];
    GSCSConstraint *centerXConstraint = [GSCSConstraint constraintWithLeftVariable: centerXVariable operator: GSCSConstraintOperatorEqual rightExpression: exp];

    [self addSupportingSolverConstraint: centerXConstraint
                    forSolverConstraint: constraint];

    RELEASE(exp);
}

- (void) addInternalCenterYConstraintsForView: (NSView *)view
                                   constraint: (GSCSConstraint *)constraint
{
    GSCSVariable *centerYVariable =
      [self variableForView: view andAttribute: GSLayoutAttributeCenterY];
    GSCSVariable *height = [self variableForView: view
                                    andAttribute: GSLayoutAttributeHeight];
    GSCSVariable *minY = [self variableForView: view
                                  andAttribute: GSLayoutAttributeMinY];

    GSCSLinearExpression *exp =
      [[GSCSLinearExpression alloc] initWithVariable: minY];
    [exp addVariable: height coefficient: 0.5];
    GSCSConstraint *centerYConstraint = [GSCSConstraint constraintWithLeftVariable: centerYVariable operator: GSCSConstraintOperatorEqual rightExpression: exp];
    RELEASE(exp);

    [self addSupportingSolverConstraint: centerYConstraint
                    forSolverConstraint: constraint];
}

- (void) addInternalFirstBaselineConstraintsForView: (NSView *)view
                                         constraint:
                                           (GSCSConstraint *)constraint
{
    GSCSVariable *firstBaselineVariable =
      [self variableForView: view
               andAttribute: GSLayoutAttributeFirstBaseline];
    GSCSVariable *maxY = [self variableForView: view
                                  andAttribute: GSLayoutAttributeMinY];
    GSCSVariable *firstBaselineOffsetVariable =
      [self variableForView: view
           andViewAttribute: GSLayoutViewAttributeFirstBaselineOffsetFromTop];

    GSCSLinearExpression *exp =
      [[GSCSLinearExpression alloc] initWithVariable: maxY];
    [exp addVariable: firstBaselineOffsetVariable coefficient: 1];
    GSCSConstraint *firstBaselineConstraint = [GSCSConstraint constraintWithLeftVariable: firstBaselineVariable operator: GSCSConstraintOperatorEqual rightExpression: exp];
    RELEASE(exp);

    [self addSupportingConstraintForLayoutViewAttribute:
            GSLayoutViewAttributeFirstBaselineOffsetFromTop
                                                   view: view
                                             constraint: constraint];
    [self addSupportingSolverConstraint: firstBaselineConstraint
                    forSolverConstraint: constraint];
}

- (void) addInternalBaselineConstraintsForView: (NSView *)view
                                    constraint: (GSCSConstraint *)constraint
{
    GSCSVariable *baselineVariable =
      [self variableForView: view andAttribute: GSLayoutAttributeBaseline];
    GSCSVariable *minY = [self variableForView: view
                                  andAttribute: GSLayoutAttributeMaxY];
    GSCSVariable *baselineOffsetVariable =
      [self variableForView: view
           andViewAttribute: GSLayoutViewAttributeBaselineOffsetFromBottom];

    [self addSupportingConstraintForLayoutViewAttribute:
            GSLayoutViewAttributeBaselineOffsetFromBottom
                                                   view: view
                                             constraint: constraint];
    GSCSLinearExpression *exp =
      [[GSCSLinearExpression alloc] initWithVariable: minY];
    [exp addVariable: baselineOffsetVariable coefficient: -1];
    GSCSConstraint *baselineConstraint = [GSCSConstraint constraintWithLeftVariable: baselineVariable operator: GSCSConstraintOperatorEqual rightExpression: exp];
    RELEASE(exp);

    [self addSupportingSolverConstraint: baselineConstraint
                    forSolverConstraint: constraint];
}

- (void) addInternalSolverConstraint: (GSCSConstraint *)constraint
                             forView: (NSView *)view
{
  [self addSolverConstraint: constraint];

  NSArray *internalViewConstraints =
    [_internalConstraintsByViewIndex objectForKey: view];
  if (internalViewConstraints == nil)
    {
      [_internalConstraintsByViewIndex setObject: [NSMutableArray array]
                                          forKey: view];
    }
  [[_internalConstraintsByViewIndex objectForKey: view]
    addObject: constraint];
}

- (void) addIntrinsicContentSizeConstraintsToView: (NSView *)view
{
    NSSize intrinsicContentSize = [view intrinsicContentSize];
    NSArray *signature = [NSArray arrayWithObjects:
      [NSValue valueWithSize: intrinsicContentSize],
      [NSNumber numberWithFloat: [view contentHuggingPriorityForOrientation: NSLayoutConstraintOrientationHorizontal]],
      [NSNumber numberWithFloat: [view contentHuggingPriorityForOrientation: NSLayoutConstraintOrientationVertical]],
      [NSNumber numberWithFloat: [view contentCompressionResistancePriorityForOrientation: NSLayoutConstraintOrientationHorizontal]],
      [NSNumber numberWithFloat: [view contentCompressionResistancePriorityForOrientation: NSLayoutConstraintOrientationVertical]], nil];
    NSDictionary *previous = [_intrinsicConstraintsByView objectForKey: view];
    if ([[previous objectForKey: @"signature"] isEqual: signature])
      return;
    NSArray *old = [previous objectForKey: @"constraints"];
    if ([old count] != 0)
      {
        [_solver removeConstraints: old];
        [_solverConstraints removeObjectsInArray: old];
      }
    NSMutableArray *internal = [_internalConstraintsByViewIndex objectForKey: view];
    [internal removeObjectsInArray: old];
    NSUInteger start = [internal count];
    BOOL ownBatch = _batchDepth == 0;
    if (ownBatch) _batchDepth++;
    if (intrinsicContentSize.width != NSViewNoIntrinsicMetric)
      {
            [self
              addSupportingIntrinsicSizeConstraintsToView: view
                                             orientation: NSLayoutConstraintOrientationHorizontal
                                  intrinsicSizeAttribute: GSLayoutViewAttributeIntrinsicWidth
                                      dimensionAttribute: GSLayoutAttributeWidth];
      }
    if (intrinsicContentSize.height != NSViewNoIntrinsicMetric)
      {
            [self
              addSupportingIntrinsicSizeConstraintsToView: view
                                             orientation: NSLayoutConstraintOrientationVertical
                                  intrinsicSizeAttribute: GSLayoutViewAttributeIntrinsicHeight
                                      dimensionAttribute: GSLayoutAttributeHeight];
      }
    NSArray *added = [internal subarrayWithRange: NSMakeRange(start, [internal count] - start)];
    if (ownBatch)
      {
        _batchDepth--;
        [_solver addConstraints: _batchedSolverConstraints];
        [_batchedSolverConstraints removeAllObjects];
        [self reportBrokenConstraints];
      }
    [_intrinsicConstraintsByView setObject: [NSDictionary dictionaryWithObjectsAndKeys:
      signature, @"signature", added, @"constraints", nil] forKey: view];
}

- (void) addSupportingIntrinsicSizeConstraintsToView: (NSView *)view
                                        orientation: (NSLayoutConstraintOrientation)orientation
                             intrinsicSizeAttribute: (GSLayoutViewAttribute)intrinsicSizeAttribute
                                 dimensionAttribute: (GSLayoutAttribute)dimensionAttribute
{
    GSCSVariable *intrinsicContentDimension =
      [self variableForView: view andViewAttribute: intrinsicSizeAttribute];
    GSCSVariable *dimensionVariable =
      [self variableForView: view andAttribute: dimensionAttribute];

    GSCSVariable *intrinsicSizeVariable =
      [self getExistingVariableForView: view
                     withViewAttribute: intrinsicSizeAttribute];
    GSCSConstraint *intrinsicSizeConstraint = [GSCSConstraint
      constraintWithLeftVariable: intrinsicSizeVariable
                        operator: GSCSConstraintOperatorEqual
                   rightConstant: [self valueForView: view attribute: intrinsicSizeAttribute]];
    [self addInternalSolverConstraint: intrinsicSizeConstraint forView: view];

    double huggingPriority =
      [view contentHuggingPriorityForOrientation: orientation];
    GSCSConstraint *huggingConstraint = [GSCSConstraint constraintWithLeftVariable: dimensionVariable operator: GSCSConstraintOperatorLessThanOrEqual rightVariable: intrinsicContentDimension];
    GSCSStrength *huggingConstraintStrength =
      [[GSCSStrength alloc] initWithName: nil strength: huggingPriority];
    [huggingConstraint setStrength: huggingConstraintStrength];
    RELEASE(huggingConstraintStrength);

    [self addInternalSolverConstraint: huggingConstraint forView: view];

    double compressionPriority =
      [view contentCompressionResistancePriorityForOrientation: orientation];
    GSCSConstraint *compressionConstraint = [GSCSConstraint constraintWithLeftVariable: dimensionVariable operator: GSCSConstraintOperationGreaterThanOrEqual rightVariable: intrinsicContentDimension];
    GSCSStrength *compressionConstraintStrength =
      [[GSCSStrength alloc] initWithName: nil strength: compressionPriority];
    [compressionConstraint setStrength: compressionConstraintStrength];
    RELEASE(compressionConstraintStrength);

    [self addInternalSolverConstraint: compressionConstraint forView: view];
}

- (void) addSupportingConstraintForLayoutViewAttribute:
           (GSLayoutViewAttribute)attribute
                                                  view: (NSView *)view
                                            constraint:
                                              (GSCSConstraint *)constraint
{
  GSCSVariable *variable = [self getExistingVariableForView: view
                                          withViewAttribute: attribute];
  GSCSConstraint *editConstraint = [GSCSConstraint
    constraintWithLeftVariable: variable operator: GSCSConstraintOperatorEqual
                 rightConstant: [self valueForView: view attribute: attribute]];
  [self addSupportingSolverConstraint: editConstraint
                  forSolverConstraint: constraint];
}

- (void) addObserverToConstraint: (NSLayoutConstraint *)constranit
{
  [constranit addObserver: self
                forKeyPath: @"constant"
                  options: NSKeyValueObservingOptionNew
                  context: nil];
  [constranit addObserver: self forKeyPath: @"priority"
                 options: NSKeyValueObservingOptionNew context: nil];
}

- (void) observeValueForKeyPath: (NSString *)keyPath
                       ofObject: (id)object
                         change: (NSDictionary *)change
                        context: (void *)context
{
  if ([object isKindOfClass: [NSLayoutConstraint class]])
    {
      NSLayoutConstraint *constraint = (NSLayoutConstraint *)object;
      [self updateConstraint: constraint];
    }
}

- (void) updateConstraint: (NSLayoutConstraint *)constraint
{
  GSCSConstraint *kConstraint =
    [self getExistingConstraintForAutolayoutConstraint: constraint];
  if (kConstraint == nil)
    return;
  NSArray *supporting = RETAIN([_supportingConstraintsByConstraint objectForKey: kConstraint]);
  [self removeSolverConstraint: kConstraint];
  [_supportingConstraintsByConstraint removeObjectForKey: kConstraint];
  [_layoutConstraintsBySolverConstraint removeObjectForKey: kConstraint];

  GSCSConstraint *newKConstraint =
    [self solverConstraintForConstraint: constraint];
  [self mapLayoutConstraint: constraint toSolverConstraint: newKConstraint];
  if (supporting != nil)
    [_supportingConstraintsByConstraint setObject: supporting forKey: newKConstraint];
  RELEASE(supporting);
  [self addSolverConstraint: newKConstraint];

  [self updateAlignmentRectsForTrackedViews];
}

- (void) removeInternalConstraintsForView: (NSView *)view
{
  NSDictionary *frameInfo = [_frameConstraintsByView objectForKey: view];
  FOR_IN(GSCSConstraint *, constraint, [frameInfo objectForKey: @"constraints"])
    [self removeSolverConstraint: constraint];
  END_FOR_IN([frameInfo objectForKey: @"constraints"]);
  [_frameConstraintsByView removeObjectForKey: view];
  NSArray *internalViewConstraints =
      [_internalConstraintsByViewIndex objectForKey: view];
  FOR_IN(GSCSConstraint *, constraint, internalViewConstraints)
    [self removeSolverConstraint: constraint];
  END_FOR_IN(internalViewConstraints);

  [_internalConstraintsByViewIndex removeObjectForKey: view];
  [_intrinsicConstraintsByView removeObjectForKey: view];
}

- (BOOL) hasConstraintsForView: (NSView *)view
{
  NSNumber *viewIndex = [self indexForView: view];
  return [[_constraintsByViewIndex objectForKey: viewIndex] count] > 0;
}

- (GSCSConstraint *) getExistingConstraintForAutolayoutConstraint:
    (NSLayoutConstraint *)constraint
{
  return [_constraintsByAutoLayoutConstaintHash objectForKey: constraint];
}

- (void) addConstraintAgainstViewConstraintsArray:
    (NSLayoutConstraint *)constraint
{
  NSNumber *firstItemViewIndex = [self indexForView: [constraint firstItem]];
  NSMutableArray *constraintsForView =
      [_constraintsByViewIndex objectForKey: firstItemViewIndex];
  if (!constraintsForView)
    {
      constraintsForView = [NSMutableArray array];
      [_constraintsByViewIndex setObject: constraintsForView
                                  forKey: firstItemViewIndex];
    }
  [constraintsForView addObject: constraint];

  if ([constraint secondItem] != nil)
    {
      NSNumber *secondItemViewIndex =
        [self indexForView: [constraint secondItem]];
      NSMutableArray *constraintsForSecondItem =
        [_constraintsByViewIndex objectForKey: secondItemViewIndex];

      if (!constraintsForSecondItem)
        {
          constraintsForSecondItem = [NSMutableArray array];
          [_constraintsByViewIndex setObject: constraintsForSecondItem
                                      forKey: secondItemViewIndex];
        }
      [constraintsForSecondItem addObject: constraint];
    }
}

- (void) removeConstraintAgainstViewConstraintsArray:
    (NSLayoutConstraint *)constraint
{
  NSNumber *firstItemViewIndex = [self indexForView: [constraint firstItem]];
  NSMutableArray *constraintsForFirstItem =
      [_constraintsByViewIndex objectForKey: firstItemViewIndex];

  NSUInteger indexOfConstraintInFirstItem =
      [constraintsForFirstItem indexOfObjectIdenticalTo: constraint];
  if (indexOfConstraintInFirstItem != NSNotFound)
    {
      [constraintsForFirstItem
          removeObjectAtIndex: indexOfConstraintInFirstItem];
    }

  if ([constraint secondItem] != nil)
    {
      NSNumber *secondItemViewIndexIndex =
          [self indexForView: [constraint secondItem]];
      NSMutableArray *constraintsForSecondItem =
          [_constraintsByViewIndex objectForKey: secondItemViewIndexIndex];

      NSUInteger indexOfConstraintInSecondItem =
          [constraintsForSecondItem indexOfObjectIdenticalTo: constraint];
      if (indexOfConstraintInSecondItem != NSNotFound)
        {
          [constraintsForSecondItem
              removeObjectAtIndex: indexOfConstraintInSecondItem];
        }
    }
}

- (void) updateAlignmentRectsForTrackedViews
{
  if (_updateDepth > 0 || _measuringIsland)
    return;
  GSCSSolution *solution = [_solver solve];
  [self updateAlignmentRectsForTrackedViewsForSolution: solution];
}

- (void) updateAlignmentRectsForTrackedViewsForSolution:
    (GSCSSolution *)solution
{
  NSMutableArray *viewsWithChanges = [NSMutableArray array];
  FOR_IN(NSView *, view, _trackedViews)
    BOOL viewAlignmentRectUpdated = [self updateViewAligmentRect: solution
                                                            view: view];
    if (viewAlignmentRectUpdated)
      {
        [viewsWithChanges addObject: view];
      }
  END_FOR_IN(_trackedViews);

  [self notifyViewsOfAlignmentRectChange: viewsWithChanges];
}

- (BOOL) updateViewAligmentRect: (GSCSSolution *)solution view: (NSView *)view
{
  NSNumber *viewIndex = [self indexForView: view];
  if ([self solverCanSolveAlignmentRectForView: view solution: solution])
    {
      NSRect existingAlignmentRect =
          [self currentAlignmentRectForViewAtIndex: viewIndex];
      BOOL hasExistingAlignmentRect =
        [_viewAlignmentRectByViewIndex objectForKey: viewIndex] != nil;
      NSRect solverAlignmentRect = [self solverAlignmentRectForView: view
                                                           solution: solution];
      [self recordAlignmentRect: solverAlignmentRect forViewIndex: viewIndex];

      if (!hasExistingAlignmentRect
          || !NSEqualRects(solverAlignmentRect, existingAlignmentRect))
        {
          return YES;
        }
    }

  return NO;
}

- (BOOL) solverCanSolveAlignmentRectForView: (NSView *)view
                                   solution: (GSCSSolution *)solution
{
  GSCSVariable *minX = [self getExistingVariableForView: view
                                          withAttribute: GSLayoutAttributeMinX];
  GSCSVariable *minY = [self getExistingVariableForView: view
                                          withAttribute: GSLayoutAttributeMinY];
  GSCSVariable *width = [self getExistingVariableForView: view
                                           withAttribute: GSLayoutAttributeWidth];
  GSCSVariable *height = [self getExistingVariableForView: view
                                            withAttribute: GSLayoutAttributeHeight];

  return minX != nil && minY != nil && width != nil && height != nil
    && [solution resultForVariable: minX] != nil
    && [solution resultForVariable: minY] != nil
    && [solution resultForVariable: width] != nil
    && [solution resultForVariable: height] != nil;
}

- (void) recordAlignmentRect: (NSRect)alignmentRect
                forViewIndex: (NSNumber *)viewIndex
{
  NSValue *newRectValue = [NSValue valueWithRect: alignmentRect];
  [_viewAlignmentRectByViewIndex setObject: newRectValue forKey: viewIndex];
}

- (NSRect) currentAlignmentRectForViewAtIndex: (NSNumber *)viewIndex
{
  NSValue *existingRectValue =
  [_viewAlignmentRectByViewIndex objectForKey: viewIndex];
  if (existingRectValue == nil)
    {
      return NSZeroRect;
    }
  NSRect existingAlignmentRect;
  [existingRectValue getValue: &existingAlignmentRect];
  return existingAlignmentRect;
}

- (NSRect) solverAlignmentRectForView: (NSView *)view
                             solution: (GSCSSolution *)solution
{
  GSCSVariable *minX = [self getExistingVariableForView: view
                                          withAttribute: GSLayoutAttributeMinX];
  GSCSVariable *minY = [self getExistingVariableForView: view
                                          withAttribute: GSLayoutAttributeMinY];
  GSCSVariable *width = [self getExistingVariableForView: view
                                           withAttribute: GSLayoutAttributeWidth];
  GSCSVariable *height = [self getExistingVariableForView: view
                                            withAttribute: GSLayoutAttributeHeight];

  CGFloat x = [[solution resultForVariable: minX] doubleValue];
  CGFloat y = [[solution resultForVariable: minY] doubleValue];
  CGFloat w = [[solution resultForVariable: width] doubleValue];
  CGFloat h = [[solution resultForVariable: height] doubleValue];

  return NSMakeRect(x, y, w, h);
}

- (void) notifyViewsOfAlignmentRectChange: (NSArray *)viewsWithChanges
{
  FOR_IN(NSView *, view, viewsWithChanges)
    if (!_island || view != _contentView)
      [view _layoutEngineDidChangeAlignmentRect];
  END_FOR_IN(viewsWithChanges);
}

- (NSRect) alignmentRectForView: (NSView *)view
{
  NSView *parent = [view superview];
  NSNumber *index = [self indexForView: view];
  NSNumber *parentIndex = [self indexForView: parent];
  NSValue *value = index == nil ? nil : [_viewAlignmentRectByViewIndex objectForKey: index];
  NSValue *parentValue = parentIndex == nil ? nil : [_viewAlignmentRectByViewIndex objectForKey: parentIndex];
  NSRect rect, parentRect;
  if (value != nil && parentValue != nil)
    {
      /* Every solver update records these rectangles. Rebuilding a complete
         solution for each individual label makes table layout needlessly
         proportional to all variables in the window. */
      rect = [value rectValue];
      parentRect = [parentValue rectValue];
    }
  else
    {
      GSCSSolution *solution = [_solver solve];
      if (![self solverCanSolveAlignmentRectForView: view solution: solution])
        return [view frame];
      rect = [self solverAlignmentRectForView: view solution: solution];
      parentRect = [self solverAlignmentRectForView: parent solution: solution];
    }
  NSRect bounds = [parent bounds];
  if ([parent isKindOfClass: [NSClipView class]])
    bounds.origin = NSZeroPoint;
  rect.origin.x += NSMinX(bounds) - NSMinX(parentRect);
  rect.origin.y -= NSMinY(parentRect);
  if ([parent isFlipped])
    rect.origin.y += NSMinY(bounds);
  else
    rect.origin.y = NSMaxY(bounds) - NSMaxY(rect);
  return rect;
}

- (BOOL) hasLayoutForView: (NSView *)view
{
  return [self hasConstraintsForView: view];
}

- (BOOL) importedFrameSize: (NSSize *)size forView: (NSView *)view
{
  NSDictionary *frameInfo = [_frameConstraintsByView objectForKey: view];

  if (frameInfo == nil)
    return NO;
  *size = [[frameInfo objectForKey: @"rect"] rectValue].size;
  return YES;
}

- (void) addSupportingSolverConstraint: (GSCSConstraint *)supportingConstraint
                   forSolverConstraint: (GSCSConstraint *)constraint
{
  [self addSolverConstraint: supportingConstraint];

  if ([_supportingConstraintsByConstraint objectForKey: constraint] == nil)
    {
          [_supportingConstraintsByConstraint
            setObject: [NSMutableArray array]
                forKey: constraint];
    }
  [[_supportingConstraintsByConstraint objectForKey: constraint]
    addObject: supportingConstraint];
}

- (void) addSolverConstraint: (GSCSConstraint *)constraint
{
  [_solverConstraints addObject: constraint];
  if (_batchDepth > 0)
    {
      [_batchedSolverConstraints addObject: constraint];
    }
  else
    {
      [_solver addConstraint: constraint];
      [self reportBrokenConstraints];
    }
}

- (void) removeSolverConstraint: (GSCSConstraint *)constraint
{
  if (_batchDepth > 0)
    {
      [_batchedSolverConstraints addObject: constraint];
    }
  else
    {
      [_solver removeConstraint: constraint];
    }
  [_solverConstraints removeObject: constraint];
}

- (NSNumber *) indexForView: (NSView *)view
{
  return [_viewIndexByViewHash
      objectForKey: view];
}

- (NSArray *) constraintsForView: (NSView *)view
{
  NSNumber *viewIndex = [self indexForView: view];
  if (!viewIndex)
    {
      return [NSArray array];
    }

  NSMutableArray *constraintsForView = [NSMutableArray array];
  NSArray *viewConstraints = [_constraintsByViewIndex objectForKey: viewIndex];
  FOR_IN(NSLayoutConstraint *, constraint, viewConstraints)
    if ([constraint firstItem] == view)
      {
        [constraintsForView addObject: constraint];
      }
  END_FOR_IN(viewConstraints);

  return constraintsForView;
}

- (void) resolveVariableForView: (NSView *)view
                      attribute: (GSLayoutViewAttribute)attribute
{
    GSCSVariable *editVariable = [self getExistingVariableForView: view
                                                withViewAttribute: attribute];
    CGFloat value = [self valueForView: view attribute: attribute];

    [_solver suggestEditVariable: editVariable equals: value];
    [self updateAlignmentRectsForTrackedViews];
}

- (CGFloat) valueForView: (NSView *)view
               attribute: (GSLayoutViewAttribute)attribute
{
  switch (attribute)
    {
    case GSLayoutViewAttributeBaselineOffsetFromBottom:
      return [view baselineOffsetFromBottom];
    case GSLayoutViewAttributeFirstBaselineOffsetFromTop:
      return [view firstBaselineOffsetFromTop];
    case GSLayoutViewAttributeIntrinsicWidth:
      return [view intrinsicContentSize].width;
    case GSLayoutViewAttributeIntrinsicHeight:
      return [view intrinsicContentSize].height;
    default:
      [[NSException exceptionWithName: @"Not handled"
                               reason: @"GSLayoutAttribute not handled"
                              userInfo: nil] raise];
      return 0;
    }
}

- (NSLayoutConstraint *) _pinConstraintForView: (NSView *)view
                                      attribute: (NSLayoutAttribute)attribute
                                       constant: (CGFloat)constant
{
  return [NSLayoutConstraint constraintWithItem: view
                                      attribute: attribute
                                      relatedBy: NSLayoutRelationEqual
                                         toItem: nil
                                      attribute: NSLayoutAttributeNotAnAttribute
                                     multiplier: 1.0
                                       constant: constant];
}

// Pin a view (normally a window content view) to its own bounds so that
// constraints expressed against it resolve to absolute positions. The width
// and height constraints are kept so they can track the view's size.
- (void) pinContentView: (NSView *)contentView
{
  if (contentView == nil)
    {
      return;
    }
  if (_contentView == contentView)
    return;
  if (_contentConstraints != nil)
    [self removeConstraints: _contentConstraints];
  ASSIGN(_contentView, contentView);

  NSRect bounds = [contentView bounds];
  NSLayoutConstraint *left = [self _pinConstraintForView: contentView
                                               attribute: NSLayoutAttributeLeft
                                                constant: 0];
  NSLayoutConstraint *bottom = [self _pinConstraintForView: contentView
                                                 attribute: NSLayoutAttributeTop
                                                  constant: 0];
  ASSIGN(_contentWidthConstraint,
         [self _pinConstraintForView: contentView
                           attribute: NSLayoutAttributeWidth
                            constant: NSWidth(bounds)]);
  ASSIGN(_contentHeightConstraint,
         [self _pinConstraintForView: contentView
                           attribute: NSLayoutAttributeHeight
                            constant: NSHeight(bounds)]);

  ASSIGN(_contentConstraints, ([NSArray arrayWithObjects: left, bottom,
    _contentWidthConstraint, _contentHeightConstraint, nil]));
  [self addConstraints: _contentConstraints];
}

- (void) pinIslandView: (NSView *)view
{
  if (view == nil || _contentView != nil)
    return;
  _island = YES;
  _islandSize = NSMakeSize(-1, -1);
  ASSIGN(_contentView, view);
  /* Its origin is fixed, as a content view's. Its size, which its native peer
     changes as it resizes the island, is a pair of edit variables: the solver
     changes them in place, where a required size constraint would be taken
     out of the tableau and put back in each time. */
  ASSIGN(_contentConstraints, ([NSArray arrayWithObjects:
    [self _pinConstraintForView: view attribute: NSLayoutAttributeLeft constant: 0],
    [self _pinConstraintForView: view attribute: NSLayoutAttributeTop constant: 0],
    nil]));
  [self addConstraints: _contentConstraints];
  if (!_measuringIsland)
    [self updateContentViewSize];
}

/* Measure with a free root. The live solver has edit variables for GTK's
   allocation, so querying it would feed the last allocation back into the
   next size request. A measurement only reads the hierarchy and constraints.
   The initial size breaks ties on axes where the content has no preference. */
- (void) measureIsland: (NSView *)view
           constraints: (NSArray *)constraints
             preferred: (NSSize)preferred
               minimum: (NSSize *)minimum
               natural: (NSSize *)natural
{
  _measuringIsland = YES;
  [self pinIslandView: view];
  [self addConstraints: constraints];
  GSCSVariable *width = [self variableForView: view andAttribute: GSLayoutAttributeWidth];
  GSCSVariable *height = [self variableForView: view andAttribute: GSLayoutAttributeHeight];
  for (int pass = 0; pass < 2; pass++)
    {
      /* For the minimum, shrink before satisfying optional constraints.
         Required constraints, including nonnegative sizes, still apply. */
      GSCSStrength *strength = AUTORELEASE([[GSCSStrength alloc]
        initWithName: nil strength: pass == 0 ? 0.01 : 999.5]);
      GSCSConstraint *w = [GSCSConstraint constraintWithLeftVariable: width
        operator: GSCSConstraintOperatorEqual rightConstant: pass == 0 ? preferred.width : 0];
      GSCSConstraint *h = [GSCSConstraint constraintWithLeftVariable: height
        operator: GSCSConstraintOperatorEqual rightConstant: pass == 0 ? preferred.height : 0];
      [w setStrength: strength];
      [h setStrength: strength];
      [_solver addConstraints: [NSArray arrayWithObjects: w, h, nil]];
      NSSize size = [self solverAlignmentRectForView: view solution: [_solver solve]].size;
      if (pass == 0)
        *natural = size;
      else
        *minimum = size;
    }
}

- (BOOL) updateContentViewSize
{
  if (_contentView == nil)
    {
      return NO;
    }

  BOOL changed = NO;
  NSRect bounds = [_contentView bounds];
  if (_island)
    {
      if (NSEqualSizes(bounds.size, _islandSize))
        return NO;
      /* Stronger than any frame imported inside the island, and than any
         priority an application can give. */
      GSCSStrength *strength = AUTORELEASE([[GSCSStrength alloc]
        initWithName: @"island size" strength: GSLayoutFrameSizeStrength * 10]);
      [_solver suggestEditVariable: [self variableForView: _contentView
                                             andAttribute: GSLayoutAttributeWidth]
                            equals: NSWidth(bounds)
                          strength: strength];
      [_solver suggestEditVariable: [self variableForView: _contentView
                                             andAttribute: GSLayoutAttributeHeight]
                            equals: NSHeight(bounds)
                          strength: strength];
      _islandSize = bounds.size;
      return YES;
    }
  if ([_contentWidthConstraint constant] != NSWidth(bounds))
    {
      [_contentWidthConstraint setConstant: NSWidth(bounds)];
      changed = YES;
    }
  if ([_contentHeightConstraint constant] != NSHeight(bounds))
    {
      [_contentHeightConstraint setConstant: NSHeight(bounds)];
      changed = YES;
    }
  return changed;
}

- (BOOL) isLayoutCurrent
{
  return _hasLayoutGeneration && _layoutGeneration == GSLayoutGeneration;
}

- (void) setLayoutGeneration: (NSUInteger)generation
{
  _layoutGeneration = generation;
  _hasLayoutGeneration = YES;
}

/* The solver uses one top-down coordinate system for the entire window.
   Frame-managed views continue to use NSView's springs and struts; only their
   current geometry is imported, so split/scroll/table layout keeps ownership
   of those frames. */
- (BOOL) prepareFrameConstraintsForView: (NSView *)view
                                   rect: (NSRect *)newRect
{
  if ([view window] == nil || [view window] != [_contentView window])
    return NO;
  NSRect rect = [view convertRect: [view bounds] toView: _contentView];
  NSRect bounds = [_contentView bounds];
  rect.origin.x -= NSMinX(bounds);
  rect.origin.y = [_contentView isFlipped] ? NSMinY(rect) - NSMinY(bounds)
                                         : NSMaxY(bounds) - NSMaxY(rect);
  /* Scrolling changes the presentation of a document, not its layout. Keep
     document descendants in unscrolled coordinates, otherwise each wheel
     event replaces the frame constraints of every row in the viewport. */
  for (NSView *ancestor = [view superview]; ancestor != nil && ancestor != _contentView;
       ancestor = [ancestor superview])
    if ([ancestor isKindOfClass: [NSClipView class]])
      {
        NSPoint zero = [_contentView convertPoint: NSZeroPoint fromView: ancestor];
        NSPoint origin = [_contentView convertPoint: [ancestor bounds].origin fromView: ancestor];
        rect.origin.x += origin.x - zero.x;
        rect.origin.y += ([_contentView isFlipped] ? 1 : -1) * (origin.y - zero.y);
      }
  NSDictionary *old = [_frameConstraintsByView objectForKey: view];
  if (old != nil && NSEqualRects([[old objectForKey: @"rect"] rectValue], rect))
    return NO;

  NSArray *previous = [old objectForKey: @"constraints"];
  if ([previous count] != 0)
    {
      [_solver removeConstraints: previous];
      [_solverConstraints removeObjectsInArray: previous];
    }
  [_frameConstraintsByView removeObjectForKey: view];
  *newRect = rect;
  return YES;
}

- (void) addFrameConstraintsForView: (NSView *)view rect: (NSRect)rect
{
  GSLayoutAttribute attributes[] = { GSLayoutAttributeMinX,
    GSLayoutAttributeMinY, GSLayoutAttributeWidth, GSLayoutAttributeHeight };
  CGFloat values[] = { NSMinX(rect), NSMinY(rect), NSWidth(rect), NSHeight(rect) };
  NSMutableArray *constraints = [NSMutableArray array];
  NSUInteger i;
  for (i = 0; i < 4; i++)
    {
      GSCSConstraint *constraint = [GSCSConstraint constraintWithLeftVariable:
        [self variableForView: view andAttribute: attributes[i]]
        operator: GSCSConstraintOperatorEqual rightConstant: values[i]];
      if (i >= 2)
        {
          GSCSStrength *strength = [[GSCSStrength alloc] initWithName: nil strength: GSLayoutFrameSizeStrength];
          [constraint setStrength: strength];
          RELEASE(strength);
        }
      [constraints addObject: constraint];
      [self addSolverConstraint: constraint];
    }
  [_frameConstraintsByView setObject: [NSDictionary dictionaryWithObjectsAndKeys:
    [NSValue valueWithRect: rect], @"rect", constraints, @"constraints", nil] forKey: view];
}

- (void) updateFrameConstraintsForView: (NSView *)view
{
  NSRect rect;
  if ([self prepareFrameConstraintsForView: view rect: &rect])
    [self addFrameConstraintsForView: view rect: rect];
}

- (void) prepareForLayout
{
  if (_preparingLayout || _contentView == nil)
    return;
  _preparingLayout = YES;
  @try
    {
      /* A scroll moves many frame-managed views in window coordinates. Import
         their frames together instead of optimizing the entire window after
         each removed/added coordinate constraint. */
      /* An island's size is edited in place, which needs an optimal
         tableau: before the batch. */
      if (_island)
        [self updateContentViewSize];
      [_solver beginUpdates];
      @try
        {
          NSMutableArray *frameUpdates = [NSMutableArray array];
          if (!_island)
            [self updateContentViewSize];
          FOR_IN(NSView *, view, _trackedViews)
            if (view != _contentView && [view window] == [_contentView window]
                && GSLayoutEngineImportsFrameOfView(view)
                && [self hasAddedWidthAndHeightConstraintsToView: view])
              {
                NSRect rect;
                if ([self prepareFrameConstraintsForView: view rect: &rect])
                  [frameUpdates addObject: [NSArray arrayWithObjects: view,
                    [NSValue valueWithRect: rect], nil]];
              }
            else if (!GSLayoutEngineImportsFrameOfView(view)
                && !(_island && view == _contentView)
                && [self hasAddedWidthAndHeightConstraintsToView: view])
              [self addIntrinsicContentSizeConstraintsToView: view];
          END_FOR_IN(_trackedViews);
          /* Remove all stale frame constraints before importing new ones.
             Required constraints can connect multiple frame-managed views
             that moved together during a resize. */
          for (NSArray *update in frameUpdates)
            [self addFrameConstraintsForView: [update objectAtIndex: 0]
              rect: [[update objectAtIndex: 1] rectValue]];
        }
      @finally
        {
          [_solver endUpdates];
        }
      [self updateAlignmentRectsForTrackedViews];
      /* Window size is a very strong preference, rather than a required
         equation: required content minimums may need a larger window (for
         example when the system font or control metrics differ from a XIB). */
      NSRect solved = [self solverAlignmentRectForView: _contentView solution: [_solver solve]];
      NSSize size = [_contentView bounds].size;
      if (!_island && (fabs(size.width - solved.size.width) > .01
          || fabs(size.height - solved.size.height) > .01))
        [[_contentView window] setContentSize: solved.size];
    }
  @finally
    {
      _preparingLayout = NO;
    }
}

- (void) beginUpdates
{
  _updateDepth++;
  [_solver beginUpdates];
}

- (void) forgetDetachedView: (NSView *)view
{
  NSNumber *index = [self indexForView: view];
  if (index == nil || [view window] == [_contentView window]
      || [self hasConstraintsForView: view])
    return;
  [self removeInternalConstraintsForView: view];
  NSString *prefix = [NSString stringWithFormat: @"view%@.", index];
  NSArray *names = [NSArray arrayWithObjects: @"left", @"right", @"top",
    @"bottom", @"leading", @"trailing", @"width", @"height", @"centerX",
    @"centerY", @"baseline", @"firstBaseline", @"minX", @"minY", @"maxX",
    @"maxY", @"baselineOffsetFromBottom", @"firstBaselineOffsetFromTop",
    @"intrinsicContentSize.width", @"intrinsicContentSize.height", nil];
  FOR_IN(NSString *, name, names)
    NSString *key = [prefix stringByAppendingString: name];
    GSCSVariable *variable = [_variablesByKey objectForKey: key];
    if (variable != nil)
      {
        [_solver forgetUnusedVariable: variable];
        [_variablesByKey removeObjectForKey: key];
      }
  END_FOR_IN(names);
  [_viewAlignmentRectByViewIndex removeObjectForKey: index];
  [_constraintsByViewIndex removeObjectForKey: index];
  [_viewIndexByViewHash removeObjectForKey: view];
  [_trackedViews removeObjectIdenticalTo: view];
}

- (void) endUpdates
{
  NSAssert(_updateDepth > 0, @"Unbalanced layout engine updates");
  [_solver endUpdates];
  if (--_updateDepth == 0)
    [self updateAlignmentRectsForTrackedViews];
}

- (void) dealloc
{
    if (!_measuringIsland)
      {
        FOR_IN(NSLayoutConstraint *, constraint, [_constraintsByAutoLayoutConstaintHash keyEnumerator])
          [constraint removeObserver: self forKeyPath: @"constant"];
          [constraint removeObserver: self forKeyPath: @"priority"];
        END_FOR_IN([_constraintsByAutoLayoutConstaintHash keyEnumerator]);
      }
    RELEASE(_contentConstraints);
    RELEASE(_frameConstraintsByView);
    RELEASE(_intrinsicConstraintsByView);
    RELEASE(_contentView);
    RELEASE(_contentWidthConstraint);
    RELEASE(_contentHeightConstraint);
    RELEASE(_trackedViews);
    RELEASE(_viewAlignmentRectByViewIndex);
    RELEASE(_viewIndexByViewHash);
    RELEASE(_constraintsByViewIndex);
    RELEASE(_layoutConstraintsBySolverConstraint);
    RELEASE(_supportingConstraintsByConstraint);
    RELEASE(_constraintsByAutoLayoutConstaintHash);
    RELEASE(_internalConstraintsByViewIndex);
    RELEASE(_solverConstraints);
    RELEASE(_batchedSolverConstraints);
    RELEASE(_variablesByKey);
    RELEASE(_solver);

    [super dealloc];
}

@end

/* An island is a view a native peer places inside a native scene and AppKit
   draws, with its subviews. The window's layout pass starts at the content
   view, whose layout the peer owns, so it never reaches an island. Each
   island gets an engine of its own instead, which holds only the constraints
   between the island and its descendants: laying an island out solves those,
   with the island's size as given, and nothing of the rest of the window. */
@interface GSNativeIsland : NSObject
{
@public
  GSAutoLayoutEngine *engine;
  NSArray *constraints;
  NSSize initialSize, minimum, natural, placedSize;
  CGFloat baseline;
  BOOL needsLayout, needsMeasurement, updating;
  /* Independent frame-positioned items of a large document. */
  NSArray *visibleItems;
  NSRect viewport;
  GSNativeIsland *parent;
}
@end

@implementation GSNativeIsland
- (void) dealloc
{
  RELEASE(engine);
  RELEASE(constraints);
  RELEASE(visibleItems);
  [super dealloc];
}
@end

static NSMapTable *nativeIslands = nil;

static GSNativeIsland *islandForView(NSView *view)
{
  if (nativeIslands == nil || [nativeIslands count] == 0)
    return nil;
  for (; view != nil; view = [view superview])
    {
      GSNativeIsland *island = [nativeIslands objectForKey: view];
      if (island != nil)
        return island;
    }
  return nil;
}

BOOL GSNativeIslandEngineForView(NSView *view, GSAutoLayoutEngine **engine)
{
  GSNativeIsland *island = islandForView(view);
  if (island == nil)
    return NO;
  *engine = island->engine;
  return YES;
}

void GSInvalidateNativeIsland(NSView *view, BOOL measure)
{
  GSNativeIsland *island = islandForView(view);
  if (island != nil)
    {
      /* Setting the parents' layout flags is part of the pass itself. */
      if (!island->updating || measure)
        island->needsLayout = YES;
      if (measure)
        island->needsMeasurement = YES;
      if (island->parent != nil && !island->updating)
        island->parent->needsLayout = YES;
    }
}

static BOOL viewIsWithin(id item, NSView *root)
{
  if (![item isKindOfClass: [NSView class]])
    return NO;
  for (NSView *view = item; view != nil; view = [view superview])
    if (view == root)
      return YES;
  return NO;
}

/* The constraints held in the island whose items are all in it, and the
   views whose subviews they place. */
static void collectIslandConstraints(NSView *view, NSView *root,
  NSMutableArray *constraints, NSMutableArray *parents)
{
  FOR_IN(NSLayoutConstraint *, constraint, [view constraints])
    id first = [constraint firstItem], second = [constraint secondItem];
    if (!viewIsWithin(first, root) || (second != nil && !viewIsWithin(second, root)))
      continue;
    [constraints addObject: constraint];
    if (first != root && [parents indexOfObjectIdenticalTo: [first superview]] == NSNotFound)
      [parents addObject: [first superview]];
    if (second != nil && second != root
        && [parents indexOfObjectIdenticalTo: [second superview]] == NSNotFound)
      [parents addObject: [second superview]];
  END_FOR_IN([view constraints]);
  FOR_IN(NSView *, subview, [view subviews])
    collectIslandConstraints(subview, root, constraints, parents);
  END_FOR_IN([view subviews]);
}

BOOL GSFittingSizeForView(NSView *view, NSSize *size)
{
  NSMutableArray *constraints = [NSMutableArray array];
  NSMutableArray *parents = [NSMutableArray array];
  collectIslandConstraints(view, view, constraints, parents);
  if ([constraints count] == 0)
    return NO;
  /* Measured as an island is, by itself: as small as the constraints let
     it be, at a priority below every one an application gives (AppKit's
     NSLayoutPriorityFittingSizeCompression), or its intrinsic size. */
  NSSize intrinsic = [view intrinsicContentSize];
  NSSize preferred = NSZeroSize, minimum = NSZeroSize;
  if (intrinsic.width != NSViewNoIntrinsicMetric)
    preferred.width = intrinsic.width;
  if (intrinsic.height != NSViewNoIntrinsicMetric)
    preferred.height = intrinsic.height;
  GSAutoLayoutEngine *measurement = [GSAutoLayoutEngine new];
  [measurement measureIsland: view constraints: constraints
                   preferred: preferred minimum: &minimum natural: size];
  RELEASE(measurement);
  return YES;
}

static BOOL sameConstraints(NSArray *a, NSArray *b)
{
  NSUInteger count = [a count];
  if (count != [b count])
    return NO;
  for (NSUInteger i = 0; i < count; i++)
    if ([a objectAtIndex: i] != [b objectAtIndex: i])
      return NO;
  return YES;
}

static void measureIsland(GSNativeIsland *island, NSView *view,
                          NSArray *constraints)
{
  NSSize intrinsic = [view intrinsicContentSize];
  NSSize preferred = island->initialSize;
  NSSize minimum = NSZeroSize;
  if (intrinsic.width != NSViewNoIntrinsicMetric)
    preferred.width = intrinsic.width;
  if (intrinsic.height != NSViewNoIntrinsicMetric)
    preferred.height = intrinsic.height;
  NSSize natural = preferred;
  if ([constraints count] != 0)
    {
      GSAutoLayoutEngine *measurement = [GSAutoLayoutEngine new];
      [measurement measureIsland: view constraints: constraints
                       preferred: preferred minimum: &minimum natural: &natural];
      RELEASE(measurement);
    }
  if (intrinsic.width > 0 && [view contentCompressionResistancePriorityForOrientation:
        NSLayoutConstraintOrientationHorizontal] >= NSLayoutPriorityRequired)
    minimum.width = MAX(minimum.width, intrinsic.width);
  if (intrinsic.height > 0 && [view contentCompressionResistancePriorityForOrientation:
        NSLayoutConstraintOrientationVertical] >= NSLayoutPriorityRequired)
    minimum.height = MAX(minimum.height, intrinsic.height);
  island->minimum = minimum;
  island->natural = NSMakeSize(MAX(minimum.width, natural.width),
                               MAX(minimum.height, natural.height));
  island->baseline = [view firstBaselineOffsetFromTop];
}

static BOOL itemNeedsConstraints(NSView *view)
{
  if ([view needsUpdateConstraints] || [[view constraints] count] != 0)
    return YES;
  FOR_IN(NSView *, child, [view subviews])
    if (itemNeedsConstraints(child))
      return YES;
  END_FOR_IN([view subviews]);
  return NO;
}

/* A grid of independent items already has its document extent and its
   item frames. Combining every item's private constraints into one solver
   is expensive and cannot tell us anything about the document's size.
   Only create an engine for a visible item that actually uses constraints. */
static void layoutVisibleItems(GSNativeIsland *island, NSView *view)
{
  NSRect visible = [view visibleRect];
  NSMutableArray *items = [NSMutableArray array];
  FOR_IN(NSView *, item, [view subviews])
    if (![item isHidden] && NSIntersectsRect(visible, [item frame]))
      {
        if (itemNeedsConstraints(item))
          {
            [items addObject: item];
            GSUpdateNativeIsland(item, YES, NULL, NULL, NULL);
            GSNativeIsland *child = [nativeIslands objectForKey: item];
            if (child != nil)
              child->parent = island;
          }
        else
          {
            /* Still deliver the application's own -layout callbacks. */
            GSForgetNativeIsland(item);
            [item _layoutViewAndSubViews];
          }
      }
  END_FOR_IN([view subviews]);
  FOR_IN(NSView *, item, island->visibleItems)
    if ([items indexOfObjectIdenticalTo: item] == NSNotFound)
      GSForgetNativeIsland(item);
  END_FOR_IN(island->visibleItems);
  ASSIGN(island->visibleItems, items);
  island->viewport = visible;
}

BOOL GSUpdateNativeIsland(NSView *view, BOOL placed, NSSize *minimum,
                          NSSize *natural, CGFloat *baseline)
{
  if (view == nil)
    return NO;
  if (nativeIslands == nil)
    nativeIslands = [[NSMapTable alloc] initWithKeyOptions:
        NSPointerFunctionsObjectPointerPersonality | NSPointerFunctionsStrongMemory
      valueOptions: NSPointerFunctionsStrongMemory capacity: 8];
  GSNativeIsland *island = [nativeIslands objectForKey: view];
  if (island == nil)
    {
      island = AUTORELEASE([GSNativeIsland new]);
      island->initialSize = [view frame].size;
      island->needsMeasurement = island->needsLayout = YES;
      [nativeIslands setObject: island forKey: view];
    }
  BOOL layout = placed && [view window] != nil
    && (island->needsLayout || !NSEqualSizes(island->placedSize, [view bounds].size)
        || (island->visibleItems != nil && !NSEqualRects(island->viewport, [view visibleRect])));
  BOOL measure = island->needsMeasurement
    && (minimum != NULL || natural != NULL || baseline != NULL);
  if (!island->updating && (layout || measure))
    {
      island->updating = YES;
      @try
        {
          /* A constraint held by the document may relate multiple items.
             Such a document must still be solved together. */
          BOOL independentItems = [[view constraints] count] == 0
            && ([[view subviews] count] > 100 || [[view superview] isKindOfClass: [NSClipView class]]);
          if (!independentItems)
            [view updateConstraintsForSubtreeIfNeeded];
          NSMutableArray *constraints = [NSMutableArray array];
          NSMutableArray *parents = [NSMutableArray array];
          if (!independentItems)
            collectIslandConstraints(view, view, constraints, parents);
          if (measure)
            {
              island->needsMeasurement = NO;
              measureIsland(island, view, constraints);
            }
          if (layout)
            {
              island->needsLayout = NO;
              island->placedSize = [view bounds].size;
              if (!sameConstraints(island->constraints, constraints))
                {
                  /* A changed set gets a fresh solver. Size changes keep
                     the existing tableau and edit just the root size. */
                  DESTROY(island->engine);
                  ASSIGN(island->constraints, constraints);
                  if ([constraints count] != 0)
                    {
                      island->engine = [GSAutoLayoutEngine new];
                      [island->engine pinIslandView: view];
                      [island->engine addConstraints: constraints];
                    }
                }
              [island->engine prepareForLayout];
              FOR_IN(NSView *, parent, parents)
                [parent setNeedsLayout: YES];
              END_FOR_IN(parents);
              if (independentItems)
                {
                  if ([view needsLayout])
                    [view layout];
                  layoutVisibleItems(island, view);
                }
              else
                {
                  FOR_IN(NSView *, item, island->visibleItems)
                    GSForgetNativeIsland(item);
                  END_FOR_IN(island->visibleItems);
                  DESTROY(island->visibleItems);
                  [view _layoutViewAndSubViews];
                }
            }
        }
      @finally
        {
          island->updating = NO;
        }
    }
  else
    layout = NO;
  if (minimum != NULL)
    *minimum = island->minimum;
  if (natural != NULL)
    *natural = island->natural;
  if (baseline != NULL)
    *baseline = island->baseline;
  return layout;
}

BOOL GSLayoutNativeIsland(NSView *view)
{
  if (view == nil || [view window] == nil)
    return NO;
  GSInvalidateNativeIsland(view, YES);
  GSUpdateNativeIsland(view, YES, NULL, NULL, NULL);
  GSAutoLayoutEngine *engine;
  return GSNativeIslandEngineForView(view, &engine) && engine != nil;
}

void GSForgetNativeIsland(NSView *view)
{
  if (view != nil && nativeIslands != nil)
    {
      GSNativeIsland *island = [nativeIslands objectForKey: view];
      if (island != nil)
        {
          FOR_IN(NSView *, item, island->visibleItems)
            GSForgetNativeIsland(item);
          END_FOR_IN(island->visibleItems);
          [nativeIslands removeObjectForKey: view];
        }
    }
}
