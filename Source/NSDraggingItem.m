/* Implementation of class NSDraggingImageComponent

   Copyright (C) 2026 Free Software Foundation, Inc.

   Author: Todd White <todd.white@thalion.global>
   Date: July 2026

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

#import "config.h"
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import "AppKit/NSDraggingItem.h"
#import "AppKit/NSPasteboard.h"

@implementation NSDraggingImageComponent

+ (instancetype) draggingImageComponentWithKey: (NSDraggingImageComponentKey)key
{
  return AUTORELEASE([[self alloc] initWithKey: key]);
}

- (instancetype) initWithKey: (NSDraggingImageComponentKey)key
{
  self = [super init];
  if (self != nil)
    {
      ASSIGNCOPY(_key, key);
    }
  return self;
}

- (void) dealloc
{
  DESTROY(_key);
  DESTROY(_contents);
  [super dealloc];
}

- (NSDraggingImageComponentKey) key
{
  return _key;
}

- (void) setKey: (NSDraggingImageComponentKey)key
{
  ASSIGNCOPY(_key, key);
}

- (id) contents
{
  return _contents;
}

- (void) setContents: (id)contents
{
  ASSIGN(_contents, contents);
}

- (NSRect) frame
{
  return _frame;
}

- (void) setFrame: (NSRect)frame
{
  _frame = frame;
}

@end

@implementation NSDraggingItem

- (instancetype) initWithPasteboardWriter: (id<NSPasteboardWriting>)writer
{
  self = [super init];
  if (self != nil)
    {
      _item = RETAIN(writer);
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_item);
  RELEASE(_imageComponents);
  if (_imageComponentsProvider != NULL)
    {
      Block_release(_imageComponentsProvider);
    }
  [super dealloc];
}

- (id) item
{
  return _item;
}

- (NSRect) draggingFrame
{
  return _draggingFrame;
}

- (void) setDraggingFrame: (NSRect)frame
{
  _draggingFrame = frame;
}

- (GSDraggingImageComponentsProvider) imageComponentsProvider
{
  return _imageComponentsProvider;
}

- (void) setImageComponentsProvider: (GSDraggingImageComponentsProvider)provider
{
  if (provider != _imageComponentsProvider)
    {
      GSDraggingImageComponentsProvider old = _imageComponentsProvider;

      _imageComponentsProvider = provider == NULL ? NULL : Block_copy(provider);
      if (old != NULL)
        {
          Block_release(old);
        }
    }
  DESTROY(_imageComponents);
}

- (void) setDraggingFrame: (NSRect)frame contents: (id)contents
{
  _draggingFrame = frame;
  if (contents == nil)
    {
      [self setImageComponentsProvider: NULL];
    }
  else
    {
      NSDraggingImageComponent *component = [NSDraggingImageComponent
        draggingImageComponentWithKey: NSDraggingImageComponentIconKey];
      NSArray *components;

      [component setFrame: NSMakeRect(0, 0, frame.size.width, frame.size.height)];
      [component setContents: contents];
      components = [NSArray arrayWithObject: component];
#if __has_feature(blocks)
      [self setImageComponentsProvider: ^{ return components; }];
#endif
      ASSIGN(_imageComponents, components);
    }
}

- (NSArray *) imageComponents
{
  NSMutableArray *copies;

  if (_imageComponents == nil && _imageComponentsProvider != NULL)
    {
      ASSIGNCOPY(_imageComponents,
        CALL_BLOCK_RET_NO_ARGS(_imageComponentsProvider, NSArray *));
    }
  if (_imageComponents == nil)
    {
      return nil;
    }

  copies = [NSMutableArray arrayWithCapacity: [_imageComponents count]];
  for (NSDraggingImageComponent *component in _imageComponents)
    {
      NSDraggingImageComponent *copy = [NSDraggingImageComponent
        draggingImageComponentWithKey: [component key]];

      [copy setFrame: [component frame]];
      [copy setContents: [component contents]];
      [copies addObject: copy];
    }
  return AUTORELEASE([copies copy]);
}

@end
