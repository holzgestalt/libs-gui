/* Implementation of class NSGridView
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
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

#import <Foundation/NSArray.h>
#import <Foundation/NSException.h>
#import "AppKit/NSGridView.h"
#import "AppKit/NSLayoutConstraint.h"
#import "GSFastEnumeration.h"

// Private interfaces...
@interface NSGridCell (Private)
- (void) _setOwningRow: (NSGridRow *)r;
- (void) _setOwningColumn: (NSGridColumn *)c;
- (void) _setHeadOfMergedCell: (NSGridCell *)head;
- (NSGridCell *) _headOfMergedCell;
@end

@interface NSGridView ()
- (void) _refreshCells;
- (void) _gridDidChange;
- (NSSize) _layoutPlacingViews: (BOOL)place;
@end

@interface NSGridView (Private)
- (NSArray *) _cellsForRowAtIndex: (NSUInteger)rowIndex;
- (NSArray *) _viewsForRowAtIndex: (NSUInteger)rowIndex;
- (NSArray *) _cellsForColumnAtIndex: (NSUInteger)columnIndex;
- (NSArray *) _viewsForColumnAtIndex: (NSUInteger)columnIndex;
@end

@implementation NSGridView (Private)
- (NSArray *) _cellsForRowAtIndex: (NSUInteger)rowIndex
{
  NSMutableArray *result = [NSMutableArray arrayWithCapacity: [_columns count]];
  NSGridRow *row = [_rows objectAtIndex: rowIndex];
  
  FOR_IN(NSGridCell*, c, _cells)
    {
      if ([c row] == row)
        {          
          [result addObject: c];
        }
    }
  END_FOR_IN(_cells);
  
  return result;
}

- (NSArray *) _viewsForRowAtIndex: (NSUInteger)rowIndex
{
  NSArray *cells = [self _cellsForRowAtIndex: rowIndex];
  NSMutableArray *result = [NSMutableArray arrayWithCapacity: [_columns count]];
  
  FOR_IN(NSGridCell*, c, cells)
    {
      NSView *v = [c contentView];
      if (c != nil)
        {
          [result addObject: v];
        }
      else
        {
          [result addObject: [NSGridCell emptyContentView]];
        }
    }
  END_FOR_IN(cells);

  return result;
}

- (NSArray *) _cellsForColumnAtIndex: (NSUInteger)columnIndex
{
  NSMutableArray *result = [NSMutableArray arrayWithCapacity: [_rows count]];
  NSGridColumn *col = [_columns objectAtIndex: columnIndex];

  FOR_IN(NSGridCell*, c, _cells)
    {
      if ([c column] == col)
        {          
          [result addObject: c];
        }
    }
  END_FOR_IN(_cells);
  
  return result;
}

- (NSArray *) _viewsForColumnAtIndex: (NSUInteger)columnIndex
{
  NSArray *cells = [self _cellsForColumnAtIndex: columnIndex];
  NSMutableArray *result = [NSMutableArray arrayWithCapacity: [_rows count]];
  
  FOR_IN(NSGridCell*, c, cells)
    {
      NSView *v = [c contentView];
      if (c != nil)
        {
          [result addObject: v];
        }
      else
        {
          [result addObject: [NSGridCell emptyContentView]];
        }
    }
  END_FOR_IN(cells);

  return result;
}
@end


// Private methods...
@implementation NSGridCell (Private)
- (void) _setOwningRow: (NSGridRow *)r
{
  _owningRow = r;
}

- (void) _setHeadOfMergedCell: (NSGridCell *)head
{
  ASSIGN(_mergeHead, (head == self) ? nil : head);
}

/* The cell whose content view a merged cell shows: its top leading cell. */
- (NSGridCell *) _headOfMergedCell
{
  return _mergeHead ? _mergeHead : self;
}

- (void) _setOwningColumn: (NSGridColumn *)c
{
  _owningColumn = c;
}
@end

@implementation NSGridView

+ (void) initialize
{
  if (self == [NSGridView class])
    {
      [self setVersion: 1];
    }
}

/* The size a cell's content view asks for: its required width or height
   constraint, else its intrinsic size.  A view without an intrinsic size
   keeps its frame's, unless the cell fills in that direction, where it
   asks for none: its frame then comes from the cell. */
static NSSize
contentSize(NSView *view, BOOL fillsX, BOOL fillsY)
{
  NSSize intrinsic = [view intrinsicContentSize];
  NSSize frame = [view frame].size;
  NSSize size;

  size.width = intrinsic.width != NSViewNoIntrinsicMetric ? intrinsic.width
    : (fillsX ? 0 : frame.width);
  size.height = intrinsic.height != NSViewNoIntrinsicMetric ? intrinsic.height
    : (fillsY ? 0 : frame.height);
  FOR_IN(NSLayoutConstraint*, c, [view constraints])
    {
      if ([c firstItem] == view && [c secondItem] == nil
          && [c relation] == NSLayoutRelationEqual
          && [c priority] >= NSLayoutPriorityRequired)
        {
          if ([c firstAttribute] == NSLayoutAttributeWidth)
            size.width = [c constant];
          else if ([c firstAttribute] == NSLayoutAttributeHeight)
            size.height = [c constant];
        }
    }
  END_FOR_IN([view constraints]);
  return NSMakeSize(MAX(0, size.width), MAX(0, size.height));
}

/* A view's first baseline from its top, or its bottom without one. */
static CGFloat
contentAscent(NSView *view, NSSize size)
{
  CGFloat ascent = [view firstBaselineOffsetFromTop];

  return (ascent > 0 && ascent <= size.height) ? ascent : size.height;
}

