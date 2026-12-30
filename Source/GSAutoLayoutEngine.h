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

#import <Foundation/Foundation.h>
#import "AppKit/NSLayoutConstraint.h"
#import "GSCassowarySolver.h"

@class NSView;
@class NSLayoutConstraint;

#ifndef _GS_AUTO_LAYOUT_ENGINE_H
#define _GS_AUTO_LAYOUT_ENGINE_H

/* Set when the first layout engine is created.  It stays set for the life of
   the process, so a view path that only matters once constraints are in use
   can test it before doing any further work. */
extern BOOL GSAutoLayoutEngineExists;

/* Counts changes to anything a layout pass reads: view frames and bounds,
   the view tree, hidden views, constraints, priorities and intrinsic content
   sizes.  -[NSWindow layoutIfNeeded] skips the pass when the count is the one
   the window's last pass started from. */
extern NSUInteger GSLayoutGeneration;
#define GSInvalidateLayout() (GSLayoutGeneration++)

@class NSView;

/* Whether the engine takes a view's frame as given instead of solving it:
   a view that translates its autoresizing mask, or a pane of a split view,
   whose frame the split view sets (AppKit pins panes to it with internal
   constraints). */
BOOL GSLayoutEngineImportsFrameOfView(NSView *view);

@interface GSAutoLayoutEngine : NSObject
{
   GSCassowarySolver *_solver;
   NSMapTable *_variablesByKey;
   NSMutableArray *_solverConstraints;
   NSMapTable *_constraintsByAutoLayoutConstaintHash;
   NSMapTable *_layoutConstraintsBySolverConstraint;
   NSMutableArray *_trackedViews;
   NSMapTable *_viewIndexByViewHash;
   NSMutableDictionary *_viewAlignmentRectByViewIndex;
   NSMutableDictionary *_constraintsByViewIndex;
   NSMapTable *_internalConstraintsByViewIndex;
   NSMapTable *_supportingConstraintsByConstraint;
   int _viewCounter;
   NSView *_contentView;
   NSLayoutConstraint *_contentWidthConstraint;
   NSLayoutConstraint *_contentHeightConstraint;
   NSArray *_contentConstraints;
   NSMapTable *_frameConstraintsByView;
   NSMapTable *_intrinsicConstraintsByView;
   BOOL _preparingLayout;
   /* While _batchDepth is above zero the solver constraints produced by a
      group of layout constraints collect here, to be added or removed in one
      call.  A group is either all additions or all removals. */
   NSMutableArray *_batchedSolverConstraints;
   int _batchDepth;
   NSUInteger _updateDepth;
   NSUInteger _layoutGeneration;
   BOOL _hasLayoutGeneration;
   /* The root is an island, whose size its native peer sets, not a window's
      content view, whose window may grow to fit. */
   BOOL _island;
   NSSize _islandSize;
   BOOL _measuringIsland;
}

- (instancetype) initWithSolver: (GSCassowarySolver*)solver;

- (void) addConstraint: (NSLayoutConstraint *)constraint;

- (void) addConstraints: (NSArray *)constraints;

- (void) removeConstraint: (NSLayoutConstraint *)constraint;

- (void) removeConstraints: (NSArray *)constraints;

- (NSRect) alignmentRectForView: (NSView *)view;
- (BOOL) hasLayoutForView: (NSView *)view;
/* The size last imported from a frame-managed view (one that translates its
   autoresizing mask), or NO if none was imported. */
- (BOOL) importedFrameSize: (NSSize *)size forView: (NSView *)view;
- (void) prepareForLayout;
- (void) beginUpdates;
- (void) endUpdates;
- (void) forgetDetachedView: (NSView *)view;

- (NSArray *) constraintsForView: (NSView *)view;

- (void) pinContentView: (NSView *)contentView;

/* Pins an island (see GSLayoutNativeIsland()) as the root, at its own size. */
- (void) pinIslandView: (NSView *)view;

- (BOOL) updateContentViewSize;

/* YES once a pass has run since the last change to the layout's inputs. */
- (BOOL) isLayoutCurrent;
/* Records the GSLayoutGeneration a finished pass started from. */
- (void) setLayoutGeneration: (NSUInteger)generation;

@end

/* YES inside an island, including one whose frames need no solver. */
BOOL GSNativeIslandEngineForView(NSView *view, GSAutoLayoutEngine **engine);
/* A change inside an island must reach it even when the window's layout
   stops at its native content view. */
void GSInvalidateNativeIsland(NSView *view, BOOL measure);
/* The smallest size of a view that its constraints, and those of the views
   in it, allow: -fittingSize. NO when it holds no constraints. */
BOOL GSFittingSizeForView(NSView *view, NSSize *size);

#endif
