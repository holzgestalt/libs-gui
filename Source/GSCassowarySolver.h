/* Copyright (C) 2023 Free Software Foundation, Inc.
   
   By: Benjamin Johnson
   Date: 19-3-2023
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

#import <Foundation/Foundation.h>
#import "GSCSConstraint.h"
#import "GSCSEditVariableManager.h"
#import "GSCSSolution.h"
#import "GSCSTableau.h"

#ifndef _GS_CASSOWARY_SOLVER_H
#define _GS_CASSOWARY_SOLVER_H

@interface GSCassowarySolver : NSObject
{
  GSCSTableau *_tableau;
  GSCSEditVariableManager *_editVariableManager;
  NSMapTable *_markerVariables;
  NSMapTable *_errorVariables;
  /* Required constraints that conflicted with others and were left out. */
  NSHashTable *_unsatisfiedConstraints;
  NSMutableArray *_brokenConstraints;
  NSMutableSet *_externalVariables;
  NSInteger _artificialCounter;
  NSInteger _slackCounter;
  NSInteger _dummyCounter;
  /* Auto Layout priorities are ordered levels, rather than additive weights. */
  NSMutableDictionary *_objectivesByPriority;
  NSArray *_priorityObjectives;
  NSUInteger _updateDepth;
  BOOL _needsResolve;
}

- (void) enablePriorityLevels;

/* Defer objective optimization until a group of related changes is complete. */
- (void) beginUpdates;
- (void) endUpdates;
- (void) forgetUnusedVariable: (GSCSVariable *)variable;

- (void) addConstraint: (GSCSConstraint*)constraint;

- (void) addConstraints: (NSArray*)constraints;

/* The required constraints left out since the last call, because they
   conflicted with the ones already added. */
- (NSArray *) takeBrokenConstraints;

- (void) removeConstraint: (GSCSConstraint*)constraint;

- (void) removeConstraints: (NSArray*)constraints;

- (void) suggestEditVariable: (GSCSVariable*)variable equals: (CGFloat)value;

/* The strength applies when the variable is first edited. */
- (void) suggestEditVariable: (GSCSVariable*)variable
                      equals: (CGFloat)value
                    strength: (GSCSStrength*)strength;

- (GSCSSolution*) solve;

@end

#endif