static BOOL
isEmptyContentView(NSView *view)
{
  return view == nil || view == [NSGridCell emptyContentView];
}

/* The span of the merged cell whose head is at column c, row r. */
- (NSRange) _columnSpanOfCellAtColumn: (NSUInteger)c row: (NSUInteger)r
{
  NSUInteger columns = [_columns count];
  NSGridCell *head = [self cellAtColumnIndex: c rowIndex: r];
  NSUInteger end = c + 1;

  while (end < columns
         && [[self cellAtColumnIndex: end rowIndex: r] _headOfMergedCell] == head)
    end++;
  return NSMakeRange(c, end - c);
}

- (NSRange) _rowSpanOfCellAtColumn: (NSUInteger)c row: (NSUInteger)r
{
  NSUInteger rows = [_rows count];
  NSGridCell *head = [self cellAtColumnIndex: c rowIndex: r];
  NSUInteger end = r + 1;

  while (end < rows
         && [[self cellAtColumnIndex: c rowIndex: end] _headOfMergedCell] == head)
    end++;
  return NSMakeRange(r, end - r);
}

static NSGridCellPlacement
cellXPlacement(NSGridView *grid, NSGridCell *cell)
{
  NSGridCellPlacement p = [cell xPlacement];

  if (p == NSGridCellPlacementInherited)
    p = [[cell column] xPlacement];
  if (p == NSGridCellPlacementInherited)
    p = [grid xPlacement];
  return p == NSGridCellPlacementInherited ? NSGridCellPlacementLeading : p;
}

static NSGridCellPlacement
cellYPlacement(NSGridView *grid, NSGridCell *cell)
{
  NSGridCellPlacement p = [cell yPlacement];

  if (p == NSGridCellPlacementInherited)
    p = [[cell row] yPlacement];
  if (p == NSGridCellPlacementInherited)
    p = [grid yPlacement];
  return p == NSGridCellPlacementInherited ? NSGridCellPlacementTop : p;
}

static NSGridRowAlignment
cellRowAlignment(NSGridView *grid, NSGridCell *cell)
{
  NSGridRowAlignment a = [cell rowAlignment];

  if (a == NSGridRowAlignmentInherited)
    a = [[cell row] rowAlignment];
  if (a == NSGridRowAlignmentInherited)
    a = [grid rowAlignment];
  return a == NSGridRowAlignmentInherited ? NSGridRowAlignmentNone : a;
}

/* Lays out the grid as AppKit does, in flipped coordinates: a column is
   as wide as its widest cell, or its width when set, and a row as tall as
   its tallest, or its height; a merged cell spans its columns and rows
   and leaves their sizes to the others.  Paddings lie around a column or
   row, spacing between them.  Cells with a baseline row alignment line
   up their first baselines.  With frames, the content views are placed in
   their cells; the grid's size is returned. */
