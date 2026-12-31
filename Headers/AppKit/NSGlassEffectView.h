/*
   NSGlassEffectView.h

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

#ifndef _GNUstep_H_NSGlassEffectView
#define _GNUstep_H_NSGlassEffectView

#import <AppKit/NSView.h>
#import <AppKit/AppKitDefines.h>

@class NSColor;

/* GNUstep has no glass material: both views lay their content view out
   over their whole bounds and draw nothing themselves, so that code
   written for macOS 26 shows its content. */

typedef NS_ENUM(NSInteger, NSGlassEffectViewStyle)
{
  NSGlassEffectViewStyleRegular = 0,
  NSGlassEffectViewStyleClear = 1
};

APPKIT_EXPORT_CLASS
@interface NSGlassEffectView : NSView
{
  NSView *_contentView;
  CGFloat _cornerRadius;
  NSColor *_tintColor;
  NSGlassEffectViewStyle _style;
}

/** Returns the view shown in the glass. */
- (NSView *) contentView;

/** Sets the view shown in the glass, which fills the receiver's bounds. */
- (void) setContentView: (NSView *)view;

- (CGFloat) cornerRadius;
- (void) setCornerRadius: (CGFloat)radius;

- (NSColor *) tintColor;
- (void) setTintColor: (NSColor *)color;

- (NSGlassEffectViewStyle) style;
- (void) setStyle: (NSGlassEffectViewStyle)style;
@end

APPKIT_EXPORT_CLASS
@interface NSGlassEffectContainerView : NSView
{
  NSView *_contentView;
  CGFloat _spacing;
}

/** Returns the view that holds the glass views of the container. */
- (NSView *) contentView;

/** Sets the view that holds the glass views of the container, which
 * fills the receiver's bounds. */
- (void) setContentView: (NSView *)view;

/** Returns the distance at which glass views of the container merge. */
- (CGFloat) spacing;
- (void) setSpacing: (CGFloat)spacing;
@end

#endif /* _GNUstep_H_NSGlassEffectView */
