/* Document tab drawing shared by the Default theme and Cocoa GSTabBar. */

- (CGFloat) tabBarHeight
{
  return 32;
}

- (CGFloat) tabBarMargin
{
  return 10;
}

- (CGFloat) tabBarItemSpacing
{
  return 4;
}

- (CGFloat) tabBarAddButtonWidth
{
  return 28;
}

- (NSRect) tabBarCloseButtonRectForItemRect: (NSRect)itemRect
                                     inView: (GSTabBar *)bar
{
  return NSMakeRect(NSMinX(itemRect) + 8, floor(NSMidY(itemRect) - 8), 16, 16);
}

- (void) drawTabBarBackgroundInRect: (NSRect)rect
                             inView: (GSTabBar *)bar
{
  NSUInteger count = [bar numberOfItems];
  NSUInteger i;
  NSInteger selected = [bar indexOfSelectedItem];
  CGFloat margin = [self tabBarMargin];
  CGFloat spacing = [self tabBarItemSpacing];
  CGFloat left = NSMinX(rect) + margin;
  CGFloat right = NSMaxX(rect) - margin;
  NSRect track;

  [[NSColor windowBackgroundColor] set];
  NSRectFill(rect);
  if (count == 0)
    {
      return;
    }
  if ([bar showsAddButton])
    {
      right -= [self tabBarAddButtonWidth] + spacing;
    }
  right = MIN(right, NSMaxX([bar rectForItemAtIndex: count - 1]) + 2);
  track = NSMakeRect(left - 2, NSMinY(rect) + 2,
                     MAX(0, right - left + 2), NSHeight(rect) - 4);
  if (NSIsEmptyRect(track))
    {
      return;
    }
  MacRound(track, NSHeight(track) / 2, [[NSColor labelColor] colorWithAlphaComponent:0.08], nil);

  for (i = 1; i < count; i++)
    {
      NSRect tab = [bar rectForItemAtIndex: i];
      CGFloat x = NSMinX(tab) - spacing / 2;

      if (x > left + 8 && x < right - 8
          && (NSInteger)i != selected && (NSInteger)i - 1 != selected)
        {
          MacLine(NSMakePoint(x, NSMidY(track) - 6), NSMakePoint(x, NSMidY(track) + 6),
                  [[NSColor labelColor] colorWithAlphaComponent:0.16], 1);
        }
    }
}

- (void) drawTabBarItem: (GSTabBarItem *)item
                 inRect: (NSRect)itemRect
                  state: (GSTabBarItemState)state
                 inView: (GSTabBar *)bar
{
  BOOL     selected = (state & GSTabBarItemSelected) != 0;
  BOOL     showsClose = (state & GSTabBarItemShowsClose) != 0;
  BOOL     reserved = [item isClosable] || [item isEdited];
  NSRect   close = [self tabBarCloseButtonRectForItemRect: itemRect inView: bar];
  NSRect   body = NSInsetRect(itemRect, 0, 4);
  NSImage *image = [item image];
  NSColor *textColor = (state & GSTabBarItemDisabled) ? [NSColor disabledControlTextColor]
    : selected ? [NSColor labelColor] : [NSColor secondaryLabelColor];
  NSMutableParagraphStyle *style;
  NSDictionary *attributes;
  CGFloat  start = reserved ? NSMaxX(close) - NSMinX(itemRect) + 4 : 10;
  NSRect   content = NSMakeRect(NSMinX(itemRect) + start, NSMinY(itemRect),
                                NSWidth(itemRect) - start - 10, NSHeight(itemRect));
  NSSize   textSize;
  CGFloat  width;
  CGFloat  x;

  if (selected)
    {
      MacRound(body, NSHeight(body) / 2,
               (state & GSTabBarItemPressed) ? [NSColor windowBackgroundColor]
                                            : [NSColor controlBackgroundColor],
               [[NSColor labelColor] colorWithAlphaComponent:0.14]);
    }
  else if (state & (GSTabBarItemHovered | GSTabBarItemPressed))
    {
      MacRound(body, NSHeight(body) / 2, [[NSColor labelColor] colorWithAlphaComponent:
               (state & GSTabBarItemPressed) ? 0.13 : 0.07], nil);
    }

  style = [[[NSParagraphStyle defaultParagraphStyle] mutableCopy] autorelease];
  [style setLineBreakMode: NSLineBreakByTruncatingTail];
  attributes = [NSDictionary dictionaryWithObjectsAndKeys:
    [NSFont systemFontOfSize: 0], NSFontAttributeName,
    textColor, NSForegroundColorAttributeName,
    style, NSParagraphStyleAttributeName, nil];
  textSize = [[item title] sizeWithAttributes: attributes];
  width = MAX(0, MIN(NSWidth(content), textSize.width + (image ? 20 : 0)));
  x = floor(NSMidX(content) - width / 2);
  if (image != nil && width >= 20)
    {
      [image drawInRect: NSMakeRect(x, floor(NSMidY(itemRect) - 8), 16, 16)
               fromRect: NSZeroRect
              operation: NSCompositingOperationSourceOver
               fraction: 1.0
         respectFlipped: YES
                  hints: nil];
      x += 20;
      width -= 20;
    }
  if (width > 0)
    {
      [[item title] drawInRect: NSMakeRect(x, floor(NSMidY(itemRect) - textSize.height / 2),
                                           width, textSize.height)
                withAttributes: attributes];
    }

  if (showsClose || [item isEdited])
    {
      BOOL dot = [item isEdited] && !(state & GSTabBarItemCloseHovered);

      if (showsClose && (state & (GSTabBarItemCloseHovered | GSTabBarItemClosePressed)))
        {
          MacRound(close, 4, [[NSColor labelColor] colorWithAlphaComponent:
                   (state & GSTabBarItemClosePressed) ? 0.20 : 0.12], nil);
        }
      if (dot || !showsClose)
        {
          [textColor set];
          [[NSBezierPath bezierPathWithOvalInRect:
            NSMakeRect(NSMidX(close) - 3.5, NSMidY(close) - 3.5, 7, 7)] fill];
        }
      else
        {
          NSRect r = NSInsetRect(close, 4.5, 4.5);

          MacLine(NSMakePoint(NSMinX(r), NSMinY(r)), NSMakePoint(NSMaxX(r), NSMaxY(r)),
                  textColor, 1.5);
          MacLine(NSMakePoint(NSMinX(r), NSMaxY(r)), NSMakePoint(NSMaxX(r), NSMinY(r)),
                  textColor, 1.5);
        }
    }
}

- (void) drawTabBarAddButtonInRect: (NSRect)rect
                       highlighted: (BOOL)highlighted
                            inView: (GSTabBar *)bar
{
  NSRect  mark = NSMakeRect(floor(NSMidX(rect)) - 5, floor(NSMidY(rect)) - 5, 10, 10);

  NSColor *labelColor = [NSColor labelColor];

  MacRound(NSInsetRect(rect, 1, 3), 13,
           highlighted ? [[NSColor labelColor] colorWithAlphaComponent:0.16]
                       : [NSColor controlBackgroundColor],
           [labelColor colorWithAlphaComponent:0.14]);
  MacLine(NSMakePoint(NSMidX(mark), NSMinY(mark)), NSMakePoint(NSMidX(mark), NSMaxY(mark)),
          labelColor, 1.5);
  MacLine(NSMakePoint(NSMinX(mark), NSMidY(mark)), NSMakePoint(NSMaxX(mark), NSMidY(mark)),
          labelColor, 1.5);
}