- (NSSize) _layoutPlacingViews: (BOOL)place
{
  NSUInteger columns = [_columns count];
  NSUInteger rows = [_rows count];
  CGFloat *widths = calloc(columns + 1, sizeof(CGFloat));
  CGFloat *xs = calloc(columns + 1, sizeof(CGFloat));
  CGFloat *heights = calloc(rows + 1, sizeof(CGFloat));
  CGFloat *ascents = calloc(rows + 1, sizeof(CGFloat));
  CGFloat *ys = calloc(rows + 1, sizeof(CGFloat));
  NSUInteger r, c;
  CGFloat x = 0, y = 0;
  NSSize result;

  // Rows and columns being built are laid out once they are complete.
  if ([_cells count] != rows * columns)
    {
      free(widths);
      free(xs);
      free(heights);
      free(ascents);
      free(ys);
      return NSZeroSize;
    }

  for (r = 0; r < rows; r++)
    {
      NSGridRow *row = [_rows objectAtIndex: r];
      CGFloat descent = 0;

      for (c = 0; c < columns; c++)
        {
          NSGridCell *cell = [self cellAtColumnIndex: c rowIndex: r];
          NSView *view = [cell contentView];
          NSRange hSpan, vSpan;
          NSSize size;

          if ([cell _headOfMergedCell] != cell || isEmptyContentView(view))
            continue;
          hSpan = [self _columnSpanOfCellAtColumn: c row: r];
          vSpan = [self _rowSpanOfCellAtColumn: c row: r];
          size = contentSize(view,
            cellXPlacement(self, cell) == NSGridCellPlacementFill,
            cellYPlacement(self, cell) == NSGridCellPlacementFill);
          if (hSpan.length == 1 && ![[cell column] isHidden])
            widths[c] = MAX(widths[c], size.width);
          if (vSpan.length == 1 && ![row isHidden])
            {
              if (cellRowAlignment(self, cell) != NSGridRowAlignmentNone)
                {
                  CGFloat ascent = contentAscent(view, size);

                  ascents[r] = MAX(ascents[r], ascent);
                  descent = MAX(descent, size.height - ascent);
                }
              else
                heights[r] = MAX(heights[r], size.height);
            }
        }
      heights[r] = MAX(heights[r], ascents[r] + descent);
      if ([row height] > 0)
        heights[r] = [row height];
      if ([row isHidden])
        heights[r] = 0;
    }

  for (c = 0; c < columns; c++)
    {
      NSGridColumn *column = [_columns objectAtIndex: c];

      if ([column width] > 0)
        widths[c] = [column width];
      if ([column isHidden])
        {
          xs[c] = x;
          widths[c] = 0;
          continue;
        }
      if (c > 0)
        x += _columnSpacing;
      x += [column leadingPadding];
      xs[c] = x;
      x += widths[c] + [column trailingPadding];
    }
  for (r = 0; r < rows; r++)
    {
      NSGridRow *row = [_rows objectAtIndex: r];

      if ([row isHidden])
        {
          ys[r] = y;
          continue;
        }
      if (r > 0)
        y += _rowSpacing;
      y += [row topPadding];
      ys[r] = y;
      y += heights[r] + [row bottomPadding];
    }
  result = NSMakeSize(x, y);

  if (place)
    {
      for (r = 0; r < rows; r++)
        for (c = 0; c < columns; c++)
          {
            NSGridCell *cell = [self cellAtColumnIndex: c rowIndex: r];
            NSView *view = [cell contentView];
            NSGridCellPlacement xp, yp;
            NSRange hSpan, vSpan;
            NSRect area, frame;
            NSSize size;

            if ([cell _headOfMergedCell] != cell || isEmptyContentView(view))
              continue;
            hSpan = [self _columnSpanOfCellAtColumn: c row: r];
            vSpan = [self _rowSpanOfCellAtColumn: c row: r];
            area.origin = NSMakePoint(xs[c], ys[r]);
            area.size.width = xs[NSMaxRange(hSpan) - 1]
              + widths[NSMaxRange(hSpan) - 1] - xs[c];
            area.size.height = ys[NSMaxRange(vSpan) - 1]
              + heights[NSMaxRange(vSpan) - 1] - ys[r];
            xp = cellXPlacement(self, cell);
            yp = cellYPlacement(self, cell);
            size = contentSize(view, xp == NSGridCellPlacementFill,
                               yp == NSGridCellPlacementFill);
            frame.size = size;

            if (xp == NSGridCellPlacementFill)
              frame.size.width = area.size.width;
            if (xp == NSGridCellPlacementTrailing)
              frame.origin.x = NSMaxX(area) - size.width;
            else if (xp == NSGridCellPlacementCenter)
              frame.origin.x = NSMidX(area) - size.width / 2;
            else
              frame.origin.x = area.origin.x;

            if (vSpan.length == 1
                && cellRowAlignment(self, cell) != NSGridRowAlignmentNone)
              frame.origin.y = area.origin.y + ascents[r]
                - contentAscent(view, size);
            else if (yp == NSGridCellPlacementFill)
              {
                frame.origin.y = area.origin.y;
                frame.size.height = area.size.height;
              }
            else if (yp == NSGridCellPlacementBottom)
              frame.origin.y = NSMaxY(area) - size.height;
            else if (yp == NSGridCellPlacementCenter)
              frame.origin.y = NSMidY(area) - size.height / 2;
            else
              frame.origin.y = area.origin.y;

            [view setFrame: frame];
          }
    }

  free(widths);
  free(xs);
  free(heights);
  free(ascents);
  free(ys);
  return result;
}

/* Keeps the content views of the cells that show one as the grid's
   subviews, then lays them out. */
- (void) _refreshCells
{
  NSMutableArray *shown = [NSMutableArray array];
  NSArray *subviews;

  if ([_cells count] != [_rows count] * [_columns count])
    {
      return;
    }

  FOR_IN(NSGridCell*, cell, _cells)
    {
      NSView *view = [cell contentView];

      if ([cell _headOfMergedCell] == cell && !isEmptyContentView(view))
        {
          [shown addObject: view];
          if ([view superview] != self)
            [self addSubview: view];
        }
    }
  END_FOR_IN(_cells);
  subviews = AUTORELEASE([[self subviews] copy]);
  FOR_IN(NSView*, view, subviews)
    {
      if (![shown containsObject: view])
        [view removeFromSuperview];
    }
  END_FOR_IN(subviews);
  [self _gridDidChange];
}

- (void) _gridDidChange
{
  [self invalidateIntrinsicContentSize];
  [self setNeedsLayout: YES];
  [self _layoutPlacingViews: YES];
}

- (BOOL) isFlipped
{
  return YES;
}

- (NSSize) intrinsicContentSize
{
  return [self _layoutPlacingViews: NO];
}

- (void) layout
{
  [super layout];
  [self _layoutPlacingViews: YES];
}

- (instancetype) initWithFrame: (NSRect)frameRect
{
  self = [super initWithFrame: frameRect];

  if (self != nil)
    {
      _rows = [[NSMutableArray alloc] init];
      _columns = [[NSMutableArray alloc] init];
      _cells = [[NSMutableArray alloc] init];
      _xPlacement = NSGridCellPlacementLeading;
      _yPlacement = NSGridCellPlacementTop;
      _columnSpacing = 6.0;
      _rowSpacing = 6.0;
    }

  return self;
}

