/* Implementation of class NSTextInputContext
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: 02-08-2020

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
#import <Foundation/NSString.h>
#import "AppKit/NSApplication.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSTextInputContext.h"
#import "AppKit/NSView.h"
#import "AppKit/NSWindow.h"

NSTextInputContext *__currentInputContext;

@implementation NSTextInputContext

/** The context of the key window's first responder, or the one last
 * activated if the first responder has none. */
+ (NSTextInputContext *) currentInputContext
{
  NSResponder *responder = [[NSApp keyWindow] firstResponder];

  if ([responder respondsToSelector: @selector(inputContext)])
    {
      NSTextInputContext *context = [(id)responder inputContext];

      if (context != nil)
        {
          return context;
        }
    }
  return __currentInputContext;
}

- (instancetype) initWithClient: (id<NSTextInputClient>)client
{
  self = [super init];
  if (self != nil)
    {
      _client = client;
    }
  return self;
}

- (id<NSTextInputClient>) client
{
  return _client;
}

- (BOOL) acceptsGlyphInfo
{
  return _acceptsGlyphInfo;
}

- (void) setAcceptsGlyphInfo: (BOOL)flag
{
  _acceptsGlyphInfo = flag;
}
  
- (NSArray *) allowedInputSourceLocales
{
  return _allowedInputSourceLocales;
}

- (void) setAllowedInputSourceLocales: (NSArray *)locales
{
  ASSIGNCOPY(_allowedInputSourceLocales, locales);
}
  
- (void) activate
{
  __currentInputContext = self;
}

- (void) deactivate
{
  if (__currentInputContext == self)
    {
      __currentInputContext = nil;
    }
}

/** Key events go to the client's -interpretKeyEvents:, which has the input
 * manager insert text and send the commands that keys are bound to.  The
 * input manager handles no other events: they are the client's own. */
- (BOOL) handleEvent: (NSEvent *)event
{
  if ([event type] == NSKeyDown
    && [(id)_client respondsToSelector: @selector(interpretKeyEvents:)])
    {
      [(NSResponder *)_client interpretKeyEvents:
        [NSArray arrayWithObject: event]];
      return YES;
    }
  return NO;
}

- (void) discardMarkedText
{
  if ([(id)_client respondsToSelector: @selector(hasMarkedText)]
    && [_client hasMarkedText])
    {
      [_client unmarkText];
    }
}

- (void) invalidateCharacterCoordinates
{
}

- (NSArray *) keyboardInputSources
{
  return _keyboardInputSources;
}

- (NSTextInputSourceIdentifier) selectedKeyboardInputSource
{
  return _selectedKeyboardInputSource;
}

+ (NSString *) localizedNameForInputSource:(NSTextInputSourceIdentifier)inputSourceIdentifier
{
  return nil;
}

@end

