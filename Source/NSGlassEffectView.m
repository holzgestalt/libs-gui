/*
   NSGlassEffectView.m

   Views that show their content in a glass material (macOS 26)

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

#import <Foundation/NSArray.h>
#import "AppKit/NSColor.h"
#import "AppKit/NSGlassEffectView.h"
#import "AppKit/NSLayoutAnchor.h"
#import "AppKit/NSLayoutConstraint.h"

/* Replaces the content view of container with view, laid out over the
   container's bounds: by its autoresizing mask, or by constraints when it
   doesn't translate one. */
static void
GSSetGlassContentView (NSView *container, NSView **slot, NSView *view)
{
  if (view == *slot)
    return;

  if (*slot != nil && [*slot superview] == container)
    [*slot removeFromSuperview];
  ASSIGN(*slot, view);
  if (view == nil)
    return;

  [view setFrame: [container bounds]];
  [view setAutoresizingMask: NSViewWidthSizable | NSViewHeightSizable];
  [container addSubview: view];
  if (![view translatesAutoresizingMaskIntoConstraints])
    {
      [NSLayoutConstraint activateConstraints:
        [NSArray arrayWithObjects:
          [[view leadingAnchor] constraintEqualToAnchor:
            [container leadingAnchor]],
          [[view trailingAnchor] constraintEqualToAnchor:
            [container trailingAnchor]],
          [[view topAnchor] constraintEqualToAnchor: [container topAnchor]],
          [[view bottomAnchor] constraintEqualToAnchor:
            [container bottomAnchor]],
          nil]];
    }
}

@implementation NSGlassEffectView

- (void) dealloc
{
  RELEASE(_contentView);
  RELEASE(_tintColor);
  [super dealloc];
}

- (NSView *) contentView
{
  return _contentView;
}

- (void) setContentView: (NSView *)view
{
  GSSetGlassContentView (self, &_contentView, view);
}

- (CGFloat) cornerRadius
{
  return _cornerRadius;
}

- (void) setCornerRadius: (CGFloat)radius
{
  _cornerRadius = radius;
}

- (NSColor *) tintColor
{
  return _tintColor;
}

- (void) setTintColor: (NSColor *)color
{
  ASSIGNCOPY(_tintColor, color);
}

- (NSGlassEffectViewStyle) style
{
  return _style;
}

- (void) setStyle: (NSGlassEffectViewStyle)style
{
  _style = style;
}

@end

@implementation NSGlassEffectContainerView

- (void) dealloc
{
  RELEASE(_contentView);
  [super dealloc];
}

- (NSView *) contentView
{
  return _contentView;
}

- (void) setContentView: (NSView *)view
{
  GSSetGlassContentView (self, &_contentView, view);
}

- (CGFloat) spacing
{
  return _spacing;
}

- (void) setSpacing: (CGFloat)spacing
{
  _spacing = spacing;
}

@end