- (instancetype) initWithViews: (NSArray *)views // an array of arrays
{
  self = [self initWithFrame: NSZeroRect];
  if (self == nil)
    {
      return self;
    }
  
  NSUInteger columnCount = 0;
  NSUInteger c = 0;

  // As in AppKit, the grid has as many columns as its longest row, and a
  // shorter row, such as an empty one, gets empty cells for the rest.
  FOR_IN(NSArray*, row, views)
    {
      columnCount = MAX(columnCount, [row count]);
    }
  END_FOR_IN(views);
  for (c = 0; c < columnCount; c++)
    {
      NSGridColumn *gc = [[NSGridColumn alloc] init];

      [_columns addObject: gc];
      [gc setGridView: self];
      RELEASE(gc);
    }

  FOR_IN(NSArray*, row, views)
    {
      NSGridRow *gr = [[NSGridRow alloc] init];
      
      [gr setGridView: self];
      [_rows addObject: gr];
      RELEASE(gr);
      
      for (c = 0; c < columnCount; c++)
        {
          NSGridCell *cell = [[NSGridCell alloc] init];
          
          [cell _setOwningRow: gr];
          [cell _setOwningColumn: [_columns objectAtIndex: c]];
          if (c < [row count])
            {
              [cell setContentView: [row objectAtIndex: c]];
            }
          
          [_cells addObject: cell];
	  RELEASE(cell);
        }
    }
  END_FOR_IN(views);
  [self _refreshCells];

  return self;
}

+ (instancetype) gridViewWithNumberOfColumns: (NSInteger)columnCount rows: (NSInteger)rowCount
{
  NSUInteger r = 0;
  NSUInteger c = 0;
  NSMutableArray *rows = [NSMutableArray arrayWithCapacity: rowCount];
  
  for (r = 0; r < rowCount; r++)
    {
      NSMutableArray *col = [NSMutableArray arrayWithCapacity: columnCount];
      for (c = 0; c < columnCount; c++)
        {
          NSView *gv = [[NSView alloc] init];
          [col addObject: gv];
          RELEASE(gv);
        }
      [rows addObject: col];
    }

  return [self gridViewWithViews: rows];
}

+ (instancetype) gridViewWithViews: (NSArray *)views
{
  return AUTORELEASE([[self alloc] initWithViews: views]);
}

- (void) setFrameSize: (NSSize)size
{
  [super setFrameSize: size];
  [self _layoutPlacingViews: YES];
}

- (NSInteger) numberOfRows
{
  return [_rows count];
}

- (NSInteger) numberOfColumns
{
  return [_columns count];
}

- (NSGridRow *) rowAtIndex: (NSInteger)index
{
  return [_rows objectAtIndex: index];
}

- (NSInteger) indexOfRow: (NSGridRow *)row
{
  return [_rows indexOfObject: row];
}

- (NSGridColumn *) columnAtIndex: (NSInteger)index
{
  return [_columns objectAtIndex: index];
}

- (NSInteger) indexOfColumn: (NSGridColumn *)column
{
  return [_columns indexOfObject: column];
}

- (NSGridCell *) cellAtColumnIndex: (NSInteger)columnIndex rowIndex: (NSInteger)rowIndex
{
  NSUInteger idx = rowIndex * [self numberOfColumns] + columnIndex;
  return [_cells objectAtIndex: idx];
}

- (NSGridCell *) cellForView: (NSView*)view
{
  NSGridCell *result = nil;

  FOR_IN(NSGridCell*, c, _cells)
    {
      NSView *v = [c contentView];
      if (v == view)
        {
          result = c;
          break;
        }
    }
  END_FOR_IN(_cells);

  return result;
}

- (NSGridRow *) addRowWithViews: (NSArray *)views
{
  return [self insertRowAtIndex: [self numberOfRows]
                      withViews: views];
}

- (NSGridRow *) _insertRowAtIndex: (NSInteger)index withCells: (NSArray *)cells
{
  NSGridRow *gr = [[NSGridRow alloc] init];

  // Insert the row and release...
  [_rows insertObject: gr atIndex: index];
  [gr setGridView: self];
  RELEASE(gr);

  NSUInteger i = 0;
  NSUInteger pos = index * [self numberOfColumns];
  
  for(i = 0; i < [self numberOfColumns]; i++)
    {
      NSGridCell *c = nil;
      NSGridColumn *col = [_columns objectAtIndex: i];

      if (i >= [cells count])
        {
          c = AUTORELEASE([[NSGridCell alloc] init]);
        }
      else
        {
          c = [cells objectAtIndex: i];
        }
      
      [c _setOwningRow: gr];
      [c _setOwningColumn: col];
      [_cells insertObject: c
                   atIndex: pos + i];
    }
  
  // Refresh...
  [self _refreshCells];
  
  return gr;
}

- (NSGridRow *) insertRowAtIndex: (NSInteger)index withViews: (NSArray *)views
{
  NSMutableArray *cells = [NSMutableArray arrayWithCapacity: [views count]];
  FOR_IN(NSView*, v, views)
    {
      NSGridCell *c = [[NSGridCell alloc] init];

      [c setContentView: v];
      [cells addObject: c];

      RELEASE(c);
    }
  END_FOR_IN(views);
  return [self _insertRowAtIndex: index withCells: cells];
}

- (void) moveRowAtIndex: (NSInteger)fromIndex toIndex: (NSInteger)toIndex
{
  NSArray *cells = [self _cellsForRowAtIndex: fromIndex];
  [self removeRowAtIndex: fromIndex];
  [self _insertRowAtIndex: toIndex withCells: cells];
}

- (void) removeRowAtIndex: (NSInteger)index
{
  NSArray *objs = [self _cellsForRowAtIndex: index];

  [_rows removeObjectAtIndex: index];
  [_cells removeObjectsInArray: objs];

  [self _refreshCells];
}

- (NSGridColumn *) addColumnWithViews: (NSArray*)views
{
  return [self insertColumnAtIndex: [self numberOfColumns]
                         withViews: views];
}

- (NSGridColumn *) _insertColumnAtIndex: (NSInteger)index withCells: (NSArray *)cells
{
  NSGridColumn *gc = [[NSGridColumn alloc] init];

  // Insert the row and release...
  [_columns insertObject: gc atIndex: index];
  [gc setGridView: self];
  RELEASE(gc);

  NSUInteger i = 0;
  NSUInteger pos = index;
  
  for(i = 0; i < [self numberOfRows]; i++)
    {
      NSGridCell *c = nil;
      NSGridRow *row = [_rows objectAtIndex: i];

      if (i >= [cells count])
        {
          c = AUTORELEASE([[NSGridCell alloc] init]);
        }
      else
        {
          c = [cells objectAtIndex: i];
        }
      
      [c _setOwningRow: row];
      [c _setOwningColumn: gc];
      [_cells insertObject: c
                   atIndex: pos + i * [self numberOfColumns]];
    }
  
  // Refresh...
  [self _refreshCells];
  return gc;
}

- (NSGridColumn *) insertColumnAtIndex: (NSInteger)index withViews: (NSArray *)views
{
  NSMutableArray *cells = [NSMutableArray arrayWithCapacity: [views count]];
  FOR_IN(NSView*, v, views)
    {
      NSGridCell *c = [[NSGridCell alloc] init];

      [c setContentView: v];
      [cells addObject: c];
      RELEASE(c);
    }
  END_FOR_IN(views);
  return [self _insertColumnAtIndex: index withCells: cells];
}

- (void) moveColumnAtIndex: (NSInteger)fromIndex toIndex: (NSInteger)toIndex
{
  NSArray *cells = [self _cellsForColumnAtIndex: fromIndex];
  [self removeColumnAtIndex: fromIndex];
  [self _insertColumnAtIndex: toIndex withCells: cells];
}

- (void) removeColumnAtIndex: (NSInteger)index
{
  NSArray *objs = [self _cellsForColumnAtIndex: index];

  [_columns removeObjectAtIndex: index];
  [_cells removeObjectsInArray: objs];

  [self _refreshCells];
}

- (NSGridCellPlacement) xPlacement
{
  return _xPlacement;
}

- (void) setXPlacement: (NSGridCellPlacement)x
{
  _xPlacement = x;
  [self _gridDidChange];
}

- (NSGridCellPlacement) yPlacement
{
  return _yPlacement;
}

- (void) setYPlacement: (NSGridCellPlacement)y
{
  _yPlacement = y;
  [self _gridDidChange];
}

- (NSGridRowAlignment) rowAlignment
{
  return _rowAlignment;
}

- (void) setRowAlignment: (NSGridRowAlignment)a
{
  _rowAlignment = a;
  [self _gridDidChange];
}

- (CGFloat) rowSpacing
{
  return _rowSpacing;
}

- (void) setRowSpacing: (CGFloat)f
{
  _rowSpacing = f;
  [self _gridDidChange];
}

- (CGFloat) columnSpacing
{
  return _columnSpacing;
}

- (void) setColumnSpacing: (CGFloat)f
{
  _columnSpacing = f;
  [self _gridDidChange];
}
  
/* The merged cell shows its head's content view: the top leading cell's. */
- (void) mergeCellsInHorizontalRange: (NSRange)hRange verticalRange: (NSRange)vRange
{
  NSGridCell *head;
  NSUInteger r, c;

  if (hRange.length == 0 || vRange.length == 0
      || NSMaxRange(hRange) > [_columns count] || NSMaxRange(vRange) > [_rows count])
    {
      [NSException raise: NSRangeException
                  format: @"-[NSGridView %@] range out of bounds",
                   NSStringFromSelector(_cmd)];
    }
  head = [self cellAtColumnIndex: hRange.location rowIndex: vRange.location];
  for (r = vRange.location; r < NSMaxRange(vRange); r++)
    for (c = hRange.location; c < NSMaxRange(hRange); c++)
      [[self cellAtColumnIndex: c rowIndex: r] _setHeadOfMergedCell: head];
  [self _refreshCells];
}

// coding
- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  if ([coder allowsKeyedCoding])
    {
      [coder encodeInteger: _rowAlignment
                    forKey: @"NSGrid_alignment"];
      [coder encodeDouble: _columnSpacing
                   forKey: @"NSGrid_columnSpacing"];
      [coder encodeObject: _columns
                   forKey: @"NSGrid_columns"];
      [coder encodeDouble: _rowSpacing
                   forKey: @"NSGrid_rowSpacing"];
      [coder encodeObject: _rows
                   forKey: @"NSGrid_rows"];
      [coder encodeInteger: _xPlacement
                    forKey: @"NSGrid_xPlacement"];
      [coder encodeInteger: _yPlacement forKey: @"NSGrid_yPlacement"];
      [coder encodeObject: _cells
                   forKey: @"NSGrid_cells"];
    }
  else
    {
      [coder encodeValueOfObjCType: @encode(NSUInteger)
                                at: &_rowAlignment];
      [coder encodeObject: _columns];
      [coder encodeObject: _rows];
      [coder encodeObject: _cells];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_columnSpacing];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_rowSpacing];
      [coder encodeValueOfObjCType: @encode(NSUInteger)
                                at: &_xPlacement];
      [coder encodeValueOfObjCType: @encode(NSUInteger)
                                at: &_yPlacement];
    }
}

- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super initWithCoder: coder];
  if (self != nil)
    {
      if ([coder allowsKeyedCoding])
        {
          if ([coder containsValueForKey: @"NSGrid_alignment"])
            {
              _rowAlignment = (NSGridRowAlignment)[coder decodeIntegerForKey: @"NSGrid_alignment"];
            }
          if ([coder containsValueForKey: @"NSGrid_columns"])
            {
              ASSIGN(_columns, [coder decodeObjectForKey: @"NSGrid_columns"]);
            }
          if ([coder containsValueForKey: @"NSGrid_rows"])
            {
              ASSIGN(_rows, [coder decodeObjectForKey: @"NSGrid_rows"]);
            }
          if ([coder containsValueForKey: @"NSGrid_cells"])
            {
              ASSIGN(_cells, [coder decodeObjectForKey: @"NSGrid_cells"]);
            }
          if ([coder containsValueForKey: @"NSGrid_columnSpacing"])
            {
              _columnSpacing = [coder decodeFloatForKey: @"NSGrid_columnSpacing"];
            }
          if ([coder containsValueForKey: @"NSGrid_rowSpacing"])
            {
              _rowSpacing = [coder decodeFloatForKey: @"NSGrid_rowSpacing"];
            }
          if ([coder containsValueForKey: @"NSGrid_xPlacement"])
            {
              _xPlacement = [coder decodeIntegerForKey: @"NSGrid_xPlacement"];
            }
          if ([coder containsValueForKey: @"NSGrid_yPlacement"])
            {
              _yPlacement = [coder decodeIntegerForKey: @"NSGrid_yPlacement"];
            }
        }
      else
        {
          [coder decodeValueOfObjCType: @encode(NSUInteger)
                                    at: &_rowAlignment];
          ASSIGN(_columns, [coder decodeObject]);
          ASSIGN(_rows, [coder decodeObject]);
          ASSIGN(_cells, [coder decodeObject]);
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_columnSpacing];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_rowSpacing];
          [coder decodeValueOfObjCType: @encode(NSUInteger)
                                    at: &_xPlacement];
          [coder decodeValueOfObjCType: @encode(NSUInteger)
                                    at: &_yPlacement];
        }
    }
  
  [self _refreshCells];
  
  return self;
}

- (void) dealloc
{
  RELEASE(_columns);
  RELEASE(_rows);
  RELEASE(_cells);
  [super dealloc];
}

@end

/// Cell ///
@implementation NSGridCell

+ (void) initialize
{
  if (self == [NSGridCell class])
    {
      [self setVersion: 1];
    }
}

- (NSView *) contentView
{
  return _contentView;
}

- (void) setContentView: (NSView *)v
{
  ASSIGN(_contentView, v);
  [[_owningRow gridView] _refreshCells];
}

/* As in AppKit, one view that marks the cells left empty: the grid shows
   it nowhere. */
+ (NSView *) emptyContentView
{
  static NSView *empty = nil;

  if (empty == nil)
    {
      empty = [[NSView alloc] initWithFrame: NSZeroRect];
    }
  return empty;
}

// Weak references to row/column
- (NSGridRow *) row
{
  return _owningRow;
}

- (NSGridColumn *) column
{
  return _owningColumn;
}

// Placement
- (NSGridCellPlacement) xPlacement
{
  return _xPlacement;
}

- (void) setXPlacement: (NSGridCellPlacement)x
{
  _xPlacement = x;
  [[_owningRow gridView] _gridDidChange];
}

- (NSGridCellPlacement) yPlacement
{
  return _yPlacement;
}

- (void) setYPlacement: (NSGridCellPlacement)y
{
  _yPlacement = y;
  [[_owningRow gridView] _gridDidChange];
}

- (NSGridRowAlignment) rowAlignment
{
  return _rowAlignment;
}

- (void) setRowAlignment: (NSGridRowAlignment)a
{
  _rowAlignment = a;
  [[_owningRow gridView] _gridDidChange];
}

// Constraints
- (NSArray *) customPlacementConstraints
{
  return _customPlacementConstraints;
}

- (void) setCustomPlacementConstraints: (NSArray *)constraints
{
  ASSIGNCOPY(_customPlacementConstraints, constraints);
}

// coding
- (void) encodeWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      [coder encodeObject: _contentView
                   forKey: @"NSGrid_content"];
      [coder encodeObject: _mergeHead
                   forKey: @"NSGrid_mergeHead"];
      [coder encodeObject: _owningRow
                   forKey: @"NSGrid_owningRow"]; // weak
      [coder encodeObject: _owningColumn
                   forKey: @"NSGrid_owningColumn"]; // weak
      [coder encodeInteger: _xPlacement
                    forKey: @"NSGrid_xPlacement"];
      [coder encodeInteger: _yPlacement
                    forKey: @"NSGrid_yPlacement"];
      [coder encodeInteger: _rowAlignment
                    forKey: @"NSGrid_alignment"];
    }
  else
    {
      [coder encodeObject: [self contentView]];
      [coder encodeObject: _mergeHead];
      [coder encodeObject: _owningRow];
      [coder encodeObject: _owningColumn];
      [coder encodeObject: _customPlacementConstraints];
      [coder encodeValueOfObjCType:@encode(NSInteger)
                                at: &_xPlacement];
      [coder encodeValueOfObjCType:@encode(NSInteger)
                                at: &_yPlacement];
      [coder encodeValueOfObjCType:@encode(NSInteger)
                                at: &_rowAlignment];
    }
}

- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super init];
  if (self != nil)
    {
      if ([coder allowsKeyedCoding])
        {
          if ([coder containsValueForKey: @"NSGrid_content"])
            {
              [self setContentView: [coder decodeObjectForKey: @"NSGrid_content"]];
            }
          if ([coder containsValueForKey: @"NSGrid_mergeHead"])
            {
              ASSIGN(_mergeHead, [coder decodeObjectForKey: @"NSGrid_mergeHead"]);
            }
          if ([coder containsValueForKey: @"NSGrid_owningRow"])
            {
              _owningRow = [coder decodeObjectForKey: @"NSGrid_owningRow"]; // weak
            }
          if ([coder containsValueForKey: @"NSGrid_owningColumn"])
            {
              _owningColumn = [coder decodeObjectForKey: @"NSGrid_owningColumn"]; // weak
            }
          if ([coder containsValueForKey: @"NSGrid_xPlacement"])
            {
              _xPlacement = [coder decodeIntegerForKey: @"NSGrid_xPlacement"];
            }      
          if ([coder containsValueForKey: @"NSGrid_yPlacement"])
            {
              _yPlacement = [coder decodeIntegerForKey: @"NSGrid_yPlacement"];
            }  
          if ([coder containsValueForKey: @"NSGrid_alignment"])
            {
              _rowAlignment = [coder decodeIntegerForKey: @"NSGrid_alignment"];
            }      
        }
      else
        {
          [self setContentView: [coder decodeObject]];
          ASSIGN(_mergeHead, [coder decodeObject]);
          _owningRow = [coder decodeObject]; // weak
          _owningColumn = [coder decodeObject]; // weak
          ASSIGN(_customPlacementConstraints, [coder decodeObject]);
          [coder decodeValueOfObjCType: @encode(NSInteger)
                                    at: &_xPlacement];
          [coder decodeValueOfObjCType:@encode(NSInteger)
                                    at: &_yPlacement];
          [coder decodeValueOfObjCType:@encode(NSInteger)
                                    at: &_rowAlignment];
        }
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_contentView);
  RELEASE(_mergeHead);
  [super dealloc];
}

@end

/// Column ///
@implementation NSGridColumn

+ (void) initialize
{
  if (self == [NSGridColumn class])
    {
      [self setVersion: 1];
    }
}

- (void) setGridView: (NSGridView *)gv
{
  _gridView = gv;
}

- (NSGridView *) gridView
{
  return _gridView;
}

- (NSInteger) numberOfCells
{
  // The number of cells in a column = # of rows
  return [_gridView numberOfRows];
}

- (NSGridCell *) cellAtIndex: (NSInteger)index
{
  NSUInteger ci = [_gridView indexOfColumn: self];
  // First we get the columnIndex (ci) then we get the member of that column
  // referred to by index.  The method called here gets the correct cell out of
  // the _cells array in the containing NSGridView.
  return [_gridView cellAtColumnIndex: ci
                             rowIndex: index];
}

- (NSGridCellPlacement) xPlacement
{
  return _xPlacement;
}

- (void) setXPlacement: (NSGridCellPlacement)x
{
  _xPlacement = x;
  [_gridView _gridDidChange];
}

- (CGFloat) width
{
  return _width;
}

- (void) setWidth: (CGFloat)f
{
  _width = f;
  [_gridView _gridDidChange];
}

- (CGFloat) leadingPadding
{
  return _leadingPadding;
}

- (void) setLeadingPadding: (CGFloat)f
{
  _leadingPadding = f;
  [_gridView _gridDidChange];
}

- (CGFloat) trailingPadding
{
  return _trailingPadding;
}

- (void) setTrailingPadding: (CGFloat)f
{
  _trailingPadding = f;
  [_gridView _gridDidChange];
}

- (BOOL) isHidden
{
  return _isHidden;
}

- (void) mergeCellsInRange: (NSRange)range
{
  NSUInteger ci = [_gridView indexOfColumn: self];
  NSRange hRange = NSMakeRange(ci, 1);
  [_gridView mergeCellsInHorizontalRange: hRange
                           verticalRange: range];
}

// coding
- (void) encodeWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      [coder encodeBool: _isHidden
                 forKey: @"NSGrid_hidden"];
      [coder encodeFloat: _leadingPadding
                  forKey: @"NSGrid_leadingPadding"];
      [coder encodeObject: _gridView
                   forKey: @"NSGrid_owningGrid"]; // weak
      [coder encodeFloat: _trailingPadding
                  forKey: @"NSGrid_trailingPadding"];
      [coder encodeFloat: _width
                  forKey: @"NSGrid_width"];
      [coder encodeInteger: _xPlacement
                    forKey: @"NSGrid_xPlacement"];
    }
  else
    {
      [coder encodeValueOfObjCType: @encode(BOOL)
                                at: &_isHidden];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_leadingPadding];
      [coder encodeObject: _gridView];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_trailingPadding];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_width];
      [coder encodeValueOfObjCType: @encode(NSInteger)
                                at: &_xPlacement];
    }
}

- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super init];
  if (self != nil)
    {
      if ([coder allowsKeyedCoding])
        {
          if ([coder containsValueForKey: @"NSGrid_hidden"])
            {
              _isHidden = [coder decodeBoolForKey: @"NSGrid_hidden"];
            }
          if ([coder containsValueForKey: @"NSGrid_leadingPadding"])
            {
              _leadingPadding = [coder decodeFloatForKey: @"NSGrid_leadingPadding"];
            }
          if ([coder containsValueForKey: @"NSGrid_owningGrid"])
            {
              _gridView = [coder decodeObjectForKey: @"NSGrid_owningGrid"]; // weak
            }
          if ([coder containsValueForKey: @"NSGrid_trailingPadding"])
            {
              _trailingPadding = [coder decodeFloatForKey: @"NSGrid_trailingPadding"];
            }
          if ([coder containsValueForKey: @"NSGrid_width"])
            {
              _width = [coder decodeFloatForKey: @"NSGrid_width"];
            }
          if ([coder containsValueForKey: @"NSGrid_xPlacement"])
            {
              _xPlacement = [coder decodeIntegerForKey: @"NSGrid_xPlacement"];
            }      
        }
      else
        {
          [coder decodeValueOfObjCType: @encode(BOOL)
                                    at: &_isHidden];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_leadingPadding];
          _gridView = [coder decodeObject]; 
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_trailingPadding];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_width];
          [coder decodeValueOfObjCType: @encode(NSInteger)
                                    at: &_xPlacement];
        }
    }
  return self;
}

@end

/// Row ///
@implementation NSGridRow

+ (void) initialize
{
  if (self == [NSGridRow class])
    {
      [self setVersion: 1];
    }
}

- (void) setGridView: (NSGridView *)gridView
{
  _gridView = gridView; // weak reference...
}

- (NSGridView *) gridView
{
  return _gridView;
}

- (NSInteger) numberOfCells
{
  // The number of cells in a row = # of columns
  return [_gridView numberOfColumns];
}

- (NSGridCell *) cellAtIndex: (NSInteger)index
{
  NSUInteger ri = [_gridView indexOfRow: self];
  // First we get the rowIndex (ri) then we get the member of that row
  // referred to by index.  The method called here gets the correct cell out of
  // the _cells array in the containing NSGridView.
  return [_gridView cellAtColumnIndex: index 
                             rowIndex: ri];
}

- (NSGridCellPlacement) yPlacement
{
  return _yPlacement;
}

- (void) setYPlacement: (NSGridCellPlacement)y
{
  _yPlacement = y;
  [_gridView _gridDidChange];
}

- (CGFloat) height
{
  return _height;
}

- (void) setHeight: (CGFloat)f
{
  _height = f;
  [_gridView _gridDidChange];
}

- (CGFloat) topPadding
{
  return _topPadding;
}

- (void) setTopPadding: (CGFloat)f
{
  _topPadding = f;
  [_gridView _gridDidChange];
}

- (CGFloat) bottomPadding
{
  return _bottomPadding;
}

- (void) setBottomPadding: (CGFloat)f
{
  _bottomPadding = f;
  [_gridView _gridDidChange];
}

- (NSGridRowAlignment) rowAlignment
{
  return _rowAlignment;
}

- (void) setRowAlignment: (NSGridRowAlignment)alignment
{
  _rowAlignment = alignment;
  [_gridView _gridDidChange];
}

- (BOOL) isHidden
{
  return _isHidden;
}

- (void) setHidden: (BOOL)flag
{
  _isHidden = flag;
  [_gridView _gridDidChange];
}

- (void) mergeCellsInRange: (NSRange)range
{
  
  NSUInteger ri = [_gridView indexOfRow: self];
  NSRange vRange = NSMakeRange(ri, 1);
  [_gridView mergeCellsInHorizontalRange: range
                           verticalRange: vRange];
}

// coding
- (void) encodeWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      [coder encodeBool: _isHidden forKey: @"NSGrid_hidden"];
      [coder encodeFloat: _bottomPadding forKey: @"NSGrid_bottomPadding"];
      [coder encodeObject: _gridView forKey: @"NSGrid_owningGrid"];
      [coder encodeFloat: _topPadding forKey: @"NSGrid_topPadding"];
      [coder encodeFloat: _height forKey: @"NSGrid_height"];
      [coder encodeFloat: _yPlacement forKey: @"NSGrid_yPlacement"];
    }
  else
    {
      [coder encodeValueOfObjCType: @encode(BOOL)
                                at: &_isHidden];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_bottomPadding];
      [coder encodeObject: _gridView];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_topPadding];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_height];
      [coder encodeValueOfObjCType: @encode(NSInteger)
                                at: &_yPlacement];
    }
}

- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super init];
  if (self != nil)
    {
      if ([coder allowsKeyedCoding])
        {
          if ([coder containsValueForKey: @"NSGrid_hidden"])
            {
              _isHidden = [coder decodeBoolForKey: @"NSGrid_hidden"];
            }
          if ([coder containsValueForKey: @"NSGrid_bottomPadding"])
            {
              _bottomPadding = [coder decodeFloatForKey: @"NSGrid_bottomPadding"];
            }
          if ([coder containsValueForKey: @"NSGrid_owningGrid"])
            {
              _gridView = [coder decodeObjectForKey: @"NSGrid_owningGrid"];
            }
          if ([coder containsValueForKey: @"NSGrid_topPadding"])
            {
              _topPadding = [coder decodeFloatForKey: @"NSGrid_topPadding"];
            }
          if ([coder containsValueForKey: @"NSGrid_height"])
            {
              _height = [coder decodeFloatForKey: @"NSGrid_height"];
            }
          if ([coder containsValueForKey: @"NSGrid_yPlacement"])
            {
              _yPlacement = [coder decodeFloatForKey: @"NSGrid_yPlacement"];
            }
        }
      else
        {
          [coder decodeValueOfObjCType: @encode(BOOL)
                                    at: &_isHidden];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_bottomPadding];
          _gridView = [coder decodeObject]; 
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_topPadding];
          [coder decodeValueOfObjCType: @encode(CGFloat)
                                    at: &_height];
          [coder decodeValueOfObjCType: @encode(NSInteger)
                                    at: &_yPlacement];
        }
    }
  return self;
}

@end
